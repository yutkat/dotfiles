local wezterm = require("wezterm")

-- Shared instance: on.lua and keybinds.lua both require this, so setup runs once and there is one
-- state table and one update-status handler.
local agents = wezterm.plugin.require("https://github.com/yutkat/ai-agents.wezterm")

-- Hyprland cannot distinguish windows of the same WezTerm process by PID.
wezterm.on("format-window-title", function(tab)
	if tab.window_title:match("^wezterm%-focus%-%d+%-%d+$") then
		return tab.window_title
	end
end)

local function focus_window(window)
	local pid = wezterm.procinfo.pid()
	if #wezterm.gui.gui_windows() == 1 then
		wezterm.background_child_process({ "hyprctl", "dispatch", ('hl.dsp.focus({ window = "pid:%d" })'):format(pid) })
		return
	end

	local title = window:get_title()
	local marker = ("wezterm-focus-%d-%d"):format(pid, window:window_id())
	window:set_title(marker)
	local focus = ('hl.dispatch(hl.dsp.focus({ window = assert(hl.get_window("title:^%s$")) }))'):format(marker)
	-- Wait for the compositor to receive the temporary title.
	for _ = 1, 20 do
		wezterm.sleep_ms(50)
		if wezterm.run_child_process({ "hyprctl", "eval", focus }) then
			break
		end
	end
	window:set_title(title)
end

local function notify(pane, message)
	-- Wait for the action outside the scan so other agents can still notify.
	wezterm.time.call_after(0, function()
		local ok, action = wezterm.run_child_process({
			"notify-send",
			"--app-name=wezterm",
			"--action=default=Focus pane",
			"ai-agents",
			-- Keep Dunst from merging identical messages from different panes.
			message .. "  #" .. pane:pane_id(),
		})
		if not ok or not action:match("^default%s*$") then
			return
		end

		local window = pane:window()
		if not window then
			return
		end
		local workspace = window:get_workspace()
		if workspace ~= wezterm.mux.get_active_workspace() then
			wezterm.mux.set_active_workspace(workspace)
		end
		pane:activate()
		focus_window(window)
	end)
end

agents.setup({
	notify = os.getenv("HYPRLAND_INSTANCE_SIGNATURE") and notify or true,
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
