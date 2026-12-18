local wezterm = require("wezterm")

-- Shared instance: on.lua and keybinds.lua both require this, so setup runs once and there is one
-- state table and one update-status handler.
local agents = wezterm.plugin.require("https://github.com/yutkat/ai-agents.wezterm")

agents.setup({
	backgrounds = { claude = "#3b332e", codex = "#2d3838", antigravity = "#2d3346" },
	wrappers = { ["agent-run"] = true },
	open_review = function(window, root)
		local _, pane = window:mux_window():spawn_tab({
			domain = { DomainName = "local" },
			cwd = root,
			args = { "zsh", "-ic", "vc" },
			set_environment_variables = { WEZTERM_AGENT_REVIEW = root },
		})
		return pane
	end,
})

return agents
