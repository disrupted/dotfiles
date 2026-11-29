---@param bufnr integer
local function format(bufnr)
    -- dprint only attaches in projects that opt in, so there it formats alone
    local dprint =
        not vim.tbl_isempty(vim.lsp.get_clients({ bufnr = bufnr, name = 'dprint' }))
    vim.lsp.buf.format({
        bufnr = bufnr,
        filter = function(client)
            return not dprint or client.name == 'dprint'
        end,
    })
end

vim.api.nvim_create_autocmd('BufWritePre', {
    group = vim.api.nvim_create_augroup('format_on_save', { clear = true }),
    desc = 'LSP format on save',
    callback = function(args)
        local bufnr = args.buf
        if vim.g.disable_autoformat or vim.b[bufnr].disable_autoformat then
            return
        end
        if
            vim.tbl_isempty(vim.lsp.get_clients({
                bufnr = bufnr,
                method = 'textDocument/formatting',
            }))
        then
            return
        end
        format(bufnr)
    end,
})

vim.api.nvim_create_user_command('Format', function()
    format(vim.api.nvim_get_current_buf())
end, { desc = 'Format buffer using LSP' })

vim.api.nvim_create_user_command('FormatDisable', function(args)
    if args.bang then
        vim.b.disable_autoformat = true
    else
        vim.g.disable_autoformat = true
    end
end, {
    desc = 'Disable format on save (! for the current buffer only)',
    bang = true,
})

vim.api.nvim_create_user_command('FormatEnable', function()
    vim.b.disable_autoformat = false
    vim.g.disable_autoformat = false
end, { desc = 'Re-enable format on save' })
