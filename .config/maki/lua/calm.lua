local M = {}

local VERBS = {
	batch = "Running",
	glob = "Finding",
	grep = "Searching",
	list = "Listing",
	read = "Reading",
	skill = "Loading skill",
	task = "Delegating",
	view_image = "Viewing",
	webfetch = "Fetching",
}

local SEPARATOR = " · "
local ELLIPSIS = "…"

local function matcher(names)
	local exact, prefixes = {}, {}
	for _, name in ipairs(names) do
		if name:sub(-1) == "*" then
			table.insert(prefixes, name:sub(1, -2))
		else
			exact[name] = true
		end
	end
	return function(tool)
		if exact[tool] then
			return true
		end
		for _, prefix in ipairs(prefixes) do
			if tool:sub(1, #prefix) == prefix then
				return true
			end
		end
		return false
	end
end

local function activity(row, verbs)
	local verb = verbs[row.tool] or row.tool
	local header = row.header or ""
	if header == "" then
		return verb ~= "" and verb or row.tool
	end
	return verb == "" and header or verb .. " " .. header
end

local function summarize(rows, first, last)
	local run = { tools = 0, failed = 0, running = 0 }
	for i = first, last do
		local row = rows[i]
		if row.kind == "tool" then
			run.tools += 1
			if row.failed then
				run.failed += 1
			end
			if row.running then
				run.running += 1
				run.current = row
			end
			run.latest = row
		end
	end
	return run
end

local function counts(run)
	local text = run.tools .. (run.tools == 1 and " tool" or " tools")
	if run.failed > 0 then
		text ..= SEPARATOR .. run.failed .. " failed"
	end
	return text
end

local function truncate(text, width)
	if maki.ui.display_width(text) <= width then
		return text
	end
	return maki.ui.truncate_text(text, math.max(width - 1, 0)).head .. ELLIPSIS
end

local function summary_line(run, open, width, verbs)
	local row = run.current or (open and run.latest)
	if not row then
		return { { truncate(counts(run), width), "dim" } }
	end
	local suffix = SEPARATOR .. counts(run)
	if run.running > 1 then
		suffix = (" (+%d)"):format(run.running - 1) .. suffix
	end
	local room = width - maki.ui.display_width(suffix)
	return { { truncate(activity(row, verbs), room), "tool" }, { suffix, "dim" } }
end

local function gutter(run, open, expanded, thinking)
	if expanded then
		return { text = "− ", style = "dim" }
	elseif run.running > 0 or thinking then
		return { text = "· ", style = "spinner", spins = true }
	elseif open then
		return { text = "· ", style = "dim" }
	end
	return nil
end

-- `show` lists the tools that keep their own row, `*` at the end matches a prefix.
-- `verbs` maps a tool to the word before its header, "" for headers that are prose.
function M.setup(opts)
	if not (maki.api :: any).register_transcript_view then
		return nil
	end

	local is_shown = matcher(opts.show or {})
	local verbs = table.clone(VERBS)
	for tool, verb in pairs(opts.verbs or {}) do
		verbs[tool] = verb
	end

	local function folds(row)
		return row.kind == "thinking" or (row.kind == "tool" and not is_shown(row.tool))
	end

	local function has_tool(rows, first, last)
		for i = first, last do
			if rows[i].kind == "tool" then
				return true
			end
		end
		return false
	end

	local function group(rows, first, last, ctx)
		local id = "run:" .. rows[first].index
		local expanded = ctx:is_expanded(id)
		-- Until a message follows, the run keeps naming its latest tool.
		local open = last == #rows and not expanded
		local thinking = open and ctx.live_thinking
		local run = summarize(rows, first, last)
		if expanded then
			run.current = nil
		end
		local body = maki.ui.buf({ scratch = true })
		body:line(summary_line(run, open, ctx.width, verbs))
		return {
			kind = "group",
			id = id,
			first = rows[first].index,
			last = rows[last].index,
			body = body,
			gutter = gutter(run, open, expanded, thinking),
			live = thinking,
		}
	end

	return (maki.api :: any).register_transcript_view({
		name = "calm",
		incremental = true,
		layout = function(rows, ctx)
			local items = {}
			local i, count = 1, #rows
			while i <= count do
				if folds(rows[i]) then
					local last = i
					while last < count and (folds(rows[last + 1]) or rows[last + 1].task_end) do
						last += 1
					end
					if has_tool(rows, i, last) then
						table.insert(items, group(rows, i, last, ctx))
					else
						for j = i, last do
							table.insert(items, { kind = "message", index = rows[j].index })
						end
					end
					i = last + 1
				else
					table.insert(items, { kind = "message", index = rows[i].index })
					i += 1
				end
			end
			return items
		end,
	})
end

return M
