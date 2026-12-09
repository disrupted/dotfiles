---@type vim.lsp.Config
return {
    cmd = { 'csskit', 'lsp' },
    filetypes = { 'css' },
    root_markers = { 'package.json', '.git' },
}
