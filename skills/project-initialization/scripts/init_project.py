#!/usr/bin/env python3
"""初始化华为云解决方案项目的最小工作区。"""

from __future__ import annotations

import argparse
import re
import shutil
import sys
from dataclasses import dataclass
from pathlib import Path
from urllib.parse import urlparse


SITE_ALIASES = {
    "中国站": "中国站",
    "中国": "中国站",
    "china": "中国站",
    "国际站": "国际站",
    "国际": "国际站",
    "international": "国际站",
}

SITE_DIRS = {
    "中国站": "china",
    "国际站": "intl",
}


@dataclass(frozen=True)
class ProjectAnswers:
    """初始化项目所需的最小信息。"""

    name: str
    name_en: str
    scenario_level_1: str
    site: str
    region: str
    references: tuple[str, ...] = ()


def _yaml_string(value: str) -> str:
    escaped = value.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n")
    return f'"{escaped}"'


def normalize_project_slug(name_en: str) -> str:
    """把英文方案名转换为安全的项目目录名。"""
    slug = re.sub(r"[^A-Za-z0-9]+", "-", name_en.strip()).strip("-").lower()
    if not slug or not re.fullmatch(r"[a-z][a-z0-9]*(?:-[a-z0-9]+)*", slug):
        raise ValueError("方案名英文必须包含以字母开头的英文或数字内容。")
    return slug


def normalize_site(site: str) -> str:
    key = site.strip()
    try:
        return SITE_ALIASES[key] if key in SITE_ALIASES else SITE_ALIASES[key.lower()]
    except KeyError as exc:
        raise ValueError("上线站点只能是中国站或国际站。") from exc


def _required(prompt: str, input_fn=input) -> str:
    value = input_fn(prompt).strip()
    if not value:
        raise ValueError(f"{prompt.strip()}不能为空。")
    return value


def collect_answers(input_fn=input) -> ProjectAnswers:
    """按固定顺序向用户收集初始化信息。"""
    name = _required("方案名：", input_fn)
    name_en = _required("方案名英文：", input_fn)
    scenario = _required("一级场景：", input_fn)
    site = normalize_site(_required("上线站点（中国站/国际站）：", input_fn))
    region = _required("上线地区（例如北京四）：", input_fn)
    references_text = input_fn("参考资料（可选，多个用逗号分隔）：").strip()
    references = tuple(item.strip() for item in references_text.split(",") if item.strip())
    return ProjectAnswers(name, name_en, scenario, site, region, references)


def confirm_answers(answers: ProjectAnswers, input_fn=input) -> bool:
    """展示已收集信息，并要求用户确认后再创建项目。"""
    print("\n请确认项目初始化信息：")
    print(f"方案名：{answers.name}")
    print(f"方案名英文：{answers.name_en}")
    print(f"一级场景：{answers.scenario_level_1}")
    print(f"上线站点：{answers.site}")
    print(f"上线地区：{answers.region}")
    print(f"参考资料：{', '.join(answers.references) if answers.references else '无'}")
    return input_fn("确认以上信息并创建项目？（Y/n）：").strip().lower() in {"", "y", "yes"}


def _is_url(value: str) -> bool:
    parsed = urlparse(value)
    return parsed.scheme in {"http", "https"} and bool(parsed.netloc)


def _write_metadata(project_dir: Path, answers: ProjectAnswers) -> None:
    lines = [
        f"name: {_yaml_string(answers.name)}",
        f"name_en: {_yaml_string(answers.name_en)}",
        f"scenario_level_1: {_yaml_string(answers.scenario_level_1)}",
        f"site: {_yaml_string(answers.site)}",
        f"region: {_yaml_string(answers.region)}",
        "references:",
    ]
    lines.extend(f"  - {_yaml_string(reference)}" for reference in answers.references)
    (project_dir / "project.yaml").write_text("\n".join(lines) + "\n", encoding="utf-8")

    requirements = [
        "# 项目需求",
        "",
        f"- 方案名：{answers.name}",
        f"- 方案名英文：{answers.name_en}",
        f"- 一级场景：{answers.scenario_level_1}",
        f"- 上线站点：{answers.site}",
        f"- 上线地区：{answers.region}",
        "",
        "## 参考资料",
        "",
    ]
    requirements.extend(f"- {reference}" for reference in answers.references)
    (project_dir / "materials" / "requirements.md").write_text(
        "\n".join(requirements) + "\n", encoding="utf-8"
    )


def _copy_local_references(project_dir: Path, references: tuple[str, ...]) -> None:
    local_references = [Path(item).expanduser() for item in references if not _is_url(item)]
    if not local_references:
        return
    source_dir = project_dir / "materials" / "sources"
    source_dir.mkdir(parents=True, exist_ok=True)
    for source in local_references:
        if not source.exists():
            raise FileNotFoundError(f"参考资料不存在：{source}")
        destination = source_dir / source.name
        if source.is_dir():
            shutil.copytree(source, destination)
        else:
            shutil.copy2(source, destination)


def initialize_project(root: Path, answers: ProjectAnswers) -> Path:
    """创建项目目录并写入最小初始化资产。"""
    slug = normalize_project_slug(answers.name_en)
    project_dir = root / "projects" / slug
    if project_dir.exists():
        raise FileExistsError(f"项目已存在：{project_dir}")
    project_dir.mkdir(parents=True)
    (project_dir / "materials").mkdir()
    # 按站点创建目录，站内按上线地区的区域标识分子目录，后续阶段写入
    site_dir = project_dir / SITE_DIRS[answers.site]
    site_dir.mkdir()
    try:
        _write_metadata(project_dir, answers)
        _copy_local_references(project_dir, answers.references)
    except Exception:
        shutil.rmtree(project_dir)
        raise
    return project_dir


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(description="初始化华为云解决方案项目")
    parser.add_argument("--root", type=Path, default=Path.cwd(), help="devkit 根目录")
    parser.add_argument("--name", help="方案名")
    parser.add_argument("--name-en", help="方案名英文")
    parser.add_argument("--scenario", help="一级场景")
    parser.add_argument("--site", help="上线站点")
    parser.add_argument("--region", help="上线地区")
    parser.add_argument("--reference", action="append", default=[], help="参考资料，可重复")
    return parser


def main(argv: list[str] | None = None) -> int:
    args = build_parser().parse_args(argv)
    try:
        provided = [args.name, args.name_en, args.scenario, args.site, args.region]
        if any(value is not None for value in provided):
            if not all(value for value in provided):
                raise ValueError("使用命令行参数时，五项必填信息必须全部提供。")
            answers = ProjectAnswers(
                args.name.strip(),
                args.name_en.strip(),
                args.scenario.strip(),
                normalize_site(args.site),
                args.region.strip(),
                tuple(reference.strip() for reference in args.reference if reference.strip()),
            )
        else:
            answers = collect_answers()
            if not confirm_answers(answers):
                print("已取消项目初始化。")
                return 0
        project_dir = initialize_project(args.root.resolve(), answers)
    except (ValueError, FileExistsError, FileNotFoundError) as exc:
        print(f"初始化失败：{exc}", file=sys.stderr)
        return 1
    print(f"项目已初始化：{project_dir}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
