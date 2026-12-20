---@type vim.lsp.Config
return {
    cmd = { 'dprint', 'lsp' },
    filetypes = {
        'astro',
        'css',
        'dockerfile',
        'graphql',
        'html',
        'htmldjango',
        'javascript',
        'javascriptreact',
        'jinja',
        'json',
        'jsonc',
        'less',
        'markdown',
        'nu',
        'scss',
        'sql',
        'svelte',
        'toml',
        'toml.mise',
        'typescript',
        'typescriptreact',
        'vue',
        'yaml',
    },
    root_markers = {
        { 'dprint.json', 'dprint.jsonc', '.dprint.json', '.dprint.jsonc' },
    },
    -- only projects that opt in with a config file
    workspace_required = true,
    -- the server resolves the config per file, so one instance serves every project
    reuse_client = function(client, config)
        return client.name == config.name and not client:is_stopped()
    end,
}
