# `bin/loadout` 인터페이스 계약

> **상태: 확정(2026-07-19, 사용자 승인).** 이 문서가 엔진 구현의 유일한 명세다. 구현이 계약과 어긋나면 구현이 틀린 것이다 — 계약을 바꾸려면 여기부터 고치고 이유를 남긴다(§8.5).
> 설계 근거는 전부 [DESIGN.md](DESIGN.md)에 있다. 이 문서는 "무엇을"이 아니라 **"정확히 어떤 입출력으로"**만 다룬다.

---

## 0. 전역 규약

### 0.1 실행

```
${CLAUDE_PLUGIN_ROOT}/bin/loadout <action> [args...] [flags...]
```

- **python3 단일 파일, stdlib만 사용**(결정 37). pip 의존성 금지 — 설치 = clone이 전부여야 한다.
- 자기 위치는 `$CLAUDE_PLUGIN_ROOT` → 없으면 `__file__` 기준으로 역산(터미널 직접 실행 대비).
- **자기 id는 매 실행 런타임 계산**: `<루트>/.claude-plugin/plugin.json`의 `name` + `installed_plugins.json` 대조. 저장 금지(§10.1 — dev/배포판 id가 다름).

### 0.2 출력 두 모드

| 모드 | 소비자 | 형식 |
|---|---|---|
| 기본 (사람용) | `commands/`의 `!`가 그대로 채팅에 주입 | 짧은 영어 텍스트. 그대로 보여도 되는 품질 |
| `--json` | 루트 스킬이 파싱·재구성 | 한 줄 JSON. 스키마는 §2 각 액션에 |

**출력 언어는 영어다.** 오픈소스 배포물이므로. 사용자 언어로의 번역은 모델(스킬/커맨드 층)의 몫이다.

### 0.3 종료 코드 — 상호작용은 코드로 위임한다

**엔진은 절대 묻지 않는다**(§5.5 — 3층은 결정론). 사용자 입력이 필요하면 **거부하고 코드를 남긴다.** 모델이 코드를 보고 묻고, 답을 플래그로 받아 재실행한다.

| exit | 뜻 | 모델의 행동 |
|---|---|---|
| `0` | 성공 (멱등 no-op 포함 — "already …"로 보고) | 결과 전달 |
| `2` | **거부 — 사용자 입력으로 해소 가능** | 물은 뒤 플래그 붙여 재실행 |
| `3` | **거부 — 장소/상태가 틀림** | 사유 전달 (재실행 무의미) |
| `1` | 예상 못한 오류 (git/CLI 실패 등) | 원문 그대로 전달(SKILL.md 규칙) |

에러 첫 줄 문법(사람용): `loadout: REFUSED <CODE>: <sentence>` + 선택적 `hint:` 줄.
`--json`: `{"ok":false,"code":"<CODE>","message":"…","hint":"…","data":{…}}`

**코드 목록:** `TIER_REQUIRED` `CONFIRM_REQUIRED` `CHOICE_REQUIRED` `UNKNOWN_ORIGIN` (이상 exit 2) / `NOT_A_WORKTREE` `MAIN_WORKTREE` `NO_PRESET_NAME` `UNKNOWN_PRESET` `NOT_INSTALLED` `NOT_A_WALKIN` `NAME_TAKEN` `SELF_PROTECT` (이상 exit 3) / `GIT_ERROR` `CLI_ERROR` (exit 1)

### 0.4 상태는 파일에서 읽고, 변경은 파일(내 것)과 CLI(공용)로 나눠 쓴다

| | 수단 |
|---|---|
| 읽기 | `installed_plugins.json` · `<CFG>/settings.json` · `presets.json` · `<wt>/.claude/settings.json` · `git show HEAD:` |
| 쓰기 — **워크트리 파일**(내 것) | `<wt>/.claude/settings.json`(`enabledPlugins` + `_loadout`)·`presets.json` **직접 원자적 편집** + git(`update-index`, exclude) |
| 쓰기 — **공용 파일** | `<CFG>/settings.json`(유저 스코프 켜기/끄기)·설치 상태는 `claude plugin enable/disable/install/uninstall/marketplace` |

**워크트리 스코프 enabledPlugins는 CLI가 아니라 파일에 직접 쓴다**(보정 2026-07-19, 계약 정정 3). 근거 셋: (1) §0.5.5가 미지 키 보존을 요구하는데 이는 직접 read-modify-write를 전제한다. (2) `preset`의 "기준선 리셋 + 정확한 최종 집합 + 같은 파일 안 `_loadout` 동시 갱신"은 플러그인별 `enable/disable` 반복으로는 리셋이 불가능하다 — 전체 파일 재작성이라야 한다. (3) `claude plugin enable <id> --scope project`가 **오직** `<wt>/.claude/settings.json`의 `enabledPlugins` 불리언만 뒤집고 `installed_plugins.json`·유저 설정에 **부수 효과가 없음**을 격리 실측(2026-07-19) — 미설치 id도 검증 없이 `true`가 됨. 즉 직접 쓰기가 만드는 파일은 CLI가 만드는 파일과 **자소 단위로 동일**하고, 놓칠 부기(bookkeeping)가 없다. **공용 `<CFG>/settings.json`은 계속 CLI로** 만진다(다른 키가 많은 전역 파일이라 CLI의 안전한 read-modify-write에 맡긴다).

