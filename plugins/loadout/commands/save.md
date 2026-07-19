---
description: Save this worktree's current loadout as a new preset.
allowed-tools: Bash(*/bin/loadout*)
argument-hint: <name>
---

The user invoked the **save** intent. Their words — natural language is fine — are:
$ARGUMENTS

Pull out the new preset name, ignoring filler ("지금 이 조합을 …로 저장해줘"). Then run:

    "${CLAUDE_PLUGIN_ROOT}/bin/loadout" save <name> --json

On `UNKNOWN_ORIGIN` (exit 2) the engine lists enabled plugins with no known origin; ask the
user which to include and re-run with `--with a@b,c@d` (or `--with ''` to include none), per
`references/errors.md`. Relay the result in the user's language.
