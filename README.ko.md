<p align="center">
  <img src="docs/icon.png" width="128" height="128" alt="Cicada 아이콘">
</p>

<h1 align="center">Cicada · 知了</h1>

<p align="center">
  어떤 회의도, 어떤 방송도 언어 장벽 없이.<br>
  알아듣고, 말하고, 기록합니다. Mac, Windows, Linux, Android, iPhone, iPad에서 실시간 회의록, 이중 언어 기록, 자막, 동시통역을 제공합니다.
</p>

<p align="center">
  <a href="https://cicada.indaloop.app/ko/"><img src="https://img.shields.io/badge/%EC%9B%B9%EC%82%AC%EC%9D%B4%ED%8A%B8-cicada.indaloop.app-E8552B?style=for-the-badge" alt="웹사이트: cicada.indaloop.app" height="36"></a>
  &nbsp;
  <a href="https://cicada.indaloop.app/ko/download/"><img src="https://img.shields.io/badge/%EB%8B%A4%EC%9A%B4%EB%A1%9C%EB%93%9C-Mac%20·%20Windows%20·%20Linux%20·%20Android%20·%20iPhone%20·%20iPad-15171C?style=for-the-badge" alt="Mac, Windows, Linux, Android, iPhone, iPad 다운로드" height="36"></a>
  &nbsp;
  <a href="https://x.com/wquguru"><img src="https://img.shields.io/badge/%ED%8C%94%EB%A1%9C%EC%9A%B0-@wquguru-000000?style=for-the-badge&logo=x&logoColor=white" alt="X에서 @wquguru 팔로우" height="36"></a>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-14.4%2B-black" alt="macOS 14.4+">
  <img src="https://img.shields.io/badge/Windows-10%202004%2B-black" alt="Windows 10 2004+">
  <img src="https://img.shields.io/badge/Ubuntu-22.04%2B-black" alt="Ubuntu 22.04+">
  <img src="https://img.shields.io/badge/Android-10%2B-black" alt="Android 10+">
  <img src="https://img.shields.io/badge/iOS-26%2B-black" alt="iOS 26+">
  <img src="https://img.shields.io/badge/%EB%9D%BC%EC%9D%B4%EC%84%A0%EC%8A%A4-Apache--2.0-blue" alt="Apache-2.0">
</p>

<p align="center">⭐ 쓸 만하다면 나중에 다시 찾기 쉽게 Star를 눌러 주세요</p>

<p align="center"><a href="README.md">English</a> · <a href="README.zh-CN.md">简体中文</a> · <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a></p>

> [!WARNING]
> **공지**: Cicada는 어떤 암호화폐, 토큰, NFT와도 관련이 없습니다. 코인을 발행한 적이 없고 앞으로도 발행하지 않습니다.

회의를 하거나 라이브 방송을 볼 때, Cicada는 실시간으로 이중 언어 자막을 보여주고 들으면서 체계적인 회의록을 작성합니다. 발언 차례가 되면 말하기 키(Mac은 오른쪽 `⌥`, Windows는 오른쪽 `Ctrl`, 변경 가능)를 누른 채 말하면 상대방이 회의에서 바로 번역된 음성을 듣습니다. Cicada는 시스템 소리를 직접 읽기 때문에 회의에 봇을 넣지 않아 상대방은 전혀 눈치채지 못합니다. Apple silicon Mac에서는 인식이 모두 기기 안에서 이루어져 소리가 컴퓨터 밖으로 나가지 않습니다.

**사용 가능한 곳**: 컴퓨터에서 소리가 나는 모든 곳에서 쓸 수 있습니다. Tencent Meeting, Feishu, DingTalk, WeCom, Zoom, Teams, Google Meet, Webex, Discord, Telegram 음성 채팅은 물론 X Spaces, YouTube, Twitch, Bilibili 라이브, 팟캐스트 및 웹페이지도 지원합니다. 스마트폰에서는 시스템에서 통화 및 회의 앱 소리 녹음을 허용하지 않으므로, 스피커폰을 켜고 '대면' 모드를 사용하면 됩니다.

<p align="center">
  <img src="docs/demo.gif" width="800" alt="YouTube에서 재생 중인 Bloomberg 영어 라이브 방송과 오른쪽의 Cicada가 실시간으로 정리한 중국어 회의록, 안건, 피시본 다이어그램, 하단의 이중 언어 자막">
