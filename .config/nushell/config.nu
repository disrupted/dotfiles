# Nushell config

$env.config = {
    show_banner: false
    edit_mode: emacs
    cursor_shape: {emacs: line, vi_insert: line, vi_normal: block}
    history: {file_format: "sqlite", max_size: 100000, isolation: true}
    ls: {use_ls_colors: true, clickable_links: true}
    completions: {
        case_sensitive: false
        quick: true
        partial: true
        # fuzzy also matches "cd " against unrelated subcommands like `commandline complete`
        # depends on https://github.com/nushell/nushell/issues/16075
        algorithm: "substring"
        persistent_menus: true
        use_ls_colors: true
        external: {enable: true, max_results: 100}
    }
    use_kitty_protocol: true # Better keyboard handling in kitty terminal
    highlight_resolved_externals: true
    bracketed_paste: true
    table: {
        mode: rounded # "basic", "thin", "light", "compact", "rounded", "reinforced", "heavy", "none"
        index_mode: always # "always", "never"
        show_empty: true
        padding: {left: 1, right: 1}
        trim: {
            methodology: wrapping # "wrapping", "truncating"
            wrapping_try_keep_words: true
            truncating_suffix: "..."
        }
        header_on_separator: false
    }
}

# carapace only matches prefixes, so ask it for every candidate (keeping the token's directory or dashes) and let nushell fuzzy-filter them.
# Not cached: branches and files change without nushell noticing.
$env.config.completions.external.completer = {|place|
    let spans = $place.command
    let expansion = scope aliases | where name == $spans.0 | get 0?.expansion?
    let spans = if $expansion == null {
        $spans
    } else {
        $spans | skip 1 | prepend ($expansion | split row ' ' | first)
    }
    if ($spans | length) == 1 { return null }
    let prefix = $spans | last | parse --regex '^(?<prefix>-{1,2}|.*/)?' | get 0.prefix | default ''
    let results = with-env {CARAPACE_SHELL: nushell} { ^carapace $spans.0 nushell ...($spans | drop | append $prefix) | from json }
    if ($results | is-empty) { return null }
    {
        completions: $results
        options: {filter: true, completion_algorithm: fuzzy, cache: false}
    }
}

use ~/.config/nushell/modules/user.nu *
use ~/.config/nushell/modules/forgit.nu *
use ~/.config/nushell/modules/agent.nu *
use ($nu.cache-dir | path join "mise.nu") # generated in env.nu
# local dev builds; mise keeps dirs added after activation ahead of its tools
do --env {
    let dev_bin = $nu.home-dir | path join dev bin
    if ($dev_bin | path exists) { $env.PATH = ($env.PATH | prepend $dev_bin) }
}
use ~/.config/nono/agents [maki]
use std/config *

# Pure-style minimal color config
# Philosophy: neutral by default, color only for meaningful feedback
$env.config.color_config = {
    # Table output
    separator: dark_gray
    leading_trailing_space_bg: {attr: n}
    header: {attr: b}
    empty: dark_gray
    row_index: dark_gray
    hints: dark_gray

    # Data types (output) - mostly neutral
    bool: default
    int: default
    float: default
    string: default
    nothing: dark_gray
    binary: default
    cellpath: default
    record: default
    list: default
    block: default
    table: default
    range: default
    filesize: default
    duration: default
    date: default
    datetime: {|| (date now) - $in | if $in < 2hr {
        'red'
    } else if $in < 1day {
        'yellow'
    } else {
        'default'
    } }

    # Syntax shapes - minimal highlighting
    shape_garbage: {fg: white, bg: red, attr: b}

    # Commands - the important distinction
    shape_internalcall: {attr: b} # bold, adapts to theme
    shape_external: red # invalid = red (important feedback)
    shape_external_resolved: {attr: b} # bold, adapts to theme
    shape_externalarg: default
    shape_custom: {attr: b}

    # Literals
    shape_string: green
    shape_string_interpolation: cyan
    shape_int: yellow
    shape_float: yellow
    shape_bool: yellow
    shape_nothing: dark_gray
    shape_binary: cyan
    shape_literal: yellow
    shape_datetime: dark_gray
    shape_range: yellow

    # Paths
    shape_filepath: blue
    shape_directory: blue
    shape_globpattern: blue

    # Nushell syntax
    shape_flag: cyan
    shape_operator: magenta
    shape_pipe: magenta
    shape_redirection: magenta
    shape_keyword: magenta

    # Structures
    shape_signature: cyan
    shape_block: default
    shape_list: cyan
    shape_table: cyan
    shape_record: cyan

    # Variables
    shape_variable: purple
    shape_vardecl: purple_bold
    shape_matching_brackets: {attr: u}
}

