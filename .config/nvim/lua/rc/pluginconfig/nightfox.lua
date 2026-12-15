local nightfox = require("nightfox")
nightfox.setup({
	options = {
		dim_inactive = true, -- Non focused panes set to alternative background
	},
	groups = {
		nordfox = {
			TabLineSel = { fg = "bg0", bg = "palette.cyan", style = "bold" },
			TabLineIndexSel = { link = "TabLineSel" },
			TabLineModifiedSel = { fg = "bg0", bg = "diag.warn", style = "bold" },
			TabLineIndexModifiedSel = { link = "TabLineModifiedSel" },
			TabLineDividerModifiedSel = { link = "TabLineModifiedSel" },
		},
	},
})
vim.cmd.colorscheme("nordfox")
