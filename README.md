# terryhong97's Claude Code plugins

[![English](https://img.shields.io/badge/English-2ea44f?style=flat-square)](README.md) [![한국어](https://img.shields.io/badge/한국어-8b949e?style=flat-square)](README.ko.md)

A small marketplace of plugins for [Claude Code](https://claude.com/claude-code). Add it
once, then install any plugin from it:

```bash
claude plugin marketplace add TerryHong97/claude-plugins
claude plugin install <name>@terryhong97
```

Or browse the plugins interactively in `/plugin > Discover`.

## Plugins

- [**loadout**](plugins/loadout) `v0.1.2` — run a different set of plugins in each git
  worktree. One repository, many loadouts.

Each plugin's own README has the full story; this list is just the index.

## How the repo is laid out

```
.claude-plugin/marketplace.json   the catalog — which plugins live here, plus each one's blurb
plugins/<name>/                   one folder per plugin: its code, README, LICENSE, CHANGELOG
docs/<name>/                      design & engineering docs, kept outside the plugin folders
                                  so Claude Code doesn't scan them as plugin components
```

Every plugin is versioned and released on its own — a tag like `loadout--v0.1.2`, with no
repository-wide version number. Publishing is simply a push to `main`.

## Developing

```bash
claude plugin validate --strict .                # check the marketplace manifest
claude plugin validate --strict plugins/loadout  # check a plugin's manifest
bash tests/run.sh                                # run loadout's test suite
```

Issues and pull requests are welcome.

## License

MIT — see [LICENSE](LICENSE). Each plugin also carries its own copy.
