#!/usr/bin/env python3
"""Builds the Weather Pet images from the original Virtual Pets artwork.

    python3 tools/make_assets.py

Reads the four seasonal backgrounds from ../virtualpets/images and the pet GIFs
from frame-shift's image repository (cached in tools/.cache), and writes into
images/:

  ground_<season>_<sun>.png  the garden without its trees, with the tree and
                             house shadows redrawn for six sun positions
  trees_<season>_<n>.webp    the trees on their own; n = 0 still, 1 and 2 sway
  <pet>_<action>.gif         the original animations
  <pet>_walkl.webp           walking to the left (mirrored)
  <pet>_idle_snow.webp, <pet>_sleep_snow.webp   dusted with snow
  pinwheel / sunflower / snowman / puddle / butterfly  new props

It also prints the load() lines and lookup tables for weather_pet.star.

Backgrounds (c) Franuka, CC BY 4.0. Animals (c) Elthen, CC BY-NC 4.0.
"""

import math
import os
import urllib.request
from collections import Counter

from PIL import Image, ImageSequence

HERE = os.path.dirname(os.path.abspath(__file__))
APP = os.path.dirname(HERE)
OUT = os.path.join(APP, "images")
SRC = os.path.join(APP, "..", "virtualpets", "images")
CACHE = os.path.join(HERE, ".cache")
PET_URL = "https://raw.githubusercontent.com/frame-shift/images/main/Tidbyt/pets/%s-%s.gif"

SEASONS = {
    "spring": "spring_444b637d.png",
    "summer": "summer_7b049e9c.png",
    "autumn": "autumn_a155f165.png",
    "winter": "winter_b0402df9.png",
}
PETS = ["cat", "dog", "fox", "hedgehog", "lizard", "parrot", "penguin", "raccoon", "skunk", "turtle"]
ACTIONS = ["idle", "play", "sleep", "walk"]
SUNS = ["am_long", "am", "noon", "pm", "pm_long", "none"]

W, H = 64, 32
HOUSE_W = 27  # the house wall fills x < 27, rows 0-11
HOUSE = {"#52333f", "#bd6a62", "#8f4d57", "#ffc2a1", "#a47d72", "#42343f", "#67444e"}
SPRING_CANOPY = {"#3b7d4f", "#2f5753", "#63ab3f", "#b7d463", "#283540"}
SUMMER_TRUNK = {"#52333f", "#bd6a62", "#8f4d57", "#283540"}
SNOW = (245, 255, 232, 255)


def hexof(rgb):
    return "#%02x%02x%02x" % tuple(rgb[:3])


def load_seasons():
    return {name: Image.open(os.path.join(SRC, f)).convert("RGB") for name, f in SEASONS.items()}


def tree_masks(seasons):
    """Canopy and trunk pixels. Spring is used for the canopy because summer
    paints some leaves in the same green as the lawn."""
    spring, summer = seasons["spring"], seasons["summer"]
    canopy, trunk = set(), set()
    for y in range(H):
        for x in range(HOUSE_W, W):
            in_rows = (y <= 6 and x < 46) or (y <= 12 and x >= 44)
            if in_rows and hexof(spring.getpixel((x, y))) in SPRING_CANOPY:
                canopy.add((x, y))
    for y in range(7, 19):
        for x in range(HOUSE_W, W):
            if (x, y) not in canopy and hexof(summer.getpixel((x, y))) in SUMMER_TRUNK:
                trunk.add((x, y))
    return canopy, trunk


def ellipse(cx, cy, rx, ry):
    return {
        (x, y)
        for y in range(H)
        for x in range(W)
        if ((x + 0.5 - cx) / rx) ** 2 + ((y + 0.5 - cy) / ry) ** 2 <= 1
    }


def shadow_mask(sun, baked):
    """Ground pixels in shadow for one sun position. The morning sun stands on
    the left, so shadows fall to the right; the evening mirrors that."""
    if sun == "none":
        return set()
    shift, wide, flat = {
        "am_long": (9, 1.7, 0.85),
        "am": (4, 1.25, 1.0),
        "noon": (0, 1.0, 1.0),
        "pm": (-4, 1.25, 1.0),
        "pm_long": (-9, 1.7, 0.85),
    }[sun]
    mask = ellipse(37.5 + shift, 10.5, 7.5 * wide, 3.6 * flat)
    mask |= ellipse(55.5 + shift, 16.5, 10 * wide, 4.2 * flat)
    if sun == "noon":
        mask |= baked
    # the house: a strip under the wall, and its side in the morning
    mask |= {(x, y) for x in range(HOUSE_W) for y in (12, 13)}
    side = {"am_long": 5, "am": 2}.get(sun, 0)
    mask |= {(x, y) for x in range(HOUSE_W, HOUSE_W + side) for y in range(0, 14)}
    return mask


