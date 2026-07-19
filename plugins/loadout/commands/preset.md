---
description: Apply a named preset to this worktree — enable exactly its plugins here. Also how you switch presets.
allowed-tools: Bash(*/bin/loadout*)
argument-hint: <name>
---

The user invoked the **preset** intent. Their words — natural language is fine — are:
$ARGUMENTS

Pull out the preset name, ignoring filler ("이 워크트리를 …로 바꿔줘"). Add `--keep-walkins`
only if they said to keep this worktree's walk-ins. Then run:

    "${CLAUDE_PLUGIN_ROOT}/bin/loadout" preset <name> [--keep-walkins] --json

If no preset name is discernible, run `loadout list` to show the defined presets and ask
which one. Follow the exit-2 protocol in `references/errors.md`. Relay the result in the
user's language, and always report what got turned off — a preset excludes team plugins in
exclusive mode.
