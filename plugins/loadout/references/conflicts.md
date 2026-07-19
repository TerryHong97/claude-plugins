# Mode and onConflict — how a preset meets the team baseline

A worktree's committed `.claude/settings.json` is the **team baseline**: the plugins the
team turned on for everyone. Applying a preset has to decide what happens to the team's
plugins and to disagreements. Two knobs, both stored in `_loadout`, both with a safe
default.

## `mode` — what happens to the team's on-plugins that the preset does not name

| mode | effect |
|---|---|
| `exclusive` *(default)* | only the preset (∪ residents ∪ walk-ins) stays on; the team's other plugins are turned **off** here. Reported as `disabled_from_team` — always tell the user what got turned off. |
| `additive` | the team's plugins stay on, and the preset adds on top. Nothing the team enabled is turned off. |

Exclusive gives a clean, known set per worktree. Additive treats the preset as an
overlay on the team's baseline.

## `onConflict` — who wins when the preset wants a plugin the team turned *off*

The team can commit a plugin as `false` (a deliberate disable). If a preset names that
same plugin, they disagree.

| onConflict | effect |
|---|---|
| `team` *(default)* | the team's deliberate `false` wins; the plugin stays off and is reported in `blocked_by_team`. Conservative — respects the team's choice. |
| `mine` | the preset wins; the plugin is turned on here anyway. |

`blocked_by_team` in the output names exactly the plugins this rule held back. `none` is
the common case.

## The two are orthogonal

`mode` is about the team's **on**-plugins the preset is silent on; `onConflict` is about
the team's **off**-plugins the preset explicitly wants on. A single `preset` apply can
report both `disabled_from_team` (mode) and `blocked_by_team` (onConflict).

These live in `_loadout` and persist across applies until changed. They are not yet
exposed as flags on `preset`; edit `_loadout` in the worktree's settings, or raise it as a
feature. The defaults (`exclusive` + `team`) are the safe, predictable pair.
