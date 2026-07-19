# loadout

[![English](https://img.shields.io/badge/English-2ea44f?style=flat-square)](README.md) [![한국어](https://img.shields.io/badge/한국어-8b949e?style=flat-square)](README.ko.md)

**Enable a different set of Claude Code plugins in each git worktree. One repository, many loadouts.**

> *Loadout* is borrowed from games: the kit you pick for the mission you're on.

> **Status: `v0.1.0`, pre-release.** The engine, hook, 13 commands, and docs are
> implemented and covered by a 71-case test suite plus a 10/10 misfire probe. Not yet
> tagged or pushed as a release. See [`docs/loadout/DESIGN.md`](../../docs/loadout/DESIGN.md).

## Overview

Install ten plugins and every session gets all ten. Their instructions collide, their MCP
servers and skill metadata eat context, and when something misfires you can't tell which
plugin did it.

But you don't want *fewer* plugins — you want **different ones per task**. The sets
overlap, so "is this plugin on?" has to be answered per worktree, not per machine:

```
frontend = A, B, C      backend = C, D, E      bugfix = B, E, F
```

Claude Code has no per-worktree switch. loadout adds one: a **preset** is a named set of
plugins, and applying it to a worktree enables exactly those plugins **there and nowhere
else**. Other worktrees of the same repository are untouched.

## Install

```bash
claude plugin marketplace add TerryHong97/claude-plugins
claude plugin install loadout@terryhong97
```

loadout installs at user scope and stays on in every worktree — it's the one plugin that
should always be available. Every *other* plugin you then manage through loadout stays off
until a preset turns it on — see [Tiers](#tiers).

## Quickstart

```bash
# in a fresh worktree
/loadout:install github.com/acme/feature-dev guest   # onto the machine, off by default
/loadout:new backend --plugins feature-dev@…,supabase@…
/loadout:preset backend        # this worktree now runs exactly the backend set
/loadout:status                # what's on here, and why each plugin is on
```

Switch a worktree to a different kind of work with one command:

```bash
/loadout:preset frontend       # resets to the team baseline, then applies frontend
```

## Commands

All thirteen autocomplete under `/loadout:`.

| Command | What it does |
|---|---|
| `status` | What's enabled in this worktree, and the reason each plugin is on. |
| `list` | The presets you've defined; marks which is applied here. |
| `preset <name>` | Apply a preset to this worktree (also how you switch). |
| `sync` | Pull the team's baseline changes in while keeping your loadout. |
| `equip <plugin@mp>` | Turn one installed plugin on **here only** (a walk-in). |
| `unequip <plugin@mp>` | Undo an `equip`. |
| `save <name>` | Save this worktree's current loadout as a new preset. |
| `new <name>` | Define a new preset (`--from <preset>`, `--plugins a@b,c@d`). |
| `edit <name>` | Add/remove plugins in a preset, or rename it. |
| `delete <name>` | Delete a preset (confirms first). |
| `install <url\|id> <tier>` | Install a plugin at a tier: `native`, `resident`, or `guest`. |
| `uninstall <id>` | Remove a plugin and clean up preset references (confirms first). |
| `doctor [--fix]` | Diagnose (and repair) settings that defeat loadouts. |

## Tiers

A plugin that is on is on for exactly one reason — its **status**:

| Tier | Why it's on |
|---|---|
| `team` | the team committed it in `.claude/settings.json`; every worktree gets it unless a preset excludes it |
| `native` | installed to be on **everywhere** (like loadout itself); the one tier that stays enabled at user scope |
| `resident` | on in **every worktree you work in** |
| `booked` | a member of the **applied preset** |
| `walk-in` | **equipped here** ad hoc; drops on the next preset switch unless kept |

Priority when several could apply: `native > resident > booked > walk-in > team`. A
**preset** is the saved bundle; **booked** is a plugin's status when it comes from one.

## How it works

`project` scope *is* per-directory — it's the only scope that is. Earlier designs
dismissed it because `.claude/settings.json` is a file teams commit, and nobody wants
their personal plugin list in a pull request.

But **the file type and the commit are two separable things.** A worktree's
`.claude/settings.json` can hold your loadout and simply never leave the worktree:

| the file is… | hidden with | because |
|---|---|---|
| **untracked** (team doesn't use it) | `.git/info/exclude` | exclude only works on untracked files |
| **tracked** (team commits it) | `git update-index --skip-worktree` | exclude is a no-op here; the index bit is the only lever |

Two modes, and between them every file is covered. Meanwhile git keeps the team's
committed version intact, which turns out to be the whole trick: **`git show HEAD:` is
the baseline.** Switching loadouts resets to it, so nothing accumulates. Conflicts
compare against it. Saving a loadout diffs against it to tell "what the team enabled"
from "what I enabled."

No state file. No daemon. No fork of anything. A SessionStart hook reads four files
(~14ms) and speaks only when something is wrong — it never pushes a status dashboard at you.

## Design

[`docs/loadout/DESIGN.md`](../../docs/loadout/DESIGN.md) is the real document — the
mechanism, forty-odd measured behaviours of Claude Code 2.1.211 and git, every edge case,
and the alternatives that were tried and dropped with the reason why.
[`ENGINE.md`](../../docs/loadout/ENGINE.md) is the engine's interface contract;
[`BUILD.md`](../../docs/loadout/BUILD.md) is the build plan.

It is written to be falsified. Eight assumptions in it have already been overturned by
measurement, including one the entire design rested on. Each is recorded rather than
quietly fixed.

## License

MIT © 2026 TerryHong97