</p>

## 지원 플랫폼

| 플랫폼 | 요구 사항 | 비고 |
|---|---|---|
| Mac | macOS 14.4+, Apple silicon / Intel | 모든 기능 지원. Apple silicon은 기기 내 음성 인식(키 없이도 사용 가능), Intel 버전은 Ling 키 필요(Ming으로 음성 인식) |
| Windows | Windows 10 2004+, x64 / ARM64 | Ling, OpenRouter, ZenMux 등 AI 서비스 키 필요. [windows/](windows/README.md) 참고 |
| Linux | Ubuntu 22.04 / 24.04 데스크톱 | AI 서비스 키 필요. 화면 공유 시 회의록 창이 보임. [linux/](linux/README.md) 참고 |
| Android | Android 10+ | AI 서비스 키 필요. 동영상·라이브 자막, 대면 통역. [android/](android/README.md) 참고 |
| iPhone / iPad | iOS / iPadOS 26+ | TestFlight 공개 베타. 기기 내 음성 인식(키 없이도 사용 가능). 마이크로 회의실을 듣고, 화면 방송으로 다른 앱 소리도 들음. 대면 통역. [아래](#iphone-및-ipad) 참고 |

설치 파일은 [웹사이트 다운로드 페이지](https://cicada.indaloop.app/ko/download/)와 [Releases](https://github.com/wquguru/cicada/releases)에서 받을 수 있습니다. iPhone·iPad 버전은 [TestFlight](https://testflight.apple.com/join/6qzpqJQf)에서 설치합니다. 모든 플랫폼이 버전 번호와 회의 기록 형식을 공유하며, 아래 기능은 Mac 버전을 기준으로 설명합니다.

## 주요 기능

Mac 홈과 메뉴 막대에는 ‘실시간 번역’, ‘회의 참모’, ‘회의 기록’이 있습니다. 회의 기록에서 발언을 검색하거나 녹음을 재생할 수 있습니다. 세션을 시작하면 소리를 수집합니다. 왼쪽 탐색 막대로 화면을 전환하고 오른쪽 위 톱니바퀴에서 공통 설정을 엽니다. ‘유형 관리’에서 회의 유형을 추가하거나 복사하고 참모가 어떻게 도와줄지 작성할 수 있습니다. 저장한 유형은 다시 사용할 수 있고, 이전 회의에는 시작 당시의 지시가 남습니다. 사전 자료를 직접 입력하거나 붙여 넣고 Markdown, TXT, 텍스트 PDF, Word(.docx) 파일 여러 개를 불러와 함께 편집할 수 있습니다. 면접에서는 채용 공고와 이력서를 바탕으로 답변 방향을 제안하고, 교육에서는 단락의 요점과 근거가 부족한 부분을 짚습니다. 진행자가 수강생에게 수업 질문을 하면 다른 사람이 지목되거나 먼저 답해도 비교해 볼 수 있는 독립적인 답변과 이유를 보여 줍니다. 업계 관행과 자료로 확인되는 공식 기준을 구분합니다. 주간 회의와 스탠드업에서는 상사에게 확인할 조건과 지목받았을 때의 답변 방향을 정리합니다. 주제를 비워 두면 회의 유형과 당일 날짜를 이름으로 사용합니다. 설정 후 회의에 입장해 ‘시작’을 누르면 소리를 수집합니다. ‘일시정지’로 수집을 멈추고 ‘계속’으로 같은 회의의 녹음을 이어 가며, ‘회의 종료’로 마칩니다. 기본 창 왼쪽에는 원문, 오른쪽에는 근거 발언이 연결된 개인 전략이 표시됩니다. 번역은 기본적으로 꺼져 있습니다. 회의가 끝나면 같은 화면에서 회의록을 열 수 있습니다. 회의 목록에서 회의를 선택하고 ‘참모 기록 보기’를 누르면 회의 중 제안을 다시 볼 수 있습니다. 폴더 저장을 켜면 회의록 옆에 개인 전략 파일도 저장됩니다. OpenAI 음성 인식 설정에서 이 Mac에서 받아쓰기, 클라우드 구간별 받아쓰기 또는 클라우드 실시간 받아쓰기를 선택할 수 있습니다. 실시간 모드는 gpt-live-transcribe로 말하는 도중 자막을 표시하며 연결이 끊기면 구간별 받아쓰기로 전환합니다. 두 OpenAI 클라우드 모드 모두 이번 회의 주제, 참석자 이름, 사전 자료에 나온 용어를 음성 인식에 활용합니다. 교육에서는 한 가지 원칙의 조건을 다 설명하면 한 문장으로 정리하고, 답을 요청받으면 바로 답변을 보여 줍니다. 현장 제안은 항상 펼쳐져 있으며 최신 제안이 맨 위에 표시됩니다. 잘못 들은 단어 수정을 켜면 실시간 번역과 같은 방식으로 발언을 한 문장씩 교정한 뒤 조언을 만듭니다. 원래 표기로 되돌릴 수도 있습니다. 키워드 목록이 반복되면 해당 구간의 음성을 키워드 힌트 없이 다시 인식합니다. 시작 전에 회의에서 사용할 언어를 선택할 수 있습니다. 회의록은 설정에서 지정한 언어로 작성됩니다. ‘참모에게 질문’에서 설정한 API의 텍스트 모델을 선택하고 기존 회의록, 최근 확정된 발언 8개와 질문에 관련된 이전 발언를 바탕으로 대화할 수 있습니다. 회의록 결론의 시간을 누르면 근거 발언으로 이동하며, 근거가 불분명하면 ‘확인 필요’로 표시됩니다. 특정 발언에 대해 질문하거나 회의 후 비공개 대화를 다시 볼 수 있습니다.

회의 참모와 동시통역은 AI 서비스의 음성 인식 메뉴를 함께 사용합니다. OpenAI를 사용하면 로컬 Apple 또는 Whisper large-v3-turbo, 클라우드 gpt-transcribe 또는 gpt-live-transcribe를 선택할 수 있습니다. 자동 설정은 회의에서 구간별 전사를, 통역에서 실시간 전사를 사용합니다. 로컬 Whisper는 whisper.cpp 엔진과 모델을 설치해야 합니다.

화자 식별을 켜면 목소리를 처음 구분한 발언부터 화자별로 같은 번호를 표시합니다. 번호를 눌러 이름을 입력할 수 있으며, 구분하지 못한 발언은 별도로 표시합니다.

### 실시간 회의록 및 이중 언어 기록

교육 후 시간과 발언자 역할이 표시된 전사본을 만든 뒤 교육 자료와 책임자 요청·수강생 발언을 따로 정리합니다. AI 설정에서 의심 구간만 다시 듣기, 전체 녹음 다시 인식, 실시간 전사본 사용을 선택할 수 있습니다. 로컬 Apple 음성 인식, Whisper 또는 OpenAI gpt-transcribe로 다시 인식하며 OpenAI 선택 시 해당 오디오가 OpenAI에 전송됩니다. 종료된 교육에서 같은 과정의 녹음을 골라 합쳐서 내보낼 수 있습니다.

들으면서 요약, 안건 요점, 결론, 할 일, 피시본 다이어그램, 인명·용어집을 정리합니다. Mac에서는 타임스탬프를 클릭하면 인용한 발언으로 이동합니다. 원문을 확인할 수 없는 결론과 할 일에는 ‘확인 필요’가 표시됩니다. 이전 회의록에서도 시간 링크를 사용할 수 있습니다. `⌘F`로 검색하면 잘못 인식된 동음이의어까지 함께 찾아줍니다.

AI 서비스를 연결하면 잘못 들은 인명과 용어를 그 자리에서 고칩니다. 발음이 같은 오타는 바로 고치고, 낯선 이름은 먼저 한 번 물어본 뒤 "네"라고 답하면 그다음부터 자동으로 고칩니다. 자주 쓰는 단어는 설정의 "단어 목록"에 미리 붙여 넣을 수 있습니다. 회의 후에도 "이 줄 고치기…"로 회의 전체의 같은 오류를 한꺼번에 고칠 수 있으며 언제든 되돌릴 수 있습니다.

### 실시간 자막 및 언어 감지

상대방이 말하기 시작하면 몇 초 안에 언어를 감지해 시스템 언어로 번역합니다. 시작 전에 메뉴 막대 패널에서 자막 바를 선택하거나 듣는 중에 `⌃⌥S`로 표시 방식을 바꿀 수 있습니다. 실시간 번역을 시작하면 자막 바가 펼쳐집니다. 기본 설정에서는 4초 동안 조용하면 접히고 다음 자막이 들어오면 다시 펼쳐집니다. 포인터를 올리면 반투명해집니다. Apple silicon 탑재 macOS 26에서는 15~30초 뒤에 기기에서 다시 듣고 보정하여 오타와 빠진 글자를 고칩니다.

### 오프라인 및 하이브리드 회의

"마이크 켜기"를 누르면 현장의 말을 기록합니다. 하이브리드 회의도 이 버튼 하나로 됩니다. 컴퓨터 소리는 "온라인", 마이크는 "현장"으로 표시해 하나의 기록에 함께 남깁니다(macOS 14와 15에서는 마이크를 켜면 현장 소리만 듣습니다). 스피커를 쓸 때는 자동으로 중복을 제거하며, 이어폰을 끼면 양쪽이 동시에 말해도 모두 기록합니다. Windows와 Linux도 규칙이 같습니다.

Mac에서는 버튼 옆 작은 화살표로 마이크(iPhone이나 회의용 마이크 등)만 따로 바꿀 수 있으며, 시스템 기본 설정은 건드리지 않습니다. 마이크로 들은 내용은 회의록에만 남고 회의로 보내지지 않습니다. 상대가 내 말을 듣게 하려면 아래 동시통역을 쓰세요.

### 동시통역

오른쪽 `⌥` 키를 누른 채 말하면 상대방이 회의 앱에서 번역된 음성을 듣습니다.

Mac에서는 "설정 › 동시통역"에서 "키 없이 말하기"를 켤 수도 있습니다. 회의를 듣는 동안 그냥 말을 꺼내면 회의 소리가 자동으로 줄고, 1초 멈추면 번역이 전달됩니다. 마이크를 켜 둔 동안에는 일시 정지되며, 주변에 사람이 있으면 다른 사람의 말이 내 말로 처리되지 않도록 다시 키 입력 방식으로 바꾸는 것이 좋습니다.

기능을 켜면 클릭 한 번으로 내려받아 설치하는 가상 드라이버 BlackHole 2ch로 시스템 마이크를 전환합니다. Ling API 키를 입력하면 자연스러운 음성을 쓰거나 8~30초 녹음으로 내 목소리를 복제할 수 있고, 입력하지 않아도 Mac 기본 음성을 쓸 수 있습니다. Windows와 Linux의 동시통역, Android의 대면 모드에서도 Ling API 키가 있으면 10~15초 녹음으로 내 목소리를 쓸 수 있습니다.

<p align="center">
  <img src="docs/interpreting.png" width="640" alt="오른쪽 Option 말하기 키, 대상 언어, Ming 음성 미리 듣기, macOS 음성이 표시된 동시통역 설정 화면">
</p>

### 회의 기록

이중 언어 기록, 회의록, 원본 녹음은 모두 기기에 저장됩니다. 아무 문장이나 클릭하면 그 위치부터 다시 들을 수 있고, 글자가 강조되며 함께 스크롤됩니다. 기기 내 성문 모델이 화자를 자동으로 구분하며(Ling 키가 있으면 이름도 채움), 잘못 구분되면 언제든 이름을 바꾸거나 합칠 수 있습니다. Mac에서는 화자에게 이름을 붙이고 "이 목소리 기억"을 누르면(먼저 상대에게 알려 주세요) 이후 회의에서 바로 알아봅니다. 성문은 이 Mac에만 저장되며 "설정 › 일반 › 발화자 기억"에서 관리하거나 삭제할 수 있습니다. 현재 기록에 남는 내 발언은 말하기 키를 누르고 말한 내용뿐이며, 회의에서 바로 말한 부분은 [로드맵](#로드맵)을 참고하세요.

회의 후 회의록을 추가로 생성하거나 메인 창에서 요약·결론·할 일을 클릭해 바로 고치고, 언어를 잘못 골랐다면 녹음으로 "다시 받아쓰기"를 할 수 있으며, Markdown, Word, SRT 자막으로 내보내거나, "파일 › 녹음 또는 동영상 가져오기…"로 로컬 오디오·비디오를 변환할 수 있습니다. Mac의 "회의록 복사하기"(⇧⌘C)는 Feishu, Notion, Word에 붙이면 제목·목록·피시본 다이어그램이 그대로 들어가고, 채팅창에는 Markdown으로 붙습니다. "설정 › 일반 › 폴더에 저장"을 켜면 회의마다 Markdown(앞부분에 에이전트용 frontmatter 포함)으로 Obsidian 보관함 등의 폴더에 자동 저장되고, 이름을 바꾸거나 다시 정리하면 파일도 함께 갱신됩니다.

Mac에서는 전체 복사와 Markdown, Word, SRT 내보내기에 현재 대화 기록의 표시 방식이 적용됩니다. 원문은 교정된 발언만, 번역문은 번역된 문장만 담으며 이중 언어는 둘 다 담습니다. 회의록도 함께 저장하려면 회의록 탭에서 Markdown이나 Word로 내보내세요. 듣는 중에 원문만 보기로 바꾸면 화면에 떠 있는 자막도 바로 바뀝니다. 컴퓨터와 마이크를 함께 듣다가 마이크에서만 음성을 감지한 경우에도 저장된 녹음을 회의 후에 재생하거나 다시 받아쓸 수 있습니다.

"공유…"를 누르면 회의록 링크(선택 시 이중 언어 전문 포함)를 만들 수 있으며, 유효 기간과 비밀번호 설정을 지원합니다. 업로드 전에는 키나 미공개 회사 정보 같은 민감한 내용을 자동으로 차단합니다.

<p align="center">
  <img src="docs/records.png" width="640" alt="구분된 화자 이름과 문장별 영중 이중 언어 기록이 표시된 회의 기록 창">
</p>

## 개인정보 보호 및 권한

**Apple silicon Mac**: 녹음과 음성 인식이 모두 기기에서 이루어져 소리가 컴퓨터 밖으로 나가지 않습니다. 전송되는 것은 변환된 텍스트(번역 및 회의록 작성용)뿐입니다. 예외: Ling 키를 설정해 동시통역을 쓸 때 내가 말한 몇 마디, "먼저 Ling 사용하기"를 눌렀을 때, 또는 "설정 › AI 서비스"에서 자체 서비스로 바꾼 경우에만 소리가 해당 서비스로 전송됩니다. API 키를 입력하지 않아도 실시간 자막, 번역, 회의 기록, 동시통역을 모두 무료로 쓸 수 있습니다. 실시간 회의록, 원스텝 음성 번역, 목소리 복제에는 본인의 Ling(Ant Group 대규모 모델 서비스) API 키가 필요합니다. 1시간 회의에 약 0.15~1위안이 들며, Ling에서 매달 주는 10위안 무료 크레딧으로 10~50시간 동안 쓸 수 있습니다.

**iPhone 및 iPad**: Apple silicon Mac과 마찬가지로 녹음과 음성 인식이 기기에서 이루어지며, 전송되는 것은 변환된 텍스트(번역 및 회의록 작성용)뿐입니다. 키 없이도 자막, 번역, 회의 기록을 쓸 수 있고, 실시간 회의록에는 Ling 키나 다른 AI 서비스가 필요합니다.

**Intel Mac, Windows, Linux, Android**: 음성 인식이 클라우드에서 이루어지므로 AI 서비스 키를 꼭 입력해야 하며, 소리는 구간별로 나누어 Ling의 Ming이나 선택한 OpenRouter, ZenMux 등의 서비스로 전송됩니다. 녹음과 회의 기록은 여전히 기기에만 저장됩니다.

Mac 버전은 필요한 기능을 쓸 때만 권한을 요청하며, 거부해도 다른 기능은 문제없이 작동합니다.

| 권한 | 용도 | 허용하지 않을 경우 |
|---|---|---|
| 시스템 오디오 녹음(화면 및 시스템 오디오 녹음) | 시스템 소리를 듣고 자막 생성, 화면은 녹화하지 않음 | 자막과 회의록 사용 불가 |
| 마이크 | 길게 눌러 말하기나 "키 없이 말하기"로 동시통역, "마이크 켜기"를 눌러 회의실 소리 듣기 | 말하기 번역 및 회의실 듣기 불가 |
| 입력 모니터링 | 오른쪽 `⌥` 키 입력 감지(가로채거나 다른 키를 기록하지 않음) | `⌃`/`⌘` 조합 키로 바꾸면 권한 불필요 |
| 관리자 암호 | 가상 마이크 BlackHole 2ch 설치(한 번만 물어봄) | 상대방이 동시통역을 들을 수 없음, 나머지는 정상 작동 |

- **투명한 네트워크 연결**: 번역(`translate.googleapis.com`), 설정한 AI 서비스(예: `api.ant-ling.com`), Apple 공증을 받은 BlackHole 드라이버 다운로드(SHA-256 대조), 하루 한 번 GitHub 업데이트 확인에만 인터넷에 연결합니다. 통계 수집이나 추적 코드, 자체 서버가 없습니다.
- **로컬 데이터 저장**: 기록과 녹음은 `~/Library/Application Support/LiveSubs`에 저장됩니다. 키와 목소리 샘플은 현재 시스템 계정만 읽을 수 있으며 Time Machine과 로그에 들어가지 않습니다.
- **화면 녹화 방지**: Mac에서 화면 공유, 화면 기록, 스크린샷에 회의록 창이 찍히지 않습니다. 시연 영상을 녹화하려면 "화면 공유 시 상대방에게 표시"를 수동으로 켜면 됩니다.

## 사용 모델

아래는 Apple silicon Mac 기준 구성입니다. 자체 서비스("기타(OpenAI 호환)")를 쓸 때는 "설정 › AI 서비스"에서 "음성과 텍스트를 내 서비스로만 전송"을 켜면 Google을 전혀 거치지 않습니다.

| 기능 | Ling 키 사용 시 | 키 없음 / 대체 작동 시 |
|---|---|---|
| 음성 인식, 언어 감지 | Apple `SpeechAnalyzer` / `SpeechTranscriber`(기기 내); macOS 14.4–15는 `SFSpeechRecognizer`(기기 내, 받아쓰기 켜야 함) | 왼쪽과 같음 |
| 끝난 문장 번역 | Ling `Ling-3.1-flash`("설정 › AI 서비스"에서 `Ling-3.0-flash`로 변경 가능) | Google 번역 → Apple `Translation`(기기 내, macOS 26 전용) |
| 말하는 중인 문장 번역 | Google 번역 | 원문만 표시, 말이 끝나면 전체 문장 번역으로 교체 |
| 실시간 회의록, 회의 후 전체본 | Ling `Ling-3.1-flash` | 사용 불가 |
| 키 유효성 확인 | Ling `Ling-3.0-tiny`(1토큰) | — |
| 동시통역: 듣고 번역하기 | Ming `Ming-3.0-audio-flash`(원스텝 처리) | Apple 기기 내 인식 + 위 번역 체인 |
| 동시통역: 음성 합성 및 목소리 복제 | Ming `Ming-3.0-tts-0.5B` | Mac 기본 음성(`AVSpeechSynthesizer`), 복제 불가 |
| 화자 구분 | WeSpeaker ResNet34-LM(앱에 포함, 기기 내 Core ML 실행) | 왼쪽과 같음 |

## Ling API 키 설정

1. [Ling 오픈 플랫폼](https://chat.ant-ling.com/platform/api)에 가입·로그인하여 토큰을 만들고 `sk-`로 시작하는 키를 복사합니다.
2. Cicada의 "설정 › AI 서비스"(또는 회의록 창 상단 입력란)를 열고 붙여넣어 저장하면 됩니다.

**Ling에 가입할 수 없나요?** "설정 › AI 서비스" 오른쪽 위(또는 초기 안내에서 "Ling을 사용할 수 없나요?" 클릭)에서 OpenRouter, ZenMux, OpenAI 또는 모든 OpenAI 호환 서비스(Ollama, vLLM, SGLang, Qwen3-ASR, Whisper 등 로컬·LAN 서비스 포함)로 바꿀 수 있습니다.

서비스를 바꿔도 실시간 회의록과 문장 번역은 그대로 쓸 수 있으며, OpenRouter와 ZenMux에서는 Gemini의 자연스러운 음성으로 동시통역도 쓸 수 있습니다. 원스텝 음성 번역과 목소리 복제는 Ling만 지원합니다. 자체 서비스를 쓸 때는 회의록과 화자 구분만 더 강한 모델로 바꾸거나 다른 서비스(별도 주소와 키 입력)에 연결할 수 있으며, 모델은 목록에서 검색하거나 목록에 없으면 직접 입력할 수 있습니다. Windows, Linux, Android에서 다른 서비스로 바꾸면 "상대방 듣기"도 새 서비스가 처리하며 자막이 Ling보다 1~2초 늦습니다. 연결되지 않을 때는 키, 모델, 프록시 중 어디에 문제가 있는지 설정에서 바로 알려 줍니다(프록시 설명은 [설정 페이지](https://cicada.indaloop.app/ko/start/#proxy) 참고).

## 시스템 요구 사항 및 설치

설치 파일은 모두 [Releases 페이지](https://github.com/wquguru/cicada/releases/latest)나 [웹사이트](https://cicada.indaloop.app/ko/)에 있으며, Releases의 `checksums.txt`로 SHA-256을 대조할 수 있습니다. 문의 사항은 X에서 개발자 [@wquguru](https://x.com/wquguru)에게 연락해 주세요.

### Mac

macOS 14.4 이상(Apple silicon 및 Intel 지원)이 필요합니다. Apple silicon의 경우 macOS 14.4–15에서는 먼저 시스템 설정 › 키보드에서 "받아쓰기"를 켜고 들을 언어를 추가해야 하며, macOS 26에서는 새 기기 내 모델을 바로 쓰므로 받아쓰기를 켤 필요가 없습니다. Intel 버전은 클라우드 Ming으로 인식하므로 Ling 키를 설정해야 합니다.

`Cicada-<버전>-macOS-AppleSilicon.dmg` 또는 `Cicada-<버전>-macOS-Intel.dmg`를 내려받아 응용 프로그램 폴더로 끌어다 놓으세요(`shasum -a 256 Cicada-*.dmg`로 검증 가능). Apple 서명과 공증을 받아 더블클릭하면 바로 열립니다. 초기 안내에 따라 권한을 켜고 샘플 회의를 들어보면 됩니다.

<p align="center">
  <img src="docs/onboarding.png" width="640" alt="2인 샘플 회의를 재생하며 실시간 이중 언어 자막을 보여주는 초기 안내 2단계">
</p>

### Windows

Windows 10 2004 이상(x64 또는 Snapdragon ARM64)이 필요합니다. 설치 파일을 내려받아 더블 클릭하면 관리자 권한 없이 바로 설치됩니다. SmartScreen이 막으면 추가 정보 › 실행을 누르세요. 동시통역을 쓸 때는 무료 VB-Cable 가상 마이크를 설치하도록 안내합니다.

### Linux

Ubuntu 22.04 또는 24.04 데스크톱 버전(x86_64 또는 arm64)이 필요합니다. `Cicada-<버전>-Linux.tar.gz`를 내려받아 터미널에서 `tar xzf Cicada-<버전>-Linux.tar.gz && cicada-linux/install.sh`를 실행하세요. 동시통역은 드라이버 설치 없이 "Cicada 마이크"를 자동으로 만듭니다. Linux 창은 화면 공유를 피할 수 없어 회의록 창에 "화면 공유 시 이 창이 보입니다"라고 표시됩니다. "설정 › 일반 › 회의 녹음 저장"을 켜려면 AAC 인코더를 제공하는 시스템 서드파티 미디어 형식(예: `ubuntu-restricted-extras`)을 먼저 설치해야 합니다. "설정 › 단어 목록 › 회의 중 잘못 들은 단어 고치기"를 켜면 문장마다 텍스트 요청을 한 번 더 보냅니다.

### Android

Android 10 이상이 필요합니다. `Cicada-<버전>-Android.apk`를 내려받아 설치하세요. Android 15부터는 플로팅 자막을 처음 켤 때 앱 정보에서 제한된 설정을 먼저 허용해야 합니다. 마찬가지로 기기 내 성문으로 화자를 구분하고 "듣는 중"일 때 잘못 들은 단어를 실시간으로 고칩니다. 위챗 통화나 회의 앱 소리는 시스템이 내부 녹음을 막으므로 스피커폰을 켜고 "대면"으로 바꾸면 됩니다.

### iPhone 및 iPad

iOS / iPadOS 26 이상이 필요합니다. 지금은 공개 베타입니다. App Store에서 TestFlight를 설치한 뒤 iPhone이나 iPad에서 [초대 링크](https://testflight.apple.com/join/6qzpqJQf)를 여세요. 음성은 기기에서 인식하며 "자동 감지"가 언어를 알아냅니다. 키 없이도 자막, 번역, 회의 기록을 쓸 수 있고, 실시간 회의록에는 Ling 키나 OpenRouter, ZenMux, 자체 서비스가 필요합니다.

마이크로 회의실 소리를 듣고, "대면 통역"은 번역을 스피커로 읽어 줍니다(핸즈프리도 지원). X Spaces나 동영상 등 다른 앱 소리를 들으려면 "소리 입력"에서 "휴대폰 소리"를 고르고 화면 방송을 시작하세요. 반향 제거를 쓰는 통화 앱은 무음으로 들어오며, Space에서 내가 한 말은 포함되지 않습니다. 다른 앱으로 말을 보낼 수는 없습니다. 녹음과 동영상은 "파일", 사진, 공유 메뉴에서 가져올 수 있습니다. 회의 기록은 Mac과 같은 형식이며 Markdown, Word, SRT로 내보내거나 공유 링크를 만들 수 있고, 사람의 목소리를 기억할 수도 있습니다. 듣는 동안 실시간 현황과 Dynamic Island에 표시되며, 동작 버튼, 제어 센터, Siri로 시작할 수 있습니다.

## 로드맵

우선순위 순이며, 원하는 항목이 있다면 Issue로 남겨 주세요. 자세한 내용은 [docs/ROADMAP.md](docs/ROADMAP.md)를 참고하세요.

- **Windows 정식 서명**: Windows 설치 파일에 정식 서명을 추가해 차단 팝업을 없애고(Mac 버전은 공증 완료) AI 키를 시스템 키체인에 보관.
- **다른 플랫폼의 성문 인식**: Mac은 이미 자주 회의하는 동료의 목소리를 기억해 다음 회의에서 자동으로 인식합니다. Windows, Linux, Android도 이어서 지원.
- **키 없이 쓰는 회의록**: 지원되는 Mac에서 Apple 기기 내 모델로 회의록 정리.
- **Android 앱 스토어 출시**: APK를 수동으로 설치할 필요 없음.
- **iPhone 및 iPad App Store 출시**: 지금은 TestFlight 공개 베타이며, 다음은 App Store 출시.

## 제거

Cicada를 종료하고 응용 프로그램 폴더에서 휴지통으로 끌어다 놓으면 됩니다. 회의 기록과 녹음은 `~/Library/Application Support/LiveSubs`에 있으며 필요 없으면 수동으로 지우세요. 설정을 지우려면 다음을 실행하세요.

```bash
defaults delete com.wquguru.cicada
```

## 개발

Mac 버전은 Xcode Command Line Tools(`xcode-select --install`)만 설치하면 되며 서드파티 의존성이 없습니다. macOS 27에서 `SwiftUIMacros` 누락 오류가 나면 전체 Xcode를 설치하고 `sudo xcode-select -s /Applications/Xcode.app`을 실행하세요. 다른 플랫폼 빌드는 [windows/README.md](windows/README.md), [linux/README.md](linux/README.md), [android/README.md](android/README.md)를 참고하세요.

```bash
scripts/build.sh            # 개발 버전 빌드 → build/Cicada.app (이름은 Cicada Dev, 정식 버전과 동시 실행 가능)
open build/Cicada.app
scripts/package.sh          # 정식 버전 DMG, zip 및 SHA-256 체크섬 패키징
```

코드 아키텍처는 [AGENTS.md](AGENTS.md)에 있으며, 웹사이트 소스는 `site/`(`scripts/site.py`로 생성)에 있고, 업데이트 내역은 [CHANGELOG.md](CHANGELOG.md) 또는 [웹사이트 변경 로그](https://cicada.indaloop.app/ko/changelog/)에서 볼 수 있습니다.

## 라이선스

이 프로젝트는 [Apache-2.0](LICENSE) 라이선스로 공개되어 있습니다. 가상 마이크 드라이버 BlackHole 2ch는 GPL 라이선스를 따르며 설치 패키지에 포함되지 않고 설치를 누를 때 공식 주소에서 내려받습니다. 포함된 성문 모델은 [WeSpeaker](https://github.com/wenet-e2e/wespeaker)가 VoxCeleb으로 학습한 ResNet34-LM(CC BY 4.0 라이선스)이며 `scripts/convert-voiceprint.py`로 Core ML로 변환했습니다.
