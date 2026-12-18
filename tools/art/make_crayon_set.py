"""Every level picture in the main page's hand: one wax stroke, lifted off the ground line of
assets/art/reference/main_menu_painting.webp, draws all outlines and hatching. Paths and canvases follow
docs/art/batch3/file_list.csv, so an artist's file can replace any of these one by one.
THIS OVERWRITES THEM: don't run it again once the artist's files are in.
Needs numpy, scipy and Pillow. Run: python tools/art/make_crayon_set.py [name filter]"""
import sys, pathlib, zlib
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd
from scipy.interpolate import CubicSpline

ART = pathlib.Path(__file__).resolve().parents[2] / "assets/art"
ONLY = sys.argv[1] if len(sys.argv) > 1 else ""
INK, DECOR, GOLD, PURPLE = (60, 16, 14), (190, 146, 143), (248, 196, 34), (146, 44, 196)
PINK, PINK_INK, GREEN, GREEN_INK = (242, 92, 176), (214, 40, 134), (92, 200, 96), (30, 122, 46)
RED, RED_INK, MINT, WOOD, BLUE = (240, 82, 76), (214, 34, 30), (127, 227, 195), (186, 122, 70), (70, 160, 222)
rng = np.random.default_rng(0)

# --- the wax stroke: two clean stretches of the painted ground line, straightened
_page = np.asarray(Image.open(ART / "reference/main_menu_painting.webp").convert("RGB")).astype(float)
_dark = _page.max(2) < 150
_mid = np.array([np.where(_dark[668:712, x])[0].mean() + 668 if _dark[668:712, x].any() else 690 for x in range(_page.shape[1])])
_mid = nd.gaussian_filter1d(_mid, 5)
WAX = np.stack([nd.map_coordinates(_page[:, x].min(1), [_mid[x] + np.linspace(-8, 8, 27)], order=1)
                for x in list(range(305, 455)) + list(range(1074, 1176))], 1)
WAX = nd.zoom(np.clip((236 - WAX) / 150, 0, 1), (1, 1.35), order=1)
WAX *= np.clip((13.5 - abs(np.arange(27) - 13)) / 4, 0, 1)[:, None]


def wobble(n, amp):
    def wave(s):
        q = nd.gaussian_filter1d(rng.standard_normal(n + 900), s)
        return (q / q.std())[450:-450]
    return (wave(66) * 4.8 + wave(21) * 2.3) * amp


class Pic:
    """A transparent canvas (2x game pixels) drawn on with the wax stroke."""
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.k = 1.0  # shrinks a drawing's points, never its wax
        self.a = np.zeros((h, w, 4)); self.a[..., :3] = 60

    def _over(self, box, col, alpha):
        x0, y0, x1, y1 = box; r = self.a[y0:y1, x0:x1]; al = alpha[..., None]
        out = al + r[..., 3:] * (1 - al)
        r[..., :3] = np.where(out > 0, (col * al + r[..., :3] * r[..., 3:] * (1 - al)) / np.maximum(out, 1e-6), r[..., :3])
        r[..., 3:] = out

    def _at(self, pts): return pts if self.k == 1 else [(x * self.k, y * self.k) for x, y in pts]

    def line(self, pts, col=INK, amp=1.0, th=1.0, over=5, jit=1.6):
        t_ = th * .56; pts = self._at(pts)
        for p, q in zip(pts, pts[1:]):
            p = np.array(p, float) + rng.normal(0, jit, 2); q = np.array(q, float) + rng.normal(0, jit, 2)
            length = np.hypot(*(q - p))
            if length < 1.5: continue
            u = (q - p) / length; n = np.array([-u[1], u[0]]); m = int(12 * th + 16 * amp + 4)
            lo = np.maximum(np.minimum(p, q) - m, 0).astype(int); hi = np.minimum(np.maximum(p, q) + m, [self.w, self.h]).astype(int)
            if (hi <= lo).any(): continue
            yy, xx = np.mgrid[lo[1]:hi[1], lo[0]:hi[0]]
            t = (xx - p[0]) * u[0] + (yy - p[1]) * u[1]; d = (xx - p[0]) * n[0] + (yy - p[1]) * n[1]
            N = int(length) + 2 * over + 4; w = wobble(N, amp); w -= np.linspace(w[0], w[-1], N)
            d = d - w[np.clip(t + over, 0, N - 1).astype(int)]
            al = nd.map_coordinates(WAX, [d / t_ + 13, (t + rng.uniform(0, 300)) % (WAX.shape[1] - 1)], order=1)
            al = al * ((t > -over) & (t < length + over))
            self._over((lo[0], lo[1], hi[0], hi[1]), np.array(col) * rng.uniform(.93, 1.05), al)
        return self

    def curve(self, pts, col=INK, th=1.0, amp=.22):
        return self.line(pts, col, amp, th, over=3, jit=.7)

    def paper(self, poly, alpha=.85):
        """Bare paper behind a solid thing, so scenery never shows through its gaps."""
        poly = self._at(poly)
        m = Image.new("L", (self.w, self.h)); ImageDraw.Draw(m).polygon([tuple(p) for p in poly], fill=255)
        self._over((0, 0, self.w, self.h), np.array((253, 247, 245)), nd.gaussian_filter(np.asarray(m) / 255., 1) * alpha)
        return self

    def hatch(self, poly, col, gap=8.0, ang=-50, th=.9, drop=.025):
        poly = self._at(poly)
        m = Image.new("L", (self.w, self.h)); ImageDraw.Draw(m).polygon([tuple(p) for p in poly], fill=255); m = np.asarray(m) > 0
        P = np.array(poly, float); c = (P.max(0) + P.min(0)) / 2; R = np.hypot(*np.ptp(P, 0)) / 2 + 4
        u = np.array([np.cos(np.radians(ang)), np.sin(np.radians(ang))]); n = np.array([-u[1], u[0]])
        layer = Pic(self.w, self.h); ts = np.arange(-R, R, 2)
        for k in np.arange(-R, R, gap * 1.25):
            if rng.random() < drop: continue
            xy = (c + n * k)[None] + ts[:, None] * u; ok = (xy >= 0).all(1) & (xy[:, 0] < self.w) & (xy[:, 1] < self.h)
            ok[ok] = m[xy[ok][:, 1].astype(int), xy[ok][:, 0].astype(int)]
            # a hollow shape is crossed more than once: one stroke per crossing
            lab, count = nd.label(ok)
            for i in range(1, count + 1):
                run = ts[lab == i]
                if len(run) < 3: continue
                a, b = run[0] + rng.uniform(-2, 3), run[-1] + rng.uniform(-3, 2)
                layer.line([c + n * (k + rng.normal(0, .8)) + u * a, c + n * (k + rng.normal(0, 1.3)) + u * b], col, .45, th, 3, .5)
        al = layer.a[..., 3]
        self._over((0, 0, self.w, self.h), layer.a[..., :3], al)
        return self

    def shape(self, poly, ink, fill=None, gap=8.0, th=1.0, amp=.6, back=0.0, fth=.9):
        if back: self.paper(poly, back)
        if fill: self.hatch(poly, fill, gap, th=fth)
        return self.line(list(poly) + [poly[0]], ink, amp, th)

    def blob(self, poly, ink, fill=None, gap=8.0, th=1.0, back=0.0, fth=.9):
        if back: self.paper(poly, back)
        if fill: self.hatch(poly, fill, gap, th=fth, drop=0)
        return self.curve(list(poly) + [poly[0]], ink, th)

    def dot(self, x, y, r, col):
        return self.hatch(ell(x, y, r, r), col, 3.2, th=.6, drop=0)

    def image(self):
        return Image.fromarray(np.dstack([self.a[..., :3], self.a[..., 3] * 255]).clip(0, 255).astype("uint8"), "RGBA")