def build_backgrounds(seasons):
    canopy, trunk = tree_masks(seasons)
    trees = canopy | trunk
    summer = seasons["summer"]
    summer_ground = summer.getpixel((10, 28))
    baked = {
        (x, y)
        for y in range(H)
        for x in range(W)
        if (x, y) not in trees
        and summer.getpixel((x, y)) != summer_ground
        and hexof(summer.getpixel((x, y))) not in HOUSE
    }
    names = []
    for season, im in seasons.items():
        ground = im.getpixel((10, 28))
        shade = im.getpixel((30, 8))
        base = im.copy()
        for y in range(H):
            for x in range(W):
                if (x, y) in trees or (x, y) in baked:
                    # spring keeps the flowers that stand where summer has shadow
                    keep = season == "spring" and (x, y) not in trees and not near(im.getpixel((x, y)), shade)
                    if not keep:
                        base.putpixel((x, y), ground)
        for sun in SUNS:
            out = base.copy()
            for x, y in shadow_mask(sun, baked):
                if 0 <= x < W and 0 <= y < H and out.getpixel((x, y)) == ground:
                    out.putpixel((x, y), shade)
            name = "ground_%s_%s.png" % (season, sun)
            out.save(os.path.join(OUT, name), optimize=True)
            names.append(name)

        for level, shifts in enumerate([[0], [0, 1], [0, 1, 2, 1]]):
            frames = [tree_frame(im, canopy, trunk, amp) for amp in shifts]
            name = "trees_%s_%d.webp" % (season, level)
            save_anim(frames, name)
            names.append(name)
    return names


def near(a, b):
    return sum(abs(p - q) for p, q in zip(a, b)) < 12


def tree_frame(im, canopy, trunk, amp):
    """The trees alone; the canopy leans to the right, most at its top."""
    out = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    for x, y in trunk:
        out.putpixel((x, y), im.getpixel((x, y)) + (255,))
    for x, y in sorted(canopy):
        height = 7.0 if x < 45 else 13.0
        nx = x + int(round(amp * (1 - y / height)))
        if nx < W:
            out.putpixel((nx, y), im.getpixel((x, y)) + (255,))
    return out


def save_anim(frames, name, duration=100):
    path = os.path.join(OUT, name)
    if len(frames) == 1:
        frames[0].save(path, lossless=True)
    else:
        frames[0].save(path, save_all=True, append_images=frames[1:], duration=duration, loop=0, lossless=True)


def fetch_pet(pet, action):
    os.makedirs(CACHE, exist_ok=True)
    path = os.path.join(CACHE, "%s-%s.gif" % (pet, action))
    if not os.path.exists(path):
        urllib.request.urlretrieve(PET_URL % (pet, action), path)
    return path


def gif_frames(path):
    return [f.convert("RGBA") for f in ImageSequence.Iterator(Image.open(path))]


def snow_dusted(frame):
    """Flecks of white along the top of the animal, as if snow had settled."""
    out = frame.copy()
    for x in range(out.width):
        if x % 3 == 0:
            continue
        for y in range(out.height):
            if out.getpixel((x, y))[3] > 0:
                out.putpixel((x, y), SNOW)
                break
    return out


def build_pets():
    names = []
    for pet in PETS:
        for action in ACTIONS:
            src = fetch_pet(pet, action)
            name = "%s_%s.gif" % (pet, action)
            with open(src, "rb") as f, open(os.path.join(OUT, name), "wb") as g:
                g.write(f.read())
            names.append(name)
            frames = gif_frames(src)
            if action == "walk":
                name = "%s_walkl.webp" % pet
                save_anim([f.transpose(Image.FLIP_LEFT_RIGHT) for f in frames], name)
                names.append(name)
            if action in ("idle", "sleep"):
                name = "%s_%s_snow.webp" % (pet, action)
                save_anim([snow_dusted(f) for f in frames], name)
                names.append(name)
    return names


