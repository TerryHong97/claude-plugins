# Changelog

All notable changes to this plugin are documented here.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.1.3] - 2026-07-19

### Changed

- `list` now expands each preset into a tree of its member plugins (`├─`/`└─`) instead of
  showing only a count, so you can see what a preset contains at a glance. Members that
  aren't installed are flagged `(not installed)`; `--json` gains a `members` array per preset.

### Docs

- Refactored all four READMEs (root + plugin, English + Korean) for readability — a
  scenario-first problem statement, a grouped command reference, and an optional "under the
  hood" section. The Korean translations were rewritten in polite 존댓말.
- Removed `docs/loadout/BUILD.md` (a spent build plan); its three-layer test strategy moved
  to `tests/README.md`.

## [0.1.2] - 2026-07-19

### Changed

- Slash commands now tolerate **natural language after the verb** — `/loadout:install <url>
  이거 설치해줘` works, not just the bare arguments. The nine argument-taking commands
  (`preset`, `equip`, `unequip`, `save`, `install`, and the already-interactive `new` /
  `edit` / `delete` / `uninstall`) are model-mediated: the command reads the user's words and
  extracts the real argument before calling the engine. The four no-argument commands
  (`status`, `list`, `sync`, `doctor`) still run inline, and the engine now ignores any
  trailing words instead of erroring on them (`doctor` additionally maps a "fix it" phrasing
  to `--fix`).

## [0.1.1] - 2026-07-19

### Changed

- `list` now also shows the **installed candidate plugins** — the pool you can put in a
  preset — not just the presets. Each is annotated with its role (`native`, `resident`,
  `in <preset>`) or left blank when it's a free candidate; loadout itself is excluded.
  Fills the gap where a first-time user had no command to answer "what can I add to a
  preset?" (`new` created an empty preset without offering candidates). `--json` gains an
  `installed` array.

## [0.1.0] - 2026-07-19

First release. Tagged `loadout--v0.1.0`.

### Added

- `bin/loadout` — the engine (python3, stdlib only, ~3.9+). All 13 actions per
  `docs/loadout/ENGINE.md`, the five-tier state model, the write pipeline (self-defense →
  resident re-apply → hide → verify/rollback → atomic), and refusal-code dialogue.
- SessionStart hook (`hooks/hooks.json` + `hooks-handlers/session-start.py`): five
  file-only judgments (~14ms), silent when healthy — it alerts on breakage, it does not
  push a status dashboard.
- `commands/` — 13 slash commands (`/loadout:<action>`): 9 run the engine inline and relay,
  4 (new/edit/delete/uninstall) gather input or confirmation first.
- `references/` — errors.md (refusal codes → question + flag), tiers.md, conflicts.md.
- `tests/` — fixture builder + fake-claude shim + runner (71 cases), and `evals/` (10
  misfire cases; the defence itself measured 10/10 via `claude -p` probes).
- Plugin skeleton: manifest, root skill, MIT license.
- `install`/`uninstall` actions. Unlike a vanilla `claude plugin install`, these disable the
  plugin at user scope afterwards — which is what makes it eligible for a preset rather than
  something forced on every worktree. `install` takes a GitHub link and a tier (`native`/`resident`/`guest`); if the tier is
  missing, the user must be asked.
- `docs/loadout/DESIGN.md` — the full design, its measurements, and its dead ends.

### Changed

- Vocabulary: a **preset** is a saved named set of plugins; a **loadout** is what a worktree
  actually has on (its preset plus any walk-ins). Earlier revisions called both a
  "loadout" — but the design's own metadata is `{preset, walk_in}`, so they were never one
  concept. `loadouts.json` is now `presets.json`.
- Tiers: a plugin is on for exactly one of five reasons, named as residency —
  **team** (committed by the team), **native** (everywhere, like loadout itself),
  **resident** (every worktree you work in), **booked** (a member of the applied preset),
  **walk-in** (equipped here, ad hoc). Two levels, kept distinct: `preset` names the saved
  bundle; `booked` is a plugin's status when it comes from one. Data keys: `_native`,
  `_resident`, `_loadout.{preset, walk_in}`. `native` is what makes loadout able to bootstrap
  itself, and the one place user scope stays on.
- Actions: `apply` → `preset` (it sets the `_loadout.preset` field, and the name now says
  so). `add`/`drop` → `equip`/`unequip` (they produce walk-ins): `add` read as `install`, and
  the three layers needed separating — install (onto the machine), equip (this worktree
  only), preset (the whole set). Equip is the loadout world's canonical verb for putting an
  item on.
- Moved into a multi-plugin marketplace. The repository is now
  `TerryHong97/claude-plugins`, holding marketplace `terryhong97` with one directory
  per plugin; `plugins/loadout/` is the first. The marketplace name is unchanged, so
  the install id is still `loadout@terryhong97`.
- Dropped `metadata.version` from the marketplace manifest. It is meaningless when a
  marketplace holds many independently versioned plugins, and dropping it leaves
  `version` in exactly two places, both cross-checked by `claude plugin tag` and
  `claude plugin validate`.

### Removed

- The `skills/` directory. Sub-skills are gone: the root skill routes natural language
  straight to the engine, deterministic paths get a `commands/` entry that runs the engine
  inline, and per-intent detail lives in `references/` that the root reads only when it
  needs it. A sub-skill would have added a model round-trip and an always-on description
  for nothing.
- `disable-model-invocation` on the `apply` skill. It removes a skill from the model's
  listing, and the slash parser reads that same listing — so it also removed
  `/loadout:apply`, which returned `Unknown command`. A skill cannot be hidden from the
  model while staying user-invocable. Misfire defence now lives in each skill's
  description (TRIGGER/SKIP), which makes `claude plugin eval` a requirement rather
  than a nicety.

### Note

`bin/loadout` (the python3 engine, all 13 actions), the SessionStart hook, `commands/`
(13 slash commands), and `references/` are implemented and covered by `tests/run.sh`
(71 cases) plus a `claude -p` misfire probe (10/10). Autocomplete and MCP-reconnect-on-restart
still want a real interactive session to confirm.
