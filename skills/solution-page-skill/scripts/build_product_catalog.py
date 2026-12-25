#!/usr/bin/env python3
"""从参考快照生成「云产品目录」（product -> 官网页 / 控制台 / 图标）。

用途：shortcuts.*.items 与 architecture.items 需要产品官网链接与图标。
文档里能拿到产品名，但图标 URL 只在站点资源里——因此把站点级产品目录
固化为静态资产，生成时查表，避免模型编造 URL/图标。

用法:
    python3 solution-page-skill/scripts/build_product_catalog.py \
        --corpus <snapshot-dir> \
        --out references/product-catalog.json

说明：产品目录是站点级通用元数据（不包含任何单个方案页的文案），
可从任意批页面快照重建；本脚本为维护用，不影响日常生成。
"""

from __future__ import annotations

import argparse
import collections
import json
import os
import re
import unicodedata

SPLIT_RE = re.compile(r"[\s\u3000]+")
TAIL_RE = re.compile(r"[（(].*?[)）]$")

# 站点上同一产品的多种写法 -> 规范键（canon 之后）。依据快照中的实际变体整理。
ALIASES = {
    "Flexus应用服务器X实例": "Flexus云服务器X实例",
    "Flexus应用服务器L实例": "Flexus云服务器L实例",
    "ECS实例": "弹性云服务器ECS",
    "对象存储OBS": "对象存储服务OBS",
    "NAT网关NAT": "NAT网关",
    "弹性公网EIP": "弹性公网IP",
    "弹性公网IPEIP": "弹性公网IP",
    "内容审核Moderation": "内容审核",
    "内容审核-视频VCM": "内容审核-视频",
    "华为云AI开发者空间": "AI开发者空间",
    "魔坊(ModelArts)模型训推平台": "ModelArts",
}


def canon(name: str) -> str:
    s = unicodedata.normalize("NFKC", name or "").strip()
    s = s.rstrip("：:")
    s = SPLIT_RE.sub("", s)
    return s


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--corpus", required=True, help="页面快照目录，需包含 deployment/*.json")
    ap.add_argument("--out", default="solution-page-skill/references/product-catalog.json")
    args = ap.parse_args()

    urls: dict[tuple[str, str], collections.Counter] = collections.defaultdict(collections.Counter)
    display: dict[str, collections.Counter] = collections.defaultdict(collections.Counter)

    for name in sorted(os.listdir(os.path.join(args.corpus, "deployment"))):
        if not name.endswith(".json"):
            continue
        path = os.path.join(args.corpus, "deployment", name)
        content = json.load(open(path, encoding="utf-8")).get("content", {})
        for page in ("deployPage", "finishPage", "browserNewTab"):
            for item in ((content.get("shortcuts") or {}).get(page) or {}).get("items", []):
                text = (item.get("text") or "").strip()
                if not text:
                    continue
                raw = canon(text)
                key = ALIASES.get(raw, raw)
                display[key][text] += 1
                if item.get("url"):
                    urls[(key, "web")][item["url"]] += 1
                if item.get("icon"):
                    urls[(key, "icon")][item["icon"]] += 1

    # 控制台链接来自 browserNewTab
    for name in sorted(os.listdir(os.path.join(args.corpus, "deployment"))):
        if not name.endswith(".json"):
            continue
        content = json.load(open(os.path.join(args.corpus, "deployment", name), encoding="utf-8")).get("content", {})
        for item in ((content.get("shortcuts") or {}).get("browserNewTab") or {}).get("items", []):
            raw = canon(item.get("text") or "")
            key = ALIASES.get(raw, raw)
            if key and item.get("url"):
                urls[(key, "console")][item["url"]] += 1

    catalog: dict[str, dict] = {}
    for key in sorted(display):
        names = [n for n, _ in display[key].most_common()]
        entry = {"name": names[0], "aliases": [n for n in names[1:] if n != names[0]]}
        for slot in ("web", "console", "icon"):
            counter = urls.get((key, slot))
            if counter:
                entry[slot] = counter.most_common(1)[0][0]
        catalog[key] = entry

    # 别名：去掉「服务/实例」等后缀后相同的键互为别名
    def base(k: str) -> str:
        return re.sub(r"(服务|实例|版)$", "", TAIL_RE.sub("", k))

    groups: dict[str, list[str]] = collections.defaultdict(list)
    for key in catalog:
        groups[base(key)].append(key)
    for keys in groups.values():
        if len(keys) < 2:
            continue
        # 以出现次数最多的键为主键
        primary = max(keys, key=lambda k: sum(display[k].values()))
        for k in keys:
            if k != primary:
                catalog[primary].setdefault("aliases", []).append(catalog[k]["name"])
                for slot in ("web", "console", "icon"):
                    if k in catalog and slot in catalog[k] and slot not in catalog[primary]:
                        catalog[primary][slot] = catalog[k][slot]
                del catalog[k]

    os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
    with open(args.out, "w", encoding="utf-8") as f:
        json.dump({"version": 1, "products": catalog}, f, ensure_ascii=False, indent=1, sort_keys=True)
    print(f"products: {len(catalog)}")
    have_icon = sum(1 for v in catalog.values() if v.get("icon"))
    print(f"with icon: {have_icon}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