def art(rows, palette):
    im = Image.new("RGBA", (len(rows[0]), len(rows)), (0, 0, 0, 0))
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch in palette:
                c = palette[ch].lstrip("#")
                im.putpixel((x, y), tuple(int(c[i : i + 2], 16) for i in (0, 2, 4)) + (255,))
    return im


def build_props():
    names = []

    # Pinwheel: a "+" and an "x" of four coloured blades, turning clockwise.
    blades = ["#ff5277", "#ffee83", "#4fa4b8", "#63ab3f"]
    stick = ["...s...", "...s...", "...s...", "...s...", "...s...", "...s...", "..ddd.."]
    plus = [".......", "...0...", "...0...", ".33o11.", "...2...", "...2..."]
    cross = [".......", ".3...0.", "..3.0..", "...o...", "..2.1..", ".2...1."]
    frames = []
    for turn in range(4):
        for shape in (plus, cross):
            palette = {str(i): blades[(i - turn) % 4] for i in range(4)}
            palette.update({"o": "#f5ffe8", "s": "#e6e0d8", "d": "#52333f"})
            frames.append(art(shape + stick, palette))
    save_anim(frames, "pinwheel.webp")
    names.append("pinwheel.webp")

    # Sunflower: the head turns to where the sun stands.
    flower = {"y": "#ffee83", "o": "#f0b541", "b": "#67444e", "g": "#3b7d4f", "l": "#63ab3f"}
    heads = {
        "am": [".yyy...", "ybbyo..", "ybbyo..", "ybbyo..", ".yyy..."],
        "noon": ["..yyy..", ".ybbby.", ".ybbby.", ".ybbby.", "..yyy.."],
        "pm": ["...yyy.", "..oybby", "..oybby", "..oybby", "...yyy."],
    }
    stems = {
        "am": ["..g....", "..gg...", ".lgg...", "...g.l.", "...gl..", "...g..."],
        "noon": ["...g...", "...g...", ".l.g...", "..lg.l.", "...gl..", "...g..."],
        "pm": ["....g..", "...gg..", "...ggl.", ".l.g...", "..lg...", "...g..."],
    }
    for side in heads:
        name = "sunflower_%s.webp" % side
        save_anim([art(heads[side] + stems[side], flower)], name)
        names.append(name)

    snowman = [
        "..www..",
        ".wwwws.",
        ".wkwks.",
        ".wwows.",
        "..rrr..",
        ".wwwws.",
        "wwwkwws",
        "wwwwwws",
        "wwwkwws",
        ".wwwss.",
    ]
    save_anim([art(snowman, {"w": "#f5ffe8", "s": "#b4d8e6", "k": "#283540", "o": "#ff8933", "r": "#e64539"})], "snowman.webp")
    names.append("snowman.webp")

    # Puddle with a ripple running outwards.
    water = {"w": "#4fa4b8", "h": "#92e8c0", "d": "#4c6885"}
    puddle = [
        ["..wwwwwww..", "wwwwwhwwwww", ".dwwwwwwwd."],
        ["..wwwwwww..", "wwwwhwhwwww", ".dwwwwwwwd."],
        ["..wwhhhww..", "wwwhwwwhwww", ".dwwhhhwwd."],
        ["..whwwwhw..", "wwhwwwwwhww", ".dwhwwwhwd."],
    ]
    save_anim([art(rows, water) for rows in puddle], "puddle.webp")
    names.append("puddle.webp")

    wings = {"p": "#ff5277", "y": "#ffee83", "k": "#283540"}
    save_anim([art(["p.p", "yky", "..."], wings), art(["...", "pky", "..."], wings), art(["...", "yky", "p.p"], wings), art(["...", "pky", "..."], wings)], "butterfly.webp")
    names.append("butterfly.webp")
    return names


def star_source(names):
    lines = []
    for name in sorted(names):
        var = os.path.splitext(name)[0].upper() + "_ASSET"
        lines.append('load("images/%s", %s = "file")' % (name, var))
    return "\n".join(lines)


def main():
    os.makedirs(OUT, exist_ok=True)
    names = build_backgrounds(load_seasons()) + build_pets() + build_props()
    total = sum(os.path.getsize(os.path.join(OUT, n)) for n in names)
    with open(os.path.join(HERE, "loads.txt"), "w") as f:
        f.write(star_source(names) + "\n")
    print("%d images, %d bytes; load() lines in tools/loads.txt" % (len(names), total))


if __name__ == "__main__":
    main()
