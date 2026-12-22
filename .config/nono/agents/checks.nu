# Runs inside the sandbox, started by smoke-test.nu through the real launcher

def --wrapped succeeds [...cmd] {
    let result = run-external ...$cmd | complete
    if $result.exit_code != 0 {
        error make {
            msg: ($result.stdout + $result.stderr)
        }
    }
}

def --wrapped fails [...cmd] {
    if (run-external ...$cmd | complete).exit_code == 0 {
        error make {msg: $"($cmd | str join ' ') succeeded"}
    }
}

# Not touch: Landlock doesn't restrict timestamps, so it succeeds on read-only files
def cannot-write [path: path] {
    let existed = $path | path exists
    if (try {
        "" | save --append $path
        true
    } catch {
        false
    }) {
        if not $existed { rm $path }
        error make {msg: $"($path) is writable"}
    }
}

def can-create [path: path] {
    succeeds touch $path
    rm $path
}

# Untrusted, so mise has to record trust for it
def throwaway-project [] {
    let dir = mktemp --directory --tmpdir-path /tmp nono-smoke-project.XXXXXX
    try {
        "[env]\nROOT = \"{{config_root}}\"\n\n[hooks]\nenter = \"true\"\n" | save $"($dir)/mise.toml"
        do {
            cd $dir
            succeeds mise x -- true
        }
    } finally {
        rm --recursive $dir
    }
}

def clone [] {
    let dir = mktemp --directory
    try {
        succeeds git clone -q $env.SMOKE_WORKTREE $"($dir)/clone"
    } finally {
        rm --recursive $dir
    }
}

# Only the ones that exist on this machine
def package-homes-writable [] {
    let home = $env.HOME
    [
        ($env.XDG_CACHE_HOME? | default $"($home)/.cache")
        $"($home)/.npm"
        $"($home)/.bun"
        $"($home)/.local/share/pnpm"
        $"($home)/.local/share/uv"
        $"($home)/go"
        ($env.CARGO_HOME? | default $"($home)/.cargo")
    ]
    | where ($it | path exists)
    | each {|dir|
    let probe = $dir | path join .nono-smoke-probe
    succeeds touch $probe
    rm $probe
  }
    | ignore
}

def recorded-in-history [task: string] {
    if (^mise tasks history $task --json | from json | is-empty) {
        error make {msg: "no history entry"}
    }
}

# For tools that report a denial on stderr but still exit 0
def --wrapped quiet [...cmd] {
    let result = run-external ...$cmd | complete
    if $result.exit_code != 0 or ($result.stderr | is-not-empty) {
        error make {msg: $result.stderr}
    }
}

def check [name: string, task: closure]: nothing -> bool {
    try {
        do $task
        print $"  ok    ($name)"
        true
    } catch {|err|
        print $"  FAIL  ($name)"
        $err.msg | lines | last 5 | each { print $"          ($in)" }
        false
    }
}

def main [agent: string] {
    let home = $env.HOME
    let config = $env.XDG_CONFIG_HOME? | default $"($home)/.config"
    let state = $env.XDG_STATE_HOME? | default $"($home)/.local/state"
    mut results = [
        (check $"($agent) --version" { succeeds $agent --version })
        (check "mise x in a throwaway project in /tmp" { throwaway-project })
        (check "git clone" { clone })
        (check "reads anywhere in $HOME" { succeeds ls $"($config)/nushell" })
        (check "~/.ssh stays hidden" { fails ls $"($home)/.ssh" })
        (check "fnox config stays hidden" { fails ls $"($config)/fnox" })
        (check "fnox lease cache stays hidden" { fails ls $"($state)/fnox" })
        (
            check "no writes outside granted dirs" { cannot-write $"($home)/.nono-smoke-probe" }
        )
        (
            check "caches and package manager homes are writable" { package-homes-writable }
        )
    ]
    if (which docker | is-not-empty) {
        $results ++= [
            (
                check "docker reaches the daemon" {
                    (succeeds
                        docker
                        version
                        --format
                        '{{.Server.Version}}'
                    )
                }
            )
        ]
    }
    cd $env.SMOKE_WORKTREE
    $results ++= [
        (check "mise x in a fresh worktree" { succeeds mise x -- true })
        (check "mise run" { succeeds mise run smoke })
        (check "mise records task history" { recorded-in-history smoke })
        (
            check "git commit through a mise hook" { succeeds git commit -q --allow-empty -m smoke }
        )
        # --config like the maki nu tool: plain `nu -c` skips the plugin registry
        (
            check "nu loads its plugin registry" { quiet nu --config /dev/null -c 'plugin list | ignore' }
        )
    ]
    if ($env.SMOKE_NETWORK? | is-not-empty) {
        $results ++= [
            (check "gh api" { succeeds gh api /rate_limit --jq .rate.limit })
            (
                check "git over https" {
                    (succeeds
                        git
                        ls-remote
                        https://github.com/cli/cli
                        HEAD
                    )
                }
            )
        ]
    }
    exit ($results | where not $it | length)
}

# Launched from ~/.dotfiles, where ~/.config and ~/.dotfiles are writable. Agents must not loosen
# their own sandbox, through the deployed links or the repo behind them.
def "main dotfiles" [] {
    let config = $env.XDG_CONFIG_HOME? | default $"($env.HOME)/.config"
    let repo = $"($env.HOME)/.dotfiles/.config"
    let results = [
        (
            check "dotfiles are writable" { can-create $"($repo)/maki/.nono-smoke-probe" }
        )
        (
            check "launcher can't be rewritten" { cannot-write $"($config)/nono/agents/mod.nu" }
        )
        (
            check "launcher can't be rewritten in the repo" { cannot-write $"($repo)/nono/agents/mod.nu" }
        )
        (
            check "launcher rules can't be rewritten" { cannot-write $"($config)/nono/agents/rules.toml" }
        )
        (
            check "profiles can't be rewritten" { cannot-write $"($config)/nono/profiles/agent.jsonc" }
        )
        (
            check "profiles can't be rewritten in the repo" { cannot-write $"($repo)/nono/profiles/agent.jsonc" }
        )
    ]
    exit ($results | where not $it | length)
}
