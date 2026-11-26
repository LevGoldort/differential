#!/usr/bin/env bash
# Status line: session name · dir · model · ctx % (yellow >=40, red >=50)
input=$(cat)
command -v jq >/dev/null 2>&1 || { echo "statusline: jq missing"; exit 0; }

# \x1f, not tab: read collapses consecutive whitespace separators, shifting empty fields.
IFS=$'\x1f' read -r name dir model pct sid < <(
  printf '%s' "$input" | jq -r '[
    (.session_name // ""),
    (.workspace.current_dir // .cwd // ""),
    (.model.display_name // ""),
    (.context_window.used_percentage // "" | tostring),
    (.session_id // "")
  ] | map(gsub("[\u001f\n]"; " ")) | join("\u001f")'
)

parts=()
[ -n "$name" ] && parts+=("$name")
[ -n "$dir" ] && parts+=("${dir##*/}")
[ -n "$model" ] && parts+=("$model")

if [ -n "$pct" ]; then
  n=${pct%.*}; n=${n:-0}
  if [ "$n" -ge 50 ]; then c=$'\033[31m'
  elif [ "$n" -ge 40 ]; then c=$'\033[33m'
  else c=''; fi
  parts+=("${c}ctx ${n}%"$'\033[0m')
fi

# Per-session context for the orchestrator: ~/.claude/ctx/<name> = "<pct> <epoch> <sessionId>".
if [ -n "$name" ] && [ -n "$sid" ]; then
  ctx="$HOME/.claude/ctx"; f="$ctx/${name//\//_}"
  mkdir -p "$ctx" 2>/dev/null
  printf '%s %s %s\n' "${n:-0}" "$(date +%s)" "$sid" > "$f.$$" 2>/dev/null && mv -f "$f.$$" "$f" 2>/dev/null
fi

out=""
for p in "${parts[@]}"; do out+="${out:+ · }$p"; done
printf '%s' "$out"
