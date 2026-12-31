# 방탈출 스테이지

Godot 4.7.2에서 저장소 최상위 [project.godot](project.godot)을 열고 F5를 누르면 스테이지 선택 화면이 열립니다. **여섯 방 한 번에**로 새 공간을 모두 이어서 플레이할 수 있습니다. 우측 상단 **침대 열차**에서 기존 객실의 진행을 이어갈 수 있습니다.

## 플레이 방식

| 선택 | 구성 | 진행 기록 |
| --- | --- | --- |
| 개별 | A부터 F까지 각 방을 독립적으로 해결합니다. 필요한 물건을 모두 같은 방에서 구할 수 있습니다. | 방마다 따로 저장 |
| 연결 | 두 방 사이를 자유롭게 오갑니다. 한 방에서 구한 소품을 다른 방에 가져갈 수 있습니다. | 두 방 한 쌍마다 따로 저장 |
| 여섯 방 한 번에 | A+B, C+D, E+F 순으로 이어집니다. 사이에 등장하는 그림에서 다음 장소로 소품을 가져갑니다. | 연속 플레이 전용 저장 |
| 침대 열차 | 색연필로 그린 기존 1단계입니다. | 기존 저장 유지 |

| 연결 | 첫 번째 공간 | 두 번째 공간 |
| --- | --- | --- |
| A+B | 무인 빨래방 · 리소그래프 | 이발소 · 유럽 만화풍 |
| C+D | 인형극장 · 종이 콜라주 | 사진관 · 펜화와 빨간색 |
| E+F | 재봉실 · 양모 펠트 | 여름방학 과학실 · 셀 애니메이션 배경화 |

- 마우스를 올리면 조사할 곳에 돋보기, 집을 물건에 손바닥, 조작할 곳에 손가락, 이동할 곳에 화살표가 표시됩니다. 터치로도 같은 영역을 누를 수 있습니다.
- 왼쪽 아래 가방의 숫자는 보유한 물건 수입니다. 물건을 고르면 가방이 접히고 버튼 안에 선택한 물건이 보입니다. 마우스 옆에도 같은 물건이 표시됩니다. 빈 곳이나 다른 물건을 잘못 눌러도 선택은 유지됩니다.
- 가방을 다시 열고 같은 물건을 누르면 선택을 취소합니다. 돋보기를 누르면 자세히 보고, 다른 물건을 누르면 조합을 시도합니다. 조합할 수 없으면 새 물건으로 선택이 바뀝니다.
- 연결된 방에서는 오른쪽 아래의 작은 그림이나 Tab 키로 짝이 되는 방을 방문합니다. 세탁기의 시곗바늘은 좌우 버튼, 직접 터치, 드래그, 휠로 돌릴 수 있습니다.
- 왼쪽 위 메뉴에서 네모 네 개 아이콘을 눌러 선택 화면으로 돌아갑니다. 다시 시작은 확인 후 현재 선택한 진행 기록만 지웁니다. 여섯 방 연속 플레이를 초기화하면 A부터 다시 시작합니다.
- Esc 또는 우클릭으로 선택을 취소하거나 화면을 닫습니다. M은 음소거, F11은 전체 화면입니다.
- 저장 경로는 새 진행이 `user://stages.cfg`, 침대 열차가 `user://room.cfg`입니다. 이전 객실 진행을 읽을 수 있도록 프로젝트 저장 폴더 이름은 Stage01로 유지합니다. 브라우저 설정과 파일을 여는 위치에 따라 웹 저장 유지 여부가 달라질 수 있습니다.

## 실행과 내보내기

- 웹 배포본은 `Stages.html` 한 파일을 내려받아 WebGL 2와 DecompressionStream을 지원하는 브라우저로 엽니다. 모바일에서는 가로 화면을 권장합니다.
- Windows와 Linux 배포본은 해당 ZIP을 풀고 `Stages.exe` 또는 `Stages.x86_64`를 실행합니다.
- 소스에서 실행하려면 저장소 루트에서 다음 명령을 사용합니다. 배포에는 해당 Godot 버전의 표준 내보내기 템플릿이 필요합니다.

~~~sh
godot --headless --import
godot --path .
mkdir -p build/web
godot --headless --export-release Web build/web/index.html
python3 tools/pack_web.py build/web build/Stages.html
godot --headless --export-release 'Windows Desktop' build/Stages.exe
godot --headless --export-release Linux build/Stages.x86_64
~~~

## 개발

- `rooms/stages.tscn`에서 시작합니다. `gallery.gd`가 선택 화면을, `journey.gd`가 소지품, 진행 저장, 방 전환, 연결 장면을 맡습니다. `coast.gd`, `theatre.gd`, `summer.gd`는 각 쌍의 조작과 퍼즐을 담당합니다.
- `rooms/art/A.png`부터 `F.png`까지는 원본입니다. 클로즈업은 원화에서 해당 영역을 잘라 보여 줍니다. 교체용 배경, `objects.png`의 소품, 연결 장면과 마지막 삽화는 별도 이미지입니다. 상호작용은 화면 1664×936, 원화는 1672×941 기준입니다.
- `interface.gd`의 버튼 윤곽을 클릭과 커서 판정에 함께 씁니다. `pointer.gd`가 `rooms/art/pointers.png`에서 커서를 골라 표시합니다. `clockwork.png`의 시계판, 바늘 세 개, 중심 핀은 각각 분리해 벽시계와 세탁기에 함께 사용합니다.
- 기존 객실은 `main.tscn`, `main.gd`, `room.gd`, `progress.gd`에 남아 있습니다. `art/manifest.json`에 점등과 소등 레이어의 위치와 순서가 있습니다. 이전 빵집 프로젝트는 별도 폴더 `postcards/`에 보관합니다.
- 한국어 표시 문구를 변경하면 Linux에서 fonts-noto-cjk와 fonttools를 이용해 `bash tools/fonts.sh`를 실행한 후 다시 임포트합니다. Godot과 Noto CJK 라이선스는 GODOT-LICENSE.txt와 fonts/Noto-LICENSE.txt에 있습니다.

## 검증

테스트는 별도의 저장 폴더에서 실행하세요. 아래 명령의 테스트용 폴더에 있던 진행은 지워집니다. 첫 번째 검사는 개별 6개, 연결 3개, 연속 1개를 실제 좌표 입력으로 풉니다. 두 번째는 열차의 소지품, 조합, 양방향 다이얼, 두 탈출 경로를 검사합니다. 웹 테스트에는 Python Playwright, Pillow, Chromium이 필요합니다. HTML 한 파일을 읽은 후 네트워크를 끄고 조작합니다.

~~~sh
XDG_DATA_HOME="$PWD/build/stages-test" godot --headless --fixed-fps 60 --script res://tests/stages.gd -- --test-save
XDG_DATA_HOME="$PWD/build/night-test" godot --headless --fixed-fps 60 --script res://tests/play.gd -- --test-save
python3 tests/browser.py build/Stages.html build/touch --linked
python3 tests/browser.py build/Stages.html build/pointers --desktop --linked
python3 tests/browser.py build/Stages.html build/cabin --desktop
python3 tests/browser.py build/Stages.html build/cabin-touch
~~~
