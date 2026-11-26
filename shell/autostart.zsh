# review-pr / respawn / cuddy: run the session queued for this directory once. The marker only names a
# token; the command must be a file of yours under $AGENT_TEAM_STATE/autostart.
_review_pr_autostart() {
  local marker token script cmd
  marker=.agent-autostart
  [[ -f $marker ]] || return
  token=$(<$marker)
  rm -f $marker
  [[ $token =~ '^[0-9a-f]{32}$' ]] || return
  script=${AGENT_TEAM_STATE:-$HOME/.config/agent-team}/autostart/$token.zsh
  [[ -f $script && -O $script ]] || return
  cmd=$(<$script)
  rm -f $script
  # Started from precmd, Warp never sees the command begin and keeps its input editor on the keys.
  # Run the hooks a typed command would get first: the rest of precmd, then preexec.
  local f i=${precmd_functions[(i)_review_pr_autostart]}
  for f in ${precmd_functions[i+1,-1]}; do $f; done
  for f in $preexec_functions; do $f "$cmd" "$cmd" "$cmd"; done
  eval "$cmd"
}
autoload -Uz add-zsh-hook
add-zsh-hook precmd _review_pr_autostart
