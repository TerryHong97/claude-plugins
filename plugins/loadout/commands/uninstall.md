---
description: Uninstall a plugin from this machine and clean up preset references. Confirms first.
allowed-tools: Bash(*/bin/loadout*)
argument-hint: <plugin@marketplace>
---

Uninstall the plugin named in "$ARGUMENTS" — a plugin id like `foo@marketplace`, never a
URL. First run it **without** `--yes`:

    "${CLAUDE_PLUGIN_ROOT}/bin/loadout" uninstall $ARGUMENTS --json

It refuses with `CONFIRM_REQUIRED` (exit 2), listing the presets that reference it and
warning that its persistent data directory will be dropped (pass `--keep-data` to preserve
it). Show the user exactly what will be lost, get an explicit yes, then re-run with `--yes`.
Never construct a call that uninstalls loadout itself — the engine refuses it, but do not
try.
