---@type vim.lsp.Config
return {
    cmd = { 'docker-language-server', 'start', '--stdio' },
    filetypes = { 'dockerfile', 'yaml.docker-compose', 'hcl.docker-bake' },
    get_language_id = function(_, filetype)
        return ({
            ['yaml.docker-compose'] = 'dockercompose',
            ['hcl.docker-bake'] = 'dockerbake',
        })[filetype] or filetype
    end,
    root_markers = {
        'Dockerfile',
        'compose.yaml',
        'compose.yml',
        'docker-compose.yaml',
        'docker-compose.yml',
        'docker-bake.hcl',
        'docker-bake.json',
        '.git',
    },
    init_options = { telemetry = 'off' },
}
