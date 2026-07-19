#!/usr/bin/env bash
# loadout test runner. Groups: M1 tiers/read, M3 preset assets, M4 worktree writes,
# M5 install/uninstall (fake CLI). Every case runs in a throwaway CLAUDE_CONFIG_DIR.
#
#   bash tests/run.sh            run all
#   bash tests/run.sh M4         run one group
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$HERE/fixture.sh"

ONLY="${1:-}"
PASS=0; FAIL=0
OUTF="$(mktemp)"
ok()  { PASS=$((PASS+1)); printf '  \033[32mok\033[0m   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  \033[31mFAIL\033[0m %s\n       %s\n' "$1" "$2"; }

# assert exit code: ae <want> <desc> -- <cmd...>
ae() {
  local want=$1 desc=$2; shift 3
  "$@" >"$OUTF" 2>&1; local got=$?
  if [ "$got" = "$want" ]; then ok "$desc"
  else bad "$desc" "exit $got != $want :: $(tr '\n' '|' <"$OUTF")"; fi
}
# assert python expr over the --json object `o`: aj <desc> <expr> -- <cmd...>
aj() {
  local desc=$1 expr=$2; shift 3
  local out; out="$("$@" --json 2>&1)"
  if printf '%s' "$out" | JX="$expr" python3 -c \
     'import sys,json,os; o=json.load(sys.stdin); sys.exit(0 if eval(os.environ["JX"]) else 7)' 2>/dev/null
  then ok "$desc"; else bad "$desc" "expr{$expr} :: $out"; fi
}
group() { [ -z "$ONLY" ] || [ "$ONLY" = "$1" ]; }

# ---------------------------------------------------------------- M1 tiers / read
if group M1; then
echo "M1 — tier algorithm & read"
fx_init
fx_installed superpowers@cp feature-dev@cp supabase@cp frontend-design@cp \
             company-lint@acme awesome@x
fx_user_false superpowers@cp feature-dev@cp supabase@cp frontend-design@cp
fx_user_true awesome@x
fx_team '{"enabledPlugins":{"company-lint@acme":true,"frontend-design@cp":true}}'
fx_presets '{"presets":{"backend":["feature-dev@cp"]},"_resident":["superpowers@cp"],"_native":["awesome@x"]}'
fx_wt '{"enabledPlugins":{"feature-dev@cp":true,"superpowers@cp":true,"supabase@cp":true,"company-lint@acme":true,"frontend-design@cp":false},"_loadout":{"preset":"backend","walk_in":["supabase@cp"],"mode":"exclusive","onConflict":"team"}}'

t() { python3 -c "import sys,json; o=json.load(sys.stdin); print({p['id']:p['tier'] for p in o['plugins']}.get('$1'))"; }
aj "self is native"          "[p for p in o['plugins'] if 'loadout' in p['id']][0]['tier']=='native'"        -- lo status
aj "native tier (awesome)"   "next(p for p in o['plugins'] if p['id']=='awesome@x')['tier']=='native'"        -- lo status
aj "resident tier"           "next(p for p in o['plugins'] if p['id']=='superpowers@cp')['tier']=='resident'" -- lo status
aj "booked tier"             "next(p for p in o['plugins'] if p['id']=='feature-dev@cp')['tier']=='booked'"   -- lo status
aj "walk-in tier"            "next(p for p in o['plugins'] if p['id']=='supabase@cp')['tier']=='walk-in'"     -- lo status
aj "team tier"               "next(p for p in o['plugins'] if p['id']=='company-lint@acme')['tier']=='team'"  -- lo status
aj "frontend-design off"     "next(p for p in o['plugins'] if p['id']=='frontend-design@cp')['on']==False"    -- lo status
aj "sort: native before team" "[p['tier'] for p in o['plugins']].index('native')<[p['tier'] for p in o['plugins']].index('team')" -- lo status
# unrecorded native anomaly
fx_presets '{"presets":{"backend":["feature-dev@cp"]},"_resident":["superpowers@cp"],"_native":[]}'
aj "UNRECORDED_NATIVE anomaly" "any(a['code']=='UNRECORDED_NATIVE' and a['id']=='awesome@x' for a in o['anomalies'])" -- lo status
aj "list marks applied backend" "next(p for p in o['presets'] if p['name']=='backend')['applied']==True" -- lo list
aj "list shows preset members"  "next(p for p in o['presets'] if p['name']=='backend')['members']==['feature-dev@cp']" -- lo list
# list now also surfaces installed candidates (the pool you can put in a preset)
aj "list shows installed candidates"  "len(o['installed'])==6"                                                    -- lo list
aj "candidate role: in backed preset" "next(c for c in o['installed'] if c['id']=='feature-dev@cp')['presets']==['backend']" -- lo list
aj "candidate role: resident"         "next(c for c in o['installed'] if c['id']=='superpowers@cp')['resident']==True"       -- lo list
aj "candidate free (no role)"         "next(c for c in o['installed'] if c['id']=='supabase@cp')['presets']==[] and not next(c for c in o['installed'] if c['id']=='supabase@cp')['resident']" -- lo list
aj "list excludes self"               "all('loadout'!=c['id'].split('@')[0] for c in o['installed'])"            -- lo list
fx_cleanup
fi

