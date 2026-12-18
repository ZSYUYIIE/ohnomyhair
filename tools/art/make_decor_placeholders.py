"""Cut placeholder decorations out of the reference paintings into assets/art/decor/, at the
canvas sizes of docs/art/batch2/art_batch2_brief.md. The artist's files simply replace them.
Needs Pillow. Run: python tools/art/make_decor_placeholders.py"""
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[2] / "assets/art"
OUT = ROOT / "decor"
SHEETS = {n: Image.open(ROOT / f"reference/{n}.webp").convert("RGB") for n in ("level", "title", "map")}


def cut(sheet, box, keep=lambda r, g, b: True):
    """White paper becomes transparent; alpha follows how much ink covers the paper."""
    im = SHEETS[sheet].crop(box).convert("RGBA")
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, _ = px[x, y]
            a = 255 - min(r, g, b)
            if a < 18 or not keep(r, g, b):
                px[x, y] = (255, 255, 255, 0)
                continue
            a = min(255, int(a * 2.2))
            un = lambda v: max(0, min(255, int(255 - (255 - v) * 255 / a)))
            px[x, y] = (un(r), un(g), un(b), a)
    return im.crop(im.getchannel("A").getbbox())


def place(name, size, art, anchor="floor"):
    k = min((size[0] - 6) / art.width, (size[1] - 4) / art.height)
    art = art.resize((max(1, round(art.width * k)), max(1, round(art.height * k))), Image.LANCZOS)
    out = Image.new("RGBA", size, (255, 255, 255, 0))
    y = size[1] - art.height if anchor == "floor" else (size[1] - art.height) // 2
    out.alpha_composite(art, ((size[0] - art.width) // 2, y))
    out.save(OUT / f"{name}.png")


def swap(im, order):
    r, g, b, a = im.split()
    ch = {"r": r, "g": g, "b": b}
    return Image.merge("RGBA", [ch[c] for c in order] + [a])


def row(*arts, gap=6):
    h = max(a.height for a in arts)
    out = Image.new("RGBA", (sum(a.width for a in arts) + gap * (len(arts) - 1), h), (255, 255, 255, 0))
    x = 0
    for a in arts:
        out.alpha_composite(a, (x, h - a.height))
        x += a.width + gap
    return out


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    cool = lambda r, g, b: b > r * 1.02
    place("mirror", (280, 400), cut("level", (14, 385, 210, 665), cool), "wall")
    towels = cut("level", (1312, 640, 1414, 684), cool)
    pink_towels = cut("level", (816, 684, 940, 722), lambda r, g, b: r > g * 1.1 and b > g)
    place("towels", (192, 88), towels)
    # Solid purple means danger in this game, so the lotion bottle turns teal.
    teal = swap(cut("level", (1422, 586, 1474, 684)), "grb")
    place("bottle_tall", (72, 128), teal)
    small = teal.resize((int(teal.width * 0.72), int(teal.height * 0.72)), Image.LANCZOS)
    rose = swap(small, "gbr")
    place("bottles_group", (176, 112), row(rose, teal, small, gap=10))
    place("towels_pink", (192, 88), pink_towels)
    place("stool", (128, 168), cut("title", (1446, 766, 1556, 890), lambda r, g, b: r > b * 1.12 or max(r, g, b) < 110))
    place("hair_pink", (112, 40), cut("title", (900, 862, 1042, 886), lambda r, g, b: r > g * 1.25 and b > g))
    place("hair_blue", (112, 40), cut("title", (1272, 868, 1396, 886), lambda r, g, b: b > r * 1.2))
    print(sorted(p.name for p in OUT.glob("*.png")))
