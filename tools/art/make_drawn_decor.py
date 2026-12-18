"""Crayon-drawn stand-ins for the decorations no reference painting shows, at the canvas
sizes of docs/art/batch2/art_batch2_brief.md. Light line work on purpose: scenery must not
look like something to touch (no solid gold, no solid purple). The artist's files replace them.
Needs Pillow. Run: python tools/art/make_drawn_decor.py"""
import math
import random
from PIL import Image, ImageDraw
from make_style_placeholders import ART, SS, path, wax

BROWN, GREY, TEAL, ROSE = (150, 96, 56), (150, 150, 156), (84, 178, 196), (232, 128, 170)
GREEN, SKY, RED, LILAC = (104, 186, 108), (112, 186, 226), (226, 98, 92), (190, 164, 222)


class Page:
    def __init__(self, w, h, seed):
        self.w, self.h = w, h
        self.im = Image.new("RGBA", (w * SS, h * SS), (255, 255, 255, 0))
        self.d = ImageDraw.Draw(self.im)
        self.rng = random.Random(seed)

    def line(self, a, b, color, width=6):
        wax(self.d, path(a, b, self.rng, 1.0), color, width, self.rng, 0.07)

    def poly(self, pts, color, width=6, close=True):
        for a, b in zip(pts, pts[1:] + (pts[:1] if close else [])):
            self.line(a, b, color, width)

    def arc(self, cx, cy, rx, ry, color, width=6, a0=0, a1=360):
        n = max(8, int(abs(a1 - a0) / 15))
        pts = [(cx + math.cos(math.radians(a0 + (a1 - a0) * i / n)) * rx, cy + math.sin(math.radians(a0 + (a1 - a0) * i / n)) * ry) for i in range(n + 1)]
        wax(self.d, pts, color, width, self.rng, 0.05)

    def fill(self, box, color, gap=13):
        """Loose diagonal strokes inside a rectangle."""
        x0, y0, x1, y1 = box
        for k in range(int(x0 - (y1 - y0)), int(x1), gap):
            a, b = (max(x0, k), y1 - max(0, x0 - k)), (min(x1, k + (y1 - y0)), y0 + max(0, k + (y1 - y0) - x1))
            if b[0] - a[0] > 4:
                self.line(a, b, color, 5)

    def save(self, name):
        self.im.resize((self.w, self.h), Image.LANCZOS).save(ART / f"decor/{name}.png")


def light(c, t=0.45):
    return tuple(int(v + (255 - v) * t) for v in c)


def bottle(p, x, base, w, h, color):
    p.fill((x + 4, base - h * 0.62, x + w - 4, base - 5), light(color))
    p.poly([(x, base - 4), (x, base - h * 0.66), (x + w * 0.3, base - h * 0.8), (x + w * 0.7, base - h * 0.8), (x + w, base - h * 0.66), (x + w, base - 4)], color, 5)
    p.line((x + w * 0.35, base - h * 0.9), (x + w * 0.65, base - h * 0.9), color, 8)


