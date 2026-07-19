# Claude Code 워크트리별 로드아웃 — 개정2판

> 이 문서는 이전 대화의 맥락을 모르는 사람도 논의를 바로 이어갈 수 있도록 작성한 인수인계 문서다.
> 목표는 하나의 Git 저장소 안에서 워크트리마다 서로 다른 플러그인 조합을 활성화하는 것이다.
>
> **개정 이력**
> - 초판: 최초 구상. 대부분의 전제가 미검증.
> - 개정판(2026-07-16): 공식 문서·이슈로 전제 검증. 무거운 "프리셋 매니저(A안)"에서 네이티브 `enabledPlugins`에 얹는 얇은 그룹 토글(B′안)로 좁힘.
> - **개정2판(2026-07-17): 대상 환경(Claude Code Desktop 2.1.211)에서 직접 실측. 개정판의 핵심 전제 셋이 반증되어 메커니즘을 교체했다.** 아래 §2가 이 개정의 이유다.
> - 개정2판 보정(2026-07-17, 같은 날 후속): **릴리스 경로를 실측**하여 §5.4를 정정했다. 개정2판이 미검증 추정으로 적은 것 둘이 틀렸다(버전 위치 개수, 태그 방식). §3.8이 실측이고 §5.4에 정정 기록이 있다. **핵심 메커니즘(§4)에는 영향이 없다 — 배포 절차만의 문제다.**
> - **개정2판 3차 보정(2026-07-17, 뼈대 이후): 인터페이스 층과 저장소 구조가 뒤집혔다.** 반증 둘이 더 나왔다(통산 일곱·여덟). ⑦ **`disable-model-invocation`은 슬래시까지 죽인다** — 자동완성과 오탐 방어를 동시에 가질 수 없다(§3.10). ⑧ **네이티브 표준은 1:N 마켓플레이스다** — 참조 사례를 codex 하나만 본 탓에 §5.2와 §17이 서로 모순이었다(§3.11). §5.6·§5.7·§14.1·§17.3과 결정 16·19·20이 개정됐다. **핵심 메커니즘(§4)에는 이번에도 영향이 없다.**
>
> - **개정2판 4차 보정(2026-07-17, 액션 세트 확정): 어휘와 액션 세트가 바뀌었다.** ⑨ **`install` = enable이 실측됐고**(§3.13), 그것이 §7.4가 `install`을 폐기하며 딛고 선 전제였다 — 전제는 옳았고 **결론이 비약이었다.** `install`/`uninstall`이 돌아오고 `adopt`이 폐기됐다(결정 13 반전). ⑩ **`loadout`과 `preset`은 두 개념이었다** — `_loadout.preset`이 증거인데 §17.2가 하나로 합쳤다. 갈랐다. 액션은 **13개**이고 `apply`는 **`preset`**으로, `add`/`drop`은 **`attach`/`detach`**로 개명됐다. **핵심 메커니즘(§4)에는 네 번째로 영향이 없다.**
>
> - **개정2판 5차 보정(2026-07-17, 위상 확정): 다섯 위상과 거처 네이밍.** 스코프 병합이 실측됐고(§4.6.1 — 합집합 + 프로젝트 false 승리), 플러그인이 켜지는 이유가 **다섯 위상**(team·native·resident·booked·walk-in)으로 확정됐다(§1.2.1). resident는 "loadout을 쓴 워크트리마다"로 정직해졌고, `install`은 층위 인자를 요구하며 재실행이 층위 변경이다(결정 38). `attach`/`detach`는 **`equip`/`unequip`**으로 재개명(§17.4 — 부착은 부품 층위, 장착이 로드아웃의 정본 동사). 런타임은 python3 단일(결정 37).
>
> **명칭:** 2026-07-17 확정, 4차에 개정. 도구·플러그인·스킬 네임스페이스는 `loadout`, **저장된 항목과 정의 파일은 `preset`/`presets.json`**이다(§17.2 — 둘은 다른 개념이다).
>
> **★ 이 문서를 읽는 법:** 여덟 번 뒤집혔고 그 기록을 지우지 않았다. **"정정 기록"이라 표시된 인용 블록은 전부 "한때 확신했다가 실측에 깨진 것"이다.** 결론만 필요하면 건너뛰어도 되지만, **새 결정을 내리기 전에는 읽어라** — 같은 함정이 반복해서 나온다(§8).

---

## 0. 요약

1. **프리셋 = 업무별 플러그인 묶음. 로드아웃 = 이 워크트리에 실제로 걸린 것(= 프리셋 + walk-in).** 워크트리마다 다른 프리셋을 건다. 저장소는 하나로 유지한다. **둘은 다른 개념이다**(§17.2 — 4차에 갈랐다).
2. **메커니즘:** 워크트리의 `.claude/settings.json`에 `enabledPlugins`를 `--scope project`로 쓰고, git에서 숨긴다(tracked면 `skip-worktree`, untracked면 `.git/info/exclude`). 팀이 커밋한 원본이 깨끗한 기준선 역할을 한다.
3. **개정판과 달라진 점:** 개정판은 `settings.local.json`(local 스코프)을 쓰려 했으나, **local은 워크트리별이 아니라 저장소별**이라 격리가 0이었다. 실측으로 반증하고 `project` 스코프로 교체했다. 반증된 전제가 총 넷이다(§2).
4. **배포:** GitHub 저장소 `TerryHong97/claude-plugins`가 마켓플레이스 `terryhong97` 하나를 담고, 그 안에 플러그인이 **여럿** 들어간다(`plugins/loadout/`이 첫 번째) → `loadout@terryhong97`. 개발은 `~/projects/claude-plugins/plugins/loadout` → `~/.claude/skills/loadout` 심볼릭 링크로 한다(§5.2~5.4).

---

## 1. 무엇을 만드는가

### 1.1 사용 장면

플러그인 10개를 설치해두고, 업무마다 필요한 것만 쓴다.

```
frontend  = 1, 2, 3        marketing = 1, 4, 5
backend   = 3, 6, 7        strategy  = 4, 8, 9
bugfix    = 2, 7, 10
```

플러그인이 업무 간에 **겹친다**(1번은 frontend·marketing 둘 다, 3번은 frontend·backend 둘 다, 7번은 backend·bugfix 둘 다). 그래서 "1번을 켜냐 끄냐"가 워크트리마다 달라야 한다.

워크트리 14개가 업무 5종에 매핑된다.

```
frontend  → 워크트리 1, 2
marketing → 워크트리 3, 4, 5
backend   → 워크트리 6, 7, 8, 9
strategy  → 워크트리 10, 11
bugfix    → 워크트리 12, 13, 14
```

원하는 경험:

```
새 세션 (워크트리 체크박스 ON) → 워크트리 생성 → /loadout backend → 작업
```

### 1.2 프리셋과 로드아웃 — 두 개념이다

**프리셋(preset):** 공개 GitHub에 있는 남이 만든 플러그인 여러 개를 주제별로 골라 **이름 붙여 묶은 그룹.** 직접 만든 플러그인 하나가 아니다. `presets.json`에 저장된다. **예약 시트(booking sheet)로 생각하면 된다** — 아래 §1.2.2가 이 비유를 완성한다.

**로드아웃(loadout):** 그 워크트리에 **실제로 걸려 있는 구성.** 프리셋 하나에 낱개로 붙인 것(walk-in)이 더해진 결과다.

```
프리셋 backend  =  3, 6, 7                      ← 저장된 정의. 워크트리와 무관
   + walk-in    =  vercel                       ← 이 워크트리에만 equip 한 것
────────────────────────────────────────
이 워크트리의 로드아웃 = 3, 6, 7, vercel          ← 실제로 켜진 것
```

**설계의 자료구조가 이 구분을 그대로 담는다:** `_loadout: {preset: "backend", walk_in: ["vercel@…"]}`. 개정2판 3차까지는 둘을 "로드아웃" 하나로 불렀고, 그 결과가 **자기 안에 자기가 아닌 것을 담은 `_loadout.preset` 필드**였다(§17.2 정정 기록).

### 1.2.1 다섯 위상 — 플러그인이 왜 켜지나 (★ 핵심 모델, 2026-07-17 5차 확정)

**한 워크트리에서 플러그인이 켜지는 이유는 정확히 다섯 가지다.** 이것이 이 도구의 핵심 분류다. 실측된 스코프 병합 규칙(§4.6.1) 위에 선다.

```
team | mine                                    ← 권한: 팀이 정하나, 내가 정하나
mine ┌ native    어디든 무조건                  ← 넓이가 줄어드는 순서
     ├ resident  loadout을 쓴 워크트리마다
     └ guest ┌ booked   프리셋에 등록됨 (저장·반복)    ← "이 워크트리" 안에서
             └ walk-in  임시로 붙임 (일회)             저장이냐 임시냐
```

| 위상 | 뜻 | 어떻게 켜지나 | 저장 위치 |
|---|---|---|---|
| **team** | 팀이 커밋한 바탕 | 팀이 `.claude/settings.json`에 커밋 | git(팀 소유). **내가 관리 안 함** |
| **native** | 어디든 무조건 (loadout처럼) | 유저 스코프 enable = 마스터 스위치(§4.6.1 규칙 A) | `presets.json`의 `_native` + 유저 스코프 |
| **resident** | **loadout을 쓴** 모든 워크트리에 | 엔진의 **모든 쓰기 액션이 실행 시마다 재적용** | `presets.json`의 `_resident` |
| **booked** | 이 워크트리에, 프리셋에 등록되어 | 걸린 프리셋의 멤버라서 | `presets.json`의 프리셋 정의 |
| **walk-in** | 이 워크트리에, 임시로 | `equip`으로 낱개 장착 | `_loadout.walk_in`(워크트리별) |

**거처 비유로 읽으면 한 그림이다:** `native`(원주민 — 태생부터 어디든) → `resident`(거주자 — 전입신고한 워크트리마다 산다) → `guest`(손님 — 이 워크트리에 왔다). 손님은 다시 `booked`(예약하고 온 단골 = 저장·반복)와 `walk-in`(예약 없이 그때만 = 임시)으로 갈린다. **loadout 자신이 첫 `native`다** — 그래서 어디서든 부를 수 있다(§10).

**resident의 약속 범위 (2026-07-17 5차 확정):** "모든 워크트리"가 아니라 **"loadout을 쓴 모든 워크트리"**다. 갓 만든 워크트리는 **첫 loadout 액션이 있어야**(무엇이든 — 프리셋 적용이든 walk-in 하나든) resident가 켜진다 — **거주자는 전입신고가 필요하다.** 대신 **엔진의 모든 쓰기 액션은 실행 시마다 `_resident`를 재적용**하므로, 프리셋 설정과 무관하게 loadout이 지나간 워크트리에는 항상 resident가 있다. 이렇게 좁힌 이유: 유일한 자동 실행 지점인 SessionStart 훅은 읽기 전용이고(§9.1), 몰래 쓰는 자동화는 §15가 폐기한 철학이다. **즉시·어디든이 필요하면 그건 resident가 아니라 native다.**

**두 층위를 구분하라 — 여기가 가장 헷갈리는 지점이다.**

```
그릇(명사)    preset       "backend 프리셋" = 예약 시트(묶음) 그 자체
멤버 상태     booked …     "vercel 은 booked 다" = 그 플러그인이 왜 켜졌나
```

**`preset`은 묶음의 이름으로 그대로 살아 있다** — `presets.json`, `/loadout:preset` 명령, `list`/`new`/`edit`/`delete`, `_loadout.preset` 필드가 전부 이 "그릇"을 다룬다. 반면 `native`/`resident`/`booked`/`walk-in`/`team`은 **플러그인의 상태**를 말한다(주로 `status`·`doctor` 출력에서). 예약 시트가 `preset`이고, 그 시트에 오른 플러그인이 `booked`다.

### 1.3 왜 필요한가

확장을 많이 설치하면 모든 세션에 전부 노출된다. 그 결과 (a) 어떤 작업에 어떤 규칙이 적용되는지 불분명해지고, (b) 플러그인 간 지침·훅이 충돌하고, (c) MCP·스킬 메타데이터가 컨텍스트를 잠식하고, (d) 문제 발생 시 원인 추적이 어렵다.

원하는 것은 **논리적 격리**다. 완전한 컨테이너 격리가 아니다(§14).

---

## 2. 개정2판에서 반증된 전제 넷

이 문서의 존재 이유다. 개정판이 "[검증됨]"으로 적었던 것들이 대상 버전에서 틀렸다.

### 2.1 `settings.local.json`은 워크트리별이 아니라 **저장소별**이다

개정판 §4는 `.claude/settings.local.json`을 "디렉터리별(=워크트리별)"로 적었다. **틀렸다.**

Claude Code는 local 스코프를 **git 공용 디렉터리(원본 저장소 루트)** 기준으로 해석한다. 읽기·쓰기 모두 그렇다.

```
실험 B: 워크트리 안에서, 원본 local=true / 워크트리 local=false  →  결과 true (원본 승)
실험 D: 워크트리를 저장소 '바깥'에 두고 재확인             →  결과 true (원본 승)
```

즉 워크트리에 `settings.local.json`을 직접 심어도 **읽히지 않고 무시된다.** 워크트리 14개가 한 파일을 공유한다. 개정판 설계는 격리가 0이었다.

**Claude Code 입장에선 합리적 설계다.** 워크트리는 브랜치 체크아웃일 뿐이고, "내 개인 로컬 설정"은 브랜치를 넘나들며 따라다니는 게 자연스럽다. 다만 이 문서가 원하는 것과 정반대다.

### 2.2 팀이 `enabledPlugins`를 쓸 수 있다

초기 설계는 "팀 설정 = `env`/`permissions`, 내 로드아웃 = `enabledPlugins`"라고 암묵적으로 가정해 충돌이 없다고 봤다. 실제로는 팀이 "우리 프로젝트는 supabase를 켜라"라고 `.claude/settings.json`에 `enabledPlugins`를 넣을 수 있다. 그때 진짜 충돌이 발생하며, **모드와 충돌 정책이 필요하다**(§8.5).

### 2.3 `/reload-plugins`는 데스크톱에 없다

개정판 §0은 "[검증됨] `/reload-plugins`가 세션 중 플러그인·스킬·에이전트·훅·MCP·LSP를 다시 로드"라고 적었다. **데스크톱에는 그 명령이 없다.**

```
바이너리 정의: { type: "local", name: "reload-plugins", ... }
                      ↑ 터미널 CLI 전용
사용자 실행 결과: "/reload-plugins isn't available in this environment."
```

실측 결과는 이렇다:

| 대상 | 반영 방식 |
|---|---|
| **스킬** | **자동. 아무 명령도 필요 없음** |
| **MCP 서버** | **반영 안 됨 → 세션 재시작 필요** |
| **새 플러그인 추가**(디렉터리 신규 생성) | 다음 세션 |

증거: `superpowers`를 `--scope local`로 켠 뒤 아무 명령 없이 `Skill` 호출이 성공했고(캐시 경로까지 출력됨), 같은 시점 `vercel`을 켰지만 `ToolSearch("vercel")`이 `No matching deferred tools found`를 반환했다.

### 2.4 워크트리는 자동 생성되지 않는다 — 선택이다

개정판 §0은 "Desktop이 세션마다 Git 워크트리를 자동 생성 | [검증됨] | **항상 켜져 있고 끄는 설정이 없다**"라고 적었다. **틀렸다.**

```
$ claude --help
  -w, --worktree [name]    Create a new git worktree for this session (optionally specify a name)
                           ^^^^^^ 플래그를 줘야 생긴다

바이너리: "Git worktree configuration for --worktree flag."
          "worktree": { // Optional, only present when in a --worktree session
```

**CLI는 `-w` 플래그, 데스크톱은 세션 생성 시 체크박스를 켜야 워크트리가 만들어진다.** 켜지 않으면 그 폴더에서 제자리 실행된다. 개정판은 아마 이슈 트래커의 불만글을 근거로 삼았는데, 특정 상황이나 옛 버전 얘기였던 것으로 보인다.

**핵심 설계에는 영향이 없다.** `project` 스코프는 워크트리든 아니든 **디렉터리별**로 해석되므로, 워크트리가 자동이냐 선택이냐는 로드아웃 동작과 무관하다. 사용자가 워크트리를 만들면 그 워크트리에 로드아웃이 걸리고, 안 만들면 그 폴더에 걸린다.

**영향받는 것은 개발 구조뿐이다.** 개정판 §8.1은 "dev 폴더를 git 저장소로 만들면 데스크톱이 워크트리를 만들어 수정이 안 보인다"며 `git init`을 미루라고 했는데, **체크박스를 안 켜면 그만이다. `git init`을 해도 된다**(§5.2).

---

## 3. 실측 결과 총람

대상: **Claude Code Desktop 2.1.211 (macOS arm64)**

### 3.1 설정 스코프

| # | 실험 | 결과 |
|---|---|---|
| A | 평범한 폴더, 유저=false / 로컬=true | 로컬 승 → **개정판 "함정 1"은 미재현** |
| B | 워크트리 안, 원본 local=true / 워크트리 local=false | **원본 승** |
| D | 저장소 **바깥** 워크트리로 B 재확인 | **원본 승** (경로 중첩 무관) |
| C | 워크트리 안, 원본 project=false / 워크트리 project=true | **워크트리 승** |
| F | 원본 local=false / 워크트리 project=true | **원본 local 승** (`local > project`) |
| G | 워크트리에서 `enable --scope project` | **워크트리** `.claude/settings.json`에 기록 |

**결론:** `project` 스코프만 워크트리별로 해석된다. `local`은 저장소 전역이며 `project`를 이긴다.

### 3.2 git 동작

| # | 실험 | 결과 |
|---|---|---|
| E | 워크트리 project 파일 + `.git/info/exclude` | `git status` 깨끗, 설정은 정상 반영 |
| — | `.git/info/exclude` 한 곳 → 워크트리 3개 | 전부 적용 (워크트리는 자기 `info/exclude`가 없음) |
| — | tracked 파일에 `exclude`/`gitignore` 적용 | **무효** (`--others` = untracked 전용) |
| — | `update-index --skip-worktree` | `H` → `S`, `status` 조용, `add -A`에 안 담김, tracked 유지 |
| — | index 파일 위치 | `.git/index`, `.git/worktrees/<name>/index` → **워크트리별** |
| — | 워크트리마다 다른 비트 | 메인 `S`, wt-fe `S`, wt-be `H` → 독립 |
| I | exclude **없이** `add -A` + 병합 | 로드아웃이 커밋에 딸려가고 병합 거부 |
| J | exclude 없이 메인에 파일이 없을 때 병합 | **조용히 성공** → tracked화 → 이후 새 워크트리가 물려받음 |
| H(=expH) | exclude **있음**: `add -A` + 병합 + 워크트리 삭제 | 커밋에 `api.ts`만, 메인 무오염, 삭제 성공 |
| Q | untracked(exclude) 상태에서 팀이 그 파일을 처음 커밋 → merge | **경고 없이 로드아웃 증발** (ignored는 "없는 것"으로 취급) |
| caseA/B | untracked vs ignored 파일이 merge로 덮일 때 | untracked → **막힘** / ignored → **조용히 덮임** |
| N | skip-worktree로 팀 설정 위에 로드아웃 얹기 | 공존 ✔, `status` 조용, 커밋 무오염 |
| B1 | skip-worktree 상태에서 팀이 그 파일 수정 → merge | **막힘** (안전장치) |
| B2 | 팀이 그 파일을 삭제 → merge | **막힘** |
| L | skip-worktree 상태에서 `settings.json`이 다른 브랜치로 checkout | **막힘** |
| L2 | `settings.json`이 같은 브랜치로 checkout | **통과, 로드아웃 유지** |
| — | 메인 깨끗 + 워크트리에만 로드아웃 → `git pull` | **성공** (메인이 병합 창구 역할) |
| — | 복구 4단계(비트 끄기 → checkout → merge → 재적용) | 팀 설정 v2 + 로드아웃 둘 다 온전 |

### 3.3 CLI 동작

| 확인 | 결과 |
|---|---|
| `claude plugin install` 기본 스코프 | **`user`** — 그리고 **install = enable** (파일에 `true`가 쓰임) |
| 없는 플러그인 `enable` | **검증 없이 통과** (`✔ Successfully enabled plugin: 존재하지않는플러그인`) |
| `enable`의 파일 편집 방식 | **비파괴 병합** (팀의 `env`/`permissions`, 커스텀 `_loadout` 키 전부 보존) |
| 미지의 키(`_loadout`) | **Claude Code가 무시** — 에러 없음 |
| 프리셋 전환 시 `enable`만 반복 | **누적됨** (backend 3,6,7 → marketing 1,4,5 하면 1,3,4,5,6,7) |
| 팀 원본 조회 | `git show HEAD:.claude/settings.json` — 파일을 덮어써도 항상 가능 |

### 3.4 비용·환경

| 항목 | 값 |
|---|---|
| `superpowers`(플러그인 1 + 스킬 14) always-on 토큰 | **~715 tok/세션** (스킬당 ~30~80, 본문은 호출 시에만) |
| `claude plugin list --json` 실행 | **0.180초** |
| JSON 파일 3개 직접 파싱 | **0.016초** (11배 빠름) |
| 훅의 모델 컨텍스트 비용 | **0** (`harness-only — no model context cost`) |
| 훅 입력 | `cwd`, `git_worktree`, `session_id`, `transcript_path` |
| 플러그인 자기 경로 | `${CLAUDE_PLUGIN_ROOT}` (그 외 `CLAUDE_PROJECT_DIR`, `CLAUDE_SKILL_DIR`) |
| `claude plugin init <name>` | `~/.claude/skills/<name>/` 스캐폴드 → `<name>@skills-dir`로 **다음 세션에** 자동 로드 |
| MCP 보유 플러그인 (사용자 환경) | `supabase`, `vercel` 2개. 나머지 5개는 스킬/훅만 |

### 3.5 스킬 매칭·listing

| 항목 | 값 |
|---|---|
| 매칭 대상 | **`description`** ("this string is what Claude matches the user's request against") — 이름이 아님 |
| 매칭 시 동작 | **BLOCKING REQUIREMENT** — 매칭되면 다른 응답보다 먼저 강제 호출 |
| `skillListingMaxDescChars` | 기본 **1536자**. 넘으면 잘림 |
| `skillListingBudgetFractionI` | 기본 **0.01** (컨텍스트의 1%). 넘으면 description이 짧아짐 |
| `computeSkillListingDelta` | **스킬 목록은 델타로만 전송된다** — 알림이 안 와도 실제로는 반영돼 있을 수 있음 |
| `skillOverrides` (설정) | per-skill listing 제어: `name-only` / `user-invocable-only` / `off` |
| `disable-model-invocation` (frontmatter) | "is user-invocable only" + "workers cannot invoke it via the Skill tool" + **"keeps /name"** |
| 캐시 내 `disable-model-invocation` 사용례 | **0건** (반대쪽 `user-invocable: false`는 codex가 사용 중) |
| `CLAUDE_PLUGIN_DATA` 경로 안정성 | **불안정.** 마켓플레이스가 바뀌면 데이터가 고아가 됨 (사용자 환경에 3건 존재) |

### 3.6 `skills-dir` 플러그인

| 확인 | 결과 |
|---|---|
| 스킬 디렉터리 **심볼릭 링크** | **작동.** `~/.claude/skills/linktest` → 외부 경로 → `linktest@skills-dir \| enabled=True \| installPath=~/.claude/skills/linktest` |
| 기본 활성화 상태 | **`enabled=True`.** 유저 `settings.json`에 등록하지 않아도 켜진다 |
| `project` 스코프에서 끄기 | **가능.** `claude plugin disable linktest@skills-dir --scope project` → `false` 기록 → `enabled=False`. **§10의 위험이 실재한다** |

### 3.7 워크트리 생성 방식 · 심볼릭 링크 상호작용