def ell(cx, cy, rx, ry, a0=0.0, a1=360.0, n=26):
    """A child's circle: never round, never symmetrical."""
    p1, p2 = rng.uniform(0, 6, 2); k = .02 + min(.03, .9 / max(rx, 1)); a = np.radians(np.linspace(a0, a1, n))
    return list(zip(cx + rx * (1 + k * np.sin(3 * a + p1) + .6 * k * np.sin(7 * a + p2)) * np.cos(a),
                    cy + ry * (1 + k * np.sin(2 * a + p2) + .6 * k * np.sin(5 * a + p1)) * np.sin(a)))


PICS = {}
def pic(path, w, h, *args):
    def add(fn): PICS[path] = (w, h, fn, args); return fn
    return add


# --- ground -------------------------------------------------------------------------
for i in range(1, 7):
    PICS[f"ground/line_{i}"] = (1024, 64, lambda p: p.line([(-4, 32), (1028, 32)], INK, 1.15, 1.25, 8, .3), ())
def shelf(p, tiles):
    w = p.w; top = [(14, 17), (w - 14, 15)]
    board = [(15, 17), (w - 15, 15), (w - 18, 39), (18, 41)]
    p.shape(board, INK, WOOD, 9, 1.05, .55, .9)
for n in (2, 3, 4): PICS[f"ground/shelf_{n}"] = (n * 64 + 32, 64, shelf, (n,))


# --- obstacles, each painted at its own size ------------------------------------------
def gel(p):
    w, h = p.w, p.h; j = lambda: rng.uniform(-3, 3)
    n = 13; top = [(17 + (w - 34) * i / (n - 1), 26 - 10 * abs(np.sin(i * 1.05 + .4)) + j() * .5) for i in range(n)]
    poly = top + [(w - 17 + j(), h * .5), (w - 17 + j(), h - 16), (17 + j(), h - 16), (17 + j(), h * .5)]
    p.paper(poly, .8); p.hatch(poly, PINK, 8.5); p.curve(top, PINK_INK, 1.05)
    p.line([top[-1], (w - 17 + j(), h - 16), (17 + j(), h - 16), top[0]], PINK_INK, .8, 1.05)
for h in (160, 192, 256, 416): PICS[f"obstacles/gel_64x{h}"] = (160, h * 2 + 32, gel, ())
def staff_door(p):
    """Planks, so nobody takes it for the green way out."""
    w, h = p.w, p.h; j = lambda: rng.uniform(-3, 3)
    q = [(19 + j(), 18), (w / 2, 15), (w - 18 + j(), 18), (w - 20 + j(), h / 2), (w - 18 + j(), h - 17), (w / 2, h - 14), (18 + j(), h - 17), (21 + j(), h * .45)]
    p.paper(q, .95); p.hatch(q, (206, 146, 92), 8, -88)
    for x in (w * .4, w * .6): p.line([(x + j(), 20), (x + j(), h - 18)], (122, 68, 34), .6, .7)
    p.line(q + [q[0]], INK, .7, 1.0); p.blob(ell(w - 33, h - 78, 7, 7), INK, GOLD, 3.5, .7, .97, .7)
for h in (96, 128, 160, 448): PICS[f"obstacles/staff_door_32x{h}"] = (96, h * 2 + 32, staff_door, ())
def door_sign(p, bells):
    """Hangs on a door that waits for bells: one line each (Door draws them)."""
    q = [(6, 6), (46, 4), (48, p.h - 6), (5, p.h - 5)]; p.paper(q, 1).paper(q, 1); p.line(q + [q[0]], INK, .25, .7)
for n in (1, 2, 3): PICS[f"props/door_sign_{n}"] = (52, 14 + n * 30, door_sign, (n,))
def door_bell(p, rung):
    ink, fill = (INK, GOLD) if rung else (DECOR, None)
    p.blob([(9, 24), (11, 13), (18, 7), (25, 13), (27, 24)], ink, fill, 3.5, .6, .97); p.line([(6, 25), (30, 25)], ink, .05, .65); p.blob(ell(18, 5, 2.6, 2.6, n=8), ink, fill, 3, .45)
PICS["props/door_bell_off"] = (36, 30, door_bell, (False,)); PICS["props/door_bell_on"] = (36, 30, door_bell, (True,))
def block(p):
    w, h = p.w, p.h; j = lambda: rng.uniform(-3, 3)
    p.shape([(18 + j(), 18 + j()), (w - 18 + j(), 18 + j()), (w - 18 + j(), h - 18 + j()), (18 + j(), h - 18 + j())], INK, WOOD, 9.5, 1.1, .7, .92)
for w, h in ((64, 32), (320, 32), (64, 96), (32, 128), (32, 192)): PICS[f"obstacles/block_{w}x{h}"] = (w * 2 + 32, h * 2 + 32, block, ())
def dye_pool(p):
    body = Pic(960, 160); body.hatch([(-30, 22), (990, 22), (990, 190), (-30, 190)], PURPLE, 6.6, -38, 1.05, .03); hatch = body.a.copy()
    for f in range(3):
        one = Pic(960, 160); x = np.linspace(-6, 966, 110); ph = f * 2 * np.pi / 3
        y = 20 + 6 * np.sin(x / 33 + ph) + 3 * np.sin(x / 15 - ph) + 2 * np.sin(x / 71 + ph)
        one.paper(list(zip(x, y)) + [(966, 170), (-6, 170)], .9)
        cut = hatch.copy(); line = np.interp(np.arange(960), x, y); cut[..., 3] *= np.arange(160)[:, None] > line
        one._over((0, 0, 960, 160), cut[..., :3], cut[..., 3]); one.curve(list(zip(x, y)), (104, 22, 150), 1.1, .12)
        p.a[f * 160:(f + 1) * 160] = one.a
