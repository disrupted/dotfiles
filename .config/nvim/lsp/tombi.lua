---@type vim.lsp.Config
return {
    cmd = { 'tombi', 'lsp' },
    filetypes = { 'toml' },
    workspace_required = false,
    -- formats with dprint
    on_init = function(client)
        client.server_capabilities.documentFormattingProvider = false
        client.server_capabilities.documentRangeFormattingProvider = false
    end,
    root_dir = function(bufnr, cb)
        local fname = vim.api.nvim_buf_get_name(bufnr)
        cb(vim.fs.dirname(fname))
    end,
}