| 확인 | 결과 |
|---|---|
| 워크트리 생성 | **선택.** `-w, --worktree [name]` 플래그 / 데스크톱 체크박스. **자동 아님** |
| 워크트리 편집 → 링크 반영 (미커밋) | 링크는 옛 내용 (링크가 메인을 가리키므로) |
| 워크트리 편집 → **커밋 후** | 여전히 옛 내용 (메인 브랜치가 안 바뀜) |
| 워크트리 편집 → **메인에 병합 후** | **반영됨** ✔ — 정상적인 git 흐름 |
| 링크를 워크트리로 옮기면 | **즉시 반영** ✔ |
| 워크트리 없이 브랜치만 전환 | **즉시 반영** ✔ (같은 디렉터리) |

### 3.8 릴리스·배포 (2026-07-17 추가 실측)

개정2판 §5.4는 릴리스 절차를 **실측 없이** 적었고 둘이 틀렸다. 참조 사례 `openai-codex`가 `~/.claude/plugins/marketplaces/openai-codex`에 clone되어 있어 실물로 확인했다.

#### 배포 경로

| 확인 | 결과 |
|---|---|
| clone된 마켓플레이스의 git 상태 | `HEAD` = `origin/main` = `v1.0.4` 태그, **브랜치는 `main`으로 체크아웃**(detached 아님) |
| → 함의 | **태그를 골라 받는 게 아니라 `main`을 받는다. 배포 = `main`에 push** |
| `installPath` 형식 | `cache/<마켓플레이스>/<플러그인>/<버전>` — **버전이 경로에 들어감** |
| `gitCommitSha` | `installed_plugins.json`에 기록됨 — **실제로 뭘 받았는지의 진실** |
| `version` 없는 플러그인 | `frontend-design`·`feature-dev`가 `version: "unknown"`으로 **정상 작동 중** → **version은 필수가 아니다** |
| 마켓플레이스 등록 키 | 저장소 이름이 아니라 `marketplace.json`의 `name` (`codex-plugin-cc` → `openai-codex`) |

**결론: `version`은 배포를 통제하지 않는다. 캐시 디렉터리 이름이자 사람용 라벨이다.** 업데이트 판단은 git이 한다.

#### `claude plugin tag` — 개정2판에 없던 명령 (실행 확인)

```
$ claude plugin tag --dry-run <플러그인경로>
Plugin:  codex
Version: 1.0.4 (from plugin.json)                              ← ① 여기서 읽고
Marketplace entry: plugins[0] in .../marketplace.json (version: 1.0.4)  ← ② 여기와 대조
Tag:     codex--v1.0.4

✔ Dry run — would create tag codex--v1.0.4 at HEAD in <저장소루트>
  git tag -a codex--v1.0.4 -m "codex 1.0.4"
  git push origin refs/tags/codex--v1.0.4
```

| 확인 | 결과 |
|---|---|
| 태그 형식 | **`{name}--v{version}`** (`v1.0.4`가 아님) |
| 대조 대상 | `plugin.json.version` ↔ `marketplace.json plugins[N].version` — **딱 2곳** |
| **`metadata.version`** | **★ 대조하지 않는다** — 출력에 언급조차 없음 |
| 경로 인자 | 플러그인 디렉터리를 주면 **저장소 루트를 자동 탐색**해 거기에 태그를 만듦 |
| 옵션 | `--dry-run` / `--push` / `--remote` / `-m "... %s ..."` / `-f`(더티·중복 검사 건너뜀) |
| 기본 안전장치 | 더티 워킹트리·태그 중복을 검사(`-f`로만 우회) |

**즉 네이티브가 §16의 "버전 두 곳" 리스크를 대신 막아주되, 3번째 자리(`metadata.version`)는 사각지대다.**

#### `claude plugin validate` — 개정2판에 없던 명령 (실행 확인)

```
$ claude plugin validate --strict <플러그인경로>   → ✔ Validation passed
$ claude plugin validate --strict <저장소루트>     → ✔ Validation passed  (마켓플레이스 매니페스트로 인식)
```

같은 명령이 인자에 따라 **플러그인 매니페스트/마켓플레이스 매니페스트를 알아서 구분**한다. `--strict`는 "unrecognized fields, missing metadata"를 에러로 올린다 — **CI용으로 설계된 플래그**다.

#### 그 외 새로 발견한 명령

| 명령 | 용도 |
|---|---|
| `claude plugin eval [target]` | **네이티브 eval 러너.** `evals/**/case.yaml` 또는 `evals/**/prompt.md` + `graders/*.md`. 플러그인 이름·경로·`plugin@marketplace` 전부 해석하고 **no-plugin 기준선 arm을 자동 추가** |
| `claude plugin details <name>` | 컴포넌트 인벤토리 + **투사 토큰 비용** (§5.6의 715 tok 같은 수치를 직접 뽑는 용도) |
| `claude plugin update <plugin>` | `--scope` 지원. **"restart required to apply"** — §2.3과 일치 |
| `marketplace add --sparse <paths...>` | 모노레포용 sparse-checkout |
| `marketplace add --scope` | user(기본)/project/local |

#### 참조 사례 `openai-codex`의 실제 운영 (실물)

```
.claude-plugin/marketplace.json      metadata.version + plugins[0].version  ← 2곳
plugins/codex/.claude-plugin/plugin.json   version                          ← 1곳
package.json / package-lock.json     version, packages[""].version          ← 2곳 (npm 겸업)
scripts/bump-version.mjs             5곳을 한 번에 set + --check 모드
.github/workflows/pull-request-ci.yml   pull_request 트리거, npm ci → npm test → npm run build
                                        액션을 SHA로 못박음 (공급망 방어)
git tag                              v1.0.4  ← ★ codex--v1.0.4 가 아니다
```

**codex는 `claude plugin tag`를 쓰지 않는다.** npm 패키지를 겸해서 npm 관례(`v1.0.4`)를 따르고, 대신 자체 `bump-version.mjs --check`를 CI에서 돌린다. **loadout은 npm 패키지가 아니므로 네이티브를 쓰는 편이 낫다** — 검증이 딸려온다.

#### 미검증 (추론이며 실행으로 확인하지 않았다)

- **`version`을 안 올리고 push하면 캐시가 꼬이는가** — `installPath`에 버전이 들어간다는 사실에서 나온 추론일 뿐이다. 같은 경로에 새 코드가 들어갈 때 덮어쓰는지·건너뛰는지 확인하지 않았다.
- **`marketplace update`가 `git pull`인가** — `.git`이 있고 `lastUpdated`가 기록된다는 관찰에서 나온 추론이다. 얕은 clone인지, 강제 리셋인지, 로컬 변경이 있으면 어떻게 되는지 미확인.
- **`validate --strict`가 `_loadout` 같은 미지의 키를 잡는가** — 대상이 매니페스트이지 `settings.json`이 아니므로 무관할 가능성이 높지만 확인하지 않았다.

### 3.9 매니페스트 스키마 · 컴포넌트 로딩 (2026-07-17 뼈대 실측)

근거: `claude plugin <sub> --help` 전수, `claude plugin init` 스캐폴드 실물, 바이너리의 Zod 정의와 validate 로직, 그리고 실제 뼈대를 만들어 `validate --strict`·`details`를 돌린 결과.

#### 매니페스트 스키마

**`marketplace.json`** (바이너리 Zod 정의 `zEe`):

| 필드 | 필수 | 비고 |
|---|---|---|
| `name` | **필수** | 등록 이름. 저장소 이름과 무관 |
| `owner` | **★ 필수** | `{ name(필수), email?, url? }`. **이메일 대신 `url`로 GitHub 프로필을 줄 수 있다** |
| `plugins` | **필수** | 엔트리 배열 |
| `$schema` | 선택 | "ignored at load time" — 에디터 자동완성용 |
| `version` | 선택 | "Marketplace manifest version" |
| `description` | 선택 | |
| `metadata` | 선택 | `{ pluginRoot?, version?, description? }`. `pluginRoot` = 상대 source의 기준 경로 |
| `forceRemoveDeletedPlugins` | 선택 | 마켓플레이스에서 빠진 플러그인을 자동 제거 |
| `renames` | 선택 | **`{ 옛이름: 새이름 \| null }`** — 플러그인 개명 마이그레이션 체인 |

**`plugin.json`** — 유효 필드는 `cwc-makers`가 `--strict`를 통과하는 것으로 실증했다: `name`, `version`, `description`, `author`, `homepage`, `repository`, `license`, `keywords`, `skills`, `hooks`, `agents`, `commands`, `mcpServers`, `binaries`, `experimental`.

| 확인 | 결과 |
|---|---|
| **`$schema` URL** | **★ 404다.** `https://anthropic.com/claude-code/plugin.schema.json`은 실재하지 않는다. 스캐폴드가 넣지만 아무 값이 없다 |
| 마켓플레이스 엔트리 **전용** 필드 | `category`, `source`, `tags`, `strict`, `id`, `relevance` — **plugin.json에 넣으면 "belongs in the marketplace entry" 경고** |
| `source` 경로 해석 | **마켓플레이스 루트 기준**(`.claude-plugin/`을 담은 디렉터리). marketplace.json 위치 기준이 아니다 |
| 플러그인 루트의 `CLAUDE.md` | **로드되지 않는다.** validate가 "use a skill instead" 경고 |
| `skills[]` 항목 | **디렉터리**여야 한다. `SKILL.md` 파일을 가리키면 에러 |
| 이름 규칙 | kebab-case 아니면 경고. Claude Code는 받지만 **Claude.ai 마켓플레이스 sync가 요구**. `loadout`은 통과 |
| `binaries` | `{ basename: { sha256 } }` — 설치 시 fetch. 개수 상한 있음 |
| `experimental` | `themes`, `monitors`, `outputStyles`, `evals`, `syntaxHighlighting`. 최상위 선언은 deprecated |

**`relevance`(마켓플레이스 엔트리 전용) — 플러그인 추천 신호:**

```
relevance: { topic, signals: { cli(≤10), hosts(≤20, 소문자 호스트명),
                               filesRead(≤10, glob "**/*.tf"),
                               manifestDeps(≤10, {file, pattern} 정규식),
                               cwd(≤10, glob) } }   // 최소 하나 필수
```

**loadout에는 쓰지 않는다.** 로드아웃은 특정 기술 스택이 아니라 **어느 저장소에서든** 떠야 하므로 추천 신호가 성립하지 않는다.

#### 컴포넌트 로딩

| 확인 | 결과 |
|---|---|
| `skills/` 하위 디렉터리 | **자동 스캔된다.** plugin.json에서 `skills` 필드를 통째로 지워도 `preset`가 잡혔다 |
| `skills: ["./"]` | 루트 `SKILL.md` 등록용. `claude plugin init`이 넣는 표준 |
| **루트 `SKILL.md` 로드** | **된다** — 스킬 리스팅에 description이 그대로 출현 |
| **`details`의 인벤토리·토큰 투사** | **★ 루트 `SKILL.md`를 누락한다.** 하위 스킬만 세고, 루트는 always-on 계산에 안 들어간다 |
| `details`가 캐시인가 | **아니다. 실시간이다** (`preset`를 치우면 즉시 `Skills (0)` / `~0 tok`) |
| **skills-dir 링크 플러그인 인식** | **세션 재시작 없이 즉시** `claude plugin list`와 **스킬 리스팅 양쪽에 출현**. `enabled=true`(§3.6 재확인) |

**`details`로 토큰 예산을 재면 루트 스킬만큼 과소평가된다**(§5.6). 도구가 틀린 게 아니라 무엇을 세는지 알고 써야 한다.

#### 훅 구조 — 스캐폴드 실물 (§5.2 정정 근거)

```
hooks/hooks.json                     ← 선언
hooks-handlers/on-session-start.ts   ← 핸들러 (별도 디렉터리)
```

```json
{ "hooks": { "SessionStart": [ { "hooks": [
  { "type": "command",
    "command": "bun ${CLAUDE_PLUGIN_ROOT}/hooks-handlers/on-session-start.ts" } ] } ] } }
```

스캐폴드 주석이 대안을 알려준다: **"Swap 'bun' for 'node' or 'python3' if your users' environment lacks bun."** loadout은 `python3`을 쓴다(§9.1이 JSON 4개 파싱이므로).

#### CLI 옵션 — `--help` 전수에서 나온 것

| 확인 | 결과 |
|---|---|
| **`enable`/`disable`의 `--scope` 기본값** | **★ `auto-detect`** — `install`의 `user`와 다르다. **`bin/loadout`은 반드시 `--scope project`를 명시해야 한다** |
| `disable -a, --all` | **실재한다** (§14.2 2번의 그 옵션) |
| `list --available` | 마켓플레이스의 미설치 플러그인까지. `--json` 필수 |
| `validate` | 인자에 따라 플러그인/마켓플레이스 매니페스트를 **자동 구분**. 디렉터리를 주면 알아서 찾는다 |
| **`validate`의 버전 교차 검증** | **★ 엔트리 version ↔ plugin.json version을 대조하고, 어긋나면 경고한다.** 메시지가 우선순위까지 알려준다 — **"At install time, plugin.json wins (calculatePluginVersion precedence) — the entry version is silently ignored"** |
| `eval --ablation with-without` | **no-plugin 기준선 arm을 자동 추가해 점수 delta를 보고**. 플러그인 이름으로 타겟하면 기본값 |
| `eval` 기타 | `--threshold`(CI exit 1), `--judge-model`(기본 haiku), `--runs`(기본 3), `--report`/`--publish-report`, `--max-cost-usd`, `--tag`/`--case` 필터 |
| `eval init` | **인터뷰로 eval 스위트를 작성해준다.** `--bare`는 빈 템플릿 |

**`validate`도 버전을 대조한다는 것이 §5.4.1을 바꾼다** — 검증자가 `tag` 하나가 아니라 둘이다. 그리고 **`plugin.json`이 이긴다**는 우선순위가 확정됐다: 엔트리 version은 표시용이고, 어긋나도 설치는 plugin.json을 따른다. **`metadata.version`이 사각지대라는 §5.4.1의 결론은 그대로다**(둘 다 안 본다).

### 3.10 리스팅 = 슬래시 레지스트리 (2026-07-17 3차 실측) ★ 이 설계에서 가장 값비싼 실측

**이 절이 §5.5·§5.6·§5.7·§17.3을 한꺼번에 다시 세운다.** 이전 판은 "리스팅 노출"과 "슬래시 호출"을 **독립된 두 축**으로 보고, `disable-model-invocation`이 앞의 것만 끄고 뒤의 것은 남긴다고 적었다. **하나의 축이었다.**

#### 실측 셋

| # | 방법 | 결과 |
|---|---|---|
| 1 | 사용자가 편집기에서 `/loadout:preset` 입력 (`disable-model-invocation: true` 상태) | **`Unknown command: /loadout:preset`** — 자동완성에도 안 뜨고 실행도 안 됨 |
| 2 | `disable-model-invocation` 제거 후 `claude -p "/loadout:preset"` | **작동함.** 스킬이 로드되고 왜 못 돌리는지 보고 |
| 3 | `commands/probe-cmd.md` 심고 `claude -p "/loadout:probe-cmd"` | **작동함.** Skill 도구를 안 거치고 본문이 인라인 확장 |

**1번이 결정적이다.** 바이너리 문자열은 `user-invocable only (disable-model-invocation) ... workers cannot invoke it via the [Skill] tool`이라 적어 **`/name`은 남는다고 읽혔다.** 실측에서 슬래시까지 죽었다.

#### 왜 그런가 — 스킬의 슬래시는 모델을 경유한다

**스킬의 `/name`은 파서가 처리하지 않는다. 모델이 처리한다.** 하니스 지시문이 이를 직접 말한다 — **"When the user types `/<skill-name>`, invoke it via Skill. Only use skills listed in the user-invocable skills section"**. 즉 사용자가 친 `/loadout:preset`는 모델에게 전달되고, 모델이 Skill 도구로 부른다. 리스팅에 없으면 모델이 그 이름을 모르므로 `Unknown command`가 난다.

```
리스팅에 있다  ─┬─→ 모델이 자발적으로 본다 → description 매칭 → 강제 호출 (오탐 표면)
                └─→ 사용자가 /name 을 친다  → 모델이 Skill 로 호출 (사용자 편의)
                     ★ 둘 다 같은 리스팅을 지나간다

리스팅에서 뺀다 ─→ 둘 다 사라진다   ← disable-model-invocation 이 하는 일
```

**즉 `disable-model-invocation`은 "모델 호출을 끈다"가 아니라 "리스팅에서 뺀다"이다.** 그런데 스킬의 슬래시도 모델 호출이므로 같이 죽는다. **이름이 동작을 오도한다.**

**따라서 플러그인에게는 이것이 법칙이다:**

> **슬래시가 살아있다 ⟺ 리스팅에 실린다 ⟺ 오탐 표면이 생긴다.**
>
> 셋은 같은 것의 세 얼굴이고, **플러그인이 쓸 수 있는 수단으로는 둘만 고를 수 없다.**

#### 단, 시스템 자체는 이 셋을 분리할 수 있다 — 플러그인이 그 레버를 못 잡을 뿐이다

**"타이핑은 되지만 모델에게는 숨김"이라는 상태가 네이티브에 실재한다.** 위 법칙을 "시스템이 원리적으로 못 한다"로 읽으면 틀린다. 근거 둘:

```
disableBundledSkills 정의:
  "built-in slash commands stay typable but are hidden from the model"   ← 그 상태가 있다

skillOverrides 정의:
  "name-only"            description 없이 이름만 나열
  "user-invocable-only"  hides it from the model but keeps /name         ← 정확히 그 상태
  "off"                  hides it from both                              ← disable-model-invocation 과 같음
```

**그러나 그 레버는 플러그인이 못 잡는다. 두 겹으로 막혀 있다**(§3.12 실측).

> **정정 기록(2026-07-17, 3차 후속) — 법칙을 과일반화했다:** 이 절의 첫 판은 "슬래시 파서는 별도 레지스트리를 갖지 않는다"고 **메커니즘 수준의 단정**을 적었다. **실측 하나(`disable-model-invocation`)에서 시스템 전체의 성질을 추론한 것이고, 근거가 없었다.** `skillOverrides`의 enum이 세 상태를 갖고 `disableBundledSkills`가 "typable but hidden"을 명시하는 것을 보면 **분리는 가능하다.** 사실인 것은 "플러그인이 쓸 수 있는 수단에는 그 상태가 없다"이지 "그 상태가 없다"가 아니다.
>
> **이것이 일곱 번째 반증과 정확히 같은 실수다** — 실측 하나를 딛고 그 너머로 한 걸음 더 갔다. 반증을 기록하는 문단 자체가 같은 함정에 빠졌다. **실측이 답하는 범위를 넘지 마라.**

#### 세 번째 컴포넌트 — `commands/`

`skills/`와 별개로 **`commands/*.md`**가 존재한다(실측: `claude-md-management`는 `skills/claude-md-improver/SKILL.md`와 `commands/revise-claude-md.md`를 **둘 다** 가진다). `name:` 필드가 없고 `description` + 프롬프트 본문뿐이다.

**그러나 command도 같은 법칙을 따른다.** 두 가지가 실측됐다.

```
① 리스팅에 실린다      claude -p "이름에 loadout 든 스킬 전부 나열"
                       → loadout / loadout:preset / loadout:probe-cmd   ← command 가 섞여 나옴

② 오탐으로 발화한다    description 을 "Reverse the characters in a string of text" 로 바꾸고
                       claude -p "Reverse the characters in the string: hello world"
                       → PROBE-FIRED-ZZYZX                             ← 이름을 안 댔는데 호출됨
```

**②가 §8.2를 지킨 실험이다** — 이름을 대지 않았고, 자연어가 description에 매칭되는 진짜 오탐 경로를 그대로 탔다. `skillOverrides` 때의 무효한 실험과 반대다.

#### 비용 — 방어와 토큰은 같은 축이다

| 컴포넌트 | always-on | on-invoke | 호출 경로 |
|---|---|---|---|
| 스킬 + `disable-model-invocation` | **0** (리스팅 제외) | — | 없음 (슬래시도 죽음) |
| 스킬 (disable 없음) | **~190** | ~350 | Skill 도구 → SKILL.md 로드 |
| command | **~30** | ~60 | 본문 인라인 확장 |

**~190 대 ~30의 차이는 컴포넌트 종류가 아니라 description 길이다.** loadout의 `preset` 스킬은 TRIGGER/SKIP 방어 문단을 담아 길고, 프로브 command는 한 줄이었다. **command에 같은 방어 문단을 넣으면 같은 ~190을 낸다.**

> **그러므로 토큰을 아끼는 유일한 방법은 방어를 줄이는 것이다.** 둘은 독립 변수가 아니라 같은 변수(=리스팅에 실리는 description의 길이)의 두 이름이다. §5.6의 이전 판이 "토큰"과 "오탐 표면"을 표의 별도 행으로 나란히 적은 것 자체가 오해였다.

#### `details`는 이 구분을 못 한다

`claude plugin details`는 command를 **Skills 인벤토리에 섞어 센다**(실측: `Skills (2) apply, probe-cmd`). 그리고 여전히 **루트 `SKILL.md`(`skills: ["./"]`)를 누락한다**(§3.9). 컴포넌트 구성을 `details`로 파악하지 마라 — 디렉터리를 직접 봐라.

### 3.11 1:N 마켓플레이스가 표준이다 (2026-07-17 3차 실측)

**`claude-plugins-official`을 열어보고 §5.2의 전제가 무너졌다.** 이전 판은 참조 사례로 `openai/codex-plugin-cc`(1:1) **하나만** 봤다.

| 항목 | `claude-plugins-official` | `openai-codex` |
|---|---|---|
| 플러그인 수 | **255** (로컬 51 + 외부 204) | 1 |
| `metadata` 블록 | **★ 아예 없음** | `{description, version}` |
| 엔트리에 `version` | **255개 중 14개뿐** (선택 항목) | 있음 |
| 최상위 키 | `$schema`·`name`·`description`·`owner`·**`renames`**·`plugins` | `name`·`owner`·`metadata`·`plugins` |
| 소스 디렉터리 | `./plugins/` + `./external_plugins/` **둘** | `./plugins/` |

**외부 참조가 204개다** — 마켓플레이스는 코드 보관소가 아니라 **목차**다.

```json
{"source": "git-subdir", "url": "https://github.com/42Crunch-AI/claude-plugins.git",
 "path": "plugins/api-security-testing", "ref": "v1.5.5", "sha": "30287f5e..."}
```

#### 파일 배치 표준 (로컬 플러그인 51개 기준)

| 파일 | 플러그인 안 | 저장소 루트 |
|---|---|---|
| `LICENSE` | **40/51** | 있음 |
| `README.md` | **39/51** | 있음 (마켓플레이스 소개) |
| `CHANGELOG.md` | **0/51** | 없음 |
| `docs/` | **0/51** | 없음 |

**`CHANGELOG`를 아무도 안 쓴다.** 1:1인 codex만 가진다 — 저장소 하나에 플러그인이 여럿이면 "저장소의 변경 이력"이 무의미하기 때문이다. loadout은 **플러그인 단위**로 둔다(`plugins/loadout/CHANGELOG.md`). 관례에는 없지만 §1.1의 목표상 필요하고, 플러그인 안에 두면 1:N에서도 의미가 성립한다.

**`docs/`는 저장소 루트에 둔다.** 플러그인 디렉터리는 통째로 스캔 대상이라(§5.3) 안에 넣으면 안 된다.

#### 태그 접두사가 1:N의 증거다

`claude plugin tag`가 만드는 것은 `v0.1.0`이 아니라 **`loadout--v0.1.0`**이다(§3.8). **이름 접두사가 붙는 이유가 저장소 하나에 플러그인이 여럿이기 때문이다.** 1:1이면 접두사가 필요 없다 — codex가 `v1.0.4`를 쓰는 이유다. **네이티브 도구의 태그 형식이 1:N을 전제하고 있었는데, 그 형식을 §3.8에서 실측해놓고도 구조가 1:N이라는 함의를 읽지 못했다.**

### 3.12 `skillOverrides`는 플러그인 스킬에 적용되지 않는다 — 하드 배제 (2026-07-17 3차 후속)

