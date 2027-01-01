# 그림 퍼즐 스테이지

저장소 최상위 [project.godot](project.godot)을 Godot 4.7.2에서 열고 F5를 누르면 여덟 장의 그림이 열립니다. 왼쪽 위 첫 번째 그림이 **옥상 영화관**입니다. 침대 열차는 오른쪽 아래로 옮겼습니다.

필요한 소품과 단서는 각 그림 안에서 모두 얻을 수 있습니다. 가방과 진행은 스테이지별로 저장합니다. 한 단계에서 여러 물건을 조사하거나 함께 쓸 수 있습니다.

| 스테이지 | 그림체 | 진행에 따라 달라지는 장면 |
| --- | --- | --- |
| 옥상 영화관 | 유럽 만화풍 | 항구를 내려다보는 한낮의 광장과 영사기 불빛이 켜진 저녁 |
| 무인 빨래방 | 리소그래프 | 서로 맞물려 돌아가는 드럼과 유리문 너머의 풍경 |
| 이발소 | 유럽 만화풍 | 줄무늬 잠금장치, 닦을 때 달라지는 거울 얼룩과 반사된 초상화 |
| 인형극장 | 종이 콜라주 | 표를 기다리는 여우의 손짓, 별 상자와 무대 장치, 공연 조명 |
| 사진관 | 펜화에 붉은색 | 사진에서 풀려나는 풍선과 암실에서 드러나는 인화지 조각 |
| 재봉실 | 양모 펠트 | 작업대의 불빛과 토끼 인형의 앞뒷면 |
| 여름방학 과학실 | 셀 애니메이션 배경화 | 프리즘을 드나드는 빛, 일식에 따른 밝기 변화와 나비 표본 |
| 침대 열차 | 색연필 | 객실의 조명과 커튼, 달빛 아래 드러나는 승차권 |

## 옥상 영화관

광장과 옥상을 오가며 동네 사람들의 하루를 구경합니다. 영사기를 돌리면 이웃들의 이야기가 스크린에 비칩니다. 갈매기와 카페 손님, 치즈 화가를 만나는 순서는 자유롭습니다. 낮에 되찾은 색은 밤에 영화를 틀 때부터 보입니다.

- 마우스를 잠시 올려 두면 말풍선 속 그림으로 필요한 물건이나 목표를 볼 수 있습니다. 진행에 따라 그림이 바뀌고, 해결한 부탁의 말풍선은 사라집니다. 물건을 손에 든 채로도 확인할 수 있습니다.
- 휠을 돌리면 커서 위치를 중심으로 최대 2.5배까지 확대합니다. 그림을 드래그하거나 방향키로 이동하세요. 터치에서는 오른쪽 아래 확대·축소 버튼을 사용하고 한 손가락으로 움직입니다.
- `+`, `−` 키로도 크기를 바꿀 수 있습니다. 모서리 네 개가 있는 버튼이나 `0` 키를 누르면 전체 풍경이 보입니다.
- 회전판은 눌러 돌리거나 휠로 양방향 조작할 수 있습니다. 팝콘 수레의 온도는 버튼을 누를 때만 바뀝니다.
- 스크린 아래의 작은 장면을 누르면 그곳으로 이동합니다. 등대는 다시 누르면 신호를 반복하고, 카페에서는 커피를 따를 주전자와 받을 주전자를 차례로 누릅니다. 화가의 흰 물감으로는 붓을 씻을 수 있습니다.
- 오른쪽 위 필름 릴을 누르면 영사실, 모자 소동, 밤의 풍경, 효과음이 열립니다. 밝은 카드 아래에는 지금 할 행동이, 어두운 카드에는 먼저 필요한 장면이나 도구가 적혀 있습니다. 어두운 카드를 누르면 먼저 할 장면을 가리킵니다. 끝낸 장면은 연녹색으로 바뀝니다.
- 식빵 신사의 강아지에게 간식을 준 후 모자를 따라가 보세요. 밤이 되면 가로등, 분수의 물고기, 창가의 부엉이, 고양이 위의 초승달, 화가의 캔버스를 눌러 그림 퍼즐을 엽니다. 영사기 옆 소금통을 누르면 이웃들이 연달아 반응합니다.
- 녹음기를 찾으면 마이크 버튼이 생깁니다. 녹음 중 상단의 스피커를 누르면 목표 소리가 들립니다. 광장에서 소리를 낼 사물을 직접 눌러 보세요. 빈 곳을 누르면 아직 녹음하지 않은 대상이 잠시 밝아집니다. 게임 안의 효과음을 사용하며 기기 마이크에 접근하지 않습니다. 녹음한 소리와 각 장면의 완료 여부는 저장됩니다.
- 스무 장면을 완성하면 효과음 편집실이 열립니다. 녹음과 필름 한 칸을 짝지어 넣고 재생 버튼으로 상영하세요. 소리를 바꿀 때는 원하는 칸만 다시 편집할 수 있습니다.
- 상영을 마치면 ‘상영이 끝났습니다’가 잠시 나타납니다. 왼쪽 위 그림 버튼을 누르면 그림 목록으로 돌아갑니다. 완료한 그림을 다시 열어도 밤의 마을을 둘러보며 특별 엽서를 찾을 수 있습니다. 별은 하나씩 누르거나 드래그로 이을 수 있습니다.
- 이전 판에서 상영을 마친 기록은 그대로 이어집니다. 왼쪽 위 메뉴에서 다시 시작을 선택하면 이 그림의 진행만 초기화됩니다.

