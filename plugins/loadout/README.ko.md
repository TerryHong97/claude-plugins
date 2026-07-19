# loadout

[![English](https://img.shields.io/badge/English-8b949e?style=flat-square)](README.md) [![한국어](https://img.shields.io/badge/한국어-2ea44f?style=flat-square)](README.ko.md)

**git 워크트리마다 서로 다른 Claude Code 플러그인 조합을 켠다. 하나의 저장소, 여러 개의 loadout.**

> *loadout*은 게임에서 빌려온 말이다 — 지금 수행할 임무에 맞춰 고르는 장비 한 벌.

> **상태: `v0.1.0`, 프리릴리스.** 엔진·훅·13개 커맨드·문서가 구현되어 있고, 71개
> 테스트 스위트와 10/10 오탐 프로브로 검증됐다. 아직 태그하거나 릴리스로 push하지는
> 않았다. [`docs/loadout/DESIGN.md`](../../docs/loadout/DESIGN.md) 참조.

## 개요

플러그인 10개를 설치하면 모든 세션이 그 10개를 전부 받는다. 지시문이 서로 충돌하고,
MCP 서버와 스킬 메타데이터가 컨텍스트를 잡아먹으며, 뭔가 오작동해도 어느 플러그인이
그랬는지 알 수 없다.

하지만 원하는 건 플러그인을 *더 적게* 쓰는 게 아니라 **업무마다 다른 걸** 쓰는 것이다.
조합이 겹치기 때문에 "이 플러그인 켜져 있나?"는 기계 단위가 아니라 워크트리 단위로
답해야 한다:

```
frontend = A, B, C      backend = C, D, E      bugfix = B, E, F
```

Claude Code에는 워크트리별 스위치가 없다. loadout이 그걸 더한다. **preset**은 이름
붙인 플러그인 집합이고, 그걸 워크트리에 적용하면 **바로 그 워크트리에서만** 정확히 그
플러그인들이 켜진다. 같은 저장소의 다른 워크트리는 건드리지 않는다.

## 설치

```bash
claude plugin marketplace add TerryHong97/claude-plugins
claude plugin install loadout@terryhong97
```

loadout은 유저 스코프에 설치되어 모든 워크트리에서 켜진 채로 있다 — 항상 쓸 수 있어야
하는 유일한 플러그인이기 때문이다. loadout을 통해 관리하는 *다른* 플러그인은 preset이
켤 때까지 꺼져 있다 — [층위(Tiers)](#층위) 참조.

## 빠른 시작

```bash
# 새 워크트리에서
/loadout:install github.com/acme/feature-dev guest   # 머신에 설치하되 기본은 꺼짐
/loadout:new backend --plugins feature-dev@…,supabase@…
/loadout:preset backend        # 이 워크트리는 이제 정확히 backend 집합을 돌린다
/loadout:status                # 여기서 뭐가 켜져 있고, 각 플러그인이 왜 켜졌는지
```

워크트리를 다른 종류의 작업으로 커맨드 하나에 전환한다:

```bash
/loadout:preset frontend       # 팀 기준선으로 리셋한 뒤 frontend를 적용한다
```

## 커맨드

13개 전부 `/loadout:` 아래에서 자동완성된다.

| 커맨드 | 하는 일 |
|---|---|
| `status` | 이 워크트리에서 뭐가 켜져 있는지, 각 플러그인이 켜진 이유. |
| `list` | 정의한 preset 목록. 여기 적용된 것을 표시. |
| `preset <name>` | preset을 이 워크트리에 적용(전환하는 방법이기도 하다). |
| `sync` | 로드아웃은 유지한 채 팀의 기준선 변경을 끌어온다. |
| `equip <plugin@mp>` | 설치된 플러그인 하나를 **여기서만** 켠다(walk-in). |
| `unequip <plugin@mp>` | `equip`을 되돌린다. |
| `save <name>` | 이 워크트리의 현재 로드아웃을 새 preset으로 저장. |
| `new <name>` | 새 preset을 정의(`--from <preset>`, `--plugins a@b,c@d`). |
| `edit <name>` | preset에 플러그인을 추가/제거하거나 이름을 바꾼다. |
| `delete <name>` | preset을 삭제(먼저 확인). |
| `install <url\|id> <tier>` | 플러그인을 층위와 함께 설치: `native`, `resident`, `guest`. |
| `uninstall <id>` | 플러그인을 제거하고 preset의 참조를 정리(먼저 확인). |
| `doctor [--fix]` | 로드아웃을 무력화하는 설정을 진단(하고 수리). |

## 층위

켜진 플러그인은 정확히 하나의 이유로 켜져 있다 — 그것의 **상태(status)**:

| 층위 | 켜진 이유 |
|---|---|
| `team` | 팀이 `.claude/settings.json`에 커밋했다. preset이 배제하지 않는 한 모든 워크트리가 받는다 |
| `native` | **어디서나** 켜지도록 설치됐다(loadout 자신처럼). 유저 스코프에서 켜진 채 남는 유일한 층위 |
| `resident` | **당신이 작업하는 모든 워크트리**에서 켜진다 |
| `booked` | **적용된 preset**의 멤버 |
| `walk-in` | **여기서 임시로 equip**했다. 다음 preset 전환 때 빠진다(유지 옵션 없으면) |

여럿에 해당할 때의 우선순위: `native > resident > booked > walk-in > team`. **preset**은
저장된 묶음이고, **booked**는 그 묶음에서 온 플러그인의 상태다.

## 작동 원리

`project` 스코프는 디렉터리별이다 — 유일하게 그런 스코프다. 이전 설계들은 이걸
외면했는데, `.claude/settings.json`이 팀이 커밋하는 파일이고 아무도 자기 개인
플러그인 목록을 풀 리퀘스트에 올리고 싶어 하지 않기 때문이었다.

하지만 **파일의 종류와 커밋은 분리 가능한 두 가지다.** 워크트리의
`.claude/settings.json`은 당신의 로드아웃을 담은 채, 그저 그 워크트리를 떠나지 않으면
된다:

| 파일이… | 숨기는 방법 | 이유 |
|---|---|---|
| **untracked** (팀이 안 씀) | `.git/info/exclude` | exclude는 untracked 파일에만 듣는다 |
| **tracked** (팀이 커밋함) | `git update-index --skip-worktree` | 여기선 exclude가 무효. 인덱스 비트만이 유일한 지렛대 |

두 모드, 그 사이로 모든 파일이 덮인다. 한편 git은 팀이 커밋한 버전을 온전히 지키는데,
이게 결국 핵심 트릭이다: **`git show HEAD:`가 기준선이다.** 로드아웃을 전환하면 이걸로
리셋되므로 아무것도 누적되지 않는다. 충돌은 이것과 비교해 판정한다. 로드아웃을 저장할
땐 이것과 diff해서 "팀이 켠 것"과 "내가 켠 것"을 구분한다.

상태 파일 없음. 데몬 없음. 무언가를 fork하지도 않는다. SessionStart 훅이 파일 넷을
읽고(~14ms) 문제가 있을 때만 말한다 — 상태 대시보드를 먼저 들이밀지 않는다.

## 설계

[`docs/loadout/DESIGN.md`](../../docs/loadout/DESIGN.md)가 진짜 문서다 — 메커니즘,
Claude Code 2.1.211과 git의 실측된 40여 가지 동작, 모든 엣지 케이스, 그리고 시도했다
버린 대안들과 그 이유까지. [`ENGINE.md`](../../docs/loadout/ENGINE.md)는 엔진의 인터페이스
계약이고, [`BUILD.md`](../../docs/loadout/BUILD.md)는 구현 계획이다.

이 문서는 반증되도록 쓰였다. 그 안의 전제 여덟 개가 이미 실측으로 뒤집혔고, 그중 하나는
설계 전체가 딛고 서 있던 것이었다. 각각은 조용히 고치는 대신 기록으로 남겼다.

## 라이선스

MIT © 2026 TerryHong97

---

> 이 문서는 [English README](README.md)의 번역본입니다. 원문이 항상 최신입니다.
