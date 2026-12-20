# Runs everyday agent workflows through the real launchers, to catch sandbox regressions after
# updating nono, mise or an agent.

use mod.nu

# mise records trust for every project it loads, on the host and in the sandbox, and names each
# project's task history dir after its root
def cleanup [tmp: path, repo: path, agents: list<string>] {
    let mise_state = $env.XDG_STATE_HOME? | default ($nu.home-dir | path join .local state) | path join mise
    [trusted-configs tracked-configs]
    | each {|dir| $mise_state | path join $dir }
    | where ($it | path exists)
    | each { ls --long $in | where type == symlink }
    | flatten
    | where {|link| $link.target starts-with $tmp or $link.target starts-with /private/tmp/nono-smoke- }
    | each { rm $in.name }
    for agent in $agents {
        let id = $"($repo)/.wt/($agent)" | hash sha256 | str substring 0..15
        rm --recursive --force ($mise_state | path join task-history $id)
    }
    rm --recursive --force $tmp
}

def setup [repo: path, agents: list<string>] {
    ^git init -q $repo
    "[env]\nSMOKE_ROOT = \"{{config_root}}\"\n\n[tasks.smoke]\nrun = \"test -n \\\"$SMOKE_ROOT\\\"\"\n"
    | save $"($repo)/mise.toml"
    ^git -C $repo add mise.toml
    ^git -C $repo -c commit.gpgsign=false commit -q -m init
    ".wt\n" | save --append $"($repo)/.git/info/exclude"
    for agent in $agents {
        ^git -C $repo worktree add -q $"($repo)/.wt/($agent)"
    }
    # After the worktrees exist, so git doesn't run it on the host
    let hook = $"($repo)/.git/hooks/pre-commit"
    "#!/bin/sh\nexec mise x -- true\n" | save $hook
    ^chmod +x $hook
}

# Agents to test, default: all
def main [
  --network # also check the credential proxy (gh, git over HTTPS)
  ...agents: string
] {
    let agents = if ($agents | is-empty) { $mod.agents } else { $agents }
    let tmp = mktemp --directory --tmpdir nono-smoke.XXXXXX | path expand
    let repo = $tmp | path join repo
    let checks = $nu.home-dir | path join .config nono agents checks.nu

    let failed = try {
        setup $repo $agents
        $agents | each {|agent|
      print $agent
      cd $repo
      let env_vars = {
        SMOKE_WORKTREE: $"($repo)/.wt/($agent)"
        SMOKE_NETWORK: (if $network { "1" } else { "" })
        MISE_TRUSTED_CONFIG_PATHS: $tmp
      }
      let failed = try {
        with-env $env_vars { mod launch $agent --nono-args [--silent] --command [nu $checks $agent] }
        false
      } catch {
        true
      }
      print $"($agent) in dotfiles mode"
      cd ($nu.home-dir | path join .dotfiles)
      try {
        mod launch $agent --nono-args [--silent] --command [nu $checks dotfiles]
        $failed
      } catch {
        true
      }
    } | any { $in }
    } finally {
        cleanup $tmp $repo $agents
    }
    if $failed { exit 1 }
}
