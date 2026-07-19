# The five tiers — why a plugin is on

A plugin that is on is on for **exactly one reason**, its *status*. The five reasons form
a three-level tree, each split by one question:

```
who enabled it?           team ─────────────── committed by the team, not yours to manage
                          │
                          └ mine
                            how broad is the promise?
                            ├ native ────────── on everywhere (like loadout itself); the
                            │                    one place user scope stays on
                            └ per-worktree
                              persistent or ad hoc?
                              ├ resident ─────── on in every worktree you work in
                              └ this worktree only
                                ├ booked ─────── a member of the applied preset
                                └ walk-in ────── equipped here, ad hoc
```

Priority when a plugin could qualify for several (it is recorded in more than one place):
**native > resident > booked > walk-in > team.** The broader promise is the reason it is
on. The engine already resolves this; `status` reports the single winning tier.

## Two levels people confuse

- **preset** is the *saved bundle* — a named list of plugins (`backend = feature-dev,
  supabase`). It lives in `presets.json` and is worktree-agnostic.
- **booked** is a *plugin's status* when it is on because the applied preset names it.

So "the backend **preset**" is the definition; a plugin shown as **booked** is on because
that preset is applied here.

## Answering "why is this plugin on?"

Read the tier from `status` and answer with the reason, not just the label:

| Tier | Say |
|---|---|
| `team` | the team committed it in `.claude/settings.json`; every worktree gets it unless a preset excludes it |
| `native` | it is installed native — on in every worktree, everywhere; that is the only tier that stays enabled at user scope |
| `resident` | it is a resident — loadout re-enables it in every worktree you use |
| `booked` | it is a member of the `<name>` preset, which is applied here |
| `walk-in` | it was equipped here ad hoc; it drops on the next preset switch unless kept |
| `unknown` | it is on at project or user scope with no recorded reason — surface it and suggest `doctor` |

Where a plugin is **off** that the team had enabled, say the preset excluded it (exclusive
mode) — do not let that pass silently.