# ---------------------------------------------------------------- M3 preset assets
if group M3; then
echo "M3 — preset asset actions"
fx_init
fx_installed a@m b@m c@m
fx_presets '{"presets":{},"_resident":[],"_native":[]}'
aj "new empty preset"     "o['ok'] and o['members']==[]"                 -- lo new p1
aj "new --plugins"        "sorted(o['members'])==['a@m','b@m']"          -- lo new p2 --plugins a@m,b@m
ae 3 "new NAME_TAKEN"     -- lo new p1
aj "edit --add"           "'c@m' in o['members']"                       -- lo edit p2 --add c@m
aj "edit --remove"        "'a@m' not in o['members']"                    -- lo edit p2 --remove a@m
aj "edit --add uninstalled warns" "any('not installed' in w for w in o['warnings'])" -- lo edit p2 --add zzz@gone
aj "new --from copies"    "'b@m' in o['members']"                        -- lo new p3 --from p2
aj "edit --rename"        "o['preset']=='p2new'"                         -- lo edit p2 --rename p2new
ae 2 "delete needs --yes" -- lo delete p1
aj "delete --yes"         "o['ok']"                                      -- lo delete p1 --yes
# save decomposition + UNKNOWN_ORIGIN
fx_installed x@m
fx_wt '{"enabledPlugins":{"a@m":true,"x@m":true},"_loadout":{"preset":null,"walk_in":["a@m"],"mode":"exclusive","onConflict":"team"}}'
ae 2 "save UNKNOWN_ORIGIN" -- lo save snap
aj "save --with includes chosen" "o['members']==['a@m'] or 'a@m' in o['members']" -- lo save snap --with ''
aj "save --with x picks unknown"  "'x@m' in o['members']"                -- lo save snap2 --with x@m
fx_cleanup
fi

# ---------------------------------------------------------------- M4 worktree writes
if group M4; then
echo "M4 — worktree write pipeline"
fx_init
fx_installed feature-dev@cp supabase@cp superpowers@cp vercel@cp
fx_user_false feature-dev@cp supabase@cp superpowers@cp vercel@cp
fx_presets '{"presets":{"backend":["feature-dev@cp","supabase@cp"],"bad":["ghost@gone"]},"_resident":["superpowers@cp"],"_native":[]}'

aj "preset applies members"  "set(['feature-dev@cp','supabase@cp']).issubset(set(o['enabled']))" -- lo preset backend
aj "resident re-applied"     "any(p['id']=='superpowers@cp' and p['on'] for p in o['plugins'])" -- lo status
aj "preset writes _loadout"  "o['preset']=='backend'"                    -- lo status
ae 3 "preset unknown name"   -- lo preset nope
ae 3 "preset NOT_INSTALLED"  -- lo preset bad
ae 3 "preset no name"        -- lo preset
ae 3 "preset in main worktree" -- lo_main preset backend