PICS["obstacles/dye_pool"] = (960, 480, dye_pool, ())


# --- props ------------------------------------------------------------------------------
def exit_door(p, opened):
    frame = [(34, 76), (158, 70), (154, 282), (30, 284)]
    for x, y in ((62, 34), (124, 31)):
        p.line([(x, y + 14), (x + 1, 68)], GREEN_INK, .3, .9)
        p.blob(ell(x, y, 15, 15), INK, GOLD if opened else None, 4, .85, .9, .8)
        if opened:
            for a in (-130, -90, -50): p.line([(x + 23 * np.cos(np.radians(a)), y + 23 * np.sin(np.radians(a))), (x + 33 * np.cos(np.radians(a)), y + 33 * np.sin(np.radians(a)))], GOLD, .1, .8, 1, .3)
    if opened:
        p.paper(frame, .95); p.line(frame + [frame[0]], GREEN_INK, .7, 1.1)
        leaf = [(154, 74), (186, 92), (184, 270), (152, 282)]; p.shape(leaf, GREEN_INK, GREEN, 8, 1, .5, .9); p.blob(ell(174, 184, 7, 8), INK, GOLD, 3.5, .7, 0, .7)
        p.line([(56, 160), (120, 158)], GOLD, .4, 1.1); p.line([(98, 140), (122, 158), (100, 178)], GOLD, .2, 1.1)
    else:
        p.shape(frame, GREEN_INK, GREEN, 8.5, 1.15, .8, .92); p.line([(50, 96), (138, 92), (136, 160), (49, 162), (50, 96)], GREEN_INK, .5, .8)
        p.blob(ell(134, 196, 11, 11), INK, GOLD, 4, .8, .9, .8)
PICS["props/exit_door_closed"] = (192, 288, exit_door, (False,)); PICS["props/exit_door_open"] = (192, 288, exit_door, (True,))
def lever(p, side):
    top = (72 + side * 34, 36)
    p.line([(72 + side * 5, 100), top], INK, .35, 1.35)
    p.blob(ell(*top, 19, 19), INK, GOLD, 4.5, 1, .95, 1.0)
    base = ell(72, 138, 46, 42, 180, 360, 18); p.blob(base, INK, GOLD, 5.5, 1.1, .95, 1.0)
PICS["props/lever_off"] = (144, 144, lever, (-1,)); PICS["props/lever_on"] = (144, 144, lever, (1,))
def bell(p, rung):
    p.blob(ell(32, 58, 22, 30, 180, 360, 18), INK, GOLD, 4, .62, .95, .8); p.line([(6, 64), (58, 63)], INK, .2, .95); p.line([(32, 28), (32, 20)], INK, .1, .7); p.blob(ell(32, 14, 6, 6), INK, GOLD, 3, .5, .9, .6)
    if rung:
        for s in (-1, 1): p.curve(ell(32, 34, 27, 24, 90 + s * 62, 90 + s * 98, 6), INK, .55); p.curve(ell(32, 24, 28, 22, 270 + s * 30, 270 + s * 52, 5), INK, .55)
PICS["props/bell_idle"] = (64, 72, bell, (False,)); PICS["props/bell_rung"] = (64, 72, bell, (True,))
def chair_art(p, ox, oy, k, ink, fill, seat, legs, gap=7.0, th=1.0, cut=False):
    q = lambda pts: [(ox + x * k, oy + y * k) for x, y in pts]
    for a, b in (((36, 118), (31, 146)), ((56, 122), (54, 148)), ((86, 121), (89, 147)), ((102, 112), (108, 142))): p.line(q([a, b]), legs, .2, th)
    back = [(50, 78), (48, 48), (57, 22), (78, 8), (102, 9), (117, 26), (118, 58), (108, 92), (96, 106)]
    p.blob(q(back), ink, fill, gap, th, .9)
    arm = ell(30, 80, 22, 17, 0, 360, 18); p.blob(q(arm), ink, fill, gap, th, .9)
    base = [(14, 92), (20, 112), (44, 122), (82, 122), (104, 110), (108, 92), (60, 84)]; p.blob(q(base), ink, fill, gap, th, .9)
    p.blob(q(ell(62, 94, 37, 13, 0, 360, 20)), ink, seat, gap, th * .9, .95)
    if cut:
        for x, y, c in ((44, 90, PINK_INK), (60, 97, (30, 80, 220)), (76, 91, PINK_INK)): p.curve(q([(x, y), (x + 6, y - 4), (x + 12, y)]), c, .7)
PICS["props/chair"] = (128, 150, chair_art, (0, 0, 1, RED_INK, RED, (236, 130, 214), INK)); PICS["props/chair_used"] = (128, 150, chair_art, (0, 0, 1, RED_INK, RED, (236, 130, 214), INK, 7.0, 1.0, True))
def iron(p, col, ink, steam):
    p.curve([(92, 50), (102, 54), (110, 44), (121, 50)], INK, .65)
    p.shape([(8, 50), (84, 46), (90, 58), (10, 60)], ink, col, 5.5, .62, .2, .95, .6)
    p.shape([(8, 40), (80, 24), (92, 34), (88, 42), (10, 48)], ink, col, 5.5, .62, .2, .95, .6)
    for i in range(3 if steam else 0): x = 26 + i * 22; p.curve([(x, 24 - i * 2), (x + 5, 18 - i * 2), (x - 1, 12 - i * 2), (x + 4, 5)], (244, 150, 30), .7)
for n, c, k, s in (("cold", (110, 214, 208), (22, 120, 118), False), ("warm", GOLD, (196, 120, 10), False), ("hot", RED, RED_INK, True)): PICS[f"props/iron_{n}"] = (128, 64, iron, (c, k, s))
def dryer(p, on):
    p.line([(160, 222), (186, 232), (214, 226)], INK, .5, .8)
    p.shape([(68, 226), (78, 212), (146, 212), (156, 226), (152, 238), (70, 238)], RED_INK, RED, 7, 1, .3, .92)
    p.shape([(98, 158), (126, 158), (130, 212), (95, 212)], RED_INK, RED, 7, 1, .35, .92)
    body = [(82, 50), (70, 78), (60, 112), (70, 146), (96, 164), (130, 164), (154, 146), (164, 112), (154, 78), (142, 50)]
    p.blob(body, RED_INK, RED, 8.5, 1.1, .92)
    p.blob(ell(112, 42, 38, 15), RED_INK, (150, 22, 24), 5, 1.05, .95)
    for i in range(3): p.line([(92, 96 + i * 15), (132, 94 + i * 15)], RED_INK, .5, .95)
    p.blob(ell(112, 190, 8, 8), INK, GOLD if on else None, 3.5, .7, .95, .7)
