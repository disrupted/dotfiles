local M = {}

---@type snacks.picker.finder
M.fd_dirs = function(opts, ctx)
    local cwd = vim.fs.normalize(opts and opts.cwd or vim.uv.cwd() or '.') or nil

    return require('snacks.picker.source.proc').proc(
        ctx:opts({
            cmd = 'fd',
            args = {
                '--type',
                'd',
                '--color',
                'never',
                '--hidden',
                '--no-ignore-vcs',
                '-E',
                '.git',
            },
            ---@param item snacks.picker.finder.Item
            transform = function(item)
                item.cwd = cwd
                item.file = item.text
                item.dir = true
            end,
        }),
        ctx
    )
end

return M
