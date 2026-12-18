"""The 18 story pages (opening and ending), drawn with the game's own crayon: the friends'
heads come from their strips, bodies, robot, barber and scenery are drawn here. 1280x720 on
white, shown 1:1 (storyboard_cutscene.gd multiplies them onto the paper); words go below
y 560. Run: python tools/art/make_story.py [name filter]"""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage as nd
import make_crayon_set as M

ART = M.ART; W, H, G = 1280, 720, 500; ONLY = sys.argv[1] if len(sys.argv) > 1 else ""
INK, DECOR, GOLD, MINT, RED, BLUE, GREY = M.INK, M.DECOR, (250, 196, 24), (120, 226, 180), (236, 48, 44), (50, 130, 214), (150, 150, 158)
PINK, HAIR = (236, 40, 150), (40, 84, 214); T = .72  # the main page's line on this smaller page


class Page:
    def __init__(self, name):
        self.im = Image.new("RGBA", (W, H), (255, 255, 255, 255)); M.rng = np.random.default_rng(sum(map(ord, name)) * 7)
    def pen(self, draw, *a, **k):
        p = M.Pic(W, H); draw(p, *a, **k); self.im.alpha_composite(p.image()); return self
    def put(self, im, x, y): z = Image.new("RGBA", (W, H)); z.paste(im, (int(x), int(y))); self.im.alpha_composite(z); return self


def line(p, pts, col=INK, th=T, amp=.3): p.line(pts, col, amp, th)
def floor(p, x0, x1, y=G): p.curve([(x, y + 4 * np.sin(x / 110) + 2 * np.sin(x / 37)) for x in range(x0, x1, 19)], INK, T, .4)
def rays(p, x, y, n=5, r0=26, r1=52, a0=-150, a1=-30):
    for a in np.radians(np.linspace(a0, a1, n)): line(p, [(x + np.cos(a) * r0, y + np.sin(a) * r0), (x + np.cos(a) * r1, y + np.sin(a) * r1)], GOLD, .8, .1)
def grass(p, *spots):
    for x in spots:
        for i in range(5): line(p, [(x + i * 11, G + 8), (x + i * 11 + M.rng.uniform(-9, 9), G - M.rng.uniform(8, 20))], (70, 180, 80), .6, .1)

# --- the friends ---------------------------------------------------------------------------
def strip(who, anim, f, flip=False, k=1.0):
    im = Image.open(ART / f"characters/{who}/{anim}.png").convert("RGBA").crop((448 * f, 0, 448 * f + 448, 352))
    if flip: im = im.transpose(Image.FLIP_LEFT_RIGHT)
    return im.resize((int(448 * k), int(352 * k)), Image.LANCZOS)
def stand(pg, who, anim, f, x, y=G, flip=False, k=1.0): pg.put(strip(who, anim, f, flip, k), x - 224 * k, y - 332 * k)
CHIN = {"twin_tails": 246, "pompadour": 240}
def head(who, anim="idle", f=0, flip=False, k=1.0):
    """Hair and face only: the body is drawn for each page."""
    a = np.asarray(strip(who, anim, f)).copy(); r, g, b = (a[..., i].astype(int) for i in range(3))
    if who == "twin_tails": a[(np.arange(352)[:, None] > CHIN[who] + 3) & ~((r > 170) & (g < 170) & (b > 70)), 3] = 0
    else: a[CHIN[who] + 4:, :, 3] = 0; a[(np.hypot(np.arange(448)[None] - 224, np.arange(352)[:, None] - CHIN[who] + 36) > 41) & ~((b > 130) & (r < 190) & (b > r + 20)), 3] = 0
    im = Image.fromarray(a, "RGBA"); im = im.transpose(Image.FLIP_LEFT_RIGHT) if flip else im
    return im.resize((int(448 * k), int(352 * k)), Image.LANCZOS)