PICS["props/dryer_on"] = (220, 244, dryer, (True,)); PICS["props/dryer_off"] = (220, 244, dryer, (False,))
def shower(p):
    c, k = (206, 170, 236), (128, 78, 178); p.line([(84, -4), (85, 46)], k, .4, 1.1)
    dome = ell(84, 92, 70, 50, 180, 360, 20); p.blob(dome, k, c, 8, 1.05, .92)
    for i in range(6): p.dot(34 + i * 20, 103 + (i % 2) * 3, 4.5, BLUE)
PICS["props/shower"] = (168, 118, shower, ())
def tonic(p):
    p.blob(ell(24, 49, 17, 18), INK, (120, 216, 224), 5, .7, .95, .75); p.shape([(18, 18), (30, 18), (30, 32), (18, 32)], INK, None, 5, .65, .15, .9); p.shape([(15, 8), (33, 8), (32, 17), (16, 17)], INK, GOLD, 4, .65, .15, .9, .7)
    p.hatch([(24, 58), (15, 48), (17, 42), (24, 45), (31, 42), (33, 48)], PINK_INK, 3, th=.6, drop=0)
PICS["props/tonic"] = (48, 72, tonic, ())


# --- background furniture: one dusty red, exactly the same stroke --------------------------
D = dict(ink=DECOR, fill=DECOR)
def bottle(p, x, w, h, base, pump=False, gap=13.0):
    y = base; p.shape([(x, y), (x, y - h * .62), (x + w * .3, y - h * .78), (x + w * .7, y - h * .78), (x + w, y - h * .62), (x + w, y)], gap=gap, amp=.35, **D)
    if pump: p.line([(x + w * .5, y - h * .78), (x + w * .5, y - h * .97), (x + w * 1.05, y - h * .95)], DECOR, .25)
    else: p.shape([(x + w * .32, y - h * .78), (x + w * .68, y - h * .78), (x + w * .66, y - h * .95), (x + w * .34, y - h * .95)], DECOR, amp=.2)
def mirror(p, cx, cy, rx, ry):
    p.curve(ell(cx, cy, rx, ry, 0, 372, 34), DECOR, 1.1, .3); p.curve(ell(cx + 4, cy - 3, rx - 9, ry - 11, 40, 250, 22), DECOR, .9, .3)
    p.line([(cx - rx * .4, cy + ry * .15), (cx + rx * .2, cy - ry * .45)], DECOR, .5); p.line([(cx - rx * .2, cy + ry * .45), (cx + rx * .45, cy - ry * .15)], DECOR, .5)
PICS["decor/mirror"] = (280, 400, lambda p: mirror(p, 140, 200, 122, 182), ())
def mirror_stand(p):
    mirror(p, 160, 230, 142, 214); p.line([(146, 446), (144, 548)], DECOR, .5, 1.1); p.line([(176, 446), (178, 548)], DECOR, .5, 1.1); p.blob(ell(160, 570, 78, 24), gap=12, **D)
PICS["decor/mirror_stand"] = (320, 600, mirror_stand, ())
PICS["decor/salon_chair"] = (400, 420, lambda p: chair_art(p, -22, -14, 2.9, DECOR, DECOR, None, DECOR, 17.0, 1.1), ())
def hood_dryer(p):
    p.line([(160, 250), (162, 430)], DECOR, .6, 1.3); p.blob(ell(162, 452, 84, 22), gap=13, **D)
    p.blob(ell(160, 160, 132, 136, 180, 360, 22) + [(292, 176), (250, 240), (70, 240), (28, 176)], gap=16, **D); p.curve(ell(160, 212, 84, 30), DECOR); p.line([(110, 96), (130, 70)], DECOR, .3); p.line([(130, 108), (158, 72)], DECOR, .3)
PICS["decor/hood_dryer"] = (320, 480, hood_dryer, ())
def wall_shelf(p):
    p.line([(6, 138), (314, 134)], DECOR, .8, 1.3); p.line([(52, 138), (62, 166)], DECOR, .3); p.line([(262, 136), (252, 164)], DECOR, .3)
    bottle(p, 34, 52, 96, 132, True); bottle(p, 104, 42, 116, 132); bottle(p, 160, 46, 78, 132); p.line([(228, 108), (292, 104)], DECOR, .4, 1.3)
    for i in range(6): p.line([(232 + i * 11, 110), (233 + i * 11, 128)], DECOR, .1, .85)
PICS["decor/wall_shelf"] = (320, 176, wall_shelf, ())
def big_shelf(p):
    for y in (150, 296): p.line([(8, y + 3), (472, y - 3)], DECOR, .9, 1.35)
    p.line([(28, 20), (24, 312)], DECOR, .7, 1.1); p.line([(452, 16), (456, 312)], DECOR, .7, 1.1)
    for x, w, h, b, u in ((52, 54, 112, 146, True), (122, 44, 84, 146, False), (182, 50, 126, 146, False), (248, 58, 92, 146, True), (330, 46, 116, 146, False), (388, 44, 80, 146, False), (60, 48, 90, 290, False), (124, 56, 118, 290, True), (356, 60, 108, 290, False)): bottle(p, x, w, h, b, u)
    for i in range(3): p.shape([(214, 288 - i * 26), (330, 286 - i * 26), (332, 264 - i * 26), (212, 266 - i * 26)], DECOR, amp=.3)
PICS["decor/big_shelf"] = (480, 320, big_shelf, ())
def towels(p):
    for i in range(3): y = 80 - i * 25; p.blob([(12, y), (8, y - 11), (14, y - 21), (172, y - 22), (184, y - 12), (178, y - 1)], gap=15, **D)
PICS["decor/towels"] = (192, 88, towels, ())
PICS["decor/bottle_tall"] = (72, 128, lambda p: bottle(p, 12, 46, 118, 122, True), ())
def bottles_group(p): bottle(p, 8, 44, 70, 106, True); bottle(p, 64, 46, 102, 106); bottle(p, 122, 42, 62, 106)
PICS["decor/bottles_group"] = (176, 112, bottles_group, ())
def stool(p):
    p.line([(64, 62), (65, 112)], DECOR, .3, 1.3); p.line([(65, 110), (22, 144)], DECOR, .3); p.line([(65, 110), (108, 143)], DECOR, .3); p.line([(65, 110), (66, 146)], DECOR, .3)
    for x in (19, 66, 110): p.curve(ell(x, 153, 9, 9), DECOR, .9)
    p.blob(ell(64, 42, 54, 20), gap=11, **D)
