---
description: Undo an equip — drop a walk-in from this worktree.
allowed-tools: Bash(*/bin/loadout*)
argument-hint: <plugin@marketplace>
---

The user invoked the **unequip** intent. Their words — natural language is fine — are:
$ARGUMENTS

Pull out the plugin id (`name@marketplace`), ignoring filler. If only a bare name is given,
run `loadout list` to match it against the installed candidates. Then run:

    "${CLAUDE_PLUGIN_ROOT}/bin/loadout" unequip <plugin@marketplace> --json

Follow `references/errors.md` for exit-2 codes (`NOT_A_WALKIN` carries the right fix per
tier). Relay the result in the user's language.
