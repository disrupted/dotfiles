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

# Everything in $HOME is readable; the profile's deny groups still hide secrets. nono refuses
# grants that cover its own state, so $HOME is granted entry by entry around it.
def read-grants [dir: path, protected: list<path>]: nothing -> list<string> {
    ls --all $dir | get name | each {|path|
    if $path in $protected {
      []
    } else if ($protected | any {|p| $p | str starts-with $"($path)/" }) {
      read-grants $path $protected
    } else if not ($path | path exists) {
      []
    } else if ($path | path expand | path type) == dir {
      [--read $path]
    } else {
      [--read-file $path]
    }
  } | flatten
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

export def rule-args [launch_dir: path, home: path, secrets: list<string>]: list<record> -> list<string> {
    where {|rule|
    (
      ($rule.launched_in? == null or ($rule.launched_in | inside $launch_dir $home))
      and ($rule.secret? == null or $rule.secret in $secrets)
    )
  }
    | each {|rule|
    [
      ...($rule.allow? | default [] | each { path expand } | flags '--allow')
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
    with-env { AI_AGENT: $agent } {
    ^mise x -- nono run --profile $agent ...(nono-args) ...$nono_args -- ...$command
  }
}

export def nono-args []: nothing -> list<string> {

    # physical paths, so prefix matching works through symlinks
    let home = $nu.home-dir | path expand
    let protected = [
        ($home | path join .nono)
        ($home | path join .local state nono)
    ]
    [
        --allow-cwd
        ...(read-grants $home $protected)
        ...(rules | rule-args (pwd --physical) $home (available-secrets))
    ]
}

export def --wrapped maki [...args] {
    launch maki $args
}
