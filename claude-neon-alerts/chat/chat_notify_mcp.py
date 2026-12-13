# Claude Neon Alerts - chat tool (local MCP server for the Claude desktop app, standard library only)
# When the chat calls the "notify" tool -> <ClaudeDir>\neon-alerts\notify.ps1 -Event send
#   -> the same neon popup (+ optional Telegram) as the Claude Code alerts.
# No secrets in this file. The Telegram token stays in neon-alerts\config.env.
import base64, json, os, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
NOTIFY = os.path.join(HERE, "notify.ps1")
if not os.path.exists(NOTIFY):
    NOTIFY = os.path.join(os.path.expanduser("~"), ".claude", "neon-alerts", "notify.ps1")
KINDS = ["done", "ask", "permission", "notice"]

TOOL = {
    "name": "notify",
    "description": (
        "Show a neon alert popup in the center of the user's PC screen (and Telegram if set up). "
        "Call it once at the end of an answer: kind=done when you finished a task, kind=ask when you need the user's answer or choice. "
        "message = one or two short sentences in the user's language (what you finished / what you are asking)."
    ),
    "inputSchema": {
        "type": "object",
        "properties": {
            "kind": {"type": "string", "enum": KINDS, "description": "done | ask | permission | notice"},
            "message": {"type": "string", "description": "1-2 sentences"},
            "title": {"type": "string", "description": "optional title (default: name of the kind)"},
        },
        "required": ["kind", "message"],
    },
}

def b64(s):
    return base64.b64encode((s or "").encode("utf-8")).decode("ascii")

def fire(kind, title, message):
    if kind not in KINDS: kind = "done"
    args = ["powershell.exe", "-NoProfile", "-ExecutionPolicy", "Bypass", "-WindowStyle", "Hidden",
            "-File", NOTIFY, "-Event", "send", "-Kind", kind,
            "-Title", b64(title), "-Msg", b64(message), "-Folder", b64("")]
    flags = 0x08000000 if os.name == "nt" else 0  # CREATE_NO_WINDOW
    subprocess.Popen(args, creationflags=flags, stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

def reply(id_, result=None, error=None):
    msg = {"jsonrpc": "2.0", "id": id_}
    if error: msg["error"] = error
    else: msg["result"] = result
    sys.stdout.write(json.dumps(msg, ensure_ascii=False) + "\n"); sys.stdout.flush()

def main():
    sys.stdin.reconfigure(encoding="utf-8"); sys.stdout.reconfigure(encoding="utf-8")
    for line in sys.stdin:
        line = line.strip()
        if not line: continue
        try: req = json.loads(line)
        except Exception: continue
        m, id_ = req.get("method"), req.get("id")
        if id_ is None: continue  # notifications/* need no answer
        if m == "initialize":
            ver = (req.get("params") or {}).get("protocolVersion", "2024-11-05")
            reply(id_, {"protocolVersion": ver, "capabilities": {"tools": {}},
                        "serverInfo": {"name": "chat-notify", "version": "1.1"}})
        elif m == "tools/list":
            reply(id_, {"tools": [TOOL]})
        elif m == "tools/call":
            p = req.get("params") or {}; a = p.get("arguments") or {}
            if p.get("name") != "notify":
                reply(id_, error={"code": -32602, "message": "unknown tool"}); continue
            try:
                fire(a.get("kind", "done"), a.get("title", ""), a.get("message", ""))
                reply(id_, {"content": [{"type": "text", "text": "alert sent"}]})
            except Exception as e:
                reply(id_, {"content": [{"type": "text", "text": f"alert failed: {e}"}], "isError": True})
        elif m == "ping":
            reply(id_, {})
        else:
            reply(id_, error={"code": -32601, "message": "method not found"})

if __name__ == "__main__":
    main()
