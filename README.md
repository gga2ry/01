# 1단계 · 침대 열차 객실

Godot 4.7.2로 만든 독립형 방탈출 맵입니다. 저장소 최상위의 [project.godot](project.godot)을 열고 F5를 누르면 객실에서 시작합니다. 이전 빵집 프로젝트는 저장소의 별도 폴더 `postcards/`에 보관합니다.

## 실행과 조작

- 웹에서는 `Stage01.html`을 내려받아 WebGL 2를 지원하는 브라우저에서 엽니다. 휴대폰은 가로 방향을 권장합니다.
- Windows와 Linux는 해당 배포 파일의 압축을 풀고 Stage01 실행 파일을 엽니다.
- 클릭하거나 터치해 조사합니다. 왼쪽 아래 가방을 열어 물건을 고른 뒤 객실의 대상을 누릅니다. 선택한 물건을 다시 누르면 선택이 해제됩니다.
- 돋보기로 자세히 보고, 뒤집기 아이콘이 있는 물건은 뒷면도 볼 수 있습니다. 맞물리는 물건은 가방에서 연달아 선택해 조합합니다.
- 열쇠를 고르면 열쇠 구멍 앞에, 검표기 화면에서 승차권을 고르면 투입구 앞에 놓입니다. 물건이나 입구를 누르면 사용할 수 있습니다. 선택을 취소하면 물건은 가방에 남습니다.
- 여행 가방의 각 숫자는 위쪽을 누르면 1씩 커지고 아래쪽을 누르면 1씩 작아집니다. 위아래로 쓸거나 마우스 휠을 돌려도 됩니다. 0과 9는 서로 이어집니다.
- 왼쪽 위 메뉴에서 소리, 전체 화면, 처음부터 다시 시작을 조작합니다. 다시 시작은 확인을 거쳐 이 맵의 진행만 초기화합니다.
- Esc 또는 우클릭으로 선택을 취소하거나 화면을 닫습니다. M은 음소거, F11은 전체 화면입니다.
- 새 저장 위치는 `user://room.cfg`입니다. 이전 버전의 저장 기록은 불러오지 않습니다. 웹은 브라우저의 로컬 저장소 설정에 따라 진행 기록이 유지되지 않을 수 있습니다.

## 개발

`art/manifest.json`은 점등과 소등 원화의 레이어 위치와 순서를 담습니다. `room.gd`에서 원화를 배치하고 개체별로 움직입니다. `progress.gd`는 저장 상태, `interface.gd`는 공통 화면 요소, `main.gd`는 조사와 소지품, 퍼즐을 담당합니다.

저장소 최상위에서 실행합니다. 한국어 활자를 변경하면 Linux에서 fonts-noto-cjk와 fonttools를 설치하고 `bash tools/fonts.sh`로 글꼴을 갱신한 뒤 다시 임포트합니다.

~~~sh
godot --headless --import
godot --path .
~~~

## 내보내기

Godot 버전과 일치하는 표준 내보내기 템플릿을 사용합니다.

~~~sh
mkdir -p build/web
godot --headless --export-release Web build/web/index.html
python3 tools/pack_web.py build/web build/Stage01.html
godot --headless --export-release 'Windows Desktop' build/Stage01.exe
godot --headless --export-release Linux build/Stage01.x86_64
~~~

## 검증

Linux에서 별도 저장 경로를 지정해 수집, 선택, 조합, 잘못된 사용, 저장과 복원, 두 가지 탈출 경로, 재시작을 검사합니다. 웹 검사는 Python Playwright와 Chromium을 사용합니다. 로컬 서버에서 HTML 한 파일만 읽은 뒤 네트워크를 끄고 마우스와 터치로 조작한 화면을 저장합니다.

~~~sh
XDG_DATA_HOME="$PWD/build/night-test" godot --headless --fixed-fps 60 --script res://tests/play.gd -- --test-save
python3 tests/browser.py build/Stage01.html build/touch
python3 tests/browser.py build/Stage01.html build/mouse --desktop
~~~

Godot과 Noto CJK의 라이선스는 GODOT-LICENSE.txt와 fonts/Noto-LICENSE.txt에 있습니다.
