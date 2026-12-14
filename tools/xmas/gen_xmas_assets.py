#!/usr/bin/env python3
"""Procedural Krampus-Gothic Christmas pixel art generator for ShadowSlash.
Zero AI art — pure deterministic Pillow pixel drawing & palette transforms."""
import math
import os
import random
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
SPR_DIR = ROOT / "assets" / "sprites"
OUT_DIR = SPR_DIR / "xmas"
OUT_DIR.mkdir(parents=True, exist_ok=True)

# 12-Color Krampus Gothic Palette
C_NIGHT   = (11, 14, 26, 255)
C_STONE   = (26, 34, 56, 255)
C_STONE_L = (44, 58, 86, 255)
C_ICE_D   = (94, 120, 153, 255)
C_SNOW    = (216, 236, 255, 255)
C_SNOW_S  = (154, 184, 217, 255)
C_CRIM_D  = (90, 15, 29, 255)
C_CRIM    = (200, 29, 58, 255)
C_BONE    = (184, 176, 160, 255)
C_GOLD    = (212, 162, 58, 255)
C_AURORA  = (60, 232, 216, 255)
C_VIOLET  = (90, 42, 110, 255)
C_HOLLY   = (38, 108, 68, 255)
C_TRANS   = (0, 0, 0, 0)


def px(img: Image.Image, x: int, y: int, col: tuple[int, int, int, int]) -> None:
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((x, y), col)