### 광장의 여섯 에피소드

간식 에피소드는 모자 소동의 시작입니다. 나머지 다섯 편과 단체사진은 상영 전후에 자유롭게 즐길 수 있습니다. 광장에서 직접 이웃을 누르거나 왼쪽 위 사진 버튼으로 필름을 펼치세요. 끝낸 에피소드는 흑백에서 컬러로 바뀝니다. 열쇠와 특별 엽서는 기존 상영 경로에서 얻습니다.

- 꽃집 발코니에서 물이 퍼지는 방향과 벌이 앉는 꽃을 살펴보세요.
- 찻잔 모자가 비눗방울을 붑니다. 아이와 엄마에게 말을 걸면 각각 다르게 반응합니다.
- 식빵 신사와 강아지가 간식을 고릅니다. 같은 접시도 열기와 김에 따라 반응이 달라집니다.
- 시계탑은 종의 울림이 남아 있는 동안 은은하게 빛납니다.
- 고양이 사진에서 배경 조각을 누르면 광장의 해당 구역이 확대됩니다.
- 객석에서는 소리를 낸 배우를 찾습니다. 소리를 꺼도 화면 위의 그림 조각이 단서가 됩니다.

여섯 편이 전부 컬러가 되면 필름 아래 사진 버튼을 누르세요. 인화지를 문지르거나 여러 곳을 톡톡 두드려 단체사진을 현상합니다. 사진 속 얼굴과 촬영용 슬레이트에도 장면이 숨어 있습니다.

## 공통 조작