def hand(p, x, y, deg, k):
    for d in (-32, 0, 32): a = np.radians(deg + d); line(p, [(x, y), (x + 13 * k * np.cos(a), y + 13 * k * np.sin(a))], INK, .5 * k ** .5, .05)
def kid(pg, who, x, y, arms=(), legs=(), hips=(0, 46), k=1.0, flip=False, anim="idle", f=0):
    """(x, y) is the chin; arms and legs are joints from the shoulder / hips, in head-sized steps."""
    s = -1 if flip else 1; at = lambda q: (x + q[0] * k * s, y + q[1] * k); th = .62 * k ** .6
    def body(p):
        line(p, [at((0, 0)), at((hips[0] * .5, hips[1] * .5)), at(hips)], INK, th)
        for a in arms:
            line(p, [at((0, 14))] + [at(q) for q in a], INK, th); (x0, y0), (x1, y1) = ([at((0, 14))] + [at(q) for q in a])[-2:]; hand(p, x1, y1, np.degrees(np.arctan2(y1 - y0, x1 - x0)), k)
        for l in legs:
            line(p, [at(hips)] + [at(q) for q in l], INK, th); fx, fy = at(l[-1]); p.blob(M.ell(fx + 7 * k * s, fy + 1, 14 * k, 8 * k), INK, INK, 3.5, .5, .95)
    pg.pen(body); pg.put(head(who, anim, f, flip, k), x - 224 * k, y - CHIN[who] * k)

