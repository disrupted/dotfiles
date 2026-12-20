# Nushell environment

# Path helpers
def --env prepend-path [paths: list<string>] {
    let current_path = $env.PATH? | default []
    let missing_paths = $paths | where {|p| $p not-in $current_path }
    if ($missing_paths | is-not-empty) {
        $env.PATH = ($missing_paths | append $current_path)
    }
}

# Fallback paths
prepend-path [/usr/local/bin]
prepend-path [
    ($env.HOME | path join ".local" "bin")
]

# mise activation (official): regenerated on every startup so its embedded PATH
# baseline is never stale and it follows mise upgrades; `use`d in config.nu.
# The module must be named mise.nu so its `main` becomes the `mise` wrapper.
const mise_activate = $nu.cache-dir | path join "mise.nu"
mkdir ($mise_activate | path dirname)
if (which mise | is-not-empty) {
    # HACK: mise emits `from csv --no-infer` (deprecated in nu 0.118) and a positional `context`
    # completer input (deprecated in nu 0.116). Remove once mise emits neither.
    ^mise activate nu
    | str replace --all ' --no-infer' ''
    | str replace '[context: string]' '[buffer: string]'
    | str replace '--line $context' '--line $buffer'
    | save -f $mise_activate
} else {
    "" | save -f $mise_activate
}

# Core environment
$env.SHELL = $nu.current-exe
$env.EDITOR = "nvim"
$env.VISUAL = $env.EDITOR
$env.PAGER = "less"
$env.LESS = "-F -g -i -M -R -S -w -X -~ --mouse"
$env.LESS_TERMCAP_mb = "\u{1b}[6m"
$env.LESS_TERMCAP_md = "\u{1b}[34m"
$env.LESS_TERMCAP_us = "\u{1b}[4;32m"
$env.LESS_TERMCAP_so = "\u{1b}[0m"
$env.LESS_TERMCAP_me = "\u{1b}[0m"
$env.LESS_TERMCAP_ue = "\u{1b}[0m"
$env.LESS_TERMCAP_se = "\u{1b}[0m"
$env.MANPAGER = "nvim +Man!"
$env.LANG = "en_US.UTF-8"
$env.LC_TIME = "en_GB.UTF-8"
$env.WORDCHARS = "~!#$%^&*(){}[]<>?.+;"
$env.PROMPT_EOL_MARK = ""
$env.QUOTING_STYLE = "literal"
$env.LS_COLORS = "rs=0:fi=0:di=34:ln=36:so=33:pi=33:ex=32:bd=33;1:cd=33;1:su=31:sg=31:tw=34:ow=34:mi=31:or=31:*.tar=31:*.tgz=31:*.zip=31:*.gz=31:*.bz2=31:*.xz=31:*.7z=31:*.jpg=35:*.png=35:*.gif=35:*.pdf=35"
if $nu.is-interactive {
    $env.GPG_TTY = (tty)
}

# Returns "dark", "light" or null.
# not every terminal replies to ?996n and `term query`
# has no timeout, so also send DSR (6n), which is always answered.
def theme-query [] {
    if not $nu.is-interactive { return null }
    if ($env.TERM? | default "") == "dumb" { return null }

    let reply = (
    try {
      term query "\e[?996n\e[6n" --prefix "\e[" --terminator "R" | decode
    } catch { null }
  )
    if $reply == null { return null }

    if ($reply | str contains "?997;1n") { "dark" } else if ($reply | str contains "?997;2n") { "light" } else { null }
}

def --env update-theme [] {
    let detected = (theme-query)
    let inherited = $env.THEME? | default ""

    # popup panes usually can't answer, so fall back to the inherited theme
    let system_theme = if $detected != null {
        $detected
    } else if $inherited in [dark light] {
        $inherited
    } else {
        null
    }

    if $system_theme == null { return }

    $env.THEME = $system_theme
    $env.BAT_THEME = if $system_theme == "dark" { "OneHalfDark" } else { "OneHalfLight" }
    $env.DELTA_FEATURES = $system_theme
}

# ANSI palette indices so skim follows the terminal's light/dark switch
$env.SKIM_DEFAULT_COMMAND = 'rg --files --follow'
$env.SKIM_DEFAULT_OPTIONS = '--no-separator --info=hidden --ansi --selector=▌ --color=fg:-1,bg:-1,matched:3,current:-1:b,bg+:-1,current_match:3:b,matched-bg:-1,current_match-bg:-1,info:8,prompt:4,cursor:6,selected:2,spinner:1,border:8,header:2'

# Carapace completions
$env.CARAPACE_BRIDGES = "zsh"
