vim.api.nvim_create_autocmd('BufWinEnter', {
    buf = 0,
    command = 'wincmd L',
    desc = 'Open help in vertical split',
})
