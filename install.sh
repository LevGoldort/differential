#!/usr/bin/env bash
# Sets up the agent team on this Mac. Safe to re-run; --dry-run changes nothing.
#
#   ./install.sh                 interactive install
#   ./install.sh --dry-run       print every step, change nothing
#   ./install.sh --yes           accept defaults and install missing tools without asking
#   ./install.sh --reconfigure   ask the config.json questions again
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DRY=0; YES=0; RECONFIG=0
for a in "$@"; do
  case "$a" in
    --dry-run) DRY=1 ;;
    --yes) YES=1 ;;
    --reconfigure) RECONFIG=1 ;;
    -h|--help) sed -n '2,8p' "$0"; exit 0 ;;
    *) echo "unknown option: $a" >&2; exit 2 ;;
  esac
done

CONFIG="$REPO/config.json"
BIN_DIR="$HOME/bin"
CLAUDE_DIR="$HOME/.claude"
ZSHRC="$HOME/.zshrc"
STATE_DIR="$HOME/.config/agent-team"
SECRETS="$STATE_DIR/secrets.env"
BLOCK_START="# >>> agent-team >>>"
BLOCK_END="# <<< agent-team <<<"
TOOLS=(sprint-team respawn close-session review-pr cuddy masters taub)

say()  { printf '\033[1m==>\033[0m %s\n' "$*"; }
note() { printf '    %s\n' "$*"; }
warn() { printf '\033[33m!!\033[0m %s\n' "$*" >&2; }

# Every change goes through run, so --dry-run prints exactly what would happen.
run() {
  if [ "$DRY" = 1 ]; then printf '    [dry-run] %s\n' "$*"; else "$@"; fi
}

ask_yes() {
  [ "$YES" = 1 ] && return 0
  [ "$DRY" = 1 ] && { note "[dry-run] would ask: $1 [y/N]"; return 1; }
  local r; read -r -p "    $1 [y/N] " r </dev/tty; [[ $r =~ ^[Yy] ]]
}

ask() {
  local prompt=$1 default=$2 r
  if [ "$YES" = 1 ] || [ "$DRY" = 1 ]; then printf '%s' "$default"; return; fi
  read -r -p "    $prompt [$default]: " r </dev/tty
  printf '%s' "${r:-$default}"
}

# ---------- 1. prerequisites ----------

prereqs() {
  say "Prerequisites"
  [ "$(uname)" = Darwin ] || { warn "macOS only"; exit 1; }

  if ! xcode-select -p >/dev/null 2>&1; then
    if ask_yes "Install Xcode Command Line Tools (git, python3)?"; then run xcode-select --install
      note "finish the installer window, then re-run ./install.sh"; exit 0
    else warn "Command Line Tools missing: git and python3 won't work"; fi
  fi

  if ! command -v brew >/dev/null 2>&1; then
    if ask_yes "Install Homebrew (runs the official installer from brew.sh)?"; then
      run /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
      [ -x /opt/homebrew/bin/brew ] && eval "$(/opt/homebrew/bin/brew shellenv)"
    else warn "no Homebrew: install jq, Warp and Claude Code yourself"; fi
  fi
  have_brew=0; command -v brew >/dev/null 2>&1 && have_brew=1

  brew_need() {
    local what=$1 kind=$2 pkg=$3
    if [ "$have_brew" = 1 ] && ask_yes "Install $what (brew install $kind $pkg)?"; then
      # shellcheck disable=SC2086
      run brew install $kind "$pkg"
    else warn "$what missing"; fi
  }
  [ -d /Applications/Warp.app ] && note "Warp: ok" || brew_need Warp --cask warp
  command -v claude >/dev/null 2>&1 && note "Claude Code: ok" || brew_need "Claude Code" --cask claude-code
  command -v jq >/dev/null 2>&1 && note "jq: ok" || brew_need jq "" jq
  command -v python3 >/dev/null 2>&1 && note "python3: ok" || warn "python3 missing (comes with Command Line Tools)"
  command -v zsh >/dev/null 2>&1 || warn "zsh missing: the autostart hook needs it"
}

# ---------- 2. config.json ----------