# equip -> walk-in, then unequip
aj "equip walk-in"           "'vercel@cp' in o['walk_in']"               -- lo equip vercel@cp
aj "walk-in shows in status" "next(p for p in o['plugins'] if p['id']=='vercel@cp')['tier']=='walk-in'" -- lo status
aj "equip idempotent booked" "o.get('noop')==True"                       -- lo equip feature-dev@cp
ae 3 "equip not installed"   -- lo equip nope@gone
ae 3 "equip self"            -- lo equip loadout@skills-dir
aj "unequip removes walk-in" "'vercel@cp' not in o['walk_in']"           -- lo unequip vercel@cp
ae 3 "unequip non-walkin (booked)" -- lo unequip feature-dev@cp

# preset switch drops walk-ins by default, keeps with flag
lo equip vercel@cp >/dev/null
aj "switch drops walk-in"    "'vercel@cp' in o['dropped_walkins']"        -- lo preset backend
lo equip vercel@cp >/dev/null
aj "keep-walkins keeps it"   "o['dropped_walkins']==[]"                   -- lo preset backend --keep-walkins

# self-defense: team baseline disables loadout -> must be ignored, loadout stays on
fx_init
fx_installed feature-dev@cp
fx_user_false feature-dev@cp
fx_presets '{"presets":{"backend":["feature-dev@cp"]},"_resident":[],"_native":[]}'
fx_team '{"enabledPlugins":{"loadout@skills-dir":false,"feature-dev@cp":true}}'
lo preset backend --json >/dev/null
# self-defense: team committed loadout:false, but the write must never carry it
if python3 -c "import json,sys; d=json.load(open('$WT/.claude/settings.json')); ep=d.get('enabledPlugins',{}); sys.exit(0 if ep.get('loadout@skills-dir') is not False else 7)"; then ok "self-defense: loadout not false in file"; else bad "self-defense" "loadout written false"; fi

# sync
aj "sync reapplies"          "o['ok'] and o['action']=='sync'"           -- lo sync
fx_cleanup
fi

# ---------------------------------------------------------------- M5 install/uninstall
if group M5; then
echo "M5 — install / uninstall (fake CLI)"
fx_init
fx_presets '{"presets":{},"_resident":[],"_native":[]}'
ae 2 "install needs tier"    -- lo install foo@bar
aj "install guest (id)"      "o['ok'] and o['tier']=='guest'"            -- lo install foo@bar guest
if python3 -c "import json,sys; d=json.load(open('$CFG/plugins/installed_plugins.json')); sys.exit(0 if 'foo@bar' in d['plugins'] else 7)"; then ok "installed recorded in installed_plugins.json"; else bad "installed recorded" "missing"; fi
if python3 -c "import json,sys; d=json.load(open('$CFG/settings.json')); sys.exit(0 if d['enabledPlugins'].get('foo@bar')==False else 7)"; then ok "install guest disables at user scope"; else bad "install guest disables" "not false"; fi
aj "re-install moves tier"   "o['moved']==['guest','resident'] and o['tier']=='resident'"  -- lo install foo@bar resident
aj "resident recorded in presets" "'foo@bar' in json.load(open('$CFG/loadout/presets.json'))['_resident']" -- lo status
aj "install native keeps user on" "o['tier']=='native'"                  -- lo install foo@bar native
aj "native recorded"         "'foo@bar' in json.load(open('$CFG/loadout/presets.json'))['_native']" -- lo status
# URL install: single plugin
aj "URL install single"      "o['id']=='solo@mymarket' and o['tier']=='guest'" -- lo install 'test://mymarket/solo' guest
# URL install: many plugins -> CHOICE_REQUIRED
ae 2 "URL install CHOICE"    -- lo install 'test://multi/one,two,three' guest
aj "CHOICE lists plugins"    "o['code']=='CHOICE_REQUIRED' and len(o['data']['plugins'])==3" -- lo install 'test://multi2/one,two,three' guest
# uninstall confirm gate + reference cleanup
lo new p1 --plugins foo@bar >/dev/null
ae 2 "uninstall needs --yes" -- lo uninstall foo@bar
aj "uninstall cleans presets" "o['ok'] and 'p1' in o['cleaned']"         -- lo uninstall foo@bar --yes
aj "preset foo removed"      "json.load(open('$CFG/loadout/presets.json'))['presets']['p1']==[]" -- lo list
fx_cleanup
fi

