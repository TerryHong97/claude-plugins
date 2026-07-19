# `loadout` 구현 계획

> **상태: 초안 — 사용자 검토 대기.** 승인되면 이 순서대로만 구현한다.
> "무엇을"은 [DESIGN.md](DESIGN.md), "정확한 입출력"은 [ENGINE.md](ENGINE.md)가 명세한다. 이 문서는 **"어떤 순서로 만들고 각 단계를 어떻게 검증하나"**만 다룬다.

---

## 0. 원칙

1. **ENGINE.md가 상전이다.** 구현 중 계약과 어긋나는 지점이 나오면 코드를 멈추고, 계약을 먼저 고치고(이유 포함) 커밋한 뒤 재개한다.
2. **마일스톤 = 커밋 단위.** 각 마일스톤은 완료 기준·검증 방법·"여는 실측"(§14.2 잔여 항목의 해소 지점)을 갖는다. 검증 결과는 커밋 메시지에 요약한다.
3. **사용자 실환경 보호.** 쓰기 테스트는 격리 환경에서만(§4). 실환경은 읽기 전용 검증과 M8 E2E(백업-복구 프로토콜)에서만 쓴다.
4. **실패의 반경 순으로 만든다.** 읽기 → 내 자산 파일 쓰기 → 워크트리 쓰기 → 외부 CLI 조작. 각 단계가 이전 단계의 검증기를 재사용한다.

## 1. 산출물

```
plugins/loadout/
  bin/loadout                        엔진. python3 단일 파일(대상 3.9+), stdlib 전용. ~1,200줄 추정
  hooks/hooks.json                   SessionStart 선언
  hooks-handlers/session-start.py    판정 5종(§9.2). 엔진을 모듈로 import 해 재사용
  commands/*.md                      13개 — 직행 9(!) + 지시문 4(new·edit·delete·uninstall)
  references/errors.md               exit-2 코드 → 사용자에게 물을 질문 스크립트
  references/tiers.md                위상 5개 설명 + "왜 이게 켜져 있죠" 답변 규칙
  references/conflicts.md            mode·onConflict 상세
  SKILL.md                           개정 — exit-2 프로토콜 절 + references 링크
tests/
  fixture.sh                         스크래치 저장소·워크트리·설정 픽스처 생성기
  run.sh                             케이스 러너 (exit 코드·--json 어서션)
evals/                               오탐 방어 스위트 (claude plugin eval)
```

## 2. 엔진 내부 구조

단일 파일, 섹션 9개. 훅이 import 하므로 `if __name__ == "__main__"` 패턴.

```
S1  env/상수      <CFG> 해석($CLAUDE_CONFIG_DIR|~/.claude), 자기 위치·자기 id 런타임 계산
S2  fs/json       원자적 쓰기(tmp+rename+.bak), 미지 키 보존 병합
S3  git 층        워크트리/메인 판별, show HEAD:, skip-worktree, exclude
S4  CLI 층        subprocess("claude", ...) — PATH 로 찾음(테스트 심 가능), 호출 후 파일 재독 검증
S5  상태 모델     파일 5종 → State 객체. ★ 위상 판정이 여기 (아래)
S6  출력 층       사람용 표·--json·REFUSED 헬퍼·종료 코드
S7  쓰기 파이프라인  ENGINE §0.5 의 5단계를 래퍼 하나로 — 쓰기 액션은 전부 이걸 통과
S8  액션 13       핸들러 각 30~80줄. 로직은 S1~S7 재사용, 핸들러엔 분기만
S9  디스패치      argparse
```

**위상 판정(S5) — 이 엔진의 심장.** 플러그인마다 (켜짐 여부, 위상) 하나를 계산한다:

```
켜짐 여부 = project[id] if 있음 else user[id] if 있음 else False     ← §4.6.1 규칙 A+B
위상(켜진 이유, 정확히 하나 — ENGINE §2.2 우선순위):
  자기 자신                      → native (this tool)
  user true ∧ _native 등재       → native
  user true ∧ 미등재             → native 후보 (anomaly UNRECORDED_NATIVE)
  _resident 등재                 → resident
  현재 프리셋 멤버               → booked
  _loadout.walk_in 등재          → walk-in
  팀 원본 true                   → team
  그 외 project true             → unknown (출처 불명 — save 의 안전망)
```

## 3. 마일스톤