**§3.10의 법칙에 빠져나갈 구멍이 있는지 물었고, 없었다.** `skillOverrides: "user-invocable-only"`는 정의상 정확히 우리가 원하는 상태(`hides it from the model but keeps /name`)를 준다. 문제는 그것이 **사용자 설정**이라는 점인데, **플러그인이 설치 시 스크립트로 그 설정을 써주면 되지 않느냐**는 안이 제기됐다. 두 겹으로 막혀 있다.

#### 1겹 — 코드가 플러그인 스킬을 명시적으로 배제한다

```js
function KOe(e){
  if((e.type==="local-jsx"||e.type==="local") && D6g.has(e.name))
    return zn().skillOverrides?.[e.name]==="off" ? "off" : "on";
  if(e.type!=="prompt" || e.source==="plugin") return "on";          // ★ 여기서 끝
  let r = zn().skillOverrides;
  let n = r?.[e.name] ?? (e.unqualifiedName!=null ? r?.[e.unqualifiedName] : void 0) ?? "on";
  ...
}
```

**`e.source==="plugin"`이면 오버라이드를 조회조차 하지 않고 `"on"`을 반환한다.** 키 형식 문제가 아니다 — 아예 도달하지 않는다. (그 아래 줄이 `e.name`과 `e.unqualifiedName`을 **둘 다** 시도하므로, §14.2 3번이 걱정한 키 형식은 애초에 문제가 아니었다. 플러그인이 아닌 스킬에 한해서.)

#### 2겹 — 실측이 코드와 일치한다

| 대상 | source | `skillOverrides` | 결과 |
|---|---|---|---|
| `loadout` (루트, `~/.claude/skills/loadout/SKILL.md`) | 유저 스킬 | `{"loadout":"off"}` | **사라짐 ✔** |
| `loadout:apply` (하위, 플러그인 스킬) | plugin | `{"apply":"off"}` + `{"loadout:apply":"off"}` | **그대로 ✗** |
| `claude-md-management:claude-md-improver` (**마켓플레이스 설치본**) | plugin | 키 두 형식 모두 `"off"` | **그대로 ✗** |

**세 번째 줄이 결정적이다.** 배포판 경로 그 자체 — 마켓플레이스에서 설치된 실제 플러그인 — 에서 가장 강한 값 `"off"`를 걸었는데 아무 일도 일어나지 않았다.

#### 그래서 "설치 시 설정을 써주는 setup 스킬" 안은 성립하지 않는다

**막힌 지점이 "누가 설정을 쓰느냐"가 아니라 "그 설정에 효과가 없다"이기 때문이다.** 스크립트를 어떻게 짜도, 사용자가 직접 손으로 써도 결과가 같다. **레버가 플러그인에게만 없는 게 아니라, 플러그인 스킬을 향해서는 아무에게도 없다.**

> **이 절이 이전 판의 서술 하나를 정정한다.** 3차 대화에서 "`skillOverrides`는 배포판에는 못 쓰지만 저작자 개인 환경에는 쓸 수 있다"고 적었다. **절반만 맞다.** 개인 환경에서 먹히는 것은 **루트 스킬뿐이고, 그것도 심볼릭 링크로 띄운 개발판이 유저 스킬로도 잡히는 부작용 덕**이다(§5.3.4). 하위 스킬에는 개발판에서도 안 먹힌다. **배포하는 순간 루트마저 `source="plugin"`이 되어 전부 무력해진다** — 즉 개발 환경에서 검증한 것이 배포 후 그대로 무너지는 종류의 함정이다.

**부수 확인:** 설치본의 **command**(`claude-md-management:revise-claude-md`)도 모델 리스팅에 실린다. §3.10의 프로브 결과가 남의 플러그인에서도 재현됐다.

### 3.13 설치·스코프 실측 (2026-07-17 4차) ★ `install`을 되살린 근거

**§7.4가 `install`을 폐기하며 딛고 선 사실을 실측했다. 사실은 맞았고, 거기서 끌어낸 결론이 틀렸다.**

#### `install --scope X`가 하는 일 셋

스크래치 저장소에서 우리 저장소를 로컬 마켓플레이스로 붙여 실행했다.

```bash
claude plugin install loadout@terryhong97 --scope project
```

| # | 어디에 | 무엇을 |
|---|---|---|
| ① | **전역 캐시** | `~/.claude/plugins/cache/terryhong97/loadout/0.1.0` — 파일 실체 |
| ② | **전역 인벤토리** | `installed_plugins.json` 에 `{scope:"project", projectPath:"<그 디렉터리>", installPath, gitCommitSha}` |
| ③ | **해당 스코프 설정** | 그 프로젝트의 `.claude/settings.json` 에 **`"loadout@terryhong97": true`** |

**③이 결정적이다. 설치가 곧 활성화다.** `--scope user`로 하면 `~/.claude/settings.json`에 `true`가 박힌다 — **결정 6("유저 스코프는 항상 OFF")이 설치 한 번으로 깨진다.** 실측으로 사용자 환경이 실제로 오염됐고 복구했다.

**그리고 ③은 `project` 스코프에서 loadout이 소유하는 바로 그 파일이다**(§4.1). 바닐라 `install --scope project`가 로드아웃의 파일에 끼어든다 → `preset`의 기준선 리셋이 그것을 지운다(§8 엣지케이스).

#### 설치 스코프는 "어디서 켤 수 있나"를 제한하지 않는다 ★

**이것이 §7.4의 후속 질문에 답한다.** `insttest/`에서 `--scope project`로 설치한 뒤, **그 플러그인을 설치한 적도 없고 마켓플레이스 선언조차 없는** 별개 디렉터리 `other/`에서:

```bash
cd other/ && claude plugin enable loadout@terryhong97 --scope project
→ ✔ Successfully enabled plugin: loadout (scope: project)
→ other/.claude/settings.json 에 {"enabledPlugins": {"loadout@terryhong97": true}}
```

**성공한다.** 설치는 ①전역 캐시 + ②전역 인벤토리를 만드는 일이고, 그 뒤로는 **아무 스코프 어느 디렉터리에서든 enable 할 수 있다.** 스코프는 "설치를 누가 선언했나"의 라벨이지 접근 제한이 아니다.

**함의: 프리셋 후보가 되기 위한 조건은 "유저 스코프 설치"가 아니라 그냥 "설치되어 있음"이다.** 프로젝트 스코프로 설치된 플러그인도 다른 워크트리의 프리셋에 그대로 넣을 수 있다.

#### 중복 설치는 무해하다

같은 플러그인을 `project`로 설치한 상태에서 `user`로 또 설치했다. **오류 없음.**

```json
"loadout@terryhong97": [
  { "scope": "project", "projectPath": "…/insttest", "installPath": "…/cache/terryhong97/loadout/0.1.0" },
  { "scope": "user",                                  "installPath": "…/cache/terryhong97/loadout/0.1.0" }
]
```

**값이 배열이고 각 원소가 스코프를 갖는다 — 자료구조가 다중 설치를 전제한다.** 그리고 두 레코드의 `installPath`가 **같다.** 파일은 한 벌만 존재하고 레코드만 둘이다. 즉 "재설치"는 파일 작업이 아니라 **레코드 추가 + 그 스코프 enable**이다.

#### `marketplace add`의 스코프는 선언만 나눈다

```bash
claude plugin marketplace add <path|url|github> --scope project
→ 프로젝트 .claude/settings.json 에 extraKnownMarketplaces   ← 선언 (스코프별)
→ 유저 known_marketplaces.json 에도 등록                      ← 캐시 위치 (전역)
```

**선언은 스코프별, clone 실체는 전역이다.** `--help` 원문: *"Add a marketplace from a URL, path, or GitHub repo"* — **GitHub 링크를 직접 받는다.** `--sparse <paths...>`로 모노레포의 일부만 체크아웃할 수도 있다(대형 마켓플레이스용).

#### 부수 관측 둘

**§16의 "개발판·배포판 공존" 리스크가 실제로 터졌다.** `loadout@terryhong97`(설치본)과 `loadout@skills-dir`(심볼릭 링크 개발판)이 공존하자 **설치본이 켜진 디렉터리에서 개발판이 자동으로 `enabled=false`가 됐다.** 이름이 같으면 하나가 진다. §5.4의 "릴리스 검증 시 링크를 걷어내라"가 옳았다 — 이제 미확인이 아니라 실측이다.

**좀비 enable을 직접 만들었다.** `other/`의 `settings.json`에 `true`가 남은 채로 플러그인을 uninstall하니, uninstall이 *"not installed in project scope"*로 거부했다. **설정 파일의 enable과 인벤토리의 설치 레코드가 따로 논다** — 정확히 `doctor`가 잡아야 할 좀비다(§8.1).

---

## 4. 핵심 메커니즘

### 4.1 왜 `project` 스코프인가

`project`만 워크트리별로 해석되기 때문이다(§3.1). 개정판이 `project`를 배제한 이유는 "커밋되어 팀에 전파된다"였는데, **그 진단이 부정확했다.**

```
개정판의 진단:  "settings.json 은 파일 종류가 문제다"        → 배제
실제 원인:      "커밋되면 문제다"                            → 커밋만 안 하면 됨
```

**파일 종류**와 **커밋**은 분리 가능한 두 가지다. 워크트리는 각자 별개의 작업 디렉터리이므로, 커밋하지 않은 `.claude/settings.json`은 그 워크트리 밖으로 나갈 경로가 없다.

### 4.2 git의 두 칸 — 이 설계의 토대

git은 파일을 먼저 **두 칸**으로 나눈다.

```
[tracked]     커밋에 들어있는 파일. git이 책임지고 관리
[untracked]   커밋에 없는 파일. git 입장에선 남의 물건
                └─ 그중 "보고도 못 본 척할 것" = [ignored]
```

**`ignored`는 `untracked`의 하위 분류다.** 판정 순서가 전부를 설명한다:

```
1. 이 파일이 index(추적 목록)에 있나?
     있다  → tracked. 끝. ignore 규칙은 쳐다보지도 않는다.
     없다  → 2번으로
2. ignore 규칙에 걸리나?
     걸림   → ignored (!!)
     안걸림 → untracked (??)
```

`.gitignore`와 `.git/info/exclude`는 **1번에서 이미 끝난 파일에는 개입할 수 없다.** `.git/info/exclude`의 첫 줄이 스스로 밝힌다:

```
# git ls-files --others --exclude-from=.git/info/exclude
                ^^^^^^^^  untracked 전용
```

**그래서 두 모드가 필요하다.** 하나의 도구로는 두 칸을 못 덮는다.

### 4.3 두 모드

| `.claude/settings.json` 상태 | 숨기는 수단 | 이유 |
|---|---|---|
| **untracked** (팀이 그 파일을 안 씀) | `.git/info/exclude`에 한 줄 | exclude는 untracked 전용이고, 이 파일이 딱 그것 |
| **tracked** (팀이 커밋함) | `git update-index --skip-worktree` | exclude가 무효. index 비트만이 유일한 수단 |

**`skip-worktree`가 하는 일:** index의 파일 플래그를 `H`→`S`로 바꾼다. 뜻은 "이 파일에 대해서는 작업 디렉터리를 읽지 말고 index에 적힌 걸 진실로 여겨라."

```
$ git update-index --skip-worktree .claude/settings.json
$ git ls-files -v .claude/settings.json
S .claude/settings.json          ← H 에서 바뀜
$ git status                     ← 조용
$ git add -A && git diff --cached --name-only   ← 아무것도 안 담김

$ cat .claude/settings.json      # [1] 작업 디렉터리 — 로드아웃 있음
$ git show :.claude/settings.json # [2] index — 로드아웃 없음
  → 둘은 여전히 다르다. 파일도 여전히 tracked다. git이 '비교를 안 할 뿐'이다.
```

**왜 워크트리별로 걸리나:** 비트는 파일이 아니라 **index**에 저장되고, index는 워크트리마다 물리적으로 별개 파일이다.

```
.git/index                   ← 메인
.git/worktrees/wt-fe/index   ← wt-fe 전용
.git/worktrees/wt-be/index   ← wt-be 전용
```

**대비:** Claude Code는 local 설정을 찾을 때 git 공용 디렉터리 **한 곳**을 본다(공유 → 로드아웃엔 재앙). git은 index를 워크트리마다 **따로** 만든다(개별 → 로드아웃을 살림). 그리고 `.git/info/exclude`는 다시 공용인데, 이건 **모든 워크트리에 같아야 하므로 오히려 축복**이다.

### 4.4 기준선 = 팀 원본

`skip-worktree`로 파일을 덮어써도 **커밋된 원본은 git 안에 그대로 있다.**

```bash
$ git show HEAD:.claude/settings.json
```

이 하나가 세 가지를 가능하게 한다:

1. **프리셋 전환 시 누적 방지** — 적용 전에 `git checkout .claude/settings.json`으로 팀 원본 복원 후 프리셋 적용. (실측: 누적 6개 → 리셋 → 정확히 1,4,5)
2. **충돌 정책** — 팀이 `false`로 막은 목록을 읽어 존중할 수 있다.
3. **출처 분해** — `save` 시 "팀이 켠 것"과 "내가 켠 것"을 구분한다.

**따라서 별도 상태 파일이 필요 없다.** 개정판 §9의 "모든 로드아웃의 합집합을 계산해 false로 쓰기" 로직도 불필요하다.

### 4.5 `_loadout` 메타데이터

Claude Code는 `settings.json`의 미지의 키를 무시하고, `claude plugin enable`은 그 키를 보존한다(§3.3). 따라서 **`settings.json` 자체가 상태 기록소**가 된다.

```json
{
  "env": { "TEAM": "yes" },                     // 팀 것, 손 안 댐
  "permissions": { "deny": ["Bash(rm -rf*)"] }, // 팀 것, 손 안 댐
  "enabledPlugins": { ... },                    // 로드아웃 결과
  "_loadout": {                                 // 내 메타데이터
    "preset": "backend",
    "walk_in": ["vercel@claude-plugins-official"],
    "mode": "exclusive",
    "onConflict": "team"
  }
}
```

별도 파일이 아니므로 워크트리와 생사를 같이한다. 그리고 세 가지를 정확하게 만든다:

- `status`가 출처별로 보고할 수 있다
- **조용한 증발 감지가 확실해진다** — `_loadout` 키의 유무가 명확한 마커
- `save`가 booked/walk-in 을 구분해 추출할 수 있다(§7.2)

### 4.6 우선순위 사슬

```
user  <  project  <  local
         (워크트리별)  (저장소 전역)
```

**함의:** 저장소 루트의 `settings.local.json`에 `enabledPlugins`가 있으면 **모든 워크트리의 로드아웃을 무력화한다**(실험 F). 반드시 비어 있어야 한다.

**불변식:** **`loadout` 자신을 제외하고** 유저 스코프는 항상 OFF. 그래야 "프리셋에 적은 것만 켜진다"가 성립한다. (실측: 유저 전부 false일 때, 워크트리 파일에 `true`만 3개 적어도 정확히 3개만 켜짐. `false` 명시 불필요.)

#### 4.6.1 스코프 병합 규칙 — 실측 (2026-07-17 5차) ★ §4.6·§10이 딛고 선 기반

이 두 규칙은 개정2판까지 **전제였다.** 실측으로 올린다.

```
[규칙 A · 합집합]  유저 {A:true} + 프로젝트 {B:true} → 그 워크트리에 A, B 둘 다 켜짐
                   → 유저 스코프 true 는 프로젝트 스코프와 무관하게 모든 워크트리에 샌다

[규칙 B · 프로젝트가 이긴다]  유저 {A:true} + 프로젝트 {A:false} → A 꺼짐
                   → 유저로 켜진 것도 워크트리에서 명시적 false 로 끌 수 있다
```

**규칙 A가 `loadout`을 부트스트랩한다.** loadout을 유저 스코프에 켜면 새 워크트리·메인·아무 설정 없는 폴더에도 자동으로 존재한다 — 그래야 어디서든 `/loadout`을 부른다. **이것이 loadout이 유저 스코프 예외인 유일한 이유이자 유일한 방법이다**(§10). `_resident`(=loadout이 프로젝트 스코프에 true를 씀)로는 자기를 못 켠다 — 켜려면 이미 실행 중이어야 하는 순환이다.

**규칙 B가 §10을 실재 위험으로 만든다.** 팀 원본에 `loadout: false`가 있으면(또는 리셋 버그로 그렇게 쓰이면) **프로젝트 false가 유저 true를 이겨 loadout이 자기를 끈다.** 실측으로 `feature-dev`에서 확인했고, 같은 규칙이 loadout에도 적용된다. §10은 편집증이 아니라 도달 가능한 실패에 대한 방어다.

**규칙 A가 "다른 유저-스코프-켜짐 플러그인"을 이상 상태로 만든다.** loadout 아닌 무언가가 유저 스코프에 켜져 있으면 **모든 워크트리에 새어** 프리셋 격리를 깬다. 그리고 "없음 = 꺼짐"이라는 이 설계의 단순함을 무너뜨린다 — 격리하려면 규칙 B로 매 워크트리에 명시적 false를 써야 하는데, 그건 쓰기 폭증이다. **해소는 `_resident` 편입**(§10.1).

---

## 5. 아키텍처

### 5.1 파일 배치

```
~/.claude/skills/loadout/              ← 플러그인. loadout@skills-dir 로 자동 로드
    .claude-plugin/plugin.json         ← { "name": "loadout", "skills": ["./"] }
    SKILL.md                           ← 루트
    skills/<각 동작>/SKILL.md          ← loadout:preset, loadout:save, ...
    hooks/                             ← SessionStart (플러그인 내장)
    bin/loadout                        ← 실행 스크립트
~/.claude/loadout/presets.json        ← 프리셋 정의 (저장소와 무관한 '내 업무 분류')
```

**왜 유저 스코프인가:** 로드아웃은 "내 업무 분류"이지 "이 프로젝트의 속성"이 아니다. 저장소 안에 두면 저장소마다 달라지고 커밋 위험이 생긴다. 유저 스코프에 두면 **어느 워크트리·어느 저장소에서든 `/loadout`이 뜬다.**

**왜 `CLAUDE_PLUGIN_DATA`를 쓰지 않는가:** 플러그인 데이터의 네이티브 관례는 `~/.claude/plugins/data/<플러그인>-<마켓플레이스>/`이고 `${CLAUDE_PLUGIN_DATA}`가 그 경로를 준다. **그러나 마켓플레이스가 바뀌면 경로가 바뀌어 옛 데이터가 고아가 된다.** 사용자 환경에서 이미 3건 발생했다:

```
~/.claude/plugins/data/
    superpowers-inline / superpowers-claude-plugins-official   ← 둘로 갈라짐
    vercel-inline      / vercel-claude-plugins-official
    codex-inline       / codex-openai-codex
```

`loadout@skills-dir`로 개발하다 `loadout@내마켓플레이스`로 배포하는 순간 프리셋 정의가 사라진 것처럼 보인다.

**구분 기준:** `CLAUDE_PLUGIN_DATA`는 **플러그인이 만든 캐시·상태**(사라져도 재생성됨)용이다. `presets.json`은 **사용자가 만든 자산**(사라지면 안 됨)이다. 후자는 플러그인 ID와 무관한 고정 경로에 둔다.

### 5.2 저장소 레이아웃 — 마켓플레이스 하나, 플러그인 여럿 (1:N)

**목표: GitHub에 배포하고 오픈소스 제품처럼 유지·보수한다.**

**저장소 하나가 마켓플레이스 하나를 담고, 그 안에 플러그인이 여럿 들어간다.** `loadout`은 그중 첫 번째다. 참조 사례는 `anthropics/claude-plugins-official`(플러그인 255개, §3.11 실측)이다.

```
~/projects/
    some-app/  another-app/  ...           ← 일반 프로젝트들
    claude-plugins/                        ← ★ 저장소 루트 = 작업 시작 디렉터리
                                             GitHub: TerryHong97/claude-plugins
        .claude-plugin/marketplace.json    ← { "name": "terryhong97",
                                               "plugins": [{ "name": "loadout",
                                                             "source": "./plugins/loadout" }] }
        plugins/
            loadout/                       ← ★ 첫 번째 플러그인. 링크 대상
                .claude-plugin/plugin.json ← name·version·license·keywords·skills:["./"]
                SKILL.md                   ← ★ 유일한 스킬. 자연어 진입 라우팅
                references/preset.md …     ← 상세 규칙. 루트가 필요할 때만 Read (§5.6)
                commands/preset.md …       ← ★ 결정론적 문 10개. !`bin/loadout …` 직행
                hooks/hooks.json           ← 훅 '선언' (§3.9 — 스캐폴드 표준)
                hooks-handlers/session-start.py  ← 훅 '핸들러' (별도 디렉터리)
                bin/loadout                ← 엔진 스크립트
                README.md  LICENSE  CHANGELOG.md   ← ★ 플러그인마다 (§3.11)
            <다음 플러그인>/                ← 나중에 도구가 늘면 여기 나란히
        docs/loadout/DESIGN.md             ← ★ 루트에. 플러그인 안에 넣으면 스캔됨
        tests/  evals/                     ← 플러그인별 하위로 나눠질 수 있음
        README.md  LICENSE                 ← 마켓플레이스 소개 + 저장소 라이선스
        .github/workflows/                 ← CI (첫 릴리스 이후 — §5.4.2)
```

**`~/projects/plugins/` 분류 폴더는 없다.** 마켓플레이스가 하나면 저장소도 하나라 분류할 대상이 없다. 저장소 자체가 `~/projects/claude-plugins/`로 바로 온다.

**`README`·`LICENSE`는 플러그인마다 둔다**(§3.11 실측: 40/51, 39/51). 플러그인은 개별로 설치되므로 자기 문서와 라이선스를 자기가 들고 다녀야 한다. **`docs/`는 루트에 둔다** — 플러그인 디렉터리는 통째로 스캔되기 때문이다(§5.3).

**이름 4개는 서로 무관하다.** 각 층이 자기 JSON에 자기 이름을 적는다. 경로는 이름과 아무 관계가 없다.

```
GitHub 저장소   TerryHong97/claude-plugins  ← 주소 (clone 대상)
  └ 마켓플레이스  terryhong97               ← marketplace.json 의 "name"
      └ 플러그인   loadout                  ← plugin.json 의 "name"      (여럿 중 하나)
          └ 스킬   loadout:preset            ← SKILL.md 의 "name"

최종 ID: loadout@terryhong97   = <플러그인>@<마켓플레이스>
```

참조 사례에서 넷이 전부 다르다는 것이 확인된다: 저장소 `anthropics/claude-plugins-official` / 마켓플레이스 `claude-plugins-official` / 플러그인 `vercel` / 경로 `plugins/vercel` → `vercel@claude-plugins-official`.

`claude plugin marketplace add TerryHong97/claude-plugins`를 실행하면 Claude Code가 그 저장소를 clone하고 `.claude-plugin/marketplace.json`을 읽어 **거기 적힌 `name`으로** 등록한다. 저장소 이름이 아니다.

**왜 마켓플레이스 이름이 `terryhong97`(제품명이 아니라 사람 이름)인가:** 도구가 늘면 같은 마켓플레이스에 얹는다(`something@terryhong97`). `openai-codex`는 코덱스 전용이라 제품명을 넣었지만, 개인 도구 모음은 사람 이름이 확장성이 좋다. **이 논거는 1:N을 전제하는데, 이전 판의 구조는 1:1이었다** — 아래 정정 기록이 그 모순이다.

