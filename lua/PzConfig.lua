-- ============================================================
-- PZ - Custom setup.
-- ============================================================

--- Because most plugins are hosted on GitHub, you can use the helper
--- function to have less repetition in the following sections.
---@param repo string
---@return string
local function github(repo)
	return "https://github.com/" .. repo
end

local function AddPlugin(plugin, isEnabled)
	if isEnabled then
		vim.pack.add({ github(plugin) })
	end
end

--- Plugin toggles.
local disableAllPlugins = false -- Disable loading of all plugins.
local function EnablePlugin(shouldBeEnabled)
	return shouldBeEnabled and not disableAllPlugins
end

gUsePluginCatppuccin = EnablePlugin(true) -- Catppuccin theme.
gUsePluginLiveGrepArgs = EnablePlugin(true) -- Add support for arguments to live grep.
gUsePluginHLSL = EnablePlugin(true) -- HLSL syntax highlighting.
gUsePluginGLSL = EnablePlugin(true) -- GLSL syntax highlighting.
gUsePluginAerial = EnablePlugin(true) -- Code outliner to navigate functions.
gUsePluginVimHighlighter = EnablePlugin(true) -- Highlight text such as variables.
gUsePluginWilder = EnablePlugin(false) -- Better command palette. Disable as it is colliding with some native features.
gUsePluginOverseer = EnablePlugin(true) -- Used to build solutions.
gUsePluginToggleTerm = EnablePlugin(true) -- Used to have a better terminal usability.
gUsePluginIndentBlankline = EnablePlugin(true) -- Used to add indentation guides.