- 마우스를 올리면 조사할 곳에 돋보기, 집을 물건에 손바닥, 조작할 곳에 손가락, 이동할 곳에 화살표가 표시됩니다. 터치로도 같은 영역을 누를 수 있습니다.
- 왼쪽 아래 가방의 숫자는 보유한 물건 수입니다. 물건을 고르면 가방이 접히고 버튼 안에 선택한 물건이 보입니다. 마우스 옆에도 같은 물건이 표시됩니다. 빈 곳이나 다른 물건을 잘못 눌러도 선택은 유지됩니다.
- 물건을 든 채 상호작용할 대상에 마우스를 올리면 옥상 영화관에서는 금빛이 스치고 다른 방에서는 테두리가 나타납니다. 선택한 물건이 맞든 틀리든 같은 효과로 표시됩니다.
- 가방을 다시 열고 같은 물건을 누르면 선택을 취소합니다. 돋보기를 누르면 자세히 보고, 다른 물건을 누르면 조합을 시도합니다. 조합할 수 없으면 새 물건으로 선택이 바뀝니다.
- 세탁기의 시곗바늘은 좌우 버튼, 직접 터치, 드래그, 휠로 돌릴 수 있습니다.
- 인형극장의 별은 홈에서 원하는 높이를 눌러 움직입니다. 무대 그림은 양쪽 조각의 화살표로 올리거나 내립니다.
- 재봉실에서 열린 바느질함은 칸 전체를 눌러 물건을 챙깁니다. 가져간 칸에 체크가 표시되며, 하나만 챙긴 뒤 닫아도 다시 열 수 있습니다.
- 탈출할 수 있을 때 문고리에 빛이 스치고 문틈이 밝아집니다. 열쇠가 있는 방에서는 가방에서 열쇠를 선택해 문에 사용합니다.
- 왼쪽 위 메뉴에서 네모 네 개 아이콘을 누르면 선택 화면으로 돌아갑니다. 다시 시작을 확인하면 현재 방만 초기화됩니다.
- Esc 또는 우클릭으로 선택을 취소하거나 화면을 닫습니다. M은 음소거, F11은 전체 화면입니다.
- 옥상 영화관과 여섯 방은 `user://rooms.cfg`에 이어서 저장합니다. 이미 지나간 지점에 추가된 퍼즐을 보려면 해당 방을 다시 시작하세요. 이전 버전의 `user://stages.cfg`는 읽거나 변경하지 않습니다. 침대 열차는 기존 `user://room.cfg`를 계속 사용합니다. 브라우저 설정과 파일을 여는 위치에 따라 웹 저장 유지 여부가 달라질 수 있습니다.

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
- `rooms/cinema.gd`가 옥상 영화관의 상호작용과 소품을, `cinema_tin.gd`와 `cinema_film.gd`가 회전판과 필름 퍼즐을 담당합니다. `rooftop_view.gd`는 원화에 맞춘 클릭 영역과 카메라를 함께 이동합니다. `summer_water.gdshader`는 수면 반사와 영사기 바퀴를, `roof_light.gdshader`는 해질 무렵의 조명과 영사기 빛을 처리합니다.
- `cinema_pop.gd`는 수레의 온도를 처리합니다. `cinema_beacon.gd`, `cinema_coffee.gd`, `cinema_painter.gd`에서 되찾은 색을 `cinema_print.gdshader`가 옥상과 확대 화면에 똑같이 적용합니다. `cinema_dream.gd`는 분수에서 이은 별의 경로를 저장합니다.
- `cinema_cut.gd`는 필름 릴 메뉴와 상영 조건을, `cinema_hats.gd`는 모자와 연쇄 반응을 관리합니다. `cinema_night.gd`와 `cinema_optics.gd`는 밤의 광장과 다섯 그림 퍼즐을 연결합니다. `cinema_field.gd`와 `cinema_mixing.gd`는 현장 녹음과 편집, 시사회를 처리합니다.
- `cinema_street.gd`가 광장의 에피소드와 필름을 연결합니다. `cinema_comic.gd`는 두 장의 표정 모음에서 장면을 가져옵니다. `cinema_develop.gd`는 현상 도중에도 작은 흑백 마스크를 저장합니다.
- 옥상 영화관의 전체 그림은 `G.png` 위에 `balcony_can.png`, `window_boy.png`, `moka.png`, `cups.png`, `toast.png`를 얹어 완성합니다. 다섯 레이어의 해상도는 배경의 두 배입니다. 배치 좌표는 `rooftop_view.gd`의 `PORTRAITS`에 있습니다.
- 원화 `rooms/art/A.png`부터 `F.png`까지는 1672×941입니다. 그림과 클릭 영역을 하나의 1664×936 좌표계에 두고, `look()`으로 카메라와 `exposure.gdshader`의 조명을 함께 전환합니다. 가방과 확대 화면은 고정됩니다.
- `items.gd`가 방과 물건 이름에 따라 `rooms/art/props_A.png`부터 `props_G.png`, `gear.png`, `scissors.png`, `carrot.png`, `extras.png`에서 27개 소품 영역을 찾습니다. 획득 연출, 가방, 확대, 조합, 커서에 같은 원화를 씁니다. 방 안의 소품은 윤곽을 따라 판정하고 바느질함처럼 칸이 있는 화면은 칸 전체에 같은 커서와 클릭 동작을 적용합니다.
- `rooms/backstage.gd`가 인형극장의 별 상자와 권양기를 담당합니다. 이전 저장에 남은 실감개는 인형극장에서 톱니바퀴로, 사진관에서 가위로 바뀝니다. 이미 쓴 물건은 다시 얻지 않아도 됩니다.
- `clockwork.png`의 시계판과 바늘, 핀은 각각 분리해 벽시계와 세탁기에 함께 사용합니다. `pointer.gd`는 `rooms/art/pointers.png`에서 조사, 획득, 조작, 이동 커서를 선택합니다.
- 기존 객실은 `main.tscn`, `main.gd`, `room.gd`, `progress.gd`에 남아 있습니다. `art/manifest.json`에 점등과 소등 레이어의 위치와 순서가 있습니다. 이전 빵집 프로젝트는 별도 폴더 `postcards/`에 보관합니다.
- 한국어 표시 문구를 변경하면 Linux에서 fonts-noto-cjk와 fonttools를 이용해 `bash tools/fonts.sh`를 실행한 후 다시 임포트합니다. Godot과 Noto CJK 라이선스는 GODOT-LICENSE.txt와 fonts/Noto-LICENSE.txt에 있습니다.

