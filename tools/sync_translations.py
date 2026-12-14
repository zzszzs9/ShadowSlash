#!/usr/bin/env python3
"""多语言翻译表同步与校验工具

从 scripts/data/loc_data.gd 中的 STRINGS 导出标准 GNU gettext 文件：
  - locale/messages.pot（翻译模板）
  - locale/zh.po（简体中文）
  - locale/en.po（英文）

同时校验中英文键集合一致性与 printf 占位符（%s/%d/%f 等）数量一致。
用法：
  python3 tools/sync_translations.py          # 生成/更新 .pot 与 .po 并校验
  python3 tools/sync_translations.py --check  # 仅校验，不写入文件
"""
import argparse
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LOC_GD = os.path.join(ROOT, "scripts", "data", "loc_data.gd")
LOCALE_DIR = os.path.join(ROOT, "locale")

ENTRY_RE = re.compile(
    r'^\s*"([^"]+)"\s*:\s*\{\s*"zh"\s*:\s*"((?:[^"\\]|\\.)*)"\s*,\s*"en"\s*:\s*"((?:[^"\\]|\\.)*)"\s*\}\s*,?\s*$'
)
FMT_RE = re.compile(r'%(?!%)[+\- #0-9.]*[sdiuxXocfFeEgG]')


def parse_loc_data() -> list[tuple[str, str, str]]:
    entries: list[tuple[str, str, str]] = []
    seen: set[str] = set()
    with open(LOC_GD, encoding="utf-8") as f:
        for lineno, line in enumerate(f, 1):
            m = ENTRY_RE.match(line)
            if m:
                key, zh, en = m.group(1), m.group(2), m.group(3)
                if key in seen:
                    raise ValueError(f"Duplicate LocData key '{key}' at line {lineno}")
                seen.add(key)
                entries.append((key, zh, en))
    return entries


def validate_entries(entries: list[tuple[str, str, str]]) -> list[str]:
    errs: list[str] = []
    for key, zh, en in entries:
        if not zh.strip():
            errs.append(f"Empty zh translation for key '{key}'")
        if not en.strip():
            errs.append(f"Empty en translation for key '{key}'")
        zh_fmts = FMT_RE.findall(zh)
        en_fmts = FMT_RE.findall(en)
        if len(zh_fmts) != len(en_fmts):
            errs.append(f"Format specifier count mismatch for '{key}': zh={zh_fmts} vs en={en_fmts}")
    return errs


def render_po(entries: list[tuple[str, str, str]], lang: str | None) -> str:
    header = [
        '# ShadowSlash Localization Catalog',
        '# Generated from scripts/data/loc_data.gd by tools/sync_translations.py',
        'msgid ""',
        'msgstr ""',
        '"Project-Id-Version: ShadowSlash\\n"',
        '"MIME-Version: 1.0\\n"',
        '"Content-Type: text/plain; charset=UTF-8\\n"',
        '"Content-Transfer-Encoding: 8bit\\n"',
    ]
    if lang:
        header.append(f'"Language: {lang}\\n"')
    lines = ["\n".join(header), ""]
    for key, zh, en in entries:
        val = "" if lang is None else (zh if lang == "zh" else en)
        lines.append(f'msgid "{key}"')
        lines.append(f'msgstr "{val}"')
        lines.append("")
    return "\n".join(lines)


def main() -> int:
    ap = argparse.ArgumentParser(description="同步并校验 ShadowSlash 的 .pot/.po 翻译表")
    ap.add_argument("--check", action="store_true", help="仅校验不写入文件")
    args = ap.parse_args()

    entries = parse_loc_data()
    if not entries:
        print("ERROR: No STRINGS entries found in scripts/data/loc_data.gd", file=sys.stderr)
        return 1

    errs = validate_entries(entries)
    if errs:
        for e in errs:
            print("ERROR:", e, file=sys.stderr)
        return 1

    targets = [
        (os.path.join(LOCALE_DIR, "messages.pot"), render_po(entries, None)),
        (os.path.join(LOCALE_DIR, "zh.po"), render_po(entries, "zh")),
        (os.path.join(LOCALE_DIR, "en.po"), render_po(entries, "en")),
    ]

    if args.check:
        for path, expected in targets:
            if not os.path.exists(path):
                print(f"ERROR: Missing translation catalog: {os.path.relpath(path, ROOT)}", file=sys.stderr)
                return 1
            actual = open(path, encoding="utf-8").read()
            if actual != expected:
                print(f"ERROR: Out-of-sync translation catalog: {os.path.relpath(path, ROOT)} (run python3 tools/sync_translations.py)", file=sys.stderr)
                return 1
        print(f"I18N CHECK PASSED: {len(entries)} keys synced across messages.pot / zh.po / en.po.")
        return 0

    os.makedirs(LOCALE_DIR, exist_ok=True)
    for path, content in targets:
        with open(path, "w", encoding="utf-8", newline="\n") as f:
            f.write(content)
    print(f"I18N SYNCED: {len(entries)} keys exported to locale/messages.pot, locale/zh.po, locale/en.po.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
