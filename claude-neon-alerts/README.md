# Claude Neon Alerts

> 이 폴더는 원래 `claude-neon-alerts` 저장소였고, 2026-12-13에 타타꾸 쇼츠 공장 저장소로 옮겼어요.

Claude Code가 일을 끝냈는지, 내 답이나 허락을 기다리는지 **놓치지 않게** 해 주는 알림입니다.
화면 **가운데**에 네온 팝업이 뜨고, 원하면 **텔레그램**으로 휴대폰에도 알려 줍니다.

Never miss when Claude Code is done or waiting for you: a neon popup in the **center of your screen**, plus optional **Telegram** messages to your phone. (English below.)

![작업 완료](docs/preview_done.png)
![답을 기다려요](docs/preview_ask.png)
![허락이 필요해요](docs/preview_permission.png)

## 이런 때 떠요

| 종류 | 색 | 언제 |
|---|---|---|
| ✅ 작업 완료 | 초록 → 민트 | Claude가 할 일을 끝냈을 때 |
| 💬 답을 기다려요 | 하늘 → 보라 | 마지막 말이 질문일 때, 선택지 질문, 계획 승인, "새 세션 열까요?", 입력 요청 |
| 🙋 허락이 필요해요 | 핑크 → 주황 | 명령 실행 허락(Allow)을 기다릴 때 |

- 팝업 내용: 폴더 이름 + Claude 마지막 말 요약(마크다운 기호는 지움)
- 닫기: 팝업 아무 데나 클릭, 또는 Enter / Esc
- Windows 전용 (기본 내장 PowerShell만 사용, 따로 설치할 것 없음)
- 한국어/영어 자동 (Windows 언어 기준, `config.env`에서 바꿀 수 있음)

## 설치 — 제일 쉬운 방법

Claude Code에 [PROMPT.md](PROMPT.md)의 글을 그대로 붙여 넣으세요. Claude가 받아서 설치하고, 팝업이 가운데에 뜨는지까지 확인해 줍니다.

## 설치 — 직접 하기

```powershell
git clone https://github.com/tatakuResourceCenter/tataku-shorts-factory
cd tataku-shorts-factory/claude-neon-alerts
powershell -ExecutionPolicy Bypass -File install.ps1
```

