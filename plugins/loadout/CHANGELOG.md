# Changelog

All notable changes to this plugin are documented here.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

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

Nothing is released yet. `bin/loadout` does not exist, so the plugin does nothing if
installed. The first tag will be `loadout--v0.1.0`.