**`<CFG>` = `$CLAUDE_CONFIG_DIR`(설정 시) 또는 `~/.claude`** — CLI가 쓰는 곳과 같은 곳을 읽어야 하기 때문(보정 2026-07-19: `CLAUDE_CONFIG_DIR`가 플러그인 파일까지 완전 격리함을 실측 — 통합 테스트의 격리 수단이기도 하다). `presets.json` 경로도 `<CFG>/loadout/presets.json`. CLI stdout을 상태 파악에 파싱하지 않는다 — 실행 후 파일을 다시 읽어 검증한다. `--scope`는 항상 명시(결정 25): 워크트리 파일 직접 쓰기는 개념상 `project` 스코프, **CLI 호출은 install 층위 배치·native 편입만 `user`**, 직후 유저 파일 무결성 검증.

### 0.5 모든 쓰기 액션의 공통 후처리 (순서 고정)

```
1. self-defense   자기 id 는 어떤 disable 집합에서도 제거. 팀 원본의 자기-false 도 무시
2. resident       _resident 전체를 이 워크트리 프로젝트 스코프에 재적용 (§1.2.1)
3. hide           .claude/settings.json 숨김 재보장 (tracked→skip-worktree / untracked→exclude)
4. verify         쓰기 결과 재독 — 자기가 꺼졌으면 롤백 + SELF_PROTECT (§10 3층)
5. atomic         presets.json 은 tmp+rename, 직전본은 presets.json.bak 1개 유지
                  settings.json 의 미지 키(팀 설정 등)는 그대로 보존
```

### 0.6 엔진이 하지 않는 것

질문·확인 대화(모델 몫) · 번역 · 다른 워크트리 스캔(현재 워크트리만 — 나머지는 각자의 doctor가) · 세션 재시작(안내만).

---

## 1. 데이터 스키마

### 1.1 `~/.claude/loadout/presets.json` (사용자 자산)

```json
{
  "presets": {
    "backend":  ["feature-dev@claude-plugins-official", "supabase@claude-plugins-official"],
    "frontend": ["frontend-design@claude-plugins-official"]
  },
  "_resident": ["superpowers@claude-plugins-official"],
  "_native":   []
}
```

- `_native`에 **loadout 자신은 넣지 않는다**(id 가변 — §10.1). 자기는 항상 런타임 계산.
- 없으면 첫 쓰기 액션이 뼈대를 만든다.

### 1.2 `<worktree>/.claude/settings.json`의 `_loadout`

```json
{
  "enabledPlugins": { "feature-dev@claude-plugins-official": true },
  "_loadout": {
    "preset": "backend",          // 없으면 null — walk-in 만 있는 워크트리 허용
    "walk_in": [],
    "mode": "exclusive",          // 기본값. 대안: "additive"
    "onConflict": "team"          // 기본값. 대안: "mine"
  }
}
```

---

## 2. 액션 13개

표기: **[쓰기]** = §0.5 공통 후처리 적용. 모든 액션이 `--json`을 받는다.

### 2.1 `preset <name> [--keep-walkins]` [쓰기]

| 거부 | 코드 |
|---|---|
| 인자 없음 | `NO_PRESET_NAME` — hint: "status shows the current loadout; list shows presets" (§17.2.1) |
| git 워크트리 아님 / 메인 워크트리 | `NOT_A_WORKTREE` / `MAIN_WORKTREE` |
| 프리셋 없음 | `UNKNOWN_PRESET` — hint 에 `list` 결과 요약 |
| 프리셋 멤버 중 미설치 id | `NOT_INSTALLED` — 좀비 나열, hint: "install <id> guest, or edit the preset" |

**동작:** 기준선 리셋(팀 원본으로) → 숨김 보장 → 프리셋 ∪ `_resident`를 `true`로 → 충돌 판정(`onConflict`) → `_loadout` 갱신(walk-in은 `--keep-walkins` 없으면 버림·경고) → 공통 후처리.

**사람용 출력 (그대로 주입됨):**

```
preset backend applied to worktree wt-be

  on   feature-dev@claude-plugins-official     booked
  on   supabase@claude-plugins-official        booked · MCP
  on   superpowers@claude-plugins-official     resident
  off  frontend-design@claude-plugins-official was on via team; preset excludes it

dropped 1 walk-in: vercel@claude-plugins-official (use --keep-walkins to keep)
blocked by team: none
restart the session to connect MCP plugins: supabase
```

