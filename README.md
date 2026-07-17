# terryhong97's Claude Code plugins

A small marketplace of [Claude Code](https://claude.com/claude-code) plugins.

```bash
claude plugin marketplace add TerryHong97/claude-plugins
```

## Plugins

| Plugin | What it does | Status |
|---|---|---|
| [**loadout**](plugins/loadout) | Enable a different set of plugins in each git worktree. One repository, many loadouts. | Early — design done, engine not written |

Install one with:

```bash
claude plugin install loadout@terryhong97
```

## Layout

```
.claude-plugin/marketplace.json   the marketplace: which plugins live here
plugins/<name>/                   one directory per plugin, each with its own
                                  README, LICENSE, CHANGELOG, and version
docs/<name>/                      design documents, kept out of the plugin
                                  directories so they aren't scanned as components
```

Each plugin is versioned and tagged on its own (`loadout--v0.1.0`); there is no
repository-wide version.

## License

MIT — see [LICENSE](LICENSE). Each plugin also carries its own copy.
