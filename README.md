# 방탈출 스테이지

저장소 최상위 [project.godot](project.godot)을 Godot 4.7.2에서 열고 F5를 누르면 여섯 방의 선택 화면이 열립니다. 원하는 그림을 눌러 시작합니다. 침대 열차는 화면 아래 달 모양 버튼으로 들어갑니다.

각 방 안에서 필요한 소품과 단서를 모두 얻을 수 있습니다. 가방과 진행은 방마다 따로 저장합니다. 한 단계에서 여러 물건을 조사하거나 함께 쓸 수 있습니다.

| 방 | 그림체 | 진행에 따라 달라지는 장면 |
| --- | --- | --- |
| 무인 빨래방 | 리소그래프 | 서로 맞물려 돌아가는 드럼과 유리문 너머의 풍경 |
| 이발소 | 유럽 만화풍 | 줄무늬 잠금장치, 닦을 때 달라지는 거울 얼룩과 반사된 초상화 |
| 인형극장 | 종이 콜라주 | 표를 기다리는 여우의 손짓, 별 상자와 무대 장치, 공연 조명 |
| 사진관 | 펜화에 붉은색 | 사진에서 풀려나는 풍선과 암실에서 드러나는 인화지 조각 |
| 재봉실 | 양모 펠트 | 작업대의 불빛과 토끼 인형의 앞뒷면 |
| 여름방학 과학실 | 셀 애니메이션 배경화 | 프리즘을 드나드는 빛, 일식에 따른 밝기 변화와 나비 표본 |

## 조작

- 마우스를 올리면 조사할 곳에 돋보기, 집을 물건에 손바닥, 조작할 곳에 손가락, 이동할 곳에 화살표가 표시됩니다. 터치로도 같은 영역을 누를 수 있습니다.
- 왼쪽 아래 가방의 숫자는 보유한 물건 수입니다. 물건을 고르면 가방이 접히고 버튼 안에 선택한 물건이 보입니다. 마우스 옆에도 같은 물건이 표시됩니다. 빈 곳이나 다른 물건을 잘못 눌러도 선택은 유지됩니다.
- 물건을 든 채 상호작용할 대상에 마우스를 올리면 클릭 범위에 굵은 테두리가 생깁니다. 선택한 물건이 맞든 틀리든 같은 색과 굵기로 표시됩니다.
- 가방을 다시 열고 같은 물건을 누르면 선택을 취소합니다. 돋보기를 누르면 자세히 보고, 다른 물건을 누르면 조합을 시도합니다. 조합할 수 없으면 새 물건으로 선택이 바뀝니다.
- 세탁기의 시곗바늘은 좌우 버튼, 직접 터치, 드래그, 휠로 돌릴 수 있습니다.
- 인형극장의 별은 홈에서 원하는 높이를 눌러 움직입니다. 무대 그림은 양쪽 조각의 화살표로 올리거나 내립니다.
- 재봉실에서 열린 바느질함은 칸 전체를 눌러 물건을 챙깁니다. 가져간 칸에 체크가 표시되며, 하나만 챙긴 뒤 닫아도 다시 열 수 있습니다.
- 탈출할 수 있을 때 문고리에 빛이 스치고 문틈이 밝아집니다. 열쇠가 있는 방에서는 가방에서 열쇠를 선택해 문에 사용합니다.
- 왼쪽 위 메뉴에서 네모 네 개 아이콘을 누르면 선택 화면으로 돌아갑니다. 다시 시작을 확인하면 현재 방만 초기화됩니다.
- Esc 또는 우클릭으로 선택을 취소하거나 화면을 닫습니다. M은 음소거, F11은 전체 화면입니다.
- 여섯 방은 `user://rooms.cfg`에 이어서 저장합니다. 이미 지나간 지점에 추가된 퍼즐을 보려면 해당 방을 다시 시작하세요. 이전 버전의 `user://stages.cfg`는 읽거나 변경하지 않습니다. 침대 열차는 기존 `user://room.cfg`를 계속 사용합니다. 브라우저 설정과 파일을 여는 위치에 따라 웹 저장 유지 여부가 달라질 수 있습니다.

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

