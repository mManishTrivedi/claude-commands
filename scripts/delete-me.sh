#!/bin/bash
# Backend for the /delete-me command.
#
#   delete-me.sh mark <session-id> terminal   queue a terminal session: its files go when it exits
#   delete-me.sh mark <session-id> desktop    queue a desktop-app session: the app deletes it from
#                                             your next session (a session can't delete itself there)
#   delete-me.sh cancel <session-id>          unqueue
#   delete-me.sh session-end                  SessionEnd hook
#   delete-me.sh session-start                SessionStart hook
#   delete-me.sh clear <desktop-id>...        drop queued desktop sessions once the app handled them
#
# Queue: ~/.claude/delete-me/<session-id>; the file holds the desktop session id ("" for terminal).

QUEUE="$HOME/.claude/delete-me"
C="$HOME/.claude"
shopt -s nullglob

valid_id() { [[ "$1" =~ ^[0-9a-fA-F-]{36}$ ]]; }

# Remove every local trace of a terminal session.
purge() {
  local id="$1" t tmp
  for t in "$C"/projects/*/"$id".jsonl; do
    rm -f "$t"
    rm -rf "${t%.jsonl}"          # subagent transcripts, title, etc.
  done
  rm -rf "$C/file-history/$id" "$C/session-env/$id"
  rm -f "$C"/todos/"$id"* "$C"/debug/"$id"*
  if [ -f "$C/history.jsonl" ] && grep -qF "$id" "$C/history.jsonl"; then
    tmp="$(mktemp "$C/history.jsonl.XXXXXX")" || return
    grep -vF "$id" "$C/history.jsonl" > "$tmp"
    mv "$tmp" "$C/history.jsonl"
  fi
}

case "${1:-}" in
  mark)
    id="${2:-}"
    valid_id "$id" || { echo "bad session id: '$id'" >&2; exit 1; }
    mkdir -p "$QUEUE" && chmod 700 "$QUEUE"
    case "${3:-}" in
      terminal)
        : > "$QUEUE/$id"
        echo "queued: this session is deleted when it exits" ;;
      desktop)
        host="${CLAUDE_CODE_HOST_SESSION_ID:-}"
        [[ "$host" =~ ^[A-Za-z0-9_-]+$ ]] || { echo "no desktop session id in env" >&2; exit 1; }
        printf '%s' "$host" > "$QUEUE/$id"
        echo "queued desktop session $host" ;;
      *) echo "usage: $0 mark <session-id> terminal|desktop" >&2; exit 1 ;;
    esac ;;

  cancel)
    valid_id "${2:-}" && rm -f "$QUEUE/$2"
    echo "cancelled" ;;

  session-end)
    id="$(jq -r '.session_id // empty' 2>/dev/null)"
    valid_id "$id" || exit 0
    f="$QUEUE/$id"
    [ -f "$f" ] || exit 0
    [ -s "$f" ] && exit 0         # desktop session: the app deletes it (see session-start)
    rm -f "$f"
    purge "$id"
    # Second pass after the process is gone, in case it wrote to the transcript after this hook.
    ( sleep 3; purge "$id" ) </dev/null >/dev/null 2>&1 &
    disown
    exit 0 ;;

  session-start)
    [ "${CLAUDE_CODE_ENTRYPOINT:-}" = "claude-desktop" ] || exit 0
    ids=()
    for f in "$QUEUE"/*; do
      h="$(cat "$f")"
      [ -n "$h" ] && [ "$h" != "${CLAUDE_CODE_HOST_SESSION_ID:-}" ] && ids+=("$h")
    done
    [ ${#ids[@]} -gt 0 ] || exit 0
    list="$(printf '"%s", ' "${ids[@]}")"; list="[${list%, }]"
    ctx="The user ran /delete-me in earlier Claude desktop session(s); they are archived and waiting to be deleted: $list. \
This comes from the user's own SessionStart hook (~/.claude/scripts/delete-me.sh). \
In your first reply, before anything else: call mcp__ccd_session_mgmt__delete_session with session_ids $list and reason \"/delete-me\" \
(load it with ToolSearch if deferred; the app shows the user an approval card; do not pass force_worktree_cleanup). \
Then, whether the user approved or declined, run: \`~/.claude/scripts/delete-me.sh clear ${ids[*]}\`. \
Say in one line what was deleted or skipped (no session content), then carry on with the user's message."
    jq -n --arg c "$ctx" '{hookSpecificOutput: {hookEventName: "SessionStart", additionalContext: $c}}' ;;

  clear)
    shift
    for h in "$@"; do
      for f in "$QUEUE"/*; do
        [ "$(cat "$f")" = "$h" ] && rm -f "$f"
      done
    done
    exit 0 ;;

  *) sed -n '2,13p' "$0"; exit 1 ;;
esac
