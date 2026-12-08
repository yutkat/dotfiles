local ignore_buftype = { "quickfix", "nofile", "help", "prompt" }
local ignore_filetype = { "gitcommit", "gitrebase", "svn", "hgcommit" }

local function run()
	if vim.tbl_contains(ignore_buftype, vim.bo.buftype) then
		return
	end

	-- If a line has already been specified on the command line, we are done
	--   nvim file +num
	if vim.fn.line(".") > 1 then
		return
	end

	local last_line = vim.fn.line([['"]])
	local buff_last_line = vim.fn.line("$")

	-- If the last line is set and the less than the last line in the buffer
	if last_line > 0 and last_line <= buff_last_line then
		local win_last_line = vim.fn.line("w$")
		local win_first_line = vim.fn.line("w0")
		-- Check if the last line of the buffer is the same as the win
		if win_last_line == buff_last_line then
			-- Set line to last line edited
			vim.cmd.normal({ [[g`"]], bang = true })
			-- Try to center
		elseif buff_last_line - last_line > ((win_last_line - win_first_line) / 2) - 1 then
			vim.cmd.normal({ [[g`"zz]], bang = true })
		else
			vim.cmd.normal({ [[G'"]] .. vim.keycode("<C-e>"), bang = true })
		end
	end
end

-- Only on read: BufEnter/BufWinEnter would jump again whenever a buffer is revisited at line 1
local group = vim.api.nvim_create_augroup("nvim-lastplace", {})
vim.api.nvim_create_autocmd("BufReadPost", {
	group = group,
	callback = run,
})

-- filetype is still empty at BufReadPost (filetypedetect runs later), so reset on FileType instead
vim.api.nvim_create_autocmd("FileType", {
	group = group,
	pattern = ignore_filetype,
	callback = function()
		vim.api.nvim_win_set_cursor(0, { 1, 0 })
	end,
})
