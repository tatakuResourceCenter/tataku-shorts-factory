#!/usr/bin/env python3
"""AI 팀 만들기: team.json → 팀 폴더 구조 생성. 사용: python scaffold.py team.json <만들 폴더>
이미 있는 파일은 덮어쓰지 않고 건너뛴다(목록 출력)."""
import json, os, re, sys, datetime
try: sys.stdout.reconfigure(errors="replace")
except Exception: pass

HERE = os.path.dirname(os.path.abspath(__file__))
TPL = os.path.join(HERE, "..", "templates")

APPROVAL = {
 "publish":  ("게시·업로드·배포·공개 전환 (블로그·SNS·유튜브·웹사이트, git push)",
              ["mcp__*publish*", "mcp__*upload*", "mcp__*deploy*", "Bash(git push *)", "Bash(gh *)", "PowerShell(git push *)"]),
 "send":     ("메일·메시지·댓글 보내기, 공유 링크 보내기",
              ["mcp__*send*", "mcp__*reply*", "mcp__*forward*", "mcp__*share*"]),
 "generate": ("크레딧·사용량을 쓰는 생성 (이미지·영상·음성·음악), 업스케일·배경 제거",
              ["mcp__*generate*", "mcp__*text_to_*", "mcp__*image_to_*", "mcp__*to_video*", "mcp__*speech*",
               "mcp__*upscale*", "mcp__*remove_background*", "mcp__*edit_image*", "mcp__*create_video*", "mcp__*create_design*"]),
 "payment":  ("결제·구독·충전·환불",
              ["mcp__*checkout*", "mcp__*payment*", "mcp__*purchase*", "mcp__*refund*", "mcp__*charge*"]),
 "delete":   ("파일·글·데이터 삭제 (지우지 말고 _to_delete/로 옮기기)",
              ["mcp__*delete*", "mcp__*trash*", "Bash(rm *)", "PowerShell(Remove-Item *)"]),
}
NETWORK = ["Bash(curl *)", "Bash(wget *)", "PowerShell(Invoke-WebRequest *)", "PowerShell(Invoke-RestMethod *)"]
SLUG = re.compile(r"^[a-z][a-z0-9-]{1,30}$")

def tpl(name):
    with open(os.path.join(TPL, name), encoding="utf-8") as f:
        return f.read()

def fill(text, d):
    def rep(m):
        k = m.group(1)
        if k not in d:
            raise KeyError(f"템플릿 칸 '{k}'에 넣을 값이 없습니다")
        return str(d[k])
    return re.sub(r"\{\{(\w+)\}\}", rep, text)

def bullets(v, empty="- (미정)"):
    if isinstance(v, list):
        return "\n".join(f"- {x}" for x in v) if v else empty
    return v if v else empty.replace("- ", "")

