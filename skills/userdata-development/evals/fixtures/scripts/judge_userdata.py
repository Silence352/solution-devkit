#!/usr/bin/env python3
"""Script judge for userdata-development eval cases.

Runs from the case workspace root. Exit 0 = PASS, 1 = FAIL.

Stages:
  1. deliverables found (from expect / project.yaml)
  2. bash -n + check_userdata.py hard gates per .sh deliverable
  3. per-case must_contain / must_not_contain contract (fixtures check-config.json)

Locates the skill root the same way judge_tf.py does (env override, cwd
ancestors, <skill>-workspace sibling, filesystem search).
"""
import glob, json, os, re, subprocess, sys
from pathlib import Path

SKILL_ROOT = None
_CFG = None


def find_skill_root():
    env = os.environ.get("JUDGE_SKILL_ROOT")
    if env and (Path(env) / "scripts" / "check_userdata.py").exists():
        return Path(env)
    for d in [Path.cwd(), *Path.cwd().parents]:
        if (d / "scripts" / "check_userdata.py").exists() and (d / "SKILL.md").exists():
            return d
        if d.name.endswith("-workspace"):
            cand = d.parent / d.name[: -len("-workspace")]
            if (cand / "scripts" / "check_userdata.py").exists() and (cand / "SKILL.md").exists():
                return cand
    base = Path("/root/workspace/huawei-cloud-solution-devkit/skills")
    if base.exists():
        for cand in sorted(base.iterdir()):
            if ((cand / "scripts" / "check_userdata.py").exists()
                    and (cand / "SKILL.md").exists()):
                return cand
    return None


def root():
    global SKILL_ROOT
    if SKILL_ROOT is None:
        SKILL_ROOT = find_skill_root()
    if SKILL_ROOT is None:
        print("FAIL judge 无法定位 skill root")
        sys.exit(1)
    return SKILL_ROOT


def find_config(all_text):
    """Pick the case config whose deliverables all exist and whose
    must_contain patterns best match the workspace content (cases can
    share identical deliverable names, so content disambiguates)."""
    env = os.environ.get("JUDGE_CHECK_CONFIG")
    if env and Path(env).exists():
        return json.loads(Path(env).read_text(encoding="utf-8"))
    r = root()
    projects = [p for p in (r / "evals" / "fixtures" / "projects").iterdir() if p.is_dir()]
    best = None  # (hits, names_len, path)
    for p in projects:
        pj = p / "input" / "project.yaml"
        if not pj.exists():
            continue
        names = re.findall(r"-\s*(\S+)", pj.read_text(encoding="utf-8").split("deliverables:")[-1])
        if not names or not all(Path(n).exists() for n in names):
            continue
        cfg = json.loads((p / "check-config.json").read_text(encoding="utf-8"))
        hits = sum(1 for pat in cfg.get("must_contain", []) if pat in all_text)
        anti = sum(1 for pat in cfg.get("must_not_contain", []) if pat in all_text)
        score = (hits - anti, len(names))
        if best is None or score > best[0]:
            best = (score, p)
    if best is None:
        return None
    return json.loads((best[1] / "check-config.json").read_text(encoding="utf-8"))


def main():
    problems, notes = [], []
    r = root()
    sh_files = sorted(glob.glob("**/*.sh", recursive=True))
    if not sh_files:
        problems.append("未找到任何 .sh 交付脚本")

    for f in sh_files:
        p = subprocess.run([sys.executable, str(r / "scripts" / "check_userdata.py"), f],
                           capture_output=True, text=True)
        for line in p.stdout.splitlines():
            t = line.strip()
            if "FAIL" in t:
                problems.append(f"check_userdata [{f}]: {t.split('FAIL', 1)[1].strip()}")
            elif "WARN" in t:
                notes.append(f"check_userdata [{f}]: {t.split('WARN', 1)[1].strip()}")
        if p.returncode != 0 and not any("FAIL" in l for l in p.stdout.splitlines()):
            problems.append(f"check_userdata [{f}] exit={p.returncode}: {p.stderr.strip()[:200]}")

    all_text = ""
    for f in glob.glob("**/*", recursive=True):
        if os.path.isfile(f) and not f.endswith((".jsonl", ".md")):
            try:
                all_text += Path(f).read_text(encoding="utf-8", errors="ignore")
            except Exception:
                pass
    cfg = find_config(all_text)
    if cfg is None:
        problems.append("judge 无法定位 case 的 check-config(判分合同缺失)")
    else:
        for pat in cfg.get("must_contain", []):
            if pat not in all_text:
                problems.append(f"must_contain 未命中: {pat!r}")
        for pat in cfg.get("must_not_contain", []):
            if pat in all_text:
                problems.append(f"must_not_contain 命中(禁止出现): {pat!r}")
        notes.append(f"合同: must_contain {len(cfg.get('must_contain', []))} 项 / must_not_contain {len(cfg.get('must_not_contain', []))} 项")

    print("== judge_userdata report ==")
    for n in notes:
        print(f"NOTE {n}")
    if problems:
        for p in problems:
            print(f"FAIL {p}")
        print(f"VERDICT: FAIL ({len(problems)} problem(s))")
        sys.exit(1)
    print("VERDICT: PASS")


if __name__ == "__main__":
    main()
