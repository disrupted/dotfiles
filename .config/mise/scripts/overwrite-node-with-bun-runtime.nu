# mise postinstall hook for npm:* tools: runs their CLI on Bun instead of Node.js.
# Idempotent: rewritten files no longer match.

def rewrite [file: path, pattern: string, replacement: string] {
    let content = open --raw $file
    let updated = $content | str replace --all --regex $pattern $replacement
    if $updated != $content {
        $updated | save --force $file
    }
}

def main [] {
    let root = $env.MISE_TOOL_INSTALL_PATH? | default ""
    if $root == "" { return }

    # bun/npm/pnpm layout: bin/<name> links to a JS entry with a node shebang
    for entry in (glob $"($root)/bin/*" | each { path expand } | uniq) {
        if ($entry | path type) == file and (open --raw $entry | into binary | bytes at 0..1) == 0x[2321] {
            (rewrite
                $entry
                '^#!\s*(?:/usr/bin/env\s+|/\S*/)?node\b'
                '#!/usr/bin/env bun'
            )
        }
    }

    # aube layout: node_modules/.bin/<name> is a sh wrapper that execs node
    for shim in (glob $"($root)/node_modules/.bin/*") {
        if ($shim | path type) == file and (open --raw $shim | lines | first) == "#!/bin/sh" {
            (rewrite
                $shim
                '\bexec (?:"\$basedir/node"|node) '
                'exec bun '
            )
        }
    }
}
