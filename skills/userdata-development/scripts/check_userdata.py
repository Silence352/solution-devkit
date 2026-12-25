#!/usr/bin/env python3
"""Production checks for userdata deployment scripts (.sh).

Usage:
  python3 check_userdata.py FILE... [--formal|--test]
  python3 check_userdata.py --pair SCRIPT_A SCRIPT_B

Rules distilled from skills/userdata-development (SKILL.md, references/
userdata-method.md, references/regional-sources.md) and from corpus facts
(official weak points that must NOT be copied).

Exit 0 = all hard checks pass; 1 = at least one FAIL. WARNs need review.
"""
import argparse, os, re, subprocess, sys

PUBLIC_SWR_MIRROR = "b4a1f63a156e435f9aeb797bdf515250.mirror.swr.myhuaweicloud.com"
THIRD_PARTY_MIRRORS = ("docker.1ms.run", "docker.wangzhou3.top", "docker.mirrors.",
                       "dockerproxy.com", "docker.m.daocloud.io")
PRE_SIGNED_MARKERS = ("X-Amz-", "AccessKeyId=", "Signature=", "Expires=")
LITERAL_SECRET = re.compile(
    r"(?i)(password|passwd|token|api_?key|secret)\s*[\"']?\s*[:=]\s*[\"'][A-Za-z0-9~!@#$%^&*_+=-]{12,}[\"']")
SECRET_ON_CMDLINE = re.compile(
    r"(docker login .*(-p|--password)\s+\S|"
    r"mysql\s+[^|]*-p[A-Za-z0-9]{4,}\s|"
    r"redis-cli\s+[^|]*-a\s+[A-Za-z0-9]{4,}\s|"
    r"curl\s+[^|]*-u\s+\w+:\w{6,}\s)")


class Report:
    def __init__(self, name):
        self.name = name
        self.fails, self.warns, self.passes = [], [], []
    def fail(self, msg): self.fails.append(msg)
    def warn(self, msg): self.warns.append(msg)
    def ok(self, msg): self.passes.append(msg)


