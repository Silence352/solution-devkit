#!/usr/bin/env python3
"""Production-grade checks for SAC Terraform templates (HCL .tf primary; .tf.json legacy).

Usage:
  python3 check_template.py FILE_OR_MODULE... [--formal|--test]
  python3 check_template.py --pair FORMAL TEST

Rules distilled from the skill's terraform-development references
(tfjson-conventions.md, parameter-contracts.md, dual-version.md) and from
patterns observed in 632 official production templates (archive 2026-12-04).

Exit code 0 = all hard checks pass; 1 = at least one FAIL.
WARN lines do not affect the exit code but must be reviewed.
"""
import argparse, json, os, re, sys
from io import StringIO
from pathlib import Path

KNOWN_REGIONS = {
    "cn-north-4", "cn-east-3", "cn-south-1", "cn-southwest-2",
    "ap-southeast-1", "ap-southeast-2", "ap-southeast-3",
    "af-north-1", "af-south-1", "la-north-2", "la-south-2",
    "me-east-1", "sa-brazil-1", "tr-west-1",
}
KNOWN_TOP_KEYS = {"terraform", "provider", "variable", "data", "local", "locals", "resource", "output"}
PROVIDER_SOURCE = "huawei.com/provider/huaweicloud"
FORMAL_PLACEHOLDER_RE = re.compile(r"^[\w.-]+\.sh$")
SCRIPT_PLACEHOLDER_RE = re.compile(r"\{\{([\w.-]+)\}\}")
TEST_PLACEHOLDER = "userdata_url"
PRE_SIGNED_MARKERS = ("X-Amz-", "AccessKeyId=", "Signature=", "Expires=")
KNOWN_TYPOS = ("bss-inti.", "bss-inte.", "dns.ame-")
# https://support.huaweicloud.com/intl/en-us/tr-aos/rf_05_0028.html
RFS_UNSUPPORTED_FUNCTIONS = {
    "abspath", "basename", "dirname", "file", "filebase64", "filebase64sha256",
    "filebase64sha512", "fileexists", "fileset", "filemd5", "filesha1",
    "filesha256", "filesha512", "pathexpand", "templatefile",
}

class Report:
    def __init__(self, name):
        self.name = name
        self.fails, self.warns, self.passes = [], [], []
    def fail(self, msg): self.fails.append(msg)
    def warn(self, msg): self.warns.append(msg)
    def ok(self, msg): self.passes.append(msg)

def walk(node, path=""):
    """Yield (path, value) for every leaf."""
    if isinstance(node, dict):
        for k, v in node.items():
            yield from walk(v, f"{path}.{k}" if path else k)
    elif isinstance(node, list):
        for i, v in enumerate(node):
            yield from walk(v, f"{path}[{i}]")
    else:
        yield path, node

_HCL_NOISE = ("__is_block__", "__start_line__", "__end_line__", "__comments__")

def _clean(v):
    """Normalize python-hcl2 output to the tf.json dict shape used by checks."""
    if isinstance(v, dict):
        out = {}
        for k, x in v.items():
            if k in _HCL_NOISE: continue
            out[k.strip('"')] = _clean(x)
        return out
    if isinstance(v, list):
        if v and all(isinstance(x, dict) for x in v):
            merged = {}
            for blk in v:
                for k, x in blk.items():
                    if k in _HCL_NOISE: continue
                    k2 = k.strip('"')
                    if isinstance(x, dict):
                        merged.setdefault(k2, {})
                        merged[k2].update(_clean(x))
                    elif isinstance(x, list):
                        # nested block list (e.g. ports inside rule)
                        merged.setdefault(k2, {})
                        sub = _clean(x)
                        if isinstance(sub, dict):
                            merged[k2].update(sub)
                        else:
                            merged[k2] = sub
                    else:
                        merged[k2] = _clean(x)
            return merged
        return [_clean(x) for x in v]
    if isinstance(v, str) and len(v) >= 2 and v.startswith('"') and v.endswith('"'):
        return v[1:-1]
    return v

