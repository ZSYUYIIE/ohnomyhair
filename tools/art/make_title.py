"""The main page. Starts from the original painting (assets/art/reference/main_menu_painting.webp)
and repaints the middle: furniture in the one dusty red of all background things, the robot as
he looks in the boss room, gold scissors, and both friends clear of the blades.
Writes assets/art/ui/title/main_menu.webp. Run: python tools/art/make_title.py"""
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd
import make_crayon_set as M

ART = M.ART
A = np.asarray(Image.open(ART / "reference/main_menu_painting.webp").convert("RGB")).astype(float); H, W = A.shape[:2]
P = np.asarray(Image.open(ART / "ui/paper.webp").convert("RGB").resize((W, H), Image.LANCZOS)).astype(float)
ROW = np.arange(H)[:, None]; COL = np.arange(W)[None]
wax = np.abs(A - P).max(2); bright = A.max(2)
yellow = (A[..., 0] > A[..., 2] + 60) & (bright > 150)
INK, GOLD, MINT, SHOE, DUSTY = (74, 30, 24), (250, 200, 24), (120, 226, 180), (150, 104, 92), np.array([188, 144, 141.])
M.WAX = np.clip(M.WAX * 1.25 - .28, 0, 1)  # the painting's wax is broken up more than the level's
M.rng = np.random.default_rng(21)


def mask(*polys):
    m = Image.new("L", (W, H))
    for p in polys: ImageDraw.Draw(m).polygon(p, fill=255)
    return np.asarray(m) > 0
def box(a, b, c, e): return [(a, b), (c, b), (c, e), (a, e)]
def soft(m, grow, blur): return np.clip(nd.gaussian_filter((nd.binary_dilation(m, iterations=grow) if grow else m).astype(float), blur) * 1.6, 0, 1)


# --- 1. what comes off the page ------------------------------------------------------
middle = mask([(395, 292), (602, 288), (640, 286), (700, 289), (712, 274), (832, 276), (888, 258), (930, 274), (1020, 272), (1100, 325), (1192, 372),
               (1192, 400), (1215, 440), (1262, 442), (1262, 402), (1330, 396), (1372, 396), (1380, 560), (1336, 600), (1330, 640), (1300, 684),
               (1180, 676), (700, 670), (470, 684), (395, 600)])
scribbles = mask([(466, 640), (552, 630), (556, 672), (470, 672)], [(626, 622), (706, 616), (706, 634), (626, 660)], box(1030, 630, 1118, 666), box(1130, 308, 1184, 342))
off = soft((middle | scribbles) & (wax > 12), 4, 1.2)
handles = yellow & (A[..., 2] < 120) & mask(box(1186, 308, 1272, 446))
off *= 1 - soft(handles, 3, 1)
letters = (yellow | (bright < 110)) & (ROW < 268) & mask(box(360, 0, 1260, 290))
letters &= ~mask(box(868, 261, 912, 275))  # a crumb of the old blade, not a letter
off *= 1 - soft(letters, 1, .7)
ground = (ROW > 671) & (ROW < 712) & (COL > 330) & (COL < 1325) & (bright < 160)
off *= 1 - soft(ground, 1, .7)
off = np.maximum(off, soft(mask(box(632, 268, 716, 292)) & ~yellow, 0, 1))  # the old blade under MY
furniture = mask(box(44, 312, 276, 698), [(232, 530), (449, 530), (449, 625), (318, 630), (312, 712), (228, 704)])
chair = mask([(1336, 566), (1400, 548), (1432, 540), (1432, 430), (1625, 430), (1625, 700), (1336, 700)])
off[mask(box(372, 532, 449, 622))] = 0
off = np.maximum(off, soft((furniture | chair) & (wax > 12), 4, 1.2))
floor = (ROW > 655) & (ROW < 720) & ((COL < 330) | (COL > 1325))
off = np.maximum(off, soft(floor & (wax > 12), 3, 1.2))
page = A * (1 - off[..., None]) + P * off[..., None]
im = Image.fromarray(page.clip(0, 255).astype("uint8")).convert("RGBA")


# --- 2. what goes back, in the painting's own strokes --------------------------------
def lift(m, colour=None, dx=0, dy=0):
    al = np.clip((wax - 12) / (85 if colour is not None else 60), 0, 1) * m
    rgb = np.broadcast_to(colour, A.shape) if colour is not None else A
    s = Image.new("RGBA", (W, H)); s.paste(Image.fromarray(np.dstack([rgb, al * 255]).clip(0, 255).astype("uint8"), "RGBA"), (dx, dy)); im.alpha_composite(s)

