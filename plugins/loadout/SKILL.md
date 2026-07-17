---
name: loadout
description: >-
  Per-worktree plugin loadouts — named sets of Claude Code plugins enabled only in the
  current git worktree, plus installing plugins so they can join one. TRIGGER when the
  user names or asks about a loadout ("switch this worktree to backend", "what's enabled
  in here?", "why is this plugin on?"), says the word "loadout", or wants a Claude Code
  plugin installed or removed ("install this plugin", with or without a GitHub link) —
  installing through this skill also disables the plugin at user scope, which the native
  UI does not do. SKIP — this overrides every trigger — when the words refer to the user's
  own code rather than to plugins: applying a patch or migration, saving a file, adding a
  dependency, installing npm/pip packages, or a "backend"/"frontend" that means their
  codebase. This skill only changes which Claude Code plugins are enabled; it never edits
  code.
---

# loadout

A loadout is a named set of plugins for one kind of work. Applying one enables exactly
those plugins **in the current git worktree only** — other worktrees of the same
repository are untouched.

> **Status: skeleton.** `bin/loadout` is not implemented yet. See `docs/loadout/DESIGN.md`.

## How this skill works

Do **not** re-implement the logic here. Read the user's intent, then call the engine
once and report what it returns:

```bash
${CLAUDE_PLUGIN_ROOT}/bin/loadout <intent> [args...]
```

The engine is the only thing that touches files, git index bits, or plugin state. It is
deterministic and idempotent; this skill is not. If the engine returns an error, relay it
verbatim rather than working around it.

## Intents

Three layers, and they are easy to confuse. Keep them straight before routing:

| | | |
|---|---|---|
| `install` | brings a plugin **onto this machine** | once, ever |
| `attach` | turns an installed plugin on **in this worktree only** | outside the loadout |
| `apply` | puts a whole **loadout** on this worktree | the loadout itself |

| Intent | Meaning |
|---|---|
| `install <github-url>` | Install a plugin **and disable it at user scope**, making it a loadout candidate. Idempotent. |
| `uninstall <plugin@marketplace>` | Remove a plugin and clean up references to it in loadout definitions. |
| `apply <name>` | Apply a loadout to this worktree. Also how you switch. |
| `sync` | Pull the team's changes into this worktree, keeping the loadout. |
| `status` | What is enabled here, and where each plugin came from. |
| `doctor [--fix]` | Check for typos, zombie ids, and settings that defeat loadouts. `--fix` repairs drift. |
| `attach <plugin@marketplace>` | Turn one installed plugin on in this worktree only. |
| `detach <plugin@marketplace>` | Undo an `attach`. |
| `save <name>` | Save the current state as a new loadout. |
| `list` | List defined loadouts. |
| `new <name> [--from=<name>]` | Define a new loadout. |
| `edit <name>` | Edit a loadout. |
| `delete <name>` | Delete a loadout. **Confirm with the user first.** |

Deterministic intents also have their own slash command (`/loadout:status`, `/loadout:apply`,
…) that runs the engine directly. The rest are reached through this skill.

## Rules

- **Never disable `loadout` itself.** The engine enforces this, but do not construct a
  call that tries.
- **`delete` requires explicit confirmation.** Everything else runs directly.
- **Report what got turned off.** When a loadout excludes something the team had enabled,
  say so — do not let it happen silently.
- **Mention restarts only when the engine says so.** Skills apply immediately; MCP servers
  need a session restart.