def hcl_files(path):
    """List HCL inputs for a file or the root of a split HCL module."""
    p = Path(path)
    if p.is_dir():
        files = sorted(f for f in p.iterdir() if f.is_file() and not f.name.startswith("."))
        if any(f.name.endswith((".tf.json", "_override.tf")) or f.name == "override.tf" for f in files):
            raise ValueError("module checks support .tf files without Terraform overrides")
        sources = [f for f in files if f.suffix == ".tf"]
        if not sources:
            raise ValueError("no .tf files in module root")
        return sources
    return [p] if p.suffix == ".tf" else []


def read_hcl(files):
    """Parse HCL into the dictionary used by checks and find RFS-incompatible calls."""
    try:
        import hcl2
    except ImportError as e:
        raise ValueError("python-hcl2 not installed (pip install python-hcl2)") from e
    source = "\n".join(f.read_text(encoding="utf-8") for f in files)
    # python-hcl2 8 separated its raw Lark tree and its typed tree.
    parse_tree = getattr(hcl2, "parse_to_tree", hcl2.parse)
    tree = parse_tree(StringIO(source))
    calls = {str(node.children[0].children[0]) for node in tree.find_data("function_call")}
    d = hcl2.transform(tree)
    if hasattr(hcl2, "serialize"):
        d = hcl2.serialize(d)
    d.pop("__comments__", None)
    return _clean(d), sorted(RFS_UNSUPPORTED_FUNCTIONS & calls)

def load(path):
    sources = hcl_files(path)
    if sources:
        return read_hcl(sources)[0]
    with open(path, encoding="utf-8") as fh:
        return json.load(fh)

