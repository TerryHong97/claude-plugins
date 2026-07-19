# Refusal codes → what to do

The engine never asks the user. When it needs input it **refuses with exit 2** and a
code; you ask the user, then re-run with a flag. Exit 3 means the place or state is
wrong — relay the reason, do not retry. Exit 1 is an unexpected failure — relay it
verbatim.

The human-readable refusal is one line: `loadout: REFUSED <CODE>: <sentence>`, sometimes
with a `hint:` line. With `--json` it is `{"ok":false,"code":"…","message":"…","hint":"…","data":{…}}`.

## Exit 2 — resolvable, ask then re-run

| Code | What it means | Ask the user | Re-run |
|---|---|---|---|
| `TIER_REQUIRED` | `install` got no tier | Which tier — **native** (on everywhere), **resident** (on wherever loadout is used), or **guest** (installed but off)? | `install <target> <tier>` |
| `CHOICE_REQUIRED` | The marketplace holds several plugins (`data.plugins`) | Which one of the listed plugins? | `install <plugin>@<marketplace> <tier>` |
| `CONFIRM_REQUIRED` | `delete` / `uninstall` needs confirmation. `data` lists what will be lost (referencing presets, data directory) | Confirm the deletion, showing them what goes | same command + `--yes` |
| `UNKNOWN_ORIGIN` | `save` found enabled plugins with no known tier (`data.unknown`) | Which of these to include in the preset? | `save <name> --with <chosen,ids>` (use `--with ''` to include none) |

Always show the user the concrete items from `data`/`hint` before acting — especially the
referencing presets and the data-directory deletion for `uninstall`.

## Exit 3 — wrong place or state, relay and stop

`NOT_A_WORKTREE` · `MAIN_WORKTREE` (loadouts belong to linked worktrees; the main
worktree is the window for `sync`) · `NO_PRESET_NAME` · `UNKNOWN_PRESET` (the `hint`
lists what exists) · `NOT_INSTALLED` (offer `install <id> guest`) · `NOT_A_WALKIN` (the
`hint` carries the tier-specific fix) · `NAME_TAKEN` (offer `edit`, or another name) ·
`SELF_PROTECT` (loadout defends itself; nothing to do).

Re-running these unchanged will just refuse again. Explain the reason and, when the hint
offers a path (install first, edit the preset), offer that instead.

## Exit 1 — unexpected

`GIT_ERROR` · `CLI_ERROR`. Something underneath failed (git, the `claude` CLI). Relay the
message verbatim; do not paper over it.
