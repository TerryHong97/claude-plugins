---
description: Turn one installed plugin on in this worktree only, as a walk-in.
allowed-tools: Bash(*/bin/loadout*)
argument-hint: <plugin@marketplace>
---

The user invoked the **equip** intent. Their words — natural language is fine — are:
$ARGUMENTS

Pull out the plugin id (`name@marketplace`), ignoring filler. If they named a plugin but not
its marketplace, run `loadout list` and match it against the installed candidates. Then run:

    "${CLAUDE_PLUGIN_ROOT}/bin/loadout" equip <plugin@marketplace> --json

Follow `references/errors.md` for exit-2 codes (e.g. `NOT_INSTALLED` → offer to install it
`guest` first). Relay the result in the user's language.
