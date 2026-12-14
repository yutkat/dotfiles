vim.api.nvim_create_user_command("ToggleRelativeNumber", function()
	vim.wo.relativenumber = not vim.wo.relativenumber
	vim.wo.number = true
end, { force = true })