# ---------------------------------------------------------------- doctor
if group DR || [ -z "$ONLY" ]; then
echo "doctor"
fx_init
fx_installed a@m
fx_presets '{"presets":{"p":["ghost@gone"]},"_resident":["also-ghost@gone"],"_native":[]}'
aj "doctor finds zombies"    "any(f['code']=='ZOMBIE_ID' for f in o['findings'])" -- lo doctor
aj "doctor --fix removes zombie" "o['fixed']!=[]"                        -- lo doctor --fix
aj "zombie gone after fix"   "json.load(open('$CFG/loadout/presets.json'))['presets']['p']==[]" -- lo list
fx_cleanup
fi

# ---------------------------------------------------------------- M6 hook
if group M6 || [ -z "$ONLY" ]; then
echo "M6 — SessionStart hook (5 judgments, file-only)"
HOOK="$PLUGIN_ROOT/hooks-handlers/session-start.py"
runhook() { echo "{\"cwd\":\"$1\",\"source\":\"startup\"}" | \
  CLAUDE_CONFIG_DIR="$CFG" CLAUDE_PLUGIN_ROOT="$PLUGIN_ROOT" python3 "$HOOK"; }
hookhas() {  # hookhas <desc> <substr> <cwd>
  local desc=$1 sub=$2 cwd=$3
  local o; o="$(runhook "$cwd")"
  if printf '%s' "$o" | SUB="$sub" python3 -c \
     'import sys,json,os; c=json.load(sys.stdin)["hookSpecificOutput"]["additionalContext"]; sys.exit(0 if os.environ["SUB"] in c else 7)' 2>/dev/null
  then ok "$desc"; else bad "$desc" "no {$sub} :: ${o:-<silent>}"; fi
}
fx_init
fx_installed a@m
fx_presets '{"presets":{"p":["a@m"]},"_resident":[],"_native":[]}'
fx_wt '{"enabledPlugins":{"a@m":true},"_loadout":{"preset":"p","walk_in":[],"mode":"exclusive","onConflict":"team"}}'
if [ -z "$(runhook "$WT")" ]; then ok "healthy worktree is silent"; else bad "healthy silent" "spoke"; fi

fx_wt '{"enabledPlugins":{}}'
hookhas "J1 loadout vanished" "no loadout yet" "$WT"

fx_user_true stray@x
fx_presets '{"presets":{"p":["ghost@gone"]},"_resident":[],"_native":[]}'
fx_wt '{"enabledPlugins":{},"_loadout":{"preset":"p","walk_in":[],"mode":"exclusive","onConflict":"team"}}'
hookhas "J2 stray user-scope" "unmanaged" "$WT"
hookhas "J3 zombie id" "uninstalled" "$WT"

mkdir -p "$REPO/.claude"
printf '%s\n' '{"enabledPlugins":{},"_loadout":{"preset":"p","walk_in":[],"mode":"exclusive","onConflict":"team"}}' > "$REPO/.claude/settings.json"
hookhas "J4 main polluted" "main worktree carries" "$REPO"

fx_wt '{"enabledPlugins":{},"_loadout":{"preset":"p","walk_in":[],"mode":"exclusive","onConflict":"team"}}'
printf '%s\n' '{"enabledPlugins":{"x@y":true}}' > "$WT/.claude/settings.local.json"
hookhas "J5 settings.local pollution" "settings.local.json" "$WT"
fx_cleanup
fi