def check_single(path, mode):
    r = Report(path)
    try:
        sources = hcl_files(path)
        if sources:
            import subprocess
            fmt = subprocess.run(["terraform", "fmt", "-check", path], capture_output=True, text=True)
            if fmt.returncode != 0:
                r.fail(f"terraform fmt -check failed for {path}; run terraform fmt to fix")
            d, unsupported = read_hcl(sources)
            for function in unsupported:
                r.fail(f"RFS prohibits Terraform function {function}()")
        else:
            d = load(path)
    except Exception as e:
        r.fail(f"parse error: {e}")
        return r

    unknown = set(d) - KNOWN_TOP_KEYS
    if unknown:
        r.warn(f"unexpected top-level keys: {sorted(unknown)}")

    # --- required_providers ---
    tf = d.get("terraform") or {}
    rp = tf.get("required_providers")
    if isinstance(rp, list): rp = rp[0] if rp else {}
    hcl = (rp or {}).get("huaweicloud") or {}
    if not hcl:
        r.fail("required_providers.huaweicloud missing")
    else:
        if hcl.get("source") != PROVIDER_SOURCE:
            r.fail(f"provider source must be {PROVIDER_SOURCE}, got {hcl.get('source')!r}")
        if not hcl.get("version"):
            r.fail("provider version constraint missing")
        r.ok(f"provider version: {hcl.get('version')}")

    # --- provider block ---
    p = (d.get("provider") or {}).get("huaweicloud") or {}
    region = p.get("region")
    if not region:
        r.fail("provider.region missing")
    elif region not in KNOWN_REGIONS:
        r.warn(f"region {region} not in the 14 evidence-backed regions; verify it is correct")
    else:
        r.ok(f"region: {region}")

    if p.get("auth_url") is not None:
        expected = f"https://iam.{region}.myhuaweicloud.com/v3" if region else None
        if expected and p["auth_url"] != expected:
            r.fail(f"auth_url {p['auth_url']!r} does not match region {region}")
    eps = p.get("endpoints") or {}
    for svc in ("iam", "dns"):
        v = eps.get(svc)
        if v is None:
            r.warn(f"endpoints.{svc} missing")
        elif region and v != f"{svc}.{region}.myhuaweicloud.com":
            r.fail(f"endpoints.{svc} = {v!r} does not match region {region}")
    bss = eps.get("bss")
    if bss and bss not in ("bss-intl.myhuaweicloud.com", "bss.myhuaweicloud.com"):
        r.fail(f"suspicious bss endpoint {bss!r} (expected bss-intl.myhuaweicloud.com for intl site)")
    if bss == "bss-intl.myhuaweicloud.com" and region and region.startswith("cn-"):
        r.warn("bss-intl endpoint on a cn region; confirm the target site is international")
    raw = json.dumps(d, ensure_ascii=False)
    for typo in KNOWN_TYPOS:
        if typo in raw:
            r.fail(f"known official typo copied: {typo!r} (do not reproduce)")
    if p.get("insecure") is not True:
        r.warn("provider.insecure is not true; SAC production contract uses true")

    # filename region consistency
    base = os.path.basename(path)
    m = re.search(r"-(cn-[a-z]+-\d+|ap-[a-z]+-\d+|af-[a-z]+-\d+|la-[a-z]+-\d+|me-[a-z]+-\d+|sa-[a-z]+-\d+|tr-[a-z]+-\d+)", base)
    if m and region and m.group(1) != region:
        r.fail(f"filename says region {m.group(1)} but provider.region is {region}")

    # --- variables ---
    cred_re = re.compile(r"password|passwd|secret|token|^ak$|^sk$|_key$|access_key", re.I)
    for name, v in (d.get("variable") or {}).items():
        if not isinstance(v, dict):
            r.fail(f"variable {name}: malformed block")
            continue
        if "type" not in v:
            r.fail(f"variable {name}: missing type")
        if cred_re.search(name):
            if not v.get("sensitive"):
                r.fail(f"variable {name}: credential-like variable must be sensitive")
            dv = v.get("default")
            if "default" in v and dv not in ("", None):
                r.fail(f"variable {name}: credential-like variable must default to empty, got {dv!r}")
        val = v.get("validation")
        if val:
            if isinstance(val, dict):
                if not val.get("condition") or not val.get("error_message"):
                    r.fail(f"variable {name}: validation needs condition and error_message")
                elif not str(val.get("error_message", "")).strip():
                    r.fail(f"variable {name}: empty error_message")
        # description 门禁:句号结尾(官方 85%);禁官方不存在的自造术语
        # examples/ 目录是官方语料镜像(14% 官方描述本无句号),豁免;正式交付物强制
        in_examples = "references" + os.sep + "examples" in os.path.abspath(path) or "/references/examples/" in path.replace(os.sep, "/")
        desc = v.get("description")
        if isinstance(desc, str) and desc.strip():
            if not in_examples and not desc.rstrip().endswith((".", "。", ")")):
                r.fail(f"variable {name}: description must end with a period (official 85% convention)")
            if re.search(r"SSH ?管理源|管理源IP|SSH 源", desc):
                r.fail(f"variable {name}: self-invented term in description; official corpus has no SSH-source variables")
        # 变量面裁剪:官方 632 份 0 份暴露 SSH/源 IP 类用户变量
        if re.search(r"admin_?source|ssh_?(source|ip|cidr|allow)|source_?ip", name, re.I):
            r.fail(f"variable {name}: official corpus (632 templates) exposes zero SSH/source-IP variables; "
                    f"fix the 22-port ingress CIDR in the secgroup rule instead")
    # validation must not be a non-empty generic messageless list
    n_vars = len(d.get("variable") or {})
    r.ok(f"variables checked: {n_vars}")

    # --- resources ---
    n_res = 0
    app_tags = []
    for rtype, names in (d.get("resource") or {}).items():
        for rname, body in names.items():
            n_res += 1
            if not isinstance(body, dict):
                continue
            for k, v in body.items():
                kl = k.lower()
                if ("password" in kl or kl in ("admin_pass",)) and isinstance(v, str) and v and not v.startswith("${"):
                    r.fail(f"{rtype}.{rname}.{k}: plaintext password value")
                if "secgroup_rule" in rtype and k == "description" and not str(v).strip():
                    r.warn(f"{rtype}.{rname}: empty rule description")
            if "compute_instance" in rtype:
                if isinstance(body.get("admin_pass"), str) and isinstance(body.get("user_data"), str) \
                        and "chpasswd" not in body["user_data"]:
                    r.warn(f"{rtype}.{rname}: admin_pass set but user_data lacks the chpasswd bootstrap line (official dual-set contract)")
            if "secgroup" in rtype and rtype.endswith("secgroup_rule"):
                if not body.get("description"):
                    r.fail(f"{rtype}.{rname}: security group rule missing description")
                # 22 端口全网开放零容忍(官方语料 0.3% 且属已知缺陷)
                ports = str(body.get("ports", body.get("port_range_min", "")))
                if ports == "22" and str(body.get("remote_ip_prefix", "")).strip() == "0.0.0.0/0":
                    r.fail(f"{rtype}.{rname}: port 22 open to 0.0.0.0/0 (official corpus 2/632, known defect); "
                            f"use CloudShell egress IP (cn: 121.36.59.153/32, intl: 119.8.185.245/32) or VPC cidr")
                # intl 模板误用中国站 CloudShell IP(官方跨站缺陷)同样拦截
                rip = str(body.get("remote_ip_prefix", "")).strip()
                if ports == "22" and rip == "121.36.59.153/32" and region and region.startswith(("ap-", "af-", "la-", "me-", "sa-", "tr-")):
                    r.fail(f"{rtype}.{rname}: cn CloudShell IP 121.36.59.153/32 on intl region {region}; use 119.8.185.245/32")
            t = body.get("tags")
            if isinstance(t, dict) and "app" in t:
                app_tags.append(t["app"])
    for tag in app_tags:
        if not re.fullmatch(r"_sac_[a-z0-9][a-z0-9_-]*", tag):
            r.warn(f"app tag {tag!r} does not follow _sac_<lowercase-solution>")
    if len(set(app_tags)) > 1:
        r.warn(f"multiple app tag values in one template: {sorted(set(app_tags))}")
    r.ok(f"resources checked: {n_res}")

    # --- outputs ---
    sensitive_vars = {n for n, v in (d.get("variable") or {}).items()
                      if isinstance(v, dict) and v.get("sensitive")}
    for name, o in (d.get("output") or {}).items():
        s = json.dumps(o, ensure_ascii=False)
        for sv in sensitive_vars:
            if f"var.{sv}" in s:
                r.fail(f"output {name}: references sensitive variable var.{sv}")

    # --- user_data placeholders / presigned URLs ---
    user_data_blobs = []
    for rtype, names in (d.get("resource") or {}).items():
        for rname, body in names.items():
            if isinstance(body, dict) and isinstance(body.get("user_data"), str):
                user_data_blobs.append(f"{rtype}.{rname}")
                ud = body["user_data"]
                ph = SCRIPT_PLACEHOLDER_RE.findall(ud)
                if mode == "formal":
                    bad = [x for x in ph if not FORMAL_PLACEHOLDER_RE.fullmatch(x)]
                elif mode == "test":
                    bad = [x for x in ph if x != TEST_PLACEHOLDER]
                else:
                    bad = []
                if bad:
                    (r.fail if mode else r.warn)(f"user_data of {rtype}.{rname}: placeholder(s) {bad} not allowed in {mode or 'any'} version")
                for marker in PRE_SIGNED_MARKERS:
                    if marker in ud:
                        r.fail(f"user_data of {rtype}.{rname}: presigned URL marker {marker!r} must not be committed")
                if mode == "formal" and re.search(r"https?://documentation-samples-\d+\.obs\.", ud):
                    r.fail("user_data points to a documentation-samples OBS URL; formal version must use {{install-<app>.sh}} filename placeholder")
    # also scan whole file for presigned markers
    for marker in PRE_SIGNED_MARKERS:
        if marker in raw:
            r.fail(f"presigned URL marker {marker!r} found in template")

    # --- .tf comment rule (for stray HCL files) ---
    for src_path in sources:
        src = src_path.read_text(encoding="utf-8")
        if src.lstrip().startswith("#!"):
            r.fail(f"{src_path.name} must not start with a shebang; shebang belongs inside user_data only")
        n = sum(1 for line in src.splitlines()
                if line.lstrip().startswith("#") and not line.lstrip().startswith("#!"))
        if n > 30:
            r.warn(f".tf file has {n} '#' comment lines; keep only necessary structural comments")

    return r

