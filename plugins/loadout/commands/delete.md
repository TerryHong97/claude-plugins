---
description: Delete a preset. Confirms first.
allowed-tools: Bash(*/bin/loadout*)
argument-hint: <name>
---

Delete the preset named in "$ARGUMENTS". First run it **without** `--yes`:

    "${CLAUDE_PLUGIN_ROOT}/bin/loadout" delete $ARGUMENTS --json

It refuses with `CONFIRM_REQUIRED` (exit 2) and reports what the preset contains. Show that
to the user, get an explicit yes, then re-run with `--yes` appended. Other worktrees that
apply this preset cannot be scanned from here — their `/loadout:doctor` will flag the
dangling reference; mention this so it is not a surprise later.
