#!/usr/bin/env python3
"""Procedural pixel-art generator for ShadowSlash v38.5:
- 7 floating shadow weapon spirit sprites (24x24, crisp pixel silhouette + glowing core)
- 2 dedicated slash arc sprites (slash_axe.png, slash_hook.png)
Zero AI art; 100% reproducible Pillow pixel rendering.
"""
import math
import os
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "sprites")

WHITE = (255, 255, 255, 255)
CORE = (235, 242, 255, 255)
MID = (176, 188, 212, 235)
DARK = (56, 62, 82, 225)
OUTLINE = (18, 16, 28, 220)


def add_outline(img: Image.Image) -> Image.Image:
    w, h = img.size
    src = img.load()
    res = img.copy()
    dst = res.load()
    for y in range(h):
        for x in range(w):
            if src[x, y][3] == 0:
                for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < w and 0 <= ny < h and src[nx, ny][3] > 120:
                        dst[x, y] = OUTLINE
                        break
    return res


def gen_greatsword() -> Image.Image:
    im = Image.new("RGBA", (24, 24), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # Diagonal heavy greatsword from bottom-left to top-right
    for i in range(13):
        x, y = 7 + i, 16 - i
        d.rectangle([x - 1, y - 1, x + 1, y + 1], fill=MID)
        d.point((x, y), fill=WHITE)
    d.point((20, 3), fill=WHITE)
    # Crossguard
    d.line([(4, 13), (10, 19)], fill=CORE, width=2)
    # Grip & pommel
    d.line([(3, 20), (6, 17)], fill=DARK, width=2)
    d.rectangle([2, 20, 3, 21], fill=WHITE)
    return add_outline(im)


def gen_dual_blades() -> Image.Image:
    im = Image.new("RGBA", (24, 24), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # Two crossed curved daggers
    d.line([(4, 18), (18, 4)], fill=MID, width=2)
    d.line([(5, 17), (19, 4)], fill=WHITE, width=1)
    d.line([(19, 18), (5, 4)], fill=MID, width=2)
    d.line([(18, 17), (4, 4)], fill=WHITE, width=1)
    # Guards
    d.line([(6, 14), (9, 17)], fill=DARK, width=2)
    d.line([(17, 14), (14, 17)], fill=DARK, width=2)
    return add_outline(im)


def gen_reaper_scythe() -> Image.Image:
    im = Image.new("RGBA", (24, 24), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # Curved shaft
    d.line([(5, 21), (15, 5)], fill=DARK, width=2)
    d.line([(6, 20), (15, 6)], fill=MID, width=1)
    # Crescent blade
    pts = [(15, 4), (19, 6), (21, 10), (20, 15), (17, 12), (16, 8), (13, 6)]
    d.polygon(pts, fill=MID)
    d.line([(15, 4), (19, 6), (21, 10), (20, 15)], fill=WHITE, width=1)
    return add_outline(im)


def gen_kusarigama() -> Image.Image:
    im = Image.new("RGBA", (24, 24), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # Sickle handle + curved hook blade
    d.line([(6, 17), (11, 8)], fill=DARK, width=2)
    d.polygon([(11, 7), (18, 5), (20, 9), (15, 9), (12, 10)], fill=MID)
    d.line([(11, 7), (18, 5), (20, 9)], fill=WHITE, width=1)
    # Chain links arcing to bottom-right weight
    for cx, cy in [(7, 19), (10, 20), (13, 19), (16, 18), (18, 16)]:
        d.rectangle([cx, cy, cx + 1, cy + 1], fill=CORE)
    d.rectangle([18, 14, 21, 17], fill=WHITE)
    return add_outline(im)


def gen_gunblade() -> Image.Image:
    im = Image.new("RGBA", (24, 24), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # Heavy straight blade + barrel spine
    d.line([(8, 15), (20, 3)], fill=MID, width=3)
    d.line([(9, 14), (21, 3)], fill=WHITE, width=1)
    # Revolver chamber block
    d.rectangle([6, 13, 10, 17], fill=CORE)
    d.point((8, 15), fill=DARK)
    # Pistol grip
    d.line([(4, 20), (7, 16)], fill=DARK, width=2)
    return add_outline(im)


def gen_shadow_lance() -> Image.Image:
    im = Image.new("RGBA", (24, 24), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # Long tapered conical lance
    d.polygon([(21, 2), (10, 16), (7, 13)], fill=MID)
    d.line([(21, 2), (9, 14)], fill=WHITE, width=1)
    # Vamplate guard & shaft
    d.line([(6, 11), (12, 17)], fill=CORE, width=2)
    d.line([(3, 20), (8, 15)], fill=DARK, width=2)
    return add_outline(im)


def gen_abyssal_axe() -> Image.Image:
    im = Image.new("RGBA", (24, 24), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # Heavy haft
    d.line([(4, 20), (18, 6)], fill=DARK, width=2)
    # Massive double-bitted gothic axe head
    d.polygon([(11, 5), (17, 2), (21, 7), (16, 11)], fill=MID)
    d.polygon([(13, 13), (18, 19), (22, 13), (17, 9)], fill=MID)
    # Glowing keen edges
    d.line([(11, 5), (17, 2), (21, 7)], fill=WHITE, width=1)
    d.line([(18, 19), (22, 13)], fill=WHITE, width=1)
    d.rectangle([14, 8, 16, 10], fill=CORE)
    return add_outline(im)


def gen_slash_axe() -> Image.Image:
    """72x48 heavy jagged executioner axe cleave arc."""
    w, h = 72, 48
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = im.load()
    cx, cy = 18.0, 26.0
    for y in range(h):
        for x in range(w):
            dx = (x - cx) / 1.18
            dy = (y - cy) / 0.92
            r = math.hypot(dx, dy)
            ang = math.atan2(dy, dx)
            if -1.55 <= ang <= 1.25:
                # Thick cleaving crescent with outer jagged edge
                t = (ang + 1.55) / 2.80
                outer = 38.0 + 3.0 * math.sin(t * math.pi)
                inner = outer - (14.5 * math.sin(t * math.pi) + 2.5)
                if inner <= r <= outer:
                    edge_ratio = (r - inner) / max(1.0, (outer - inner))
                    if edge_ratio > 0.65:
                        px[x, y] = (255, 255, 255, 250)
                    elif edge_ratio > 0.30:
                        px[x, y] = (235, 210, 220, 210)
                    else:
                        px[x, y] = (180, 140, 160, 135)
    return im


def gen_slash_hook() -> Image.Image:
    """72x40 whipping chain-sickle crescent arc with chain beads."""
    w, h = 72, 40
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = im.load()
    cx, cy = 12.0, 20.0
    for y in range(h):
        for x in range(w):
            dx = (x - cx) / 1.45
            dy = (y - cy) / 0.78
            r = math.hypot(dx, dy)
            ang = math.atan2(dy, dx)
            if -1.15 <= ang <= 1.10:
                t = (ang + 1.15) / 2.25
                outer = 38.0
                inner = outer - (7.5 * math.sin(t * math.pi) + 1.8)
                if inner <= r <= outer:
                    if (x + y) % 5 == 0 and r < outer - 2.0:
                        px[x, y] = (255, 255, 255, 255)
                    elif r > outer - 2.6:
                        px[x, y] = (255, 255, 255, 245)
                    else:
                        px[x, y] = (195, 245, 230, 185)
    return im


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    spirits = {
        "weapon_spirit_greatsword.png": gen_greatsword(),
        "weapon_spirit_dual_blades.png": gen_dual_blades(),
        "weapon_spirit_reaper_scythe.png": gen_reaper_scythe(),
        "weapon_spirit_kusarigama.png": gen_kusarigama(),
        "weapon_spirit_gunblade.png": gen_gunblade(),
        "weapon_spirit_shadow_lance.png": gen_shadow_lance(),
        "weapon_spirit_abyssal_axe.png": gen_abyssal_axe(),
        "slash_axe.png": gen_slash_axe(),
        "slash_hook.png": gen_slash_hook(),
    }
    for name, img in spirits.items():
        path = os.path.join(OUT, name)
        img.save(path)
        print(f"Generated {name} ({img.size[0]}x{img.size[1]})")


if __name__ == "__main__":
    main()
