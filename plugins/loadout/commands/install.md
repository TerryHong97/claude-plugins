---
description: Install a plugin and place it at a tier (native | resident | guest), disabling user scope unless native.
allowed-tools: Bash(*/bin/loadout*)
argument-hint: <github-url | plugin@marketplace> <native|resident|guest>
---

!`"${CLAUDE_PLUGIN_ROOT}/bin/loadout" install $ARGUMENTS`

The block above is the engine's output. Relay it to the user in their language (the engine speaks English). If it begins with `loadout: REFUSED`, resolve it using the plugin's `references/errors.md`: for an exit-2 code ask the user the question it implies, then re-run the engine with the right flag. Report what got turned on or off — never let an excluded team plugin pass silently.
