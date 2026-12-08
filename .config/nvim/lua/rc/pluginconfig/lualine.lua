---@diagnostic disable-next-line: unused-function, unused-local
local function is_available_navic()
	local ok, _ = pcall(require, "nvim-navic")
	if not ok then
		return false
	end
	return require("nvim-navic").is_available()
end

local trouble_symbols
local function get_trouble_symbols()
	if trouble_symbols ~= nil then
		return trouble_symbols
	end
	if not package.loaded["trouble"] then
		return nil
	end
	trouble_symbols = require("trouble").statusline({
		mode = "lsp_document_symbols",
		groups = {},
		title = false,
		filter = { range = true },
		format = "{kind_icon}{symbol.name:Normal}",
		-- The following line is needed to fix the background color
		-- Set it to the lualine section you want to use
		hl_group = "lualine_c_normal",
	})
	return trouble_symbols
end

local function esc(x)
	return (
		x:gsub("%%", "%%%%")
			:gsub("^%^", "%%^")
			:gsub("%$$", "%%$")
			:gsub("%(", "%%(")
			:gsub("%)", "%%)")
			:gsub("%.", "%%.")
			:gsub("%[", "%%[")
			:gsub("%]", "%%]")
			:gsub("%*", "%%*")
			:gsub("%+", "%%+")
			:gsub("%-", "%%-")
			:gsub("%?", "%%?")
	)
end

local function get_cwd()
	local cwd = vim.uv.cwd()
	local git_dir = require("lualine.components.branch.git_branch").find_git_dir(cwd)
	if not git_dir then
		return ""
	end
	local root = vim.fs.dirname(git_dir)
	if not root or cwd == root then
		return ""
	end
	local d, n = string.gsub(cwd, esc(root) .. "/", "")
	if n == 0 and d == nil then
		return ""
	end
	return "(./" .. d .. ")"
end

local function selected_line()
	local mode = vim.api.nvim_get_mode().mode
	if mode == "v" or mode == "V" then
		return "(" .. vim.fn.abs(vim.fn.line(".") - vim.fn.line("v")) + 1 .. ")"
	end
	return ""
end

local function sidekick_status()
	return {
		function()
			return " "
		end,
		cond = function()
			return package.loaded["sidekick"] ~= nil and require("sidekick.status").get() ~= nil
		end,
		color = function()
			local status = require("sidekick.status").get()
			if status then
				local hl = status.kind == "Error" and "DiagnosticError" or status.busy and "DiagnosticWarn" or "Special"
				local fg = vim.api.nvim_get_hl(0, { name = hl }).fg
				return fg and { fg = string.format("#%06x", fg) } or nil
			end
		end,
	}
end