if not disableAllPlugins then
	AddPlugin("catppuccin/nvim", gUsePluginCatppuccin)

	AddPlugin("nvim-telescope/telescope-live-grep-args.nvim", gUsePluginLiveGrepArgs)
	AddPlugin("beyondmarc/hlsl.vim", gUsePluginHLSL)
	AddPlugin("tikhomirov/vim-glsl", gUsePluginGLSL)
	AddPlugin("stevearc/aerial.nvim", gUsePluginAerial)
	AddPlugin("azabiong/vim-highlighter", gUsePluginVimHighlighter)
	AddPlugin("gelguy/wilder.nvim", gUsePluginWilder)
	AddPlugin("stevearc/overseer.nvim", gUsePluginOverseer)
	AddPlugin("akinsho/toggleterm.nvim", gUsePluginToggleTerm)
	AddPlugin("lukas-reineke/indent-blankline.nvim", gUsePluginIndentBlankline)

	-- Setup for Catppuccin theme.
	if gUsePluginCatppuccin then
		require("catppuccin").setup({
			flavour = "mocha",
			color_overrides = {
				mocha = {
					base = "#191929",
					mantle = "#141320",
					crust = "#0d0d16",
				},
			},
			integrations = {
				indent_blankline = {
					enabled = gUsePluginIndentBlankline,
					colored_indent_levels = true,
				},
			},
		})
		vim.cmd.colorscheme("catppuccin-nvim")
	end

	-- Setup for tgrep. Part of the setup is also in Telescope's setup function.
	do
		if vim.fn.executable("tgrep") == 1 then
			vim.opt.grepprg = "tgrep search --vimgrep --smart-case"
			vim.opt.grepformat = "%f:%l:%c:%m"
		end
	end

	-- Setup for Telescope's live grep args.
	if gUsePluginLiveGrepArgs then
		pcall(require("telescope").load_extension, "live_grep_args")
	end

	-- Add functions related to the setup of the Telescope plugin.
	do
		require("PzTelescope").Setup()
		RegisterSearchDirectories = require("PzTelescope").RegisterSearchDirectories
	end

	-- Setup more treesitter language parsers.
	do
		require("nvim-treesitter").install({ "c_sharp", "hlsl", "rust" })
	end

	-- Setup for Aerial code outliner plugin.
	if gUsePluginAerial then
		require("aerial").setup({
			-- optionally use on_attach to set keymaps when aerial has attached to a buffer
			on_attach = function(bufnr)
				-- Jump forwards/backwards with '{' and '}'
				vim.keymap.set("n", "{", "<cmd>AerialPrev<CR>", { buffer = bufnr })
				vim.keymap.set("n", "}", "<cmd>AerialNext<CR>", { buffer = bufnr })
			end,
		})
		-- You probably also want to set a keymap to toggle aerial
		vim.keymap.set("n", "<leader>pat", "<cmd>AerialToggle!<CR>", { desc = "[A]erial [T]oggle" })
		vim.keymap.set("n", "<leader>paf", "<cmd>Telescope aerial<CR>", { desc = "[A]erial [F]ind" })
	end

	-- Setup for Vim-Highlighter plugin.
	if gUsePluginVimHighlighter then
		vim.keymap.set("n", "f[", "<cmd>Hi<<CR>", { desc = "Highlighter Go Prev" })
		vim.keymap.set("n", "f]", "<cmd>Hi><CR>", { desc = "Highlighter Go Next" })
	end

	-- Setup for Wilder command palette plugin.
	if gUsePluginWilder then
		local wilder = require("wilder")
		wilder.setup({
			modes = { ":", "/", "?" },
		})

		wilder.set_option(
			"renderer",
			wilder.popupmenu_renderer(wilder.popupmenu_border_theme({
				highlighter = wilder.basic_highlighter(),
				border = "rounded",
				empty_message = wilder.popupmenu_empty_message_with_spinner(),
				left = {
					" ",
					wilder.popupmenu_devicons(),
					wilder.popupmenu_buffer_flags({
						flags = " a + ",
						icons = { ["+"] = "", a = "", h = "" },
					}),
				},
				right = {
					" ",
					wilder.popupmenu_scrollbar(),
				},
				reverse = 0, -- if 1, shows the candidates from bottom to top
			}))
		)
	end

	-- Setup for Overseer task runner and job management plugin used to build solutions.
	if gUsePluginOverseer then
		local overseer = require("overseer")
		overseer.setup()

		RegisterVisualStudioSolution = require("PzSolutionVS").RegisterVisualStudioSolution

		vim.keymap.set("n", "<leader>po", "<cmd>OverseerToggle<CR>", { desc = "Toggle [O]verseer task list" })
	end

	-- Setup for ToggleTerm plugin for better terminal usability.
	if gUsePluginToggleTerm then
		local function GetPlatformShell()
			if vim.fn.has("win32") == 1 then
				return "pwsh"
			else
				return vim.o.shell
			end
		end

		require("toggleterm").setup({
			direction = "horizontal",
			size = function()
				return math.floor(vim.o.lines * 0.25)
			end,
			open_mapping = [[<C-\>]],
			insert_mappings = true,
			terminal_mappings = true,
			persist_size = true,
			persist_mode = true,
			start_in_insert = true,
			shell = GetPlatformShell(),
		})

		vim.keymap.set("t", "<Esc><Esc>", [[<C-\><C-n>]], { desc = "Exit terminal mode" })
	end

	-- Setup for Indent Blankline
	if gUsePluginIndentBlankline then
		local indentConfig = {
			char = "│",
			tab_char = "│",
		}

		if gUsePluginCatppuccin then
			indentConfig["highlight"] = {
				"RainbowRed",
				"RainbowYellow",
				"RainbowBlue",
				"RainbowOrange",
				"RainbowGreen",
				"RainbowViolet",
				"RainbowCyan",
			}
		end

		require("ibl").setup({
			indent = indentConfig,
		})
	end
end -- if not disableAllPlugins

