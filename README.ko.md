# terryhong97's Claude Code plugins

[![English](https://img.shields.io/badge/English-8b949e?style=flat-square)](README.md) [![한국어](https://img.shields.io/badge/한국어-2ea44f?style=flat-square)](README.ko.md)

[Claude Code](https://claude.com/claude-code) 플러그인을 담은 작은 마켓플레이스입니다. 한 번
추가한 뒤, 여기 있는 플러그인을 설치하면 됩니다:

```bash
claude plugin marketplace add TerryHong97/claude-plugins
claude plugin install <name>@terryhong97
```

또는 `/plugin > Discover`에서 대화형으로 둘러볼 수 있습니다.

## 플러그인

- [**loadout**](plugins/loadout/README.ko.md) `v0.1.2` — git 워크트리마다 다른 플러그인
  조합을 켠다. 하나의 저장소, 여러 개의 loadout.

상세한 이야기는 각 플러그인의 README에 있습니다. 이 목록은 색인일 뿐입니다.

## 저장소 구조

```
.claude-plugin/marketplace.json   카탈로그 — 어떤 플러그인이 여기 있는지 + 각자의 소개 문구
plugins/<name>/                   플러그인 하나당 폴더 하나: 코드·README·LICENSE·CHANGELOG
docs/<name>/                      설계·엔지니어링 문서. Claude Code가 플러그인 컴포넌트로
                                  스캔하지 않도록 플러그인 폴더 밖에 둡니다
```

각 플러그인은 독립적으로 버전을 매기고 릴리스합니다 — 저장소 전역 버전 없이 `loadout--v0.1.2`
같은 태그로. 배포는 그저 `main`에 push하는 것입니다.

## 개발

```bash
claude plugin validate --strict .                # 마켓플레이스 매니페스트 검사
claude plugin validate --strict plugins/loadout  # 플러그인 매니페스트 검사
bash tests/run.sh                                # loadout 테스트 스위트 실행
```

이슈와 풀 리퀘스트를 환영합니다.

## 라이선스

MIT — [LICENSE](LICENSE) 참조. 각 플러그인도 자체 사본을 포함합니다.