$env.config.keybindings ++= [
    {
        name: suspend_ctrl_z
        modifier: control
        keycode: char_z
        mode: [vi_normal vi_insert emacs]
        event: null # disabled to prevent accidental job suspension
        # event: {
        #   until: [
        #     { send: ExecuteHostCommand cmd: "if (job list | where type == frozen | is-not-empty) { job unfreeze e> /dev/null }" }
        #     { sedit: Undo }
        #   ]
        # }
    }
    # Edit command line in $EDITOR (Ctrl+v)
    {
        name: edit_command_line
        modifier: control
        keycode: char_v
        mode: [emacs]
        event: {send: OpenEditor}
    }
    {
        name: fuzzy_file
        modifier: control
        keycode: char_t
        mode: emacs
        event: {
            send: ExecuteHostCommand
            cmd: "commandline edit --insert (^sk --layout=reverse)"
        }
    }
    # History substring search with up/down
    {
        name: history_substring_search_up
        modifier: none
        keycode: up
        mode: [emacs]
        event: {
            until: [
                {send: MenuUp}
                {send: Up}
            ]
        }
    }
    {
        name: history_substring_search_down
        modifier: none
        keycode: down
        mode: [emacs]
        event: {
            until: [
                {send: MenuDown}
                {send: Down}
            ]
        }
    }
    # Word navigation with Alt+arrows
    {
        name: move_word_left
        modifier: alt
        keycode: left
        mode: [emacs]
        event: {edit: MoveWordLeft}
    }
    {
        name: move_word_right
        modifier: alt
        keycode: right
        mode: [emacs]
        event: {edit: MoveWordRight}
    }
    # Backward kill word (Alt+Backspace)
    {
        name: backward_kill_word
        modifier: alt
        keycode: backspace
        mode: [emacs]
        event: {edit: BackspaceWord}
    }
    # file picker (Ctrl+F)
    {
        name: file_picker
        modifier: control
        keycode: char_f
        mode: [emacs]
        event: {
            send: ExecuteHostCommand
            cmd: "commandline edit --insert (fd --type f --hidden --follow | ^sk --preview 'bat --color=always --style=header-filename {}' --preview-window=right:60%:wrap)"
        }
    }
    # directory picker (Alt+C, like zsh)
    {
        name: cd_picker
        modifier: alt
        keycode: char_c
        mode: [emacs]
        event: {
            send: ExecuteHostCommand
            cmd: "cd (fd -t d -d 3 | ^sk --preview 'fd -d 1 --color=always --base-directory {}' | str trim)"
        }
    }
    # Global history search (Ctrl+R)
    {
        name: fuzzy_history_skim
        modifier: control
        keycode: char_r
        mode: [emacs vi_normal vi_insert]
        event: {send: ExecuteHostCommand, cmd: "history_pick"}
    }
    {
        name: ask_agent
        modifier: control
        keycode: char_s
        mode: [emacs vi_normal vi_insert]
        event: {
            send: ExecuteHostCommand
            cmd: "commandline edit --replace (ask (commandline))"
        }
    }
]

$env.config.hooks.pre_execution = ([update-theme])

let pre_prompt_terminal_safety = {||
    # disable Ctrl+z to suspend
    if (which stty | is-not-empty) {
        try { ^stty susp undef } catch { }
        try { ^stty -ixon } catch { }
    }
}

if ($env.__pre_prompt_local_hooks_installed? | is-empty) {
    $env.config.hooks.pre_prompt = (
    $env.config.hooks.pre_prompt?
    | default []
    | append $pre_prompt_terminal_safety
  )
    $env.__pre_prompt_local_hooks_installed = true
}

# PWD change hooks
$env.config.hooks.env_change.PWD = $env.config.hooks.env_change.PWD? | default []

# chpwd: auto-list directory contents on cd (like zsh)
# $env.config.hooks.env_change.PWD ++= [{||
#   let entries = (ls -s)
#   if ($entries | is-empty) { return }
#   if ($entries | length) >= 20 {
#     $entries | sort-by type name -i | grid -c -i -s '   '
#   } else {
#     $entries | sort-by type name -i | each {|f| $"  ([$f] | grid -c -i | str trim)" } | str join "\n" | print
#   }
# }]

# detect theme on load
update-theme

let mime_to_lang = {
    application/json: json
    application/xml: xml
    application/yaml: yaml
    text/x-toml: toml
    text/markdown: markdown
}

$env.config.hooks.display_output = {
    metadata access {|meta|
    match $meta.content_type? {
      null => { }
      "application/x-nuscript" | "application/x-nuon" | "text/x-nushell" => { nu-highlight }
      $mimetype if $mimetype in $mime_to_lang => { ^bat -ppf --theme=ansi-disrupted --language=($mime_to_lang | get $mimetype) }
      _ => { }
    }
  }
    | if (term size).columns >= 100 { table -e } else { table }
}
