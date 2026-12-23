<p align="center"><img src="docs/icon.png" width="96" height="96" alt="CodexCloud"></p>
<h1 align="center">CodexCloud</h1>

한국어 · [English](README.en.md)

맥 메뉴 막대에서 Codex 잔여량과 작업 상태를 확인합니다.

<p align="center"><img src="docs/usage-roll.gif?v=5" width="720" alt="일반 모드와 Fast 모드에서 작업 중 잔여량이 75%에서 74%로 내려가는 모습"></p>

구름을 클릭하면 사용 중인 모델과 추론 수준, 한도별 잔여량과 초기화 시각이 보입니다.

<p align="center"><img src="docs/ko-light.png" width="296" alt="5시간 한도와 주간 한도를 함께 표시하는 밝은 메뉴"> <img src="docs/ko-dark.png" width="296" alt="5시간 한도와 주간 한도를 함께 표시하는 어두운 메뉴"></p>

### 잔여량이 적을 때

메뉴 막대의 잔여량이 15% 이하로 떨어지면 구름과 안쪽 기호가 주황색으로 바뀝니다.

<p align="center"><img src="docs/usage-low.gif?v=5" width="720" alt="일반과 Fast 모드에서 잔여량이 16%에서 15%로 줄면서 구름만 주황색으로 바뀌는 모습"></p>

<p align="center"><img src="docs/ko-low.png" width="296" alt="5시간 한도 14% 남음"> <img src="docs/ko-empty.png" width="296" alt="5시간 한도 소진과 초기화 시각"></p>

### 잔여량이 100%로 돌아올 때

숫자가 슬롯머신처럼 돌다가 무작위 순서로 멈추면 구름이 다시 나타납니다.

<p align="center"><img src="docs/usage-refill.gif" width="480" alt="잔여량이 12%에서 100%로 복구되는 3초 애니메이션"></p>

## 소스에서 설치하기

이 저장소에서는 소스 코드만 제공합니다. macOS 14 이상에서 Xcode 또는 Command Line Tools가 필요합니다. 개발 도구가 없다면 터미널에서 `xcode-select --install`을 실행하고 설치를 마치세요.

[Codex CLI](https://developers.openai.com/codex/cli/)에 ChatGPT 계정으로 로그인하세요. 이미 로그인했다면 바로 아래 명령을 실행하면 됩니다. 처음이라면 CLI를 설치한 뒤 터미널에서 `codex login`을 실행하세요.

기존 CodexCloud가 실행 중이면 종료한 뒤 터미널에서 다음 명령을 실행하세요.

```sh
git clone https://github.com/Soonwoo3380/codex_cloud.git
cd codex_cloud
bash scripts/test.sh
bash build.command
open CodexCloud.app
```

메뉴 막대에 구름이 나타나면 실행된 상태입니다. 앱을 응용 프로그램 폴더에 두려면 구름 메뉴에서 **CodexCloud 종료**를 선택하고 `codex_cloud` 폴더 안의 `CodexCloud.app`을 옮긴 뒤 다시 여세요.

## 사용법

- 메뉴 막대에 표시되는 한도는 요금제에 따라 달라집니다.
- 5분마다 잔여량을 확인합니다. 바로 확인하려면 구름을 클릭하고 **새로고침**을 선택하세요. 조회에 실패하면 마지막으로 확인한 값과 시각을 유지합니다.
- 구름 안의 `>_`는 일반 모드, 번개는 Fast 모드입니다. 앱은 5초마다 Codex 설정 파일의 최상위 `service_tier`를 확인합니다. 대화별로 바꾼 속도는 반영하지 않습니다.
- 작업이 끝나면 테두리가 멈춥니다. macOS에서 동작 줄이기를 켜면 작업 중에는 점선, 대기 중에는 실선으로 표시합니다.
- 앱을 종료하려면 구름 메뉴에서 **CodexCloud 종료**를 선택하세요.

<details>
<summary>숫자 전환 애니메이션</summary>

<p align="center"><img src="docs/Roll.gif?v=5" width="546" alt="일반 모드 숫자 전환"></p>
<p align="center"><img src="docs/Bolt.gif?v=3" width="680" alt="Fast 모드 숫자 전환"></p>
</details>

## 버전과 호환성

| 항목 | v0.1.0 |
| --- | --- |
| 운영체제 | macOS 14 Sonoma 이상 |
| 프로세서 | 기본 빌드는 현재 Mac의 아키텍처를 사용합니다. Apple Silicon과 Intel을 함께 지원하려면 `bash build.command --universal`을 실행하세요. |
| 언어 | 한국어와 영어. macOS 언어 설정을 따릅니다. |
| 실행 확인 | Apple Silicon, macOS 26.7.3, Codex CLI 0.160.1 |
| 필요한 환경 | ChatGPT로 로그인한 Codex CLI와 인터넷 연결 |

## 연결과 개인정보

CodexCloud는 OpenAI의 공식 앱이 아닙니다. 설치된 Codex CLI의 [app-server](https://developers.openai.com/codex/app-server/)에 한도를 요청합니다. 앱에 API 키를 입력할 필요가 없습니다.

앱은 2초마다 `~/.codex/sessions`에서 변경된 파일을 확인합니다. 세션 유형과 작업 시작·완료·중단 기록, 모델명, 추론 수준을 읽습니다. 동시에 여러 채팅이 작업 중이면 가장 최근에 작업을 시작한 사용자 채팅을 표시합니다. 작업이 끝나면 마지막으로 사용한 모델과 추론 수준이 남습니다. 자동 검토와 하위 에이전트는 제외합니다. 기록에 없는 값은 대시로 표시합니다.

작업 상태는 최근 15분 안에 기록이 바뀐 세션에서 추정합니다. 마지막 모델을 찾을 때는 이전 기록도 확인합니다. 파일 앞부분에서 세션 유형을 확인하고 끝에서 최대 4 MiB를 읽습니다. 대화 내용을 따로 저장하거나 전송하지 않습니다. 앱이 `CODEX_HOME`을 전달받으면 그 경로를 사용합니다.

기록이 15분 이상 끊기거나 Codex가 기록 형식을 바꾸면 실제 상태와 다를 수 있습니다. CLI를 찾지 못한다면 [검색 경로](Sources/Limits.swift)를 확인하세요. 잔여량이 표시되지 않으면 터미널에서 `codex login status`로 로그인 상태를 확인한 뒤 새로고침하세요.

## 라이선스

비상업적인 개인 사용과 학습을 위해 설치하고 수정할 수 있습니다. 상업적 이용, 판매, 재판매, 재배포에는 별도 허락이 필요합니다. [라이선스 전문](LICENSE)
