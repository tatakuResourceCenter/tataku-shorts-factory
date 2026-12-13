# 복사해서 붙여 넣는 프롬프트 / Copy-paste prompts

필요한 것만 골라 그대로 붙여 넣으세요. Pick what you need and paste it as is.

| 어디서 쓰나 | 붙여 넣을 곳 | 프롬프트 |
|---|---|---|
| Claude Code (데스크톱 앱 Code 탭 / 터미널) | Claude Code 입력창 | ① 설치 |
| Claude 데스크톱 앱 **채팅** | ① 설치 후 Claude Code 입력창 → 다음 프로젝트 지침 | ② 채팅 알림 켜기 + ③ 지침 |
| 팝업이 안 뜰 때 | Claude Code 입력창 | ④ 문제 해결 |

## ① 설치 (Claude Code)

```
https://github.com/tatakuResourceCenter/tataku-shorts-factory/tree/main/claude-neon-alerts (저장소 https://github.com/tatakuResourceCenter/tataku-shorts-factory 안의 claude-neon-alerts 폴더)를 설치해 줘.
1) 저장소를 임시 폴더에 받고, claude-neon-alerts 폴더의 install.ps1 내용을 먼저 읽어서 무엇을 바꾸는지 한 줄로 알려 줘.
2) install.ps1을 실행해 줘. 설치되면 claude-neon-alerts 스킬도 같이 들어와.
3) 테스트 팝업이 화면 가운데에 실제로 보이는지 확인해 줘. 화면을 볼 수 없으면 나한테 물어봐.
4) 텔레그램 알림은 설정 방법만 알려 줘. 봇 토큰은 내가 config.env에 직접 넣을게.
```

## ② 채팅 알림 켜기 (Claude 데스크톱 앱 채팅에서도 팝업)

```
claude-neon-alerts 스킬대로 채팅 알림도 켜 줘.
받아 둔 저장소의 claude-neon-alerts 폴더에서 install.ps1 -Chat 을 실행하고, 어느 설정 파일에 무엇을 넣었는지 알려 줘.
Python이 없으면 설치 방법만 알려 줘. 끝나면 Claude 앱을 완전히 껐다 켜라고 말해 줘.
```

## ③ 채팅 프로젝트 지침 (채팅 → 프로젝트 → 지침에 붙여 넣기)

```
[알림] 답변을 끝낼 때마다 마지막에 chat-notify의 notify 도구를 한 번 부른다.
- 작업을 끝냈으면 kind="done", 내 답이나 선택이 필요하면 kind="ask".
- message는 한국어 한두 문장: 무엇을 끝냈는지 / 무엇을 물어보는지.
- 짧은 잡담 답에는 부르지 않는다.
```

## ④ 문제 해결

```
Claude Neon Alerts 팝업이 안 보여(또는 두 번 떠). claude-neon-alerts 스킬의 문제 해결 순서대로 확인하고 고쳐 줘.
```

---

## English

### ① Install (Claude Code)

```
Install https://github.com/tatakuResourceCenter/tataku-shorts-factory/tree/main/claude-neon-alerts for me (the claude-neon-alerts folder inside https://github.com/tatakuResourceCenter/tataku-shorts-factory).
1) Download the repo to a temp folder, read claude-neon-alerts/install.ps1 first and tell me in one line what it changes.
2) Run install.ps1. It also installs the claude-neon-alerts skill.
3) Check that the test popup really appears in the center of my screen. If you can't see the screen, ask me.
4) For Telegram alerts, only tell me how to set it up. I'll put the bot token into config.env myself.
```

### ② Turn on alerts for the Claude desktop app chat

```
Following the claude-neon-alerts skill, turn on chat alerts too.
Run install.ps1 -Chat from the downloaded repo and tell me which config file you changed and what you added.
If Python is missing, only tell me how to install it. When done, tell me to fully quit and reopen the Claude app.
```

### ③ Chat project instructions (Chat → Project → Instructions)

```
[Alerts] At the end of every answer, call the notify tool of chat-notify once.
- kind="done" when you finished a task, kind="ask" when you need my answer or choice.
- message: one or two sentences: what you finished / what you are asking.
- Skip it for short small-talk replies.
```

### ④ Something is off

```
Claude Neon Alerts popup does not show (or shows twice). Check and fix it following the troubleshooting steps of the claude-neon-alerts skill.
```
