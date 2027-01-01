# 타일 높낮이 전술 게임

**[▶ 브라우저에서 바로 플레이](https://youngdu-min.github.io/tile-height-tactics/web/)** (PC용, 처음 열 때 약 52MB를 받습니다)

8×8 타일의 높이를 올리고 내려 적을 떨어뜨리는 턴제 전술 퍼즐입니다. 유닛의 무기와 카드로 지형을 바꾸고, 적을 전멸시키면 승리합니다. 스테이지는 9개입니다.

개발 중인 버전입니다. 효과음은 있지만 배경음악은 아직 없습니다. 진행은 자동으로 저장됩니다.

## 실행

- **Windows(64비트):** [릴리즈 페이지](https://github.com/Youngdu-Min/tile-height-tactics/releases)에서 zip을 받아 압축을 풀고 `tile-height-tactics.exe`를 실행합니다. 서명하지 않은 파일이라 Windows SmartScreen 경고가 나올 수 있습니다.
- **웹:** [바로 플레이](https://youngdu-min.github.io/tile-height-tactics/web/). PC 브라우저용입니다. 직접 띄우려면 저장소를 받아 `python -m http.server --directory web`을 실행하고 `http://localhost:8000`을 엽니다.
- **소스에서 실행:** Godot 4.8에서 `project.godot`을 열고 F5를 누릅니다.

## 조작

| 입력 | 동작 |
| --- | --- |
| 왼쪽 클릭 | 선택, 이동, 공격, 적 정보 |
| 1 / 2, 왼쪽 무기 버튼 | 무기 잡기, 다시 누르면 놓기 |
| Z, 이동한 아군 칸 옆 버튼 | 이동 취소. 무기나 카드를 쓰기 전까지 |
| 오른쪽 클릭 | 취소 |
| Esc | 메뉴 |
| Backspace | 턴 종료 |
| Q / E | 시점 회전 |
| Space | 납작 뷰 |
| Tab | 높이 숫자 |
| A | 연출 켜기/끄기 |
| I | 적 예고 목록 |
| P | 보조 패널 |
| ? | 도움말 |

## 기본 규칙

- 한 턴은 내 턴(이동 1, 무기 1, 카드) → 홍수 → 적 공격 → 적 이동 → 새 예고 순서입니다.
- 2층 이상 떨어지거나 물에 잠기면 즉사합니다. 아군도 같습니다.
- 진한 빨간 칸은 적이 다음에 공격할 자리입니다. 적을 누르면 옅은 빨강으로 이동 범위가 보입니다.

## 개발

규칙 점검(불일치 0이어야 함):

```
godot --headless --path . -s res://tests/replay_web_trace.gd
```

## 에셋 크레딧

| 에셋 | 만든 곳 | 라이선스 |
| --- | --- | --- |
| 캐릭터, 무기, 타일 블록 3D 모델 (`assets/models`) | KayKit Adventurers·Skeletons·Block Bits, Kay Lousberg (www.kaylousberg.com) | CC0 1.0 |
| 효과음 (`assets/sounds`, 파일별 출처는 `CREDITS.txt`) | [80 CC0 RPG SFX](https://opengameart.org/content/80-cc0-rpg-sfx), [75 CC0 breaking / falling / hit sfx](https://opengameart.org/content/75-cc0-breaking-falling-hit-sfx), [40 CC0 water / splash / slime SFX](https://opengameart.org/content/40-cc0-water-splash-slime-sfx), rubberduck | CC0 1.0 |
| 천둥 소리 (`assets/sounds/thunder_3113.ogg`) | [Thunder #2](https://bigsoundbank.com/thunder-2-s3113.html), Joseph SARDIN & Axeline T., BigSoundBank | CC0 1.0 |
| 나눔고딕 | NHN Corporation | SIL OFL 1.1 |
| 피해 아이콘 (`assets/icons/damage.svg`) | [Board Game Icons](https://kenney.nl/assets/board-game-icons), Kenney (www.kenney.nl) | CC0 1.0 |
| 그 밖의 아이콘 (`assets/icons`) | AI로 생성 | AI 생성 이미지 |

Godot Engine으로 만들었습니다(MIT License, https://godotengine.org/license).

## 라이선스

코드는 [MIT License](LICENSE)입니다. 글꼴, 3D 모델 등 에셋은 위 표의 라이선스를 따릅니다.
