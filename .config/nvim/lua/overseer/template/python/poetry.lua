local function is_poetry_installed()
    return vim.fn.executable('poetry') == 1
end

local function project_root()
    return vim.fs.root(0, 'poetry.lock')
end

---@module 'overseer'
---@type overseer.TemplateFileDefinition
return {
    name = 'Poetry',
    builder = function()
        local root = project_root() or vim.fn.getcwd()
        ---@type overseer.TaskDefinition
        return {
            cmd = 'Poetry',
            cwd = root,
            strategy = {
                'orchestrator',
                tasks = {
                    {
                        cmd = 'poetry lock',
                        cwd = root,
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
                    },
                    {
                        cmd = 'poetry sync',
                        cwd = root,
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
                    },
                },
            },
            components = { 'default' },
        }
    end,
    condition = {
        filetype = { 'toml' },
        callback = function(search)
            local filepath = vim.api.nvim_buf_get_name(0)
            local fname = vim.fs.basename(filepath)
            return fname == 'pyproject.toml'
                and is_poetry_installed()
                and project_root() ~= nil
        end,
    },
}