# --- the robot: the one from the boss room, kind until something goes pop ------------------
def robot(p, x, feet=G, mood="cross", left=((-48, -176), (-58, -150)), right=((46, -176), (58, -150)), k=1.0, lean=0, scissors=()):
    q = lambda pts: [(x + (u + lean * -v / 260) * k, feet + v * k) for u, v in pts]; one = lambda u, v: q([(u, v)])[0]
    line(p, q([(-18, -78), (-24, -14)])); line(p, q([(18, -78), (24, -14)]))
    for u in (-32, 32): p.blob(q(M.ell(u, -7, 24, 10)), INK, MINT, 5, T, .97)
    for side, arm in ((-1, left), (1, right)): line(p, q([(side * 34, -146)] + list(arm)))
    for (u, v), d in scissors: shears(p, *one(u, v), d, .62 * k)
    for arm in (left, right): p.blob(q(M.ell(*arm[-1], 11, 10)), INK, MINT, 4.5, .62, .97)
    p.shape(q([(-34, -168), (0, -171), (34, -168), (42, -78), (0, -75), (-42, -78)]), INK, MINT, 7.5, T, .3, .97)
    belt = [(-37, -138), (37, -138), (40, -106), (-40, -106)]; p.paper(q(belt), 1)
    for i, c in enumerate((RED, None, (40, 92, 214), RED, None, (40, 92, 214))):
        u = -36 + i * 12.6
        if c: p.hatch(q([(u, -137), (u + 11, -137), (u + 9, -107), (u - 3, -107)]), c, 4, -75, .75, 0)
    line(p, q([(-38, -138), (38, -138)]), INK, .6, .1); line(p, q([(-41, -106), (41, -106)]), INK, .6, .1)
    line(p, q([(0, -258), (1, -288)]), INK, .65, .1); p.blob(q(M.ell(1, -302, 15, 14)), INK, RED, 4, T, .97)
    face = M.soft([(-64, -240), (0, -258), (64, -244), (74, -212), (62, -176), (0, -167), (-62, -175), (-74, -212)]); p.blob(q(face), INK, MINT, 7.5, T, .97)
    dot = lambda u, v, r=6: p.blob(q(M.ell(u, v, r, r + .5)), INK, INK, 3, T)
    def grin(top=-204, bot=-175, w=46):
        g = q([(-w, top), (-20, top + 8), (4, top + 10), (28, top + 7), (w + 4, top - 2), (40, bot - 10), (20, bot - 2), (0, bot), (-20, bot - 2), (-37, bot - 11)]); p.paper(g, 1).paper(g, 1); p.curve(g + [g[0]], INK, .6)
        mid = (top + bot) / 2; p.curve(q([(-w + 5, mid + 4), (-20, mid + 11), (3, mid + 12), (24, mid + 10), (w, mid + 2)]), INK, .35)
        for u in (-26, -11, 4, 19, 33): line(p, q([(u, top + 6), (u, bot - 3)]), INK, .35, .05)
    brows = lambda: (line(p, q([(-44, -240), (-15, -225)]), INK, .9, .1), line(p, q([(46, -241), (17, -225)]), INK, .9, .1))
    if mood == "kind":
        dot(-25, -216); dot(27, -216); p.curve(q([(-17, -194), (-7, -187), (6, -186), (19, -194)]), INK, .65, .15)
    elif mood == "fizz":  # something went pop: spinning eyes, a wobbly mouth, sparks
        for u in (-25, 27): p.curve(q([(u + 7 * np.cos(a) * (1 - a / 14), -216 + 7 * np.sin(a) * (1 - a / 14)) for a in np.linspace(0, 12, 22)]), INK, .55, .05)
        p.curve(q([(-30, -188), (-16, -195), (-2, -186), (12, -195), (26, -186)]), INK, .65, .1)
        for a, b in (((-78, -250), (-96, -266)), ((80, -250), (98, -268)), ((86, -205), (108, -206))): line(p, q([a, b]), INK, .8, .1)
    elif mood == "giggle":  # snip, snap: eyes shut with glee
        for u in (-25, 27): p.curve(q([(u - 11, -212), (u, -222), (u + 11, -212)]), INK, .7, .1)
        grin(-202, -172, 44)
    elif mood == "smug":  # one brow up, a crooked little grin
        line(p, q([(-44, -236), (-12, -228)]), INK, .9, .1); line(p, q([(46, -246), (17, -232)]), INK, .9, .1); dot(-22, -214, 5); dot(30, -214, 5)
        g = q([(-30, -196), (0, -194), (36, -202), (28, -184), (0, -180), (-22, -185)]); p.paper(g, 1); p.curve(g + [g[0]], INK, .55)
        for u in (-12, 4, 20): line(p, q([(u, -196), (u, -182)]), INK, .3, .05)
    elif mood == "oops":  # they got away
        line(p, q([(-42, -232), (-14, -242)]), INK, .9, .1); line(p, q([(44, -232), (16, -242)]), INK, .9, .1)
        for u in (-25, 27): p.curve(q(M.ell(u, -216, 10, 11, 0, 372, 14)), INK, .6, .1); dot(u, -214, 4)
        o = q(M.ell(2, -188, 12, 10, 0, 372, 14)); p.paper(o, 1); p.hatch(o, (110, 40, 34), 3, -50, .8, 0); p.curve(o, INK, .6, .1)
        for u, v in ((-86, -226), (84, -230)): p.blob(q(M.soft([(u, v - 13), (u + 7, v + 2), (u, v + 9), (u - 7, v + 2)], 3)), (50, 130, 214), (150, 205, 246), 3.5, .6, .97)
    else:  # cross
        brows(); dot(-25, -216); dot(27, -216); grin()
def shears(p, x, y, deg, k=.6):
    """Steel blades, gold handles; (x, y) is the screw."""
    at = lambda pts, d: M.turn([(u * k, v * k) for u, v in pts], d, x, y)
    for s in (1, -1):
        p.curve(at(M.ell(-46, s * 25, 23, 19), deg) , GOLD, 1.0, .2); p.curve(at(M.ell(-46, s * 25, 31, 26), deg), INK, .5, .2)
        b = at([(-14, -8), (40, -15), (104, 0), (40, 9), (-14, 8)], deg + s * 17); p.blob(b, INK, (190, 192, 202), 5, .5, .97)

