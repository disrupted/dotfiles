-- remove conflicting keymaps
vim.keymap.del('n', '[[', { buf = 0 })
vim.keymap.del('n', ']]', { buf = 0 })

if
    (vim.bo.readonly or vim.bo.buftype == 'nofile')
    and vim.wo[0][0].conceallevel == 0
then
    vim.wo[0][0].conceallevel = 2
    vim.wo[0][0].concealcursor = 'n'
end
