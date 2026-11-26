#!/bin/bash
# Reports this session's state to Warp's vertical tabs (badge when it waits for input) via the
# warp://cli-agent OSC 777 protocol; Claude Code writes the sequence to its own terminal.
event="$1"
[ -n "$WARP_CLI_AGENT_PROTOCOL_VERSION" ] && command -v jq >/dev/null || exit 0
input=$(cat)

case "$event" in
  notification)
    case "$(jq -r '.notification_type // ""' <<<"$input")" in
      permission_prompt) event=permission_request ;;
      idle_prompt|agent_needs_input) event=idle_prompt ;;
      *) exit 0 ;;
    esac ;;
  session_start|prompt_submit|tool_complete|stop) ;;
  *) exit 0 ;;
esac

body=$(jq -c --arg event "$event" '{
  v: 1, agent: "claude", event: $event,
  session_id: (.session_id // ""), cwd: (.cwd // ""),
  project: ((.cwd // "") | split("/") | last),
  summary: ((.message // "") | .[0:120])
}' <<<"$input") || exit 0

jq -nc --arg seq "$(printf '\033]777;notify;warp://cli-agent;%s\007' "$body")" '{terminalSequence: $seq}'
