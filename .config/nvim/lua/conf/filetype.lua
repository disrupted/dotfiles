local function in_chart(ft)
    return function(path)
        if vim.fs.root(path, 'Chart.yaml') then
            return ft
        end
    end
end

vim.filetype.add({
    extension = {
        avsc = 'json',
        jinja2 = 'htmldjango',
        pkl = 'pkl',
        nuon = 'nu',
        sb = 'scheme', -- macOS seatbelt (sandbox) profiles
    },
    filename = {
        ['poetry.lock'] = 'toml',
        ['uv.lock'] = 'toml',
        ['.env'] = 'ini',
        ['.envrc'] = 'sh',
        ['Chart.lock'] = 'yaml',
        ['compose.yaml'] = 'yaml.docker-compose',
        ['compose.yml'] = 'yaml.docker-compose',
        ['docker-compose.yaml'] = 'yaml.docker-compose',
        ['docker-compose.yml'] = 'yaml.docker-compose',
        ['docker-bake.hcl'] = 'hcl.docker-bake',
    },
    pattern = {
        ['mise%.?%a*%.toml'] = 'toml.mise', -- mise.toml, mise.<env>.toml
        ['${HOME}/%.config/mise/config%.toml'] = 'toml.mise',
        ['.*%.gitlab%-ci%.yml'] = 'yaml.gitlab',
        ['%.env%..*'] = 'ini',
        -- helm-ls.nvim's ftdetect only runs once the plugin is loaded, which needs ft=helm
        ['.*/templates/.*%.tpl'] = in_chart('helm'),
        ['.*/templates/.*%.ya?ml'] = in_chart('helm'),
        ['.*/templates/.*%.txt'] = in_chart('helm'),
        ['values.*%.ya?ml'] = in_chart('yaml.helm-values'),
        ['helmfile.*%.ya?ml'] = 'helm',
        ['helmfile.*%.ya?ml%.gotmpl'] = 'helm',
    },
})
