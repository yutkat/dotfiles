local three = require("three")

three.setup({
	windows = { enabled = false },
	projects = { enabled = false },
	bufferline = {
		icon = { dividers = { " ", "" } },
		-- Drop hidden special buffers. Neovim 0.14 rejects the default empty event list.
		events = { "BufHidden", "BufDelete" },
		recency_slots = 0,
		should_display = function(_, buf)
			local name = vim.api.nvim_buf_get_name(buf)
			return vim.bo[buf].filetype ~= "qf"
				and vim.bo[buf].buftype ~= "terminal"
				and name ~= ""
				and name ~= "[No Name]"
				and name ~= "[dap-repl]"
		end,
	},
})

-- three.nvim hardcodes up to ten extra spaces per buffer. Keep spaces inside filenames.
local bufferline = require("three.bufferline")
local render = bufferline.render
function bufferline.render()
	-- Drop the hardcoded cwd label but keep the tab counter shown with multiple tabpages.
	local line = render():gsub("^(%%#TabLineDir#)(.-)(%%#TabLineFill#)", function(dir_hl, label, fill_hl)
		local counter = label:match(" (%d+/%d+) $")
		return (counter and dir_hl .. counter .. " " or "") .. fill_hl
	end, 1)
	line = line:gsub("(%%#TabLineIndex%w*#) +", "%1")
	return (line:gsub("  +(%%#TabLineDivider)", " %1"))
end

local function is_normal_buffer()
	local ft = vim.bo.filetype
	if ft == "qf" or ft == "Vista" or ft == "NvimTree" or ft == "coc-explorer" or ft == "diff" then
		return false
	end
	return vim.bo.buftype == "" or vim.bo.buftype == "terminal"
end

vim.keymap.set("n", "H", function()
	if is_normal_buffer() then
		three.prev({ wrap = true })
	end
end)
vim.keymap.set("n", "L", function()
	if is_normal_buffer() then
		three.next({ wrap = true })
	end
end)

for _, key in ipairs({ "@", "<C-S-h>", "<C-S-F2>" }) do
	vim.keymap.set("n", key, three.move_left, { desc = "Move buffer left" })
end
for _, key in ipairs({ "#", "<C-S-l>", "<C-S-F3>" }) do
	vim.keymap.set("n", key, three.move_right, { desc = "Move buffer right" })
end

vim.keymap.set("n", "<Leader>b", function()
	require("snacks").picker.buffers()
end, { desc = "Buffers" })
for i = 1, 9 do
	vim.keymap.set("n", "<Leader>" .. i, function()
		local count = #three.get_tab_state(0).buffers
		if count > 0 then
			three.jump_to(math.min(i, count))
		end
	end, { desc = "Go to buffer " .. i })
end