# --- the barber ----------------------------------------------------------------------------
BK = 1.16  # the barber stands as tall as the robot
def barber_q(x, feet=G, lean=0, flip=False, k=BK):
    s = -1 if flip else 1
    return lambda pts: [(x + (u + lean * -v / 200) * k * s, feet + v * k) for u, v in pts]
def barber_hand(x, arm, feet=G, lean=0, flip=False, k=BK):
    """Where the end of one of barber()'s arms lands, to put a comb or shears in it."""
    return barber_q(x, feet, lean, flip, k)([arm[-1]])[0]
def barber(p, x, feet=G, arms=(((-34, -96), (-52, -78)), ((34, -96), (50, -78))), legs=((-20, 0), (20, 0)), lean=0, mouth="smile", flip=False, k=BK):
    """A kind old barber: bald, white curls over the ears, a big white moustache, a pale blue
    coat and a red bow tie."""
    q = barber_q(x, feet, lean, flip, k); hy = -184; fluff, fill = (128, 128, 140), (228, 228, 234)
    coat = M.soft([(-8, -142), (8, -142), (30, -128), (36, -64), (0, -58), (-36, -64), (-30, -128)], 3)
    p.blob(q(coat), INK, (196, 214, 230), 9, .62, .9)
    p.curve(q([(0, -138), (2, -100), (0, -62)]), INK, .45, .2)
    p.blob(q(M.soft([(12, -112), (26, -112), (26, -96), (12, -96)], 2)), INK, None, 1, .4)  # pocket
    for side in (-1, 1): p.blob(q(M.soft([(0, -139), (side * 15, -146), (side * 16, -131)], 2)), INK, RED, 3, .5, .97)
    for a in arms:
        arm = q([(26 * (1 if a[-1][0] > 0 else -1), -126)] + list(a)); line(p, arm, INK, .62)
        (x0, y0), (x1, y1) = arm[-2:]; hand(p, x1, y1, np.degrees(np.arctan2(y1 - y0, x1 - x0)), k)
    for u, v in legs: line(p, q([(u * .4, -62), (u * .6, -34), (u, v - 8)]), INK, .62); fx, fy = q([(u + 7, v - 6)])[0]; p.blob(M.ell(fx, fy, 14 * k, 8 * k), INK, INK, 3.5, .5, .95)
    p.blob(q(M.ell(0, hy, 40, 39)), INK, None, 8, .62, 1)
    p.curve(q([(-20, hy - 26), (-10, hy - 31), (0, hy - 32)]), (200, 200, 210), .5, .1)  # shine on the bald top
    for side in (-1, 1):
        for cx, cy, r in ((38, hy - 12, 8), (43, hy, 9), (39, hy + 12, 7)):
            p.curve(q([(side * (cx + r * .8 * np.cos(t)), cy + r * np.sin(t)) for t in np.linspace(-1.2, 2 * np.pi * 1.25, 12)]), fluff, .42, .4)
    for u in (-14, 14): p.curve(q([(u - 8, hy - 13), (u, hy - 17), (u + 8, hy - 14)]), fluff, .5, .2)  # brows
    for u in (-13, 13): p.blob(q(M.ell(u, hy - 3, 3.6, 4.2, n=12)), INK, INK, 2, .38)  # eyes, like the friends'
    for u in (-25, 25): p.hatch(q(M.ell(u, hy + 9, 6, 4, n=12)), (246, 150, 170), 2.5, -30, .45, 0)  # cheeks
    for side in (-1, 1):  # moustache, curling up at the ends
        m = [(0, hy + 9), (side * 9, hy + 7), (side * 18, hy + 10), (side * 25, hy + 6), (side * 28, hy + 1), (side * 27, hy + 9), (side * 19, hy + 16), (side * 8, hy + 15), (0, hy + 13)]
        p.blob(q(m), fluff, fill, 3, .42, .9)
    if mouth == "smile": p.curve(q([(-8, hy + 21), (0, hy + 25), (8, hy + 21)]), INK, .45, .1)
    else: p.blob(q(M.ell(0, hy + 24, 5, 6, n=12)), INK, (110, 40, 34), 3, .5, 1)

