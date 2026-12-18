#!/usr/bin/env bash
# Share usage with WezTerm while keeping the CLI's Oh My Posh status line.
set -eu

args=("$1" --config "$HOME/.config/oh-my-posh/agent.omp.json")
if [[ -z ${WEZTERM_AGENT_PID:-} || ! -c ${WEZTERM_AGENT_TTY:-} || ! -w $WEZTERM_AGENT_TTY ]]; then
	exec oh-my-posh "${args[@]}"
fi

input=$(cat)
report=$(jq -r --arg pid "$WEZTERM_AGENT_PID" '
	def window($label):
		select(.used_percentage | type == "number") |
		{label: $label, used: .used_percentage, reset: .resets_at};
	{
		pid: $pid,
		context: .context_window.used_percentage,
		limits: [
			(.rate_limits.five_hour | window("5h")),
			(.rate_limits.seven_day | window("7d")),
			((.quota // {}) | to_entries[] |
				select(.value.disabled != true and (.value.remaining_fraction | type == "number")) |
				{label: .key, used: (1 - .value.remaining_fraction) * 100,
				 reset: ((.value.reset_time | fromdateiso8601?) //
					(.value.reset_in_seconds | numbers | now + .) // null)})
		]
	} | @base64
' <<<"$input") || report=""
if [ -n "$report" ]; then
	printf '\033]1337;SetUserVar=ai_agent_usage=%s\007' "$report" >"$WEZTERM_AGENT_TTY" || true
fi
exec oh-my-posh "${args[@]}" <<<"$input"
