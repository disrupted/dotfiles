local project = require('conf.project')

local root_markers =
    { { 'astro.config.mjs', 'astro.config.ts', 'astro.config.js' }, 'package.json' }

---@type vim.lsp.Config
return {
    -- --bun ignores the node shebang
    cmd = project.lsp_cmd({ 'bun', '--bun', 'astro-ls', '--stdio' }),
    filetypes = { 'astro' },
    root_markers = root_markers,
    root_dir = project.lsp_root_dir(root_markers, 'astro-ls'),
    workspace_required = true,
    -- formats with dprint
    on_init = function(client)
        client.server_capabilities.documentFormattingProvider = false
        client.server_capabilities.documentRangeFormattingProvider = false
    end,
    before_init = function(params, config)
        params.initializationOptions = {
            typescript = {
                tsdk = vim.fs.joinpath(
                    assert(config.root_dir),
                    'node_modules/typescript/lib'
                ),
            },
        }
    end,
}
