local group_name = "vimrc_vimrc"
vim.api.nvim_create_augroup(group_name, { clear = true })

vim.api.nvim_create_autocmd("QuickfixCmdPost", {
	group = group_name,
	pattern = { "make", "grep", "grepadd", "vimgrep", "vimgrepadd" },
	callback = function()
		vim.cmd.cwin()
	end,
})
vim.api.nvim_create_autocmd("QuickfixCmdPost", {
	group = group_name,
	pattern = { "lmake", "lgrep", "lgrepadd", "lvimgrep", "lvimgrepadd" },
	callback = function()
		vim.cmd.lwin()
	end,
})
vim.api.nvim_create_autocmd("FileType", {
	group = group_name,
	pattern = "qf",
	callback = function()
		vim.wo.wrap = true
	end,
})
-- Pin panel buffers to their windows so :bnext/:edit etc. don't replace them.
-- Not help: 'winfixbuf' makes :help inside a help window fail (E1513).
local fixbuf_filetypes = {
	qf = true,
	OverseerList = true,
	["dap-repl"] = true,
}
vim.api.nvim_create_autocmd({ "FileType", "BufWinEnter" }, {
	group = group_name,
	callback = function(args)
		if not fixbuf_filetypes[vim.bo[args.buf].filetype] then
			return
		end
		for _, win in ipairs(vim.fn.win_findbuf(args.buf)) do
			vim.wo[win].winfixbuf = true
		end
	end,
})

-- Color the cursor line number by mode (replaces mawkler/modicator.nvim)
-- Colors come from lualine's mode section (lualine_a_<mode>), as modicator's lualine integration did.
vim.o.cursorline = true -- cursorlineopt=number (display.lua): only the number is highlighted
local mode_groups = {
	n = "normal",
	i = "insert",
	v = "visual",
	V = "visual",
	["\22"] = "visual",
	s = "visual",
	S = "visual",
	["\19"] = "visual",
	R = "replace",
	c = "command",
	t = "terminal",
}
local function color_cursorline_nr()
	local group = "lualine_a_" .. (mode_groups[vim.fn.mode():sub(1, 1)] or "normal")
	local hl = vim.api.nvim_get_hl(0, { name = group, link = false })
	if hl.bg then
		vim.api.nvim_set_hl(0, "CursorLineNr", { fg = hl.bg, bold = true })
	end
end
vim.api.nvim_create_autocmd({ "ModeChanged", "ColorScheme", "VimEnter" }, {
	group = group_name,
	callback = color_cursorline_nr,
})

-- Highlight the current window's separators (replaces nvim-zh/colorful-winsep.nvim).
-- A window owns the separator on its right (and below it with laststatus=3).
local active_sep = "WinSeparator:WinSeparatorActive"
local function set_active_separator_hl()
	vim.api.nvim_set_hl(0, "WinSeparatorActive", { link = "Special", default = true })
end
set_active_separator_hl()
vim.api.nvim_create_autocmd("ColorScheme", {
	group = group_name,
	callback = set_active_separator_hl,
})
vim.api.nvim_create_autocmd({ "WinEnter", "BufWinEnter", "VimEnter" }, {
	group = group_name,
	callback = function()
		local cur = vim.api.nvim_get_current_win()
		for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
			if vim.api.nvim_win_get_config(win).relative == "" then
				local parts = vim.tbl_filter(function(p)
					return p ~= "" and p ~= active_sep
				end, vim.split(vim.wo[win].winhighlight, ",", { plain = true }))
				if win == cur then
					table.insert(parts, active_sep)
				end
				vim.wo[win].winhighlight = table.concat(parts, ",")
			end
		end
	end,
})

