# loadout

**Enable a different set of Claude Code plugins in each git worktree. One repository, many loadouts.**

> *Loadout* is borrowed from games: the kit you pick for the mission you're on.

> **Status: early. Not usable yet.** The design is finished ([`docs/loadout/DESIGN.md`](../../docs/loadout/DESIGN.md)); the engine is not written. Stars welcome, bug reports premature.

## The problem

Install ten plugins and every session gets all ten. Their instructions collide, their MCP
servers and skill metadata eat context, and when something misfires you can't tell which
plugin did it.

But you don't want *fewer* plugins — you want **different ones per task**. The sets
overlap, so "is this plugin on?" has to be answered per worktree, not per machine:

```
frontend = A, B, C      backend = C, D, E      bugfix = B, E, F
```

Claude Code has no per-worktree switch. Its settings scopes are user (global), project
(directory), and local — and `local`, despite the name, resolves through git's **common**
directory, so all fourteen of your worktrees share one file. Isolation is zero.

## The idea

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

No state file. No daemon. No fork of anything.

## Usage

```bash
/loadout:preset backend      # this worktree runs backend now
/loadout:status              # what's on, and why each plugin is on
/loadout:equip vercel@...    # just here, just for now (a walk-in)
/loadout:save backend-plus   # that combination was good
```

## Install

Not yet. When it ships:

```bash
claude plugin marketplace add TerryHong97/claude-plugins
claude plugin install loadout@terryhong97
```

## Design

[`docs/loadout/DESIGN.md`](../../docs/loadout/DESIGN.md) is the real document — the
mechanism, forty-odd measured behaviours of Claude Code 2.1.211 and git, every edge case,
and the alternatives that were tried and dropped with the reason why.

It is written to be falsified. Eight assumptions in it have already been overturned by
measurement, including one the entire design rested on. Each is recorded rather than
quietly fixed.

## License

MIT © 2026 TerryHong97
