---
name: loadout
description: >-
  Per-worktree plugin loadouts — presets of Claude Code plugins enabled only in the current
  git worktree, plus installing plugins so they can join one. TRIGGER when the user names or
  asks about a preset or loadout ("switch this worktree to backend", "what's enabled in
  here?", "why is this plugin on?"), says the word "loadout" or "preset", or wants a Claude
  Code plugin installed or removed ("install this plugin", with or without a GitHub link) —
  installing through this skill also disables the plugin at user scope, which the native UI
  does not do. SKIP — this overrides every trigger — when the words refer to the user's own
  code rather than to plugins: applying a patch or migration, saving a file, adding a
  dependency, installing npm/pip packages, or a "backend"/"frontend" that means their
  codebase. This skill only changes which Claude Code plugins are enabled; it never edits
  code.
---

# loadout

A **preset** is a named set of plugins for one kind of work. Putting one on a worktree
enables exactly those plugins **there and nowhere else** — other worktrees of the same
repository are untouched.

A **loadout** is what a worktree actually has on: its preset, plus any walk-ins equipped
on the side.

```
preset backend  =  feature-dev, vercel, supabase     saved definition, worktree-agnostic
     + walk-in  =  frontend-design                   equipped here only
─────────────────────────────────────────────────
this worktree's loadout = all four
```

A plugin can be on for one of five reasons — its **status**: `team` (the team committed it),
`native` (on everywhere, like loadout itself), `resident` (on in every worktree you work in),
`booked` (a member of the applied preset), or `walk-in` (equipped here, ad hoc). Note the two
levels: **preset** names the saved bundle; **booked** is a plugin's status when it comes from
one. `status` reports each plugin by its status; `doctor` uses them too. The full tier
model and how to answer "why is this on?" live in [references/tiers.md](references/tiers.md).

## How this skill works

Do **not** re-implement the logic here. Read the user's intent, then call the engine
once and report what it returns. For actions you parse, pass `--json`:

```bash
${CLAUDE_PLUGIN_ROOT}/bin/loadout <intent> [args...] --json
```

The engine is the only thing that touches files, git index bits, or plugin state. It is
deterministic and idempotent; this skill is not. Output is English — translate it into the
user's language.

### The engine never asks — it refuses with a code

When an action needs a decision from the user, the engine does not prompt; it **refuses
with exit 2** and a machine code, so you ask and re-run with a flag. Exit 3 means the place
or state is wrong (relay, do not retry); exit 1 is an unexpected failure (relay verbatim).
The codes and the exact question/flag for each are in
[references/errors.md](references/errors.md) — read it whenever a call returns a
`REFUSED` line. In short:

- `TIER_REQUIRED` / `CHOICE_REQUIRED` → ask, re-run `install …`
- `CONFIRM_REQUIRED` → confirm the loss shown in `data`, re-run with `--yes`
- `UNKNOWN_ORIGIN` → ask which to keep, re-run `save … --with …`

Conflict behaviour (`mode`, `onConflict`, what "blocked by team" means) is documented in
[references/conflicts.md](references/conflicts.md).

## Intents

Three of these operate at different layers and are easy to confuse. Keep them straight
before routing:

| | | |
|---|---|---|
| `install` | brings a plugin **onto this machine** | once, ever |
| `equip` | turns an installed plugin on **in this worktree only** | outside the preset |
| `preset` | puts a whole **preset** on this worktree | the preset itself |

| Intent | Meaning |
|---|---|
| `install <github-url> <tier>` | Install a plugin and place it at a tier: `native` (on everywhere), `resident` (on wherever loadout is used), or `guest` (installed but off — a preset candidate). **If the tier is missing, ask the user before running.** Only `native` leaves user scope on. Idempotent — re-running with a plugin id and a different tier just moves it to that tier. |
| `uninstall <plugin@marketplace>` | Remove a plugin and clean up references to it in presets. Takes a plugin id, never a URL. **Confirm first** — it drops the plugin's data directory. |
| `preset <name>` | Put a preset on this worktree. Also how you switch — it resets to the team baseline first. |
| `sync` | Pull the team's changes into this worktree, keeping the loadout. |
| `status` | What is enabled here, and where each plugin came from. |
| `doctor [--fix]` | Find typos, zombie ids, and settings that defeat loadouts. `--fix` repairs drift. |
| `equip <plugin@marketplace>` | Equip one installed plugin in this worktree only — it becomes a **walk-in** (dropped when you switch presets, unless `--keep-walkins`). |
| `unequip <plugin@marketplace>` | Undo an `equip`. |
| `save <name>` | Save this worktree's current loadout as a new preset. |
| `list` | List defined presets **and the installed plugins you can add** (each marked with its role — native/resident/in a preset — or nothing if it's a free candidate). This is how you see what's available before building a preset. |
| `new <name> [--from=<name>]` | Define a new preset. |
| `edit <name>` | Edit a preset. |
| `delete <name>` | Delete a preset. **Confirm first.** |

Every intent also has its own slash command (`/loadout:preset`, `/loadout:status`, …),
so all thirteen autocomplete under `/loadout:`. **A slash command tolerates natural language
after the verb** — `/loadout:install <url> 이거 설치해줘` works, not just the bare arguments:

- The four with no argument (`status`, `list`, `sync`, `doctor`) run the engine inline; the
  engine ignores any stray words the user typed.
- The nine that take an argument (`preset`, `equip`, `unequip`, `save`, `install`, `new`,
  `edit`, `delete`, `uninstall`) are model-mediated: the command reads the user's words,
  extracts the real argument (id, name, url, tier), and calls the engine cleanly. This is
  also where confirmation (`delete`, `uninstall`) and input assembly happen.

The colon-verb pins the intent; the words after it are a natural-language slot.

## Rules

- **Never disable `loadout` itself.** The engine enforces this, but do not construct a
  call that tries.
- **`delete` and `uninstall` require explicit confirmation.** Everything else runs directly.
- **Report what got turned off.** When a preset excludes something the team had enabled,
  say so — do not let it happen silently.
- **Mention restarts only when the engine says so.** Skills apply immediately; MCP servers
  need a session restart.