- `rooms/stages.tscn`에서 시작합니다. `gallery.gd`가 방 선택을, `journey.gd`가 가방과 저장, 장면 전환을 맡습니다. `puzzle.gd`를 상속한 `coast.gd`, `theatre.gd`, `summer.gd`에서 각 방의 조작을 정의합니다.
- 원화 `rooms/art/A.png`부터 `F.png`까지는 1672×941입니다. 그림과 클릭 영역을 하나의 1664×936 좌표계에 두고, `look()`으로 카메라와 `exposure.gdshader`의 조명을 함께 전환합니다. 가방과 확대 화면은 고정됩니다.
- `items.gd`가 방과 물건 이름에 따라 `rooms/art/props_A.png`부터 `props_F.png`, `gear.png`, `scissors.png`, `carrot.png`, `extras.png`에서 22개 소품 영역을 찾습니다. 획득 연출, 가방, 확대, 조합, 커서에 같은 원화를 씁니다. 방 안의 소품은 윤곽을 따라 판정하고 바느질함처럼 칸이 있는 화면은 칸 전체에 같은 커서와 클릭 동작을 적용합니다.
- `rooms/backstage.gd`가 인형극장의 별 상자와 권양기를 담당합니다. 이전 저장에 남은 실감개는 인형극장에서 톱니바퀴로, 사진관에서 가위로 바뀝니다. 이미 쓴 물건은 다시 얻지 않아도 됩니다.
- `clockwork.png`의 시계판과 바늘, 핀은 각각 분리해 벽시계와 세탁기에 함께 사용합니다. `pointer.gd`는 `rooms/art/pointers.png`에서 조사, 획득, 조작, 이동 커서를 선택합니다.
- 기존 객실은 `main.tscn`, `main.gd`, `room.gd`, `progress.gd`에 남아 있습니다. `art/manifest.json`에 점등과 소등 레이어의 위치와 순서가 있습니다. 이전 빵집 프로젝트는 별도 폴더 `postcards/`에 보관합니다.
- 한국어 표시 문구를 변경하면 Linux에서 fonts-noto-cjk와 fonttools를 이용해 `bash tools/fonts.sh`를 실행한 후 다시 임포트합니다. Godot과 Noto CJK 라이선스는 GODOT-LICENSE.txt와 fonts/Noto-LICENSE.txt에 있습니다.

## 검증

테스트는 별도의 저장 폴더에서 실행하세요. 아래 명령의 테스트용 폴더에 있던 진행은 지워집니다. 첫 번째 검사는 여섯 방을 좌표 입력으로 풀고 소품 투명도, 구도와 조명 변화, 저장과 재시작을 검사합니다. 두 번째는 열차의 소지품, 조합, 양방향 다이얼, 두 탈출 경로를 검사합니다. 웹 테스트에는 Python Playwright, Pillow, Chromium이 필요합니다. HTML 한 파일을 읽은 후 네트워크를 끄고 조작합니다.

~~~sh
XDG_DATA_HOME="$PWD/build/stages-test" godot --headless --fixed-fps 60 --script res://tests/stages.gd -- --test-save
XDG_DATA_HOME="$PWD/build/night-test" godot --headless --fixed-fps 60 --script res://tests/play.gd -- --test-save
python3 tests/browser.py build/Stages.html build/touch --rooms
python3 tests/browser.py build/Stages.html build/pointers --desktop --rooms
python3 tests/browser.py build/Stages.html build/tray-touch --sewing
python3 tests/browser.py build/Stages.html build/tray-mouse --desktop --sewing
python3 tests/browser.py build/Stages.html build/cabin --desktop
python3 tests/browser.py build/Stages.html build/cabin-touch
~~~
