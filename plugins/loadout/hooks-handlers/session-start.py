#!/usr/bin/env python3
"""loadout SessionStart hook — automatic detection (DESIGN §9).

Reads four files (no `claude plugin list`, no team-baseline git show) plus one
cheap `git rev-parse` for worktree/main, so it stays well under 0.1s. Emits the
five judgments of §9.2 ONLY when something is wrong — a healthy session says
nothing (the user asks for status when they want it; the hook does not push it).
Pointers name current actions (doctor/preset), not the dropped `adopt`.
"""
import importlib.machinery
import importlib.util
import json
import sys
from pathlib import Path

# Reuse the engine as a module (bin/loadout has no .py extension, so name a loader).
_ENGINE = Path(__file__).resolve().parent.parent / "bin" / "loadout"
try:
    _loader = importlib.machinery.SourceFileLoader("loadout_engine", str(_ENGINE))
    _spec = importlib.util.spec_from_loader("loadout_engine", _loader)
    E = importlib.util.module_from_spec(_spec)
    _loader.exec_module(E)
except Exception:
    sys.exit(0)  # never break a session on our account


def main():
    try:
        payload = json.load(sys.stdin)
    except Exception:
        payload = {}
    cwd = payload.get("cwd") or str(Path.cwd())

    installed = E.read_json(E.p_installed(), {"plugins": {}}).get("plugins", {}) or {}
    user = E.read_json(E.p_user_settings(), {}).get("enabledPlugins", {}) or {}
    pf = E.read_json(E.p_presets(), {})
    presets = pf.get("presets", {}) if isinstance(pf, dict) else {}
    resident = pf.get("_resident", []) or []
    native = pf.get("_native", []) or []
    name = E.self_name()

    kind, _, toplevel = E.worktree_info(cwd)
    wt_settings = {}
    if toplevel:
        wt_settings = E.read_json(Path(toplevel) / ".claude" / "settings.json", {})
    loadout_meta = wt_settings.get("_loadout")

    def is_installed(pid):
        return pid in installed or E.id_name(pid) == name

    warns = []

    # 1. loadout vanished (in a linked worktree but no _loadout yet)
    if kind == "linked" and not loadout_meta:
        warns.append("this worktree has no loadout yet → /loadout:preset <name>")

    # 2. UI-installed pollution (user-scope true, not self / _native / _resident)
    stray = [
        pid
        for pid, on in user.items()
        if on and E.id_name(pid) != name and pid not in native and pid not in resident
    ]
    if stray:
        warns.append(
            f"{len(stray)} plugin(s) enabled at user scope but unmanaged: "
            f"{', '.join(sorted(stray))} → run /loadout:doctor"
        )

    # 3. zombie ids (referenced but not installed)
    zombies = set()
    for members in presets.values():
        zombies |= {m for m in members if not is_installed(m)}
    zombies |= {r for r in resident + native if not is_installed(r)}
    if zombies:
        warns.append(
            f"{len(zombies)} reference(s) to uninstalled plugins: "
            f"{', '.join(sorted(zombies))} → /loadout:doctor --fix"
        )

    # 4. main worktree polluted
    if kind == "main" and loadout_meta:
        warns.append("the main worktree carries a loadout; it should not → /loadout:doctor")

    # 5. repo-wide settings.local.json enabledPlugins (defeats every worktree)
    if toplevel:
        local = E.read_json(Path(toplevel) / ".claude" / "settings.local.json", {})
        if local.get("enabledPlugins"):
            warns.append(
                "settings.local.json has enabledPlugins — it is repo-wide and overrides "
                "every worktree's loadout → remove it"
            )

    if not warns:
        sys.exit(0)  # healthy: stay silent

    lines = ["loadout noticed:"] + [f"  ⚠ {w}" for w in warns]
    print(
        json.dumps(
            {
                "hookSpecificOutput": {
                    "hookEventName": "SessionStart",
                    "additionalContext": "\n".join(lines),
                }
            }
        )
    )
    sys.exit(0)


if __name__ == "__main__":
    main()