PICS["decor/stool"] = (128, 168, stool, ())
def plant(p):
    for x, y, r, a in ((30, 60, 34, 60), (66, 34, 38, 90), (106, 58, 36, 120), (44, 104, 28, 35), (98, 104, 28, 145)):
        u = np.array([np.cos(np.radians(a)), np.sin(np.radians(a))]); n = np.array([-u[1], u[0]]); c = np.array([x, y]); p.line([(68, 146), tuple(c + u * r * .8)], DECOR, .4, .9)
        p.blob([tuple(c - u * r * .85), tuple(c - u * r * .2 + n * r * .42), tuple(c + u * r * .8), tuple(c - u * r * .2 - n * r * .42)], gap=12, **D)
    p.shape([(30, 146), (106, 144), (94, 200), (42, 201)], gap=13, amp=.4, **D)
PICS["decor/plant"] = (136, 208, plant, ())
def lamp(p):
    p.line([(64, -4), (65, 146)], DECOR, .7); p.blob(ell(64, 208, 18, 16, 0, 180, 10), DECOR); p.shape([(44, 148), (86, 147), (120, 206), (8, 208)], gap=14, amp=.5, **D)
PICS["decor/lamp"] = (128, 240, lamp, ())
def poster(p):
    p.line([(12, 12), (165, 8), (168, 212), (9, 214), (12, 12)], DECOR, .7, 1.1)
    p.curve(ell(88, 136, 38, 40), DECOR); p.blob([(46, 128), (42, 92), (70, 60), (116, 58), (146, 36), (140, 78), (126, 100), (90, 102), (62, 106)], gap=11, **D); p.dot(76, 134, 5, DECOR); p.dot(102, 133, 5, DECOR)
    p.line([(48, 194), (130, 191)], DECOR, .5)
PICS["decor/poster"] = (176, 224, poster, ())
def clock(p): p.curve(ell(60, 60, 49, 48, 0, 375, 30), DECOR, 1.15, .3); p.line([(60, 61), (59, 27)], DECOR, .2); p.line([(60, 61), (83, 72)], DECOR, .2)
PICS["decor/clock"] = (120, 120, clock, ())
def hair_pile(p, flip):
    for i in range(7):
        x = 10 + i * 13; y = 34 - (i % 3) * 5; s = -1 if (i + flip) % 2 else 1; p.curve([(x, y), (x + 9, y - 8 * s - 3), (x + 18, y - 2), (x + 25, y + 3 * s - 3)], DECOR, .85)
PICS["decor/hair_pile_1"] = (112, 40, hair_pile, (0,)); PICS["decor/hair_pile_2"] = (112, 40, hair_pile, (1,))
def barber_pole(p):
    p.curve(ell(44, 24, 22, 17), DECOR); p.line([(12, 46), (76, 44)], DECOR, .3, 1.3); p.line([(12, 212), (76, 210)], DECOR, .3, 1.3); p.line([(20, 46), (18, 212)], DECOR, .6); p.line([(68, 45), (70, 210)], DECOR, .6); p.blob(ell(44, 224, 20, 15, 0, 180, 10), DECOR)
    for i in range(5): y = 66 + i * 32; p.hatch([(22, y + 18), (66, y - 12), (66, y + 2), (22, y + 32)], DECOR, 5, -34, .9, 0)
PICS["decor/ch1_barber_pole"] = (88, 256, barber_pole, ())
def coat_hooks(p):
    p.line([(8, 24), (264, 20)], DECOR, .6, 1.5)
    for x in (62, 136, 208): p.curve([(x, 24), (x + 1, 42), (x - 10, 48), (x - 15, 38)], DECOR, .9)
    for x in (56, 202): p.shape([(x - 8, 54), (x + 8, 54), (x + 46, 188), (x + 18, 198), (x - 6, 188), (x - 44, 196)], gap=15, amp=.6, **D)
PICS["decor/ch2_coat_hooks"] = (272, 208, coat_hooks, ())
def wash_basin(p):
    for x, y, r in ((96, 54, 22), (132, 42, 26), (168, 56, 20), (118, 18, 10), (158, 12, 8)): p.curve(ell(x, y, r, r * .9), DECOR, .9)
    p.line([(226, 76), (228, 28), (200, 26), (199, 42)], DECOR, .3, 1.2)
    p.blob([(24, 76), (248, 72), (226, 122), (186, 142), (88, 143), (44, 122)], gap=15, **D); p.shape([(112, 144), (164, 143), (178, 202), (98, 203)], gap=14, amp=.4, **D)
PICS["decor/ch3_wash_basin"] = (272, 208, wash_basin, ())
def tool_rack(p):
    p.line([(6, 20), (202, 17)], DECOR, .5, 1.5); p.line([(32, 22), (33, 106)], DECOR, .4, 1.6); p.curve(ell(33, 124, 14, 14, -60, 240, 14), DECOR, 1.1)
    p.shape([(72, 26), (90, 26), (89, 74), (73, 74)], gap=10, amp=.2, **D); p.line([(81, 76), (82, 132)], DECOR, .3, 1.0)
    p.curve(ell(126, 60, 24, 24), DECOR); p.curve(ell(126, 60, 8, 8), DECOR, .8)
    for a in range(0, 360, 60): p.line([(126 + 25 * np.cos(np.radians(a)), 60 + 25 * np.sin(np.radians(a))), (126 + 33 * np.cos(np.radians(a)), 60 + 33 * np.sin(np.radians(a)))], DECOR, .1, 1.1, 1, .3)
    p.line([(178, 44), (179, 136)], DECOR, .4, 1.4); p.shape([(158, 28), (200, 27), (200, 48), (158, 49)], gap=9, amp=.2, **D)
PICS["decor/ch4_tool_rack"] = (208, 152, tool_rack, ())

# --- header: the same door as the exits, the same stroke, drawn at 2x its size on screen -------
# Four crooked doors; door i keeps its shape in every state and only changes colour.
DOORS = [[(22, 30), (52, 20), (84, 24), (88, 70), (80, 130), (50, 137), (18, 133), (24, 84)],
         [(34, 20), (60, 27), (94, 18), (86, 76), (90, 134), (58, 130), (26, 138), (22, 78)],
         [(18, 22), (50, 26), (78, 16), (90, 72), (92, 132), (60, 138), (28, 130), (26, 74)],
         [(28, 26), (58, 17), (90, 28), (82, 80), (84, 138), (54, 131), (20, 134), (30, 72)]]