def normalize(d, mode):
    """Mask allowed dual-version differences before comparing."""
    s = json.dumps(d, ensure_ascii=False, sort_keys=True)
    if mode == "formal":
        s = SCRIPT_PLACEHOLDER_RE.sub(
            lambda match: "{{SCRIPT_URL}}" if FORMAL_PLACEHOLDER_RE.fullmatch(match[1]) else match[0],
            s,
        )
    else:
        s = s.replace("{{userdata_url}}", "{{SCRIPT_URL}}")
    return json.loads(s)

def diff_paths(a, b, path=""):
    out = []
    if type(a) is not type(b):
        out.append(path); return out
    if isinstance(a, dict):
        for k in set(a) | set(b):
            out += diff_paths(a.get(k), b.get(k), f"{path}.{k}" if path else k)
    elif isinstance(a, list):
        if len(a) != len(b):
            out.append(f"{path} (list length {len(a)} vs {len(b)})")
        else:
            for i, (x, y) in enumerate(zip(a, b)):
                out += diff_paths(x, y, f"{path}[{i}]")
    elif a != b:
        out.append(f"{path}: {a!r} != {b!r}")
    return out

def check_pair(formal_path, test_path):
    r = Report(f"pair {os.path.basename(formal_path)} vs {os.path.basename(test_path)}")
    try:
        f, t = load(formal_path), load(test_path)
    except Exception as e:
        r.fail(f"template parse error: {e}")
        return r
    diffs = diff_paths(normalize(f, "formal"), normalize(t, "test"))
    allowed, violations = [], []
    for dp in diffs:
        if re.search(r"\.huaweicloud_networking_secgroup_rule\.[^.]+\.remote_ip_prefix", dp):
            allowed.append(dp)
        elif re.match(r"variable\.[^.]*(?:ip|ingress|source|allow|cidr)[^.]*\.", dp, re.I) and "None !=" in dp:
            # extra test-only variable carrying the test-machine /32 source
            allowed.append(dp)
        else:
            violations.append(dp)
    for dp in allowed:
        r.warn(f"allowed dual-version difference (ingress source): {dp}")
    for dp in violations:
        r.fail(f"dual-version violation (must stay identical): {dp}")
    if not violations:
        r.ok(f"dual-version consistent ({len(allowed)} allowed ingress-source difference(s))")
    return r

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("files", nargs="*")
    ap.add_argument("--formal", action="store_true", help="treat files as formal (release) version")
    ap.add_argument("--test", action="store_true", help="treat files as test version")
    ap.add_argument("--pair", nargs=2, metavar=("FORMAL", "TEST"))
    args = ap.parse_args()
    if bool(args.formal) and bool(args.test):
        sys.exit("--formal and --test are mutually exclusive")
    mode = "formal" if args.formal else "test" if args.test else None
    reports = []
    if args.pair:
        reports.append(check_pair(args.pair[0], args.pair[1]))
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
