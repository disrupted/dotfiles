local project = require('conf.project')

---@type vim.lsp.Config
local config = dofile(vim.fs.joinpath(vim.fn.stdpath('config'), 'lsp', 'tsc.lua'))
config.cmd = project.lsp_cmd({ 'tsrs', '--lsp', '--stdio' })
config.root_dir = project.lsp_root_dir(assert(config.root_markers), 'tsrs')
return config
