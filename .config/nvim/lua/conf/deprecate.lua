-- Hide Nvim API deprecations triggered by plugins, keep those from this config.
local runtime = '@' .. vim.env.VIMRUNTIME
local plugins = '@'
    .. vim.fs.joinpath(vim.fn.stdpath('data') --[[@as string]], 'site', 'pack')
local deprecate = vim.deprecate

---@param source string
local function is_runtime(source)
    return not vim.startswith(source, '@/') or vim.startswith(source, runtime)
end

local function caller_is_plugin()
    local level = 3
    while true do
        local info = debug.getinfo(level, 'S')
        if not info then
            return false
        end
        if not is_runtime(info.source) then
            return vim.startswith(info.source, plugins)
        end
        level = level + 1
    end
end

---@diagnostic disable-next-line: duplicate-set-field
function vim.deprecate(name, alternative, version, plugin, backtrace)
    if (plugin == nil or plugin == 'Nvim') and caller_is_plugin() then
        return nil
    end
    return deprecate(name, alternative, version, plugin, backtrace)
end
