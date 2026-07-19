---
description: Define a new preset — a named set of plugins for one kind of work.
allowed-tools: Bash(*/bin/loadout*)
argument-hint: <name> [--from <preset>] [--plugins a@b,c@d]
---

Define a new preset named in "$ARGUMENTS". Run:

    "${CLAUDE_PLUGIN_ROOT}/bin/loadout" new $ARGUMENTS --json

If the user gave only a name and hasn't said which plugins go in it, run `/loadout:list`
first (or `loadout list --json`) to show the installed candidates — the plugins with no
role yet are the free ones to offer — then confirm the selection and pass
`--plugins a@b,c@d`. Or create it empty and let them `/loadout:edit` it later. `--from
<preset>` copies an existing one as a starting point. Relay the result in the user's
language; on `NAME_TAKEN` (exit 3) suggest `/loadout:edit` or a different name.
