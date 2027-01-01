-- ============================================================
-- Functions related to the setup of the Telescope plugin.
-- They are meant to be called from the .nvim.lua file.
-- ============================================================

local M = {}

local builtinPickers = { "find_files", "live_grep", "grep_string" }
local searchDirs = {}

local function ToAbsolute(path)
	-- The first normalize expands "~" and environment variables, the last one
	-- cleans up the separators and trailing slash that ":p" adds.
	local absolutePath = vim.fs.normalize(vim.fn.fnamemodify(vim.fs.normalize(path), ":p"))

	if vim.fn.has("win32") == 1 then
		absolutePath = absolutePath:gsub("/", "\\")
	end

	return absolutePath
end

--- Adds directories to the ones searched by Telescope's file and grep pickers.
---@param directories string[] Absolute or relative directories.
function M.RegisterSearchDirectories(directories)
	-- Setting search_dirs replaces the default location, so keep "." in it.
	for _, dir in ipairs(vim.list_extend({ "." }, directories)) do
		local path = ToAbsolute(dir)
		if vim.fn.isdirectory(path) == 0 then
			vim.notify_once("AddDirectory: not a directory: " .. path, vim.log.levels.WARN)
		elseif not vim.list_contains(searchDirs, path) then
			table.insert(searchDirs, path)
			if vim.fn.isdirectory(vim.fs.joinpath(path, ".tgrep")) == 0 then
				vim.notify_once(('AddDirectory: no tgrep index, searches will be slow. Run: tgrep index "%s"'):format(path), vim.log.levels.WARN)
			end
		end
	end

	-- Telescope reads this table every time a builtin picker opens.
	local pickers = require("telescope.config").pickers
	for _, name in ipairs(builtinPickers) do
		pickers[name] = pickers[name] or {}
		pickers[name].search_dirs = vim.deepcopy(searchDirs)
	end
end

--- Hooks up the pickers that can't be handled through Telescope's config alone.
--- Call once, after loading the live_grep_args extension.
function M.Setup()
	if gUsePluginLiveGrepArgs then
		-- Extensions don't use the pickers config, so pass the directories to live_grep_args directly.
		local hasExtension, extension = pcall(function()
			return require("telescope").extensions.live_grep_args
		end)
		if hasExtension then
			local live_grep_args = extension.live_grep_args
			extension.live_grep_args = function(opts)
				opts = vim.tbl_extend("force", {}, opts or {})
				if not opts.search_dirs and not opts.cwd and #searchDirs > 0 then
					opts.search_dirs = vim.deepcopy(searchDirs)
				end
				return live_grep_args(opts)
			end
		end
	end

	-- A picker opened with an explicit cwd (e.g. searching the Neovim config files) should only search there.
	local builtin = require("telescope.builtin")
	for _, name in ipairs(builtinPickers) do
		local picker = builtin[name]
		builtin[name] = function(opts)
			if opts and opts.cwd and not opts.search_dirs and #searchDirs > 0 then
				opts = vim.tbl_extend("force", opts, { search_dirs = { opts.cwd } })
			end
			return picker(opts)
		end
	end
end

return M