def main():
    p = Page(128, 240, 1)  # lamp, hangs from the top
    p.line((64, 0), (64, 130), GREY, 5)
    p.fill((34, 150, 94, 186), light(ROSE))
    p.poly([(46, 134), (82, 134), (116, 194), (12, 194)], ROSE)
    p.arc(64, 198, 16, 16, GREY, 5, 0, 180)
    p.save("lamp")

    p = Page(120, 120, 2)  # clock
    p.arc(60, 60, 50, 50, SKY, 8)
    for i in range(12):
        a = math.radians(i * 30)
        p.line((60 + math.cos(a) * 37, 60 + math.sin(a) * 37), (60 + math.cos(a) * 42, 60 + math.sin(a) * 42), GREY, 4)
    p.line((60, 60), (60, 32), BROWN, 5)
    p.line((60, 60), (80, 70), BROWN, 5)
    p.save("clock")

    p = Page(176, 224, 3)  # poster: a face with a tall quiff
    p.poly([(10, 12), (166, 8), (168, 214), (8, 216)], BROWN, 6)
    p.arc(88, 140, 36, 38, BROWN, 5)
    for x in (75, 101):
        p.arc(x, 138, 3, 3, BROWN, 5)
    p.arc(88, 152, 14, 9, BROWN, 4, 20, 160)
    for i in range(7):
        p.arc(88, 122 - i * 3, 44 - i * 3, 34 - i * 2, light(TEAL, 0.2), 5, 180, 372)
    p.save("poster")

    p = Page(136, 208, 4)  # plant
    for a in (-62, -38, -14, 12, 36, 60):
        r = math.radians(a - 90)
        tip = (68 + math.cos(r) * 112, 138 + math.sin(r) * 112)
        mid = (68 + math.cos(r) * 62 + a * 0.12, 138 + math.sin(r) * 62)
        p.poly([(68, 136), mid, (max(8, min(128, tip[0])), max(10, tip[1]))], GREEN, 8, False)
        p.line((mid[0] - 7, mid[1]), (mid[0] + 7, mid[1] - 9), light(GREEN), 6)
    p.fill((40, 150, 96, 198), light(RED))
    p.poly([(30, 142), (106, 142), (94, 202), (42, 202)], RED)
    p.save("plant")

    p = Page(320, 176, 5)  # wall shelf with bottles and a comb
    p.line((10, 132), (310, 132), BROWN, 10)
    for x in (44, 276):
        p.poly([(x, 136), (x, 168), (x + (24 if x < 160 else -24), 136)], BROWN, 5, False)
    bottle(p, 36, 126, 40, 104, TEAL)
    bottle(p, 88, 126, 34, 76, ROSE)
    bottle(p, 134, 126, 44, 92, SKY)
    p.line((200, 96), (286, 96), LILAC, 7)
    for x in range(204, 286, 10):
        p.line((x, 98), (x, 122), LILAC, 4)
    p.save("wall_shelf")

    p = Page(88, 256, 6)  # barber pole
    p.arc(44, 24, 18, 16, GREY, 6)
    p.line((18, 44), (70, 44), GREY, 8)
    for i, y in enumerate(range(70, 230, 26)):
        p.line((24, y), (64, y - 22), RED if i % 2 else SKY, 9)
    p.poly([(20, 50), (68, 50), (68, 214), (20, 214)], GREY, 5)
    p.line((14, 222), (74, 222), GREY, 10)
    p.save("ch1_barber_pole")

    p = Page(272, 208, 7)  # coat hooks with capes
    p.line((8, 22), (264, 22), BROWN, 10)
    for x, c in ((54, ROSE), (140, SKY), (220, None)):
        p.arc(x, 38, 8, 12, GREY, 5, -90, 160)
        if c:
            p.fill((x - 22, 70, x + 24, 180), light(c))
            p.poly([(x - 8, 50), (x + 10, 50), (x + 38, 192), (x - 36, 192)], c)
    p.save("ch2_coat_hooks")

    p = Page(272, 208, 8)  # wash basin with foam and a tap
    for x, y, r in ((70, 84, 20), (104, 70, 24), (144, 76, 22), (180, 84, 18)):
        p.arc(x, y, r, r * 0.8, light(SKY, 0.3), 5, 170, 370)
    p.fill((52, 106, 216, 144), light(TEAL))
    p.poly([(24, 96), (246, 96), (206, 158), (66, 158)], TEAL)
    p.poly([(116, 160), (110, 204), (164, 204), (156, 160)], TEAL, 6, False)
    p.poly([(236, 94), (236, 44), (204, 44), (204, 60)], GREY, 7, False)
    p.save("ch3_wash_basin")

    p = Page(208, 152, 9)  # wall rack with tools and a spare gear
    p.line((8, 20), (200, 20), BROWN, 10)
    for x in (34, 82, 128, 172):
        p.line((x, 22), (x, 36), GREY, 5)
    p.line((34, 40), (34, 112), GREY, 9)
    p.arc(34, 124, 13, 13, GREY, 7, -50, 230)
    p.line((82, 38), (82, 86), RED, 12)
    p.line((82, 90), (82, 134), GREY, 6)
    p.arc(128, 60, 21, 21, TEAL, 8)
    p.arc(128, 60, 6, 6, TEAL, 5)
    p.line((172, 58), (172, 132), BROWN, 8)
    p.line((154, 48), (190, 48), GREY, 13)
    p.save("ch4_tool_rack")

if __name__ == "__main__":
    main()
