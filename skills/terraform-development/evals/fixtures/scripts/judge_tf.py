#!/usr/bin/env python3
"""Script judge for terraform-development eval cases.

Runs from the case workspace root. Exit 0 = PASS, 1 = FAIL.

Grading stages:
  1. deliverables found (formal .tf + -test.tf)
  2. check_template hard gates: --formal / --test / --pair
  3. ground-truth comparison: resource type coverage + counts

skill-up copies this script to /tmp before running it, so the skill root
is resolved at runtime: env override, cwd ancestors, the
<skill>-workspace sibling convention, then a filesystem search.
"""
import glob, json, os, re, sys, collections
from pathlib import Path

TOLERANCE = {"huaweicloud_networking_secgroup_rule": 2}  # count may differ by design

SKILL_ROOT = None
_CHK = None


def find_skill_root():
    env = os.environ.get("JUDGE_SKILL_ROOT")
    if env and (Path(env) / "scripts" / "check_template.py").exists():
        return Path(env)
    for d in [Path.cwd(), *Path.cwd().parents]:
        if (d / "scripts" / "check_template.py").exists() and (d / "SKILL.md").exists():
            return d
        if d.name.endswith("-workspace"):
            cand = d.parent / d.name[: -len("-workspace")]
            if (cand / "scripts" / "check_template.py").exists() and (cand / "SKILL.md").exists():
                return cand
    base = Path("/root/workspace/huawei-cloud-solution-devkit/skills")
    if base.exists():
        for cand in sorted(base.iterdir()):
            if ((cand / "scripts" / "check_template.py").exists()
                    and (cand / "SKILL.md").exists()
                    and (cand / "evals" / "fixtures" / "scripts" / "judge_tf.py").exists()):
                return cand
    return None


def chk():
    """Lazy import of check_template after the skill root is on sys.path."""
    global SKILL_ROOT, _CHK
    if _CHK is None:
        if SKILL_ROOT is None:
            SKILL_ROOT = find_skill_root()
        if SKILL_ROOT is None:
            print("FAIL judge 无法定位 skill root")
            sys.exit(1)
        sys.path.insert(0, str(SKILL_ROOT / "scripts"))
        import check_template as m
        _CHK = m
    return _CHK


def find_ground_truth():
    gt_env = os.environ.get("JUDGE_GROUND_TRUTH")
    if gt_env:
        p = Path(gt_env)
        return p if p.exists() else None
    chk()
    projects = [p for p in (SKILL_ROOT / "evals" / "fixtures" / "projects").iterdir() if p.is_dir()]
    ids = {p.name: p / "ground-truth.tf" for p in projects}
    for part in [Path.cwd(), *Path.cwd().parents]:
        if part.name in ids and ids[part.name].exists():
            return ids[part.name]
    cwd_files = {f for f in glob.glob("*.tf") + glob.glob("**/*.tf", recursive=True)}
    for p in projects:
        pj = p / "input" / "project.yaml"
        if not pj.exists():
            continue
        m = re.search(r"formal:\s*(\S+)", pj.read_text(encoding="utf-8"))
        if m and m.group(1) in cwd_files and (p / "ground-truth.tf").exists():
            return p / "ground-truth.tf"
    return None


def res_counts(doc):
    """Count resource instances, honoring literal numeric `count` blocks."""
    c = collections.Counter()
    for t, names in (doc.get("resource") or {}).items():
        for body in names.values():
            n = body.get("count") if isinstance(body, dict) else None
            if isinstance(n, int):
                c[t] += n
            else:
                c[t] += 1
    return c


def main():
    problems, notes = [], []

    all_tf = sorted(glob.glob("**/*.tf", recursive=True))
    formal = [f for f in all_tf if not f.endswith("-test.tf")]
    tests = [f for f in all_tf if f.endswith("-test.tf")]
    if not formal:
        problems.append("未找到正式版 .tf(交付缺失或格式错误)")
    if not tests:
        problems.append("未找到测试版 -test.tf")
    if problems:
        report(problems, notes)
        return

    C = chk()
    for f in formal:
        r = C.check_single(f, "formal")
        problems += [f"check_template --formal [{f}]: {m}" for m in r.fails]
        notes += [f"[formal {f}] WARN: {m}" for m in r.warns]
    for f in tests:
        r = C.check_single(f, "test")
        problems += [f"check_template --test [{f}]: {m}" for m in r.fails]
        notes += [f"[test {f}] WARN: {m}" for m in r.warns]
    pair = C.check_pair(formal[0], tests[0])
    problems += [f"pair: {m}" for m in pair.fails]
    notes += [f"pair WARN: {m}" for m in pair.warns]

    gt_path = find_ground_truth()
    if gt_path is None:
        problems.append("judge 无法定位 ground truth(case id 不在工作区路径中)")
    else:
        gt = json.loads(Path(gt_path).read_text(encoding="utf-8"))
        gen = json.loads(Path(formal[0]).read_text(encoding="utf-8"))
        exp, got = res_counts(gt), res_counts(gen)
        for t, n in exp.items():
            if t not in got:
                problems.append(f"资源缺失: {t}(期望 {n} 个)")
            else:
                tol = TOLERANCE.get(t, 0)
                if abs(got[t] - n) > tol:
                    problems.append(f"资源数量偏差: {t} 期望 {n},实际 {got[t]}")
        extra = set(got) - set(exp)
        if extra:
            notes.append(f"ground truth 之外的资源类型(需人工确认): {sorted(extra)}")
        notes.append(f"资源集合: 期望 {dict(exp)} / 实际 {dict(got)}")

    report(problems, notes)


def report(problems, notes):
    print("== judge_tf report ==")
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
