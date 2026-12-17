"""Stand-ins in the look of the reference level painting (assets/art/reference/level.webp):
broad diagonal strokes with paper showing through, outlined in a darker shade of the SAME
colour. They replace first-delivery files that were neon with dark brown outlines, until
the artist's second batch arrives under the same names (docs/art/batch2).
Needs Pillow. Run: python tools/art/make_style_placeholders.py <first delivery folder>"""
from pathlib import Path
import colorsys
import math
import random
import sys
from PIL import Image, ImageDraw

ART = Path(__file__).resolve().parents[2] / "assets/art"
SS = 3
PINK, PINK_EDGE = (243, 130, 196), (222, 78, 160)
WOOD, WOOD_EDGE = (205, 150, 100), (139, 80, 44)


def wax(d, pts, color, width, rng, gaps=0.10):
    """One crayon stroke: a few strands side by side, broken up where the wax skips."""
    for strand in range(4):
        off = (strand / 3 - 0.5) * width * 0.75
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            if rng.random() < gaps:
                continue
            n = math.hypot(x1 - x0, y1 - y0) or 1
            nx, ny = -(y1 - y0) / n * off, (x1 - x0) / n * off
            shade = tuple(max(0, min(255, c + rng.randint(-9, 9))) for c in color)
            d.line([((x0 + nx) * SS, (y0 + ny) * SS), ((x1 + nx) * SS, (y1 + ny) * SS)], fill=shade + (255,), width=max(1, int(width * 0.42 * SS)))


def path(a, b, rng, wobble=1.2, step=7):
    n = max(2, int(math.dist(a, b) / step))
    return [(a[0] + (b[0] - a[0]) * i / n + rng.uniform(-wobble, wobble), a[1] + (b[1] - a[1]) * i / n + rng.uniform(-wobble, wobble)) for i in range(n + 1)]


def hatch(d, w, h, color, rng, gap=11, width=6, period=0):
    """Diagonal strokes; with `period` they repeat every that many px down, so it tiles."""
    for k in range(-h - w, h + w, gap):
        r = random.Random((k % period if period else k) * 7 + 3)
        wax(d, path((6, k + w * 0.75), (w - 6, k), r, 1.6, 9), color, width, r, 0.08)