# ---------------------------------------------------------------- E2E git hiding
if group E2E || [ -z "$ONLY" ]; then
echo "E2E — the hidden-write property on a real git worktree"
# untracked mode (the common real-world case): no committed settings.json -> exclude
fx_init
fx_installed feature-dev@cp superpowers@cp
fx_user_false feature-dev@cp superpowers@cp
fx_presets '{"presets":{"backend":["feature-dev@cp"]},"_resident":["superpowers@cp"],"_native":[]}'
lo preset backend --json >/dev/null
if python3 -c "import json,sys; d=json.load(open('$WT/.claude/settings.json')); sys.exit(0 if d['enabledPlugins'].get('feature-dev@cp') and d['enabledPlugins'].get('superpowers@cp') else 7)"; then ok "preset wrote enabledPlugins to the worktree file"; else bad "preset write" "missing"; fi
if [ -z "$(cd "$WT" && git status --porcelain -- .claude/settings.json)" ]; then ok "git status hides settings.json (exclude mode)"; else bad "git hide" "settings.json shows in git status"; fi
if (cd "$WT" && git show "HEAD:.claude/settings.json" >/dev/null 2>&1); then bad "no commit" "settings.json got committed to HEAD"; else ok "settings.json never committed (HEAD has none)"; fi
if grep -qx '.claude/settings.json' "$REPO/.git/info/exclude"; then ok ".git/info/exclude carries the line"; else bad "exclude line" "missing from exclude"; fi

# tracked mode (team committed one): skip-worktree
fx_init
fx_installed feature-dev@cp
fx_user_false feature-dev@cp
fx_presets '{"presets":{"backend":["feature-dev@cp"]},"_resident":[],"_native":[]}'
fx_team '{"enabledPlugins":{"other@cp":true}}'   # commits .claude/settings.json -> tracked
lo preset backend --json >/dev/null
if [ "$(cd "$WT" && git ls-files -v -- .claude/settings.json | cut -c1)" = "S" ]; then ok "tracked settings.json marked skip-worktree"; else bad "skip-worktree" "flag not set"; fi
if [ -z "$(cd "$WT" && git status --porcelain -- .claude/settings.json)" ]; then ok "git status hides our edit (skip-worktree)"; else bad "git hide (tracked)" "edit shows in git status"; fi
if (cd "$WT" && git show "HEAD:.claude/settings.json" | python3 -c "import sys,json; sys.exit(0 if json.load(sys.stdin)['enabledPlugins']=={'other@cp':True} else 7)"); then ok "team baseline in HEAD is untouched"; else bad "baseline" "HEAD changed"; fi
fx_cleanup
fi

# ---------------------------------------------------------------- NL tolerance
if group NL || [ -z "$ONLY" ]; then
echo "NL — no-arg commands ignore trailing natural language"
fx_init
fx_installed feature-dev@cp
fx_user_false feature-dev@cp
fx_presets '{"presets":{"backend":["feature-dev@cp"]},"_resident":[],"_native":[]}'
ae 0 "status ignores stray words"  -- lo status 지금 뭐 켜졌어
aj "list ignores stray words"      "o['ok']==True"          -- lo list 목록 좀 보여줘
ae 0 "doctor ignores stray words"  -- lo doctor 문제 없나 봐줘
ae 0 "sync ignores stray words"    -- lo sync 지금 동기화
ae 0 "doctor --fix still parses"   -- lo doctor --fix
# arg-taking commands stay strict at the engine layer (the model extracts args for them)
ae 2 "install stays strict on NL"  -- lo install https://x/y 이거설치해줘
fx_cleanup
fi

echo "----------------------------------------"
printf 'passed %d, failed %d\n' "$PASS" "$FAIL"
rm -f "$OUTF"
[ "$FAIL" = 0 ]
