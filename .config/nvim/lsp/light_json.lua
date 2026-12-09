---@type vim.lsp.Config
return {
    cmd = { 'light-json-lsp' },
    filetypes = { 'json', 'jsonc' },
    root_markers = { '.git' },
    settings = {
        json = {
            -- fileMatch globs are matched against the full URI, not the file name
            schemas = {
                {
                    fileMatch = { '**/package.json' },
                    url = 'https://json.schemastore.org/package.json',
                },
                {
                    fileMatch = { '**/tsconfig*.json' },
                    url = 'https://json.schemastore.org/tsconfig.json',
                },
                {
                    fileMatch = {
                        '**/.prettierrc',
                        '**/.prettierrc.json',
                        '**/prettier.config.json',
                    },
                    url = 'https://json.schemastore.org/prettierrc.json',
                },
                {
                    fileMatch = {
                        '**/.eslintrc',
                        '**/.eslintrc.json',
                    },
                    url = 'https://json.schemastore.org/eslintrc.json',
                },
                {
                    fileMatch = {
                        '**/.stylelintrc',
                        '**/.stylelintrc.json',
                        '**/stylelint.config.json',
                    },
                    url = 'https://json.schemastore.org/stylelintrc.json',
                },
            },
        },
    },
}
