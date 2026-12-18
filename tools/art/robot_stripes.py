"""Puts the barber-pole belt on the two small machines, so they read as the assistant's crew.
The plain drawings live in art_src/robots; this writes assets/art/enemies/{dispenser,clipper}.
Run: python tools/art/robot_stripes.py"""
import numpy as np
from PIL import Image
from scipy import ndimage as nd
import make_crayon_set as M

SRC = M.ART.parents[1] / "art_src/robots"; K = 4
RED, BLUE, INK = (236, 36, 40), (40, 92, 214), (60, 20, 15)


def belt(im, corners, n=6):
    """Drawn K times as large and shrunk onto the sprite, only over its mint body.
    corners: upper left, upper right, lower right, lower left."""
    M.rng = np.random.default_rng(4); big = M.Pic(im.width * K, im.height * K)
    (a, b, c, d) = q = [np.array(p, float) * K for p in corners]; big.paper(q, 1).paper(q, 1)
    for i in range(n):
        s, t = i / n, (i + 1) / n; colour = (RED, None, BLUE)[i % 3]
        if colour: big.hatch([a + (b - a) * s, a + (b - a) * t, d + (c - d) * t, d + (c - d) * s], colour, 7, -72, 1.5, 0)
    big.line([tuple(a), tuple(b)], INK, .1, 1.15); big.line([tuple(d), tuple(c)], INK, .1, 1.15)
    lay = np.asarray(big.image().resize(im.size, Image.LANCZOS)).copy(); p = np.asarray(im).astype(int)
    mint = (p[..., 1] > p[..., 0] + 25) | ((p[..., :3].min(2) > 225) & (p[..., 3] > 150))
    lay[..., 3] = (lay[..., 3] * nd.binary_closing(nd.binary_dilation(mint), iterations=2)).astype("uint8")
    out = im.copy(); out.alpha_composite(Image.fromarray(lay, "RGBA")); return out


if __name__ == "__main__":
    for n in ("idle", "warning", "jammed"):
        belt(Image.open(SRC / f"dispenser_{n}.png").convert("RGBA"), [(17, 48), (57, 48), (57, 60), (17, 60)]).save(M.ART / f"enemies/dispenser/{n}.png")
    # the walker leans a little differently in each frame
    for n, tilt in (("walk", ((40, 37, 50, 50), (40, 38, 50, 50), (39, 39, 50, 50), (38, 39, 49, 51))), ("stunned", ((39, 39, 51, 51),))):
        strip = Image.open(SRC / f"clipper_{n}.png").convert("RGBA"); out = Image.new("RGBA", strip.size)
        for i in range(strip.width // 96):
            l, r_, lr, ll = tilt[i]
            out.paste(belt(strip.crop((i * 96, 0, i * 96 + 96, 72)), [(16, l), (78, r_), (78, lr), (16, ll)]), (i * 96, 0))
        out.save(M.ART / f"enemies/clipper/{n}.png")
