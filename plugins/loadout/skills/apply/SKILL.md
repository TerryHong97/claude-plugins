---
name: apply
description: >-
  Apply a named loadout — a saved set of Claude Code plugins — to the current git worktree,
  replacing whatever loadout it had. TRIGGER only when the user names a loadout to put on
  this worktree ("apply backend", "switch this worktree to frontend"). SKIP — this overrides
  every trigger — when "apply" means anything else: applying a patch, a migration, a config,
  a style, a fix, a suggestion, or a change to the user's own code. This skill only changes
  which plugins are enabled in one worktree; it never edits code.
---

# loadout:apply

Apply a loadout to **this worktree only**. This is also how you switch loadouts — the
engine resets to the team's committed baseline first, so nothing accumulates.

> **Status: skeleton.** `bin/loadout` is not implemented yet. See `docs/loadout/DESIGN.md` §6.3.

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
