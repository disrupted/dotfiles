local project = require('conf.project')

local root_markers =
    { { 'svelte.config.js', 'svelte.config.ts', 'tsconfig.json', 'package.json' } }

---@type vim.lsp.Config
return {
    cmd = project.lsp_cmd({ 'rsvelte', 'lsp' }),
    filetypes = { 'svelte' },
    root_markers = root_markers,
    root_dir = project.lsp_root_dir(root_markers, 'rsvelte'),
    workspace_required = true,
    -- formats with dprint
    on_init = function(client)
        client.server_capabilities.documentFormattingProvider = false
        client.server_capabilities.documentRangeFormattingProvider = false
    end,
}