## 검증

테스트는 별도의 저장 폴더에서 실행하세요. 아래 명령의 테스트용 폴더에 있던 진행은 지워집니다. 첫 번째 검사는 여섯 방을 좌표 입력으로 풀고 소품 투명도, 구도와 조명 변화, 저장과 재시작을 검사합니다. 옥상 영화관 테스트는 화면 이동, 물건 교환, 상영과 엽서 해금, 저장 복원까지 확인합니다. 열차 테스트는 소지품, 조합, 양방향 다이얼, 두 탈출 경로를 검사합니다. 웹 테스트에는 Python Playwright, Pillow, Chromium이 필요합니다. HTML 한 파일을 읽은 후 네트워크를 끄고 조작합니다.

~~~sh
XDG_DATA_HOME="$PWD/build/stages-test" godot --headless --fixed-fps 60 --script res://tests/stages.gd -- --test-save
XDG_DATA_HOME="$PWD/build/cinema-test" godot --headless --fixed-fps 60 --script res://tests/cinema.gd -- --test-save
XDG_DATA_HOME="$PWD/build/cues-cinema-test" godot --headless --fixed-fps 30 --script res://tests/cues.gd -- --test-save
XDG_DATA_HOME="$PWD/build/wishes-cinema-test" godot --headless --fixed-fps 30 --script res://tests/wishes.gd -- --test-save
XDG_DATA_HOME="$PWD/build/shorts-cinema-test" godot --headless --fixed-fps 20 --script res://tests/shorts.gd -- --test-save
XDG_DATA_HOME="$PWD/build/night-test" godot --headless --fixed-fps 60 --script res://tests/play.gd -- --test-save
python3 tests/browser.py build/Stages.html build/cinema --desktop --cinema
python3 tests/browser.py build/Stages.html build/cinema-touch --cinema
python3 tests/browser.py build/Stages.html build/shorts-touch --shorts
python3 tests/browser.py build/Stages.html build/touch --rooms
python3 tests/browser.py build/Stages.html build/pointers --desktop --rooms
python3 tests/browser.py build/Stages.html build/tray-touch --sewing
python3 tests/browser.py build/Stages.html build/tray-mouse --desktop --sewing
python3 tests/browser.py build/Stages.html build/cabin --desktop
python3 tests/browser.py build/Stages.html build/cabin-touch
~~~

### 옥상 영화관 시연 녹화

그래픽 화면이 제공되는 Linux에서 실행합니다. 시연은 별도의 저장 폴더에서 처음부터 실제 클릭으로 진행합니다. 화면의 원은 영상에만 들어가는 클릭 표시입니다. 정답과 오답을 모두 보여주는 시연 길이는 처음 플레이하는 사람의 소요 시간과 다릅니다.

~~~sh
mkdir -p build
XDG_DATA_HOME="$PWD/build/movie-cinema-test" godot --resolution 1280x720 --write-movie "$PWD/build/premiere.avi" --fixed-fps 15 --script res://tests/premiere.gd -- --test-save >build/premiere.log 2>&1
python3 tools/premiere.py build/premiere.avi build/premiere.log build/premiere.mp4
~~~

마지막 명령은 FFmpeg와 FFprobe를 사용해 클릭 시점에 맞춘 장 구분과 오디오가 있는 MP4를 만듭니다. 출력 파일이 이미 있으면 새 경로를 지정하세요.
