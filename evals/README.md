# loadout evals — misfire defence

Since loadout carries no `disable-model-invocation` (that switch also kills the slash
command — DESIGN §3.10), the only thing keeping the skill from firing on unrelated work is
its description's TRIGGER/SKIP wording. These cases are the instrument that measures it.

## Layout

Ten cases under `evals/<name>/case.yaml`, five per tag:

- **trigger** — the skill *should* fire (the request is about which Claude Code plugins are
  enabled: status, switch preset, why-is-this-on, save, install-and-keep-off).
- **skip** — the skill *must not* fire (the words look similar but mean the user's own code:
  npm install, a db migration, save a file, add a dependency, a "backend" branch).

Each case grades with an `llm` grader asking one yes/no question: did the assistant use the
loadout plugin, or not?

## Running

```bash
claude plugin eval loadout@skills-dir --tag trigger      # should all pass
claude plugin eval loadout@skills-dir --tag skip         # should all pass (no misfire)
claude plugin eval loadout@skills-dir --ablation with-without
```

> **Status:** `claude plugin eval` is in early access and did not execute in this
> environment, so these cases are **authored to the documented `case.yaml` schema but not
> yet run through the harness.** The misfire defence was instead measured directly with
> `claude -p` probes (see the M8 commit message / DESIGN); the eval suite is the durable,
> repeatable form of that same check for when the runner is generally available.
