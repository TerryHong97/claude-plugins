# Changelog

All notable changes to this plugin are documented here.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- Plugin skeleton: manifest, root skill, `loadout:apply` skill, MIT license.
- `docs/loadout/DESIGN.md` — the full design, its measurements, and its dead ends.

### Changed

- Moved into a multi-plugin marketplace. The repository is now
  `TerryHong97/claude-plugins`, holding marketplace `terryhong97` with one directory
  per plugin; `plugins/loadout/` is the first. The marketplace name is unchanged, so
  the install id is still `loadout@terryhong97`.
- Dropped `metadata.version` from the marketplace manifest. It is meaningless when a
  marketplace holds many independently versioned plugins, and dropping it leaves
  `version` in exactly two places, both cross-checked by `claude plugin tag` and
  `claude plugin validate`.

### Removed

- `disable-model-invocation` on the `apply` skill. It removes a skill from the model's
  listing, and the slash parser reads that same listing — so it also removed
  `/loadout:apply`, which returned `Unknown command`. A skill cannot be hidden from the
  model while staying user-invocable. Misfire defence now lives in each skill's
  description (TRIGGER/SKIP), which makes `claude plugin eval` a requirement rather
  than a nicety.

### Note

Nothing is released yet. `bin/loadout` does not exist, so the plugin does nothing if
installed. The first tag will be `loadout--v0.1.0`.
