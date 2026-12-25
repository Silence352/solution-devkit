#!/usr/bin/env python3
"""校验 solution-page-skill 的产物（detail.json / deployment.json）。

用法:
    python3 scripts/validate_output.py \
        --detail <out>/detail.json \
        --deployment "<out>/deployment/*.json" \
        --index index.json --solution-id <id> \
        --catalog references/product-catalog.json \
        [--strict]

退出码: 0 无 ERROR；1 存在 ERROR。

分级:
    ERROR  结构/类型/契约错误，必须修（含编辑器导入硬门禁，见下）
    WARN   可疑或降级，允许保留但需说明

编辑器导入硬门禁（chrome-template-editor v1.3，与页面模板快速编辑器的
「JSON 导入 / 导出」行为一一对应，违反任意一条编辑器会拒绝导入或保存失败）:

    1. 顶层包装恰好四键 {schemaVersion, pageType, pageUrl, content}，
       schemaVersion 必须是数字 1（字符串 "1" 会被严格比较拒绝）
    2. pageUrl 必须是合法 http/https 页面地址，不得是 RFS 部署链接
    3. 全文任意层级禁止敏感键名 pageid/cookie/token/password/authorization
    4. SEO 标题必须以 -华为云、_华为云、-HUAWEI CLOUD 或 _HUAWEI CLOUD 结尾；
       国际站外文页面标题不得含中文；关键词英文逗号分隔、每项非空且首尾无空格
    5. banner.buttons / buttonsMb 每组最多 2 个按钮；非 dropdown 按钮必须有 link
    6. deployment.sidebar.steps 提供时必须恰好 5 步；sourceType 只能是
       remoteHtml/markdown；remoteHtml 步骤必须有 http/https 的 htmlUrl
    7. shortcuts 各组 items 的 url 必须是 http/https 地址或站内路径
"""

from __future__ import annotations

import argparse
import glob
import json
import os
import re
import sys
import unicodedata
from typing import Any
from urllib.parse import urlparse

REQUIRED_DETAIL = ["seo", "navigation", "banner", "cards", "architecture"]
REQUIRED_DEPLOY = ["seo", "mainContent", "navbar", "sidebar", "mobile", "shortcuts"]
REQUIRED_WRAPPER = ["schemaVersion", "pageType", "pageUrl", "content"]

SENSITIVE_KEYS = {"pageid", "cookie", "token", "password", "authorization"}
RFS_LINK_RE = re.compile(r"/rf/?(?:[?#]|$)|/console/stack/stackCreate", re.I)
SEO_SUFFIX_RE = re.compile(r"(?:-|_)(?:华为云|HUAWEI CLOUD)$")
FOREIGN_PAGE_RE = re.compile(r"/intl/([^/]+)/", re.I)
INTERNAL_PATH_RE = re.compile(r"^/(?![/\\])[^\\\r\n]*$")

ALLOWED_HOSTS = (
    "huaweicloud.com",
    "myhuaweicloud.com",
    "hc-cdn.cn",
    "developer.huaweicloud.com",
    "devstation.developer.huaweicloud.com",
)

DURATION_RE = re.compile(r"^部署时长：\d+分钟$")
PRICE_RE = re.compile(r"^[￥¥$][\d.,]+(?:~[￥¥$]?[\d.,]+)?(?:元|/月|/小时)?$")
PLACEHOLDER_RE = re.compile(r"待填写|TODO|TBD|占位|xxx|XXX|\.\.\.\s*$")

HOST_RE = re.compile(r"^https?://([^/]+)/?")


def has_han(text: str) -> bool:
    return any("\u4e00" <= ch <= "\u9fff" for ch in text)


def is_foreign_page(page_url: str) -> bool:
    m = FOREIGN_PAGE_RE.search(page_url or "")
    return bool(m and not m.group(1).lower().startswith("zh"))


