# Profiles only expand a fixed set of variables, so everything that depends on the launch
# directory (directory grants, which fnox secrets exist) is added here as CLI flags.

export const agents = [maki]

export def rules []: nothing -> list<record> {
    let dir = $nu.home-dir | path join .config nono agents
    [
        ($dir | path join rules.toml)
        ...(glob ($dir | path join 'rules.*.toml') | sort)
    ]
    | each {|file| open $file | get rule? | default [] }
    | flatten
}

# Secrets fnox can resolve here, regardless of their `env` setting. Secrets whose value comes from
# the environment (e.g. a masked `env = false` entry) count only if the variable is set.
export def available-secrets []: nothing -> list<string> {
    let described = ^fnox env --json --describe | from json
    if $described.schema != 1 {
        error make {msg: $"unsupported fnox env --json schema ($described.schema)"}
    }
    $described.keys
    | where {|k| $k.kind == secret and ($k.storage? != env or $k.key in $env) }
    | get key
}

def expand-vars []: list<string> -> list<string> {
    each {|path|
    $path
    | str replace '$XDG_CONFIG_HOME' ($env.XDG_CONFIG_HOME? | default ($nu.home-dir | path join .config))
    | str replace '$XDG_STATE_HOME' ($env.XDG_STATE_HOME? | default ($nu.home-dir | path join .local state))
    | str replace '$HOME' $nu.home-dir
  }
}

# Landlock can't deny a path inside a grant, so on Linux the grants have to leave these out
def denied-paths [agent: string]: nothing -> list<string> {
    if $nu.os-info.name != linux { return [] }
    let nono = ^mise which nono
    let profile = ^$nono --silent profile show $agent --json | from json
    let bypassed = $profile.filesystem.bypass_protection? | default [] | expand-vars
    ^$nono --silent profile groups --json
    | from json
    | where name in $profile.groups.include and ($it.deny | is-not-empty)
    | par-each {|group| ^$nono --silent profile groups $group.name --json | from json | get deny.access? | default [] }
    | flatten
    | get expanded
    | append ($profile.filesystem.deny? | default [] | expand-vars)
    | where $it not-in $bypassed
}

def contains-any [paths: list<path>]: string -> bool {
    let prefix = $"($in)/"
    $paths | any { str starts-with $prefix }
}

# Grants `path`, or if it contains excluded paths, its entries around them
def grants-around [
    path: path
    excluded: list<path>
    dir_flag: string
    file_flag: string
]: nothing -> list<string> {
    if $path in $excluded or not ($path | path exists) {
        []
    } else if ($path | contains-any $excluded) {
        ls --all $path | get name | each { grants-around $in $excluded $dir_flag $file_flag } | flatten
    } else if ($path | path expand | path type) == dir {
        [$dir_flag $path]
    } else {
        [$file_flag $path]
    }
}

def inside [launch_dir: path, home: path]: list<string> -> bool {
    any {|dir|
    let prefix = $home | path join $dir
    $launch_dir == $prefix or ($launch_dir | str starts-with $"($prefix)/")
  }
}

def flags [name: string]: any -> list<string> {
    default [] | each {|value| [$name $value] } | flatten
}

export def rule-args [
    launch_dir: path
    home: path
    secrets: list<string>
    unwritable: list<path>
]: list<record> -> list<string> {
    where {|rule|
    (
      ($rule.launched_in? == null or ($rule.launched_in | inside $launch_dir $home))
      and ($rule.secret? == null or $rule.secret in $secrets)
      and ($rule.host? == null or $rule.host == (sys host).hostname)
    )
  }
    | each {|rule|
    [
      ...($rule.allow? | default [] | each { grants-around ($in | path expand) $unwritable '--allow' '--allow-file' } | flatten)
      ...($rule.extends? | flags '--extends')
      ...($rule.credentials? | flags '--credential')
    ]
  }
    | flatten
}

# `command` replaces the agent, so the smoke test can run its checks with the agent's real setup
export def launch [
    agent: string
    args: list<string> = []
    --nono-args: list<string> = []
    --command: list<string>
] {
    let command = $command | default [$agent ...$args]
    # nono skips grants for missing paths, and `mise run agent:prune` deletes this one
    mkdir (
        $env.XDG_DATA_HOME?
        | default ($nu.home-dir | path join .local share)
        | path join mise-agent
    )
    with-env { AI_AGENT: $agent } {
    ^mise x -- nono run --profile $agent ...(nono-args $agent) ...$nono_args -- ...$command
  }
}

export def nono-args [agent: string]: nothing -> list<string> {

    # physical paths, so prefix matching works through symlinks
    let home = $nu.home-dir | path expand
    let protected = [
        ($home | path join .nono)
        ($home | path join .local state nono)
        ...(denied-paths $agent)
    ]
    # Agents must not loosen their own sandbox. On macOS a seatbelt rule in the profile does this.
    let unwritable = if $nu.os-info.name == linux {
        [
            .config
            .dotfiles/.config
            .dotfiles-private/home/.config
            .dotfiles-private/work/.config
        ]
        | each {|dir| [agents profiles] | each {|sub| $home | path join $dir nono $sub } }
        | flatten
        | append $protected
    } else { [] }
    let launch_dir = pwd --physical
    let cwd_grants = if $nu.os-info.name == linux {
        grants-around $launch_dir $unwritable '--allow' '--allow-file'
    } else {
        [--allow-cwd]
    }
    [
        ...$cwd_grants
        # Everything in $HOME is readable, except nono's own state, which it refuses to grant, and
        # what the profile denies
        ...(grants-around $home $protected '--read' '--read-file')
        ...(rules | rule-args $launch_dir $home (available-secrets) $unwritable)
    ]
}

export def --wrapped maki [...args] {
    launch maki $args
}