def hud_door(p, shape, ink, fill):
    q = [(x + rng.uniform(-1.5, 1.5), y + rng.uniform(-1.5, 1.5)) for x, y in shape]
    p.paper(q, .85)
    if fill: p.hatch(q, fill, 8.0, -52 + rng.uniform(-8, 8), 1.0)
    p.line(q + [q[0]], ink, .9, 1.15); kx, ky = q[3][0] - 17, q[3][1] + 6
    p.blob(ell(kx, ky, 6, 7), INK if fill else ink, GOLD if fill else None, 3, .6, .9, .6)
for i, shape in enumerate(DOORS, 1):
    PICS[f"ui/hud/room_done_{i}"] = (112, 156, hud_door, (shape, GREEN_INK, GREEN))
    PICS[f"ui/hud/room_current_{i}"] = (112, 156, hud_door, (shape, INK, None))
    PICS[f"ui/hud/room_todo_{i}"] = (112, 156, hud_door, (shape, DECOR, None))
def heart(p, full):
    t = np.linspace(0, 2 * np.pi, 27); k = rng.uniform(.96, 1.04, 27); k[-1] = k[0]
    q = [(42 + 2.15 * a * 16 * np.sin(u) ** 3, 40 - 2.2 * a * (13 * np.cos(u) - 5 * np.cos(2 * u) - 2 * np.cos(3 * u) - np.cos(4 * u))) for u, a in zip(t, k)]
    if full: p.paper(q, .9); p.hatch(q, RED, 6.5, drop=0); p.curve(q, RED_INK, 1.0)
    else: p.curve(q, DECOR, 1.0)
PICS["ui/hud/heart_full"] = (84, 86, heart, (True,)); PICS["ui/hud/heart_empty"] = (84, 86, heart, (False,))
def pause(p, hover):
    p.paper(ell(64, 64, 46, 46), .8)
    p.curve(ell(64, 64, 45, 44, -60, 330, 30), INK, 1.15, .3)
    for x in (50, 78):
        for d in (-4, 0, 4): p.line([(x + d, 44), (x + d + rng.uniform(-1, 1), 84)], INK, .15, 1.0)
    if hover: p.curve(ell(64, 64, 57, 56, 20, 400, 34), GOLD, 1.15, .3)
PICS["ui/hud/pause"] = (128, 128, pause, (False,)); PICS["ui/hud/pause_hover"] = (128, 128, pause, (True,))
def boss_bar(p):
    q = [(30, 18), (380, 14), (730, 19), (747, 34), (748, 66), (729, 83), (380, 86), (31, 82), (13, 67), (12, 35)]
    p.paper(q, .9); p.line(q + [q[0]], INK, .55, 1.15)
PICS["ui/hud/boss_bar"] = (760, 100, boss_bar, ())
def boss_seg(p, full):
    q = [(5, 5), (59, 4), (60, 27), (4, 28)]
    if full: p.hatch(q, RED, 5, th=1.0, drop=0); p.hatch(q, RED_INK, 13, -46, .8)
    else: p.hatch(q, DECOR, 14, th=.8)
PICS["ui/hud/boss_seg_full"] = (64, 32, boss_seg, (True,)); PICS["ui/hud/boss_seg_empty"] = (64, 32, boss_seg, (False,))

# --- chapter map: shown at exactly this size on the 1672 px page, so the wax is as broad as the main page's ---
def soft(pts, n=4):
    """A closed outline rounded through its points."""
    q = np.array(list(pts) + [pts[0]], float); at = np.arange(len(q))
    return [tuple(v) for v in CubicSpline(at, q, bc_type="periodic")(np.linspace(0, len(q) - 1, (len(q) - 1) * n + 1)[:-1])]
def turn(pts, deg, ox, oy):
    c, s = np.cos(np.radians(deg)), np.sin(np.radians(deg)); return [(ox + x * c - y * s, oy + x * s + y * c) for x, y in pts]
def tint(locked):
    """A chapter that is still locked is only an outline, in the colour of the doors you haven't reached."""
    return (lambda ink: DECOR if locked else ink), (lambda fill: None if locked else fill)
def map_chair(p, locked):
    ink, fill = tint(locked); r, red = ink(RED_INK), fill(RED)
    for a, b in (((112, 318), (102, 384)), ((168, 326), (164, 388)), ((252, 324), (262, 386)), ((300, 304), (320, 376))):
        for d in (-4, 4): p.line([(a[0] + d, a[1]), (b[0] + d, b[1])], ink(INK), .25, 1)
    p.blob(soft([(196, 220), (184, 150), (206, 72), (254, 26), (312, 24), (352, 62), (362, 136), (346, 222), (318, 284), (250, 290)]), r, red, 10, 1, .92)
    p.blob(soft([(66, 214), (84, 176), (126, 162), (170, 178), (190, 216), (166, 252), (108, 262), (74, 246)]), r, red, 10, 1, .95)
    p.blob(soft([(82, 244), (90, 296), (138, 326), (218, 334), (296, 318), (326, 278), (322, 236), (200, 222)]), r, red, 10, 1, .95)
    p.blob(ell(206, 256, 104, 34), r, fill((236, 130, 214)), 9, .95, .97)
def map_scissors(p, locked):
    ink, fill = tint(locked)
    px, py = 178, 206
    for deg, side in ((-46, 1), (-14, -1)):
        p.blob(soft(turn([(-14, -13), (66, -24), (150, -20), (214, 2), (150, 14), (66, 17), (-14, 13)], deg, px, py), 3), ink(INK), fill((176, 178, 190)), 9, 1, .95)
    for ox, oy, deg in ((88, 160, 30), (112, 310, 118)):
        p.blob(turn([(-8, -15), (70, -11), (70, 12), (-8, 15)], np.degrees(np.arctan2(py - oy, px - ox)), ox + (px - ox) * .42, oy + (py - oy) * .42), ink(RED_INK), fill(RED), 8, .95, .97)
        ring, hole = turn(ell(0, 0, 74, 56, 0, 360, 26), deg, ox, oy), turn(ell(0, 0, 38, 25, 0, 360, 18), deg, ox, oy)
        p.paper(ring, .95)
        if not locked: p.hatch(ring + [ring[0]] + [hole[0]] + hole[::-1], RED, 9, th=.95, drop=0)
        p.curve(ring + [ring[0]], ink(RED_INK), 1); p.curve(hole + [hole[0]], ink(RED_INK), .95)
    p.blob(ell(px, py, 17, 17), ink(INK), fill((150, 150, 158)), 6, .9, 1)
    p.blob(ell(316, 340, 84, 92, 180, 360, 22), ink(INK), fill(GOLD), 9, 1, .95)
    p.shape([(214, 344), (418, 341), (424, 372), (208, 376)], ink(INK), fill(WOOD), 9, 1, .4, .97)
    p.line([(316, 246), (317, 228)], ink(INK), .2, 1.1); p.blob(ell(316, 214, 30, 16), ink(INK), fill(GOLD), 7, .95, .97)
