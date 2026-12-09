---
description: "Delete this Claude session (transcript and its local files). Desktop app: archived now, deleted from your next session. Terminal: deleted when you exit. `/delete-me cancel` undoes it."
disable-model-invocation: true
---

## Delete this session

Arguments: $ARGUMENTS

The user wants THIS session deleted. They typed /delete-me themselves, which is their go-ahead, so don't ask again. Don't summarize or repeat anything from the conversation.

### If the argument is `cancel`

Run `~/.claude/scripts/delete-me.sh cancel ${CLAUDE_SESSION_ID}` and reply with one line: deletion cancelled. Stop there.

### Claude desktop app (the `mcp__ccd_session_mgmt__archive_session` tool exists, loaded or deferred)

The app doesn't let a session delete itself, so archive it now and let the next session delete it.

1. Run `~/.claude/scripts/delete-me.sh mark ${CLAUDE_SESSION_ID} desktop`.
2. Reply with one line, in the user's language: archiving now; this session gets deleted when you open your next session (approve the card there).
3. Call `mcp__ccd_session_mgmt__archive_session` with `session_id: "self"` and `reason: "/delete-me"` (load it with ToolSearch first if it's deferred). This ends the conversation.
4. If the archive is refused or declined, run `~/.claude/scripts/delete-me.sh cancel ${CLAUDE_SESSION_ID}` and say nothing was deleted, and why.

### Terminal (`claude` CLI, no `mcp__ccd_*` tools)

1. Run `~/.claude/scripts/delete-me.sh mark ${CLAUDE_SESSION_ID} terminal`.
2. Reply with one line, in the user's language: marked; type /exit now and this session's transcript and local files are deleted as it exits; `/delete-me cancel` undoes it.
