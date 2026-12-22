-- Loads AGENTS.md from the directories between $HOME and the project.
-- maki itself only reads instruction files from the Git root down.

local M = {}

local FILE = "AGENTS.md"

-- Outermost first, so closer directories come last.
function M.dirs(cwd, home)
	local dirs = {}
	for _, dir in ipairs(maki.fs.parents(cwd)) do
		if dir:sub(1, #home + 1) ~= home .. "/" then
			break
		end
		if maki.fs.metadata(maki.fs.joinpath(dir, ".git")) then
			dirs = {}
		else
			table.insert(dirs, 1, dir)
		end
	end
	return dirs
end

function M.render(cwd, home)
	local parts = {}
	for _, dir in ipairs(M.dirs(cwd, home)) do
		local path = maki.fs.joinpath(dir, FILE)
		if maki.fs.metadata(path) then
			local text, err = maki.fs.read(path)
			if text then
				parts[#parts + 1] = ("\n\nInstructions for projects under %s (%s):\n%s"):format(dir, path, text)
			else
				maki.log.warn(("could not read %s: %s"):format(path, err))
			end
		end
	end
	return table.concat(parts)
end

function M.setup()
	local function content()
		local cwd, home = maki.uv.cwd(), maki.uv.os_homedir()
		return cwd and home and M.render(cwd, home) or ""
	end
	maki.api.register_prompt_hint({ prompt = "system", slot = "after_instructions", content = content })
	-- subagent prompts have no after_instructions slot
	maki.api.register_prompt_hint({ prompt = { "general", "research" }, slot = "tool_usage", content = content })
end

return M
