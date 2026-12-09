---
description: "Delete this Claude session (transcript and its local files). Desktop app: deleted when you send a message in any other session. Terminal: deleted when you exit. `/delete-me cancel` undoes it."
disable-model-invocation: true
---

## Delete this session

Arguments: $ARGUMENTS

The user wants THIS session deleted. They typed /delete-me themselves, which is their go-ahead, so don't ask again. Don't summarize or repeat anything from the conversation.

### If the argument is `cancel`

Run `~/.claude/scripts/delete-me.sh cancel ${CLAUDE_SESSION_ID}` and reply with one line: deletion cancelled. Stop there.

### Claude desktop app (`mcp__ccd_session_mgmt__*` tools exist, loaded or deferred)

The app doesn't let a session delete itself while it's open. Don't archive it: queue it, and the user's next message in any other session deletes it.

1. Run `~/.claude/scripts/delete-me.sh mark ${CLAUDE_SESSION_ID} desktop`.
2. Reply with one line, in the user's language: queued; switch to any other session and send a message there, then approve the delete card. `/delete-me cancel` undoes it.

### Terminal (`claude` CLI, no `mcp__ccd_*` tools)

1. Run `~/.claude/scripts/delete-me.sh mark ${CLAUDE_SESSION_ID} terminal`.
2. Reply with one line, in the user's language: marked; type /exit now and this session's transcript and local files are deleted as it exits; `/delete-me cancel` undoes it.