# The ground line, patched from its own clean middle where furniture stood on it.
mid = np.array([np.average(np.arange(664, 712), weights=np.clip(150 - bright[664:712, x], 0, None) + 1e-3) for x in range(W)])
mid = nd.gaussian_filter1d(mid, 9)
def floor_line(x0, x1, y0, y1, src):
    ys = np.linspace(y0, y1, x1 - x0) + 2 * np.sin(np.arange(x1 - x0) / 37)
    out = np.zeros((H, W, 4))
    for i, x in enumerate(range(x0, x1)):
        s = src + i % 320; s = src + (i % 640 if i % 640 < 320 else 639 - i % 640) if x1 - x0 > 320 else s
        rows = np.arange(-11, 12); a = A[(mid[s] + rows).astype(int), s]; w_ = np.clip((wax[(mid[s] + rows).astype(int), s] - 25) / 60, 0, 1) * (a.max(1) < 190)
        out[(ys[i] + rows).astype(int), x] = np.column_stack([a, w_ * 255])
    im.alpha_composite(Image.fromarray(out.clip(0, 255).astype("uint8"), "RGBA"))
lift(furniture & ~((ROW > 688) & (COL > 216)), DUSTY); lift(chair & (ROW < 690), DUSTY, 44, 4)
floor_line(18, 332, 694, 703, 790); floor_line(1323, 1652, 688, 692, 790)

# The gold handles wear one dark line round the outside, like the letters of the title.
q = M.Pic(W, H)
for cx, cy, rx, ry in ((1229, 348, 38, 38), (1232, 414, 41, 32)): q.curve(M.ell(cx, cy, rx, ry, 20, 385, 30), INK, .8, .25)
im.alpha_composite(q.image()); lift(handles | (soft(handles, 2, 1) > .5) & yellow)
# Blades: the upper one over their heads, the lower one with its tip in the floor behind them.
def along(edge, t):
    e = np.array(edge, float); far = np.r_[0, np.cumsum(np.hypot(*np.diff(e, axis=0).T))]
    return np.array([np.interp(t * far[-1], far, e[:, i]) for i in (0, 1)])
def scribble(pic, one, two, passes):
    """Coloured in like a child does: back and forth without lifting the crayon, the slant and the
    gaps changing all the time, sometimes short of the line and sometimes over it."""
    for start, stop, gap, slant, th in passes:
        t, side, lean, pts = start, 0, slant, []
        while t < stop:
            lean += M.rng.normal(0, .012); lean += (slant - lean) * .15
            u, v = along(one, np.clip(t + lean, 0, 1)), along(two, np.clip(t - lean, 0, 1))
            reach = M.rng.choice([M.rng.uniform(-.07, .03), M.rng.uniform(.04, .3)], p=[.6, .4])
            pts.append(u + (v - u) * (reach if side == 0 else 1 - reach)); side = 1 - side
            t += gap * M.rng.choice([.35, .8, 1.2, 2.1], p=[.25, .35, .28, .12])
        for m, n in zip(pts, pts[1:]):
            bow = (m + n) / 2 + M.rng.normal(0, 3.2, 2)
            pic.line([m, bow, n], [(255, 208, 20), (253, 200, 10), (246, 186, 16)][M.rng.integers(3)], .5, th * M.rng.uniform(.85, 1.2), 4, .8)
q = M.Pic(W, H)
for one, two, passes in (
    ([(688, 297), (800, 291), (890, 276), (1015, 286), (1092, 332), (1198, 386)], [(688, 297), (800, 323), (930, 352), (1080, 384), (1194, 394)],
     [(.04, .97, .026, .045, .95), (.3, .52, .05, -.07, .85)]),
    ([(905, 688), (994, 644), (1068, 570), (1128, 480), (1198, 392)], [(905, 688), (992, 684), (1078, 656), (1132, 588), (1174, 490), (1204, 398)],
     [(.05, .95, .033, .06, .95), (.2, .4, .06, -.08, .85)])):
    blade = one + two[::-1]
    q.paper(blade, .9); scribble(q, one, two, passes); q.line(blade + [blade[0]], INK, .4, .85)
q.blob(M.ell(1199, 391, 7, 7), INK, INK, 3, .7)
im.alpha_composite(q.image())