def gen_tile_stone() -> None:
    base = Image.open(SPR_DIR / "tile_stone.png").convert("RGBA")
    out = Image.new("RGBA", base.size, C_TRANS)
    for y in range(base.height):
        for x in range(base.width):
            r, g, b, a = base.getpixel((x, y))
            if a == 0:
                continue
            # Shift stone toward cold winter slate-indigo
            nr = max(8, min(255, int(r * 0.72 + 4)))
            ng = max(10, min(255, int(g * 0.80 + 10)))
            nb = max(18, min(255, int(b * 1.05 + 22)))
            out.putpixel((x, y), (nr, ng, nb, a))
    # Add wavy 3-5px pixel snow cap on top
    snow_heights = [3, 4, 4, 5, 4, 3, 3, 4, 5, 5, 4, 3, 3, 4, 4, 3]
    for x in range(out.width):
        h = snow_heights[(x // 2) % len(snow_heights)]
        for y in range(h):
            col = C_SNOW if y < h - 1 else C_SNOW_S
            px(out, x, y, col)
        px(out, x, h, C_ICE_D)
    # Subtle ice glints in stone mortar
    for gx, gy in [(6, 14), (19, 12), (26, 22), (10, 26)]:
        px(out, gx, gy, C_ICE_D)
    out.save(OUT_DIR / "tile_stone_xmas.png")


def gen_tile_platform() -> None:
    base = Image.open(SPR_DIR / "tile_platform.png").convert("RGBA")
    out = Image.new("RGBA", base.size, C_TRANS)
    for y in range(base.height):
        for x in range(base.width):
            r, g, b, a = base.getpixel((x, y))
            if a == 0:
                continue
            out.putpixel((x, y), (int(r * 0.72), int(g * 0.84 + 8), min(255, int(b * 1.10 + 18)), a))
    # 2px snow cap
    for x in range(out.width):
        px(out, x, 0, C_SNOW)
        px(out, x, 1, C_SNOW_S if (x % 3 == 0) else C_SNOW)
    # Hanging pixel icicles at bottom edge
    icicle_x = [3, 9, 15, 22, 28]
    icicle_h = [3, 2, 4, 2, 3]
    for ix, ih in zip(icicle_x, icicle_h):
        for dy in range(ih):
            y = out.height - 1 - (ih - 1 - dy)
            px(out, ix, y, C_SNOW if dy == ih - 1 else C_ICE_D)
            if dy == 0 and ix + 1 < out.width:
                px(out, ix + 1, y, C_SNOW_S)
    out.save(OUT_DIR / "tile_platform_xmas.png")


def gen_candycane_torch() -> None:
    img = Image.new("RGBA", (16, 24), C_TRANS)
    # Candy cane diagonal striped shaft (x=6..9, y=10..22)
    for y in range(10, 23):
        for x in range(6, 10):
            if x in (6, 9):
                px(img, x, y, C_NIGHT)
            else:
                stripe = ((x + y) // 2) % 2 == 0
                px(img, x, y, C_CRIM if stripe else C_BONE)
    # Iron bracket & bowl (y=7..10)
    for x in range(4, 12):
        px(img, x, 9, C_STONE_L)
        px(img, x, 10, C_NIGHT)
    for x in range(5, 11):
        px(img, x, 8, C_GOLD)
    # Frost-gold flame (y=2..7)
    flame_pts = [
        (7, 2, C_SNOW), (8, 2, C_SNOW),
        (6, 3, C_GOLD), (7, 3, C_SNOW), (8, 3, C_GOLD), (9, 3, C_GOLD),
        (5, 4, C_CRIM), (6, 4, C_GOLD), (7, 4, C_SNOW), (8, 4, C_SNOW), (9, 4, C_GOLD), (10, 4, C_CRIM),
        (5, 5, C_CRIM), (6, 5, C_GOLD), (7, 5, C_GOLD), (8, 5, C_GOLD), (9, 5, C_CRIM), (10, 5, C_CRIM),
        (6, 6, C_CRIM), (7, 6, C_GOLD), (8, 6, C_GOLD), (9, 6, C_CRIM),
        (6, 7, C_CRIM_D), (7, 7, C_CRIM), (8, 7, C_CRIM), (9, 7, C_CRIM_D),
    ]
    for fx, fy, fc in flame_pts:
        px(img, fx, fy, fc)
    img.save(OUT_DIR / "prop_candycane_torch.png")


def gen_gift_chest() -> None:
    img = Image.new("RGBA", (32, 40), C_TRANS)
    d = ImageDraw.Draw(img)
    # Stone pedestal base (y=32..39)
    d.rectangle([3, 33, 28, 39], fill=C_STONE, outline=C_NIGHT)
    d.rectangle([5, 31, 26, 33], fill=C_STONE_L, outline=C_NIGHT)
    # Snow on pedestal corners
    for x in range(4, 9):
        px(img, x, 32, C_SNOW)
    for x in range(23, 28):
        px(img, x, 32, C_SNOW)
    # Obsidian gift chest body (y=12..30)
    d.rectangle([6, 13, 25, 30], fill=C_NIGHT, outline=C_STONE_L)
    d.rectangle([7, 14, 24, 29], fill=C_STONE)
    # Lid overhanging slightly (y=10..14)
    d.rectangle([5, 10, 26, 14], fill=C_STONE_L, outline=C_NIGHT)
    # Crimson ribbon cross
    d.rectangle([14, 10, 17, 30], fill=C_CRIM)
    d.rectangle([6, 20, 25, 22], fill=C_CRIM)
    # Highlight on ribbon
    d.line([15, 11, 15, 29], fill=(245, 86, 108, 255))
    # Gold Krampus bell clasp
    d.rectangle([14, 19, 17, 23], fill=C_GOLD, outline=C_NIGHT)
    px(img, 15, 20, C_SNOW)
    # Pixel bow on top (y=4..10)
    bow_pts = [
        (11, 6), (12, 5), (13, 5), (14, 7), (12, 8), (11, 8), (10, 7),
        (20, 6), (19, 5), (18, 5), (17, 7), (19, 8), (20, 8), (21, 7),
        (15, 8), (16, 8), (15, 9), (16, 9),
    ]
    for bx, by in bow_pts:
        px(img, bx, by, C_CRIM)
    px(img, 12, 6, C_GOLD)
    px(img, 19, 6, C_GOLD)
    img.save(OUT_DIR / "prop_gift_chest.png")


def gen_gift_box_interactive() -> None:
    """24x24 crisp gothic surprise gift box for in-room interactive hazard."""
    img = Image.new("RGBA", (24, 24), C_TRANS)
    d = ImageDraw.Draw(img)
    # Box body
    d.rectangle([3, 8, 20, 22], fill=C_CRIM_D, outline=C_NIGHT)
    d.rectangle([4, 9, 19, 21], fill=C_CRIM)
    # Lid
    d.rectangle([2, 6, 21, 9], fill=C_CRIM, outline=C_NIGHT)
    # Gold ribbon cross
    d.rectangle([10, 6, 13, 22], fill=C_GOLD)
    d.rectangle([3, 13, 20, 15], fill=C_GOLD)
    px(img, 11, 7, C_SNOW)
    px(img, 11, 14, C_SNOW)
    # Bow
    for bx, by in [(8, 3), (9, 2), (10, 4), (7, 4), (15, 3), (14, 2), (13, 4), (16, 4), (11, 5), (12, 5)]:
        px(img, bx, by, C_GOLD)
    img.save(OUT_DIR / "prop_gift_box.png")


def gen_bone_tree() -> None:
    """48x72 Krampus-Gothic bone Christmas tree with crimson baubles & frost star."""
    img = Image.new("RGBA", (48, 72), C_TRANS)
    d = ImageDraw.Draw(img)
    cx = 24
    # Trunk (bone/obsidian)
    d.rectangle([cx - 3, 56, cx + 3, 70], fill=C_STONE, outline=C_NIGHT)
    d.line([cx - 1, 57, cx - 1, 69], fill=C_BONE)
    # 5 jagged dark evergreen + bone-frost bough tiers
    tiers = [
        (56, 20),
        (46, 17),
        (36, 14),
        (26, 10),
        (17, 6),
    ]
    for ty, half_w in tiers:
        poly = [(cx, ty - 11), (cx - half_w, ty), (cx - half_w + 4, ty + 2), (cx + half_w - 4, ty + 2), (cx + half_w, ty)]
        d.polygon(poly, fill=(22, 42, 44, 255), outline=C_NIGHT)
        # Snow/bone rim along top edges
        for step in range(half_w):
            sx_l = cx - step
            sx_r = cx + step
            sy = ty - 11 + int(step * 11 / max(1, half_w))
            if step % 2 == 0:
                px(img, sx_l, sy, C_BONE if step % 4 == 0 else C_SNOW_S)
                px(img, sx_r, sy, C_BONE if step % 4 == 0 else C_SNOW_S)
    # Crimson crystal baubles & gold bone bells
    ornaments = [
        (cx - 10, 53, C_CRIM), (cx + 9, 52, C_GOLD), (cx, 54, C_CRIM),
        (cx - 8, 43, C_GOLD), (cx + 7, 44, C_CRIM),
        (cx - 5, 33, C_CRIM), (cx + 6, 34, C_GOLD),
        (cx - 2, 24, C_GOLD), (cx + 3, 23, C_CRIM),
    ]
    for ox, oy, oc in ornaments:
        d.rectangle([ox - 1, oy - 1, ox + 1, oy + 1], fill=oc, outline=C_NIGHT)
        px(img, ox, oy - 1, C_SNOW)
    # Inverted frost star at top (y=3..11)
    star_pts = [(cx, 3), (cx, 4), (cx, 5), (cx, 6), (cx, 7), (cx, 8), (cx, 9),
                (cx - 3, 6), (cx - 2, 6), (cx - 1, 6), (cx + 1, 6), (cx + 2, 6), (cx + 3, 6),
                (cx - 2, 4), (cx + 2, 4), (cx - 2, 8), (cx + 2, 8)]
    for sx, sy in star_pts:
        px(img, sx, sy, C_AURORA if (sx == cx and sy in (5, 6, 7)) else C_SNOW)
    img.save(OUT_DIR / "prop_bone_tree.png")


def gen_blood_garlands() -> None:
    """Two 64x16 frames of alternating blinking crimson/gold fairy lights."""
    for frame in (0, 1):
        img = Image.new("RGBA", (64, 16), C_TRANS)
        for x in range(64):
            t = (x - 31.5) / 31.5
            y = int(round(3.0 + (1.0 - t * t) * 7.0))
            px(img, x, y, C_NIGHT)
            if x % 8 == 4:
                is_red = ((x // 8) % 2 == 0)
                lit = ((x // 8 + frame) % 2 == 0)
                col = (C_CRIM if is_red else C_GOLD) if lit else (C_CRIM_D if is_red else C_STONE_L)
                px(img, x, y + 1, col)
                px(img, x, y + 2, col)
                if lit:
                    px(img, x - 1, y + 2, (col[0], col[1], col[2], 140))
                    px(img, x + 1, y + 2, (col[0], col[1], col[2], 140))
                    px(img, x, y + 3, C_SNOW)
        img.save(OUT_DIR / f"prop_blood_garland_{frame}.png")


def gen_fg_pillar_xmas() -> None:
    base = Image.open(SPR_DIR / "prop_fg_pillar.png").convert("RGBA")
    out = Image.new("RGBA", base.size, C_TRANS)
    for y in range(base.height):
        for x in range(base.width):
            r, g, b, a = base.getpixel((x, y))
            if a == 0:
                continue
            out.putpixel((x, y), (int(r * 0.72), int(g * 0.80 + 6), min(255, int(b * 1.08 + 16)), a))
    # Draped holly garland diagonal bands & crimson light dots
    for band_y in range(48, 320, 68):
        for x in range(6, out.width - 6):
            gy = band_y + int(math.sin((x / out.width) * math.pi) * 14.0)
            if 0 <= gy < out.height and out.getpixel((x, gy))[3] > 0:
                px(out, x, gy, C_HOLLY)
                px(out, x, gy + 1, C_NIGHT)
                if x % 9 == 0:
                    px(out, x, gy + 1, C_CRIM if (band_y // 68) % 2 == 0 else C_GOLD)
                    px(out, x, gy + 2, C_SNOW)
    out.save(OUT_DIR / "prop_fg_pillar_xmas.png")


def gen_snow_flake() -> None:
    img = Image.new("RGBA", (3, 3), C_TRANS)
    for x, y in [(1, 0), (0, 1), (1, 1), (2, 1), (1, 2)]:
        px(img, x, y, C_SNOW if (x == 1 and y == 1) else C_SNOW_S)
    img.save(OUT_DIR / "prop_snow_flake.png")


def gen_krampus_hat() -> None:
    """16x16 crimson winter hood/hat with curved gold Krampus horn & bone-white pom."""
    img = Image.new("RGBA", (16, 16), C_TRANS)
    d = ImageDraw.Draw(img)
    # Fur trim (y=11..13)
    d.rectangle([3, 11, 12, 13], fill=C_SNOW, outline=C_NIGHT)
    d.line([4, 12, 11, 12], fill=C_SNOW_S)
    # Crimson pointed hat body curving left
    hat_poly = [(4, 11), (12, 11), (10, 6), (6, 4), (2, 6), (4, 8)]
    d.polygon(hat_poly, fill=C_CRIM, outline=C_NIGHT)
    # Shadow fold
    d.line([6, 10, 9, 7], fill=C_CRIM_D)
    # Pom-pom at left tip
    d.rectangle([1, 6, 3, 8], fill=C_BONE, outline=C_NIGHT)
    px(img, 2, 6, C_SNOW)
    # Curved gold Krampus horn protruding upper-right
    for hx, hy in [(10, 7), (11, 6), (12, 5), (13, 4), (13, 3), (12, 2)]:
        px(img, hx, hy, C_GOLD)
    px(img, 12, 4, C_SNOW)
    img.save(OUT_DIR / "prop_krampus_hat.png")


def transform_winter_bg(src_name: str, dst_name: str, tint: tuple[float, float, float], add_moon: bool = False, add_stars: bool = True) -> None:
    base = Image.open(SPR_DIR / src_name).convert("RGBA")
    out = Image.new("RGBA", base.size, C_TRANS)
    tr, tg, tb = tint
    for y in range(base.height):
        for x in range(base.width):
            r, g, b, a = base.getpixel((x, y))
            if a == 0:
                continue
            nr = max(0, min(255, int(r * tr)))
            ng = max(0, min(255, int(g * tg + 6)))
            nb = max(0, min(255, int(b * tb + 18)))
            out.putpixel((x, y), (nr, ng, nb, a))
    rng = random.Random(hash(dst_name) & 0xFFFFFFFF)
    if add_stars:
        for _ in range(55):
            sx = rng.randint(8, out.width - 9)
            sy = rng.randint(8, 130)
            col = C_SNOW if rng.random() < 0.7 else C_AURORA
            px(out, sx, sy, col)
            if rng.random() < 0.25:
                px(out, sx + 1, sy, C_SNOW_S)
                px(out, sx - 1, sy, C_SNOW_S)
    if add_moon:
        d = ImageDraw.Draw(out)
        mx, my, rad = 520, 74, 34
        d.ellipse([mx - rad - 4, my - rad - 4, mx + rad + 4, my + rad + 4], fill=(90, 15, 29, 110))
        d.ellipse([mx - rad, my - rad, mx + rad, my + rad], fill=(185, 32, 56, 235), outline=C_CRIM_D)
        d.ellipse([mx - rad + 8, my - rad + 6, mx + rad - 12, my + rad - 14], fill=(228, 72, 92, 160))
    out.save(OUT_DIR / dst_name)


def transform_winter_parallax(src_name: str, dst_name: str) -> None:
    base = Image.open(SPR_DIR / src_name).convert("RGBA")
    out = Image.new("RGBA", base.size, C_TRANS)
    w, h = base.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = base.getpixel((x, y))
            if a == 0:
                continue
            nr = max(0, min(255, int(r * 0.74)))
            ng = max(0, min(255, int(g * 0.84 + 8)))
            nb = max(0, min(255, int(b * 1.12 + 20)))
            # Detect upper silhouette edge (pixel above is transparent) and dust with pixel snow!
            if y > 0 and base.getpixel((x, y - 1))[3] < 40 and a > 120:
                out.putpixel((x, y), C_SNOW)
                if y + 1 < h and base.getpixel((x, y + 1))[3] > 120:
                    out.putpixel((x, y + 1), C_SNOW_S)
            else:
                out.putpixel((x, y), (nr, ng, nb, a))
    out.save(OUT_DIR / dst_name)


def main() -> None:
    gen_tile_stone()
    gen_tile_platform()
    gen_candycane_torch()
    gen_gift_chest()
    gen_gift_box_interactive()
    gen_bone_tree()
    gen_blood_garlands()
    gen_fg_pillar_xmas()
    gen_snow_flake()
    gen_krampus_hat()
    transform_winter_bg("bg_dungeon.png", "bg_dungeon_xmas.png", (0.76, 0.86, 1.12), add_moon=False)
    transform_winter_bg("bg_bloodmoon.png", "bg_bloodmoon_xmas.png", (0.88, 0.74, 1.04), add_moon=True)
    transform_winter_bg("bg_abyss.png", "bg_abyss_xmas.png", (0.72, 0.92, 1.16), add_moon=False)
    transform_winter_parallax("parallax_dungeon_mid.png", "parallax_dungeon_mid_xmas.png")
    transform_winter_parallax("parallax_blood_mid.png", "parallax_blood_mid_xmas.png")
    transform_winter_parallax("parallax_abyss_mid.png", "parallax_abyss_mid_xmas.png")
    files = sorted(p.name for p in OUT_DIR.glob("*.png"))
    print(f"GENERATED {len(files)} XMAS PIXEL ASSETS in assets/sprites/xmas/:")
    for fn in files:
        im = Image.open(OUT_DIR / fn)
        print(f"  - {fn} ({im.width}x{im.height})")


if __name__ == "__main__":
    main()
