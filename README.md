# 엽서 한 장

세 가지 그림체로 그린 빵집을 한 장씩 펼쳐 보는 Godot 4.7.2 숨은그림찾기입니다. 손으로 넘기거나 양옆 화살표로 고른 뒤 엽서를 눌러 보세요. 각 그림에서 세 친구를 찾으면 우표에 완료 도장이 찍힙니다. 틀리거나 오래 걸려도 불이익은 없습니다.

| 엽서 | 그림 |
| --- | --- |
| 오늘도 줄 서는 빵집 | 15초마다 기린, 개구리, 제빵사와 주변 소품이 움직입니다. |
| 식빵 정원의 오후 | 연한 색연필로 그린 정원입니다. |
| 한낮의 빵집 | 선명한 색과 면으로 그린 거리입니다. |

## 조작

- 마우스와 터치를 지원합니다. 그림 안에서는 휠이나 두 손가락으로 확대하고 끌어서 이동합니다.
- 돋보기는 아직 못 찾은 친구 한 명을 알려 줍니다. 하단의 그림을 누르면 해당 친구만 표시합니다. 가로 화면에서는 목록이 오른쪽으로 이동합니다.
- 눈 모양 버튼을 누르면 감상 모드가 됩니다. 그림이나 아래 손잡이를 누르면 돌아옵니다.
- 모두 찾은 후에도 그림을 둘러볼 수 있습니다. 둥근 화살표를 누르면 현재 엽서의 찾기만 새로 시작합니다. 완료 도장과 발견한 숨은 변화는 남습니다.
- 첫 화면의 스피커로 소리를 켜고 끌 수 있습니다.

| 키 | 기능 |
| --- | --- |
| ← / → | 엽서 넘기기 |
| Enter / Space | 그림 열기 |
| H / V | 힌트 / 감상 모드 |
| M | 소리 전환 |
| Esc | 감상 모드 닫기 또는 엽서로 돌아가기 |
| F11 | 데스크톱 전체 화면 전환 |

진행은 `user://postcards.cfg`에 자동 저장됩니다. 네이티브 버전은 Godot 사용자 데이터 폴더의 `PostcardWalk`를 사용합니다. 브라우저에서는 같은 사이트의 저장 공간에 기록하므로 비공개 창이나 사이트 데이터 삭제 시 유지되지 않을 수 있습니다. 이전 갈피 버전의 그림과 소스는 저장소에 남아 있고 기존 저장 기록은 건드리지 않습니다. 새 빌드에는 이전 수첩과 마스코트 화면을 제외했습니다.

## 실행 및 빌드

프로젝트 루트의 `project.godot`을 Godot 4.7.2 표준판으로 열고 F5를 누릅니다. 플러그인은 필요하지 않습니다. CLI로 실행할 경우 아래 명령을 사용합니다.

```sh
godot --headless --import
godot --path .
```

내보낼 때 같은 버전의 공식 템플릿이 필요합니다. 웹은 단일 스레드 WebGL 2를 사용합니다. 아래 마지막 명령이 외부 파일을 받지 않는 단일 HTML을 만듭니다. 로컬 HTML 실행이 제한된 환경에서는 localhost 또는 HTTPS에서 열어 주세요.

```sh
mkdir -p ../out/web
godot --headless --export-release 'Windows Desktop' ../out/Postcards.exe
godot --headless --export-release Linux ../out/Postcards.x86_64
godot --headless --export-release Web ../out/web/index.html
python3 tools/web/pack.py ../out/web ../out/Postcards.html
```

## 편집과 검증

| 파일 | 용도 |
| --- | --- |
| game/postcards/app.gd | 엽서 선택과 열기, 화면 배치, 입력 변환, 진행 저장 |
| game/postcards/stationery.gd, ink/ | 카드와 도장, 그리기 도구, 손글씨 로고 및 아이콘 |
| game/postcards/artwork.gd, bakery/ | 전체 원화와 분리 레이어, 캐릭터 동작, 숨은 변화 |
| game/postcards/targets.gd | 원화 좌표로 그린 윤곽과 터치 영역, 힌트 위치 |
| game/sound.gd | 프로젝트의 환경음과 효과음 |

세 엽서는 원화 좌표 1122 × 1402를 공유합니다. 캐릭터와 손에 든 소품은 원화 작업 단계에서부터 따로 그리는 것을 권장합니다. 미리보기와 플레이 화면은 같은 레이어를 사용합니다. 찾기 목록의 그림은 원화에서 윤곽 내부만 그대로 표시합니다.

```sh
godot --headless --fixed-fps 30 --script res://tests/postcards.gd
python3 tests/postcards_web.py ../out/Postcards.html ../out/browser --chromium /usr/bin/chromium
```

첫 검사는 별도 임시 저장 파일로 엽서 세 장의 터치, 힌트, 확대, 감상, 완료, 숨은 변화, 재시작과 저장 복원을 확인합니다. 두 번째 검사는 Python의 Playwright와 Pillow 및 Chromium을 사용해 단일 HTML에서 실제 입력과 화면 전환을 확인합니다.

## 제작과 라이선스

앞서 이 프로젝트에서 만든 빵집 원화와 환경음, 효과음을 사용합니다. Godot 엔진의 MIT 라이선스는 `GODOT-LICENSE.txt`에, 개구와 주아 글꼴의 SIL Open Font License 1.1은 `assets/fonts`에 있습니다.