> **정정 기록(2026-07-17, 3차) — 참조 사례를 하나만 봤다:** 이 절의 이전 판은 **"저장소 하나 = 마켓플레이스 하나 + 플러그인 하나"**(결정 19)를 확정하고, 저장소를 `TerryHong97/claude-plugins`, 작업 경로를 `~/projects/claude-plugins/`으로 잡았다. **`openai/codex-plugin-cc`(1:1) 하나만 참조 사례로 삼은 결과다.** 바로 옆에 `claude-plugins-official`(1:N, 플러그인 255개)이 등록되어 있었고 §6.1이 그것을 나열까지 했는데 열어보지 않았다.
>
> **문서 안에 모순이 이미 있었다.** §17이 "마켓플레이스를 `terryhong97`로 두면 다른 도구를 얹을 수 있다"고 확장성을 논거로 들었는데, §5.2의 1:1 구조에서는 **그 확장이 불가능하다**(도구가 늘면 마켓플레이스도 는다). 두 절이 반대 방향을 보고 있었고, `~/projects/claude-plugins/`이라는 어색한 경로 — 저장소 이름이 `loadout`인데 그 안에 `plugins/loadout`이 또 있는 — 이 그 증상이었다. **사용자가 이 어색함을 짚어서 드러났다.**
>
> **§3.8에 증거가 이미 있었다.** 태그 형식 `{name}--v{version}`의 이름 접두사는 **저장소 하나에 플러그인이 여럿일 때만 필요하다.** 그 형식을 실측해 적어놓고도 함의를 읽지 않았다.
>
> **이득:** 1:N으로 가면 `metadata.version`을 안 쓰게 되어(§3.11 — `claude-plugins-official`은 `metadata` 자체가 없다) **§5.4.1의 사각지대가 통째로 사라진다.** 구조 오류를 고치니 별개로 보였던 리스크가 딸려 없어졌다.

### 5.3 개발 구조 — 심볼릭 링크

Claude Code는 `~/.claude/skills/` 안에 있는 것만 스킬로 인식한다. 소스는 `~/projects/`에 있어야 한다(git, GitHub). **심볼릭 링크가 이 둘을 잇는다** — 파일 실체는 하나이고 경로만 둘이 된다. 복사가 아니므로 동기화 개념 자체가 없다.

**심볼릭 링크가 작동한다**(실측: `~/.claude/skills/linktest` → 외부 경로 → `linktest@skills-dir | enabled=True | installPath=~/.claude/skills/linktest`).

```bash
ln -s ~/projects/claude-plugins/plugins/loadout ~/.claude/skills/loadout
```

**링크 대상은 저장소 루트가 아니라 `plugins/loadout/`이다.** 루트를 링크하면 `tests/`·`docs/`·`.github/`까지 플러그인으로 스캔된다.

#### 5.3.1 워크트리와 링크의 관계

**링크는 못박힌 경로 하나를 가리킨다.** 워크트리를 켜면 편집 경로가 바뀌므로 어긋날 수 있다. 세 가지 방식이 모두 유효하며, 실측으로 확인했다.

| 방법 | 즉시 반영 | 브랜치 격리 | 링크 관리 |
|---|---|---|---|
| **A. 워크트리 없이 브랜치만 전환** | ✔ | 한 번에 하나 | 고정 |
| **B. 워크트리 + 병합** | ✗ (병합 후 반영) | 여러 개 동시 | 고정 |
| **C. 워크트리 + 링크를 워크트리로 이동** | ✔ | 여러 개 동시 | 옮겨야 함 |

**B의 실측 결과** — 워크트리에서 편집하면 미커밋·커밋 상태에선 링크가 옛 내용을 보지만, **메인에 병합하면 반영된다.** 정상적인 git 흐름이며 문제가 아니다. 다만 테스트할 때마다 병합해야 하므로 개발 루프가 느리다.

**C의 실측 결과** — 링크를 워크트리로 옮기면 워크트리에서 편집한 것이 즉시 반영된다.

```bash
rm ~/.claude/skills/loadout
ln -s ~/projects/claude-plugins/.claude/worktrees/<이름>/plugins/loadout ~/.claude/skills/loadout
```

**권장: A.** 혼자 개발하는 개인 도구에 여러 브랜치를 동시에 열 일이 드물고, 링크가 고정이라 관리할 것이 없다. 여러 기능을 동시에 진행해야 하면 C로 전환한다.

> **정정 기록:** 이 문서의 이전 판은 "워크트리를 켜면 수정이 반영 안 되니 체크박스를 켜지 마라"고 적었다. **과장이었다.** 반영이 안 되는 것은 **미커밋 상태**뿐이고, 병합하면 반영된다. 그리고 워크트리는 애초에 자동이 아니라 선택이다(§2.4).

#### 5.3.2 반영 시점

| 변경 | 반영 |
|---|---|
| 기존 스킬 내용 수정 | **자동** (§2.3) |
| **스킬 추가, 새 플러그인** | **★ 즉시** — 2026-07-17 정정. 아래 참조 |
| 훅 | **미확인** (§14.2 4번) |
| MCP 서버 | **세션 재시작** (§2.3) |

> **정정 기록(2026-07-17):** 이 표의 이전 판은 "스킬 추가·삭제, 새 플러그인 → 세션 재시작"이라 적었다. **실측에서 즉시 반영됐다.** 뼈대를 만들고 `~/.claude/skills/loadout` 심볼릭 링크를 건 직후, 재시작 없이 같은 세션에서 `claude plugin list`에 `loadout@skills-dir`이 뜨고 **스킬 리스팅에도 루트 스킬이 나타났다**(§3.9). 근거로 삼았던 것은 `claude plugin init`의 출력 문구("It will auto-load next session")였는데, **그건 CLI가 출력하는 안내이지 실측이 아니었다** — §8.1이 경고한 바로 그 패턴이다. 다만 **컴포넌트마다 다르다**: MCP는 §2.3에서 "반영 안 됨"으로 실측됐다. 훅은 아직 모른다(§14.2 4번).

**개발 루프에 주는 함의:** 스킬을 고치는 동안 재시작이 필요 없다. §16의 "skills-dir 개발 마찰" 리스크가 **스킬에 한해서는 사라졌다.**

#### 5.3.3 테스트는 다른 곳에서

**작성 장소와 실행 장소가 다르다.** `~/projects/claude-plugins/`에서 `/loadout preset backend`를 쳐봐야 의미가 없다 — 여기엔 팀 설정도, 워크트리도, 프리셋을 걸 이유도 없다. **워크트리가 실제로 여러 개 있는 다른 프로젝트에서 테스트해야 한다.** 개정판 §8.3의 통찰이 그대로 유효하다.

#### 5.3.4 `skills-dir` 플러그인의 성질

**기본으로 켜진다**(실측: 유저 `settings.json`에 등록하지 않았는데 `enabled=True`). 유저 스코프에 명시할 필요가 없다. 그러나 **`project` 스코프에서 `false`로 끌 수 있다** — §10의 위험이 실재하는 근거다.

### 5.4 릴리스

**전제 셋을 먼저 못박는다(§3.8 실측).**

1. **배포는 `main`에 push하는 것이다.** 사용자의 Claude Code는 clone된 마켓플레이스를 `main` 브랜치로 체크아웃해 두고 있다(실측: `HEAD` = `origin/main`, detached 아님). **태그는 배포 경로가 아니다** — 사람용 기록이고, `claude plugin tag`에서는 검증을 거는 고리다.
2. **`version`은 배포를 통제하지 않는다.** 캐시 디렉터리 이름(`cache/<mp>/<plugin>/<version>`)이자 사람용 라벨이다. **없어도 작동한다**(실측: `version: "unknown"`인 플러그인 2개가 정상 동작 중). 실제 진실은 `gitCommitSha`가 들고 있다.
3. **그러므로 `main`에 push할 수 있는 것은 전부 릴리스다.** "아직 릴리스 아님"이라는 상태가 없다. 미완성 작업은 브랜치에 두어야 한다.

#### 절차

```bash
# 1. version 올리기 — 3곳 (§5.4.1)
# 2. CHANGELOG.md 갱신
# 3. 검증 → 태그 → 태그 push
claude plugin tag --dry-run plugins/loadout      # 먼저 확인
claude plugin tag --push -m "loadout %s" plugins/loadout
#   → plugin.json ↔ marketplace.json plugins[N].version 일치 검증
#   → 더티 워킹트리·태그 중복 검사
#   → loadout--v0.2.0 생성 후 origin 에 push

# 4. ★ 진짜 배포
git push

# 사용자 쪽
claude plugin marketplace update terryhong97
claude plugin update loadout@terryhong97              # "restart required to apply"
```

**3번과 4번의 순서가 뒤바뀌면 안 된다.** 태그가 가리키는 커밋이 원격에 없는 상태가 잠시 생기지만, 반대로 하면(먼저 `git push`) 검증을 통과하지 못한 코드가 이미 사용자에게 나가 있게 된다. **검증이 배포보다 앞서야 한다.**

#### 5.4.1 version은 2곳이다 — 그리고 네이티브가 둘 다 대조한다

```json
// .claude-plugin/marketplace.json
{
  "metadata": { "description": "…" },                   // ★ version 없음 (§3.11)
  "plugins": [{ "name": "loadout", "version": "0.2.0" }] // ①  tag·validate 가 대조
}
// plugins/loadout/.claude-plugin/plugin.json
{ "version": "0.2.0" }                                   // ②  tag·validate 가 대조 · 설치 시 이김
```

**`metadata.version`을 쓰지 않는다.** 1:N 구조에서 "마켓플레이스 버전"은 의미가 없다 — 플러그인마다 버전이 따로 논다. 참조 사례가 이를 확증한다: `claude-plugins-official`은 **`metadata` 블록 자체가 없고**, 엔트리 `version`도 255개 중 14개만 갖는다(§3.11). 반면 1:1인 codex는 `metadata.version`을 갖는다 — **1:1일 때만 성립하는 필드였다.**

**결과: 사각지대가 0이다.** 남은 2곳은 `tag`와 `validate`가 **둘 다** 대조한다(§3.9). 그리고 우선순위도 확정됐다 — 어긋나면 **`plugin.json`이 이기고 엔트리 version은 조용히 무시된다**(`calculatePluginVersion precedence`).

> **정정 기록(2026-07-17, 3차):** 이 절의 이전 판은 "version은 3곳이고 그중 `metadata.version`은 아무도 검증 안 하는 사각지대"라 적었고, §16이 이를 미래 리스크로 올렸다. **구조를 1:N으로 고치니 그 필드를 쓸 이유 자체가 사라져 리스크가 통째로 없어졌다.** 사각지대는 진짜였지만 **원인이 검증 도구의 부족이 아니라 구조의 오류**였다 — 1:1 전제가 아니었으면 애초에 그 필드를 안 썼다. **문제를 문제의 층위에서 풀지 않고 한 층 아래에서 방어책을 궁리하고 있었던 셈이다**(스크립트를 만들지 여부를 두 판에 걸쳐 논의했다).

#### 5.4.2 CI (첫 릴리스 이후)

네이티브가 재료를 준다(§3.8). codex의 CI가 참조 사례다(`pull_request` 트리거, 액션을 SHA로 못박음).

```yaml
- claude plugin validate --strict .                    # 마켓플레이스 매니페스트
- claude plugin validate --strict plugins/loadout      # 플러그인 매니페스트
- claude plugin tag --dry-run plugins/loadout          # 버전 ②③ 일치 (태그 안 만듦)
- bash tests/...                                       # bin/loadout 단위 테스트
- claude plugin eval plugins/loadout                   # 스킬 의도 판정 (아래)
```

**`claude plugin eval`이 §5.2의 `tests/`가 못 하는 것을 한다.** `bin/loadout preset backend`가 옳게 동작하는지는 셸 테스트로 잡히지만, **"백엔드로 바꿔줘"를 루트 스킬이 `preset backend`로 판정하는지**는 모델을 태워야만 잡힌다(§5.5의 1→2층). 오탐 방어(§5.7)도 같은 성질이다 — "이거 저장해줘"에 `loadout:save`가 안 걸리는지는 eval의 영역이다.

> **정정 기록(2026-07-17):** 이 절의 이전 판은 "version 올리기 — marketplace.json 과 plugin.json 둘 다"와 "`git tag v0.2.0 && git push --tags`"라고 적었다. **둘 다 실측 없이 쓴 추정이었고 틀렸다.** 실제로는 version이 **3곳**(marketplace.json 안에만 2개)이고, 태그 형식은 **`{name}--v{version}`**이며, 무엇보다 **태그는 배포 경로가 아니다**(배포는 `main` push). 그리고 개정2판이 "릴리스 스크립트를 만들어야 한다"고 본 문제를 **네이티브 `claude plugin tag`가 이미 해결하고 있었다.** 명령의 존재 자체를 몰랐다 — `claude plugin --help`를 한 번도 안 봤기 때문이다. 근거: §3.8.

**개발판과 배포판의 공존:** `loadout@skills-dir`(심볼릭 링크)와 `loadout@terryhong97`(설치본)가 동시에 있으면 같은 이름의 플러그인이 둘이 되어 스킬이 충돌할 수 있다(미확인). 릴리스 검증 시에는 링크를 잠시 걷어내고 실제 설치본으로 테스트한다. 첫 릴리스 때 확인할 항목이다.

### 5.5 3층 인터페이스

**슬래시 커맨드는 파서가 아니다.** 스킬은 모델이 읽는 마크다운 산문이고, 인자를 파싱하는 코드가 없다. 따라서 명령 세트는 **사용자가 외울 문법이 아니라 SKILL.md에 적힌 의도 목록**이다.

```
1층  사용자     /loadout 백엔드로 바꿔줘         ← 자유. 자연어 허용
2층  모델       SKILL.md 읽고 의도 판정          ← 의도 목록이 울타리
                → { intent: preset, preset: backend }
3층  스크립트   bin/loadout preset backend       ← 엄격. 결정론적
                → git·plugin CLI 실제 실행, JSON 반환
4층  모델       결과를 사람 말로 보고
```

**자유도는 1층에만 있다.** 실제 파일 조작(비트 설정, JSON 편집, 기준선 리셋)은 전부 3층이 하므로 멱등성과 정확성이 보장된다.

**확인이 붙는 것:**

| 동작 | 확인 |
|---|---|
| `install` `preset` `sync` `status` `doctor` `equip` `unequip` `list` | 바로 실행 |
| `save` `new` `edit` | 바로 실행 + 결과 보고 |
| `uninstall` `delete` | **확인 필수** |

### 5.6 왜 플러그인 + 하위 스킬인가

**§3.10의 법칙이 이 선택지를 다시 정의한다.** 슬래시·리스팅·오탐은 하나의 축이므로, 표의 행들이 서로 독립이 아니다. **"자동완성을 갖는다"와 "오탐 표면을 만든다"는 같은 칸이다.**

| | 루트 + 하위 스킬 12개 | 루트 스킬 하나 |
|---|---|---|
| 매 세션 토큰 | **~190 × 13 ≈ 2.5k** | **~190** |
| 자동완성 | `/loadout:` 치면 12개 나열 | `/loadout` 하나 |
| 모델 오탐 표면 | **13개** | **1개** |
| 오탐 방어 | 각 description의 TRIGGER/SKIP (§5.7) | 루트 description 하나 |
| 자기 자신을 끄는 문제 | 있음 | 있음 (동일) |

**하위 스킬 방식 채택**(2026-07-17, 사용자 결정). 근거는 **발견 가능성**이다 — `/loadout:` 하나로 12개 명령이 눈앞에 나열되는 것은 문서를 읽지 않는 사용자에게 결정적이고, §1.1의 "오픈소스 제품처럼"이 겨냥하는 것이 바로 그 사용자다. **대가는 명확하다: 토큰 2.3k와 오탐 표면 12개.** 후자는 §5.7이 description으로 막는다.

**루트 스킬을 없애지 않는다.** 자연어("지금 워크트리 뭐 켜져 있어?")는 슬래시로 못 오고, 12개 중 어느 것인지 판정할 주체가 필요하다(§5.5의 2층).

> **정정(2026-07-17, 3차) — 이 절의 근거가 두 번 뒤집혔다.** 개정2판은 "~715 토큰 / 오탐 14개"라 적었다. 2차 정정은 `disable-model-invocation`이 리스팅에서 빼주므로 **"always-on 비용은 사실상 루트 하나, 오탐 표면 1개"**라 고쳤다 — 그리고 그것이 **하위 스킬 구조를 채택한 유일한 근거**였다(자동완성은 얻고 오탐은 안 얻는다).
>
> **3차 실측에서 그 조합이 존재하지 않음이 드러났다**(§3.10). `disable-model-invocation`을 걸면 슬래시도 죽어 자동완성이 0이 되고, 떼면 오탐 12개가 부활한다. **2차 정정은 "공짜 점심이 있다"고 결론지은 셈이고, 그 결론이 구조 결정을 지탱하고 있었다.** 이제 근거는 "공짜라서"가 아니라 **"값을 치를 만해서"**다 — 훨씬 약하지만 정직하다.
>
> **눈여겨볼 것:** 2차 정정은 실측(§14.1 — 리스팅에서 빠지는 것)에 기반했고 그 실측 자체는 **옳았다.** 틀린 것은 거기서 "그러므로 슬래시는 남는다"로 건너뛴 **추론**이었고, 근거는 바이너리 문자열의 `user-invocable only`라는 표현이었다. **§8.1은 "문서를 믿지 마라"인데, 이번엔 실측을 하고도 그 옆의 문서 표현으로 나머지 절반을 메웠다.** 실측한 절반이 옳았던 것이 나머지 절반의 신뢰도를 올려줬다 — §5.4(다섯 번째 반증)에서 "잘 검증된 문서 안의 미검증 절이 신뢰도에 무임승차한다"고 적은 것과 **같은 일이 한 문단 안에서 일어났다.**

#### `details`로 이걸 재검증하지 마라

`claude plugin details`는 always-on/on-invoke 토큰을 투사해주지만 **두 가지를 틀린다**(§3.9·§3.10 실측).

```
details 가 말하는 것:   apply ~190       루트 SKILL.md (누락, 0)     command 를 Skill 로 셈
실제로 실리는 것:       apply ~190 ✔     루트 SKILL.md description 전문
```

**`preset` 쪽은 이제 맞는다**(`disable-model-invocation`을 뗐으므로 실제로 리스팅에 실린다). **남은 오차는 루트 스킬 누락 하나**다 — `skills: ["./"]`를 인벤토리가 안 센다. 따라서 `details`의 always-on 합계는 **항상 루트 description 하나만큼 과소**다. 토큰 예산이 실제로 중요해지면 **리스팅에 뭐가 실렸는지 직접 보는 것**(`claude -p`로 새 세션에 물어보기 — §3.10)이 유일하게 정확하다.

#### 네 번째 선택지 — `commands/` (미결)

§3.10에서 `commands/*.md`라는 별도 컴포넌트가 드러났다. **같은 슬래시를, 같은 오탐 위험으로, 그러나 다른 호출 경로로 준다.** 하위 12개를 스킬로 둘지 command로 둘지는 **아직 결정되지 않았다**(§14.3).

### 5.7 오탐 차단 — description이 유일한 방어다

스킬 매칭의 성질이 오탐을 위험하게 만든다.

```
"this string is what Claude matches the user's request against"      ← description 이 매칭 대상 (이름 아님)
"Per-skill description character cap ... (default: 1536)"            ← description 예산 1536자
"When a skill matches the user's request, this is a BLOCKING
 REQUIREMENT: invoke the relevant Skill tool BEFORE generating
 any other response"                                                 ← 매칭되면 강제 호출
```

`loadout:save`가 "이거 저장해줘"에, `loadout:add`가 "추가해줘"에 걸릴 수 있다. 오탐 경로는 항상 **① 모델이 listing에서 스킬을 본다 → ② description이 매칭된다 → ③ 강제 호출**이다.

#### 폐기된 해법 — `disable-model-invocation`

이 절의 이전 판은 **모든 하위 스킬에 `disable-model-invocation: true`**를 걸어 경로 ①을 끊는 것을 해법으로 삼았다. 근거는 바이너리 문자열이었다.

```
"is user-invocable only (disable-model-invocation) ... workers cannot invoke it
 via the [Skill] tool due to disable-model-invocation"
```

**`user-invocable only`가 "`/name`은 살아있다"로 읽혔다. 틀렸다** — §3.10의 실측 1번에서 `/loadout:preset`가 **`Unknown command`**로 죽었다. 리스팅에서 빠지면 슬래시 파서도 그 이름을 모른다. **`disable-model-invocation`을 걸면 하위 스킬은 모델도 못 부르고 사용자도 못 부르는, 아무도 열지 않는 마크다운 파일이 된다.**

`skillOverrides` 대안(`user-invocable-only`)도 **못 쓴다.** 정의상으로는 정확히 우리가 원하는 상태를 주지만(`hides it from the model but keeps /name`), **코드가 플러그인 스킬을 하드 배제한다** — `source==="plugin"`이면 오버라이드를 조회조차 하지 않는다. 마켓플레이스 설치본으로 실측 확인했다(§3.12). **설치 시 그 설정을 써주는 스크립트를 두는 안도 같은 이유로 성립하지 않는다** — 막힌 곳이 "누가 쓰느냐"가 아니라 "효과가 없다"이기 때문이다.

#### 현재 해법 — description의 TRIGGER/SKIP

**오탐 표면 13개를 그대로 안고, description으로 막는다.** 예산은 1536자이고(위 문자열), 매칭 대상이 **이름이 아니라 description**이므로(같은 문자열) 이름을 비틀 필요는 없다 — `save`·`add`·`new` 그대로 간다(§17.3).

패턴은 `claude-api` 스킬을 참조한다 — **`SKIP overrides all triggers`**. 실제 `skills/apply/SKILL.md`가 이 형태다.

```
TRIGGER only when the user names a loadout to put on this worktree
  ("preset backend", "switch this worktree to frontend").
SKIP — this overrides every trigger — when "apply" means anything else:
  applying a patch, a migration, a config, a style, a fix, a suggestion,
  or a change to the user's own code.
This skill only changes which plugins are enabled in one worktree; it never edits code.
```

**세 부분이 다 필요하다.** TRIGGER는 좁은 예시를, SKIP은 **넓은 반례**를, 마지막 줄은 **범위 선언**(이 스킬이 무엇을 안 하는지)을 준다. 오탐이 위험한 이유가 강제 호출이므로, **반례가 예시보다 중요하다.**

**이 방어는 검증 가능하다.** `claude plugin eval`이 정확히 이 일을 한다 — "이거 저장해줘"에 `loadout:save`가 안 걸리는지는 모델을 태워야만 잡히고 `tests/`로는 못 잡는다(§5.4.2). **description 방어가 유일한 방어가 된 이상 eval은 선택이 아니라 필수다.**

#### 루트가 하위를 못 부른다는 제약이 사라졌다

이전 판은 `disable-model-invocation` 때문에 **"루트가 하위를 호출하는 라우팅이 성립하지 않는다"**고 적었다(결정 16). 이제 하위도 리스팅에 있으므로 **모델이 부를 수 있다.** 그러나 **여전히 부르지 않는다** — 라우팅은 두 번의 모델 왕복(루트 로드 → 하위 로드)을 추가하는데, 루트가 이미 `bin/loadout <intent>`를 직접 부를 수 있어 얻는 게 없다.

```
/loadout:preset backend    → 하위 스킬 로드 → bin/loadout preset backend
/loadout 백엔드로 바꿔줘   → 루트 스킬 로드 → bin/loadout preset backend
```

**즉 결론(라우팅 없음)은 같고 근거가 바뀌었다.** 전에는 "구조적으로 불가능해서"였고 지금은 "가능하지만 이득이 없어서"다. §8.5의 취지대로 구분해 적어둔다 — 6개월 뒤 "왜 라우팅 안 했지?"에 대한 답이 달라진다.

**루트 스킬에는 `disable-model-invocation`을 걸지 않는다.** 그래야 "지금 워크트리 뭐 켜져 있어?" 같은 자연어에 모델이 응답할 수 있다. **이제는 하위에도 안 건다** — 걸면 슬래시가 죽기 때문이다.

---

## 6. 엔드투엔드 여정

### 6.1 최초 1회 (평생)

1. 플러그인 설치. **유저 스코프에선 전부 끈다.** (사용자 환경은 이미 7개 전부 `false` — 완료된 상태)
2. `presets.json` 작성.
3. 저장소별 준비: **없음.** `/loadout`이 자동 처리한다.

