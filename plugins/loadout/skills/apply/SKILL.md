---
name: apply
description: Apply a loadout to the current git worktree, replacing whatever it had.
disable-model-invocation: true
---

# loadout:apply

Apply a loadout to **this worktree only**. This is also how you switch loadouts — the
engine resets to the team's committed baseline first, so nothing accumulates.

> **Status: skeleton.** `bin/loadout` is not implemented yet. See `docs/DESIGN.md` §6.3.

## Run

```bash
${CLAUDE_PLUGIN_ROOT}/bin/loadout apply <name> [--keep-extra]
```

The engine does everything: refuses the main worktree, hides the settings file from git,
resets to the team baseline, applies the loadout, records metadata, and verifies it did
not disable itself. Do not do any of that by hand.

## Report

- **What got enabled**, and what the team had on that this loadout turned off.
- **What the team blocked**, if the loadout wanted something the team set to `false`.
- **A restart notice**, but only if the engine reports an MCP-bearing plugin.
- `--keep-extra` preserves plugins added with `add`. Without it they are dropped.
