# 갈피의 그림 여행

Godot 4.7.2로 만든 한 장짜리 숨은그림찾기 게임입니다. 첫 여행지는 구름섬의 **코끝의 빵집**입니다. 획득한 기념 우표와 친구들이 보여 준 행동은 여행 수첩에 남습니다.

## 플레이

- **여행 시작** 또는 커다란 수첩을 선택하세요. 짧은 여행 장면은 한 번 눌러 건너뛸 수 있습니다.
- 아래쪽 그림 두 개와 같은 친구를 찾아보세요. 순서는 자유롭고 오답이나 시간 제한이 없습니다. 돋보기 또는 아직 못 찾은 친구의 초상화를 누르면 그 친구가 있는 곳을 잠깐 표시합니다.
- 빵집 주인과 진열대도 눌러 보세요. 친구를 찾은 뒤 한 번 더 누르면 도감에 새로운 행동이 남습니다.
- 두 친구를 다 찾으면 하단의 기념 우표가 여행 지도와 연결됩니다. 도감에서는 초상화를 골라 발견한 행동을 다시 볼 수 있습니다.
- 눈 모양 버튼을 누르면 그림만 남습니다. 아무 데나 한 번 눌러 돌아옵니다.
- 집 버튼은 첫 화면으로 이동합니다. 중간에 나갔다면 **이어하기**, 모두 찾았다면 **다시 놀기**가 표시됩니다. 다시 놀아도 도감과 우표는 유지됩니다.

터치와 왼쪽 클릭을 지원합니다. 가로 화면을 기준으로 구성했으며 세로 화면에서는 그림과 입력 좌표가 함께 90도 회전합니다. PC에서 창을 세로로 좁히면 가로 방향으로 넓혀 주세요.

| 키 | 기능 |
| --- | --- |
| Enter 또는 Space | 시작, 장면 건너뛰기 |
| Tab | 수첩 열기와 닫기 |
| H | 힌트 |
| M | 음소거 전환 |
| V | 그림 감상 모드 |
| Esc | 닫기 또는 첫 화면으로 돌아가기 |
| F11 | 데스크톱 실행 파일의 전체 화면 전환 |

## 실행과 저장

- Windows x64 배포본은 압축을 푼 뒤 `Galpi.exe`를 실행합니다. 서명되지 않은 개발용 빌드입니다.
- Linux x86-64 배포본은 압축을 풀고 `./Galpi.x86_64`를 실행합니다. 필요하면 먼저 `chmod +x Galpi.x86_64`를 실행하세요.
- 단일 파일판 `Galpi.html`은 다운로드한 뒤 WebGL 2 및 DecompressionStream을 지원하는 최신 브라우저에서 엽니다. 외부 리소스를 내려받지 않습니다. 로컬 HTML을 제한하는 뷰어나 브라우저에서는 일반 웹 배포본을 localhost 또는 HTTPS로 서비스하세요.
- 네이티브 진행 정보는 `user://journal.cfg`에 기록합니다. Windows는 `%APPDATA%/Galpi`, Linux 기본 설정은 `~/.local/share/Galpi`입니다. 웹은 브라우저의 사이트 저장 공간을 사용합니다. 로컬 파일의 저장 권한이나 시크릿 모드, 사이트 데이터 삭제, 브라우저 변경에 따라 기록이 유지되지 않을 수 있습니다.
- 소리에는 직접 합성한 환경음과 효과음이 들어 있습니다. 첫 사용자 입력부터 재생됩니다.

## 프로젝트 실행

Godot 4.7.2 표준판에서 `project.godot`을 불러온 뒤 F5를 누릅니다. 호환성 렌더러를 사용하며 한국어 글꼴이 포함되어 있습니다. CLI에서는 프로젝트 루트에서 다음을 실행합니다.

```sh
godot --headless --import
godot --path .
```

| 파일 | 담당 |
| --- | --- |
| game/main.gd | 타이틀, 구름섬 입장, 입력 변환, 저장, 진행 표시 |
| game/bakery.gd | 애니메이션, 리본 궤적, 김과 불빛, 각 대상의 터치 영역 |
| game/journal.gd | 지도, 우표, 친구 도감, 행동 재생 |
| game/paper.gd | 일러스트와 수첩에 공통으로 쓰이는 그리기 함수 |
| game/sound.gd | 환경음과 효과음 동시 재생 |
| assets/art | 그림과 자세별 투명 스프라이트 |
| tools/audio/bakery.py | Python, NumPy, SciPy로 효과음 재생성 |

첫 그림만 구현되어 있습니다. 다음 그림을 연결할 때는 `game/bakery.gd`의 enter, act, focus, target 흐름을 참고하고 지도와 저장 키도 별도로 추가합니다. 현재 발견 상태는 두 친구의 비트로, 도감은 친구당 두 행동으로 저장됩니다. 모락이는 필수 찾기 대상에 포함되지 않습니다.

## 빌드

Godot 4.7.2용 공식 내보내기 템플릿을 설치하고 프로젝트를 가져온 뒤 실행합니다. 출력 폴더는 프로젝트 밖에 둡니다.

```sh
mkdir -p ../out/web
godot --headless --export-release "Windows Desktop" ../out/Galpi.exe
godot --headless --export-release Linux ../out/Galpi.x86_64
godot --headless --export-release Web ../out/web/index.html
python3 tools/web/pack.py ../out/web ../out/Galpi.html
```

일반 웹 배포는 `../out/web`의 파일 전체를 같은 경로에 둡니다. 단일 HTML 생성기는 4.7.2 단일 스레드 웹 템플릿에 맞춰 작성되었습니다. 엔진을 업그레이드할 때는 로더와 오디오 모듈 경로를 확인하세요.

## 검증

첫 번째 명령은 별도 테스트 저장 파일로 두 가지 발견 순서, 재시작, 음소거, 수첩을 검사합니다. 두 번째 명령은 렌더링 화면에서 플레이 영상을 기록합니다. 세 번째는 Python Playwright와 Chromium을 사용해 브라우저에서 HTML을 열고, 네트워크를 끈 상태로 마우스와 터치 입력을 보낸 뒤 화면과 저장 데이터를 검사합니다.

```sh
godot --headless --fixed-fps 30 --script res://tests/playthrough.gd
godot --fixed-fps 30 --write-movie ../out/play.avi --script res://tests/playthrough.gd -- --demo
python3 tests/browser.py ../out/Galpi.html ../out/browser-test --chromium /usr/bin/chromium
```

## 제작 및 라이선스

이 대화에서 만든 갈피 시안을 바탕으로 GPT 이미지 생성으로 배경과 동작별 그림을 제작했습니다. 동작과 터치 반응은 Godot에서 구현합니다. Godot 엔진의 MIT 고지는 `GODOT-LICENSE.txt`에 있습니다. 주아와 개구 글꼴은 SIL Open Font License 1.1을 따르며 원문은 `assets/fonts`에 있습니다.
