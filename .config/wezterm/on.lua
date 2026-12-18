local wezterm = require("wezterm")
local utils = require("utils")
local keybinds = require("keybinds")
local scheme = wezterm.get_builtin_color_schemes()["nord"]
local act = wezterm.action
local bell_indicator = wezterm.plugin.require("https://github.com/yutkat/tab-bell-indicator.wezterm")
local agents = require("ai_agents")

local function display_title(title)
	return agents.clean_title and agents.clean_title(title) or title
end

local function find_mux_tab(tab_id)
	for _, gui_win in ipairs(wezterm.gui.gui_windows()) do
		for _, mux_tab in ipairs(gui_win:mux_window():tabs()) do
			if mux_tab:tab_id() == tab_id then
				return mux_tab
			end
		end
	end
	return nil
end

---@diagnostic disable-next-line: unused-local
local function create_tab_title(tab, tabs, panes, config, hover, max_width)
	local user_title = tab.tab_title
	if not user_title or user_title == "" then
		user_title = tab.active_pane.user_vars.panetitle
	end
	if user_title ~= nil and #user_title > 0 then
		return { { Text = wezterm.truncate_right(tab.tab_index + 1 .. ":" .. user_title, max_width) } }
	end

	local copy_mode, n = string.gsub(tab.active_pane.title, "(.+) mode: .*", "%1", 1)
	if copy_mode == nil or n == 0 then
		copy_mode = ""
	else
		copy_mode = copy_mode .. ": "
	end

	local prefix = copy_mode .. tab.tab_index + 1 .. ":"
	local prefix_width = #prefix
	local active_title = wezterm.truncate_right(display_title(tab.active_pane.title), max_width - prefix_width)

	local function styled_title(title)
		local app, content = title:match("^([^:]+):(.+)$")
		if app then
			return {
				{ Attribute = { Intensity = "Bold" } },
				{ Text = app .. ":" },
				{ Attribute = { Intensity = "Normal" } },
				{ Text = content },
				{ Attribute = { Intensity = "Normal" } },
			}
		end
		return { { Text = title } }
	end

	if #panes <= 1 then
		local segments = { { Text = prefix } }
		for _, s in ipairs(styled_title(active_title)) do
			table.insert(segments, s)
		end
		return segments
	end

	local inactive_title = nil
	local mux_tab = find_mux_tab(tab.tab_id)
	if mux_tab then
		for _, info in ipairs(mux_tab:panes_with_info()) do
			if info.pane:pane_id() ~= tab.active_pane.pane_id then
				local remaining = max_width - prefix_width - wezterm.column_width(active_title) - 1
				if remaining > 0 then
					inactive_title = wezterm.truncate_right(display_title(info.pane:get_title()), remaining)
				end
				break
			end
		end
	end

	local segments = { { Text = prefix } }
	for _, s in ipairs(styled_title(active_title)) do
		table.insert(segments, s)
	end
	if inactive_title and inactive_title ~= "" then
		table.insert(segments, { Text = "|" })
		table.insert(segments, { Attribute = { Italic = true } })
		table.insert(segments, { Attribute = { Intensity = "Half" } })
		table.insert(segments, { Text = inactive_title })
		table.insert(segments, { Attribute = { Intensity = "Normal" } })
		table.insert(segments, { Attribute = { Italic = false } })
	end
	return segments
end

---------------------------------------------------------------
--- wezterm on
---------------------------------------------------------------
wezterm.on("format-tab-title", function(tab, tabs, panes, config, hover, max_width)
	local marker = bell_indicator.marker(tab)
	local title_segments = create_tab_title(tab, tabs, panes, config, hover, max_width)

	local solid_left_arrow = utf8.char(0x2590)
	local solid_right_arrow = utf8.char(0x258c)
	-- https://github.com/wez/wezterm/issues/807
	-- local edge_background = scheme.background
	-- https://github.com/wez/wezterm/blob/61f01f6ed75a04d40af9ea49aa0afe91f08cb6bd/config/src/color.rs#L245
	local edge_background = "#2e3440"
	local background = scheme.ansi[1]
	local foreground = scheme.ansi[5]

	if tab.is_active then
		background = scheme.brights[1]
		foreground = scheme.brights[8]
	elseif hover then
		background = scheme.cursor_bg
		foreground = scheme.cursor_fg
	end
	local edge_foreground = background

	local result = {
		{ Background = { Color = edge_background } },
		{ Foreground = { Color = edge_foreground } },
		{ Text = solid_left_arrow },
		{ Background = { Color = background } },
		{ Foreground = { Color = foreground } },
		{ Text = marker },
	}
	for _, segment in ipairs(title_segments) do
		table.insert(result, segment)
	end
	table.insert(result, { Attribute = { Intensity = "Normal" } })
	table.insert(result, { Attribute = { Italic = false } })
	table.insert(result, { Background = { Color = edge_background } })
	table.insert(result, { Foreground = { Color = edge_foreground } })
	table.insert(result, { Text = solid_right_arrow })
	return result
end)

-- https://github.com/wez/wezterm/issues/1680
-- Panes started by `wezterm ssh` (see function.zsh) set production=1. Override
-- only once: this runs on every status update and each override reloads config.
local function update_window_background(window, pane)
	local is_prod = pane:get_user_vars().production == "1"
	local overrides = window:get_config_overrides() or {}
	if is_prod then
		if overrides.color_scheme == "OneHalfDark" then
			return
		end
		overrides.color_scheme = "OneHalfDark"
		window:set_config_overrides(overrides)
	elseif overrides.color_scheme == "OneHalfDark" then
		overrides.color_scheme = nil
		window:set_config_overrides(overrides)
	end