def map_dryer(p, locked):
    ink, fill = tint(locked)
    q = CubicSpline(range(9), [(300, 300), (298, 344), (322, 376), (362, 368), (374, 338), (350, 328), (346, 358), (384, 372), (426, 336)]); p.curve([tuple(v) for v in q(np.linspace(0, 8, 33))], ink(INK), .85)
    p.blob(soft([(268, 176), (326, 172), (330, 240), (322, 304), (282, 306), (268, 244)]), ink(RED_INK), fill(RED), 10, 1, .95)
    p.blob(soft([(126, 70), (190, 48), (262, 16), (336, 14), (394, 50), (414, 108), (392, 166), (330, 194), (256, 188), (190, 168), (128, 156)]), ink(RED_INK), fill(RED), 10.5, 1, .95)
    p.blob(ell(124, 113, 24, 50), ink(RED_INK), fill((196, 24, 62)), 7, 1, .97)
    for i in range(3): p.curve([(318 + j * 17, 76 + i * 28 + 6 * np.sin(j * 1.6 + i)) for j in range(5)], ink(RED_INK), .9)
    p.blob(ell(298, 226, 12, 12), ink(INK), fill(GOLD), 4, .8, .97, .7)
    for i in range(3): p.curve([(14 + j * 17, 76 + i * 34 + 8 * np.sin(j * 1.5 + i)) for j in range(6)], ink((244, 170, 24)), 1.05)
    for x, y, r in ((62, 212, 22), (118, 226, 14), (150, 194, 10)): p.curve(ell(x, y, r, r, 0, 380, 18), ink(BLUE), .95)
    for x in (70, 188): p.blob(ell(x, 380, 17, 13), ink((14, 128, 106)), fill(MINT), 5, .95, .97)
    p.blob(soft([(34, 296), (40, 262), (76, 254), (96, 270), (112, 244), (142, 238), (168, 256), (192, 250), (224, 268), (226, 298), (130, 310)]), ink(BLUE), fill((160, 212, 242)), 9, 1, .95)
    p.blob(soft([(26, 306), (40, 350), (74, 374), (130, 378), (186, 374), (220, 350), (234, 306), (130, 312)]), ink((14, 128, 106)), fill(MINT), 9.5, 1, .97)
    p.shape([(14, 290), (130, 296), (246, 289), (250, 308), (130, 316), (12, 309)], ink((14, 128, 106)), fill(MINT), 7, 1, .4, .97)
def map_door(p, locked):
    ink, fill = tint(locked); g, green = ink(GREEN_INK), fill(GREEN)
    if locked:
        p.shape([(108, 20), (220, 12), (336, 18), (326, 200), (338, 384), (220, 390), (104, 384), (114, 190)], g, None, th=1.1, amp=.7, back=.6)
        p.curve([(178, 128), (184, 96), (214, 78), (250, 88), (262, 122), (242, 152), (220, 170), (218, 198)], DECOR, 1.6); p.blob(ell(218, 232, 9, 9), DECOR, DECOR, 4, 1, 0, .8)
        p.curve(ell(322, 236, 22, 34, 180, 360, 14), DECOR, 1.1); p.shape([(286, 238), (358, 235), (356, 294), (288, 297)], DECOR, None, th=1.1, amp=.3, back=1); p.line([(322, 258), (322, 276)], DECOR, .1, 1.3)
        return
    # The robot leans out from behind the right jamb, one hand curled round it: only a
    # sliver of its striped body shows past the frame.
    frame = [(44, 16), (160, 10), (276, 16), (272, 200), (280, 382), (40, 386), (50, 200)]; hole = [(80, 50), (160, 46), (242, 50), (240, 200), (244, 362), (78, 364), (84, 200)]
    p.paper(hole, .9)
    p.shape([(192, 214), (246, 206), (248, 300), (200, 306)], INK, MINT, 7, .95, .3, .97)
    for i, c in enumerate((RED, None, (40, 92, 214), RED)):
        u = 204 + i * 12
        if c: p.hatch([(u, 244), (u + 11, 243), (u + 10, 268), (u - 2, 269)], c, 4, -75, .75, 0)
    p.line([(200, 242), (254, 240)], INK, .1, .7); p.line([(202, 270), (256, 268)], INK, .1, .7)
    p.paper([(236, 40), (282, 12), (286, 386), (238, 370)], 1)
    p.hatch(frame + [frame[0]] + [hole[0]] + hole[::-1], GREEN, 9.5, drop=0); p.line(frame + [frame[0]], g, .7, 1.05); p.line(hole + [hole[0]], g, .6, 1)
    p.shape([(272, 60), (398, 22), (404, 200), (396, 396), (278, 372), (270, 210)], g, green, 10, 1.05, .6, .95); p.blob(ell(374, 212, 10, 12), INK, GOLD, 4, .8, .97, .7)
    T = lambda pts: turn(pts, -20, 196, 156)  # the head, tilted out to the left
    p.line(T([(6, -50), (10, -78)]), INK, .15, .9); p.blob(ell(*T([(11, -90)])[0], 13, 12), INK, RED, 4.5, .9, .97)
    p.blob(soft(T([(-60, -28), (-4, -50), (52, -32), (60, -2), (50, 32), (-4, 42), (-54, 34), (-64, 2)]), 3), INK, MINT, 7, 1, .97)
    p.blob(ell(*T([(62, 2)])[0], 9, 14), INK, MINT, 4, .85, .97)
    for u in (-38, -12): p.blob(ell(*T([(u, -4)])[0], 5, 6, n=12), INK, INK, 3, .8)
    p.curve(T([(-42, 18), (-31, 25), (-19, 25), (-8, 18)]), INK, .8)
    p.blob(ell(252, 232, 15, 14), INK, MINT, 4, .85, .97)
    for dy in (-6, 3): p.curve([(246, 226 + dy), (240, 230 + dy), (243, 235 + dy)], INK, .55)
for i, fn in enumerate((map_chair, map_scissors, map_dryer, map_door), 1):
    for end, locked in (("", False), ("_locked", True)):
        def small(p, fn=fn, locked=locked): p.k = .82; fn(p, locked)
        PICS[f"ui/map/chapter{i}{end}"] = (362, 328, small, ())