local function sidekick_cli_status()
	return {
		function()
			local status = require("sidekick.status").cli()
			return " " .. (#status > 1 and #status or "")
		end,
		cond = function()
			return package.loaded["sidekick"] ~= nil and #require("sidekick.status").cli() > 0
		end,
		color = function()
			local fg = vim.api.nvim_get_hl(0, { name = "Special" }).fg
			return fg and { fg = string.format("#%06x", fg) } or nil
		end,
	}
end

local overseer_component
local function overseer_status()
	return {
		function()
			if not overseer_component then
				local Comp = require("lualine.components.overseer")
				overseer_component = Comp:new({ self = { section = "lualine_x" } })
			end
			return overseer_component:update_status() or ""
		end,
		cond = function()
			return package.loaded["overseer"] ~= nil
		end,
	}
end

-- Repo-wide file counts like the zsh prompt (p10k): +staged !unstaged
local git_status_text = ""
local function update_git_status()
	local name = vim.api.nvim_buf_get_name(0)
	local dir = (vim.bo.buftype == "" and name ~= "") and vim.fs.dirname(name) or vim.uv.cwd()
	local cmd = { "git", "--no-optional-locks", "-C", dir, "status", "--porcelain", "--untracked-files=no" }
	vim.system(cmd, { text = true }, function(res)
		local staged, unstaged = 0, 0
		for line in (res.code == 0 and res.stdout or ""):gmatch("[^\n]+") do
			staged = staged + (line:sub(1, 1) ~= " " and 1 or 0)
			unstaged = unstaged + (line:sub(2, 2) ~= " " and 1 or 0)
		end
		vim.schedule(function()
			git_status_text = (staged > 0 and "+" .. staged .. " " or "") .. (unstaged > 0 and "!" .. unstaged or "")
			vim.cmd.redrawstatus()
		end)
	end)
end
local git_status_group = vim.api.nvim_create_augroup("lualine_git_status", { clear = true })
vim.api.nvim_create_autocmd({ "BufEnter", "BufWritePost", "FocusGained" }, {
	group = git_status_group,
	callback = update_git_status,
})
vim.api.nvim_create_autocmd("User", {
	group = git_status_group,
	pattern = { "GitSignsUpdate", "GitSignsChanged" },
	callback = update_git_status,
})
vim.schedule(update_git_status)

local function git_status()
	return vim.trim(git_status_text)
end

local sections_1 = {
	lualine_a = { "mode" },
	lualine_b = { { "filetype", icon_only = true }, { "filename", path = 1 }, { get_cwd } },
	lualine_c = {
		{
			function()
				local s = get_trouble_symbols()
				return s and s.get() or ""
			end,
			cond = function()
				local s = get_trouble_symbols()
				return s ~= nil and s.has()
			end,
		},
	},
	lualine_x = { "lsp_status", "diagnostics", overseer_status(), sidekick_status(), sidekick_cli_status() },
	lualine_y = { "branch", git_status, "diff" },
	lualine_z = { "location", selected_line },
}

local sections_2 = {
	lualine_a = { "mode" },
	lualine_b = { "" },
	lualine_c = { { "filetype", icon_only = true }, { "filename", path = 1 } },
	lualine_x = { "encoding", "fileformat", "filetype" },
	lualine_y = { "filesize", "progress" },
	lualine_z = { "location" },
}

vim.keymap.set({ "n" }, "!", function()
	local lualine_require = require("lualine_require")
	local modules = lualine_require.lazy_require({ config_module = "lualine.config" })
	local utils = require("lualine.utils.utils")

	local current_config = modules.config_module.get_config()
	if vim.inspect(current_config.sections) == vim.inspect(sections_1) then
		current_config.sections = utils.deepcopy(sections_2)
	else
		current_config.sections = utils.deepcopy(sections_1)
	end
	require("lualine").setup(current_config)
end, { noremap = true, silent = true })

local colors = {
	-- onedark
	-- blue = '#61afef',
	-- green = '#98c379',
	-- purple = '#c678dd',
	-- red1 = '#e06c75',
	-- red2 = '#be5046',
	-- yellow = '#e5c07b',
	-- fg = '#abb2bf',
	-- bg = '#282c34',
	-- gray1 = '#5c6370',
	-- gray2 = '#2c323d',
	-- gray3 = '#3e4452'
	-- nordfox
	black = "#3b4252",
	red = "#bf616a",
	green = "#a3be8c",
	yellow = "#ebcb8b",
	blue = "#81a1c1",
	magenta = "#b48ead",
	cyan = "#88c0d0",
	white = "#e5e9f0",
	foreground = "#b9bfca",
	background = "#2e3440",
}

local terminal_status_color = function(status)
	local mode_colors = {
		Running = colors.yellow,
		Finished = colors.magenta,
		Success = colors.blue,
		Error = colors.red,
		Command = colors.green,
	}

	return mode_colors[status]
end

local get_exit_status = function()
	local ln = vim.api.nvim_buf_line_count(0)
	while ln >= 1 do
		local l = vim.api.nvim_buf_get_lines(0, ln - 1, ln, true)[1]
		ln = ln - 1
		local exit_code = string.match(l, "^%[Process exited ([0-9]+)%]$")
		if exit_code ~= nil then
			return tonumber(exit_code)
		end
	end
end

local terminal_status = function()
	if
		vim.api.nvim_exec2(
			[[echo trim(execute("filter /" . escape(nvim_buf_get_name(bufnr()), '~/') . "/ ls! uaF"))]],
			{ output = true }
		).output ~= ""
	then
		local result = get_exit_status()
		if result == nil then
			return "Finished"
		elseif result == 0 then
			return "Success"
		elseif result >= 1 then
			return "Error"
		end
		return "Finished"
	end
	if
		vim.api.nvim_exec2(
			[[echo trim(execute("filter /" . escape(nvim_buf_get_name(bufnr()), '~/') . "/ ls! uaR"))]],
			{ output = true }
		).output ~= ""
	then
		return "Running"
	end
	return "Command"
end

local function get_terminal_status()
	if vim.bo.buftype ~= "terminal" then
		return ""
	end
	local status = terminal_status()
	vim.api.nvim_command(
		"hi LualineToggleTermStatus guifg=" .. colors.background .. " guibg=" .. terminal_status_color(status)
	)
	return status
end

local function toggleterm_statusline()
	return "ToggleTerm #" .. vim.b.toggle_number
end

local my_toggleterm = {
	sections = {
		lualine_a = { toggleterm_statusline },
		lualine_z = { { get_terminal_status, color = "LualineToggleTermStatus" } },
	},
	filetypes = { "toggleterm" },
}

local my_extension = {
	sections = { lualine_b = { "filetype" } },
	filetypes = { "packager", "vista", "NvimTree", "coc-explorer" },
}

require("lualine").setup({
	options = {
		icons_enabled = true,
		theme = "nightfox",
		component_separators = { left = "", right = "" },
		section_separators = { left = "", right = "" },
		disabled_filetypes = {},
		always_divide_middle = true,
		globalstatus = true,
	},
	sections = sections_1,
	inactive_sections = {
		lualine_a = { "mode" },
		lualine_b = {},
		lualine_c = { "filename" },
		lualine_x = { "location" },
		lualine_y = {},
		lualine_z = {},
	},
	tabline = {},
	extensions = { "quickfix", my_toggleterm, "symbols-outline", my_extension },
})
