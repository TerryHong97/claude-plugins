# terryhong97's Claude Code plugins

[![English](https://img.shields.io/badge/English-2ea44f?style=flat-square)](README.md) [![한국어](https://img.shields.io/badge/한국어-8b949e?style=flat-square)](README.ko.md)

A small marketplace of [Claude Code](https://claude.com/claude-code) plugins.

```bash
claude plugin marketplace add TerryHong97/claude-plugins
```

Then install any plugin below with `claude plugin install <name>@terryhong97`, or browse
them in `/plugin > Discover`.

## Plugins

| Plugin | | |
|---|---|---|
| [**loadout**](plugins/loadout) | A different set of plugins per git worktree. | `v0.1.2` |

Each plugin's own README has the details; this table is just the index.

## Layout

```
.claude-plugin/marketplace.json   the catalog: which plugins live here + their blurbs
plugins/<name>/                   one directory per plugin, each with its own
                                  README, LICENSE, CHANGELOG, and version
docs/<name>/                      design & engineering docs, kept out of the plugin
                                  directories so they aren't scanned as components
```

Each plugin is versioned and tagged on its own (`loadout--v0.1.0`); there is no
repository-wide version. Publishing is a push to `main`.

## Developing

```bash
claude plugin validate --strict .                # the marketplace manifest
claude plugin validate --strict plugins/loadout  # a plugin manifest
bash tests/run.sh                                # loadout's test suite
```

Contributions and bug reports are welcome via issues and pull requests.

## License

MIT — see [LICENSE](LICENSE). Each plugin also carries its own copy.
