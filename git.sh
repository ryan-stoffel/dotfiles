#!/bin/bash
# One GitHub key (in 1Password) and one commit email. Maintained by Claude.
#
#   git.sh check   report current state, change nothing; exit 1 on problems
#   git.sh apply   limit 1Password to the one key (put back if that fails), then
#                  link git/config and ssh/config into the home folder
#   git.sh test    log in to GitHub (1Password asks) and make a throwaway commit
#   git.sh undo    remove the links and restore 1Password's earlier key config
#
# Must work with the stock /bin/bash (3.2).
set -euo pipefail

EMAIL="stoffel.thomas.ryan@gmail.com"
GIT_INCLUDE="~/.dotfiles/git/config"
SSH_INCLUDE="Include ~/.dotfiles/ssh/config"
SSH_CONFIG="$HOME/.ssh/config"
PUBKEY="$HOME/.dotfiles/ssh/github.pub"
SOCK="$HOME/Library/Group Containers/2BUA8C4S2C.com.1password/t/agent.sock"

AGENT_SRC="$HOME/.dotfiles/1password/agent.toml"
AGENT_DST="$HOME/.config/1Password/ssh/agent.toml"
AGENT_BACKUP="$AGENT_DST.before-dotfiles"
AGENT_MARK="# Managed by ~/.dotfiles/git.sh"
WAIT="${WAIT:-60}"  # seconds to wait for 1Password to pick up a change

bad=0
ok()   { echo "ok     $*"; }
fail() { echo "WRONG  $*"; bad=1; }

git_linked() { git config --global --get-all include.path 2>/dev/null | grep -qxF "$GIT_INCLUDE"; }
# SSH uses the first value it finds, so the include must be the first line.
ssh_linked() { [ -f "$SSH_CONFIG" ] && [ "$(head -n 1 "$SSH_CONFIG")" = "$SSH_INCLUDE" ]; }

without_include() { [ ! -f "$SSH_CONFIG" ] || grep -vxF "$SSH_INCLUDE" "$SSH_CONFIG" || true; }

write_ssh_config() {  # new contents on stdin; replaced in one step, private
  local tmp; tmp="$(mktemp "$HOME/.ssh/config.XXXXXX")"
  cat > "$tmp"; chmod 600 "$tmp"; mv "$tmp" "$SSH_CONFIG"
}

# --- 1Password key filter ----------------------------------------------------

# Keys 1Password offers now: "none", "error" (cannot tell), or the key bodies.
offered() {
  local out rc=0
  out="$(SSH_AUTH_SOCK="$SOCK" ssh-add -L 2>&1)" || rc=$?
  case "$rc" in
    0) awk '{print $2}' <<< "$out" ;;
    1) echo none ;;
    *) echo error ;;
  esac
}

wait_offered() {  # wanted value, seconds
  local i=0
  until [ "$(offered)" = "$1" ]; do
    i=$((i + 1)); [ "$i" -le "$2" ] || return 1
    sleep 1
  done
}

agent_is_ours() { [ -f "$AGENT_DST" ] && grep -qF "$AGENT_MARK" "$AGENT_DST"; }

agent_restore() {  # earlier config if there was one, else 1Password's default
  if [ -f "$AGENT_BACKUP" ]; then mv -f "$AGENT_BACKUP" "$AGENT_DST"
  elif agent_is_ours; then rm -f "$AGENT_DST"; fi
}

# A wrong item name hides the key, and right after a change 1Password may still
# answer from the old config. So: first list an item that does not exist and wait for the key to
# disappear (proof the file is being read), then list the item and wait for
# exactly our key to return (proof the item is the right one).
apply_agent() {
  local want; want="$(awk '{print $2}' "$PUBKEY")"
  if cmp -s "$AGENT_SRC" "$AGENT_DST" && [ "$(offered)" = "$want" ]; then return 0; fi

  mkdir -p "$(dirname "$AGENT_DST")"
  if [ -f "$AGENT_DST" ] && ! agent_is_ours; then cp -p "$AGENT_DST" "$AGENT_BACKUP"; fi
  trap 'agent_restore; echo "1Password key config put back; nothing else was changed" >&2' EXIT
  trap 'exit 130' INT TERM

  # Must be a real entry: 1Password ignores a file that holds only comments.
  printf '%s (validating)\n[[ssh-keys]]\nitem = "%s"\n' \
    "$AGENT_MARK" "dotfiles-validation-no-such-item" > "$AGENT_DST"
  if ! wait_offered none 5; then
    echo "1Password has not read the new file yet: lock and unlock it now (waiting ${WAIT}s)"
    wait_offered none "$WAIT" || { echo "WRONG  1Password is not reading $AGENT_DST"; exit 1; }
  fi
  cat "$AGENT_SRC" > "$AGENT_DST"
  wait_offered "$want" 10 || {
    echo "WRONG  the item in $AGENT_SRC does not give exactly the key in $PUBKEY"; exit 1; }
  trap - EXIT INT TERM
}