# --- places and things ---------------------------------------------------------------------
def salon(p, x, y=G, k=1.0, lock=False):
    """The shop front; x is its left edge, 400 wide and 330 high at k 1."""
    q = lambda pts: [(x + u * k, y + v * k) for u, v in pts]; t = T if k > .7 else .55
    p.shape(q([(16, -256), (384, -258), (386, -2), (14, 0)]), INK, (252, 222, 130), 11, t, .4, .9)
    p.shape(q([(0, -318), (398, -322), (412, -254), (-12, -250)]), INK, None, 8, t, .3, 1)
    for i in range(0, 8, 2): p.hatch(q([(i * 50 + 2, -317), (i * 50 + 50, -318), (i * 51.5 + 46, -254), (i * 51.5 - 7, -253)]), RED, 6.5, -70, .75, 0)
    for i in range(8): p.curve(q([(-12 + i * 53, -252), (4 + i * 53, -234), (28 + i * 53, -234), (41 + i * 53, -252)]), INK, t * .85, .15)
    p.shape(q([(58, -214), (172, -216), (170, 0), (60, -2)]), M.GREEN_INK, M.GREEN, 8, t, .5, .97)
    if lock: padlock(p, *q([(114, -104)])[0], 1.15 * k)
    else: p.blob(q(M.ell(152, -100, 8, 8)), INK, GOLD, 4, t * .8, .97)
    p.shape(q([(222, -200), (352, -202), (350, -84), (224, -82)]), INK, (176, 220, 246), 12, t, .4, .97)
    shears(p, *q([(296, -142)])[0], 24, .62 * k)
    p.shape(q([(8, -224), (36, -224), (36, -96), (8, -96)]), INK, None, 8, t * .9, .2, 1)
    for i in range(5): p.hatch(q([(10, -216 + i * 25), (34, -226 + i * 25), (34, -215 + i * 25), (10, -205 + i * 25)]), (RED, (40, 92, 214))[i % 2], 4.5, -24, .75, 0)
def padlock(p, x, y, k=1.0):
    p.curve([(x + u * k, y + v * k) for u, v in ((-19, -8), (-19, -30), (-8, -44), (8, -44), (19, -30), (19, -8))], INK, 1.0, .2)
    p.shape([(x + u * k, y + v * k) for u, v in ((-31, -10), (31, -12), (32, 34), (-30, 36))], INK, GREY, 6, T, .2, 1); p.blob(M.ell(x, y + 10 * k, 5 * k, 6 * k), INK, INK, 3, .55)
def chair(p, x, k=1.5): M.chair_art(p, x - 62 * k, G - 147 * k, k, M.RED_INK, M.RED, (236, 130, 214), INK, 8.5, T)
def snips(p, box, n):
    for i in range(n):
        x, y, a = M.rng.uniform(box[0], box[2]), M.rng.uniform(box[1], box[3]), M.rng.uniform(0, 3.1); u = np.array([np.cos(a), np.sin(a)]) * 13; v = np.array([-u[1], u[0]]) * .4; c = np.array([x, y])
        p.curve([tuple(c - u), tuple(c + v), tuple(c + u)], (PINK, HAIR)[i % 2], .65, .25)
def mirror(p, x, y=G, k=1.0):
    q = lambda pts: [(x + u * k, y + v * k) for u, v in pts]; p.curve(q(M.ell(0, -190, 62, 84, 0, 372, 30)), DECOR, T, .3); line(p, q([(0, -106), (2, -10)]), DECOR); p.curve(q(M.ell(0, -8, 34, 10, 0, 372, 20)), DECOR, T, .2)
    for d in (0, 24): line(p, q([(-24 + d, -180 + d), (6 + d, -220 + d)]), DECOR)
