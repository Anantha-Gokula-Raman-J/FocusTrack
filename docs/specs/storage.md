# Persistence specification
Location: %APPDATA%/FocusTrack/focustrack.json; working-directory fallback when APPDATA absent.
Version 1:
- days: yyyy-MM-dd -> [{at: local ISO timestamp, text: string}]
- todos: legacy global list [{text, done}]; always written as [] once day-wise tasks exist. Any items found here move into today's list at the next rollover (first frame or timer tick; load itself stays read-only). Until that write succeeds they stay safe on disk (covers data written by an older version).
- taskDays: yyyy-MM-dd -> [{text: string, done: boolean, carriedFrom?: yyyy-MM-dd}] (additive field; schema stays version 1)
- intervalMinutes: integer 1–1440; absent legacy value -> 60
- nextPrompt: ISO timestamp
- startupInitialized: optional boolean
- dayStartedOn: optional yyyy-MM-dd of the last day whose start-of-day dashboard was opened
- themeMode: optional "system" | "light" | "dark"; absent or any other value reads as "system" (never a load failure)

Day-wise tasks: only today's list is editable. Rollover moves every unfinished task from earlier days into today, keeping its origin day in carriedFrom (an already-carried task keeps its first origin); earlier days keep only their finished tasks. Rollover is idempotent and never deletes finished tasks. Older versions keep unknown keys when they rewrite the file, so a downgrade shows an empty list but does not destroy taskDays.

ActivityEntry/TodoItem are immutable snapshots. ActivityRepository exposes typed reads/commands. Legacy mutable maps are for compatibility/fixtures only.

Serialized writes snapshot in-memory JSON, apply mutation, write .tmp with flush, back up existing primary to .bak, then rename temp. The backup rewrites the primary's bytes into .bak (a file copy would carry a read-only attribute over, after which every later save failed) and is best effort: if .bak cannot be written the previous .bak is kept and the save continues, because the primary replace is what must succeed or fail visibly. Failure restores snapshot and rethrows; queue continues. Prompt logging and reschedule are one atomic repository command. Day start (task rollover + dayStartedOn + next reminder) is one atomic repository command.

Load validates version/container/date/text/task/interval values. Preserve bad primary as .damaged-<milliseconds>, then recover valid backup with message. No valid backup -> visible failure, never discard data.

Migration copies Daymark primary only if FocusTrack primary absent. Copy backup first, then primary via .migrating. Never delete/overwrite originals.

Limits: local unencrypted JSON, not a cross-process database; native single-instance enforcement matters. Backup retains only previous primary. Power-loss durability needs separate validation. Fatal load-page visibility under hidden startup remains a manual check.
