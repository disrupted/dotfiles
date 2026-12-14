local function is_uv_installed()
    return vim.fn.executable('uv') == 1
end

-- in a uv workspace the lock is in the workspace root, not next to the member's pyproject
local function workspace_root()
    return vim.fs.root(0, 'uv.lock')
end

---@param cmd string
---@param cwd string
---@return overseer.TaskDefinition
local function step(cmd, cwd)
    if require('rextask').available() then
        return {
            cmd = cmd,
            cwd = cwd,
            strategy = { 'rextask', minimized = true, key = 'uv' },
            components = {
                { 'rextask.window', show = 'failure', close = 'success', close_delay = 2 },
                'default',
            },
        }
    end
    return {
        cmd = cmd,
        cwd = cwd,
        components = {
            {
                'open_output',
                direction = 'dock',
                focus = true,
                on_start = 'never',
                on_complete = 'failure',
            },
            'default',
        },
    }
end

---@module 'overseer'
---@type overseer.TemplateFileDefinition
return {
    name = 'uv',
    builder = function()
        local root = workspace_root() or vim.fn.getcwd()
        ---@type overseer.TaskDefinition
        return {
            cmd = 'uv',
            cwd = root,
            strategy = {
                'orchestrator',
                tasks = { step('uv lock', root), step('uv sync', root) },
            },
            components = { 'default' },
        }
    end,
    condition = {
        filetype = { 'toml' },
        callback = function(search)
            local filepath = vim.api.nvim_buf_get_name(0)
            local fname = vim.fs.basename(filepath)
            return fname == 'pyproject.toml' and is_uv_installed() and workspace_root() ~= nil
        end,
    },
}
