---@type table<string, true>
local supported = {}

---@type vim.lsp.Config
return {
    cmd = { 'hk', 'lsp' },
    -- projects pin hk through mise, and versions before 2.17 have no `hk lsp`
    root_dir = function(bufnr, on_dir)
        local root = vim.fs.root(bufnr, { { 'hk.pkl', '.config/hk.pkl' } })
        if not root then
            return
        end
        if supported[root] then
            return on_dir(root)
        end
        vim.system({ 'hk', '--version' }, { cwd = root, text = true }, function(out)
            local version = out.code == 0 and vim.version.parse(out.stdout or '')
            if version and vim.version.ge(version, '2.17.0') then
                supported[root] = true
                on_dir(root)
            end
        end)
    end,
}