def cart(p, x, y=G):
    p.shape([(x, y - 150), (x + 128, y - 152), (x + 126, y - 22), (x + 2, y - 20)], DECOR, None, 9, T, .4, .97); line(p, [(x + 2, y - 86), (x + 126, y - 88)], DECOR)
    for i, (a, b) in enumerate(((0, 0), (0, 24), (0, 64), (0, 88))): p.blob(M.soft([(x + 14, y - 148 + b - 8), (x + 62, y - 153 + b - 8), (x + 114, y - 148 + b - 8), (x + 114, y - 130 + b - 8), (x + 14, y - 130 + b - 8)], 3), DECOR, DECOR, 10, .6, .97)
    for u in (22, 104): p.curve(M.ell(x + u, y - 9, 10, 10, 0, 372, 14), DECOR, T, .2)
def door(pg, x, opened, k=.92):
    im = Image.open(ART / f"props/exit_door_{'open' if opened else 'closed'}.png").convert("RGBA"); im = im.resize((int(im.width * k), int(im.height * k)), Image.LANCZOS); pg.put(im, x, G - im.height + 10)
def comb(p, x, y):
    p.shape([(x, y), (x + 62, y - 14), (x + 65, y - 2), (x + 3, y + 12)], (112, 40, 160), (170, 90, 214), 5, .6, .1, 1)
    for i in range(6): line(p, [(x + 8 + i * 10, y + 9 - i * 2), (x + 11 + i * 10, y + 26 - i * 2)], (112, 40, 160), .5, .05)
SIT = {"arms": (((-16, 34), (6, 44)), ((16, 34), (34, 42))), "legs": (((34, 52), (38, 84)), ((46, 50), (54, 82)))}

# --- the pages -------------------------------------------------------------------------------
PAGES = {}
def page(path):
    def add(fn): PAGES[path] = fn; return fn
    return add

@page("opening/cutscene_01_closing_time")
def _(g):
    g.pen(floor, 150, 1150).pen(salon, 690); stand(g, "twin_tails", "run", 0, 300); stand(g, "pompadour", "run", 2, 500)
@page("opening/cutscene_02_robot_assistant")
def _(g):
    g.pen(floor, 130, 1150).pen(chair, 1040).pen(barber, 250, arms=(((-34, -134), (-58, -168)), ((30, -96), (44, -74))), legs=((-34, 0), (28, 0)), flip=False)
    g.pen(robot, 490, mood="kind", right=((52, -160), (74, -188))); stand(g, "twin_tails", "idle", 0, 710); stand(g, "pompadour", "idle", 0, 880)
@page("opening/cutscene_03_good_hair_day")
def _(g):
    g.pen(floor, 250, 1040).pen(mirror, 930, k=1.15).pen(chair, 440, 1.65).pen(chair, 690, 1.65)
    kid(g, "twin_tails", 440, 344, hips=(2, 50), **SIT); kid(g, "pompadour", 690, 344, hips=(2, 50), **SIT)
@page("opening/cutscene_04_robot_malfunction")
def _(g):
    def bolts(p):
        for z in ([(330, 230), (410, 200), (385, 268), (480, 244), (440, 320)], [(850, 150), (926, 190), (880, 232), (968, 262), (912, 316)], [(820, 424), (890, 408), (868, 466), (940, 450)]): line(p, z, GOLD, 1.1, .3)
    g.pen(floor, 420, 860).pen(robot, 640, mood="fizz", left=((-76, -176), (-108, -228)), right=((76, -176), (108, -228)), k=1.15, scissors=(((-112, -262), -104), ((112, -262), -76))).pen(bolts)
@page("opening/cutscene_05_hair_burst")
def _(g):
    g.pen(floor, 220, 1080).pen(chair, 360, 1.65).pen(chair, 590, 1.65)
    kid(g, "twin_tails", 360, 344, hips=(2, 50), **SIT); kid(g, "pompadour", 590, 344, hips=(2, 50), **SIT)
    g.pen(robot, 880, mood="giggle", left=((-72, -196), (-112, -224)), right=((64, -176), (92, -230)), lean=-14, scissors=(((-146, -240), 196), ((98, -264), -80))).pen(snips, (220, 80, 760, 330), 34)