class Checker:
    def __init__(self, catalog: dict | None, strict: bool) -> None:
        self.errors: list[str] = []
        self.warns: list[str] = []
        self.catalog = catalog or {}
        self.strict = strict

    def err(self, msg: str) -> None:
        self.errors.append(msg)

    def warn(self, msg: str) -> None:
        self.warns.append(msg)

    # ---------------------------------------------------------------- helpers
    def need(self, obj: Any, key: str, ctx: str, kind: type | tuple = str) -> Any:
        if not isinstance(obj, dict) or key not in obj:
            self.err(f"{ctx}.{key} 缺失")
            return None
        val = obj[key]
        if kind is str and not isinstance(val, str):
            self.err(f"{ctx}.{key} 应为字符串，实际 {type(val).__name__}")
            return None
        if not isinstance(val, kind):
            self.err(f"{ctx}.{key} 类型错误：{type(val).__name__}")
            return None
        if kind is str and not val.strip():
            self.warn(f"{ctx}.{key} 为空字符串")
        return val

    def check_url(self, url: str, ctx: str) -> None:
        if not isinstance(url, str) or not url:
            self.err(f"{ctx} 为空 URL")
            return
        if re.search(r"\s", url):
            self.err(f"{ctx} 含空白: {url[:60]}")
        if url == "#":
            return
        m = HOST_RE.match(url)
        if not m:
            self.err(f"{ctx} 不是绝对 URL: {url[:60]}")
            return
        host = m.group(1)
        if not any(host == h or host.endswith("." + h) for h in ALLOWED_HOSTS):
            self.err(f"{ctx} 非白名单域名: {host}")

    def check_placeholders(self, obj: Any, ctx: str = "") -> None:
        if isinstance(obj, dict):
            for k, v in obj.items():
                self.check_placeholders(v, f"{ctx}.{k}" if ctx else k)
        elif isinstance(obj, list):
            for i, v in enumerate(obj):
                self.check_placeholders(v, f"{ctx}[{i}]")
        elif isinstance(obj, str) and PLACEHOLDER_RE.search(obj):
            self.warn(f"{ctx} 疑似占位文案: {obj[:40]}")

    # ------------------------------------------- 编辑器导入硬门禁（ERROR 级）
    def check_page_url(self, url: Any, ctx: str) -> None:
        """编辑器 page-tools.pageUrl：合法 http/https、无凭据、含点域名、非 RFS。"""
        if not isinstance(url, str) or not url.strip():
            self.err(f"{ctx} 缺失或为空")
            return
        try:
            p = urlparse(url)
        except ValueError:
            self.err(f"{ctx} 不是合法 URL: {url[:60]}")
            return
        if p.scheme not in ("http", "https"):
            self.err(f"{ctx} 必须是 http/https 地址: {url[:60]}")
            return
        if p.username or p.password:
            self.err(f"{ctx} 不得携带账号密码")
        host = p.hostname or ""
        if "." not in host:
            self.err(f"{ctx} 域名不合法: {host}")
        if host.lower() == "pep.huaweisre.com":
            self.err(f"{ctx} 域名被编辑器拒绝: {host}")
        if RFS_LINK_RE.search(url):
            self.err(f"{ctx} 是 RFS 部署链接，编辑器禁止作为页面地址: {url[:60]}")

    def check_sensitive_keys(self, obj: Any, ctx: str = "") -> None:
        if isinstance(obj, dict):
            for k, v in obj.items():
                path = f"{ctx}.{k}" if ctx else k
                if str(k).lower() in SENSITIVE_KEYS:
                    self.err(f"{path} 是敏感键名，编辑器拒绝导入")
                self.check_sensitive_keys(v, path)
        elif isinstance(obj, list):
            for i, v in enumerate(obj):
                self.check_sensitive_keys(v, f"{ctx}[{i}]")

    def check_seo(self, seo: Any, page_url: str, ctx: str) -> None:
        """编辑器 seo.validatePatch：标题后缀、关键词分隔、描述非空、外文页无中文。"""
        if not isinstance(seo, dict):
            self.err(f"{ctx} 必须是对象")
            return
        title = self.need(seo, "title", ctx)
        if title is not None:
            if not title.strip():
                self.err(f"{ctx}.title SEO 标题不能为空")
            elif not SEO_SUFFIX_RE.search(title):
                self.err(f"{ctx}.title 必须以 -华为云/_华为云/-HUAWEI CLOUD/_HUAWEI CLOUD 结尾: {title[:50]}")
            elif is_foreign_page(page_url) and has_han(title):
                self.err(f"{ctx}.title 外文页面标题不能包含中文字符: {title[:50]}")
        kw = self.need(seo, "keywords", ctx)
        if kw is not None:
            if not kw.strip():
                self.err(f"{ctx}.keywords SEO 关键词不能为空")
            else:
                items = kw.split(",")
                for i, item in enumerate(items):
                    if not item or item != item.strip():
                        self.err(f"{ctx}.keywords[{i}] 首尾不能有空格且不能为空")
                    elif not all(ch.isalnum() or ch == " " for ch in item):
                        self.err(f"{ctx}.keywords[{i}] 含非法字符（仅允许文字、数字、空格）: {item}")
        desc = self.need(seo, "description", ctx)
        if desc is not None and not desc.strip():
            self.err(f"{ctx}.description SEO 描述不能为空")

    def check_button_editor(self, b: Any, ctx: str) -> None:
        """编辑器 json-schema banner 按钮：非 dropdown 必须有 link。"""
        if not isinstance(b, dict):
            self.err(f"{ctx} 必须是对象")
            return
        for key in ("text", "link", "target", "type", "buttonMode"):
            if key in b and not isinstance(b[key], str):
                self.err(f"{ctx}.{key} 必须是字符串")
        if b.get("buttonMode") is not None and b.get("buttonMode") != "dropdown" and not str(b.get("link") or "").strip():
            self.err(f"{ctx} 非 dropdown 按钮必须填写跳转链接")

    def check_step_editor(self, st: Any, ctx: str) -> None:
        """编辑器 deployment 校验：sourceType 枚举 + remoteHtml 的 htmlUrl。"""
        if not isinstance(st, dict):
            self.err(f"{ctx} 必须是对象")
            return
        stype = st.get("sourceType") or "remoteHtml"
        if stype not in ("remoteHtml", "markdown"):
            self.err(f"{ctx}.sourceType 只能是 remoteHtml 或 markdown，实际 {stype!r}")
        if stype == "remoteHtml":
            html_url = st.get("htmlUrl") or ""
            ok = isinstance(html_url, str) and html_url.startswith(("http://", "https://"))
            if not ok:
                self.err(f"{ctx}.htmlUrl 必须是 http/https 地址")
        css = st.get("cssUrl") or ""
        if css and not (isinstance(css, str) and css.startswith(("http://", "https://"))):
            self.err(f"{ctx}.cssUrl 必须是 http/https 地址")

    def check_shortcuts_editor(self, shortcuts: Any, ctx: str) -> None:
        headings = {"deployPage": "title", "finishPage": "description", "browserNewTab": "title"}
        if not isinstance(shortcuts, dict):
            self.err(f"{ctx} 必须是对象")
            return
        for group, heading in headings.items():
            g = shortcuts.get(group)
            if g is None:
                continue
            path = f"{ctx}.{group}"
            if not isinstance(g, dict):
                self.err(f"{path} 必须是对象")
                continue
            if heading in g and not isinstance(g[heading], str):
                self.err(f"{path}.{heading} 必须是字符串")
            items = g.get("items")
            if items is None:
                continue
            if not isinstance(items, list):
                self.err(f"{path}.items 必须是数组")
                continue
            for i, it in enumerate(items):
                ipath = f"{path}.items[{i}]"
                if not isinstance(it, dict):
                    self.err(f"{ipath} 必须是对象")
                    continue
                for field in ("icon", "text", "url"):
                    if field in it and not isinstance(it[field], str):
                        self.err(f"{ipath}.{field} 必须是字符串")
                url = str(it.get("url") or "").strip()
                if url and not url.startswith(("http://", "https://")) and not INTERNAL_PATH_RE.match(url):
                    self.err(f"{ipath}.url 必须是 HTTP/HTTPS 地址或站内路径")

    # ---------------------------------------------------------------- wrapper
    def check_wrapper(self, data: dict, page_type: str, path: str) -> dict | None:
        if set(data.keys()) != set(REQUIRED_WRAPPER):
            extra = sorted(set(data.keys()) - set(REQUIRED_WRAPPER))
            missing = sorted(set(REQUIRED_WRAPPER) - set(data.keys()))
            if extra:
                self.err(f"{path}: 顶层只允许 {REQUIRED_WRAPPER} 四键，多出: {extra}")
            if missing:
                self.err(f"{path}: 缺少顶层键 {missing}")
        sv = data.get("schemaVersion")
        if sv != 1 or isinstance(sv, bool) or not isinstance(sv, int):
            self.err(f"{path}: schemaVersion 必须是数字 1，实际 {sv!r}（编辑器严格类型比较）")
        if data.get("pageType") != page_type:
            self.err(f"{path}: pageType 应为 {page_type}，实际 {data.get('pageType')!r}")
        self.check_page_url(data.get("pageUrl"), f"{path}.pageUrl")
        content = data.get("content")
        return content if isinstance(content, dict) else None

    # ---------------------------------------------------------------- detail
    def check_detail(self, data: dict, path: str) -> None:
        c = self.check_wrapper(data, "detail", path)
        if c is None:
            self.err(f"{path}: content 不是对象")
            return
        for key in REQUIRED_DETAIL:
            if key not in c:
                self.err(f"{path}.content 缺少 {key}")
        self.check_sensitive_keys(c, f"{path}.content")

        page_url = str(data.get("pageUrl") or "")
        self.check_seo(c.get("seo"), page_url, f"{path}.content.seo")

        nav = c.get("navigation") or {}
        items = nav.get("items")
        if not isinstance(items, list) or not items:
            self.err(f"{path}.navigation.items 必须是非空数组")
        else:
            if len(items) != 2:
                self.warn(f"{path}.navigation.items 通常为 2 项（第 2 项空占位），实际 {len(items)}")
            for i, it in enumerate(items):
                self.need(it, "name", f"{path}.navigation.items[{i}]", (str,))
                self.need(it, "isBlank", f"{path}.navigation.items[{i}]", bool)

        banner = c.get("banner") or {}
        self.need(banner, "title", f"{path}.banner")
        self.need(banner, "titleMb", f"{path}.banner")
        self.need(banner, "description", f"{path}.banner")
        self.need(banner, "targetAudience", f"{path}.banner")
        for group in ("buttons", "buttonsMb"):
            arr = banner.get(group)
            if not isinstance(arr, list):
                self.err(f"{path}.banner.{group} 必须是数组")
                continue
            if len(arr) > 2:
                self.err(f"{path}.banner.{group} 最多 2 个按钮（编辑器硬限制），实际 {len(arr)}")
            for i, b in enumerate(arr):
                self.check_button_editor(b, f"{path}.banner.{group}[{i}]")
        self.check_buttons(banner.get("buttons"), f"{path}.banner.buttons", allow_dropdown=True)
        self.check_buttons(banner.get("buttonsMb"), f"{path}.banner.buttonsMb", allow_dropdown=False)
        if isinstance(banner.get("buttons"), list):
            primaries = [b for b in banner["buttons"] if isinstance(b, dict) and b.get("type") == "primary"]
            if len(primaries) != 1:
                self.err(f"{path}.banner.buttons 应恰有 1 个 primary，实际 {len(primaries)}")

        cards = c.get("cards") or {}
        for group, lo, hi in (("scene", 2, 4), ("advantages", 3, 4), ("extensions", 0, 3)):
            arr = cards.get(group)
            if group not in cards or not isinstance(arr, list):
                self.err(f"{path}.cards.{group} 缺失或不是数组")
                continue
            if not (lo <= len(arr) <= hi):
                self.warn(f"{path}.cards.{group} 通常 {lo}-{hi} 项，实际 {len(arr)}")
            for i, card in enumerate(arr):
                self.need(card, "title", f"{path}.cards.{group}[{i}]")
                for key in ("title", "description"):
                    if key in card and not isinstance(card[key], str):
                        self.err(f"{path}.cards.{group}[{i}].{key} 必须是字符串")
                if isinstance(card.get("buttons"), list):
                    for j, b in enumerate(card["buttons"]):
                        for key in ("text", "link", "target"):
                            if key in b and not isinstance(b[key], str):
                                self.err(f"{path}.cards.{group}[{i}].buttons[{j}].{key} 必须是字符串")
                if group == "extensions":
                    btns = card.get("buttons")
                    if not isinstance(btns, list) or not btns:
                        self.err(f"{path}.cards.extensions[{i}] 缺少 buttons")
                    else:
                        self.check_url(btns[0].get("link", ""), f"{path}.cards.extensions[{i}].buttons[0].link")
                        if btns[0].get("text") != "查看详情":
                            self.warn(f"{path}.cards.extensions[{i}] 按钮文案应为 查看详情")

        arch = c.get("architecture") or {}
        self.need(arch, "title", f"{path}.architecture")
        tabs = arch.get("tabs")
        if not isinstance(tabs, list) or not tabs:
            self.err(f"{path}.architecture.tabs 必须是非空数组")
            return
        multi = len(tabs) > 1
        for i, tab in enumerate(tabs):
            ctx = f"{path}.architecture.tabs[{i}]"
            if multi and not (tab.get("tabTitle") or "").strip():
                self.err(f"{ctx}.tabTitle 多版本时必须填写")
            for key in ("tabTitle", "imageAlt", "descriptionTitle", "description", "price", "priceDescription", "duration"):
                if key in tab and not isinstance(tab[key], str):
                    self.err(f"{ctx}.{key} 必须是字符串")
            image = tab.get("image")
            if image is not None:
                if not isinstance(image, str):
                    self.err(f"{ctx}.image 必须是字符串或空")
                elif image and not image.startswith(("http://", "https://")):
                    self.err(f"{ctx}.image 必须是有效 URL 或空字符串")
                else:
                    self.check_url(image, f"{ctx}.image")
            if "button" in tab and not isinstance(tab.get("button"), dict):
                self.err(f"{ctx}.button 必须是对象")
            else:
                btn = tab.get("button") or {}
                for key in ("text", "link"):
                    if key in btn and not isinstance(btn[key], str):
                        self.err(f"{ctx}.button.{key} 必须是字符串")
            self.need(tab, "descriptionTitle", ctx)
            price = tab.get("price", "")
            if price and not PRICE_RE.match(price):
                self.err(f"{ctx}.price 格式错误: {price}")
            duration = tab.get("duration", "")
            if duration and not DURATION_RE.match(duration):
                self.err(f"{ctx}.duration 格式错误: {duration}")
            items = tab.get("items")
            if not isinstance(items, list) or not items:
                self.err(f"{ctx}.items 必须是非空数组")
            else:
                for j, it in enumerate(items):
                    t = self.need(it, "title", f"{ctx}.items[{j}]")
                    if t and not t.rstrip().endswith("："):
                        self.warn(f"{ctx}.items[{j}].title 建议以全角冒号结尾")
            btn = tab.get("button") or {}
            self.need(btn, "text", f"{ctx}.button")
            self.check_url(btn.get("link", ""), f"{ctx}.button.link")

    # ---------------------------------------------------------------- deploy
    def check_deployment(self, data: dict, path: str) -> None:
        c = self.check_wrapper(data, "deployment", path)
        if c is None:
            self.err(f"{path}: content 不是对象")
            return
        for key in REQUIRED_DEPLOY:
            if key not in c:
                self.err(f"{path}.content 缺少 {key}")
        self.check_sensitive_keys(c, f"{path}.content")

        page_url = str(data.get("pageUrl") or "")
        self.check_seo(c.get("seo"), page_url, f"{path}.content.seo")

        main = c.get("mainContent") or {}
        self.need(main, "title", f"{path}.mainContent")
        self.need(main, "launchTitle", f"{path}.mainContent")
        self.check_url(main.get("actionUrl", ""), f"{path}.mainContent.actionUrl")
        for key in ("noticeHtml", "estimateHtml"):
            if key not in main:
                self.err(f"{path}.mainContent 缺少 {key}")
            elif main.get(key) and not isinstance(main[key], str):
                self.err(f"{path}.mainContent.{key} 应为 HTML 字符串")

        nav = c.get("navbar") or {}
        crumbs = nav.get("breadcrumbs")
        if not isinstance(crumbs, list) or len(crumbs) != 3:
            self.err(f"{path}.navbar.breadcrumbs 必须为 3 项")
        else:
            if crumbs[0].get("text") != "解决方案实践":
                self.warn(f"{path}.navbar.breadcrumbs[0] 建议为 解决方案实践")
            if crumbs[2].get("text") not in ("在线部署", "免费试用"):
                self.warn(f"{path}.navbar.breadcrumbs[2] 应为 在线部署/免费试用，实际 {crumbs[2].get('text')!r}")
            for i, cr in enumerate(crumbs):
                self.need(cr, "text", f"{path}.navbar.breadcrumbs[{i}]")
        self.need(nav.get("rightAction") or {}, "text", f"{path}.navbar.rightAction")

        sidebar = c.get("sidebar") or {}
        self.need(sidebar, "title", f"{path}.sidebar")
        steps = sidebar.get("steps")
        if not isinstance(steps, list) or not steps:
            self.err(f"{path}.sidebar.steps 必须是非空数组")
        else:
            if len(steps) != 5:
                self.err(f"{path}.sidebar.steps 必须恰好 5 步（编辑器硬限制），实际 {len(steps)}")
            for i, st in enumerate(steps):
                ctx = f"{path}.sidebar.steps[{i}]"
                self.need(st, "title", ctx)
                self.check_step_editor(st, ctx)
                self.check_url(st.get("htmlUrl", ""), f"{ctx}.htmlUrl")
                if st.get("sourceType") != "remoteHtml":
                    self.warn(f"{ctx}.sourceType 应为 remoteHtml")
                if not (st.get("markdownContent") or "").strip():
                    self.warn(f"{ctx}.markdownContent 为空（文档缺失时允许）")
        if not isinstance(sidebar.get("showToc"), bool):
            self.err(f"{path}.sidebar.showToc 应为布尔值")

        mobile = c.get("mobile") or {}
        self.need(mobile.get("breadcrumb") or {}, "text", f"{path}.mobile.breadcrumb")
        self.check_url(mobile.get("linkUrl", ""), f"{path}.mobile.linkUrl")

        sc = c.get("shortcuts")
        if sc is not None:
            self.check_shortcuts_editor(sc, f"{path}.content.shortcuts")
        sc = sc or {}
        for group in ("deployPage", "finishPage", "browserNewTab"):
            g = sc.get(group)
            if not isinstance(g, dict):
                self.err(f"{path}.shortcuts.{group} 缺失")
                continue
            items = g.get("items")
            if not isinstance(items, list) or not items:
                self.err(f"{path}.shortcuts.{group}.items 必须是非空数组")
                continue
            for i, it in enumerate(items):
                ctx = f"{path}.shortcuts.{group}.items[{i}]"
                text = self.need(it, "text", ctx)
                self.check_url(it.get("url", ""), f"{ctx}.url")
                if not (it.get("icon") or "").strip():
                    self.warn(f"{ctx}.icon 为空")
                elif not it["icon"].startswith("https://"):
                    self.err(f"{ctx}.icon 不是 https URL")
                if text and self.catalog and not self.catalog_hit(text):
                    self.warn(f"{ctx}.text 不在产品目录中: {text}")

    def catalog_hit(self, text: str) -> bool:
        key = unicodedata.normalize("NFKC", text).strip().rstrip("：:")
        key = re.sub(r"[\s\u3000]+", "", key)
        for name, entry in self.catalog.items():
            names = [entry.get("name", ""), *entry.get("aliases", []), name]
            if key in {re.sub(r"[\s\u3000]+", "", unicodedata.normalize("NFKC", n).strip()) for n in names if n}:
                return True
        return False

    # ---------------------------------------------------------------- buttons
    def check_buttons(self, buttons: Any, ctx: str, allow_dropdown: bool) -> None:
        if not isinstance(buttons, list) or not buttons:
            self.err(f"{ctx} 必须是非空数组")
            return
        for i, b in enumerate(buttons):
            c = f"{ctx}[{i}]"
            self.need(b, "text", c)
            self.check_url(b.get("link", ""), f"{c}.link")
            if b.get("type") not in ("primary", "secondary"):
                self.err(f"{c}.type 必须是 primary/secondary")
            mode = b.get("buttonMode")
            if mode not in ("link", "dropdown"):
                self.err(f"{c}.buttonMode 必须是 link/dropdown")
            if mode == "dropdown":
                if not allow_dropdown:
                    self.err(f"{c} 移动端不允许 dropdown")
                items = b.get("dropdownItems")
                if not isinstance(items, list) or len(items) < 2:
                    self.err(f"{c}.dropdownItems 至少 2 项")
                else:
                    for j, d in enumerate(items):
                        self.need(d, "text", f"{c}.dropdownItems[{j}]")
                        self.check_url(d.get("link", ""), f"{c}.dropdownItems[{j}].link")


