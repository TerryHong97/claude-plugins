---
description: Diagnose loadout problems (typos, zombie ids, settings that defeat loadouts). Add --fix to repair.
allowed-tools: Bash(*/bin/loadout*)
argument-hint: [--fix]
---

!`"${CLAUDE_PLUGIN_ROOT}/bin/loadout" doctor $ARGUMENTS`

The block above is the engine's output (extra natural-language words in the arguments are
ignored — doctor takes only `--fix`). Relay it to the user in their language. **If the
user's words asked to fix or repair the problems** (and `--fix` wasn't already run), re-run
`"${CLAUDE_PLUGIN_ROOT}/bin/loadout" doctor --fix` and relay that instead. If the output
begins with `loadout: REFUSED`, resolve it using `references/errors.md`.