# The friends, a step to the left. Only their own strokes: the old blade ran through them.
DX = -34
tails = (A[..., 0] > A[..., 1] + 70) & (A[..., 2] > A[..., 1] + 25) | (A[..., 2] > A[..., 0] + 50)
hair = mask([(395, 290), (690, 290), (920, 322), (1110, 372), (1110, 480), (1010, 480), (880, 500), (872, 548), (400, 600)]) & nd.binary_dilation(tails & (bright > 120), iterations=2)
her = mask([(608, 440), (660, 380), (800, 380), (800, 470), (770, 500), (895, 536), (895, 552), (835, 553), (740, 520), (716, 540), (742, 592), (716, 596),
            (700, 560), (640, 570), (632, 590), (596, 580), (598, 524), (640, 528), (696, 520), (700, 505), (608, 468)])
his = mask([(880, 440), (1010, 430), (1012, 500), (985, 534), (930, 537), (884, 500)])
lift(hair | her | his, dx=DX)
p = M.Pic(W, H)
def limb(pts, th=.85, amp=.25): p.line([(x + DX, y) for x, y in pts], INK, amp, th)
limb([(890, 546), (918, 551), (945, 552)]); limb([(944, 536), (948, 552), (966, 590)]); limb([(945, 552), (990, 544), (1034, 524)])
for tip in ((1052, 506), (1060, 520), (1054, 536)): limb([(1034, 524), tip], .7, .1)
limb([(966, 590), (930, 598), (910, 634)]); limb([(966, 590), (1000, 600), (1014, 572)]); limb([(728, 588), (732, 606)])
for x, y, r, s, t in ((897, 647, 20, 12, -8), (1024, 562, 12, 18, 20), (750, 613, 23, 13, -18)):
    p.blob([(u + DX, v) for u, v in M.turn(M.ell(0, 0, r, s), t, x, y)], INK, SHOE, 5, .8, .95, .8)

# The robot from the boss room: toothy grin, red aerial, barber-pole belt.
p.line([(1278, 558), (1240, 540), (1226, 500), (1230, 460)], INK, .3, .85); p.blob(M.ell(1230, 452, 13, 12), INK, MINT, 5, .8, .97)
p.line([(1350, 558), (1384, 574), (1380, 604)], INK, .3, .85); p.blob(M.ell(1379, 614, 12, 12), INK, MINT, 5, .8, .97)
p.line([(1292, 628), (1284, 662)], INK, .2, .85); p.line([(1336, 628), (1346, 662)], INK, .2, .85)
for x, y in ((1270, 671), (1360, 674)): p.blob(M.ell(x, y, 26, 12), INK, MINT, 5, .85, .97)
p.shape([(1278, 536), (1314, 533), (1350, 537), (1362, 628), (1312, 631), (1262, 627)], INK, MINT, 8, .8, .4, .95)
p.paper([(1273, 566), (1354, 566), (1358, 600), (1267, 600)], 1)
for i, c in enumerate(((226, 36, 40), None, (40, 92, 214), (226, 36, 40), None, (40, 92, 214))):
    x = 1272 + i * 14.5
    if c: p.hatch([(x, 567), (x + 13, 567), (x + 10, 599), (x - 4, 599)], c, 4, -75, .8, 0)
p.line([(1272, 566), (1355, 566)], INK, .15, .7); p.line([(1267, 600), (1359, 600)], INK, .15, .7)
p.line([(1316, 446), (1318, 412)], INK, .2, .8); p.blob(M.ell(1319, 396, 17, 16), INK, (236, 36, 40), 4.5, .85, .97)
p.blob(M.soft([(1252, 462), (1312, 446), (1376, 456), (1394, 492), (1378, 532), (1314, 540), (1254, 532), (1240, 496)]), INK, MINT, 8, .85, .97)
p.line([(1272, 466), (1302, 482)], INK, .1, 1.05); p.line([(1362, 464), (1334, 481)], INK, .1, 1.05)
for x in (1292, 1343): p.blob(M.ell(x, 492, 6, 6), INK, INK, 3, .85)
grin = [(1268, 502), (1294, 511), (1318, 513), (1344, 510), (1368, 500), (1358, 522), (1338, 531), (1316, 533), (1294, 531), (1276, 522)]
p.paper(grin, 1).paper(grin, 1); p.curve(grin + [grin[0]], INK, .75); p.curve([(1274, 513), (1296, 521), (1318, 523), (1342, 520), (1362, 511)], INK, .45)
for x in (1290, 1306, 1322, 1338, 1352): p.line([(x, 509), (x, 529 if x < 1350 else 524)], INK, .05, .45, 2, .3)
im.alpha_composite(p.image())

if __name__ == "__main__":
    im.convert("RGB").save(ART / "ui/title/main_menu.webp", quality=95, method=6)
