---
name: claude-neon-alerts
description: Install, test, configure or fix "Claude Neon Alerts" on Windows - a neon popup in the center of the screen (plus optional Telegram message) when Claude Code finishes, asks a question, or waits for permission, and also for the Claude desktop app chat through a small local tool (chat-notify). Use when the user says they miss when Claude is done, wants a popup/alert/notification when Claude finishes or needs approval, wants the same alert in the Claude chat, wants Telegram alerts from Claude, or says the alert popup does not show.
---

# Claude Neon Alerts

Repo: https://github.com/tatakuResourceCenter/tataku-shorts-factory/tree/main/claude-neon-alerts
Windows only (Windows PowerShell 5.1, built in). No Python or extra installs.

## What the user gets

| Kind | Color | When |
|---|---|---|
| Done | green → mint | Claude finished its turn |
| Waiting for you | cyan → purple | the last line is a question, AskUserQuestion, plan approval, "open a new session?" offer, input dialog |
| Permission needed | pink → orange | a tool is waiting for Allow/Deny |

The same alert can go to Telegram (optional). Click the popup, or press Enter/Esc, to close it.

A "Done" popup is skipped when Claude only talked in that turn (used no work tool besides the plan list, ToolSearch or the notify tool), so a quick chat answer does not pop up. A last line ending in "?" still alerts. Turn this off with `SKIP_TALK_ONLY=off` in `config.env`.

## Install

1. Check it is Windows. If not, say this version is Windows only.
2. Get the repo (clone or download ZIP) into a temporary folder. Read `install.ps1` before running it and tell the user in one line what it changes: it copies files to `%USERPROFILE%\.claude\neon-alerts\`, backs up `settings.json`, adds 3 hooks (Stop, Notification, PreToolUse), copies this skill.
3. Run: `powershell -ExecutionPolicy Bypass -File install.ps1`
4. **Look at the screen** to confirm the test popup is in the center (take a screenshot if you can). Do not report success from logs or window coordinates alone. If you cannot see the screen, ask the user whether the popup appeared.
5. Tell the user: new Claude Code sessions use the alerts. Restart open sessions to be sure.

## Chat alerts (Claude desktop app chat, optional)

Hooks only run in Claude Code. For the chat in the Claude desktop app, a tiny local MCP server (`chat\chat_notify_mcp.py`, Python 3 standard library only) gives the chat a `notify` tool that calls the same popup.

1. Check Python 3 exists (`python --version`; the Microsoft Store stub in `WindowsApps` does not count). If missing, tell the user to install it from python.org and stop.
2. Run `powershell -ExecutionPolicy Bypass -File install.ps1 -Chat` from the repo. It copies the server next to `notify.ps1`, backs up `claude_desktop_config.json` and adds `mcpServers."chat-notify"`. If it picked the wrong config file, rerun with `-DesktopConfig <path>`. Tell the user which file changed.
3. The user fully quits the Claude desktop app (tray icon → Quit) and opens it again. `chat-notify` should appear in the chat's tool list.
4. Give the user the project-instruction text from `PROMPT.md` ③ to paste into their chat project's instructions. The chat only calls the tool when told to, and may sometimes forget.
5. The first calls may show "Allow tool?"; the user chooses "Always allow".
6. Limit: works only for chats in the Claude desktop app on this PC, not in a browser or on a phone.

To test without the chat: `powershell -ExecutionPolicy Bypass -File "%USERPROFILE%\.claude\neon-alerts\notify.ps1" -Event send -Kind done -Msg <base64 text>`.

## Telegram (optional)

Never ask for, read, print or type the bot token. The user puts it in the file themselves.

1. User creates a bot with @BotFather (`/newbot`) and pastes the token into `%USERPROFILE%\.claude\neon-alerts\config.env` → `TELEGRAM_BOT_TOKEN=`.
2. User sends any message to the bot.
3. Run `powershell -ExecutionPolicy Bypass -File "%USERPROFILE%\.claude\neon-alerts\notify.ps1" -Event chatid` and have the user put the number in `TELEGRAM_CHAT_ID=`.
4. Test: `... notify.ps1 -Event test -Kind done`, then ask the user if the phone got it.

## Other settings (`config.env`)

- `LANG=auto|ko|en`: popup language (auto follows Windows)
- `SOUND=on|off`
- `SKIP_TALK_ONLY=on|off`: skip the "Done" popup for talk-only turns (default on)

## Troubleshooting

- **Taskbar shows an item but no window**: the window is transparent. Never fade in with `Opacity = 0` plus a timer; the timer may not tick in a hidden-launched process. Show at full opacity and bring it to front (`ShowWindow`, `TopMost` toggle, `SetForegroundWindow`).
- **Title or text missing**: PowerShell variable names ignore case. `$t` overwrites a `$T` parameter, `$f` overwrites `$F`. Keep local names distinct.
- **Broken Korean or other non-English text**: Windows PowerShell 5.1 needs the `.ps1` saved as UTF-8 **with BOM** (`install.ps1` does this).
- **No alerts at all**: check `settings.json` has hooks whose command contains `neon-alerts\notify.ps1`. Read `%USERPROFILE%\.claude\neon-alerts\notify.log`.
- **Telegram not arriving**: the log shows `telegram fail: ...`. Usually a wrong chat id, or the user never messaged the bot.
- **A "Done" alert is missing after a short answer**: that is the talk-only skip (`notify.log` shows `stop skip: talk only`). Set `SKIP_TALK_ONLY=off` to always alert.
- **Chat alert never comes**: check `chat-notify` is in `claude_desktop_config.json` with a real Python path, the app was fully restarted, the project instructions tell the chat to call `notify`, and `notify.log` shows `popup(...)`.
- **Two popups for one event**: another alert hook (an older custom one) is also installed. Show the user both entries and ask which to keep.

## Uninstall

`powershell -ExecutionPolicy Bypass -File uninstall.ps1` removes only these hooks (backs up `settings.json` first). For the chat tool, remove the `chat-notify` entry from `claude_desktop_config.json` (back it up first). Files in `.claude\neon-alerts\` stay. The user can delete that folder.