설치가 하는 일:
1. `%USERPROFILE%\.claude\neon-alerts\`에 스크립트와 `config.env`를 둡니다.
2. `settings.json`을 백업한 뒤 훅 3개(Stop, Notification, PreToolUse)를 넣습니다. 원래 있던 다른 훅은 그대로 둡니다. 다시 실행해도 중복되지 않습니다.
3. 스킬 `claude-neon-alerts`를 `%USERPROFILE%\.claude\skills\`에 넣습니다. 나중에 "알림 팝업이 안 떠"라고 하면 Claude가 이 스킬로 고칩니다.
4. 테스트 팝업을 띄웁니다.

열려 있던 Claude Code 세션은 새로 열어야 확실히 적용됩니다.

## 채팅에서도 알림 (선택)

Claude 데스크톱 앱 **채팅**(Code 탭이 아닌 대화)에서도 같은 팝업을 띄울 수 있습니다. 작은 로컬 도구 `chat-notify`를 연결하고, 채팅 프로젝트 지침에 "끝날 때 notify 도구를 불러"라고 적는 방식입니다. Python 3이 필요합니다.

```powershell
powershell -ExecutionPolicy Bypass -File install.ps1 -Chat
```
그다음 Claude 앱을 완전히 껐다 켜고, [PROMPT.md](PROMPT.md) ③의 지침을 프로젝트 지침에 붙여 넣으세요. (이 PC의 데스크톱 앱 채팅에서만 됩니다)

## 말만 한 답은 조용히

Claude가 도구를 쓰지 않고 말로만 답한 경우에는 "작업 완료" 팝업을 띄우지 않습니다(끝이 질문이면 띄움). 늘 띄우려면 `config.env`에 `SKIP_TALK_ONLY=off`.

## 텔레그램 (선택)

1. 텔레그램에서 **@BotFather** → `/newbot` → 받은 토큰을 `%USERPROFILE%\.claude\neon-alerts\config.env`의 `TELEGRAM_BOT_TOKEN=` 뒤에 **직접** 붙여 넣기 (토큰은 Claude 채팅에 붙여 넣지 마세요)
2. 만든 봇에게 아무 메시지나 하나 보내기
3. 채팅 ID 확인:
   ```powershell
   powershell -ExecutionPolicy Bypass -File "$env:USERPROFILE\.claude\neon-alerts\notify.ps1" -Event chatid
   ```
   나온 숫자를 `TELEGRAM_CHAT_ID=` 뒤에 넣기
4. 테스트:
   ```powershell
   powershell -ExecutionPolicy Bypass -File "$env:USERPROFILE\.claude\neon-alerts\notify.ps1" -Event test -Kind done
   ```

## 테스트 / 미리보기

```powershell
# 종류별 팝업 띄우기 (done | ask | permission)
powershell -ExecutionPolicy Bypass -File "$env:USERPROFILE\.claude\neon-alerts\notify.ps1" -Event test -Kind ask -NoTelegram
```

## 지우기

```powershell
powershell -ExecutionPolicy Bypass -File uninstall.ps1
```
훅만 빼고(설정 백업 후) 파일은 남겨 둡니다. 필요 없으면 `.claude\neon-alerts` 폴더를 직접 지우세요.

## 문제 해결

| 증상 | 원인 / 해결 |
|---|---|
| 작업 표시줄에만 생기고 창이 안 보임 | 투명 창으로 남은 것. 이 버전은 페이드 효과를 쓰지 않아 해결됨 |
| 팝업이 두 번 뜸 | 예전에 만든 다른 알림 훅이 같이 있음. `settings.json`에서 하나만 남기기 |
| 아무것도 안 뜸 | `settings.json`에 `neon-alerts\notify.ps1` 훅이 있는지, `neon-alerts\notify.log` 확인 |
| 텔레그램이 안 옴 | `notify.log`의 `telegram fail` 확인. 봇에게 먼저 메시지를 보냈는지, 채팅 ID가 맞는지 |

---

## English

**What:** Claude Code hooks that show a neon popup in the center of the screen when Claude
- ✅ **finishes** (green),
- 💬 **waits for your answer** (cyan) — last line is a question, AskUserQuestion, plan approval, new-session offer, input dialog,
- 🙋 **needs permission** (pink).

Optional Telegram message with the same text. Windows only, uses built-in Windows PowerShell 5.1. Language follows Windows (Korean/English), override with `LANG=` in `config.env`.

**Install:** paste the English prompt from [PROMPT.md](PROMPT.md) into Claude Code, or:

```powershell
git clone https://github.com/tatakuResourceCenter/tataku-shorts-factory
cd tataku-shorts-factory/claude-neon-alerts
powershell -ExecutionPolicy Bypass -File install.ps1
```

The installer copies files to `%USERPROFILE%\.claude\neon-alerts\`, backs up `settings.json`, adds three hooks (keeps your other hooks; safe to re-run), installs the `claude-neon-alerts` skill and shows a test popup.

**Chat alerts (Claude desktop app chat):** `install.ps1 -Chat` (needs Python 3) adds a tiny local MCP server `chat-notify` to `claude_desktop_config.json`. Restart the app and paste the instructions from PROMPT.md ③ into your chat project.

**Talk-only turns:** no "Done" popup when Claude used no work tools (a question at the end still alerts). `SKIP_TALK_ONLY=off` to change.

**Telegram:** create a bot with @BotFather, paste the token into `config.env` yourself (never into a chat), message the bot once, run `notify.ps1 -Event chatid`, put the id in `TELEGRAM_CHAT_ID`.

**Uninstall:** `powershell -ExecutionPolicy Bypass -File uninstall.ps1`

## License

MIT
