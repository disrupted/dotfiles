vim.api.nvim_create_autocmd('BufWritePost', {
    group = vim.api.nvim_create_augroup(
        'OverseerPyprojectLockOnSave',
        { clear = true }
    ),
    pattern = 'pyproject.toml',
    callback = function(args)
        local overseer = require('overseer')
        if vim.fn.executable('uv') == 1 and vim.fs.root(args.buf, 'uv.lock') then
            overseer.run_task({ name = 'uv' })
        elseif
            vim.fn.executable('poetry') == 1
            and vim.fs.root(args.buf, 'poetry.lock')
        then
            overseer.run_task({ name = 'Poetry' })
        else
            Snacks.notify.warn('Invalid pyproject', { title = 'Overseer' })
        end
    end,
})