**`--json`:** `{"ok":true,"action":"preset","preset":"backend","enabled":[…],"disabled_from_team":[…],"dropped_walkins":[…],"blocked_by_team":[…],"mcp_restart":["supabase@…"]}`

### 2.2 `status` (읽기 전용)

어디서든 실행 가능. 워크트리 밖이면 native·유저 상태만 보이고 그 사실을 말한다.

```
worktree wt-be · preset: backend · mode: exclusive

  on   loadout@terryhong97                     native    (this tool)
  on   superpowers@claude-plugins-official     resident
  on   feature-dev@claude-plugins-official     booked
  on   supabase@claude-plugins-official        walk-in · MCP
  on   company-lint@acme                       team
  off  frontend-design@claude-plugins-official team, excluded by preset

  1 plugin is user-scope enabled but not recorded as native: awesome-tool@x
  → run doctor for options
```

**`--json`:** `{"ok":true,"worktree":"…","preset":"backend","mode":"exclusive","plugins":[{"id":"…","on":true,"tier":"booked","mcp":false}],"anomalies":[{"code":"UNRECORDED_NATIVE","id":"awesome-tool@x"}]}`

- `tier` ∈ `native|resident|booked|walk-in|team` + 예외 상태 `unknown`(출처 불명).
- **중복 소속 시 위상은 하나만**(예: `_resident`에도 있고 프리셋에도 있음): `native > resident > booked > walk-in > team` — 더 넓은 약속이 켜진 이유다(보정 2026-07-19: 계획 수립 중 발견된 계약 공백).
- 정렬 고정: native → resident → booked → walk-in → team → off. 같은 층위는 id 순.

### 2.3 `list` (읽기 전용)

프리셋 목록 + **설치된 후보 플러그인**을 함께 보인다(보정 2026-07-19: 프리셋을 처음
만들 때 "무엇을 넣을 수 있나"를 보여주는 커맨드가 없다는 공백 — `list`가 프리셋과 후보를
한 곳에서 보이도록 확장. 14번째 액션을 만들지 않는다). 후보 = `installed_plugins.json`의
설치 목록에서 자기 자신(loadout) 제외. 각 후보엔 이미 맡은 역할을 단다 — `native` /
`resident` / `in <preset,…>` / (역할 없음 = 아직 아무 프리셋에도 안 쓰인 빈 후보) — 그리고
MCP 보유 시 `· MCP`. **각 프리셋은 구성 플러그인을 트리로 펼쳐 보인다**(보정 2026-07-19:
`N plugins` 개수만으로는 안에 무엇이 들었는지 알 수 없다는 요청 — 멤버를 `├─`/`└─`로 나열,
미설치 멤버엔 `(not installed)` 표시).

```
presets (3)                          ● = applied here
  ● backend  (2 plugins)
      ├─ feature-dev@…
      └─ supabase@…
    frontend  (1 plugin)
      └─ frontend-design@…
    bugfix  (3 plugins)
      ├─ …
      └─ old-tool@gone  (not installed)

installed (6)                        role = where it's already used
  awesome@…            native
  superpowers@…        resident
  feature-dev@…        in backend
  supabase@…           in backend · MCP
  frontend-design@…    in frontend
  vercel@…             · MCP
resident: superpowers@…   native: awesome@…
```

정렬: native → resident → in-preset → 빈 후보, 같은 그룹은 id 순. 프리셋 항목은 정의 순.
`--json`의 각 프리셋 항목에 `"members":[…]`를, 최상위에
`"installed":[{"id","mcp","presets":[…],"resident":bool,"native":bool}]`를 담는다.

### 2.4 `doctor [--fix]` (읽기 / `--fix`는 쓰기)

판정(§9.2의 위상 개정판): ① 로드아웃 증발(워크트리인데 `_loadout` 없음) ② **미기록 native**(유저 스코프 true, 자기·`_native` 제외 — 세 갈래 제안, **자동 수정 불가**) ③ 좀비 id(presets/_native/_resident ∉ 설치 목록) ④ 메인 오염(`_loadout` 있음) ⑤ 저장소 `settings.local.json`에 `enabledPlugins` ⑥ resident 미반영 ⑦ 숨김 비트 소실 ⑧ `_loadout.preset`이 presets.json에 없음.

`--fix`가 고치는 것: **⑥ ⑦(재적용) ③(제거 — 목록 보고와 함께).** ②는 층위 결정이 필요해 항상 제안만: "run `install <id> native|resident`, or disable it". ①④⑤⑧은 상황 보고 + 처방 한 줄.

### 2.5 `equip <plugin@mp>` [쓰기]

