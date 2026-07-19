---
description: Define a new preset — a named set of plugins for one kind of work.
allowed-tools: Bash(*/bin/loadout*)
argument-hint: <name> [--from <preset>] [--plugins a@b,c@d]
---

Define a new preset named in "$ARGUMENTS". Run:

    "${CLAUDE_PLUGIN_ROOT}/bin/loadout" new $ARGUMENTS --json

If the user gave only a name, either create it empty (they can `/loadout:edit` it later) or
ask which plugins to include and pass `--plugins a@b,c@d`. `--from <preset>` copies an
existing one as a starting point. Relay the result in the user's language; on `NAME_TAKEN`
(exit 3) suggest `/loadout:edit` or a different name.
