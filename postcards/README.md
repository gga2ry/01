# 엽서 한 장

이 폴더에서 `project.godot`을 열면 엽서 한 장이 실행됩니다. [심야열차 · 마지막 승차권](../README.md)은 저장소 최상위의 [project.godot](../project.godot)에서 실행합니다.

처음에는 **오늘도 줄 서는 빵집** 한 장만 보입니다. 그림을 펼치고 움직이는 빵집 거리를 구경하거나, 목록에 그려진 친구 셋을 찾아 도장을 받아 보세요. 시간제한과 오답 벌점은 없습니다.

빵집에는 작은 사건 두 가지가 숨어 있습니다. 하나를 해결할 때마다 다른 그림체로 그린 특별 엽서 한 장이 앨범에 추가됩니다. 순서는 자유롭고, 친구 셋을 다 찾기 전에도 해결할 수 있습니다. 특별 엽서에서는 그림을 확대하거나 조작 버튼을 숨기고 감상할 수 있습니다.

<details>
<summary>두 퍼즐의 답과 특별 엽서 이름 보기</summary>

| 빵집 거리에서 할 일 | 앨범에 추가되는 그림 |
| --- | --- |
| 파란 우산 아래 개구리의 신문을 펼치고, 화면이 돌아오면 신문 속 실루엣과 닮은 기린을 누릅니다. | 식빵 정원의 오후 · 색연필 |
| 롤러스케이트를 탄 조개를 누릅니다. 진주가 고양이 꼬리에 닿으면 고양이를, 고양이가 쳐낸 진주가 멈추면 진주를 누릅니다. | 한낮의 빵집 · 그래픽 일러스트 |

발견한 그림에서 **간직하기**를 누르면 빵집으로 돌아옵니다. 왼쪽 위 화살표를 누르면 앨범에서 모은 엽서를 넘겨 볼 수 있습니다. 이미 해금한 엽서는 자동으로 보관됩니다.

</details>

## 조작

- 마우스와 터치를 지원합니다. 그림 안에서는 휠이나 두 손가락으로 확대하고 끌어서 이동합니다.
- 돋보기는 아직 못 찾은 친구 한 명을 알려 줍니다. 하단의 그림을 누르면 해당 친구만 표시합니다. 가로 화면에서는 목록이 오른쪽으로 이동합니다.
- 눈 모양 버튼을 누르면 감상 모드가 됩니다. 그림이나 아래 손잡이를 누르면 돌아옵니다.
- 모두 찾은 후에도 그림을 둘러볼 수 있습니다. 둥근 화살표를 누르면 친구 찾기만 새로 시작합니다. 도장과 퍼즐 진행, 특별 엽서, 꽃밭의 변화는 남습니다.
- 첫 화면의 스피커로 소리를 켜고 끌 수 있습니다.

| 키 | 기능 |
| --- | --- |
| ← / → | 엽서 넘기기 |
| Enter / Space | 그림 열기, 특별 엽서 간직하기 |
| H / V | 힌트 / 감상 모드 |
| M | 소리 전환 |
| Esc | 감상 모드 닫기 또는 엽서로 돌아가기 |
| F11 | 데스크톱 전체 화면 전환 |

진행은 `user://postcards.cfg`에 자동 저장됩니다. 네이티브 버전은 Godot 사용자 데이터 폴더의 `PostcardWalk`를 사용합니다. 브라우저에서는 같은 사이트의 저장 공간에 기록하므로 비공개 창이나 사이트 데이터 삭제 시 유지되지 않을 수 있습니다. 이전 빵집 버전의 친구 찾기와 도장, 꽃밭 변화 기록은 이어집니다. 이전에 다른 그림을 열어 본 기록만으로 특별 엽서가 열리지는 않습니다.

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
| game/postcards/story.gd | 퍼즐별 진행 단계와 저장, 보상 조건 |
| game/postcards/stationery.gd, ink/ | 카드와 도장, 그리기 도구, 손글씨 로고 및 아이콘 |
| game/postcards/artwork.gd, bakery/ | 전체 원화와 분리 레이어, 캐릭터 동작, 숨은 변화 |
| game/postcards/targets.gd | 원화 좌표로 그린 윤곽과 터치 영역, 힌트 위치 |
| game/sound.gd | 프로젝트의 환경음과 효과음 |

세 엽서는 원화 좌표 1122 × 1402를 공유합니다. 캐릭터와 손에 든 소품은 원화 작업 단계에서부터 따로 그리는 것을 권장합니다. 미리보기와 플레이 화면은 같은 레이어를 사용합니다. 찾기 목록의 그림은 원화에서 윤곽 내부만 그대로 표시합니다.

```sh
godot --headless --fixed-fps 30 --script res://tests/postcards.gd
godot --headless --fixed-fps 30 --script res://tests/postcards.gd -- --demo
python3 tests/postcards_web.py ../out/Postcards.html ../out/browser --chromium /usr/bin/chromium
```

Godot 검사는 두 번 모두 별도 임시 저장 파일을 씁니다. 첫 실행은 예전 저장 기록을 불러와 진주부터 해결하고 중간 저장 복원, 확대, 감상, 힌트, 재시작을 검증합니다. 두 번째는 새 앨범에서 신문부터 해결하고 두 그림을 열어 봅니다. 웹 검사는 Playwright와 Pillow 및 Chromium으로 단일 HTML의 터치, 해금과 새로고침 후 복원을 확인합니다.

실제 입력을 재생하며 녹화하려면 화면을 표시할 수 있는 환경에서 아래 명령을 사용합니다. `--shots`로 경로를 주면 누른 위치에 작은 원이 보이고 주요 장면이 PNG로 저장됩니다. 게임 화면을 촬영하기 위해 임시 프로젝트에서 시작 창 크기만 720 × 1280으로 맞춥니다.

```sh
mkdir -p ../out/recording ../out/shots
cp -r assets game tests .godot project.godot ../out/recording/
sed -i '/window_.*_override=/d' ../out/recording/project.godot
godot --path ../out/recording --fixed-fps 30 --write-movie "$PWD/../out/bakery.avi" --script res://tests/postcards.gd -- --shots="$PWD/../out/shots"
ffmpeg -i ../out/bakery.avi -t 40.8 -c:v libx264 -crf 15 -pix_fmt yuv420p -c:a aac -af afade=t=out:st=40.3:d=0.5 -movflags +faststart ../out/bakery.mp4
```

## 제작과 라이선스

앞서 이 프로젝트에서 만든 빵집 원화와 환경음, 효과음을 사용합니다. Godot 엔진의 MIT 라이선스는 `GODOT-LICENSE.txt`에, 개구와 주아 글꼴의 SIL Open Font License 1.1은 `assets/fonts`에 있습니다.