vim.api.nvim_create_autocmd("BufWritePost", {
	group = group_name,
	callback = function(args)
		local first_line = vim.api.nvim_buf_get_lines(args.buf, 0, 1, false)[1] or ""
		if not first_line:match("^#!%s*/%S+") then
			return
		end

		-- Leave executable files and files with special permission bits alone.
		local stat = vim.uv.fs_stat(args.file)
		if not stat or stat.type ~= "file" or bit.band(stat.mode, tonumber("7111", 8)) ~= 0 then
			return
		end

		-- Copy each read bit to its corresponding execute bit.
		local execute = bit.rshift(bit.band(stat.mode, tonumber("444", 8)), 2)
		vim.uv.fs_chmod(args.file, bit.bor(stat.mode, execute))
	end,
})
vim.api.nvim_create_autocmd("CmdwinEnter", {
	group = group_name,
	callback = function()
		vim.cmd.startinsert()
	end,
})
-- Check timestamp more for 'autoread'.
vim.api.nvim_create_autocmd({ "WinEnter", "FocusGained" }, {
	group = group_name,
	callback = function()
		if vim.api.nvim_buf_get_name(0) ~= "[Command Line]" then
			vim.cmd.checktime()
		end
	end,
})
vim.api.nvim_create_autocmd("TextYankPost", {
	group = group_name,
	callback = function()
		vim.hl.on_yank({
			higroup = (vim.fn.hlexists("HighlightedyankRegion") > 0 and "HighlightedyankRegion" or "Visual"),
			timeout = 200,
		})
	end,
})
local keep_cursor_yank = nil
vim.keymap.set({ "n" }, "gy", function()
	keep_cursor_yank = {
		buf = vim.api.nvim_get_current_buf(),
		pos = vim.api.nvim_win_get_cursor(0),
	}
	return "y"
end, { noremap = true, silent = true, expr = true })
vim.api.nvim_create_autocmd("TextYankPost", {
	group = group_name,
	callback = function()
		if vim.v.event.operator == "y" and keep_cursor_yank then
			if keep_cursor_yank.buf == vim.api.nvim_get_current_buf() then
				local max_line = vim.api.nvim_buf_line_count(0)
				local pos = keep_cursor_yank.pos
				vim.api.nvim_win_set_cursor(0, { math.min(pos[1], max_line), pos[2] })
			end
			keep_cursor_yank = nil
		end
	end,
})
vim.api.nvim_create_autocmd("ModeChanged", {
	group = group_name,
	pattern = "no*:n",
	callback = function()
		if keep_cursor_yank then
			vim.schedule(function()
				keep_cursor_yank = nil
			end)
		end
	end,
})
vim.api.nvim_create_autocmd({ "BufWinEnter", "WinEnter" }, {
	group = group_name,
	callback = function()
		if vim.bo.buftype == "prompt" and vim.bo.filetype ~= "snacks_picker_input" then
			vim.keymap.set("i", "<C-j>", "<Esc><C-w>j", { noremap = true, silent = true, buffer = true })
			vim.keymap.set("i", "<C-k>", "<Esc><C-w>k", { noremap = true, silent = true, buffer = true })
			vim.keymap.set("i", "<C-h>", "<Esc><C-w>h", { noremap = true, silent = true, buffer = true })
			vim.keymap.set("i", "<C-l>", "<Esc><C-w>l", { noremap = true, silent = true, buffer = true })
		end
	end,
})
vim.api.nvim_create_autocmd("BufWritePre", {
	group = group_name,
	callback = function()
		local function auto_mkdir(dir, force)
			if not dir or string.len(dir) == 0 then
				return
			end
			local stats = vim.uv.fs_stat(dir)
			local is_directory = (stats and stats.type == "directory") or false
			if string.match(dir, "^%w+://") or is_directory or string.match(dir, "^suda:") then
				return
			end
			if not force then
				vim.fn.inputsave()
				local result = vim.fn.input(string.format('"%s" does not exist. Create? [y/N]', dir), "")
				vim.fn.inputrestore()
				if result:lower() ~= "y" then
					print("Canceled")
					return
				end
			end
			vim.fn.mkdir(dir, "p")
		end

		auto_mkdir(vim.fn.expand("<afile>:p:h"), vim.v.cmdbang == 1)
	end,
})
vim.api.nvim_create_autocmd("FileType", {
	group = group_name,
	pattern = "gitcommit",
	callback = function()
		vim.cmd.startinsert()
	end,
})
-- https://github.com/vim/vim/pull/9531
-- Keep Select-mode replacements (e.g. LuaSnip placeholders) from overwriting the clipboard
vim.api.nvim_create_autocmd("ModeChanged", {
	group = group_name,
	pattern = "*:s",
	callback = function()
		vim.o.clipboard = ""
	end,
})
vim.api.nvim_create_autocmd("ModeChanged", {
	group = group_name,
	pattern = "s:*",
	callback = function()
		if vim.fn.has("clipboard") == 1 then
			vim.o.clipboard = "unnamedplus,unnamed"
		end
	end,
})

-- cd to the project root of the entered file (replaces nvim-rooter.lua)
vim.api.nvim_create_autocmd("BufEnter", {
	group = group_name,
	nested = true,
	callback = function(args)
		if vim.g.SessionLoad == 1 or vim.bo[args.buf].buftype ~= "" then
			return
		end
		local root = vim.fs.root(args.buf, { ".git", ".hg", ".svn" })
		if root and root ~= vim.fn.getcwd() then
			vim.api.nvim_set_current_dir(root)
		end
	end,
})

-- 'backupskip' does not cover undo files.
vim.api.nvim_create_autocmd("BufWritePre", {
	group = group_name,
	pattern = vim.opt.backupskip:get(),
	command = "setlocal noundofile",
})

-- https://www.reddit.com/r/neovim/comments/wlkq0e/neovim_configuration_to_backup_files_with/
-- Add timestamp as extension for backup files
vim.api.nvim_create_autocmd("BufWritePre", {
	group = group_name,
	desc = "Add timestamp to backup extension",
	callback = function()
		vim.opt.backupext = "-" .. os.date("%Y%m%d%H%M")
	end,
})

-- Format on save via LSP (prefers dprint LSP when attached, falls back to other LSPs)
local ignore_format_filetypes = { sql = true, java = true }
vim.api.nvim_create_autocmd("BufWritePre", {
	group = group_name,
	desc = "Format buffer on save via LSP",
	callback = function(args)
		local bufnr = args.buf
		if ignore_format_filetypes[vim.bo[bufnr].filetype] then
			return
		end
		if vim.g.disable_autoformat or vim.b[bufnr].disable_autoformat then
			return
		end
		if vim.api.nvim_buf_get_name(bufnr):match("/node_modules/") then
			return
		end
		local clients = vim.lsp.get_clients({ bufnr = bufnr, method = "textDocument/formatting" })
		if #clients == 0 then
			return
		end
		local has_dprint = vim.iter(clients):any(function(c)
			return c.name == "dprint"
		end)
		vim.lsp.buf.format({
			bufnr = bufnr,
			timeout_ms = 3000,
			filter = has_dprint and function(c)
				return c.name == "dprint"
			end or nil,
		})
	end,
})