@page("opening/cutscene_06_power_hair_reveal")
def _(g):
    g.pen(floor, 300, 980); stand(g, "twin_tails", "glide", 1, 470, G - 34, k=1.25); stand(g, "pompadour", "jump", 2, 800, G - 30, k=1.25)
    g.pen(rays, 470, 170, 5, 60, 100).pen(rays, 820, 180, 5, 70, 108)
@page("opening/cutscene_07_door_lock")
def _(g):
    g.pen(floor, 210, 1080).pen(salon, 610, lock=True).pen(robot, 470, mood="smug", right=((70, -156), (112, -140)), lean=8)
@page("opening/cutscene_08_protect_friend")
def _(g):
    g.pen(floor, 210, 1080); stand(g, "twin_tails", "idle", 0, 330, k=1.1); stand(g, "pompadour", "parry", 2, 570, k=1.1)
    g.pen(robot, 880, left=((-70, -166), (-104, -184)), right=((52, -166), (66, -136)), scissors=(((-140, -190), 184),))
@page("opening/cutscene_09_another_way")
def _(g):
    g.pen(floor, 190, 1100).pen(cart, 690); door(g, 900, False); g.pen(rays, 990, 208, 5, 18, 50)
    stand(g, "pompadour", "idle", 0, 320); kid(g, "twin_tails", 500, G - 86, arms=(((34, 18), (78, 10)), ((-18, 30), (-28, 46))), legs=(((-12, 66), (-18, 80)), ((12, 66), (14, 80))))
@page("opening/cutscene_10_trust_me")
def _(g):
    g.pen(floor, 330, 960)
    kid(g, "twin_tails", 500, G - 138, arms=(((36, 34), (86, 40)), ((-26, 24), (-42, 44))), legs=(((-14, 64), (-24, 80)), ((16, 62), (14, 80))), k=1.6)
    kid(g, "pompadour", 780, G - 138, arms=(((36, 34), (86, 40)), ((-26, 24), (-42, 44))), legs=(((-14, 64), (-24, 80)), ((16, 62), (14, 80))), k=1.6, flip=True)
@page("opening/cutscene_11_escape_together")
def _(g):
    g.pen(floor, 120, 1160); door(g, 930, True); g.pen(robot, 230, mood="oops", right=((70, -186), (104, -206)), left=((-40, -186), (-66, -216)), lean=12, scissors=(((140, -216), -10),))
    stand(g, "twin_tails", "run", 1, 600); stand(g, "pompadour", "run", 0, 800)
    g.pen(lambda p: [line(p, [(x, y), (x + 52, y - 3)], INK, .5, .2) for x, y in ((430, 400), (410, 440), (440, 474))])

@page("ending/ending_01_we_did_it")
def _(g):
    g.pen(grass, 170, 560, 690, 1060).pen(floor, 130, 1150).pen(salon, 190, k=.92); stand(g, "twin_tails", "jump", 2, 760, G - 46, k=1.1); stand(g, "pompadour", "jump", 2, 980, G - 40, k=1.1); g.pen(rays, 760, 170, 4, 50, 82).pen(rays, 990, 210, 4, 50, 82)
@page("ending/ending_02_good_friends")
def _(g):
    def log(p):
        p.blob(M.soft([(400, 422), (640, 414), (884, 422), (892, 462), (880, 494), (640, 500), (404, 494), (392, 458)], 3), (112, 62, 30), M.WOOD, 8, T, .97); p.curve(M.ell(880, 458, 20, 35, 0, 372, 20), (112, 62, 30), T, .2); p.curve(M.ell(880, 458, 9, 17, 0, 372, 14), (112, 62, 30), .55, .2)
    legs = (((-10, 50), (-14, 100)), ((14, 50), (16, 100)))
    g.pen(grass, 330, 900, 960).pen(floor, 290, 1010).pen(log); kid(g, "twin_tails", 560, 376, arms=(((-22, 30), (-12, 48)), ((24, 30), (30, 46))), legs=legs, hips=(0, 44), k=1.1); kid(g, "pompadour", 752, 376, arms=(((-22, 30), (-30, 46)), ((22, 30), (12, 48))), legs=legs, hips=(0, 44), k=1.1)
