"""The mouse pointer: steel blades and red handles like the scissors of chapter 2, open and shut. Drawn large and shrunk
once, because a pointer is shown pixel for pixel. The upper-left blade is the same in both
pictures, so the tip you click with (HOTSPOT in scenes/ui/scissors_cursor.gd) never moves.
Run: python tools/art/make_cursor.py"""
import numpy as np
from PIL import Image, ImageFilter
import make_crayon_set as M

SIZE, BIG, PIVOT = 64, 300, (150, 150)
INK, STEEL, RED = (60, 20, 15), (190, 192, 202), (236, 60, 50)


def scissors(opened):
    M.rng = np.random.default_rng(5); p = M.Pic(BIG, BIG)
    at = lambda pts, deg: M.turn(pts, deg, *PIVOT)
    for side, deg in ((1, -135 + 46 * opened), (-1, -135)):  # the blade that swings, then the one that stays
        blade = at([(-4, -17), (60, -25), (176, 0), (60, 17), (-4, 17)] if side < 0 else [(-4, -17), (60, -17), (170, 0), (60, 25), (-4, 17)], deg)
        (x, y), = at([(-88, 0)], deg + side * (16 if opened else 30))
        p.line([PIVOT, (x + (PIVOT[0] - x) * .4, y + (PIVOT[1] - y) * .4)], INK, .1, 2.7)
        p.paper(blade, 1); p.hatch(blade, STEEL, 9, -60 + side * 10, 1.25, 0); p.line(blade + [blade[0]], INK, .15, 1.5)
        # red handles with one dark line round the outside
        p.curve(M.ell(x, y, 33, 29, 0, 372, 22), RED, 2.4, .15); p.curve(M.ell(x, y, 47, 43, 0, 372, 24), INK, 1.35, .2)
    p.blob(M.ell(*PIVOT, 7, 7), INK, INK, 3, 1)
    im = p.image()
    # A rim of paper keeps it readable over dark menus.
    rim = Image.new("RGBA", im.size, (255, 250, 246, 0))
    rim.putalpha(im.split()[3].filter(ImageFilter.MaxFilter(13)).filter(ImageFilter.GaussianBlur(2)).point(lambda v: min(255, int(v * 1.2))))
    rim.alpha_composite(im)
    return rim.resize((SIZE, SIZE), Image.LANCZOS)


if __name__ == "__main__":
    for name, opened in (("open", True), ("closed", False)): scissors(opened).save(M.ART / f"ui/cursor/scissors_{name}.png")