```json
{
  "_resident": ["superpowers@claude-plugins-official"],
  "_ignore": [],
  "frontend":  { "plugins": ["1","2","3"],  "mode": "exclusive", "onConflict": "team" },
  "marketing": { "plugins": ["1","4","5"],  "mode": "exclusive", "onConflict": "team" },
  "backend":   { "plugins": ["3","6","7"],  "mode": "exclusive", "onConflict": "team" },
  "strategy":  { "plugins": ["4","8","9"],  "mode": "exclusive", "onConflict": "team" },
  "bugfix":    { "plugins": ["2","7","10"], "mode": "exclusive", "onConflict": "team" }
}
```

### 6.2 새 워크트리가 생김

세션 생성 시 **워크트리 체크박스를 켜면** 만들어진다(자동이 아니다 — §2.4). 이 시점의 워크트리는 **프리셋이 없다.** 팀 설정만 적용된 상태로 태어난다 — 안전한 기본값이다. (실측: 새 워크트리는 항상 비트 `H`, `_loadout` 없음. 물려받을 것 자체가 없다.)

**워크트리를 안 만들고 그 폴더에서 바로 작업해도 로드아웃은 동작한다.** `project` 스코프는 디렉터리별이므로 그 폴더에 걸린다. 다만 그러면 §8.4 D2("메인에는 프리셋을 걸지 않는다")와 충돌하므로, 팀이 `.claude/settings.json`을 쓰는 저장소에서는 워크트리를 만들어 작업하는 편이 안전하다.

### 6.3 `/loadout backend`

```
1. 여기가 메인 워크트리인가?
     맞으면 → 거부. "메인은 팀 동기화 창구입니다."
2. 저장소 루트 settings.local.json 에 enabledPlugins 가 있나?
     있으면 → 경고. 그게 모든 워크트리를 이긴다(§4.6).
3. .claude/settings.json 이 tracked 인가?
     예     → git update-index --skip-worktree .claude/settings.json
     아니오 → .git/info/exclude 에 '.claude/settings.json' 추가
4. 기준선으로 리셋 (이전 로드아웃 청소)
     tracked   → git checkout .claude/settings.json
     untracked → 파일 삭제
5. 팀 원본 조회: git show HEAD:.claude/settings.json
     → 팀이 true 로 켠 목록, false 로 막은 목록 확보
6. 모드에 따라 적용 (§8.5)
7. _loadout 메타데이터 기록
8. 자기 자신이 꺼졌는지 사후 검증 (§10)
9. 보고 — MCP 보유 플러그인이 포함되면 재시작 안내
```

**로드아웃을 바꿔 달 때도 같은 명령이다.** 4번의 기준선 리셋이 누적을 막는다.

### 6.4 작업

SessionStart 훅이 첫 줄에 상태를 띄운다(§9).

### 6.5 커밋과 병합

평소대로 한다. `git add -A`를 해도 로드아웃은 안 담기고, 메인에 병합해도 메인은 오염되지 않는다.

### 6.6 정리

- **워크트리 삭제** → 로드아웃도 같이 소멸. `git worktree remove`가 막히지 않는다.
- **워크트리 재사용** (메인에서 새 브랜치 따와 이어 작업) → 로드아웃 유지. 다시 칠 필요 없다.

**치우는 코드가 없다.** 개정판 §10의 `/loadout remove`는 불필요하다.

---

## 7. 명령 세트

**액션은 13개다**(2026-07-17 4차 개정: 12개 → 13개). **각 액션의 정확한 인자·거부 코드·출력 형식은 [ENGINE.md](ENGINE.md)가 명세한다**(결정 39 — 이 절은 "무엇을", 계약은 "정확히 어떤 입출력으로"). `install`/`uninstall`이 신설되고, `add`/`drop`이 `attach`/`detach`로 개명되고, `adopt`이 폐기됐다. 근거는 §7.4.

| 구분 | 명령 | 하는 일 |
|---|---|---|
| **가져오기** | `loadout:install <github|plugin@mp> <층위>` | **★ 신설.** 설치 + 층위 배치(native/resident/guest). **층위 미지정 시 반드시 묻는다.** 멱등 — **재실행(id + 층위) = 층위 변경**(결정 38) |
| | `loadout:uninstall <plugin@mp>` | **★ 신설.** 제거 + 프리셋 정의에서 참조 정리. **인자는 플러그인 ID다**(GitHub 링크가 아니다 — 지울 때는 이미 설치된 것을 이름으로 지목한다). **확인 필수** |
| **적용** | `loadout:preset <이름>` | 프리셋 적용. 리셋 후 적용이라 전환도 동일 |
| | `loadout:sync` | 팀 변경 받기 (skip-worktree가 pull을 막았을 때) |
| | `loadout:status` | 이 워크트리가 뭘 켜고 있나 (출처별) |
| | `loadout:doctor [--fix]` | 오타·유저 오염·저장소 local 오염·좀비 점검. `--fix`가 표류 수습 |
| **임시 조정** | `loadout:equip <plugin@mp>` | **★ 재개명**(`add` →4차 `attach` →5차 `equip`). 이 워크트리에만 장착 = walk-in 생성. `_loadout.walk_in`에 기록 |
| | `loadout:unequip <plugin@mp>` | **★ 재개명.** 장착 해제 |
| | `loadout:save <새이름>` | 현재 상태를 새 프리셋으로 (출처 분해) |
| **정의** | `loadout:list` | 프리셋 목록 |
| | `loadout:new <이름> [--from=]` | 새 프리셋 (복사 가능) |
| | `loadout:edit <이름>` | 편집 |
| | `loadout:delete <이름>` | 삭제 (**확인 필수**) |
| ~~**편입**~~ | ~~`loadout:adopt`~~ | **폐기**(§7.4). `install`이 돌아오면서 대체품이 원본을 밀어낼 수 없게 됐다 |

**`install`과 `equip`은 층이 다르다 — 여기가 이전 판에서 가장 많이 혼동된 지점이다.**

```
install   플러그인을 이 컴퓨터에 가져온다 (+ 층위 배치)          ← 기계 층위. 1회
equip     이미 설치된 것을 이 워크트리에만 임시로 켠다          ← 프리셋 '밖'(walk-in). 워크트리별
preset    프리셋을 이 워크트리에 통째로 건다                     ← 프리셋 '안'
```

`add`/`drop`(→4차 `attach`/`detach`)이 `install`과 헷갈렸다(사용자 지적 두 번). **`equip`/`unequip`은 loadout의 정본 동사다** — 게임에서 아이템을 로드아웃에 넣는 행위가 장착이고, 네임스페이스(`/loadout:equip`)가 목적어를 주며, "가진 것만 장착할 수 있다"는 `install`과의 선후가 어휘에 박혀 있다(§17.4).

### 7.1 `sync` — 유일한 정기 유지보수

```
1. 지금 settings.json 에서 _loadout 읽기   ← 먼저! {preset, walk_in}
2. 비트 끄고 → git checkout → git merge main
3. _loadout 정보로 재적용: 프리셋(booked) + walk-in
4. _loadout 다시 쓰기
5. 비트 켜기
```

2번에서 **로드아웃을 그냥 버리는 게 핵심**이다. 로드아웃은 `presets.json`에서 재생성되는 파생 데이터이므로 지킬 필요가 없다.

### 7.2 `save` — 출처 5갈래 분해

**다섯 위상(§1.2.1)이 곧 분해의 다섯 갈래다.** 현재 켜진 것을 위상별로 갈라, `booked`+`walk-in`만 새 프리셋으로 저장한다(나머지는 이미 다른 데서 관리되므로 중복).

실측 예시 (`team`=5번, `native`=8번, `resident`=2번, 프리셋 backend=3·6·7, `walk-in`=1번):

```
현재 켜진 것 : 5, 8, 3, 6, 7, 2, 1번

  team     : 5번   ← git show HEAD:            (팀 것. 내 프리셋 아님)
  native   : 8번   ← presets.json 의 _native   (어디든 켜짐. 중복)
  resident : 2번   ← presets.json 의 _resident (워크트리마다 켜짐. 중복)
  booked   : 3,6,7 ← presets.json + _loadout.preset
  walk-in  : 1번   ← _loadout.walk_in
  출처 불명 : 없음

→ save 가 저장할 것: plugins = [3, 6, 7, 1]   (booked + walk-in 만)
   team 5번 제외 ✔      native 8번 제외 ✔      resident 2번 제외 ✔
```

**출처 불명**이 안전망이다. 사용자가 `equip`을 안 쓰고 터미널에서 직접 켰거나 파일을 손으로 고쳤다면 여기 잡히며, 반드시 물어봐야 한다.

저장 후 `_loadout`을 `{preset: "backend-plus", walk_in: []}`로 갱신한다. `enabledPlugins`는 한 글자도 안 바뀌므로 **부작용이 없다.** 라벨만 바뀐다.

### 7.3 `walk-in`이 버려지는 시점

| 명령 | `walk-in` | 이유 |
|---|---|---|
| `sync` | **유지** | 팀 변경을 받는 것뿐 |
| `preset <같은 프리셋>` | **버림 + 경고** | 프리셋을 명시적으로 다시 거는 행위 |
| `preset <다른 프리셋>` | **버림** | 업무가 바뀜 |

`--keep-walkins`로 유지 가능. (`native`·`resident`는 위상이 달라 프리셋 전환에 영향받지 않는다 — 그것이 `walk-in`과의 차이다.)

### 7.4 `install`이 돌아오고 `adopt`이 폐기된 이유 (2026-07-17 4차)

**결정 13("설치는 네이티브 UI에 맡기고 사후 편입한다")을 뒤집는다.**

#### 이전 판의 논거와 그 비약

> **이전 판 §7.4 원문:** 실제 설치 경로는 둘뿐이고, **데스크톱 UI가 압도적으로 편하다.** 그런데 **UI로 설치하면 유저 스코프에 켜진다**(install = enable, 기본 scope = user). 즉 플러그인 하나 설치하면 워크트리 14개 전부에 나타난다.
> `/loadout install`로 이걸 막으려는 시도는 **이길 수 없는 싸움**이다. 사용자가 UI를 쓸 자유를 뺏을 수 없다. 그래서 방향을 뒤집어 **사후 편입**한다.

**전제는 옳았다.** "install = enable, 기본 scope = user"는 §3.13에서 실측으로 확인됐다 — 문서가 이미 알고 있었고 맞았다.

**결론이 비약이었다.** "`install`이 UI를 대체하지 못한다"에서 **"그러니 `install`을 만들지 마라"**로 건너뛰었다. 두 명제는 다르다.

- UI를 못 이긴다 → 맞다. 사용자의 UI 사용을 막을 수 없다.
- 그러므로 `install`이 쓸모없다 → **틀리다.** 둘은 배타적이지 않다. `install`은 UI를 **금지하는 게 아니라 더 나은 길을 하나 놓는 것**이다.

**그리고 `loadout install`은 바닐라 `install`과 결이 같지만 디테일이 다르다**(사용자 지적):

```
바닐라 install        →  설치 + 유저 스코프 ON    ← 결정 6 baseline 파괴
loadout install       →  설치 + 유저 스코프 OFF   ← 프리셋 '후보'로 만듦
```

**즉 UI는 이 설계가 요구하는 상태를 만들 수 없다.** "UI가 더 편하다"는 근거는 **UI가 옳은 일을 할 때만** 성립하는데, 실측상 UI는 매번 baseline을 깬다. 편한 게 아니라 **틀린 것**이다. 논거가 뒤집혔다.

#### `install`의 명세

**GitHub 링크를 받는 것이 기본 경로다**(사용자: "99%는 깃헙 링크가 온다"). `marketplace add`가 URL·경로·GitHub repo를 직접 받는다(§3.13).

```
loadout:install <github-링크 | plugin@mp> <native|resident|guest>
  0. 층위 인자가 없으면 → 엔진이 거부. 스킬/커맨드가 사용자에게 묻고 재실행 (결정 38)
  1. 인벤토리에 이미 있나?          → 있으면 설치 건너뛰고 3번(층위 배치)만 = ★ 층위 변경
  2. 없으면 marketplace add <링크>  → install --scope user
  3. ★ 층위 배치 (설치가 유저 스코프를 켜버렸으므로 — §3.13 ③):
       guest    → disable --scope user                       (프리셋 후보)
       resident → disable --scope user + _resident 등재
       native   → 유저 스코프 유지 + _native 등재             (유저 스코프 쓰기 허용 경로 — 결정 25)
  4. 프로젝트 스코프에 바닐라 설치가 남긴 true 가 있으면 정리 → _loadout.walk_in 으로 편입
  5. 층위대로 산다 — guest 는 프리셋·walk-in 후보, resident/native 는 즉시 발효
```

**멱등하다.** 이미 설치돼 있으면 스코프 정리만 한다. **중복 설치는 무해함이 실측됐다**(§3.13 — 레코드가 배열에 쌓이고 `installPath`는 공유). 그래서 4번이 안전하다.

> **사용자가 제기한 시나리오와 그 해소:** "이 워크트리에서만 쓰려고 GitHub 플러그인을 바닐라로 프로젝트 레벨 설치했는데, 좋아서 프리셋에 넣고 싶다. 이미 프로젝트 레벨로 설치했으니 안 되지 않나? 다시 설치하면 2번 설치라 오류 나지 않나?"
>
> **둘 다 아니다**(§3.13 실측). ① 설치 스코프는 활성화 가능 범위를 제한하지 않으므로 **프로젝트 레벨로 설치한 것도 이미 프리셋에 쓸 수 있다.** ② 중복 설치는 오류가 아니다. **남는 문제는 하나뿐** — 바닐라 프로젝트 설치가 `.claude/settings.json`에 남긴 `true`가 loadout의 파일을 침범한다는 것이고, `install`의 4번이 그것을 정리한다.

#### `adopt`이 폐기된 이유

**`adopt`은 `install`의 대체품으로 태어났다** — 이전 판 §7.4의 제목이 그대로 *"왜 `install`/`market`을 대체하나"*였다. **원본이 돌아오면 대체품은 자리가 없다.** 하던 일이 전부 이미 주인이 있다:

| `adopt`이 하던 일 | 누가 대신하나 |
|---|---|
| 표류한 플러그인 **발견** | **`doctor`.** 이미 "유저 스코프 오염"을 잡는다 — 이전 판 §7.4 스스로 *"좀비 ID는 `doctor`와 훅이 잡는다"*고 인정했다 |
| 유저 스코프 **끄기** | **`install`.** 멱등하므로 이미 설치된 것엔 스코프 정리만 한다 |
| 프리셋 **편입** | **`save`/`edit`.** 원래 그 둘의 일이다 |
| `_ignore` 기록 | **`_resident`가 흡수.** 결과가 같다(둘 다 "모든 워크트리에서 켜짐")는데, `_resident`는 loadout이 관리하므로 `doctor`가 경고하지 않는다. `_ignore`는 관리 밖이라 매 진단에 다시 걸린다 — **관리 밖에 두는 것보다 관리 안에서 "항상 켬"이 언제나 낫다** |

**일괄 처리는 `doctor --fix`가 한다.** 새 동사가 아니라 플래그이고, `doctor` 출력에서 바로 보이므로 발견 가능성이 오히려 낫다.

> **네이밍이 실패했다는 신호도 있었다.** 저작자가 두 번 설명했는데도 사용자가 두 번 다 "무슨 역할인지 모르겠다"고 했다. §17이 네이밍 원칙으로 "의미가 정확할 것"을 걸었으니 이건 실패다. **다만 진짜 문제는 이름이 아니라 그 액션이 존재할 이유가 사라진 것이었다** — 이름이 안 통한 것은 증상이었다. **이름이 계속 설명되지 않으면 그 개념을 의심하라.**

`uninstall`도 함께 되살린다. 이전 판은 "UI로 지우면 좀비 ID가 남고 그건 `doctor`가 잡는다"며 뺐는데, **`doctor`가 잡는 것과 애초에 안 생기게 하는 것은 다르다.** `loadout:uninstall`은 제거하면서 `presets.json`의 참조까지 정리한다.

---

## 8. 엣지케이스 전수

**분류 원칙: git이 막아주는 실패(시끄러운 실패)는 안전하고, 아무도 안 막는 실패(조용한 실패)가 위험하다.**

### 8.1 조용한 실패 — 방어 장치가 필요

| # | 상황 | 무슨 일이 | 해소 |
|---|---|---|---|
| **A1** | 팀이 `.claude/settings.json`을 **처음 도입**하는 순간 | ignored 파일은 git 눈에 "없는 것"이라 **경고 없이 덮임** → 로드아웃 증발 | **SessionStart 훅**이 다음 세션에 `_loadout` 부재로 감지. 일생에 한 번뿐이고, 이후 tracked라 skip 모드로 넘어가 git이 지켜준다 |
| **A2** | `presets.json`에 오타 | CLI가 **검증을 안 함** — 없는 플러그인도 `true`로 씀 → 조용히 안 켜짐 | **훅 + `doctor`**가 `installed_plugins.json`과 대조 |
| **A3** | UI로 플러그인 설치 | 유저 스코프에 켜짐 → 워크트리 14개 전부에 나타남 | **훅 + `doctor --fix`** (`adopt`은 폐기 — §7.4). `loadout:install`을 쓰면 애초에 안 생긴다 |
| **A4** | UI로 플러그인 삭제 | `presets.json`에 좀비 ID → A2와 동일 | **훅 + `doctor`** |

### 8.2 시끄러운 실패 — git이 막아줌. 복구 절차만 필요

| # | 상황 | 결과 | 해소 |
|---|---|---|---|
| B1 | 팀이 `settings.json` 수정 → merge | `error: Your local changes would be overwritten` | `loadout:sync` |
| B2 | 팀이 `settings.json` 삭제 → merge | 같은 에러 | `loadout:sync` |
| B3 | `settings.json`이 다른 브랜치로 checkout | 같은 에러 | `loadout:sync` 후 전환 |
| B4 | `settings.json`이 **같은** 브랜치로 checkout | **통과, 로드아웃 유지** | 아무것도 필요 없음 (대부분의 경우가 여기) |

### 8.3 구조적으로 막히는 것

| 상황 | 왜 안 일어나나 |
|---|---|
| 로드아웃이 커밋에 딸려감 | tracked면 `skip-worktree`, untracked면 `exclude`. **두 칸을 모두 덮었으므로 구멍이 없다** |
| 병합으로 메인 오염 | 커밋에 못 들어가므로 병합에 낄 수 없다 |
| 워크트리 삭제가 막힘 | ignored/skip 파일은 `worktree remove`를 막지 않는다 |
| 새 워크트리가 남의 로드아웃을 물려받음 | 항상 비트 `H`, `_loadout` 없이 태어난다 |

### 8.4 사용자 실수

| # | 상황 | 해소 |
|---|---|---|
| D1 | 프리셋 전환 시 누적 (`enable`만 반복하면 6개가 켜짐) | **기준선 리셋** (§4.4) |
| D2 | 메인 워크트리에서 `preset` 실행 | 스킬이 **거부**. 메인이 오염되면 `git pull`부터 막혀 팀 동기화가 통째로 멈춘다 |
| D3 | 저장소 루트 `settings.local.json`에 `enabledPlugins` | `doctor`·훅이 점검. 모든 워크트리를 무력화하는 최우선 문제 |

### 8.5 충돌 정책

충돌은 **`enabledPlugins` 안에서만** 발생한다. `permissions`·`env`·`hooks`는 로드아웃이 손대지 않으므로 충돌이 성립하지 않는다. **"팀 세팅 전부 끄기"는 `enabledPlugins` 한정이다.**

**E1. 팀이 켜라는데 내 로드아웃엔 없음**

```
mode=merge     → 3, 5, 6, 7    (팀 5번 살아남음)
mode=exclusive → 3, 6, 7       (팀 5번 꺼짐)
```

**기본값 `exclusive`.** 로드아웃의 존재 이유가 "필요한 것만 켜기"인데 `merge`면 목적이 흐려진다. 다만 팀이 켠 데는 이유가 있을 수 있으니 **무엇을 껐는지 반드시 보고**한다.

**E2. 팀이 `false`로 막았는데 내 로드아웃엔 있음**

```
onConflict=preset → 팀의 false 를 덮어씀
onConflict=team   → 건너뛰고 "7번은 팀이 막아서 제외" 보고
```

**기본값 `team`.** 팀이 막은 데는 보안·호환성 이유가 있을 텐데 개인 로드아웃이 **조용히** 뒤집으면 위험하다. 필요하면 명시적으로 뒤집는다.

**E3. 팀이 새 플러그인을 추가했는데 내 워크트리가 못 받음** — `skip-worktree` 중이라 안 온다. `sync` 해야 반영된다. **의도된 동작이다.**

### 8.6 라이프사이클

| 상황 | 해소 |
|---|---|
| 플러그인 추가 | UI로 설치 → 훅이 감지 → `adopt` |
| 마켓플레이스 추가 | 유저 스코프, 워크트리 무관. UI로 |
| 플러그인/마켓플레이스 삭제 | 훅·`doctor`가 좀비 감지. 좀비는 그 워크트리에서 `preset` 재실행 시 **기준선 리셋으로 자동 소멸** |
| 유저 레벨에 항상 켜고 싶은 것 | **유저 스코프로 켜지 말고** `presets.json`의 `_resident`에. 불변식("유저는 항상 OFF")이 안 깨진다 |
| 로드아웃 추가/삭제/복사 | `new [--from=]`, `delete` |
| 현재 워크트리에만 임시 추가 | `add` / `drop` |
| 그 상태를 로드아웃으로 | `save` |

---

## 9. 자동 감지 — SessionStart 훅

**감지를 사람에게 맡기면 설계가 아니다.** `doctor`와 `adopt`는 습관적으로 칠 명령이 아니라, 훅이 문제를 발견해서 이름을 대줄 때만 치는 것이다.

### 9.1 읽는 것 — 파일 4개, CLI 호출 없음 (0.016초)

```
~/.claude/plugins/installed_plugins.json   → 실제 설치 목록
~/.claude/settings.json                    → 유저 스코프 enabledPlugins
~/.claude/loadout/presets.json            → 정의 + _resident + _native
<cwd>/.claude/settings.json                → 이 워크트리의 _loadout
```

`claude plugin list`(0.18초) 대신 같은 파일을 직접 읽는다. 훅 입력의 `cwd`/`git_worktree`로 위치를 안다.

### 9.2 판정 다섯

| # | 감지 | 비교 대상 |
|---|---|---|
| 1 | 로드아웃 증발 | 워크트리인데 `_loadout` 없음 |
| 2 | UI 설치 오염 | 유저 `settings.json`에 `true` (loadout 자신·`_native` 등재분 제외) |
| 3 | 좀비 ID | `presets.json`의 ID ∉ `installed_plugins.json` |
| 4 | 메인 오염 | 메인인데 `_loadout` 있음 |
| 5 | 저장소 local 오염 | `<repo>/.claude/settings.local.json`에 `enabledPlugins` |

### 9.3 출력 — 정상이면 한 줄

```
정상:
  loadout: backend (3, 6, 7번)

문제 시에만:
  loadout: backend (3, 6, 7번)
  ⚠ 관리되지 않는 플러그인 2개가 유저 스코프에 켜져 있습니다 → loadout:adopt
```

`_ignore`가 피로를 막는다. "안 넣을래"라고 결정한 항목이 영원히 잔소리하지 않는다.

### 9.4 훅은 플러그인 안에 둔다

**유저 `settings.json`에 등록하지 않는다.** 이유는 가정이 아니라 목격이다 — 이 설계를 하던 환경의 유저 스코프에 **어느 한 프로젝트의 스크립트를 가리키는 훅 4개**(`SessionStart`/`UserPromptSubmit`/`Stop`/`SessionEnd`)가 등록되어 있었는데, **그 스크립트는 이미 사라진 뒤였다.** 결과적으로 그 프로젝트와 무관한 모든 프로젝트에서, 매 프롬프트마다 훅 4개가 조용히 실패하고 있었다. 아무도 눈치채지 못했다.

**유저 설정에 박힌 훅은 대상이 사라져도 혼자 살아남는다.** 등록과 생명주기가 분리되어 있기 때문이다.

