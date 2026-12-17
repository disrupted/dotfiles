---@type vim.lsp.Config
return {
    cmd = { 'yayamlls' },
    filetypes = { 'yaml' },
    root_markers = { '.yayamlls.yaml', '.git' },
}