# --- help pages: keys of a keyboard, at their size on the 1672 px page (8 px of air around each) ---
PAPER_PINK, PAPER_BLUE, PAPER_GOLD = (250, 178, 216), (172, 202, 248), (250, 220, 120)
KEY_BLUE = (40, 96, 214)
def key(p, w, h, ink, fill, gap=9):
    j = lambda v: v + rng.uniform(-2.5, 2.5)
    q = [(8 + x, 8 + y) for x, y in ((j(3), j(2)), (w / 2, j(0)), (w - j(3), j(3)), (w - j(1), h / 2), (w - j(2), h - j(2)), (w / 2, h - j(0)), (j(2), h - j(3)), (j(0), h / 2))]
    p.paper(q, .9)
    if fill: p.hatch(q, fill, gap, -50 + rng.uniform(-9, 9))
    p.line(q + [q[0]], ink, .3)
for kind, ink, fill in (("blank", DECOR, None), ("pink", PINK_INK, PAPER_PINK), ("blue", KEY_BLUE, PAPER_BLUE), ("gold", INK, PAPER_GOLD)):
    for i in (1, 2, 3): PICS[f"ui/help/key_{kind}_{i}"] = (98, 98, key, (82, 82, ink, fill))
PICS["ui/help/key_esc"] = (128, 98, key, (112, 82, INK, PAPER_GOLD))
for kind, ink, fill in (("pink", PINK_INK, PAPER_PINK), ("blue", KEY_BLUE, PAPER_BLUE)):
    PICS[f"ui/help/cap_{kind}"] = (70, 70, key, (54, 54, ink, fill, 8)); PICS[f"ui/help/cap_{kind}_hold"] = (146, 70, key, (130, 54, ink, fill, 8))


# --- Rush Hour: boards nailed over the way out (one falls per wave), a red "!" when robots
# come, and the plug of an iron that waits to be switched on ------------------------------
def door_board(p):
    w, h = p.w, p.h; j = lambda: rng.uniform(-2, 2)
    q = [(12 + j(), 13 + j()), (w - 12 + j(), 11 + j()), (w - 13 + j(), h - 12 + j()), (13 + j(), h - 13 + j())]
    p.paper(q, .95); p.hatch(q, (206, 146, 92), 9, -80 + rng.uniform(-10, 10))
    p.line(q + [q[0]], (122, 68, 34), .6, 1.0)
    for x in (30, w - 30): p.dot(x + j(), h / 2 + j(), 4.5, INK)
PICS["props/door_board"] = (168, 60, door_board, ())
def wall_socket(p):
    w, h = p.w, p.h; j = lambda: rng.uniform(-2, 2)
    q = [(10 + j(), 10 + j()), (w - 10 + j(), 9 + j()), (w - 9 + j(), h - 10 + j()), (9 + j(), h - 9 + j())]
    p.paper(q, .95).line(q + [q[0]], INK, .3, .95)
    p.dot(w / 2 - 9, h / 2 - 2, 3.4, INK); p.dot(w / 2 + 9, h / 2 - 2, 3.4, INK)
PICS["props/socket"] = (60, 72, wall_socket, ())
def plug(p):
    """Points right: its prongs go into the socket."""
    w, h = p.w, p.h
    q = [(8, 8), (w - 22, 7), (w - 21, h - 8), (9, h - 7)]
    p.shape(q, INK, (90, 90, 96), 5, .8, .3, .95)
    for y in (h / 2 - 7, h / 2 + 6): p.line([(w - 22, y), (w - 6, y + rng.uniform(-1, 1))], INK, .2, .7)
PICS["props/plug"] = (60, 40, plug, ())
def alert(p):
    cx, cy = p.w / 2, p.h / 2
    # a yellow scribble behind it, nearly two crooked laps like the hover loops
    p.curve(ell(cx, cy, 62, 66, -30, 330, 30) + ell(cx + 5, cy - 3, 70, 60, 330, 660, 30), GOLD, 1.25, .5)
    stem = [(cx - 11, cy - 52), (cx + 12, cy - 54), (cx + 6, cy + 14), (cx - 6, cy + 15)]
    p.shape(stem, RED_INK, RED, 6.5, 1.1, .4, .95)
    p.blob(ell(cx + 1, cy + 38, 11, 11), RED_INK, RED, 5, 1.1, .95)
PICS["ui/alert"] = (180, 180, alert, ())


# --- pompadour's props: a water valve he rams shut, a dryer on wheels he rams along -----------
STEEL = (176, 184, 196)
def valve(p, turned):
    w, h = p.w, p.h; cx, cy = w / 2, h / 2; j = lambda: rng.uniform(-2, 2)
    plate = [(cx - 34 + j(), cy - 33 + j()), (cx + 34 + j(), cy - 34 + j()), (cx + 35 + j(), cy + 34 + j()), (cx - 34 + j(), cy + 35 + j())]
    p.paper(plate, .95).line(plate + [plate[0]], INK, .3, .9)
    rot = np.radians(38 if turned else 0)
    p.curve(ell(cx, cy, 25, 25, 0, 372, 26), RED_INK, 1.15, .3)
    for k in range(4):
        a = rot + k * np.pi / 2
        p.line([(cx, cy), (cx + 23 * np.cos(a), cy + 23 * np.sin(a))], RED_INK, .2, 1.0)
    p.dot(cx, cy, 6.5, RED)
for name, turned in (("valve", False), ("valve_turned", True)): PICS[f"props/{name}"] = (96, 96, valve, (turned,))
def valve_drop(p):
    p.blob(ell(p.w / 2, p.h / 2 + 2, 7, 9), (30, 100, 180), (61, 143, 214), 3, .7)
PICS["props/valve_drop"] = (28, 32, valve_drop, ())
def dryer_cart(p):
    w, h = p.w, p.h
    base = [(10, 10), (w - 10, 9), (w - 9, 30), (11, 31)]
    p.shape(base, INK, WOOD, 7, .9, .4, .95)
    for x in (34, w - 34):
        p.blob(ell(x, h - 18, 14, 14), INK, STEEL, 4, .9, .95); p.dot(x, h - 18, 4, INK)
PICS["props/dryer_cart"] = (144, 64, dryer_cart, ())
def stopper(p):
    w, h = p.w, p.h
    q = [(10, h - 10), (w - 10, h - 11), (w - 16, 12)]
    p.shape(q, INK, WOOD, 7, .9, .4, .95)
PICS["props/stopper"] = (72, 64, stopper, ())


if __name__ == "__main__":
    for path, (w, h, fn, args) in PICS.items():
        if ONLY not in path: continue
        rng = np.random.default_rng(zlib.crc32(path.encode()))  # each picture has its own wobble, the same every run
        p = Pic(w, h); fn(p, *args)
        (ART / path).parent.mkdir(parents=True, exist_ok=True); p.image().save(ART / (path + ".png"))
    print("drawn", sum(ONLY in k for k in PICS))