do
	-- General Neovim setup.
	do
		vim.g.have_nerd_font = true
		vim.opt.encoding = "utf-8"
		vim.opt.exrc = true -- Load the .nvim.lua file from the current working directory.

		-- Tabs config.
		vim.opt.expandtab = false -- Use tabs, not spaces.
		vim.opt.tabstop = 4 -- Tab is 4 spaces wide.
		vim.opt.shiftwidth = 4 -- Indent levels are 4 spaces.
		vim.opt.softtabstop = 4 -- Number of spaces when hitting tab.
		vim.opt.cindent = true
		vim.bo.softtabstop = 4
		vim.o.softtabstop = 4

		-- Show spaces.
		vim.opt.listchars = { tab = "→ ", trail = "·", nbsp = "␣", space = "·" }
	end

	-- Clang and LSP setup.
	vim.lsp.config("clangd", {
		cmd = {
			"clangd",
			"--clang-tidy=false",
			"--pretty",
			"--background-index=false",
		},
	})

	vim.api.nvim_create_autocmd("LspAttach", {
		callback = function(args)
			local client = vim.lsp.get_client_by_id(args.data.client_id)
			if client and client.name == "clangd" then
				vim.keymap.set("n", "gf", vim.lsp.buf.definition, { buffer = args.buf })
			end
		end,
	})

	-- Handle some specific file extensions as HLSL files.
	vim.filetype.add({ extension = { hlsl = "hlsl", hlsli = "hlsl", pssl = "hlsl", psslh = "hlsl", usf = "hlsl", ush = "hlsl", compute = "hlsl" } })

	-- General Neovide setup.
	do
		if vim.g.neovide then
			vim.g.neovide_scale_factor = 1.0
			if vim.loop.os_uname().sysname == "Darwin" then
				vim.g.neovide_refresh_rate = 120
			end
		end
	end

	-- Keymaps.
	do
		function CopyFullPathToClipboard()
			local filepath = vim.fn.expand("%:p") -- Extract full path.
			vim.fn.setreg("+", filepath) -- Write to clipboard.
		end

		function UpdateTgrepIndex()
			local handle

			vim.system(
				{ "tgrep", "index", ".", "--force" },
				{ cwd = vim.fn.getcwd(), text = true },
				vim.schedule_wrap(function(r)
					if r.code == 0 then
						handle:report({ message = "Index done" })
					else
						handle:report({ message = "Failed" })
						vim.notify("tgrep failed: " .. (r.stderr or ""), vim.log.levels.ERROR)
					end
					handle:finish()
				end)
			)

			handle = require("fidget.progress").handle.create({
				title = "Indexing",
				message = vim.fn.fnamemodify(vim.fn.getcwd(), ":t"),
				lsp_client = { name = "tgrep" },
			})
		end

		vim.keymap.set({ "n", "i", "v", "o", "c", "t" }, "<kEnter>", "<CR>", { remap = true, desc = "Handle numpad enter as regular enter" })
		vim.keymap.set("n", "<leader>pr", "<cmd>restart<CR>", { desc = "[R]estart Neovim" })
		vim.keymap.set("n", "<leader>pc", CopyFullPathToClipboard, { noremap = true, silent = true, desc = "Full [P]ath [C]opy" })
		vim.keymap.set("n", "<leader>pt", UpdateTgrepIndex, { desc = "Update [T]grep Index" })
		vim.keymap.set("n", "<leader>pq", vim.diagnostic.setloclist, { desc = "Open diagnostic [Q]uickfix list" })
		vim.keymap.set("n", "<leader>pd", "<cmd>t.<CR>", { desc = "[D]uplicate Line" })
		vim.keymap.set("n", "<leader>phc", "q:", { desc = "[H]istory [C]ommands" })
		vim.keymap.set("n", "<leader>phs", "q/", { desc = "[H]istory [S]earch" })
		vim.keymap.set("n", "<leader>pup", vim.pack.update, { desc = "[U]pdate Vim[P]ack" })
		vim.keymap.set("n", "<leader>pum", "<cmd>MasonUpdate<CR>", { desc = "[U]pdate [M]ason" })
		vim.keymap.set("n", "<leader>put", "<cmd>TSUpdate<CR>", { desc = "[U]pdate [T]ree-sitter" })
		vim.keymap.set("n", "<C-S-n>", "<cmd>tabnew<CR>", { desc = "Create New Tab" })
		vim.keymap.set("n", "<M-Down>", "<cmd>cnext<CR>", { desc = "Next Quickfix Item" })
		vim.keymap.set("n", "<M-Up>", "<cmd>cprevious<CR>", { desc = "Previous Quickfix Item" })

		-- Telescope keymaps.
		do
			vim.keymap.set("n", "<leader>sg", ":lua require('telescope').extensions.live_grep_args.live_grep_args()<CR>", { desc = "[S]earch by [G]rep" })
			vim.keymap.set("n", "<leader>/", function()
				-- You can pass additional configuration to Telescope to change the theme, layout, etc.
				require("telescope.builtin").current_buffer_fuzzy_find(require("telescope.themes").get_dropdown({
					winblend = 10,
					previewer = false,
					layout_config = { width = 0.5 }, -- PZ - Extend the width of the window.
				}))
			end, { desc = "[/] Fuzzily search in current buffer" })
		end

		-- Neovide keymaps.
		do
			if vim.g.neovide then
				-- Dynamic font size adjustment via neovide_scale_factor
				vim.keymap.set("n", "<C-ScrollWheelUp>", function()
					vim.g.neovide_scale_factor = vim.g.neovide_scale_factor * 1.1
				end)
				vim.keymap.set("n", "<C-ScrollWheelDown>", function()
					vim.g.neovide_scale_factor = vim.g.neovide_scale_factor / 1.1
				end)
				vim.keymap.set("n", "<C-0>", function()
					vim.g.neovide_scale_factor = 1.0
				end)
			end
		end
	end
end
