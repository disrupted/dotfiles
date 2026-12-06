--- Main files picker (snacks' smart picker).
---
--- `<C-d>` narrows the search to directories (several via `<Tab>` in the
--- dirs picker, repeated `<C-d>` adds more), `<C-b>` clears them, like the
--- grep and workspace symbols pickers.
local M = {}

---@param dirs string[]
---@return string
local function title(dirs)
    if #dirs == 0 then
        return 'Files'
    end
    return ('Files [%s]'):format(table.concat(
        vim.tbl_map(function(dir)
            return dir .. '/'
        end, dirs),
        ', '
    ))
end

---@param dirs string[]
---@return snacks.picker.Config
local function smart_source(dirs)
    return {
        source = 'smart',
        multi = { 'buffers', 'recent', 'files' },
        hidden = true,
        -- ~/.ignore decides what to skip, so gitignored local files show up
        args = { '--no-ignore-vcs' },
        -- filter.paths only narrows buffers and recent, fd needs the dirs
        dirs = dirs,
        matcher = { sort_empty = true },
        filter = #dirs > 0 and {
            paths = (function()
                local paths = {}
                for _, dir in ipairs(dirs) do
                    paths[vim.fs.joinpath(assert(vim.uv.cwd()), dir)] = true
                end
                return paths
            end)(),
        } or { cwd = true },
    }
end

---@param opts? {pattern?: string, dirs?: string[]}
---@return snacks.Picker?
function M.pick(opts)
    opts = opts or {}
    local dirs = opts.dirs or {}
    local cwd = assert(vim.uv.cwd())

    local source = smart_source(dirs)

    ---@param picker snacks.Picker
    ---@param next_dirs string[]
    local function reopen(picker, next_dirs)
        local pattern = picker.input:get()
        picker:close()
        M.pick({ pattern = pattern, dirs = next_dirs })
    end

    source = vim.tbl_deep_extend('force', source, {
        title = title(dirs),
        pattern = opts.pattern,
        actions = {
            calculate_file_truncate_width = function(self)
                local width = self.list.win:size().width
                self.opts.formatters.file.truncate = width - 6
            end,
            pick_dirs = function(self, _)
                ---@diagnostic disable-next-line: undefined-field
                Snacks.picker.dirs({
                    title = 'Narrow Files to Directories',
                    cwd = cwd,
                    confirm = function(dir_picker, _)
                        local next_dirs = vim.list_extend({}, dirs)
                        for _, item in ipairs(dir_picker:selected({ fallback = true })) do
                            local path = Snacks.picker.util.path(item)
                            local rel = path and vim.fs.relpath(cwd, path)
                            if
                                rel
                                and rel ~= '.'
                                and not vim.list_contains(next_dirs, rel)
                            then
                                next_dirs[#next_dirs + 1] = rel
                            end
                        end
                        dir_picker:close()
                        reopen(self, next_dirs)
                    end,
                })
            end,
            clear_dirs = function(self, _)
                if #dirs > 0 then
                    reopen(self, {})
                end
            end,
        },
        win = {
            input = {
                keys = {
                    ['<C-d>'] = {
                        'pick_dirs',
                        mode = { 'i', 'n' },
                        desc = 'Narrow to directories',
                    },
                    ['<C-b>'] = {
                        'clear_dirs',
                        mode = { 'i', 'n' },
                        desc = 'Clear directories',
                    },
                },
            },
            list = {
                on_buf = function(self)
                    self:execute('calculate_file_truncate_width')
                end,
            },
            preview = {
                on_buf = function(self)
                    self:execute('calculate_file_truncate_width')
                end,
                on_close = function(self)
                    self:execute('calculate_file_truncate_width')
                end,
            },
        },
    })

    local picker = Snacks.picker(source)
    if not picker then
        return nil -- picker was closed
    end
    picker.list.win:on('VimResized', function()
        picker:action('calculate_file_truncate_width')
    end)
    return picker
end

return M
