# 심야열차 · 마지막 승차권

**제1화  07호 객실**은 Godot 4.7.2로 만든 한국어 포인트 앤 클릭 방탈출 게임입니다. 별호수역에 도착하기 전 승차권을 검표하고 객실을 나가세요. 제한 시간이나 오답 벌점은 없습니다. 짐 선반의 여행 가방에는 따로 찾을 수 있는 추억이 있습니다.

## 실행할 게임 선택

- **심야열차**는 저장소 최상위의 [project.godot](project.godot)을 Godot 4.7.2에서 열고 F5를 누르면 시작합니다. 첫 화면에 ‘심야열차’와 ‘승차하기’가 표시됩니다.
- [엽서 한 장](postcards/README.md)의 빵집 숨은그림찾기는 [postcards/project.godot](postcards/project.godot)을 열어 실행합니다. 두 게임은 별도로 저장됩니다.

## 플레이

- Windows와 Linux에서는 배포 압축을 풀고 Midnight07을 실행하세요. 웹판은 Midnight07.html 한 파일을 저장해 WebGL 2를 지원하는 최신 브라우저에서 엽니다. 작은 화면에서는 가로 방향이 좋습니다.
- 마우스 클릭과 터치로 방을 조사합니다. 오른쪽 위 눈은 조사 지점을 표시하고 전구는 진행 상황에 맞는 힌트를 두 단계로 보여 줍니다.
- 손에 넣은 물건은 오른쪽 아래에 보관됩니다. 누르면 다시 살펴볼 수 있습니다. 필요한 곳에서 자동으로 사용하는 도구도 있습니다.
- Esc는 닫기 또는 메뉴, H는 힌트, M은 소리, F11은 전체 화면입니다.
- 방의 주요 진행 상황과 발견한 단서는 자동으로 저장됩니다. 입력 중인 번호와 단추 순서는 화면을 떠나거나 게임을 닫으면 초기화될 수 있습니다. 앱은 Godot의 Midnight07 사용자 데이터 폴더에 night.cfg를 씁니다. 웹판의 저장은 브라우저의 사이트 저장소 설정과 파일 열기 방식에 따라 달라집니다.
- 탈출 후에도 아직 열지 않은 여행 가방을 다시 보러 갈 수 있습니다. 처음부터 시작하면 객실의 진행이 초기화되고 단추 배치가 바뀝니다.

## 개발 및 검증

다음 명령은 저장소 최상위에서 실행합니다.

~~~sh
godot --headless --import
godot --path .
~~~

art/manifest.json에는 점등과 소등 원화의 총 132개 레이어 위치와 순서가 있습니다. room.gd에서 원화를 배치하고 개체별로 이동합니다. progress.gd는 저장 상태와 힌트, interface.gd는 공통 UI와 표, main.gd는 조사와 퍼즐을 담당합니다. 한국어 폰트는 Noto CJK의 부분 집합입니다. 글이 바뀌면 Linux에서 fonts-noto-cjk와 fonttools를 사용해 bash tools/fonts.sh로 글리프를 갱신한 다음 다시 임포트하세요.

같은 버전의 표준 내보내기 템플릿을 설치한 환경에서 아래 명령으로 배포판을 만듭니다.

~~~sh
mkdir -p build/web
godot --headless --export-release Web build/web/index.html
python3 tools/pack_web.py build/web build/Midnight07.html
godot --headless --export-release 'Windows Desktop' build/Midnight07.exe
godot --headless --export-release Linux build/Midnight07.x86_64
~~~

첫 검증은 Linux에서 임시 저장 경로에 한정해 잘못된 입력, 이어하기, 두 결말과 역순 수집을 검사합니다. 두 번째 검증은 Python Playwright와 Chromium을 사용합니다. 시험용 로컬 서버에서 HTML을 내려받은 다음 네트워크를 끄고 입력을 재현하며 화면을 저장합니다.

~~~sh
XDG_DATA_HOME="$PWD/build/night-test" godot --headless --fixed-fps 60 --script res://tests/play.gd -- --test-save
python3 tests/browser.py build/Midnight07.html build/touch
python3 tests/browser.py build/Midnight07.html build/mouse --desktop
~~~

Godot과 Noto CJK의 라이선스는 GODOT-LICENSE.txt 및 fonts/Noto-LICENSE.txt에 있습니다.