| 거부 | 코드 |
|---|---|
| 미설치 | `NOT_INSTALLED` — hint: "install <url or id> guest first" |
| 워크트리 아님/메인 | `NOT_A_WORKTREE` / `MAIN_WORKTREE` |
| 자기 자신 | `SELF_PROTECT` — "loadout is native; it is already on everywhere" |

이미 booked/resident/native면 exit 0 no-op: "already on here via <tier>". 프리셋 없이도 동작(`preset: null` + walk_in). 출력: `equipped vercel@… as a walk-in (drops on next preset switch)`.

### 2.6 `unequip <plugin@mp>` [쓰기]

walk-in이 아니면 `NOT_A_WALKIN` — **위상별 처방을 에러에 담는다**: booked → "edit the preset", resident/native → "change tier: install <id> guest", team → "the team enables this; use mode/onConflict".

### 2.7 `install <url | plugin@mp> <native|resident|guest> [--keep-data]` [쓰기]

- 층위 없음 → **`TIER_REQUIRED`** (exit 2). 모델이 묻고 재실행(결정 38).
- URL: `marketplace add <url>`(유저 스코프) → **`known_marketplaces.json` 재독으로 마켓플레이스 명 발견**(stdout 파싱 금지) → 그 마켓플레이스의 플러그인이 **여럿이면 `CHOICE_REQUIRED`**(목록 동봉; 모델이 물어 `install <plugin@mp> <tier>`로 재실행 — 1:N이 표준이므로 반드시 온다, §3.11).
- id + 이미 설치 → 설치 생략, **층위 이동만**(결정 38).
- 층위 배치: guest/resident → `disable --scope user`(+resident는 `_resident` 등재) / native → 유저 스코프 유지 + `_native` 등재.
- 현재 워크트리의 바닐라 잔여 `true` → walk-in으로 편입 보고.

출력: `installed foo@bar at tier resident (2 plugins were available; you chose foo)` / 층위 이동: `moved foo@bar: guest → resident`.

### 2.8 `uninstall <plugin@mp> [--yes] [--keep-data]` [쓰기]

**2단계 확인을 구조로 강제한다:** `--yes` 없으면 **`CONFIRM_REQUIRED`** (exit 2) + 결과 고지: 참조 중인 프리셋 목록, 데이터 디렉터리 삭제 여부. 모델이 사용자 확인을 받고 `--yes` 재실행. `--yes`: 존재하는 모든 스코프 레코드 제거 + presets/_native/_resident/현재 워크트리 `_loadout` 참조 정리.

### 2.9 `save <name> [--with a@b,c@d]` [쓰기 — presets.json만]

5갈래 분해(§7.2) 후 booked+walk-in을 새 프리셋으로. 이름 충돌 → `NAME_TAKEN`(exit 3 — 덮어쓰기는 `edit`으로). **출처 불명 플러그인이 있으면 `UNKNOWN_ORIGIN`**(exit 2, 목록 동봉) — 모델이 물어 포함분만 `--with`로 재실행, 나머지는 제외. `enabledPlugins`는 불변(라벨만 바뀜).

### 2.10 `new <name> [--from <preset>] [--plugins a@b,…]`

이름 충돌 `NAME_TAKEN`. 대화형 조립은 모델 몫 — 엔진은 완성된 목록만 받는다. 인자 없으면 빈 프리셋 + hint: "edit <name> --add …".

### 2.11 `edit <name> [--add a,…] [--remove b,…] [--rename <new>]`

플래그가 곧 편집 연산. `--add`의 미설치 id는 경고와 함께 허용(설치 전 프리셋 설계 가능 — preset 적용 시 `NOT_INSTALLED`로 잡힘).

### 2.12 `delete <name> [--yes]`

`--yes` 없으면 `CONFIRM_REQUIRED` + 고지. 다른 워크트리의 참조는 스캔 불가(§0.6) — 그쪽 doctor의 ⑧이 잡는다고 출력에 명시.

### 2.13 `sync [--json]` [쓰기]

팀 원본 재독 → 프리셋·resident·walk-in 재적용 → 충돌 보고. 팀이 파일을 **처음 도입**한 경우(A1) exclude → skip-worktree 모드 전환 수행·보고. 워크트리 밖 `NOT_A_WORKTREE`.

---

## 3. 커맨드/스킬과의 접속 (참고 — commands/ 작성 시 명세)

```
즉시 실행 9개:  !`"${CLAUDE_PLUGIN_ROOT}/bin/loadout" <action> $ARGUMENTS`
확인 4개:      본문 지시문 — exit 2 코드별 질문 → 플래그 재실행 (new·edit·delete·uninstall)
루트 스킬:     --json 으로 호출해 재구성
```

exit 2가 나오는 모든 지점이 곧 모델-사용자 대화 지점이다. **엔진의 거부 코드 = 대화 프로토콜.**