json_get() { python3 -c 'import json,sys; d=json.load(open(sys.argv[1]));
for k in sys.argv[2].split("."): d=d[k]
print(", ".join(d) if isinstance(d,list) else d)' "$1" "$2"; }

configure() {
  say "Config ($CONFIG, git-ignored)"
  if [ -f "$CONFIG" ] && [ "$RECONFIG" = 0 ]; then note "exists, kept (--reconfigure to change)"; return; fi
  local base="$REPO/config.example.json"; [ -f "$CONFIG" ] && base="$CONFIG"
  local projects work ws site cloud orch workers reviewer acceptance human
  projects=$(ask "Projects folder (your git clones)" "$(json_get "$base" paths.projects)")
  work=$(ask "Agent notes folder (handoffs, plans; never published)" "$REPO/work")
  ws=$(ask "Bitbucket workspace" "$(json_get "$base" bitbucket.workspace)")
  site=$(ask "Jira site" "$(json_get "$base" jira.site)")
  cloud=$(ask "Atlassian cloud id (or the site again)" "$(json_get "$base" jira.cloud_id)")
  orch=$(ask "Orchestrator session name" "$(json_get "$base" team.orchestrator)")
  workers=$(ask "Worker session names, comma-separated" "$(json_get "$base" team.workers)")
  reviewer=$(ask "PR reviewer name" "$(json_get "$base" team.reviewer)")
  acceptance=$(ask "Acceptance checker name" "$(json_get "$base" team.acceptance)")
  human=$(ask "Your name (who the agents ask)" "$(json_get "$base" team.human)")
  local out
  out=$(python3 - "$base" "$projects" "$work" "$ws" "$site" "$cloud" "$orch" "$workers" "$reviewer" "$acceptance" "$human" <<'EOF'
import json, sys
base, projects, work, ws, site, cloud, orch, workers, reviewer, acceptance, human = sys.argv[1:]
d = json.load(open(base))
d["paths"].update(projects=projects, work=work)
d["bitbucket"]["workspace"] = ws
d["jira"].update(site=site, cloud_id=cloud)
d["team"].update(orchestrator=orch, workers=[w.strip() for w in workers.split(",") if w.strip()],
                 reviewer=reviewer, acceptance=acceptance, human=human)
print(json.dumps(d, indent=2, ensure_ascii=False))
EOF
)
  if [ "$DRY" = 1 ]; then note "[dry-run] would write $CONFIG:"; printf '%s\n' "$out" | sed 's/^/      /'
  else printf '%s\n' "$out" > "$CONFIG"; note "written"; fi
}

cfg() { if [ -f "$CONFIG" ]; then json_get "$CONFIG" "$1"; else json_get "$REPO/config.example.json" "$1"; fi; }

# ---------- 3. secrets ----------

secrets() {
  say "Secrets (BITBUCKET_EMAIL, BITBUCKET_TOKEN)"
  if [ -n "${BITBUCKET_EMAIL:-}" ] && [ -n "${BITBUCKET_TOKEN:-}" ]; then note "found in your environment, nothing stored"; return; fi
  if [ -f "$SECRETS" ]; then note "kept $SECRETS"; return; fi
  if [ "$DRY" = 1 ] || [ "$YES" = 1 ]; then
    note "would ask for them and store in $SECRETS (mode 600, outside the repo)"; return
  fi
  local email token
  read -r -p "    Bitbucket email (blank to skip): " email </dev/tty
  [ -z "$email" ] && { warn "skipped: review-pr and cuddy need them"; return; }
  read -r -s -p "    Bitbucket API token (hidden): " token </dev/tty; echo
  mkdir -p "$STATE_DIR"; umask 077
  printf 'export BITBUCKET_EMAIL=%q\nexport BITBUCKET_TOKEN=%q\n' "$email" "$token" > "$SECRETS"
  chmod 600 "$SECRETS"; note "stored in $SECRETS"
}

# ---------- 4. files ----------

link() {  # link SRC DEST: create or refresh our symlink; never replace a real file
  local src=$1 dest=$2
  if [ -L "$dest" ] && [ "$(readlink "$dest")" = "$src" ]; then note "ok $dest"; return; fi
  if [ -e "$dest" ] && [ ! -L "$dest" ]; then warn "$dest exists and isn't ours; left alone"; return; fi
  run mkdir -p "$(dirname "$dest")"
  run ln -sfn "$src" "$dest"; [ "$DRY" = 1 ] || note "linked $dest -> $src"
}

# Replace the marked block in FILE with CONTENT, or append it once.
put_block() {
  local file=$1 content=$2
  if [ "$DRY" = 1 ]; then
    grep -qF "$BLOCK_START" "$file" 2>/dev/null && note "[dry-run] would refresh the agent-team block in $file" \
      || note "[dry-run] would append the agent-team block to $file"
    return
  fi
  mkdir -p "$(dirname "$file")"; touch "$file"
  python3 - "$file" "$BLOCK_START" "$BLOCK_END" "$content" <<'EOF'
import pathlib, sys
path, start, end, content = pathlib.Path(sys.argv[1]), *sys.argv[2:]
text = path.read_text()
block = f"{start}\n{content.rstrip()}\n{end}\n"
if start in text and end in text:
    head, rest = text.split(start, 1)
    text = head + block + rest.split(end, 1)[1].lstrip("\n")
else:
    text = text + ("" if text.endswith("\n") or not text else "\n") + "\n" + block
path.write_text(text)
EOF
  note "updated $file"
}

install_files() {
  say "Tools in $BIN_DIR"
  for t in "${TOOLS[@]}"; do link "$REPO/bin/$t" "$BIN_DIR/$t"; done

  say "Shell ($ZSHRC)"
  if grep -q '^_review_pr_autostart()' "$ZSHRC" 2>/dev/null && ! grep -qF "$BLOCK_START" "$ZSHRC"; then
    warn "an older autostart hook is defined in $ZSHRC; remove it after this install"
  fi
  local zsh_block="export PATH=\"\$HOME/bin:\$PATH\"
export AGENT_TEAM_STATE=\"$STATE_DIR\"
[ -f \"$SECRETS\" ] && source \"$SECRETS\"
source \"$REPO/shell/autostart.zsh\""
  put_block "$ZSHRC" "$zsh_block"
  run mkdir -p "$STATE_DIR/autostart"

  say "Claude Code ($CLAUDE_DIR)"
  link "$REPO/claude/statusline.sh" "$CLAUDE_DIR/statusline.sh"
  link "$REPO/claude/hooks/warp-status.sh" "$CLAUDE_DIR/hooks/warp-status.sh"
  run mkdir -p "$CLAUDE_DIR/ctx" "$(cfg paths.work | sed "s|^~|$HOME|")"
  merge_settings
  for s in "$REPO"/skills/*/; do s=${s%/}; link "$s" "$CLAUDE_DIR/skills/$(basename "$s")"; done

  local rules
  rules=$(sed -e "s|{{ORCHESTRATOR}}|$(cfg team.orchestrator)|g" -e "s|{{HUMAN}}|$(cfg team.human)|g" \
              -e "s|{{WORK}}|$(cfg paths.work)|g" -e "s|{{PROJECTS}}|$(cfg paths.projects)|g" \
              "$REPO/claude/CLAUDE.team.md")
  put_block "$CLAUDE_DIR/CLAUDE.md" "$rules"
}

# Adds our statusLine and hooks; keeps every existing key, backs the file up first.
merge_settings() {
  local settings="$CLAUDE_DIR/settings.json"
  python3 - "$settings" "$REPO/claude/settings.example.json" "$DRY" <<'EOF'
import json, pathlib, shutil, sys, time
path, example, dry = pathlib.Path(sys.argv[1]), json.load(open(sys.argv[2])), sys.argv[3] == "1"
cur = json.loads(path.read_text()) if path.exists() else {}
changes = []
if "statusLine" not in cur:
    cur["statusLine"] = example["statusLine"]; changes.append("statusLine")
elif cur["statusLine"] != example["statusLine"]:
    print("    !! settings.json already has another statusLine; kept it")
hooks = cur.setdefault("hooks", {})
for event, groups in example["hooks"].items():
    have = {h.get("command") for g in hooks.get(event, []) for h in g.get("hooks", [])}
    for g in groups:
        if any(h["command"] not in have for h in g["hooks"]):
            hooks.setdefault(event, []).append(g); changes.append(f"hooks.{event}")
if not changes:
    print(f"    ok {path}")
elif dry:
    print(f"    [dry-run] would add to {path}: {', '.join(changes)}")
else:
    if path.exists():
        shutil.copy2(path, path.with_name(f"settings.json.bak-{time.strftime('%Y%m%d%H%M%S')}"))
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(cur, indent=2, ensure_ascii=False) + "\n")
    print(f"    added to {path}: {', '.join(changes)}")
EOF
}

# ---------- main ----------

[ "$DRY" = 1 ] && say "Dry run: nothing will change"
prereqs
configure
secrets
install_files
say "Done. Open a new Warp tab (or: source ~/.zshrc), then run: sprint-team show"
