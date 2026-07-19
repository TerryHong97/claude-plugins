# loadout

[![English](https://img.shields.io/badge/English-2ea44f?style=flat-square)](README.md) [![한국어](https://img.shields.io/badge/한국어-8b949e?style=flat-square)](README.ko.md)

**Run a different set of Claude Code plugins in each git worktree — one repository, many loadouts.**

> *Loadout* is borrowed from games: the kit you pick for the mission you're on.

> **Status: `v0.1.2`** — the engine, SessionStart hook, 13 commands, and docs are all in,
> covered by an 82-case test suite and a 10/10 misfire probe. Full design in
> [`docs/loadout/DESIGN.md`](../../docs/loadout/DESIGN.md).

## The problem

Say you keep ten Claude Code plugins installed. No single task uses all ten: your **frontend**
worktree wants a design system and a component library; your **backend** worktree wants a
database plugin and an API helper; a quick **bug-hunt** wants none of them.

But plugins are all-or-nothing per machine. Every session loads all ten — their skills and
MCP servers pile into your context, their instructions step on each other, and when
something misfires you can't tell which plugin caused it. You *could* toggle them by hand
each time you switch tasks, except Claude Code keeps a single global on/off list: there's no
way to say *"these three, but only in this worktree."*

So "is this plugin on?" needs a **per-worktree** answer, and Claude Code can only give a
per-machine one.

## What loadout does

loadout adds the missing switch. A **preset** is a named set of plugins for one kind of
work; apply it to a worktree and exactly those plugins turn on — **there and nowhere else**:

```
frontend  →  design-system, component-lib
backend   →  supabase, api-helper
bugfix    →  (nothing extra)
```

Switching a worktree to another preset is one command — loadout resets to a clean baseline
first, so nothing leaks from the previous task. Worktrees are cheap, so you keep one per
kind of work, each carrying its own loadout. Your teammates never see any of it (see
[Under the hood](#under-the-hood)).

## Install

```bash
claude plugin marketplace add TerryHong97/claude-plugins
claude plugin install loadout@terryhong97
```

loadout itself stays on in every worktree — it's the one plugin that should always be
available. Everything else you manage through it stays off until a preset turns it on.

## Quickstart

```bash
# in a worktree, setting up "backend" work
/loadout:install https://github.com/acme/db-helper guest   # onto your machine, off by default
/loadout:new backend --plugins db-helper@acme,api-tools@acme
/loadout:preset backend      # this worktree now runs exactly the backend set
/loadout:status              # what's on here, and why each plugin is on

# later — same worktree, different work
/loadout:preset frontend     # resets to the team baseline, then applies frontend
```

Every command autocompletes under `/loadout:`, and you can write plain words after the verb
— `/loadout:install https://github.com/acme/db-helper as a guest please` works, not just the
bare arguments.

## Commands

**Look around**
- `status` — what's on in this worktree, and the reason each plugin is on
- `list` — your presets, and the installed plugins you can still add to one

**Switch the worktree**
- `preset <name>` — turn on exactly that preset's plugins here (this is also how you switch)
- `sync` — pull the team's baseline changes in without losing your loadout

**Add something to this worktree only**
- `equip <plugin>` — turn one installed plugin on here, ad hoc (a *walk-in*)
- `unequip <plugin>` — undo an `equip`

**Build presets**
- `new <name>` — define a preset (`--from <preset>` to copy one, `--plugins a@b,c@d` to fill it)
- `edit <name>` — add or remove plugins, or rename it
- `save <name>` — snapshot what's on here now as a new preset
- `delete <name>` — remove a preset (asks first)

**Get plugins onto your machine**
- `install <url|id> <tier>` — install and place at a tier: `native`, `resident`, or `guest`
- `uninstall <id>` — remove a plugin and clean up any preset that named it (asks first)

**Keep it healthy**
- `doctor [--fix]` — find (and repair) settings that quietly defeat loadouts

## Why is a plugin on?

`status` reports every enabled plugin with **one** reason it's on — its **tier**:

| Tier | It's on because… |
|---|---|
| `team` | the team committed it in `.claude/settings.json`; every worktree gets it unless a preset excludes it |
| `native` | you installed it to be on **everywhere** (like loadout itself) — the one tier that stays enabled machine-wide |
| `resident` | it rides along in **every worktree you work in** |
| `booked` | it's a member of the **preset applied here** |
| `walk-in` | you **equipped it here** ad hoc; it drops on the next preset switch unless you keep it |

When more than one could apply, the broadest promise wins:
`native > resident > booked > walk-in > team`. (Note the two words that are easy to mix up:
a **preset** is the saved set; **booked** is a plugin's status when it's on *because* of one.)

## Under the hood

*Optional — skip this unless you're curious how the per-worktree switch is possible.*

Claude Code's `project` scope is the only per-directory one, but the design long avoided it:
`.claude/settings.json` is a file teams commit, and nobody wants their personal plugin list
in a pull request. The trick is that **the file and the commit are separable** — a
worktree's `.claude/settings.json` can hold your loadout and simply never leave the worktree:

| when the file is… | it's hidden with… | because… |
|---|---|---|
| **untracked** (team doesn't use it) | `.git/info/exclude` | exclude only works on untracked files |
| **tracked** (team commits it) | `git update-index --skip-worktree` | exclude is a no-op here; the index bit is the only lever |

Between the two modes, every case is covered — and git keeps the team's committed version
intact, which is the whole point: **`git show HEAD:` is the baseline.** Switching presets
resets to it (nothing accumulates), conflicts are judged against it, and `save` diffs
against it to tell *"what the team enabled"* from *"what I enabled."*

No state file, no daemon, no fork of anything. A SessionStart hook reads four files
(~14 ms) and speaks only when something is actually wrong — it never pushes a dashboard at
you on startup.

## Docs

- [`docs/loadout/DESIGN.md`](../../docs/loadout/DESIGN.md) — the real document: the mechanism,
  forty-odd measured behaviours of Claude Code and git, every edge case, and the alternatives
  that were tried and dropped, with the reason why.
- [`docs/loadout/ENGINE.md`](../../docs/loadout/ENGINE.md) — the engine's interface contract.
- [`docs/loadout/BUILD.md`](../../docs/loadout/BUILD.md) — the build plan.

The design is written to be falsified: eight of its assumptions have already been overturned
by measurement — one of them load-bearing — and each is kept on the record rather than
quietly fixed.

## License

MIT © 2026 TerryHong97