훅은 플러그인과 생사를 같이해야 한다. 그리고 훅의 모델 컨텍스트 비용은 **0**이다.

---

## 10. 자기 자신을 끄는 문제

`loadout`은 어디서든 떠야 하므로 항상 켜져 있어야 한다. **유저 스코프에 켜져 있어야 한다**(§4.6.1 규칙 A — 합집합으로 모든 워크트리에 샌다. 이것이 부트스트랩의 유일한 길이다). 개발판 `skills-dir` 플러그인은 기본으로 켜지지만(실측), 배포판은 유저 스코프 enable 이 명시적으로 필요하다. 그러나 `exclusive`가 "프리셋에 없는 건 다 끈다"를 곧이곧대로 실행하면 **자기를 끈다.** 그러면 스킬이 사라져 자가 복구가 불가능하고, **훅도 플러그인 안에 있으니 같이 죽어서 알림조차 없다.** 조용히 사라진다.

**위험이 실증됐다.** `skills-dir` 플러그인도 `project` 스코프에서 정상적으로 꺼진다:

```
$ claude plugin disable linktest@skills-dir --scope project
✔ Successfully disabled plugin: linktest
  → { "enabledPlugins": { "linktest@skills-dir": false } }
  → linktest enabled = False
```

즉 "끌 수 있다"는 가정이 아니라 **확인된 사실**이다. 그리고 이 문제는 스킬 하나로 만들어도 동일하다 — `~/.claude/skills/loadout/`도 결국 `loadout@skills-dir`이라는 플러그인이다.

### 4층 방어

**1층 — 구조적 (핵심).** `exclusive`의 대상을 좁힌다.

```
지금 정의:  "프리셋에 없는 건 전부 끈다"
수정 정의:  "팀이 enabledPlugins 에 켜둔 것 중, 프리셋에 없는 걸 끈다"
```

끄는 대상 = `git show HEAD:` 에서 `true`인 것 − 로드아웃 − `_resident`. **loadout은 유저 스코프에 있지 팀 파일에 없으므로 사정권 밖이다.** 예외 처리 없이 안전해진다.

그리고 이 정의가 원래 더 정확하다. 역할이 갈린다: **`exclusive`는 팀이 켠 것을, `adopt`는 유저 스코프를 관리한다.**

**2층 — 명시적 제외.** 자기 ID를 계산해 모든 disable 대상에서 뺀다.

```bash
SELF_NAME=$(jq -r .name "$CLAUDE_PLUGIN_ROOT/.claude-plugin/plugin.json")
# installed_plugins.json 에서 <SELF_NAME>@* 를 찾아 실제 ID 확정
```

이름을 하드코딩하지 않고 자기 파일에서 읽으므로, 나중에 GitHub 마켓플레이스로 배포해 ID가 바뀌어도 자기를 찾는다. `_resident`에 넣는 것으로는 부족하다 — 그건 사용자가 편집하다 지울 수 있는 **데이터**이고, 이건 코드에 박힌 **불변식**이어야 한다.

**3층 — 사후 검증.** 파일 쓰기 직전에 `enabledPlugins[SELF_ID] is False`면 롤백 + 에러.

**4층 — 복구 경로.** README와 에러 메시지에 명시.

```bash
claude plugin enable loadout@skills-dir --scope project
# 또는 그 워크트리의 .claude/settings.json 에서 해당 줄 삭제
```

### 10.1 자기참조점 넷 — "안 끄기"만이 아니다 (2026-07-17 5차)

loadout이 "켜진 플러그인"이면서 "그걸 관리하는 도구"라, 엔진이 **자기를 알아보고 예외 처리해야 하는 지점이 넷**이다. 4층 방어는 그중 첫째(안 끄기)만 다뤘다. 실측(§4.6.1)이 나머지 셋을 드러냈다.

| 지점 | 자기를 특별 취급 안 하면 | 처리 |
|---|---|---|
| **`preset` (기준선 리셋)** | 팀 원본에 `loadout:false`가 있으면 그대로 써서 자기를 끔 (규칙 B) | 자기 id는 절대 false로 안 씀. 팀 원본이 false여도 덮어씀 (4층 방어) |
| **`save`** | 켜진 걸 프리셋으로 분해할 때 loadout도 켜져 있어 **모든 프리셋에 멤버로 박힘** | 분해에서 자기 제외. loadout은 프리셋 멤버가 아니라 인프라 |
| **`doctor`** | "유저 스코프 켜짐 = 이상"에 자기가 걸려 **매번 자기를 경고** | 자기를 화이트리스트. loadout만은 유저 스코프 켜짐이 정상 |
| **`status`** | loadout을 프리셋 플러그인처럼 나열 | "loadout (이 도구)"로 구분 표시 |

**넷 다 2층 방어의 자기-id(`${CLAUDE_PLUGIN_ROOT}`에서 런타임에 읽음)로 해결된다.** id가 개발판(`@skills-dir`)·배포판(`@terryhong97`)에서 다르므로 하드코딩 금지.

### 10.2 다른 유저-스코프-켜짐 플러그인 — 세 갈래 (2026-07-17 5차)

`loadout` 아닌 무언가가 유저 스코프에 켜져 있으면(대개 UI 바닐라 설치의 흔적 — §3.13) **규칙 A로 모든 워크트리에 새어 프리셋 격리를 깬다.** 단, **이게 무조건 이상은 아니다** — 사용자가 `native`(어디든 무조건, loadout처럼)로 **일부러** 그렇게 뒀을 수도 있다. 그래서 doctor는 **기록됐는지**로 판단한다: `_native` 목록에 있으면 정상, 없으면 표류다.

**`doctor`가 잡고 세 갈래로 묻는다.** 이것이 §7.4에서 `adopt`이 하던 일을 흡수한 그 경로다.

```
doctor
→ "유저 스코프에 관리되지 않는 플러그인 1개: superpowers.
   모든 워크트리에 켜져서 프리셋 격리를 깹니다. 어떻게 할까요?
   [1] native 로 유지 (loadout처럼 진짜 어디서나. _native 에 기록해서 관리)
   [2] resident 로 (loadout을 쓴 워크트리마다 켜되, 필요하면 뺄 수 있게)
   [3] 그냥 끔 (booked/walk-in 으로만, 즉 프리셋으로만 관리)"
```

**핵심은 `native`와 "표류"가 같은 상태(유저 스코프 켜짐)라는 것이다** — 차이는 **`_native`에 기록됐는가** 하나다. 기록하면 doctor가 "일부러 그런 거구나" 하고 조용해지고, `status`가 당당히 `native`로 표시한다. 안 하면 매 진단에 표류로 재경고한다.

| 선택 | 유저 스코프 | 기록 | 결과 |
|---|---|---|---|
| **[1] native** | 켜둠 | `_native` 목록에 추가 | 어디든 즉시 켜짐. loadout이 자기한테 하는 그대로 |
| **[2] resident** | **끔** | `_resident` 목록에 추가 | loadout이 워크트리마다 켬. 특정 워크트리에서 뺄 수 있음 |
| **[3] 끔** | **끔** | 없음 | 평범한 설치 플러그인. 프리셋(booked)이나 walk-in 으로만 |

**`native`와 `resident`의 차이가 여기서 드러난다**(§1.2.1): native는 마스터 스위치라 **갓 만든 워크트리·메인·비-git 폴더에도 즉시** 켜지고, resident는 loadout이 손댄 워크트리에만 켜진다. 진짜 인프라(보안 스캐너 등)는 native, "내 작업엔 늘"은 resident.

**강제로 안 끄고 묻는 이유:** 사용자가 의도적으로 뒀을 수 있다. 말없이 끄면 사용자 선택을 침범한다. 그래서 doctor는 **경고 + 결과 설명 + 세 선택지**만 준다. 거절하면 그대로 두되 `status`가 **"native 후보 (유저 스코프, 미기록)"로 표시**해 미스터리가 안 되게 한다. (`_ignore`를 부활시키지 않는 이유는 결정 5와 같다 — 관리 밖에 두는 것보다 관리 안(`_native`/`_resident`)에서 "항상 켬"이 낫다.)

---

## 11. 보안과 신뢰

- 신뢰한 소스의 플러그인만 사용한다. Anthropic은 서드파티 플러그인 내용을 검증하지 않는다.
- 로드아웃은 셸을 실행하는 훅, 외부 프로그램을 여는 MCP, 광범위한 도구 권한을 포함할 수 있다. 적용 전 무엇이 추가되는지 보여준다.
- **팀의 `permissions.deny`를 로드아웃이 건드리지 않는다.** 로드아웃은 `enabledPlugins`만 다룬다(§8.5).
- 자격증명을 `presets.json`에 저장하지 않는다.

---

## 12. 논리적 격리의 범위

이 설계가 주는 것은 **논리적 격리**다.

- **격리되는 것:** 워크트리별 활성 플러그인 목록, 워크트리별 훅·스킬 가시성, 프로젝트 경로별 MCP 구성(`~/.claude.json`의 `projects`가 절대경로 키라 워크트리가 별도 항목으로 잡힌다 — 실측 확인)
- **공유되는 것:** `~/.claude/plugins/cache`의 플러그인 패키지, 플러그인 지속 데이터, OAuth 토큰, 유저 범위 설정, 시스템 Node/Python/CLI

컨테이너 수준 격리가 필요하면 별도 홈·컨테이너·VM이 필요하다. 목표가 "각 세션에 필요한 확장만 활성화"라면 이 설계로 충분하다.

---

## 13. 확정된 결정 목록

1. 워크트리 생성과 프리셋 적용을 합치지 않는다. 사용자가 명시적으로 한 번 적용한다.
2. **`project` 스코프를 쓴다.** `local`은 저장소 전역이라 쓸 수 없다.
3. **커밋하지 않는다.** tracked면 `skip-worktree`, untracked면 `.git/info/exclude`.
4. **팀 원본이 기준선이다.** 별도 상태 파일을 두지 않는다.
5. **`_loadout` 메타데이터**를 `settings.json`에 둔다(Claude Code가 무시, CLI가 보존). **`_ignore`는 두지 않는다**(2026-07-17 4차) — `_resident`와 결과가 같은데(둘 다 모든 워크트리에서 켜짐) `_resident`는 loadout이 관리하므로 `doctor`가 경고하지 않는다. **관리 밖에 두는 것보다 관리 안에서 "항상 켬"이 낫다**(§7.4).
6. **유저 스코프는 `loadout` 자신을 제외하고 항상 OFF.** loadout은 부트스트랩을 위해 유저 스코프 켜짐이어야 하는 유일한 예외다(§4.6.1 규칙 A — 실측). 다른 것을 항상 켜고 싶으면 `_resident`로 — 유저 스코프 true 로 두면 격리가 깨진다(§10.2).
7. **메인 워크트리에는 프리셋을 걸지 않는다.** 메인은 팀 동기화 창구다.
8. 기본 모드 `exclusive`, 기본 충돌 정책 `team`.
9. **저장소는 하나.** clone을 늘리지 않는다.
10. 프리셋 정의와 스킬은 **유저 스코프**에 둔다.
11. **플러그인 + 하위 스킬** 구조. `loadout:` 네임스페이스.
12. 훅은 **플러그인 안**에 둔다.
13. **~~설치·삭제는 네이티브 UI에 맡기고 사후 편입(`adopt`)한다~~ → 2026-07-17 4차 폐기.** `install`/`uninstall`을 되살리고 `adopt`을 버린다(§7.4). 전제(`install` = enable, 기본 scope = user)는 실측으로 **옳았으나**(§3.13), 거기서 "그러니 `install`을 만들지 마라"로 간 것이 **비약이었다** — UI를 못 이기는 것과 `install`이 쓸모없는 것은 다른 명제다. `loadout install`은 **설치 + 즉시 유저 스코프 OFF**라 바닐라와 결과가 다르고, **바닐라 UI는 이 설계가 요구하는 상태를 만들 수 없다.** 마켓플레이스 추가는 `install`이 GitHub 링크를 받으며 내부적으로 처리한다.
14. 감지는 **SessionStart 훅**이 자동으로 한다.
15. **자기 자신은 절대 끄지 않는다** — 4층 방어.
16. **~~하위 스킬 전부에 `disable-model-invocation: true`~~ → 폐기(2026-07-17, 3차).** 걸면 슬래시까지 죽어 하위 스킬이 아무도 못 여는 파일이 된다(§3.10 실측). **아무 스킬에도 걸지 않는다.** 오탐 방어는 각 description의 TRIGGER/SKIP이 진다(§5.7). 라우팅 없음은 유지 — 근거가 "불가능해서"에서 **"가능하지만 이득이 없어서"**로 바뀌었다.
17. `presets.json`은 **`CLAUDE_PLUGIN_DATA`가 아니라 고정 경로**(`~/.claude/loadout/`)에 둔다. 사용자 자산이므로.
18. **명칭은 `loadout` 단일 어휘로 통일**(§17). 2026-07-17 확정.
19. **저장소 하나 = 마켓플레이스 하나 + 플러그인 여럿 (1:N).** ~~플러그인 하나~~는 2026-07-17 3차에 폐기 — 참조 사례를 codex(1:1) 하나만 봤던 탓이고, 네이티브 표준은 1:N이다(§3.11). `TerryHong97/claude-plugins` 저장소에 마켓플레이스 `terryhong97`, 그 안에 `plugins/loadout/`이 첫 번째 → `loadout@terryhong97`(§5.2). 처음부터 `git init` + GitHub 배포 전제로 만든다.
20. **개발은 `~/projects/claude-plugins/plugins/loadout`을 `~/.claude/skills/loadout`으로 심볼릭 링크**(§5.3). 링크 대상은 저장소 루트가 아니라 `plugins/loadout`. **플러그인이 늘면 링크도 는다**(플러그인당 하나).
21. **개발 시 워크트리는 선택이다.** 권장은 "워크트리 없이 브랜치만 전환"(즉시 반영, 링크 고정). 여러 기능 동시 진행이 필요하면 링크를 워크트리로 옮긴다(§5.3.1).
22. **테스트는 loadout 저장소가 아니라 실제 프로젝트의 워크트리에서** 한다(§5.3.3).
23. **릴리스는 네이티브 `claude plugin tag`를 쓴다**(2026-07-17). 자체 버전 동기화 스크립트를 만들지 않는다 — 3곳 중 2곳을 네이티브가 대조하고, 나머지 하나는 어긋나도 표시만 이상하다(§5.4.1). **배포는 `main` push이며 태그는 검증 고리이지 배포 경로가 아니다**(§3.8).
24. **CI는 첫 릴리스 이후에 붙인다**(2026-07-17). `validate --strict` + `tag --dry-run` + 셸 테스트 + `claude plugin eval`. eval은 **스킬 의도 판정과 오탐 방어를 검증하는 유일한 수단**이라 `tests/`로 대체되지 않는다(§5.4.2).
25. **`bin/loadout`은 `enable`/`disable`에 `--scope`를 항상 명시한다(auto-detect 금지)**(2026-07-17, 5차 개정). 기본값이 `auto-detect`라(§3.9) 자동 판정에 맡기면 어느 파일에 쓸지 통제할 수 없고, 이 설계 전체가 "어느 스코프에 쓰는가"에 달려 있다. **값은 액션에 따라 다르다** — `preset`/`equip`/`unequip` 등 로드아웃 조작은 `project`, **`install`의 뒷정리와 native 편입 두 경로만 `user`.** 그 외 어떤 코드도 유저 스코프에 쓰면 안 되며, **쓰기 직후 검증(§10의 3층 방어와 같은 방식)으로 이를 확인한다.** (이전 판 "항상 project"는 native 위상과 모순이라 개정)
26. **훅은 `hooks/hooks.json`(선언) + `hooks-handlers/`(핸들러) 구조로 쓴다**(2026-07-17). 스캐폴드 표준이며(§3.9), 런타임이 `hooks/hooks.json`을 스키마 검증한다. 핸들러는 `python3`을 쓴다 — 스캐폴드 기본값 `bun`은 사용자 환경에 없을 수 있고(스캐폴드 주석이 직접 경고), §9.1이 하는 일이 JSON 4개 파싱이라 `python3`이면 충분하다.
27. **마켓플레이스 엔트리에 `relevance`를 쓰지 않는다**(2026-07-17). 추천 신호(`cli`/`hosts`/`filesRead`/`manifestDeps`/`cwd`)는 특정 스택을 겨냥하는 플러그인용인데, **loadout은 어느 저장소에서든 떠야 한다**(§5.1). 신호가 성립하지 않는다.
28. **`metadata.version`을 쓰지 않는다**(2026-07-17, 3차). 1:N에서 "마켓플레이스 버전"은 의미가 없고, 참조 사례는 `metadata` 블록 자체가 없다(§3.11). 결과로 version이 2곳으로 줄고 **`tag`·`validate`가 둘 다 대조하므로 사각지대가 0이 된다**(§5.4.1). §16의 리스크 한 항목이 이걸로 사라졌다.
29. **`README`·`LICENSE`는 플러그인마다 둔다. `CHANGELOG`도 플러그인 단위다. `docs/`는 저장소 루트에 둔다**(2026-07-17, 3차). 앞의 둘은 네이티브 표준이고(40/51, 39/51 — §3.11), `CHANGELOG`는 표준에 없지만(0/51) §1.1의 목표상 필요하며 플러그인 단위여야 1:N에서 의미가 성립한다. `docs/`를 플러그인 안에 넣으면 스캔된다(§5.3).
30. **오탐 방어는 description의 TRIGGER/SKIP이 전담한다**(2026-07-17, 3차). frontmatter 차단(`disable-model-invocation`)은 슬래시를 죽이므로 못 쓰고(§3.10), 설정 차단(`skillOverrides`)은 **플러그인 스킬에 아예 적용되지 않는다**(§3.12 — 코드가 `source==="plugin"`을 하드 배제. 마켓플레이스 설치본으로 실측). **남는 수단이 description 하나뿐이며, 이건 선택이 아니라 유일한 선택지다.** 따라서 **`claude plugin eval`이 필수**가 된다 — 이 방어를 검증할 유일한 도구다(§5.4.2).
31. **`install`/`uninstall`을 둔다. `adopt`을 폐기한다**(2026-07-17, 4차). 결정 13의 반전 — 근거는 §7.4. `install`은 **GitHub 링크를 기본 인자로** 받고(사용자: "99%는 깃헙 링크가 온다"), **멱등하며**(중복 설치 무해 — §3.13 실측), 반드시 **설치 직후 층위 배치**를 한다(5차 보정: guest/resident는 `disable --scope user`, native만 유저 스코프 유지+`_native` 기록 — 결정 38). 바닐라와 갈리는 결정적 지점이다.
32. **`add`/`drop` → ~~`attach`/`detach`~~(4차) → `equip`/`unequip`(5차 재개명).** `add`는 `install`과 헷갈렸고(사용자 지적), `attach`도 어색했다(사용자 지적) — **부착은 부품 층위**(총기에 조준경)의 동사이고, 아이템을 로드아웃에 넣는 정본 동사는 **장착(equip)**이다. 셋은 층이 다르다 — `install`(이 컴퓨터로 가져옴) / `equip`(이 워크트리에만 임시로 = walk-in 생성) / `preset`(프리셋 통째로). 근거·폐기 후보 전체는 §17.4.
33. **`doctor`에 `--fix`를 둔다**(2026-07-17, 4차). `adopt`의 일괄 수습 역할을 흡수한다. 새 동사가 아니라 플래그라 `doctor` 출력에서 바로 보인다 — 발견 가능성이 오히려 낫다.
34. **13개 액션 전부 `commands/` 항목을 갖는다 — 자동완성에 예외를 두지 않는다**(2026-07-17, 4차, 사용자 결정). command도 자동완성됨이 확인됐다(§14.1). "자동완성에 뜨는가"(항목 존재)와 "`!`로 즉시 실행하는가"(가역성)는 별개 축이라, `new`·`edit`·`delete`·`uninstall`도 항목은 두되 본문에서 확인/입력을 거친다. 하위 스킬은 없다.
35. **플러그인이 켜지는 이유는 정확히 다섯 위상이다 — team · native · resident · booked · walk-in**(2026-07-17, 5차). 실측(§4.6.1)으로 스코프 병합이 확정됐다 — 유저 true 는 모든 워크트리에 새고(규칙 A), 프로젝트 false 가 유저 true 를 이긴다(규칙 B). `native`(유저 스코프, 어디든)와 `resident`(loadout이 워크트리마다 씀)는 다른 위상이다 — native는 갓 만든 워크트리·메인·비-git 폴더에도 즉시 켜지고 resident는 아니다. loadout은 규칙 A로 부트스트랩되는 **첫 `native`**이고, 다른 유저-스코프-켜짐 플러그인은 doctor가 **세 갈래**(native 유지 / resident 편입 / 끔 — §10.2)로 처리한다. **핵심은 native와 "표류"가 같은 상태이고 `_native` 기록 여부만 다르다는 것.**
36. **위상 이름은 거처(residency) 계열, 그릇 이름은 `preset`**(2026-07-17, 5차). `native`/`resident`/`guest`(booked·walk-in)가 "왜 켜졌나"(플러그인 상태)를 named하고, `preset`은 "묶음"(그릇)을 named한다 — 두 층위다(§1.2.1, §17.5). 데이터 키: `_native`·`_resident` 리스트, `_loadout.{preset, walk_in}`. `loadout` 자신은 엔진의 **자기참조점 넷**(preset·save·doctor·status)에서 `${CLAUDE_PLUGIN_ROOT}` id로 예외 처리된다(§10.1).
37. **엔진·훅의 런타임은 python3 단일이다**(2026-07-17, 5차). bash는 Windows를 배제하고, node/bun은 설치가 보장되지 않는다. python3는 훅이 이미 요구한다(결정 26). README에 요구사항을 명시하고 **Windows는 known limitation으로 정직하게 문서화한다**(§16).
39. **엔진 인터페이스 계약은 [ENGINE.md](ENGINE.md)다**(2026-07-19 확정, 사용자 승인). 13개 액션의 인자·거부 코드·출력(사람용/`--json`)·종료 코드를 전부 명세했다. 핵심 규약 — ① **엔진은 절대 묻지 않는다**: 사용자 입력이 필요하면 exit 2 + 기계 판독 코드(`TIER_REQUIRED`·`CONFIRM_REQUIRED`·`CHOICE_REQUIRED`·`UNKNOWN_ORIGIN`)로 거부하고, 모델이 묻고 플래그로 재실행한다 — **거부 코드가 곧 대화 프로토콜이다.** ② 출력은 영어, 번역은 모델 몫. ③ `uninstall`/`delete`는 `--yes` 2단계 — 확인을 모델의 선의가 아니라 구조로 강제. ④ 모든 쓰기 액션은 공통 후처리 5단계(self-defense → resident 재적용 → 숨김 재보장 → 사후 검증/롤백 → 원자적 쓰기+`.bak`)를 통과한다. ⑤ stdlib 전용 python3 단일 파일. **설계가 침묵하던 경계 사례들(위상별 unequip 처방, equip no-op, `preset: null`, 미설치 id 편집 허용, 파일 재독 발견)이 여기서 확정됐다.**

38. **`install`은 층위 인자를 요구한다 — `native`/`resident`/`guest`**(2026-07-17, 5차, 사용자 결정). **층위가 명시되지 않으면 엔진이 거부하고, 스킬/커맨드는 반드시 사용자에게 물은 뒤 재실행한다.** guest = 설치 + 전부 OFF(프리셋 후보), resident = `_resident` 등재, native = 유저 스코프 유지 + `_native` 등재. 어느 경로든 바닐라 설치가 남긴 활성화 찌꺼기를 정리한다(§7.4). **층위 변경도 이 액션이다 — 이미 설치된 플러그인에 다른 층위로 `install`을 재실행하면 설치는 건너뛰고 층위만 옮긴다**(멱등의 연장, 중복 설치 무해 실측 — §3.13). 이때 인자는 URL이 아니라 **plugin id**를 받는다(새것은 URL, 있는 것은 id — `uninstall`과 같은 관례). 별도의 층위-변경 액션은 만들지 않는다.

