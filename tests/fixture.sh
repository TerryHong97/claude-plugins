#!/usr/bin/env bash
# Fixture builder for loadout tests. Source this, then call fx_init and the fx_*
# seeders. Everything lives under a throwaway CLAUDE_CONFIG_DIR, so nothing here
# can touch the user's real environment.
#
#   fx_init                 fresh CFG + git repo + one linked worktree + fake claude
#   fx_installed a@b ...     mark plugins installed (user scope)
#   fx_user_true a@b ...     set user-scope enabledPlugins true
#   fx_user_false a@b ...    set user-scope enabledPlugins false
#   fx_team '<json>'         commit .claude/settings.json as the team baseline
#   fx_presets '<json>'      write loadout/presets.json
#   lo <args...>             run the engine in the worktree, isolated
#   lo_main <args...>        run the engine in the MAIN worktree
#   fx_cleanup               remove temp dirs

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ENGINE="$REPO_ROOT/plugins/loadout/bin/loadout"
PLUGIN_ROOT="$REPO_ROOT/plugins/loadout"
FAKE_CLAUDE="$REPO_ROOT/tests/fake-claude"

fx_init() {
  FXROOT="$(mktemp -d)"
  CFG="$FXROOT/cfg"
  REPO="$FXROOT/repo"
  SHIM="$FXROOT/shim"
  mkdir -p "$CFG/plugins" "$CFG/loadout" "$SHIM"
  cp "$FAKE_CLAUDE" "$SHIM/claude"
  chmod +x "$SHIM/claude"

  git init -q -b main "$REPO"
  ( cd "$REPO" && git config user.email t@t.t && git config user.name t \
      && echo hi > README.md && git add -A && git commit -qm init )
  ( cd "$REPO" && git worktree add -q wt -b wtbranch >/dev/null 2>&1 )
  WT="$REPO/wt"

  printf '{\n  "enabledPlugins": {}\n}\n' > "$CFG/settings.json"
  printf '{\n  "version": 2,\n  "plugins": {}\n}\n' > "$CFG/plugins/installed_plugins.json"
  printf '{}\n' > "$CFG/plugins/known_marketplaces.json"
}

_pyjson() { python3 - "$@"; }

fx_installed() {
  CFG="$CFG" _pyjson "$@" <<'PY'
import json,os,sys
from pathlib import Path
cfg=Path(os.environ["CFG"]); p=cfg/"plugins"/"installed_plugins.json"
d=json.loads(p.read_text())
for pid in sys.argv[1:]:
    d.setdefault("plugins",{})[pid]=[{"scope":"user","installPath":str(cfg/"plugins"/"cache"/pid.replace("@","/")),"version":"0.0.0"}]
p.write_text(json.dumps(d,indent=2)+"\n")
PY
}

_fx_user() {
  local val="$1"; shift
  CFG="$CFG" VAL="$val" _pyjson "$@" <<'PY'
import json,os,sys
from pathlib import Path
p=Path(os.environ["CFG"])/"settings.json"; val=os.environ["VAL"]=="true"
d=json.loads(p.read_text())
for pid in sys.argv[1:]:
    d.setdefault("enabledPlugins",{})[pid]=val
p.write_text(json.dumps(d,indent=2)+"\n")
PY
}
fx_user_true()  { _fx_user true  "$@"; }
fx_user_false() { _fx_user false "$@"; }

fx_team() {
  mkdir -p "$REPO/.claude"
  printf '%s\n' "$1" > "$REPO/.claude/settings.json"
  ( cd "$REPO" && git add .claude/settings.json && git commit -qm "team settings" )
  # the linked worktree must have the team commit in its own history (as in real use)
  ( cd "$WT" && git reset --hard -q main )
}

fx_presets() {
  printf '%s\n' "$1" > "$CFG/loadout/presets.json"
}

# Seed the linked worktree's .claude/settings.json directly (for read-only tier tests).
fx_wt() {
  mkdir -p "$WT/.claude"
  printf '%s\n' "$1" > "$WT/.claude/settings.json"
}

lo() {
  ( cd "$WT" && CLAUDE_CONFIG_DIR="$CFG" CLAUDE_PLUGIN_ROOT="$PLUGIN_ROOT" \
      PATH="$SHIM:$PATH" python3 "$ENGINE" "$@" )
}

lo_main() {
  ( cd "$REPO" && CLAUDE_CONFIG_DIR="$CFG" CLAUDE_PLUGIN_ROOT="$PLUGIN_ROOT" \
      PATH="$SHIM:$PATH" python3 "$ENGINE" "$@" )
}

fx_cleanup() { [ -n "$FXROOT" ] && rm -rf "$FXROOT"; }
