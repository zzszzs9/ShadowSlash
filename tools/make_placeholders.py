#!/usr/bin/env python3
"""灰盒占位图生成器

目的：为许可不允许公开再分发的素材生成同路径、同尺寸的几何占位图，
使公开仓库在不携带受限原图的情况下仍可正常运行与通过冒烟测试。
本脚本仅读取原图宽高，不复制原图像素或轮廓。

用法：
  1) 创建清单文件 restricted_files.txt（每行一个相对路径，如 assets/sprites/boss_idle.png）
  2) 默认试运行（不修改任何文件）：
       python3 tools/make_placeholders.py restricted_files.txt
  3) 确认无误后执行替换，原图自动备份到已被 .gitignore 忽略的 assets_private/：
       python3 tools/make_placeholders.py restricted_files.txt --apply --backup assets_private
"""
import argparse
import hashlib
import shutil
import sys
from pathlib import Path
from PIL import Image, ImageDraw

PALETTE = {
    "player": (74, 144, 226),
    "boss": (214, 69, 65),
    "enemy": (155, 89, 182),
}


def color_for(name: str) -> tuple[int, int, int]:
    for k, c in PALETTE.items():
        if name.startswith(k):
            return c
    h = int(hashlib.md5(name.encode("utf-8")).hexdigest()[:6], 16)
    return (80 + h % 120, 80 + (h >> 8) % 120, 80 + (h >> 16) % 120)


def make_placeholder(size: tuple[int, int], name: str) -> Image.Image:
    w, h = size
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    mx, my = max(1, w // 6), max(1, h // 8)
    box = (mx, my, max(mx + 1, w - mx - 1), max(my + 1, h - my - 1))
    c = color_for(name)
    d.rounded_rectangle(
        box,
        radius=max(1, min(w, h) // 10),
        fill=c + (200,),
        outline=(255, 255, 255, 230),
    )
    d.line((box[0], box[1], box[2], box[3]), fill=(255, 255, 255, 160))
    d.line((box[0], box[3], box[2], box[1]), fill=(255, 255, 255, 160))
    if w >= 48 and h >= 24:
        d.text((box[0] + 2, box[1] + 2), "PLACEHOLDER", fill=(255, 255, 255, 255))
    return im


def main() -> int:
    ap = argparse.ArgumentParser(description="为受限素材生成同尺寸灰盒占位图（默认试运行）")
    ap.add_argument("list_file", help="每行一个相对路径的受限素材清单")
    ap.add_argument("--apply", action="store_true", help="真正执行移动与写入；默认仅试运行")
    ap.add_argument("--backup", default="assets_private", help="原文件备份目录（已被 .gitignore 忽略）")
    args = ap.parse_args()

    paths = [
        line.strip()
        for line in Path(args.list_file).read_text(encoding="utf-8").splitlines()
        if line.strip() and not line.strip().startswith("#")
    ]
    missing = [p for p in paths if not Path(p).exists()]
    for p in missing:
        print(f"缺失: {p}", file=sys.stderr)

    ok = 0
    for p in paths:
        src = Path(p)
        if not src.exists():
            continue
        with Image.open(src) as im:
            size = im.size
        print(("写入 " if args.apply else "试运行 ") + f"{p}  {size[0]}x{size[1]}")
        if args.apply:
            dst = Path(args.backup) / p
            dst.parent.mkdir(parents=True, exist_ok=True)
            shutil.move(str(src), str(dst))
            make_placeholder(size, src.stem).save(src)
        ok += 1

    suffix = "" if args.apply else "（试运行，未改动任何文件；加 --apply 才会写入）"
    print(f"共处理 {ok} 个文件，缺失 {len(missing)} 个。{suffix}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