def main():
    if len(sys.argv) != 3:
        print(__doc__); sys.exit(1)
    cfg = json.load(open(sys.argv[1], encoding="utf-8"))
    root = os.path.abspath(sys.argv[2])
    today = datetime.date.today().isoformat()
    run_skill = cfg.get("run_skill", "run-team")
    errors = []
    if not SLUG.match(run_skill):
        errors.append(f"run_skill '{run_skill}'은 영어 소문자·숫자·- 만 (예: make-posts)")
    teams = cfg.get("teams", [])
    if not teams:
        errors.append("teams가 비어 있습니다")
    slugs = [t.get("slug", "") for t in teams]
    for s in slugs:
        if not SLUG.match(s):
            errors.append(f"팀 slug '{s}'는 영어 소문자·숫자·- 만 (예: blog)")
    if len(set(slugs)) != len(slugs):
        errors.append("팀 slug가 겹칩니다")
    appr = cfg.get("approvals", ["publish", "send", "generate", "payment", "delete"])
    for a in appr:
        if a not in APPROVAL:
            errors.append(f"approvals '{a}'는 {list(APPROVAL)} 중 하나")
    if errors:
        print("설정 오류:"); [print(" -", e) for e in errors]; sys.exit(2)

    written, skipped = [], []
    def write(rel, content):
        p = os.path.join(root, rel)
        if os.path.exists(p):
            skipped.append(rel); return
        os.makedirs(os.path.dirname(p), exist_ok=True)
        with open(p, "w", encoding="utf-8", newline="\n") as f:
            f.write(content)
        written.append(rel)

    phrase = cfg.get("run_phrase", "일 시작하자")
    base = dict(office_name=cfg.get("office_name", "AI 본부"), goal=cfg.get("goal", "(미정)"),
                audience=cfg.get("audience", "(미정)"), run_phrase=phrase, run_skill=run_skill, today=today)
    team_rows, route_rows, variants = [], [], []
    for t in teams:
        s = t["slug"]; folder = t.get("folder", t["name"])
        team_rows.append(f"| {t['name']} | `{folder}/` | {t.get('output_kind','(미정)')} | {s}-researcher → {s}-maker → {s}-reviewer |")
        kw = ", ".join(t.get("keywords", [t["name"]]))
        route_rows.append(f"| {kw} | {t['name']} | {s}-researcher / {s}-maker / {s}-reviewer | `{folder}/` |")
        variants.append(f"\"{t['name']} {phrase}\"")
        d = dict(base, slug=s, folder=folder, team_name=t["name"], team_goal=t.get("goal", base["goal"]),
                 output_kind=t.get("output_kind", "(미정)"), length_rule=t.get("length_rule", "(미정 — 숫자로 정하기)"),
                 format_rules=t.get("format_rules", "(미정)"), tone=bullets(t.get("tone")),
                 research_focus=bullets(t.get("research_focus")), review_focus=bullets(t.get("review_focus")),
                 good_example=t.get("good_example", "(미정)"), bad_example=t.get("bad_example", "(미정)"),
                 past_list=bullets(t.get("past_list"), "- (아직 없음)"))
        write(f"{folder}/팀소개서.md", fill(tpl("팀소개서.md.tmpl"), d))
        write(f"{folder}/CLAUDE.md", f"# {t['name']} 폴더\n이 폴더에서 일할 때는 아래 팀소개서가 기준이다.\n\n@팀소개서.md\n\n- 공통 규칙은 상위 `CLAUDE.md`와 `본부/금지표현.md`.\n- 결과물은 `작업/<날짜>_<제목>/` 안에만 만든다.\n")
        for role, name in (("researcher", "agent_researcher.md.tmpl"), ("maker", "agent_maker.md.tmpl"), ("reviewer", "agent_reviewer.md.tmpl")):
            write(f".claude/agents/{s}-{role}.md", fill(tpl(name), d))

    ask = []
    for a in appr: ask += APPROVAL[a][1]
    ask += NETWORK
    extra = cfg.get("banned_extra", [])
    d = dict(base, team_rows="\n".join(team_rows), route_rows="\n".join(route_rows),
             phrase_variants=(", " + ", ".join(variants)) if variants else "",
             approval_list="\n".join(f"{i+1}. {APPROVAL[a][0]}" for i, a in enumerate(appr)),
             ask_rules=json.dumps(ask, ensure_ascii=False, indent=6).replace("\n]", "\n    ]"),
             banned_extra="\n".join(f"{10+i}. {x}" for i, x in enumerate(extra)))
    write("CLAUDE.md", fill(tpl("CLAUDE.md.tmpl"), d))
    write(f".claude/skills/{run_skill}/SKILL.md", fill(tpl("run_skill.md.tmpl"), d))
    write(".claude/settings.json", fill(tpl("settings.json.tmpl"), d))
    write("본부/금지표현.md", fill(tpl("금지표현.md.tmpl"), d))
    write("본부/최종검수_체크리스트.md", fill(tpl("최종검수_체크리스트.md.tmpl"), d))
    write("본부/사용법.md", fill(tpl("사용법.md.tmpl"), d))

    print(f"만든 파일 {len(written)}개:"); [print("  +", w) for w in written]
    if skipped:
        print(f"이미 있어서 건너뛴 파일 {len(skipped)}개 (덮어쓰지 않음):"); [print("  =", s) for s in skipped]
    print("다음: python scripts/check_team.py", root)

if __name__ == "__main__":
    main()
