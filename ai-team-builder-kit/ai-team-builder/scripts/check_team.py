#!/usr/bin/env python3
"""AI 팀 폴더 검사. 사용: python check_team.py <팀 폴더>  → 마지막 줄 ALL OK / FAIL"""
import os, re, sys, json, glob
try: sys.stdout.reconfigure(errors="replace")
except Exception: pass

def fm(path):
    s = open(path, encoding="utf-8").read()
    m = re.match(r"^---\r?\n(.*?)\r?\n---\r?\n", s, re.S)
    if not m: return None, s
    d = {}
    for line in m.group(1).splitlines():
        if ":" in line:
            k, v = line.split(":", 1); d[k.strip()] = v.strip().strip('"')
    return d, s

def main():
    root = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else ".")
    bad = []
    A = os.path.join(root, ".claude", "agents")
    names = {}
    for p in sorted(glob.glob(os.path.join(A, "*.md"))):
        f = os.path.basename(p)[:-3]; d, s = fm(p)
        if not d: bad.append(f"{f}: 머리말(---) 없음"); continue
        tools = [t.strip() for t in d.get("tools", "").split(",") if t.strip()]
        if d.get("name") != f: bad.append(f"{f}: name({d.get('name')})이 파일 이름과 다름")
        if not d.get("description"): bad.append(f"{f}: description 없음")
        if f.endswith("-reviewer") and {"Write", "Edit", "NotebookEdit", "Bash", "PowerShell"} & set(tools):
            bad.append(f"{f}: 검수자에게 쓰기 도구가 있음 {tools}")
        if f.endswith("-researcher") and "WebSearch" not in tools: bad.append(f"{f}: 리서처에 WebSearch 없음")
        if f.endswith("-maker") and not {"Write", "Edit"} <= set(tools): bad.append(f"{f}: 제작자에 Write/Edit 없음")
        for ref in re.findall(r"`([^`]+?/팀소개서\.md)`", s):
            if not os.path.exists(os.path.join(root, ref)): bad.append(f"{f}: 없는 파일 참조 {ref}")
        if "{{" in s: bad.append(f"{f}: 채우지 않은 칸 {{{{...}}}} 남음")
        names[f] = tools
    print(f"팀원 {len(names)}명")
    skills = glob.glob(os.path.join(root, ".claude", "skills", "*", "SKILL.md"))
    if not skills: bad.append("실행 스킬(.claude/skills/*/SKILL.md) 없음")
    for p in skills:
        d, s = fm(p)
        if not d or not d.get("description"): bad.append(f"{p}: description 없음")
        elif len(d.get("description", "")) > 1536: bad.append(f"{p}: description이 1536자 넘음")
        refs = set(re.findall(r"\b([a-z0-9-]+-(?:researcher|maker|reviewer))\b", s))
        if refs - set(names): bad.append(f"스킬이 없는 팀원을 부름: {sorted(refs - set(names))}")
        if set(names) - refs: bad.append(f"스킬에 안 나오는 팀원: {sorted(set(names) - refs)}")
        if "{{" in s: bad.append("스킬에 채우지 않은 칸 남음")
    cm = os.path.join(root, "CLAUDE.md")
    if not os.path.exists(cm): bad.append("CLAUDE.md 없음")
    else:
        lines = open(cm, encoding="utf-8").read().splitlines()
        if len(lines) > 200: bad.append(f"CLAUDE.md {len(lines)}줄 (200줄 이하 권장)")
        if "{{" in "\n".join(lines): bad.append("CLAUDE.md에 채우지 않은 칸 남음")
    st = os.path.join(root, ".claude", "settings.json")
    try:
        j = json.load(open(st, encoding="utf-8"))
        if not j.get("permissions", {}).get("ask"): bad.append("settings.json에 ask 규칙 없음")
    except Exception as e:
        bad.append(f"settings.json 읽기 실패: {e}")
    for rel in ["본부/금지표현.md", "본부/최종검수_체크리스트.md"]:
        if not os.path.exists(os.path.join(root, rel)): bad.append(f"{rel} 없음")
    for b in bad: print(" X", b)
    print("ALL OK" if not bad else f"FAIL ({len(bad)}개)")
    sys.exit(0 if not bad else 1)

if __name__ == "__main__":
    main()
