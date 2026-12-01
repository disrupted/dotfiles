---@type doze.Spec
return {
    src = 'https://github.com/2giosangmitom/sqmeow.nvim',
    cmd = { 'Sqmeow' },
    dependencies = { 'nui.nvim' },
    build = function()
        require('sqmeow').install()
    end,
    init = function()
        local group = vim.api.nvim_create_augroup('sqmeow_sql', { clear = true })

        vim.api.nvim_create_user_command('Db', function(args)
            require('conf.db').use(args.args)
        end, {
            nargs = 1,
            complete = function(lead)
                return vim.tbl_filter(function(name)
                    return vim.startswith(name, lead)
                end, require('conf.db').names())
            end,
            desc = 'Run this buffer on a sqmeow connection (none: follow the active one)',
        })

        local function set(buf)
            local function map(mode, lhs, rhs, desc)
                vim.keymap.set(mode, lhs, rhs, { buffer = buf, desc = desc })
            end

            -- which-key group placeholder
            map('n', '<LocalLeader>r', function() end, 'Query (sqmeow)')
            map('n', '<LocalLeader>rr', '<cmd>Sqmeow statement<cr>', 'Run statement')
            map('x', '<LocalLeader>r', ':Sqmeow execute<cr>', 'Run selection')
            map('n', '<LocalLeader>rb', '<cmd>Sqmeow execute<cr>', 'Run buffer')
            map('n', '<LocalLeader>rc', '<cmd>Sqmeow cancel<cr>', 'Cancel')
        end

        vim.api.nvim_create_autocmd('FileType', {
            group = group,
            pattern = 'sql',
            callback = function(ev)
                set(ev.buf)
            end,
        })
        vim.api.nvim_create_autocmd('User', {
            group = group,
            pattern = 'SqmeowConnectionChanged',
            callback = function(ev)
                require('conf.db').follow(ev.data.buf)
            end,
        })
        -- the default pgls attaches to new SQL buffers before we can swap it
        vim.api.nvim_create_autocmd('LspAttach', {
            group = group,
            callback = function(ev)
                local client = vim.lsp.get_client_by_id(ev.data.client_id)
                if client and client.name == 'pgls' then
                    require('conf.db').follow(ev.buf)
                end
            end,
        })

        if vim.bo.filetype == 'sql' then
            set(0)
        end
    end,
    config = function()
        require('sqmeow').setup({
            query = { timeout_ms = 60000 },
        })
        require('conf.db').register_local_source()
    end,
}
