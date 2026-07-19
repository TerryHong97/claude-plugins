# terryhong97's Claude Code plugins

[![English](https://img.shields.io/badge/English-8b949e?style=flat-square)](README.md) [![한국어](https://img.shields.io/badge/한국어-2ea44f?style=flat-square)](README.ko.md)

[Claude Code](https://claude.com/claude-code) 플러그인을 담은 작은 마켓플레이스입니다.

```bash
claude plugin marketplace add TerryHong97/claude-plugins
```

그런 다음 아래 플러그인을 `claude plugin install <name>@terryhong97`로 설치하거나,
`/plugin > Discover`에서 찾아볼 수 있습니다.

## 플러그인

| 플러그인 | | |
|---|---|---|
| [**loadout**](plugins/loadout/README.ko.md) | git 워크트리마다 다른 플러그인 조합. | `v0.1.2` |

상세 설명은 각 플러그인의 README에 있습니다. 이 표는 색인일 뿐입니다.

## 저장소 구조

```
.claude-plugin/marketplace.json   카탈로그: 어떤 플러그인이 여기 있는지 + 소개 문구
plugins/<name>/                   플러그인 하나당 디렉터리 하나. 각자 README·LICENSE·
                                  CHANGELOG·버전을 가진다
docs/<name>/                      설계·엔지니어링 문서. 컴포넌트로 스캔되지 않도록
                                  플러그인 디렉터리 밖에 둔다
```

각 플러그인은 독립적으로 버전을 매기고 태그한다(`loadout--v0.1.0`). 저장소 전역
버전은 없다. 배포는 `main`에 push하는 것이다.

## 개발

```bash
claude plugin validate --strict .                # 마켓플레이스 매니페스트
claude plugin validate --strict plugins/loadout  # 플러그인 매니페스트
bash tests/run.sh                                # loadout 테스트 스위트
```

이슈와 풀 리퀘스트로 기여·버그 제보를 환영합니다.

## 라이선스

MIT — [LICENSE](LICENSE) 참조. 각 플러그인도 자체 사본을 포함합니다.

---

> 이 문서는 [English README](README.md)의 번역본입니다. 원문이 항상 최신입니다.