# --- Commands ----------------------------------------------------------------

check_emails() {  # the email each repo would really use, as Git resolves it
  local gitdir repo who ident n=0
  while IFS= read -r gitdir; do
    repo="${gitdir%/.git}"
    git -C "$repo" rev-parse --git-dir >/dev/null 2>&1 || continue
    n=$((n + 1))
    for who in GIT_AUTHOR_IDENT GIT_COMMITTER_IDENT; do
      ident="$(git -C "$repo" var "$who" 2>/dev/null || echo "<unset>")"
      case "$ident" in
        *"<$EMAIL>"*) ;;
        *) fail "override in $repo: $who is ${ident%>*}>" ;;
      esac
    done
  done < <(find "$HOME" -maxdepth 6 \( -path "$HOME/Library" -o -path "$HOME/.Trash" \
             -o -name node_modules \) -prune -o -name .git -print 2>/dev/null)
  echo "       checked the commit email in $n repos"
}

check() {
  if git_linked; then ok "git config linked"; else fail "git config not linked"; fi
  if ssh_linked; then ok "ssh config linked"; else fail "ssh config not linked"; fi

  if [ "$(cd / && git config user.email || true)" = "$EMAIL" ]
  then ok "default email"; else fail "default email"; fi

  local eff; eff="$(ssh -G github.com 2>/dev/null)"
  if [ "$(grep -c '^identityfile ' <<< "$eff")" = 1 ] &&
     grep -qF "ssh/github.pub" <<< "$eff" && grep -qx 'identitiesonly yes' <<< "$eff"
  then ok "one key pinned for github.com"; else fail "github.com key pinning"; fi

  if cmp -s "$AGENT_SRC" "$AGENT_DST"
  then ok "1Password key config in place"; else fail "1Password key config not in place"; fi
  if [ "$(offered)" = "$(awk '{print $2}' "$PUBKEY")" ]
  then ok "1Password offers only the one key"; else fail "1Password does not offer exactly the one key"; fi

  check_emails
  return "$bad"
}

apply() {
  apply_agent  # first, so a failure here changes nothing else
  git_linked || git config --global --add include.path "$GIT_INCLUDE"
  mkdir -p "$HOME/.ssh"; chmod 700 "$HOME/.ssh"
  if ! ssh_linked; then
    { echo "$SSH_INCLUDE"; without_include; } | write_ssh_config
  fi
  check
}

run_test() {
  local out dir ids
  # GitHub closes this session with exit code 1 even when login works.
  out="$(ssh -T git@github.com 2>&1 || true)"
  echo "$out"
  case "$out" in *"successfully authenticated"*) ok "GitHub login" ;; *) fail "GitHub login" ;; esac

  dir="$(mktemp -d)"
  git init -q "$dir"
  git -C "$dir" commit -q --allow-empty -m test
  ids="$(git -C "$dir" log -1 --format='%ae %ce')"
  rm -rf "$dir"
  if [ "$ids" = "$EMAIL $EMAIL" ]; then ok "commit email"; else fail "commit email: $ids"; fi
  return "$bad"
}

undo() {
  if git_linked; then git config --global --fixed-value --unset-all include.path "$GIT_INCLUDE"; fi
  if [ -f "$SSH_CONFIG" ]; then without_include | write_ssh_config; fi
  if [ -f "$AGENT_DST" ] && ! agent_is_ours
  then echo "left $AGENT_DST alone: it is not the one this script wrote"
  else agent_restore; fi
  echo "undone"
}

case "${1:-}" in
  check) check ;;
  apply) apply ;;
  test)  run_test ;;
  undo)  undo ;;
  *) sed -n '2,10p' "$0"; exit 2 ;;
esac