# ---------------------------------------------------------------- index 对齐
def load_index_entry(index_path: str, solution_id: str) -> dict | None:
    try:
        idx = json.load(open(index_path, encoding="utf-8"))
    except Exception as e:
        print(f"无法读取 index: {e}", file=sys.stderr)
        return None
    for sol in idx.get("solutions", []):
        if os.path.splitext(os.path.basename(sol.get("detailJson", "")))[0] == solution_id:
            return {**sol, "_directoryUrl": idx.get("directoryUrl", ""), "_capturedOn": idx.get("capturedOn", "")}
    return None


def check_alignment(chk: Checker, detail: dict, deployments: list[dict], entry: dict) -> None:
    dc = detail.get("content") or {}
    banner_title = ((dc.get("banner") or {}).get("title") or "").strip()
    if detail.get("pageUrl", "").rstrip("/") != (entry.get("detailUrl") or "").rstrip("/"):
        chk.err(f"detail.pageUrl 与 index.detailUrl 不一致: {detail.get('pageUrl')}")

    tabs = (dc.get("architecture") or {}).get("tabs") or []
    multi = len(tabs) > 1
    tab_links = [(t.get("button") or {}).get("link", "") for t in tabs]

    expected = {d.get("url", "").rstrip("/"): d for d in entry.get("deployments", [])}
    got = {d.get("pageUrl", "").rstrip("/"): d for d in deployments}
    for url in expected:
        if url not in got:
            chk.warn(f"index 中的部署页未生成: {url}")

    for url, dep in got.items():
        if url not in expected:
            chk.err(f"生成多出的部署页不在 index 中: {url}")
            continue
        manual = expected[url].get("manualDocuments") or []
        dc_dep = dep.get("content") or {}
        steps = ((dc_dep.get("sidebar") or {}).get("steps") or [])
        got_titles = [s.get("title", "") for s in steps]
        want_titles = [m.get("title", "") for m in manual]
        if want_titles and got_titles != want_titles:
            chk.err(f"{url}: steps 标题与 index.manualDocuments 不一致: {got_titles} != {want_titles}")
        got_urls = [s.get("htmlUrl", "") for s in steps]
        want_urls = [m.get("url", "") for m in manual if m.get("url")]
        if want_urls and got_urls[: len(want_urls)] != want_urls:
            chk.err(f"{url}: steps[].htmlUrl 与 index.manualDocuments 不一致")
        crumbs = ((dc_dep.get("navbar") or {}).get("breadcrumbs") or [])
        if len(crumbs) == 3 and banner_title and crumbs[1].get("text", "").strip() != banner_title:
            chk.err(f"{url}: breadcrumbs[1] 应等于 detail banner.title（{banner_title!r}）")
        if ((dc_dep.get("mobile") or {}).get("linkUrl") or "").rstrip("/") != (entry.get("detailUrl") or "").rstrip("/"):
            chk.err(f"{url}: mobile.linkUrl 应等于 index.detailUrl")

    if multi:
        for i, t in enumerate(tabs):
            if t.get("button", {}).get("link") and t["button"]["link"] not in expected:
                chk.err(f"architecture.tabs[{i}].button.link 不在 index 部署页列表中: {t['button']['link']}")
    else:
        if tab_links and tab_links[0] and expected and tab_links[0].rstrip("/") not in expected:
            chk.warn(f"architecture.tabs[0].button.link 不在 index 部署页列表中: {tab_links[0]}")


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--detail", default=None)
    ap.add_argument("--deployment", action="append", default=[])
    ap.add_argument("--index", default=None)
    ap.add_argument("--solution-id", default=None)
    ap.add_argument("--catalog", default=None)
    ap.add_argument("--strict", action="store_true", help="WARN 也视为失败")
    args = ap.parse_args()

    catalog = None
    if args.catalog and os.path.exists(args.catalog):
        catalog = json.load(open(args.catalog, encoding="utf-8")).get("products", {})

    chk = Checker(catalog, args.strict)
    detail = None

    if args.detail:
        if not os.path.exists(args.detail):
            print(f"ERROR: 找不到 {args.detail}")
            return 1
        detail = json.load(open(args.detail, encoding="utf-8"))
        chk.check_detail(detail, args.detail)
    else:
        chk.err("未提供 --detail")

    deployments = []
    paths = list(args.deployment)
    for pattern in list(paths):
        if any(ch in pattern for ch in "*?["):
            paths.remove(pattern)
            paths.extend(sorted(glob.glob(pattern)))
    if not paths:
        chk.warn("未提供 --deployment（仅校验详情页）")
    for p in paths:
        try:
            data = json.load(open(p, encoding="utf-8"))
        except Exception as e:
            chk.err(f"{p}: JSON 解析失败 {e}")
            continue
        deployments.append(data)
        chk.check_deployment(data, p)

    if args.index and args.solution_id:
        entry = load_index_entry(args.index, args.solution_id)
        if not entry:
            chk.err(f"index 中找不到 solution: {args.solution_id}")
        elif detail is not None:
            check_alignment(chk, detail, deployments, entry)

    if detail is not None:
        chk.check_placeholders(detail, "detail")
    for d, p in zip(deployments, paths):
        chk.check_placeholders(d, p)

    for w in chk.warns:
        print(f"WARN  {w}")
    for e in chk.errors:
        print(f"ERROR {e}")
    print(f"\n{len(chk.errors)} error(s), {len(chk.warns)} warning(s)")
    failed = bool(chk.errors) or (args.strict and bool(chk.warns))
    return 1 if failed else 0


if __name__ == "__main__":
    raise SystemExit(main())
