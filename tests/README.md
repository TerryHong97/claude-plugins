# Tests

```bash
bash tests/run.sh          # the whole suite
bash tests/run.sh M4       # one group (M1, M3, M4, M5, M6, E2E, NL, DR)
```

The suite is structured in three layers, each isolated so it can never touch your real
Claude Code environment:

| Layer | How | Isolation | What it checks |
|---|---|---|---|
| **L1 unit** | `CLAUDE_CONFIG_DIR` override + a fake `claude` shim on `PATH` that records calls and mutates fixtures | full | engine logic, refusal codes, output — fast and deterministic |
| **L2 integration** | `CLAUDE_CONFIG_DIR` isolation + the **real** `claude` CLI + a directory marketplace | full | the real CLI path — that `install`/`enable` actually write the right files |
| **L3 E2E** | a real git worktree, **backup → run → verify → restore** | manual | real usage: MCP reconnect, autocomplete, misfires |

The shim works because the engine finds the CLI as `claude` on `PATH`; the isolation works
because the engine resolves `<CFG>` (`$CLAUDE_CONFIG_DIR`) the same way the CLI does.

Files: `fixture.sh` (fixture builder), `fake-claude` (the L1 shim), `run.sh` (the runner).