def check_single(path, mode):
    r = Report(path)
    try:
        s = open(path, encoding="utf-8").read()
    except Exception as e:
        r.fail(f"读取失败: {e}")
        return r
    lines = s.splitlines()

    # --- syntax (hard gate) ---
    if path.endswith(".sh"):
        p = subprocess.run(["bash", "-n", path], capture_output=True, text=True)
        if p.returncode != 0:
            r.fail(f"bash -n 语法错误: {(p.stderr.strip().splitlines() or ['?'])[0]}")
        else:
            r.ok("bash -n 语法通过")
        if not (lines and lines[0].startswith("#!")):
            r.fail("缺少解释器声明(shebang)")

    # --- strict mode (hard gate, skill requirement) ---
    if not re.search(r"^set -[a-zA-Z]*e", s, re.M):
        r.fail("未启用严格错误处理(set -e / set -euo pipefail)")

    # --- daemon.json overwrite (hard gate) ---
    if re.search(r"daemon\.json", s):
        overwrites = [l.strip() for l in lines
                      if "daemon.json" in l and not l.strip().startswith("#")
                      and re.search(r"[^>]>", l) and "python3" not in l]
        has_merge = "python3" in s and "registry-mirrors" in s
        if overwrites and not has_merge:
            r.fail(f"daemon.json 覆盖写法(须合并写入): {overwrites[0][:80]}")
        elif overwrites and has_merge:
            r.ok("daemon.json 单写仅为无现有配置时的回退分支,存在合并逻辑")

    # --- heredoc quote trap: quoted delimiter with ${var} inside (r3 故障) ---
    for m in re.finditer(r"<<-?'([A-Z_]+)'\n(.*?)\1", s, re.S):
        body = m.group(2)
        if re.search(r"\$\{?[A-Za-z_][A-Za-z0-9_]*\}?", body):
            r.fail("带引号定界符 heredoc 内含 ${VAR}(不会展开,写入字面量);变量改经 argv 传入或用无引号定界符")

    # --- daemon.json merge hygiene: sanitize + reset-failed (r3 故障) ---
    if has_merge if (has_merge := ("python3" in s and "registry-mirrors" in s)) else False:
        if not re.search(r"re\.match\(r?\"?\^https\?", s) and "filter" not in s.lower() and "mirrors = [" not in s:
            r.warn("daemon.json 合并写入未见非法 mirror 条目清理(无 scheme 前缀的坏条目会永久驻留,docker 反复起不来)")
        if "systemctl restart docker" in s and "reset-failed" not in s:
            r.warn("restart docker 前建议 systemctl reset-failed docker.service || true(连续失败后 systemd 进入限速,restart 直接失败)")

    # --- placeholders / presigned URLs ---
    ph = [x for x in re.findall(r"\{\{([a-z_.]+)\}\}", s)
          if x in ("userdata_url", "application_install.sh")]
    if ph and not path.endswith("hwsac-progress-userdata.sh"):
        bad = [x for x in ph if mode is None or x not in
               ({"{{application_install.sh}}"} if mode == "formal" else {"{{userdata_url}}"})]
        if bad:
            (r.fail if mode else r.warn)(f"占位符 {bad} 不属于本版本或不应出现在独立脚本中")
    for m in PRE_SIGNED_MARKERS:
        if m in s:
            r.fail(f"出现预签名 URL 标记 {m!r},禁止入库")

    # --- third-party mirrors (hard gate) ---
    for m in THIRD_PARTY_MIRRORS:
        if m in s:
            r.fail(f"第三方镜像加速器 {m!r} 不允许进交付脚本")

    # --- SWR public accelerator: 硬编码为认可形态,不告警(失败仅在第三方加速器/无声覆盖等场景) ---

    # --- secrets (hard gate) ---
    m = LITERAL_SECRET.search(s)
    if m:
        r.fail(f"疑似字面量凭据: {m.group(0)[:60]}")
    m = SECRET_ON_CMDLINE.search(s)
    if m:
        r.fail(f"命令行明文密码: {m.group(0)[:60]}")
    # re-export of sensitive env into world-readable file
    if re.search(r"^\s*(export\s+)?[A-Z_]*(PASSWORD|TOKEN|SECRET|API_KEY)[A-Z_]*=.{8,}$", s, re.M) \
       and re.search(r"chmod 777|chmod a+r", s):
        r.warn("敏感变量与宽松文件权限(777/全员可读)同时出现")

    # --- download hygiene (warn) ---
    has_wget = re.search(r"^\s*wget\s", s, re.M)
    has_curl = re.search(r"^\s*curl\s", s, re.M)
    if (has_wget or has_curl) and not re.search(r"--retry|--tries|-T\s|connect-timeout", s):
        r.warn("存在下载命令但未见任何重试/超时参数(官方弱项,不照抄)")
    has_pull = re.search(r"^\s*docker pull\s|image:", s, re.M)
    if has_pull and "swr." not in s and "registry-mirrors" not in s and "china" not in path:
        pass  # intl pull from Docker Hub is fine
    # retry loops must be bounded
    for m in re.finditer(r"while (true|:)|until ", s):
        ctx = s[max(0, m.start() - 200): m.start() + 800]
        if "sleep" in ctx and not re.search(r"-ge\s+\d+|-gt\s+\d+|MAX_TRI|TRIES", ctx):
            r.warn("存在无上限等待/重试循环(官方弱项,须带上限与失败日志)")
            break

    # --- health check presence for service scripts (warn) ---
    if re.search(r"docker compose|docker-compose|systemctl start|systemctl restart", s) \
       and not re.search(r"curl|wget.*127\.0\.0\.1|healthcheck", s):
        r.warn("启动了服务但脚本内未见就绪/健康检查")

    # --- formal/test pair placeholder contract ---
    if mode == "formal" and "{{userdata_url}}" in s:
        r.fail("正式版脚本出现 {{userdata_url}}(应使用 {{application_install.sh}})")
    if mode == "test" and "{{application_install.sh}}" in s:
        r.fail("测试版脚本出现 {{application_install.sh}}(应使用 {{userdata_url}})")

    return r


def check_pair(a_path, b_path):
    r = Report(f"pair {os.path.basename(a_path)} vs {os.path.basename(b_path)}")
    a = open(a_path, encoding="utf-8").read()
    b = open(b_path, encoding="utf-8").read()
    if a == b:
        r.ok("双版本脚本完全一致")
    else:
        import difflib
        diff = list(difflib.unified_diff(a.splitlines(), b.splitlines(), lineterm=""))[:20]
        r.fail("双版本 userdata 脚本必须完全一致(差异仅允许在 Terraform user_data 内联层)")
        for l in diff[2:12]:
            r.fail("  " + l[:100])
    return r


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("files", nargs="*")
    ap.add_argument("--formal", action="store_true")
    ap.add_argument("--test", action="store_true")
    ap.add_argument("--pair", nargs=2, metavar=("A", "B"))
    args = ap.parse_args()
    mode = "formal" if args.formal else "test" if args.test else None
    reports = []
    if args.pair:
        reports.append(check_pair(*args.pair))
    for f in args.files:
        reports.append(check_single(f, mode))
    total_fail = 0
    for r in reports:
        print(f"\n=== {r.name} ===")
        for m in r.fails:  print(f"  FAIL  {m}")
        for m in r.warns: print(f"  WARN  {m}")
        for m in r.passes: print(f"  ok    {m}")
        if not r.fails and not r.warns: print("  all checks passed")
        total_fail += len(r.fails)
    print(f"\n{total_fail} failure(s)")
    sys.exit(1 if total_fail else 0)


if __name__ == "__main__":
    main()
