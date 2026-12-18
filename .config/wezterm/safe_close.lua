local wezterm = require("wezterm")
local act = wezterm.action
local agents = require("ai_agents")

local M = {}

-- Closing a pane while a coding agent runs kills it with SIGHUP mid-turn (a tool call or file edit
-- can be cut off) and has left the shell that started it orphaned. Send its exit command first,
-- wait for it to quit, then close as before.
-- Set to false to make the keys close directly without sending the agent's exit command.
local ENABLED = true
local EXIT_TIMEOUT_MS = 5000
local POLL_MS = 100
local EXIT_COMMANDS = { claude = "/exit", codex = "/quit", agy = "/exit" }

local function request_exit(window, pane, command)
	-- Ctrl+C clears typed input or interrupts a running turn; typed text sent too fast reads as a
	-- paste, so Enter follows separately.
	window:perform_action(act.SendKey({ key = "c", mods = "CTRL" }), pane)
	wezterm.sleep_ms(300)
	window:perform_action(act.SendString(command), pane)
	wezterm.sleep_ms(200)
	window:perform_action(act.SendKey({ key = "Enter" }), pane)
end

local function exit_agent_panes(window, panes)
	if not ENABLED or not agents.foreground_agent then
		return
	end
	local pending = {}
	for _, p in ipairs(panes) do
		local agent = agents.foreground_agent(p)
		local command = agent and EXIT_COMMANDS[agent.process]
		if command then
			request_exit(window, p, command)
			table.insert(pending, p)
		end
	end
	local waited = 0
	while #pending > 0 and waited < EXIT_TIMEOUT_MS do
		wezterm.sleep_ms(POLL_MS)
		waited = waited + POLL_MS
		local still = {}
		for _, p in ipairs(pending) do
			if agents.foreground_agent(p) then
				table.insert(still, p)
			end
		end
		pending = still
	end
end

M.close_tab = wezterm.action_callback(function(window, pane)
	exit_agent_panes(window, pane:tab():panes())
	window:perform_action(act.CloseCurrentTab({ confirm = true }), pane)
end)

M.close_pane = wezterm.action_callback(function(window, pane)
	exit_agent_panes(window, { pane })
	window:perform_action(act.CloseCurrentPane({ confirm = true }), pane)
end)

return M