end

---@diagnostic disable-next-line: unused-function, unused-local
local function update_tmux_style_tab(window, pane)
	local cwd_uri = pane:get_current_working_dir()
	---@diagnostic disable-next-line: unused-local
	local hostname, cwd = utils.split_from_url(cwd_uri)
	return {
		{ Attribute = { Underline = "Single" } },
		{ Attribute = { Italic = true } },
		{ Text = hostname },
	}
end

---@diagnostic disable-next-line: unused-local
local function update_ssh_status(window, pane)
	local text = pane:get_domain_name()
	if text == "local" then
		text = ""
	end
	return {
		{ Attribute = { Italic = true } },
		{ Text = text .. " " },
	}
end

---@diagnostic disable-next-line: unused-function, unused-local
local function display_ime_on_right_status(window, pane)
	local compose = window:composition_status()
	if compose then
		compose = "COMPOSING: " .. compose
	end
	window:set_right_status(compose)
end

---@diagnostic disable-next-line: unused-local
local function display_copy_mode(window, pane)
	local name = window:active_key_table()
	if name then
		name = "Mode: " .. name
	end
	return { { Attribute = { Italic = false } }, { Text = name or "" } }
end

local function display_tmux_mode(window)
	local o = window:get_config_overrides() or {}
	local enabled = (o.window_background_opacity == nil)

	return {
		{ Text = enabled and "" or " tmux-keybind:OFF " },
	}
end

local function display_zoom_mode(window, pane)
	local tab = window:active_tab()
	local pane_id = pane:pane_id()
	local mode = ""
	for _, info in ipairs(tab:panes_with_info()) do
		if info.pane:pane_id() == pane_id and info.is_zoomed then
			mode = "Mode: Zoom"
		end
	end
	return { { Attribute = { Italic = false } }, { Text = mode } }
end

wezterm.on("update-right-status", function(window, pane)
	-- local tmux = update_tmux_style_tab(window, pane)
	local ssh = update_ssh_status(window, pane)
	local copy_mode = display_copy_mode(window, pane)
	update_window_background(window, pane)
	local status = utils.merge_lists(ssh, copy_mode)
	local tmux = display_tmux_mode(window)
	status = utils.merge_lists(status, tmux)
	local zoom = display_zoom_mode(window, pane)
	status = utils.merge_lists(status, zoom)

	local agent_summary = agents.summary()
	if agent_summary ~= "" then
		status = utils.merge_lists(status, { { Text = " " .. agent_summary .. " " } })
	end
	local usage = agents.usage and agents.usage() or ""
	if usage ~= "" then
		local separator = agent_summary ~= "" and "│ " or ""
		table.insert(status, { Text = separator .. usage .. " " })
	end

	local workspace_name = window:active_workspace()
	if workspace_name ~= "default" then
		local workspace_table = {
			{ Text = " " .. workspace_name .. " " },
		}
		status = utils.merge_lists(status, workspace_table)
	end

	window:set_right_status(wezterm.format(status))
end)

---@diagnostic disable-next-line: unused-local
wezterm.on("toggle-tmux-keybinds", function(window, pane)
	local overrides = window:get_config_overrides() or {}
	if not overrides.window_background_opacity then
		overrides.window_background_opacity = 0.85
		overrides.keys = keybinds.default_keybinds
	else
		overrides.window_background_opacity = nil
		overrides.keys = utils.merge_lists(keybinds.default_keybinds, keybinds.tmux_keybinds)
	end
	window:set_config_overrides(overrides)
end)

local io = require("io")
local os = require("os")

wezterm.on("trigger-nvim-with-scrollback", function(window, pane)
	local scrollback = pane:get_lines_as_text()
	local name = os.tmpname()
	local f = io.open(name, "w+")
	if f == nil then
		return
	end
	f:write(scrollback)
	f:flush()
	f:close()
	local xdg_data_home = os.getenv("XDG_DATA_HOME") or (os.getenv("HOME") .. "/.local/share")
	window:perform_action(
		act({
			SpawnCommandInNewTab = {
				-- GUI-launched wezterm lacks the shell's PATH, so use mise's shim
				args = { xdg_data_home .. "/mise/shims/nvim", name },
			},
		}),
		pane
	)
	wezterm.sleep_ms(1000)
	os.remove(name)
end)

-- https://github.com/wez/wezterm/issues/2979#issuecomment-1447519267
local hacky_user_commands = {
	---@diagnostic disable-next-line: unused-local
	["scroll-up"] = function(window, pane, cmd_context)
		window:perform_action(wezterm.action({ ScrollByPage = -1 }), pane)
		-- wezterm.action({ ScrollByPage = -1 })
	end,
	---@diagnostic disable-next-line: unused-local
	["scroll-down"] = function(window, pane, cmd_context)
		window:perform_action(wezterm.action({ ScrollByPage = 1 }), pane)
	end,
}

wezterm.on("user-var-changed", function(window, pane, name, value)
	if name == "hacky-user-command" then
		local ok, cmd_context = pcall(wezterm.json_parse, value)
		if ok and type(cmd_context) == "table" and hacky_user_commands[cmd_context.cmd] then
			hacky_user_commands[cmd_context.cmd](window, pane, cmd_context)
		end
		return
	end
end)
