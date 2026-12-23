# CodexCloud

한국어 · [English](README.en.md) · [v0.1.0 다운로드](https://github.com/Soonwoo3380/codex_cloud/releases/tag/v0.1.0)

맥 메뉴 막대에서 Codex가 아직 작업 중인지, 얼마나 더 쓸 수 있는지 확인합니다. 구름 옆에 75%가 보이면 한도의 75%가 남았다는 뜻입니다.

![일반 모드에서는 구름을 따라 한 줄이 돌고 Fast에서는 두 줄이 돌며 번개가 움직이는 애니메이션 시안](docs/Orbit.gif)

구름을 클릭하면 요금제별 잔여량과 다음 초기화 시각이 나옵니다. 아래는 예시 데이터로 렌더링한 앱 화면입니다.

<img src="docs/ko-light.png" width="296" alt="주간 한도를 표시하는 밝은 메뉴"> <img src="docs/ko-dark.png" width="296" alt="5시간 한도와 주간 한도를 함께 표시하는 어두운 메뉴">

## 설치

1. [Codex CLI](https://developers.openai.com/codex/cli/)에 ChatGPT 계정으로 로그인합니다. 처음이라면 터미널에서 `codex login`을 실행하고 브라우저에서 로그인하세요. 이미 로그인했다면 이 단계는 건너뜁니다.
2. [Releases](https://github.com/Soonwoo3380/codex_cloud/releases/latest)에서 **CodexCloud-0.1.0-universal.zip**을 받습니다.
3. 압축을 풀고 `CodexCloud.app`을 응용 프로그램 폴더로 옮긴 뒤 엽니다. Dock에 창이 뜨지 않아도 메뉴 막대에 구름이 보이면 실행된 상태입니다.

이 버전은 임시 서명만 적용했고 Apple 공증을 받지 않았습니다. macOS가 실행을 차단하면 아래 소스 빌드 방법을 이용하세요.

## 사용법

- 5시간 한도와 주간 한도가 모두 있으면 메뉴 막대에 5시간 잔여량이 보입니다. 주간 한도만 있으면 주간 잔여량을 표시합니다. 퍼센트 한도가 없을 때는 계정에서 제공하는 크레딧 잔액을 표시합니다.
- 5분마다 잔여량을 확인합니다. 바로 확인하려면 구름을 클릭하고 **새로고침**을 선택하세요. 조회에 실패하면 마지막으로 확인한 값과 시각을 유지합니다.
- 구름 안의 `>_`는 일반 모드, 번개는 Fast 모드입니다. 앱은 5초마다 Codex 설정 파일의 최상위 `service_tier`를 확인합니다. 대화별로 바꾼 속도는 반영하지 않습니다.
- 작업이 끝나면 테두리가 멈춥니다. macOS에서 동작 줄이기를 켜면 작업 중에는 점선, 대기 중에는 실선으로 표시합니다.
- 앱을 종료하려면 구름 메뉴에서 **CodexCloud 종료**를 선택하세요.

<details>
<summary>잔여량이 75%에서 74%로 바뀌는 애니메이션 시안</summary>

일반 모드에서는 바뀌는 숫자만 위로 넘어갑니다. Fast 모드에서는 번개도 함께 반응합니다. GIF는 움직임을 보여 주기 위한 확대 시안입니다.

![일반 모드 숫자 전환](docs/Roll.gif)
![Fast 모드 숫자 전환](docs/Bolt.gif)
</details>

## 버전과 호환성

| 항목 | v0.1.0 |
| --- | --- |
| 운영체제 | macOS 14 Sonoma 이상 |
| 프로세서 | Apple Silicon과 Intel용 실행 파일을 하나로 묶었습니다. |
| 언어 | 한국어와 영어. macOS 언어 설정을 따릅니다. |
| 실행 확인 | Apple Silicon, macOS 26.7.3, Codex CLI 0.160.1 |
| 필요한 환경 | ChatGPT로 로그인한 Codex CLI와 인터넷 연결 |

Intel Mac과 macOS 14에서는 직접 실행해 보지 못했습니다. 앱 언어를 바꾸려면 시스템 설정의 일반 > 언어 및 지역 > 응용 프로그램에서 CodexCloud의 언어를 지정하고 앱을 다시 여세요.

## 연결과 개인정보

CodexCloud는 OpenAI의 공식 앱이 아닙니다. 설치된 Codex CLI의 [app-server](https://developers.openai.com/codex/app-server/)에 한도를 요청합니다. 앱에 API 키를 입력할 필요가 없습니다.

작업 상태는 로컬 기록을 바탕으로 추정합니다. 2초마다 `~/.codex/sessions`에서 최근 15분 안에 바뀐 세션 파일을 찾습니다. 변경된 파일은 끝에서 최대 4 MiB를 읽어 작업 시작, 완료, 중단 이벤트를 확인합니다. 대화 내용을 따로 저장하거나 전송하지 않습니다. 앱이 `CODEX_HOME`을 전달받으면 그 경로를 사용합니다.

기록이 15분 이상 끊기거나 Codex가 기록 형식을 바꾸면 실제 상태와 다를 수 있습니다. CLI를 찾지 못한다면 [검색 경로](Sources/Limits.swift)를 확인하세요. 잔여량이 표시되지 않으면 터미널에서 `codex login status`로 로그인 상태를 확인한 뒤 새로고침하세요.

## 소스에서 빌드하기

Xcode 또는 Command Line Tools가 필요합니다. 기존 앱을 종료하고 터미널에서 실행하세요.

```sh
git clone https://github.com/Soonwoo3380/codex_cloud.git
cd codex_cloud
bash scripts/test.sh
bash build.command
open CodexCloud.app
```

배포용 ZIP과 SHA-256 체크섬은 `bash build.command --universal` 실행 후 `bash scripts/package.sh`로 만듭니다. 결과는 `dist/`에 있습니다. 저장소에 `Info.plist` 버전과 일치하는 태그(예: `v0.1.0`)를 푸시하면 [배포 워크플로](.github/workflows/release.yml)가 테스트 후 릴리스를 발행합니다.