| M | 만드는 것 | 완료 기준 | 여는 실측 |
|---|---|---|---|
| **M0** | 정찰·격리 확인 (코드 0줄) | ~~`CLAUDE_CONFIG_DIR` 격리 실측~~ ✔ (2026-07-19 — 완전 격리 확인, ENGINE §0.4 보정) · ~~python3 대상 버전~~ ✔ (3.9+) · 착수 직전 `enable/disable/list --help` 재훑기(§8.6) | — |
| **M1** | S1~S6 + `status`·`list` | 실환경(읽기라 안전)에서 ENGINE §2.2·2.3 출력과 자소 단위 일치. 스크래치 워크트리에서 위상 8케이스 표 통과 | — |
| **M2** | 테스트 하네스 | `bash tests/run.sh` 그린 — M1 기능 회귀 ~10케이스로 하네스 자체를 검증 | — |
| **M3** | `new`·`edit`·`delete`·`save` | 5갈래 분해 픽스처(다섯 위상 + unknown 혼합) 통과, `UNKNOWN_ORIGIN`→`--with` 왕복, `NAME_TAKEN`, `delete --yes` 2단계 | — |
| **M4** ★최대 난도 | S7 파이프라인 + `equip`·`unequip`·`preset`·`sync` | 검증 매트릭스: {tracked, untracked} × {메인 거부} × {팀 원본에 `loadout:false` → self-defense 롤백} × {`--keep-walkins`} × {멱등 재실행}. §3.2 실측표(I·N·Q·L2) 재현 | — (전부 기실측 위) |
| **M5** | `install`·`uninstall` | L2 격리에서: URL 경로(디렉터리 마켓플레이스 = 이 저장소 자신), `CHOICE_REQUIRED`(플러그인 2개 픽스처 마켓플레이스), `TIER_REQUIRED`, 층위 이동, `--yes` | `marketplace add` → `known_marketplaces.json` 반영이 동기인가 |
| **M6** | 훅 | 판정 5종 픽스처 통과 + 실측 시간 < 0.1s + 실세션에서 출력 확인 | §14.2-4: 훅이 재시작 없이 반영되는가 |
| **M7** | `commands/` 13 + SKILL.md 개정 + `references/` 3 | 각 커맨드 `claude -p` 스모크. 자동완성은 **재시작 후 사용자 확인**(§14.1 — 목록은 세션 시작에 굳음) | — |
| **M8** | eval + 실전 E2E | eval 스위트(트리거 5+ · 스킵 5+) 통과. **kurve 워크트리 2개**에서 실전: 사용자 presets 인터뷰(미결 — 핸드오프 §5) → 실제 적용 | §8.6: `eval --help`·`eval init` 선행 / §14.2-1: MCP 재시작 연결 |

**M8 이후는 릴리스**(§5.4)로, 이 계획의 범위 밖이다.

## 4. 테스트 3층

| 층 | 수단 | 격리 | 무엇을 검증 |
|---|---|---|---|
| **L1 유닛** (M2~) | `HOME` 오버라이드 + PATH 앞에 **가짜 `claude` 심**(호출 기록·픽스처 변조) | 완전 | 엔진 로직·거부 코드·출력 — 빠르고 결정론적 |
| **L2 통합** (M5~) | **`CLAUDE_CONFIG_DIR` 격리** + 진짜 `claude` CLI + 디렉터리 마켓플레이스 | 완전 (M0 실측) | CLI 실호출 경로 — install/enable 이 실제로 파일을 옳게 쓰나 |
| **L3 E2E** (M8) | 실환경 + kurve 실워크트리. **백업 → 실행 → 검증 → 복구**(§9 프로토콜) | 수동 | 진짜 사용. MCP 재시작, 자동완성, 오탐 |

심이 가능한 이유: 엔진이 CLI를 PATH의 `claude`로 찾는다(S4). 격리가 가능한 이유: 엔진이 `<CFG>`를 CLI와 같은 규칙으로 해석한다(ENGINE §0.4 보정).

## 5. 중단·전환 규칙

- **계약 공백/위반 발견** → 코드 중단 → ENGINE.md 정정(+이유) 커밋 → 재개. (계획 수립 중 이미 2건: `<CFG>` 경로, 위상 중복 우선순위)
- **설계 전제 반전 발견**(§2 스타일) → DESIGN.md 정정이 먼저다. 이 프로젝트에서 열 번 있었다 — 열한 번째를 배제하지 않는다.
- **실환경 오염 감지** → 하던 일보다 복구가 먼저. 백업 목록은 핸드오프 §6.
- **한 마일스톤이 계획의 2배 이상 커지면** → 멈추고 분할을 보고한다.
