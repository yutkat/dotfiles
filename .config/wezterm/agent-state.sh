#!/usr/bin/env bash
# Report only the main agent's state. Never forward hook input to the terminal.
set -eu

[[ -n ${WEZTERM_AGENT_PID:-} && -c ${WEZTERM_AGENT_TTY:-} && -w $WEZTERM_AGENT_TTY ]] || exit 0

report=$(jq -r --arg pid "$WEZTERM_AGENT_PID" '
	select(.agent_id == null) |
	(if .hook_event_name == "PermissionRequest" or .hook_event_name == "Notification" then "waiting"
	 elif .hook_event_name == "Stop" then "done"
	 elif .hook_event_name == "StopFailure" then "failed"
	 elif .hook_event_name == "Interrupt" then "interrupted"
	 elif .hook_event_name == "PostModelRequest" then
	   if .status == "failed" then "failed"
	   elif .status == "cancelled" then "interrupted"
	   else "busy" end
	 elif .hook_event_name == "UserPromptSubmit" or .hook_event_name == "PostToolUse" or .hook_event_name == "PostToolUseFailure" then "busy"
	 else empty end) |
	($pid + ":" + .) | @base64
') || exit 0
if [ -n "$report" ]; then
	printf '\033]1337;SetUserVar=ai_agent_state=%s\007' "$report" >"$WEZTERM_AGENT_TTY" || true
fi