def gel():
    """Top cap, repeating middle, bottom cap - cut from one wall, so they join."""
    w, cap, mid = 128, 64, 132  # strokes repeat every 132 -> scaled to the 128 canvas
    total = cap + mid + cap
    im = Image.new("RGBA", (w * SS, total * SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    hatch(d, w, total, PINK, random.Random(1), gap=12, width=6, period=mid)
    shape = Image.new("L", im.size, 0)
    m = ImageDraw.Draw(shape)
    top = [(6 + t * 1.16, 22 - 13 * abs(math.sin(t / 100 * math.pi * 3))) for t in range(0, 101, 4)]
    low = [(122 - t * 1.16, total - 20 + 13 * abs(math.sin(t / 100 * math.pi * 3))) for t in range(0, 101, 4)]
    m.polygon([(x * SS, y * SS) for x, y in top + low], fill=255)
    out = Image.new("RGBA", im.size, (0, 0, 0, 0))
    out.paste(Image.new("RGBA", im.size, (255, 244, 251, 255)), (0, 0), shape)
    inked = Image.new("RGBA", im.size, (0, 0, 0, 0))
    inked.paste(im, (0, 0), shape)
    out.alpha_composite(inked)
    d = ImageDraw.Draw(out)
    wax(d, top, PINK_EDGE, 6, random.Random(2))
    wax(d, low, PINK_EDGE, 6, random.Random(3))
    for x in (6, 122):
        for y in range(16, total - 16, 6):
            r = random.Random(y % mid + x)
            q = random.Random((y + 6) % mid + x)
            wax(d, [(x + r.uniform(-1, 1), y), (x + q.uniform(-1, 1), y + 6)], PINK_EDGE, 6, r, 0.08)
    out = out.resize((w, total), Image.LANCZOS)
    out.crop((0, 0, w, cap)).save(ART / "props/gel_top.png")
    out.crop((0, cap, w, cap + mid)).resize((128, 128), Image.LANCZOS).save(ART / "props/gel_middle.png")
    out.crop((0, cap + mid, w, total)).save(ART / "props/gel_bottom.png")


def plank():
    im = Image.new("RGBA", (192 * SS, 192 * SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle((6 * SS, 17 * SS, 186 * SS, 189 * SS), fill=(255, 248, 238, 255))
    body = Image.new("RGBA", im.size, (0, 0, 0, 0))
    hatch(ImageDraw.Draw(body), 192, 192, WOOD, random.Random(5), gap=15, width=8, period=90)
    box = (8 * SS, 19 * SS, 184 * SS, 187 * SS)
    im.alpha_composite(body.crop(box), box[:2])
    rng = random.Random(6)
    for a, b in (((6, 20), (186, 20)), ((186, 20), (186, 188)), ((186, 188), (6, 188)), ((6, 188), (6, 20))):
        wax(d, path(a, b, rng), WOOD_EDGE, 12, rng, 0.06)
    im.resize((192, 192), Image.LANCZOS).save(ART / "props/block.png")


def recolour_door(src, name):
    """Dark brown outline -> dark green, neon fill -> the reference door's soft green."""
    im = Image.open(src / f"props/{name}.png").convert("RGBA")
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a < 8:
                continue
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            if 0.2 < h < 0.45 and s > 0.25:
                px[x, y] = (138, 232, 128, a) if v > 0.6 else (24, 146, 36, a)
            elif v < 0.62 and y > 24:
                px[x, y] = (24, 146, 36, a) if y < im.height - 8 else (139, 80, 44, a)
    im.save(ART / f"props/{name}.png")


def staff_door():
    """64x256: caps of 48 px, a middle of 160 px that repeats; the knob is its own file."""
    w, cap, mid = 64, 48, 160
    h = cap * 2 + mid
    green, edge = (150, 232, 140), (24, 146, 36)
    im = Image.new("RGBA", (w * SS, h * SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle((5 * SS, 5 * SS, 59 * SS, (h - 5) * SS), fill=(246, 255, 244, 255))
    body = Image.new("RGBA", im.size, (0, 0, 0, 0))
    hatch(ImageDraw.Draw(body), w, h, green, random.Random(8), gap=16, width=7, period=mid)
    box = (7 * SS, 7 * SS, 57 * SS, (h - 7) * SS)
    im.alpha_composite(body.crop(box), box[:2])
    for x in (6, 58):
        for y in range(6, h - 6, 4):
            r, q = random.Random(y % mid + x), random.Random((y + 4) % mid + x)
            wax(d, [(x + r.uniform(-1, 1), y), (x + q.uniform(-1, 1), y + 4)], edge, 7, r, 0.05)
    rng = random.Random(9)
    wax(d, path((6, 7), (58, 7), rng), edge, 8, rng, 0.04)
    wax(d, path((6, h - 7), (58, h - 7), rng), edge, 8, rng, 0.04)
    im.resize((w, h), Image.LANCZOS).save(ART / "props/staff_door_closed.png")
    knob = Image.new("RGBA", (32 * SS, 32 * SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(knob)
    d.ellipse((6 * SS, 6 * SS, 26 * SS, 26 * SS), fill=(242, 198, 43, 255), outline=(139, 80, 44, 255), width=4 * SS)
    knob.resize((32, 32), Image.LANCZOS).save(ART / "props/staff_door_knob.png")


def portrait(src):
    """Pompadour's face was painted far bigger than Twin-Tails': match the two in the HUD."""
    im = Image.open(src / "characters/portraits/pompadour.png").convert("RGBA")
    im = im.crop(im.getchannel("A").getbbox())
    k = 0.66
    im = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)
    out = Image.new("RGBA", (280, 200), (0, 0, 0, 0))
    out.alpha_composite(im, (172 - im.width // 2, 168 - im.height))
    out.save(ART / "characters/portraits/pompadour.png")


def ground():
    """A broad brown crayon line on the open sides of each 64 px cell (4x5 mask atlas)."""
    line, cell = 11, 64
    atlas = Image.new("RGBA", (256, 320), (0, 0, 0, 0))

    def edge(d, side, at):
        for strand, (off, color, skip) in enumerate(((0, (150, 88, 46), 0), (-3.2, (122, 66, 32), 3), (3.2, (174, 108, 62), 4), (1.0, (132, 74, 38), 5))):
            for i in range(16):
                if skip and i % skip == strand % skip:
                    continue  # skipped wax; the same cells skip in every tile, so ends meet
                t0, t1 = i * 4 - 0.5, i * 4 + 4.5
                w0 = math.sin(i / 16 * math.tau * 2 + strand) * 0.8
                w1 = math.sin((i + 1) / 16 * math.tau * 2 + strand) * 0.8
                p = [(t0, at + off + w0), (t1, at + off + w1)]
                if side in "lr":
                    p = [(b, a) for a, b in p]
                d.line([(x * SS, y * SS) for x, y in p], fill=color + (255,), width=int((7.5 if strand == 0 else 3.0) * SS))

    for i in range(20):
        im = Image.new("RGBA", (cell * SS, cell * SS), (0, 0, 0, 0) if i == 19 else (255, 255, 255, 255))
        d = ImageDraw.Draw(im)
        near, far = line / 2 + 0.5, cell - line / 2 - 0.5
        if i == 19:
            edge(d, "t", 5)
            edge(d, "t", 10)
        else:
            mask = i if i < 16 else 15
            if not mask & 1: edge(d, "t", near)
            if not mask & 2: edge(d, "r", far)
            if not mask & 4: edge(d, "b", far)
            if not mask & 8: edge(d, "l", near)
        atlas.paste(im.resize((cell, cell), Image.LANCZOS), (i % 4 * cell, i // 4 * cell))
    atlas.save(ART / "tiles/ground.png")


if __name__ == "__main__":
    gel()
    plank()
    ground()
    staff_door()
    portrait(Path(sys.argv[1]))
    for name in ("exit_door_closed", "exit_door_open"):
        recolour_door(Path(sys.argv[1]), name)
