# loadout

[![English](https://img.shields.io/badge/English-8b949e?style=flat-square)](README.md) [![한국어](https://img.shields.io/badge/한국어-2ea44f?style=flat-square)](README.ko.md)

**git 워크트리마다 서로 다른 Claude Code 플러그인 조합을 켭니다 — 하나의 저장소, 여러 개의 loadout.**

> *loadout*은 게임에서 빌려온 말입니다 — 지금 수행할 임무에 맞춰 고르는 장비 한 벌.

> **상태: `v0.1.2`** — 엔진·SessionStart 훅·13개 커맨드·문서가 모두 구현됐고, 82개 테스트
> 스위트와 10/10 오탐 프로브로 검증됐습니다. 전체 설계는
> [`docs/loadout/DESIGN.md`](../../docs/loadout/DESIGN.md)에 있습니다.

## 문제

Claude Code 플러그인 10개를 설치해 뒀다고 해보겠습니다. 어떤 작업도 그 10개를 다 쓰지는
않습니다. **프론트엔드** 워크트리에서는 디자인 시스템과 컴포넌트 라이브러리가 필요하고,
**백엔드** 워크트리에서는 데이터베이스 플러그인과 API 도우미가 필요하며, 잠깐의 **버그
사냥**에는 그중 아무것도 필요 없습니다.

그런데 플러그인은 머신 단위로 전부-아니면-전무입니다. 매 세션이 10개를 통째로 불러옵니다 —
스킬과 MCP 서버가 컨텍스트에 쌓이고, 지시문이 서로 부딪히며, 무언가 오작동해도 어느
플러그인 탓인지 알 수 없습니다. 작업을 바꿀 때마다 손으로 껐다 켤 수도 있지만, Claude
Code에는 전역 on/off 목록 하나뿐입니다. *"이 셋만, 그런데 이 워크트리에서만"*이라고 말할
방법이 없습니다.

즉 "이 플러그인이 켜져 있나?"는 **워크트리 단위** 답이 필요한데, Claude Code는 머신 단위
답만 줄 수 있습니다.

## loadout이 하는 일

loadout은 그 없던 스위치를 더해 줍니다. **preset**은 한 종류의 작업을 위한, 이름 붙은
플러그인 집합입니다. 이를 워크트리에 적용하면 정확히 그 플러그인들만 켜집니다 — **바로
거기서만, 다른 곳은 그대로입니다**:

```
frontend  →  design-system, component-lib
backend   →  supabase, api-helper
bugfix    →  (추가 없음)
```

워크트리를 다른 preset으로 바꾸는 것은 커맨드 한 번입니다 — loadout이 먼저 깨끗한 기준선으로
리셋하므로 이전 작업의 흔적이 새어들지 않습니다. 워크트리는 값이 싸므로, 작업 종류마다 하나씩
두고 각자 자신의 loadout을 지니게 하면 됩니다. 그리고 이 모든 것은 팀원에게 전혀 보이지
않습니다([내부 원리](#내부-원리) 참조).

## 설치

```bash
claude plugin marketplace add TerryHong97/claude-plugins
claude plugin install loadout@terryhong97
```

loadout 자신은 모든 워크트리에서 켜진 채로 있습니다 — 항상 쓸 수 있어야 하는 유일한
플러그인이기 때문입니다. loadout으로 관리하는 나머지는 preset이 켤 때까지 꺼져 있습니다.

## 빠른 시작

```bash
# 워크트리에서 "backend" 작업을 준비하며
/loadout:install https://github.com/acme/db-helper guest   # 머신에 설치하되 기본은 꺼짐
/loadout:new backend --plugins db-helper@acme,api-tools@acme
/loadout:preset backend      # 이 워크트리는 이제 정확히 backend 집합을 돌립니다
/loadout:status              # 여기서 무엇이 켜졌고, 각 플러그인이 왜 켜졌는지

# 나중에 — 같은 워크트리, 다른 작업
/loadout:preset frontend     # 팀 기준선으로 리셋한 뒤 frontend를 적용
```

모든 커맨드는 `/loadout:` 아래에서 자동완성되며, 동사 뒤에 자연어를 붙여도 됩니다 —
`/loadout:install https://github.com/acme/db-helper 이거 guest로 설치해줘`처럼, 인자만 딱
넣지 않아도 작동합니다.

## 커맨드

**둘러보기**
- `status` — 이 워크트리에서 무엇이 켜져 있고, 각 플러그인이 켜진 이유를 보여줍니다
- `list` — 정의한 preset 목록과, 아직 넣을 수 있는 설치된 플러그인들을 보여줍니다

**워크트리 전환**
- `preset <name>` — 이 워크트리에 그 preset의 플러그인만 켭니다 (전환하는 방법이기도 합니다)
- `sync` — 로드아웃은 유지한 채 팀의 기준선 변경을 끌어옵니다

**이 워크트리에만 임시로 추가**
- `equip <plugin>` — 설치된 플러그인 하나를 여기서만 임시로 켭니다 (*walk-in*)
- `unequip <plugin>` — `equip`을 되돌립니다

**preset 만들기**
- `new <name>` — preset을 정의합니다 (`--from <preset>`로 복사, `--plugins a@b,c@d`로 채우기)
- `edit <name>` — 플러그인을 추가·제거하거나 이름을 바꿉니다
- `save <name>` — 지금 여기 켜진 조합을 새 preset으로 저장합니다
- `delete <name>` — preset을 삭제합니다 (먼저 확인)

**플러그인을 머신에 올리기**
- `install <url|id> <tier>` — 설치하고 층위에 배치합니다: `native`, `resident`, `guest`
- `uninstall <id>` — 플러그인을 제거하고, 그것을 참조하던 preset을 정리합니다 (먼저 확인)

**건강 관리**
- `doctor [--fix]` — 로드아웃을 조용히 무력화하는 설정을 찾아 수리합니다

## 왜 이 플러그인이 켜졌나

`status`는 켜진 플러그인마다 켜진 이유를 **하나**씩 알려줍니다 — 그것의 **층위(tier)**입니다:

| 층위 | 켜진 이유 |
|---|---|
| `team` | 팀이 `.claude/settings.json`에 커밋했습니다. preset이 배제하지 않는 한 모든 워크트리가 받습니다 |
| `native` | **어디서나** 켜지도록 사용자가 설치했습니다(loadout 자신처럼). 머신 전역에서 켜진 채 남는 유일한 층위입니다 |
| `resident` | **사용자가 작업하는 모든 워크트리**에 따라붙습니다 |
| `booked` | **여기 적용된 preset**의 멤버입니다 |
| `walk-in` | 사용자가 **여기서 임시로 equip**했습니다. 다음 preset 전환 때 빠집니다(유지하지 않는 한) |

여럿에 해당할 때는 더 넓은 약속이 이깁니다:
`native > resident > booked > walk-in > team`. (헷갈리기 쉬운 두 단어: **preset**은 저장된
집합이고, **booked**는 그 집합 *때문에* 켜졌을 때의 플러그인 상태입니다.)

## 내부 원리

*선택 — 워크트리별 스위치가 어떻게 가능한지 궁금하실 때만 읽으셔도 됩니다.*

Claude Code의 `project` 스코프는 유일하게 디렉터리별이지만, 설계는 오랫동안 이를 피했습니다.
`.claude/settings.json`은 팀이 커밋하는 파일이고, 아무도 자신의 개인 플러그인 목록을 풀
리퀘스트에 올리고 싶어 하지 않기 때문입니다. 핵심 트릭은 **파일과 커밋이 분리 가능하다**는
점입니다 — 워크트리의 `.claude/settings.json`은 사용자의 로드아웃을 담은 채, 그저 그
워크트리를 떠나지 않으면 됩니다:

| 파일이… | 숨기는 방법 | 이유 |
|---|---|---|
| **untracked** (팀이 안 씀) | `.git/info/exclude` | exclude는 untracked 파일에만 듣습니다 |
| **tracked** (팀이 커밋함) | `git update-index --skip-worktree` | 여기서는 exclude가 무효입니다. 인덱스 비트만이 유일한 지렛대입니다 |

두 모드 사이로 모든 경우가 덮입니다 — 그리고 git은 팀이 커밋한 버전을 온전히 지킵니다.
이것이 전부의 핵심입니다: **`git show HEAD:`가 기준선입니다.** preset을 바꾸면 이것으로
리셋되고(아무것도 누적되지 않습니다), 충돌은 이것과 비교해 판정하며, `save`는 이것과
diff하여 *"팀이 켠 것"*과 *"사용자가 켠 것"*을 구분합니다.

상태 파일 없음, 데몬 없음, 무언가를 fork하지도 않습니다. SessionStart 훅이 파일 넷을
읽고(~14 ms) 정말 문제가 있을 때만 말합니다 — 세션 시작에 대시보드를 먼저 들이밀지
않습니다.

## 문서

- [`docs/loadout/DESIGN.md`](../../docs/loadout/DESIGN.md) — 진짜 문서입니다: 메커니즘,
  Claude Code와 git의 실측된 40여 가지 동작, 모든 엣지 케이스, 그리고 시도했다 버린 대안들과
  그 이유까지 담고 있습니다.
- [`docs/loadout/ENGINE.md`](../../docs/loadout/ENGINE.md) — 엔진의 인터페이스 계약입니다.
- [`docs/loadout/BUILD.md`](../../docs/loadout/BUILD.md) — 구현 계획입니다.

이 설계는 반증되도록 쓰였습니다: 전제 여덟 개가 이미 실측으로 뒤집혔고 — 그중 하나는 설계를
떠받치던 것이었습니다 — 각각은 조용히 고치는 대신 기록으로 남겼습니다.

## 라이선스

MIT © 2026 TerryHong97

---

> 이 문서는 [English README](README.md)의 번역본입니다. 원문이 항상 최신입니다.
