-- One pgls client per sqmeow connection: all clients share a pgls daemon that ignores the env of later ones.
local M = {}

local default = 'pgls'
local prefix = default .. ':'

-- sqmeow resolves templates in its engine and never hands the result back to Lua.
---@param url string
---@return string?
local function resolve(url)
    local var = url:match([[^{{%s*env%s+['"`]([%w_]+)['"`]%s*}}$]])
    if var then
        return vim.env[var]
    end
    if not url:find('{{', 1, true) then
        return url
    end
end

---@param client vim.lsp.Client
local function is_pgls(client)
    return client.name == default or vim.startswith(client.name, prefix)
end

---@param buf integer
---@param keep integer?
local function detach(buf, keep)
    for _, client in ipairs(vim.lsp.get_clients({ bufnr = buf })) do
        if client.id ~= keep and is_pgls(client) then
            vim.lsp.buf_detach_client(buf, client.id)
        end
    end
end

---@param buf integer
local function restore_default(buf)
    detach(buf, (vim.lsp.get_clients({ name = default })[1] or {}).id)
    local client = vim.lsp.get_clients({ name = default })[1]
    if client and not client.attached_buffers[buf] then
        vim.lsp.buf_attach_client(buf, client.id)
    end
end

---@param buf integer
function M.sync(buf)
    if not package.loaded['sqmeow'] or vim.bo[buf].filetype ~= 'sql' then
        return
    end
    local connection = require('sqmeow.api.connection').target(buf)
    local url = connection and resolve(connection.url)
    if not connection or not url or not url:match('^postgres') then
        return restore_default(buf)
    end

    local config = vim.lsp.config[default]
    if not config then
        return
    end
    local id = vim.lsp.start(
        vim.tbl_extend('force', config, {
            name = prefix .. connection.name,
            root_dir = vim.fs.root(buf, config.root_markers or { '.git' })
                or vim.uv.cwd(),
            on_init = function(client)
                client:request('pgls/set_configuration_overrides', {
                    overrides = { db = { connectionString = url } },
                }, function() end)
            end,
        }) --[[@as vim.lsp.ClientConfig]],
        { bufnr = buf }
    )
    detach(buf, id)
end

---@type { all: boolean, bufs: table<integer, true> }?
local pending

--- Sync a pinned buffer, or every unpinned one when the active connection changed.
--- Batched per tick, since a client started by a short-lived switch can't be detached before it initializes.
---@param buf integer?
function M.follow(buf)
    local batch = pending
    if not batch then
        batch = { all = false, bufs = {} }
        pending = batch
        vim.schedule(function()
            pending = nil
            if batch.all then
                for _, b in ipairs(vim.api.nvim_list_bufs()) do
                    if
                        vim.api.nvim_buf_is_loaded(b) and not vim.b[b].sqmeow_connection
                    then
                        batch.bufs[b] = true
                    end
                end
            end
            for b in pairs(batch.bufs) do
                if vim.api.nvim_buf_is_valid(b) then
                    M.sync(b)
                end
            end
        end)
    end
    if buf then
        batch.bufs[buf] = true
    else
        batch.all = true
    end
end

--- Open a sqmeow connection and run only the current buffer's queries on it.
---@param name string connection name, or `none` to follow the active connection
function M.use(name)
    if name ~= 'none' then
        local state = require('sqmeow.core.state')
        local active = state.current
        if not require('sqmeow.api.connection').connect_named(name) then
            return
        end
        -- connect_named activates the connection, which would also move every unbound buffer onto it
        state.set_current(active)
    end
    vim.cmd.Sqmeow({ 'bind', name })
end

---@return string[]
function M.names()
    local names = { 'none' }
    for _, spec in ipairs((require('sqmeow.api.connection').available())) do
        table.insert(names, spec.name)
    end
    return names
end

--- Personal connections from the nearest `.sqmeow/connections.local.json`, gated by `:trust`.
---@return sqmeow.ConnectionSpec[] connections
---@return string? error
function M.local_connections()
    local path = vim.fs.find('.sqmeow/connections.local.json', {
        upward = true,
        path = vim.uv.cwd(),
        type = 'file',
    })[1]
    if not path then
        return {}
    end
    local ok, contents = pcall(vim.secure.read, path)
    if not ok or type(contents) ~= 'string' then
        return {}, ('%s is not trusted, see :help :trust'):format(path)
    end
    local decoded_ok, decoded = pcall(vim.json.decode, contents)
    if not decoded_ok or not vim.islist(decoded) then
        return {}, ('%s must be a JSON array of connections'):format(path)
    end
    return decoded --[[@as sqmeow.ConnectionSpec[] ]]
end

-- sqmeow rejects exec templates in project TOML, so trusted local connections join the project source.
function M.register_local_source()
    local project = require('sqmeow.sources').builtin.project
    local load = project.load
    project.load = function(...)
        local found, err = load(...)
        local extra, extra_err = M.local_connections()
        local errors = vim.tbl_filter(function(e)
            return e ~= nil
        end, { err, extra_err })
        return vim.list_extend(extra, found or {}),
            #errors > 0 and table.concat(errors, '\n') or nil
    end
end

return M