---

## 14. 구현 전 확인할 것

### 14.1 `disable-model-invocation` — ★ 2026-07-17 확인됨 (핵심 절반)

**결과: `disable-model-invocation: true`인 하위 스킬은 모델의 스킬 리스팅에서 제외된다. §5.7의 오탐 방어가 성립한다.**

뼈대(루트 `SKILL.md` + `skills/apply/SKILL.md`)를 만들고 심볼릭 링크를 걸자, 같은 세션에서 스킬 리스팅이 이렇게 갱신됐다.

```
리스팅에 나타남:  loadout          ← 루트. disable 없음. description 전문이 그대로 실림
리스팅에 없음:    loadout:preset    ← disable-model-invocation: true
```

**오탐 경로 ①(모델이 listing에서 스킬을 본다)이 실제로 차단된다.** 이것이 §5.7 전체와 §17.3(이름을 비틀지 않기로 한 결정)이 딛고 선 가정이었다.

**검증 방법:** 별도의 실험을 설계하지 않았다. **뼈대를 만드는 것으로 저절로 드러났다** — 새 플러그인의 스킬이 세션 중에 리스팅에 반영되기 때문이다(§3.9). 세션 재시작도 필요 없었다.

> **기각된 실험 계획:** 이 절의 이전 판은 probe 스킬 + 대조군으로 미끼 description을 심어 검증하는 절차를 적어뒀다. **불필요했다.** 뼈대가 곧 실험이었다. **"검증할 것"이라고 적어둔 항목이 사실은 "구현하면 알게 되는 것"인 경우가 있다** — 구현 비용이 실험 비용보다 낮으면 실험을 짜지 마라.

#### 남은 절반 — ★ 2026-07-17 3차에 닫혔다. 그리고 결론을 뒤집었다

**`/name`은 살아있지 않다.** 사용자가 편집기에서 확인했다.

```
/loadout:apply  →  Unknown command: /loadout:apply
```

자동완성에도 뜨지 않았다. `/load`만 쳐도 `reload-skills`가 뜨는 것으로 보아 자동완성은 부분 문자열 매칭인데, `loadout:apply`는 `load`를 포함하고도 안 떴다 — **목록에 아예 없다는 뜻이다.**

**이것이 §5.6·§5.7·§17.3·결정 16을 한꺼번에 뒤집었다.** `disable-model-invocation`을 걸면 하위 스킬은 모델도 못 부르고 사용자도 못 부른다. 상세한 메커니즘과 후속 실측(command 컴포넌트 포함)은 **§3.10**에 있다.

**★ 그리고 제거 후 자동완성이 살아났다 — 이 절이 완전히 닫혔다.** 사용자가 편집기에서 확인했다(스크린샷).

```
/loadout  →  자동완성에 둘 다 뜸:   loadout
                                     apply  (loadout:apply)   ← description 툴팁까지 표시됨
```

**즉 현재 구조가 의도대로 작동한다.** `disable-model-invocation` 없이 하위 스킬을 두면 `/loadout:` 자동완성이 나오고, 그 대가로 오탐 표면과 토큰을 낸다(§5.6). **§14.1의 양쪽 절반이 모두 답해졌고, 결론은 처음 판과 정반대다.**

#### command도 자동완성된다 — 그리고 자동완성 목록은 세션 시작 때 굳는다 (2026-07-17 4차 확인)

이후 구조가 하위 스킬을 버리고 `commands/`로 갔으므로(§5.6·§14.3), **command가 자동완성되는지를 따로 확인해야 했다.** `commands/preset.md`·`commands/status.md`(둘 다 `disable-model-invocation` 없음)를 심고 사용자가 확인했다.

```
/loadout  →  자동완성:  loadout           ← 루트 스킬
                        loadout:preset    ← command. description 툴팁까지
                        loadout:status    ← command
```

**command도 스킬과 똑같이 자동완성된다.** §3.10의 법칙(자동완성 ⟺ 리스팅)이 command에도 성립한다 — 컴포넌트 종류와 무관하게 "리스팅에 실리는가" 하나가 자동완성을 정한다.

**부수 발견 — 자동완성 UI는 세션 시작 때 목록을 만든다.** 같은 command를 **세션 중간에** 심었을 때는 자동완성에 **안 떴고**, 재시작하니 떴다. 이는 **모델 리스팅(§3.9 — 즉시 반영)과 갈린다.** 컴포넌트가 세 층위에서 다르게 반영된다:

```
모델 리스팅        스킬·command 추가 → 즉시 (§3.9)
자동완성 UI        스킬·command 추가 → 세션 재시작 필요 (★ 여기)
MCP               → 세션 재시작 필요 (§2.3)
```

**개발 루프 함의:** `commands/`를 새로 만들거나 이름을 바꾸는 동안에는 **자동완성을 확인하려면 재시작해야 한다.** 본문만 고치는 것은 상관없다(리스팅 이름이 안 바뀌므로).

**이 절의 위쪽 절반(리스팅에서 빠진다)은 여전히 옳다.** 틀린 것은 "그러므로 슬래시는 남는다"는 **추론**이었다. 실측 절반 + 문서 표현 절반으로 결론을 만들었고, 실측한 절반이 옳았던 것이 나머지 절반의 신뢰도를 올려줬다(§5.6 정정 기록).

> **주의 — 무효한 실험 기록:** 2026-07-17에 `skillOverrides`로 이걸 검증하려 했으나, **이름을 이미 아는 상태에서 명시적으로 Skill 호출**하여 스킬이 로드됐다. `user-invocable-only`는 listing 제어(소프트)이므로 이름을 알면 부를 수 있다. **반증이 아니라 잘못 설계된 실험이었다.** 진짜 검증은 "모델이 listing에서 못 보는가"이지 "강제로 못 부르는가"가 아니다.
>
> **대비되는 좋은 실험:** §3.10의 command 오탐 검증은 이 함정을 피했다 — 이름을 대지 않고, description에 매칭될 자연어를 던져 **실제 오탐 경로를 그대로 탔다.** `PROBE-FIRED-ZZYZX`가 돌아온 것이 반증이다. **차이는 "가설이 말하는 경로로 들어갔는가"** 하나다.

### 14.2 그 외

1. **MCP 플러그인이 세션 재시작으로 실제 연결되는가.** "반영이 안 된다"까지는 확정했으나 "재시작하면 붙는다"는 미확인.
2. `claude plugin disable --all --scope project`가 project 파일만 건드리는지. **옵션의 존재는 확인됨**(§3.9). 기준선 리셋을 `git checkout`으로 하면 불필요하다.
3. ~~`skillOverrides`의 키 형식~~ — **★ 2026-07-17 3차 후속에 닫혔다. 질문 자체가 무의미했다.** 코드가 `e.name`과 `e.unqualifiedName`을 **둘 다** 조회하므로 키 형식은 애초에 문제가 아니었고, 그보다 앞서 **`e.source==="plugin"`이면 조회에 도달하지도 않는다**(§3.12). **플러그인 스킬에는 어떤 키로도 안 먹는다** — 마켓플레이스 설치본으로 실측 확인. 이 대안은 폐기다(§15).
4. **훅과 MCP도 세션 재시작 없이 반영되는가.** 스킬은 즉시 반영됨이 확인됐다(§3.9). **command도 즉시 반영됐다**(§3.10 — 심고 지우는 것이 같은 세션에 반영). 그러나 §2.3에서 MCP는 "반영 안 됨"으로 실측됐으므로 **컴포넌트마다 다르다.** `hooks/`를 만들 때 저절로 드러난다 — 그때 §5.3.2를 확정한다.

### 14.3 스킬 vs command — ★ 2026-07-17 4차에 닫힘. 전부 command다

**결론: 루트 스킬 하나(자연어 라우팅) + 13개 액션 전부 `commands/`. 하위 스킬은 없다.**

§3.10에서 `commands/*.md`가 드러났고, 둘 다 슬래시를 주고 둘 다 오탐 표면을 만든다(같은 법칙). 차이는 **호출 경로**다.

| | 하위 스킬 | command |
|---|---|---|
| `/loadout:preset backend` | Skill 도구 호출 → SKILL.md 로드 → 모델이 읽고 행동 | **본문이 인라인 확장** → 모델이 그대로 실행 |
| on-invoke | ~350 | ~60 |
| 인자 | 모델이 자연어에서 파싱 | **`$1`·`$ARGUMENTS` 네이티브** (실측 §3.10) |
| 인라인 셸 | — | **`!` 지원** (실측: `disable` 없이도 실행 — §3.10) |
| 자동완성 | O (§14.1) | **O** (§14.1 — 4차 확인) |

**command로 간다.** 하위 명령은 "사용자가 이미 의도를 안다"는 경로라 모델의 판정이 필요 없고, `!`\`bin/loadout preset $ARGUMENTS`로 직행한다. 판정이 필요한 자연어는 루트 스킬이 받는다. on-invoke도 command가 싸다.

#### 자동완성에 예외를 두지 않는다 — 13개 전부 command (사용자 결정, 4차)

이전 판은 `new`·`edit`·`delete`를 "상호작용/확인 필요"라며 command에서 빼고 루트 스킬로만 부르려 했다. **사용자가 뒤집었다** — "전부 자동완성에 떴으면 좋겠어. command로 구현되든 스킬로 구현되든."

**두 축을 분리하면 예외가 필요 없다.**

```
자동완성에 뜨는가   =  commands/ 에 항목이 있는가          ← 13개 전부 O
!로 즉시 실행하는가  =  되돌릴 수 있는가                    ← 별개 축
```

**그래서 13개 전부 `commands/` 항목을 갖되, 본문만 다르다.**

```
preset status list sync doctor equip unequip install save
  →  본문에 !`bin/loadout <action> $ARGUMENTS`   (즉시 실행)

new edit delete uninstall
  →  본문이 지시문 (! 없음). "확인/입력을 받고 bin/loadout 을 불러라"
     자동완성에는 뜬다 (항목이 있으므로). 실행만 모델을 거친다
```

**자동완성은 항목의 존재만 보지 본문을 안 본다**(§14.1). 그래서 `delete`도 `/loadout:` 목록에 뜨면서, 실행은 확인을 거친다. 발견 가능성과 안전을 **둘 다** 가진다.

#### 남은 확인 (엔진 작성 중 드러남)