@page("ending/ending_03_barber_returns")
def _(g):
    g.pen(grass, 150, 640, 1090).pen(floor, 110, 1170).pen(salon, 400, k=.86).pen(barber, 240, arms=(((30, -138), (58, -158)), ((-28, -130), (-52, -152))), legs=((-40, -2), (38, -4)), lean=10, mouth="o"); stand(g, "twin_tails", "idle", 0, 870); stand(g, "pompadour", "idle", 0, 1040)
@page("ending/ending_04_fix_your_hair")
def _(g):
    arms = (((34, -126), (70, -140)), ((34, -96), (78, -86))); (cx, cy), (sx, sy) = (barber_hand(390, a) for a in arms)
    g.pen(floor, 220, 1070).pen(barber, 390, arms=arms).pen(comb, cx + 2, cy - 10).pen(shears, sx + 44, sy, -12, .68); stand(g, "twin_tails", "idle", 0, 720, k=1.1); stand(g, "pompadour", "idle", 0, 910, k=1.1)
@page("ending/ending_05_look_at_each_other")
def _(g):
    g.pen(floor, 300, 990)
    for who, x, fl in (("twin_tails", 490, False), ("pompadour", 800, True)): kid(g, who, x, G - 146, arms=(((-22, 32), (-28, 52)), ((22, 32), (28, 52))), legs=(((-12, 66), (-16, 80)), ((12, 66), (12, 80))), k=1.7, flip=fl)
@page("ending/ending_06_and_say_no")
def _(g):
    arms = (((34, -126), (66, -134)), ((30, -92), (62, -72))); (cx, cy), (sx, sy) = (barber_hand(340, a, lean=-8) for a in arms)
    g.pen(floor, 200, 1090).pen(barber, 340, arms=arms, mouth="o", lean=-8).pen(comb, cx + 3, cy - 8).pen(shears, sx + 40, sy + 8, 30, .68); stand(g, "twin_tails", "jump", 2, 720, G - 30, k=1.15); stand(g, "pompadour", "jump", 2, 940, G - 24, k=1.15); g.pen(rays, 720, 170, 5, 40, 74).pen(rays, 950, 190, 5, 46, 80)
@page("ending/ending_07_bad_hair_good_friends")
def _(g):
    walk = (((-18, 64), (-30, 80)), ((18, 62), (26, 80)))
    g.pen(grass, 150, 420, 1080).pen(floor, 110, 1170).pen(salon, 150, k=.55); kid(g, "twin_tails", 660, G - 104, arms=(((36, 30), (72, 34)), ((-24, 28), (-34, 46))), legs=walk, k=1.2); kid(g, "pompadour", 850, G - 104, arms=(((-36, 30), (-78, 34)), ((24, 28), (36, 44))), legs=walk, k=1.2)
    def love(p):
        t = np.linspace(0, 2 * np.pi, 24); q = [(760 + 1.25 * 16 * np.sin(u) ** 3, 168 - 1.3 * (13 * np.cos(u) - 5 * np.cos(2 * u) - 2 * np.cos(3 * u) - np.cos(4 * u))) for u in t]; p.hatch(q, RED, 5.5, drop=0); p.curve(q, M.RED_INK, .7)
    g.pen(love)

if __name__ == "__main__":
    for path, fn in PAGES.items():
        if ONLY in path: g = Page(path); fn(g); g.im.convert("RGB").save(ART / (path + ".png")); print(path)
