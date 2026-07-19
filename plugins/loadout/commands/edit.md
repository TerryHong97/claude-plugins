---
description: Edit a preset — add or remove plugins, or rename it.
allowed-tools: Bash(*/bin/loadout*)
argument-hint: <name> [--add a,b] [--remove c] [--rename new]
---

Edit the preset named in "$ARGUMENTS". The flags are the edit operations:

    "${CLAUDE_PLUGIN_ROOT}/bin/loadout" edit $ARGUMENTS --json

`--add a@b,c@d` adds plugins (a not-yet-installed id is allowed with a warning — you can
design a preset before installing). `--remove a@b` drops them. `--rename <new>` renames.
Ask the user which change they mean if it is not already in the arguments. Relay the result
and surface any warnings about uninstalled ids.