① `!` 인라인 실행의 출력이 모델에게 어떻게 보이는지(§4의 스크립트 출력 → 채팅 출력 경로) ② command도 `claude plugin eval`로 검증되는지 ③ command의 description에 방어 문단(1536자)을 넣을 수 있는지. **codex가 `!` command 실사례를 갖고 있다**(`commands/cancel.md` = `disable` + `!`\`node …\`) — §8.6대로 먼저 훑는다.

---

## 15. 폐기된 대안과 이유

| 대안 | 폐기 이유 |
|---|---|
| **`settings.local.json` (개정판 B′안)** | local이 저장소 전역이라 워크트리 격리가 0 (§2.1) |
| **업무별 clone (clone-per-loadout)** | 기술적으로는 완전히 작동함(실측 확인: clone마다 다른 프리셋, 그 안의 워크트리들이 자동 상속, 팀 `settings.json` 정상 추적). 그러나 **로컬 메인이 5개가 되어 병합·동기화 부담이 큼.** 저장소 하나 + `skip-worktree`가 같은 목적을 달성 |
| **A안 (로드아웃 매니저: 별도 패키지·매니페스트·상태 파일·버전 폴백)** | 과함. 버전 고정+폴백, 플러그인으로 못 싸는 파일 배포, 여러 소스 합성이 실제로 걸릴 때만 정당화됨 |
| **자동 감지 훅 (`UserPromptSubmit`으로 첫 프롬프트에서 로드아웃 추론)** | 매 메시지 실행, 오탐, 숨은 자동화, 추적 곤란. 데스크톱은 워크트리 이름을 무작위로 지어 이름 추론도 불가 |
| ~~**`/loadout install`, `market add/remove`, `uninstall`**~~ | **★ 폐기 취소(2026-07-17, 4차) — `install`/`uninstall`을 되살린다.** 폐기 근거는 "UI가 압도적으로 편해서 아무도 안 씀"이었는데, **UI는 이 설계가 요구하는 상태(설치 + 유저 스코프 OFF)를 만들 수 없다**(§3.13 실측: 설치가 곧 활성화). **옳은 일을 못 하는 길은 편한 게 아니라 틀린 것이다.** 그리고 "UI를 못 이긴다"에서 "`install`이 쓸모없다"로 간 것이 비약이었다 — 둘은 배타적이지 않다(§7.4). `market add/remove`는 여전히 폐기 — `install`이 GitHub 링크를 받아 내부에서 처리한다 |
| **`adopt`** | **2026-07-17 4차 폐기.** `install`의 **대체품으로 태어났으므로**(이전 판 §7.4 제목: "왜 `install`/`market`을 대체하나") 원본이 돌아오면 자리가 없다. 하던 일이 전부 주인이 있다 — 발견은 `doctor`, 스코프 정리는 멱등한 `install`, 편입은 `save`/`edit`, `_ignore`는 `_resident`가 흡수, 일괄 수습은 `doctor --fix`. **저작자가 두 번 설명해도 사용자가 두 번 다 용도를 이해하지 못한 것이 신호였다 — 이름이 계속 설명되지 않으면 그 개념을 의심하라** |
| **`_ignore`** (adopt이 "안 넣음"을 기억하던 것) | `_resident`와 **결과가 같다**(둘 다 모든 워크트리에서 켜짐). 그런데 `_resident`는 loadout이 관리하므로 `doctor`가 경고하지 않고, `_ignore`는 관리 밖이라 매 진단에 다시 걸린다. **관리 밖에 두는 것보다 관리 안에서 "항상 켬"이 언제나 낫다** |
| **`add` / `drop` 이라는 이름** | `add`가 `install`과 헷갈린다(사용자 지적). 실제 의미는 "이미 설치된 것을 이 워크트리에만 임시로 켜기"라 설치와 층이 다른데 이름이 그걸 안 드러냈다. → 4차에 `attach`/`detach` |
| **`attach` / `detach` 라는 이름** | **5차 폐기**(사용자 지적: 어색하다). 진단 — **부착(attach)은 부품 층위의 동사**라 로드아웃 세계의 정본 동사가 아니다. 아이템을 로드아웃에 넣는 행위는 **장착(equip)**이다 → `equip`/`unequip`. 함께 검토·폐기: `walkin`/`walkout`(액션=상태 일치는 완벽하나 커맨드 직관 부족), `checkin`/`checkout`(git checkout 충돌), `on`/`off`(범용 토글로 오독), `invite`(booked에 가까움), `clip`/`slot`(타 어휘와 겹침) (§17.4) |
| **`/loadout remove`** | 워크트리를 지우면 로드아웃도 사라짐. 치울 상태가 없다 |
| **개정판 §9의 "합집합 계산해서 false로 쓰기"** | 유저 스코프가 전부 OFF라 `true`만 적으면 나머지는 자동으로 꺼짐. 기준선 리셋이 전환도 처리 |
| **훅을 유저 `settings.json`에 등록** | 좀비 훅 위험. 이 프로젝트에서 직접 목격 (§9.4) |
| **`.gitignore`에 로드아웃 파일 추가** | 커밋되는 파일이라 팀에 PR을 올려야 함. `.git/info/exclude`가 맞다 |
| **전역 gitignore (`core.excludesFile`)** | 가능하지만, 나중에 어떤 팀 저장소에서 그 파일을 일부러 공유하려 할 때 예상 못한 곳에서 걸림 |
| **`CLAUDE_PLUGIN_DATA`에 `presets.json` 저장** | 네이티브 관례지만 마켓플레이스가 바뀌면 데이터가 고아가 됨. 사용자 환경에 이미 3건(`superpowers-inline` vs `superpowers-claude-plugins-official` 등). 사용자 자산에는 부적합 (§5.1) |
| **스킬 이름을 오탐 회피용으로 비틀기** (`save`→`freeze-loadout` 등) | **근거가 2026-07-17 3차에 바뀌었으나 결론은 유지.** 이전 근거("`disable-model-invocation`이 listing에서 빼므로 불필요")는 죽었다 — 이제 하위도 listing에 실린다. 그래도 비틀지 않는 이유는 **매칭 대상이 이름이 아니라 description**이기 때문이다(§3.5 실측: *"this string is what Claude matches the user's request against"*). `save`라는 이름 때문에 오탐이 나는 게 아니라 description이 넓어서 난다. 게다가 **자동완성은 이름 기반**이라 짧고 자연스러운 이름이 오히려 유리하다 (§17.3) |
| **하위 스킬을 8개로 줄이기** | **근거가 바뀌었고 재검토 대상이다.** 이전 근거(`disable-model-invocation`이 해결)는 죽었다. 이제 12개 각각이 실제 오탐 표면이자 ~190 토큰이므로 **개수를 줄이는 것이 방어이자 절감이다.** 그래도 12개를 유지하는 이유는 발견 가능성(§5.6)이지만, **이건 공짜가 아니라 지불한 값이다.** eval에서 특정 스킬이 반복 오탐하면 그 스킬부터 접는다 |
| ~~**description에 TRIGGER/SKIP 방어 문단**(하위 스킬용)이 불필요~~ | **★ 폐기 취소(2026-07-17, 3차) — 이제 필수다.** 폐기 근거였던 `disable-model-invocation`이 슬래시까지 죽여 못 쓰게 됐고(§3.10), `skillOverrides`는 사용자 설정이라 플러그인이 자기에게 못 건다. **description이 유일하게 남은 방어 수단이다**(결정 30). 루트·하위 13개 전부에 필요하다 |
| **개발 중 `git init` 미루기** (개정판 §8.1) | 워크트리가 자동이 아니라 선택이므로 근거가 사라짐(§2.4). **처음부터 git repo + GitHub 배포 전제로 만든다** |
| **"개발 세션에서 워크트리 체크박스를 켜지 마라"** | 과장이었다. 반영 안 되는 것은 **미커밋 상태**뿐이고 병합하면 반영된다. 워크트리는 선택 가능하며 세 가지 방식이 모두 유효(§5.3.1) |
| **`loadout` / `terryhong97-loadout`을 마켓플레이스 이름으로** | `loadout@loadout`은 중복이 눈에 띄고, `terryhong97-loadout`은 도구가 늘면 마켓플레이스도 늘어난다. **`terryhong97`**(사람 이름)로 두면 `something@terryhong97`를 계속 얹을 수 있다 |
| **자체 버전 동기화 스크립트**(codex의 `bump-version.mjs` 본뜨기) | 2026-07-17 실측 후 폐기. codex가 그 스크립트를 쓰는 이유는 **npm 패키지를 겸해서 맞출 자리가 5곳**이기 때문이다. loadout은 3곳이고 **네이티브 `claude plugin tag`가 그중 2곳을 대조**하며, 남는 `metadata.version`은 **설치·실행 어디에도 안 쓰여 어긋나도 피해가 표시뿐**이다. 실제 사고가 한 번 나면 그때 만든다(§5.4.1) |
| **`v0.2.0` 태그 형식**(codex 본뜨기) | codex의 `v1.0.4`는 **npm 관례**를 따른 것이다. 네이티브 `claude plugin tag`는 **`{name}--v{version}`**을 쓰며(저장소 하나에 플러그인이 여럿일 수 있으므로), 이 형식을 쓰면 **버전 일치 검증이 공짜로 딸려온다**(§3.8) |
| **CI를 처음부터 붙이기** | 검증할 대상이 아직 없다. 첫 릴리스 전까지는 `validate`·`tag --dry-run`을 손으로 부르면 된다(각각 한 줄). **CI의 값어치는 "남이 PR을 보낼 때"와 "내가 잊었을 때" 나오는데 둘 다 아직 없다** |
| **저장소 하나 = 플러그인 하나** (`TerryHong97/loadout`) | 2026-07-17 3차 폐기. **참조 사례를 codex(1:1) 하나만 봤다.** 네이티브 표준은 1:N이고(`claude-plugins-official` = 플러그인 255개), 태그 형식 `{name}--v{version}`의 이름 접두사가 그 증거다(§3.11). 게다가 §17의 확장성 논거가 1:N을 전제해 **문서가 자기 모순이었다** |
| **`~/projects/plugins/` 분류 폴더** | 1:N이면 마켓플레이스가 하나이므로 저장소도 하나다. **분류할 대상이 없다.** 저장소가 `~/projects/claude-plugins/`로 바로 온다 |
| **저장소 이름 `terry-plugins`** | `TerryHong97/`가 이미 앞에 붙어 소유자가 네임스페이스 노릇을 한다 → `TerryHong97/terry-plugins`는 이름이 두 번 나온다. 실제 사례가 전부 그렇게 안 한다: `anthropics/claude-plugins-official`, `42Crunch-AI/claude-plugins`, `adobe/skills`. **`claude-plugins`로 확정** |
| **`metadata.version`** | 1:N에서 "마켓플레이스 버전"이 무의미하다. 참조 사례는 `metadata` 블록 자체가 없다(§3.11). 안 쓰니 §5.4.1의 사각지대가 0이 됐다 (결정 28) |
| **`disable-model-invocation`으로 오탐 차단** | **걸면 슬래시까지 죽는다**(§3.10 실측 — `Unknown command`). 하위 스킬이 모델도 사용자도 못 여는 파일이 된다. 자동완성과 오탐 방어를 **동시에 가질 수 없다** — 리스팅에 실리는 것 하나가 둘 다를 만든다 |
| **`skillOverrides: "user-invocable-only"`를 오탐 방어로** | **2026-07-17 3차 후속 폐기 — 플러그인 스킬에는 아예 적용되지 않는다**(§3.12). 코드가 `e.source==="plugin"`을 만나면 오버라이드를 조회조차 않고 `"on"`을 반환한다. 마켓플레이스 설치본에 `"off"`(가장 강한 값)를 걸어도 아무 일이 없음을 실측했다. **이전 판의 "배포판엔 못 쓰지만 개인 환경엔 쓸 수 있다"는 절반만 맞았다** — 개인 환경에서 먹히는 건 루트 스킬뿐이고, 그것도 심볼릭 링크 개발판이 유저 스킬로 잡히는 부작용 덕이다 |
| **설치 시 `skillOverrides`를 써주는 `loadout:setup` 스킬** | 같은 이유로 폐기(§3.12). **막힌 곳이 "누가 설정을 쓰느냐"가 아니라 "그 설정에 효과가 없다"**이므로 스크립트로 우회할 수 없다. 사용자가 손으로 써도 결과가 같다. **추론은 옳았다** — 플러그인이 자기 설정을 못 건다는 제약은 스크립트로 넘을 수 있는 종류다. 다만 그 아래 더 단단한 벽이 있었다. 덧붙여, 설령 먹혔더라도 §15의 "훅을 유저 `settings.json`에 등록" 폐기와 같은 문제(좀비 설정 — 플러그인을 지워도 오버라이드가 남는다)를 안았을 것이다 |

---

## 16. 미해결 / 미래 리스크

- **`_loadout` 커스텀 키**: 현재 버전은 무시하지만 보장된 계약이 아니다. Claude Code가 스키마 검증을 엄격하게 바꾸면 거부될 수 있다. 그 경우 상태를 `.claude/loadout.json` 별도 파일로 옮기고 똑같이 숨기면 된다 — 구조는 그대로고 저장 위치만 바뀐다.
- **~~`skills-dir` 플러그인 개발 마찰~~ — 2026-07-17 해소(스킬 한정)**: 스킬 추가·수정은 **즉시 반영된다**(§5.3.2 정정). 이 리스크의 근거였던 "It will auto-load next session"은 **CLI가 출력하는 안내 문구였지 실측이 아니었다.** 다만 MCP는 여전히 재시작이 필요하고(§2.3) 훅은 미확인(§14.2 4번)이라, 그 둘을 만지는 동안에는 마찰이 남는다.
- **`$schema` URL이 404다**(§3.9): `plugin.json`에 스캐폴드 표준대로 넣어뒀지만 실제로는 아무 값이 없다. 에디터 자동완성이 안 되고, 나중에 호스팅되면 저절로 작동한다. 무해하되 **그 URL을 근거로 스키마를 확인하려 들지 마라** — 바이너리의 Zod 정의가 유일한 진실이다.
- **A1(조용한 증발)**: 팀이 `settings.json`을 처음 도입하는 그 한 번은 훅이 사후에 잡을 뿐, 사전 방지는 불가능하다. 데이터 손실은 없다(`preset` 한 번으로 복구).
- **~~개발판·배포판 공존 (미확인)~~ — 2026-07-17 4차에 실측됨. 실재한다**: `loadout@skills-dir`(심볼릭 링크)와 `loadout@terryhong97`(설치본)를 공존시키자 **설치본이 켜진 디렉터리에서 개발판이 자동으로 `enabled=false`가 됐다.** 이름이 같으면 하나가 진다. **§5.4의 "릴리스 검증 시 링크를 걷어내라"가 옳았고, 이제 권고가 아니라 필수다.** 찾으려던 것이 아니라 설치 스코프를 실험하다 저절로 드러났다(§3.13).
- **~~버전 세 곳 중 한 곳이 사각지대~~ — 2026-07-17 3차에 소멸**: `metadata.version`을 안 쓰기로 하여(결정 28) version이 2곳으로 줄었고, `tag`와 `validate`가 **둘 다** 대조한다(§3.9). 사각지대가 0이다. **이 리스크는 세 판에 걸쳐 논의됐는데, 해소한 것은 방어책이 아니라 구조 수정이었다** — 1:1 전제를 버리니 그 필드를 쓸 이유가 사라졌다. 기록으로 남긴다: **"이 문제를 어떻게 막지"를 두 판 동안 물었고, 정답은 "왜 이 문제가 있지"였다.**
- **★ 오탐 방어가 description 하나에 걸려 있다**(2026-07-17 3차 신설): frontmatter 차단은 슬래시를 죽이고(§3.10), 설정 차단은 플러그인이 자기에게 못 건다. **남은 방어가 description 뿐인데, 그것은 확률적이다** — 모델 매칭이라 100%가 없다. 그리고 오탐의 대가가 크다(BLOCKING REQUIREMENT — 매칭되면 다른 응답보다 **먼저** 강제 호출). 스킬 13개 × 사용자 표현 다양성이 표면이다. **`claude plugin eval`이 유일한 계측 수단이라 CI 이전에라도 손으로 돌려야 한다**(§5.4.2). 실패가 잦은 스킬은 접는 것이 답이다(§15).
- **always-on 2.5k 토큰**(2026-07-17 3차 신설): 스킬 13개가 매 세션 description을 싣는다(§5.6). 발견 가능성의 대가로 받아들였지만, **이건 loadout을 켠 모든 워크트리가 항상 낸다.** 플러그인 하나가 컨텍스트를 아끼자고 만든 도구인데 자기가 2.5k를 쓰는 것은 **목적과 마찰**한다. 하위를 command로 바꾸면 on-invoke는 줄지만 always-on은 description 길이 함수라 안 준다(§14.3) — **줄이는 유일한 길은 스킬 수를 줄이거나 description을 짧게 쓰는 것이고, 후자는 곧 방어를 줄이는 것이다.**
- **`main` push = 즉시 배포**: 릴리스라는 별도 관문이 없다(§3.8). 태그도 version도 배포를 막지 못하므로, **미완성 코드를 `main`에 올리면 그 순간 사용자에게 나간다.** 브랜치 규율이 유일한 방어다. 저장소가 개인 소유라 셀프 머지가 자유롭다는 점에서 실제 리스크다.
- **★ 팀 원본에 `loadout:false`가 박히는 경우**(2026-07-17 5차, 실측으로 실재 확인): 규칙 B(프로젝트 false > 유저 true)로 loadout이 자기를 끈다. 팀이 `.claude/settings.json`에 loadout을 명시적으로 끄면(가능성은 낮지만 도달 가능) `preset`의 기준선 리셋이 그걸 그대로 쓴다. §10 4층 방어(자기 id는 false로 안 씀)가 막지만, **이건 §10이 상상한 위험이 아니라 실측된 규칙의 직접 귀결**이다 — 방어를 지우면 안 되는 이유가 더 단단해졌다.
- **Windows 미지원 (known limitation)**: 엔진·훅이 python3 단일이다(결정 37). README에 요구사항으로 명시하고, Windows 지원 요구가 실제로 들어오면 그때 검토한다.
- **버전 의존성**: 모든 실측은 2.1.211 기준이다. Claude Code가 스코프 해석을 바꾸면 §2.1이 다시 뒤집힐 수 있다. `doctor`가 핵심 가정을 런타임에 검증하는 것을 고려할 만하다.

---

## 17. 네이밍 (2026-07-17 확정, 4차 개정)

**도구는 `loadout`, 저장된 항목은 `preset`이다.** ~~단일 어휘 `loadout`으로 통일한다~~는 4차에 폐기 — 둘은 애초에 다른 개념이었다(§17.2).

```
GitHub 저장소  TerryHong97/claude-plugins             ~/projects/claude-plugins/
마켓플레이스   terryhong97                     .claude-plugin/marketplace.json 의 "name"
플러그인       loadout                    plugins/loadout/.claude-plugin/plugin.json 의 "name"
               → 최종 ID: loadout@terryhong97
런타임 링크    ~/.claude/skills/loadout → ~/projects/claude-plugins/plugins/loadout
정의 파일      presets.json              ~/.claude/loadout/presets.json
액션 13개      loadout:install, loadout:uninstall,                    ← 가져오기 (★ 4차 신설)
               loadout:preset, loadout:sync, loadout:status, loadout:doctor,
               loadout:equip, loadout:unequip,                        ← 임시 장착 (★ 5차 재개명)
               loadout:save,
               loadout:list, loadout:new, loadout:edit, loadout:delete
               ~~loadout:adopt~~                                       ← ★ 4차 폐기 (§7.4)
그릇(명사)     preset                     "backend 프리셋" = 예약 시트(묶음)
위상(상태)     team · native · resident · booked · walk-in            ← 플러그인이 왜 켜졌나 (§1.2.1, §17.5)
메타데이터     _loadout {preset, walk_in} · _resident · _native       (_ignore 는 두지 않음)
```

**마켓플레이스 이름이 `terryhong97`(제품명이 아니라 사람)인 이유:** 다른 도구를 같은 마켓플레이스에 얹는다(`something@terryhong97`). `openai-codex`는 코덱스 전용이라 제품명을 넣었지만, 개인 도구 모음은 사람 이름이 확장성이 좋다. GitHub 저장소 이름과 무관하므로(§5.2), 저장소를 나중에 옮기거나 이름을 바꿔도 마켓플레이스 이름은 유지된다.

**★ 이 논거가 1:N을 전제한다.** 이전 판의 §5.2는 1:1이라 **그 확장이 불가능했다** — 도구가 늘면 마켓플레이스도 늘어야 했다. 두 절이 반대 방향을 보고 있었고, 2026-07-17 3차에 §5.2를 1:N으로 고쳐 모순이 해소됐다.

**저장소 이름이 `claude-plugins`인 이유:** `TerryHong97/`가 앞에 붙어 **소유자가 이미 네임스페이스**다. 이름은 "무엇인지"만 말하면 된다. `terry-plugins`로 하면 `TerryHong97/terry-plugins` — Terry가 두 번 나온다. 실제 사례가 전부 그렇게 안 한다: `anthropics/claude-plugins-official`, `42Crunch-AI/claude-plugins`, `adobe/skills`. **저장소 이름은 계약이 아니라 나중에 바꿔도 안전하다**(마켓플레이스 이름만 계약이다 — 등록 키이므로).

**그리고 그 사람 이름은 GitHub 핸들과 일치해야 한다.** 아래 정정 기록이 그 이유다.

> **정정 기록(2026-07-17) — 계정 존재를 확인하지 않았다:** 이 절의 이전 판은 저장소와 마켓플레이스 이름을 저작자의 자칭에서 그대로 따와 **확정**했다. **그 핸들은 이미 다른 사람이 쓰고 있는 활성 계정이었다** — 이 프로젝트와 아무 관계 없는 제3자다(그래서 여기 적지 않는다). 저작자의 실제 핸들은 `TerryHong97`이다.
>
> 그대로 갔다면 **README의 설치 명령이 없는 저장소를 가리키고**(`marketplace add <자칭>/loadout` → 실패), **`owner.url`이 남의 프로필을 가리켰을 것**이다. 뼈대를 만들며 git 커밋 identity를 정하다가 기존 저장소들의 설정을 들여다본 덕에 드러났다 — **찾으려던 것은 이메일이었지 이것이 아니었다.**
>
> **왜 놓쳤나:** 그 자칭은 git `user.name`이었고 대화 내내 그렇게 불렸다. **자칭과 GitHub 핸들이 같으리라고 가정했고, 그 가정은 30초짜리 확인으로 검증할 수 있었는데 하지 않았다.** §8.1이 경고한 패턴이 메커니즘이 아니라 **네이밍**에서 반복된 것이다 — 이 문서는 스코프 해석과 git 인덱스 비트는 집요하게 실측했으면서, 저장소 주소가 실재하는지는 한 번도 묻지 않았다.
>
> **이름을 `terryhong97`로 바꾼 근거는 기술적 충돌이 아니다.** 마켓플레이스 이름과 GitHub 핸들은 별개 네임스페이스라 남의 핸들과 같은 이름을 써도 아무것도 깨지지 않는다(codex가 증명한다 — 저장소 `openai/codex-plugin-cc`, 마켓플레이스 `openai-codex`). 바꾼 이유는 **귀속의 정확성**이다: 마켓플레이스 이름을 보고 출처를 찾아간 사람이 엉뚱한 사람을 만난다. 이 프로젝트의 목표가 "오픈소스 제품처럼"(§1.1)인 이상, 이름이 저자를 가리키지 않으면 목표 자체가 훼손된다.

### 17.1 왜 `loadout`인가

- **의미가 정확하다.** "임무에 맞춰 고른 장비 세트" — 실제 동작과 일치한다. `preset`("미리 맞춰둔 설정값")은 카메라 프리셋을 연상시켜 실제보다 축소해 말하고, `profile`은 '사용자 프로필'과 겹친다. `mode`는 도구/설치 측면을 못 담고, `env`는 환경변수·conda와, `workspace`는 Claude Code가 이미 느슨히 쓰는 말과 겹친다.
- **충돌이 없다.** Claude Code·git·npm 어디에도 이 개념이 없다.
- **주변 어휘와 은유가 맞는다.** `equip`·`unequip`(장비 장착·해제 — 게임의 정본 동사) / `walk-in`(장착된 것의 위상) / 위상은 거처 계열(native·resident·guest) — §17.5. ~~`adopt`(노획물 편입)~~은 폐기됐다(§7.4).
- **비용:** 게임 용어라 공개 시 README 한 줄의 설명이 필요하다. 감수한다.

### 17.2 도구와 항목을 가른다 — `loadout` ≠ `preset` (2026-07-17, 4차 반전)

**두 개념이다. 이전 판이 하나로 합쳤고 틀렸다.**

```
preset    저장된 이름 붙은 정의            "backend 프리셋"       ← presets.json 안의 항목
walk-in   프리셋 밖에서 equip 한 낱개       "vercel 을 장착해뒀다"
loadout   이 워크트리에 실제로 걸린 구성    = preset + walk-in    ← 도구 이름이기도 하다
```

**설계 자신의 자료구조가 증거다.**

```json
"_loadout": { "preset": "backend", "walk_in": ["vercel@claude-plugins-official"] }
```

**로드아웃이 프리셋을 담고 있다.** 같은 것일 수 없다. `save`의 출처 5갈래 분해(team/native/resident/**booked**/walk-in — §7.2)도 다섯을 나란히 놓고, §7.3은 "`walk-in`이 버려지는 시점"을 프리셋과 따로 다룬다.

> **정정 기록(2026-07-17, 4차) — 없는 개념을 아꼈다:** 이 절의 이전 판은 항목을 `kit`/`set`/`rig`로 분리하는 안을 검토하고 폐기하며 이렇게 적었다 — **"단어 하나를 아끼는 것보다 개념 하나를 아끼는 게 낫다."** 원칙은 옳지만 **개념이 애초에 하나가 아니었다.** 아낄 것이 없었다. 합친 결과는 절약이 아니라 **`_loadout.preset`이라는, 자기 안에 자기가 아닌 것을 담은 필드**였다.
>
> **셋이 신호였고 셋 다 놓쳤다.**
>
> **① 개명이 끝까지 못 갔다.** `loadouts.json` → `presets.json`은 바꿨는데 **`_loadout.preset` 필드와 `onConflict=preset`은 그대로 뒀다.** 그 자리에서는 `preset`이 아니면 말이 안 되기 때문이다. **개명이 저항하는 자리가 개념의 경계였다.**
>
> **② 예측을 했고 정확히 반대로 나왔다.** 이전 판은 *"어색함은 파일 경로 한 곳에서만 나타나고 **사용자는 그걸 거의 안 본다**(보는 것은 `/loadout backend`)"*라고 적었다. 4차 대화에서 **사용자는 항목을 "프리셋"이라 열 번 넘게 불렀고, "로드아웃"이라 부른 적이 한 번도 없다.** 저장된 정의를 가리킬 일이 드물다는 예측이 틀렸다 — 그것이야말로 사용자가 하루 종일 말하는 대상이었다.
>
> **③ 어색함을 스스로 지적하고 넘겼다.** 이전 판이 첫 문장에 `~/.claude/loadout/loadouts.json`("loadout의 loadouts")이 어색하다고 적어놓고 "사용자는 안 보니까 괜찮다"고 해명했다. **§8.8이 기록한 그 패턴이다 — 이름이 어색하면 취향이 아니라 구조 오류의 증상.** `~/projects/plugins/loadout`(반증 8)에 이어 **같은 교훈이 세 번째로 걸렸다.**
>
> **가른 결과 그 어색함이 사라진다:** `~/.claude/loadout/presets.json` — loadout이라는 도구가 preset들을 갖는다. 자연스럽다.

**그래서 액션들이 각자 무엇을 만지는지가 이름에서 드러난다.**

| 만지는 것 | 액션 |
|---|---|
| **preset** (저장된 정의·묶음) | `preset <이름>` · `list` · `new` · `edit` · `delete` |
| **walk-in** | `equip` · `unequip` |
| **native / resident** (위상) | `doctor` 의 세 갈래 (§10.2) |
| 현재 **loadout** → 새 **preset** | `save <이름>` |
| 현재 **loadout** (booked + walk-in) | `status` |

### 17.2.1 왜 `apply`가 아니라 `preset`인가

`/loadout:preset backend`는 **`_loadout.preset` 필드를 `backend`로 세팅하는 것**이고, 이름이 그걸 그대로 말한다. 사용자가 이 이름을 제안하며 읽은 방식이 정확히 그것이다 — *"백엔드 프리셋으로 해줘"*.

**명사-세터 선례가 있다:** `rustup default stable`, `rbenv local 3.2`. 둘 다 명사가 "무엇을 세팅하는지"를 말하고 인자가 값이다.

**폐기한 대안 `use`**(`/loadout:use backend` — `nvm use 18`, `kubectl config use-context` 선례): 동사라 13개 중 일관되지만 **"무엇을" 쓰는지 말하지 않는다.** `preset`은 말한다.

**감수한 단점 둘:** ① 13개 중 유일한 명사다. ② 인자 없이 `/loadout:preset`만 치면 "프리셋 보여줘"로 읽힐 여지가 있다(그건 `status`의 일이다) — 엔진이 인자 없는 호출을 거부하고 `status`를 안내한다.

### 17.3 왜 스킬 이름을 비틀지 않았나 — 근거가 바뀌었고 결론은 살았다

`save`·`add`·`new`·`delete`는 전부 일반 동사라 오탐 위험이 크다.

> **이 절의 이전 판이 적은 근거:** "`disable-model-invocation: true`가 하위 스킬을 listing에서 아예 빼므로 오탐 경로가 성립하지 않는다." 그리고 스스로 조건을 달았다 — **"단 이 결정은 §14.1의 검증에 의존한다. 만약 `disable-model-invocation`이 슬래시까지 막고 `skillOverrides` 대안도 실패하면, 오탐 방어를 description으로 옮겨야 하며 그때 이름도 재검토 대상이 된다."**
>
> **그 시나리오가 정확히 실현됐다**(§3.10). 문서가 자기 붕괴 조건을 옳게 예측한 드문 경우다.

**그런데 이름은 재검토 대상이 아니다.** 예고한 조건문의 앞부분("방어를 description으로 옮긴다")만 발동하고 뒷부분("이름도 재검토")은 발동하지 않는다. §3.5의 실측이 이유다.

```
"this string is what Claude matches the user's request against"     ← 매칭 대상은 description
```

**`save`라는 이름 때문에 오탐이 나는 게 아니라 description이 넓어서 난다.** 이름을 `freeze-loadout`으로 비틀어도 description이 "저장한다"고 말하면 똑같이 걸린다. 방어는 description에서 해야 하고, 거기서 이미 하고 있다(§5.7).

**그리고 자동완성은 이름 기반이다.** `/loadout:` 뒤에 나열되는 것이 이름이므로 **짧고 자연스러운 이름이 오히려 유리하다.** 하위 스킬을 살린 이유가 발견 가능성인데(§5.6), 이름을 비틀면 그 이유를 스스로 깎는다.

**즉 예고된 조건문이 절반만 맞았다.** "description으로 옮긴다"는 옳았고 "그러면 이름도 재검토"는 틀렸다 — **두 가지가 연동된다고 본 것이 오해였고, 실은 독립이었다.**

### 17.4 세 층을 어휘로 가른다 — `install` / `equip` / `preset` (4차, 5차 개정)

사용자가 `add`를 `install`로 오해했다. **이름이 층을 안 드러냈기 때문이다.**

```
install   플러그인을 이 컴퓨터로 가져온다 (+ 층위 배치)          1회. 기계 층위
equip     이미 설치된 것을 이 워크트리에만 임시로 켠다           워크트리별. 프리셋 '밖'(walk-in)
preset    프리셋을 이 워크트리에 통째로 건다                      워크트리별. 프리셋 '안'
```

**`add`는 셋 중 어느 것이든 될 수 있는 단어였다.** `equip`은 아니다 — 장비는 **가지고 있어야**(= 설치돼 있어야) 장착할 수 있으므로 `install`과의 선후가 어휘에 박혀 있고, 장착의 목적지는 항상 **지금 입고 있는 것**(현재 로드아웃)이지 저장된 정의가 아니므로 `edit`(프리셋 정의에 추가)와도 갈린다. `preset`(세트 전체)과 `equip`(아이템 하나)의 크기 차이도 드러난다.

> **정정 기록(2026-07-17, 5차) — `attach` → `equip`:** 4차는 이 자리를 `attach`/`detach`로 정하며 "총기 부착물 은유에 맞다"를 근거로 들었다. **사용자가 어색함을 짚었고, 진단하니 그 근거가 부정확했다** — 게임에서 attach는 총기에 조준경을 다는 **부품 층위**의 동사다. 아이템을 로드아웃에 넣는 행위의 정본 동사는 **equip(장착)**이고, 우리가 다루는 것은 플러그인 하나 = 아이템이다. **은유를 쓰려면 그 세계의 정본 어휘를 써야 한다** — 같은 세계의 비슷한 단어로는 부족하다.
>
> **커맨드와 위상의 어휘가 다른 계열인 것은 결함이 아니라 분업이다.** 커맨드는 조작 어휘(장비 계열 — `/loadout:equip`), `status` 출력은 상태 어휘(거처 계열 — `walk-in`)이고, 둘은 description 한 줄("equips it here as a walk-in — dropped when you switch presets")에서 만난다. 두 계열을 하나로 합치는 유일한 길이던 `walkin`/`walkout`은 커맨드 직관 부족으로 탈락했다(사용자 판정).

**폐기한 후보 전체:** `on`/`off`(범용 토글로 오독 — booked·team도 끌 수 있어 보임), `add`/`drop`(install 혼동은 완화됐으나 "프리셋에 add" = `edit`의 일로 읽히는 모호성이 남음), `walkin`/`walkout`(위), `checkin`/`checkout`(git checkout과 정면 충돌), `borrow`/`return`(빌려주는 주체가 없음), `invite`/`dismiss`(초대받은 손님은 booked에 가까움), `clip`/`unclip`·`slot`/`unslot`(타 어휘와 겹치거나 부자연), `try`/`drop`(비대칭).

### 17.5 위상 이름 — 거처 계열 (2026-07-17, 5차 확정)

**플러그인이 "왜 켜졌나"의 다섯 위상(§1.2.1)에 거처(residency) 은유를 쓴다.** 하나의 그림이 다섯을 관통한다 — 얼마나 그곳에 속하나.

```
native    (was pinned)   원주민   태생부터 어디든        ← loadout 이 첫 native
resident  (was _always)  거주자   전입신고한 워크트리마다 산다
guest                    손님     이 워크트리에 왔다 (부모 tier)
├ booked   (was preset 출처)  단골   예약하고 온다 = 저장·반복
└ walk-in  (was extra)        뜨내기  예약 없이 그때만 = 임시
team                     외부     내가 정하는 게 아님
```

**왜 이 계열인가:**

- **넓이가 이름 순서에 담긴다.** native > resident > guest 로 "속함"이 줄어든다. 그리고 이 순서가 **단단함**과도 일치한다 — native(마스터 스위치, 못 뗌·§4.6.1) → resident(관리되며 뺄 수 있음) → guest(임시). 넓이와 강도가 한 축에서 같이 움직인다.
- **`booked`/`walk-in`이 저장 여부를 정확히 집는다.** 호텔·식당의 표준 대비다 — 예약하고 온 손님(booked=프리셋에 등록=재사용) vs 예약 없이 온 손님(walk-in=일회). "다시 오느냐"가 곧 "저장했느냐"다.
- **`native`가 loadout 자신을 설명한다.** loadout은 모든 워크트리에 태생부터 있는 첫 native다(§10). "왜 loadout만 유저 스코프 예외인가"가 이름 하나로 풀린다.
- **`preset`(그릇)과 층위가 갈린다.** 예약 시트가 `preset`이고 거기 오른 플러그인이 `booked`다. 명사(그릇) vs 상태(멤버)라 문법도 다르다 — 겹치지 않는다(§1.2.1).

**두 층위 표기 규칙 — 이걸 지켜야 문서가 안 흔들린다:**

```
preset      항상 "그릇"을 뜻한다 — 묶음·명령·파일·_loadout.preset 필드
booked      항상 "상태"를 뜻한다 — 이 플러그인이 프리셋 멤버라서 켜졌다
```

**폐기한 대안:** `pinned`(넓이는 담으나 저장 축과 안 엮임), `global`(클로드코드 스코프의 "everywhere"와 헷갈림), `always`/`extra`(성질은 맞으나 계열 통일감 없음 — 서로 다른 은유). `guest` 부모 아래 `regular`/`booked` 후보 중 `booked`를 택한 이유는 "예약(프리셋 등록)"을 직접 말해서다. 최상위 `mine`은 클로드코드 user 스코프와 충돌해 피했다.

---

## 18. 한 문장 요약

데스크톱의 자동 Git 워크트리와 Claude Code의 **`project` 스코프 `enabledPlugins`**를 결합하고, **커밋하지 않은 채 git에서 숨기면**(tracked면 `skip-worktree`, untracked면 `exclude`), 저장소 하나를 유지하면서 워크트리마다 다른 플러그인 조합을 켤 수 있다. **팀이 커밋한 원본이 기준선** 역할을 하여 전환·충돌·저장을 모두 해결하고, **유저 스코프는 `loadout`(첫 `native`)을 제외하고 OFF**로 두어 워크트리에서만 켠다. 플러그인이 켜지는 이유는 정확히 다섯 위상이다 — **team · native · resident · booked · walk-in**(§1.2.1).
