"""Fits the batch-2 character strips to one size: the same head (66 px face on the 2x canvas),
the same chin height and legs for both friends, opaque white faces and body lines as thick as
every other outline. Feet stay on y 332, body centre on x 224, 448x352 a frame.
Run: python tools/art/fit_friends.py <ohnomyhair_art folder of batch 2>"""
import sys, pathlib
import numpy as np
from PIL import Image
from scipy import ndimage as nd
SRC = pathlib.Path(sys.argv[1]) / "characters"; OUT = pathlib.Path(__file__).resolve().parents[2] / "assets/art/characters"
W, H, FOOT, MID, FACE = 448, 352, 332, 224, 66.0
yy, xx = np.mgrid[:H, :W].astype(float)

def warp(a, sy, sx):
    """Sample premultiplied, so edges stay clean."""
    p = a.copy(); p[..., :3] *= a[..., 3:] / 255
    q = np.stack([nd.map_coordinates(p[..., c], [sy, sx], order=1) for c in range(4)], 2); al = q[..., 3:] / 255
    return np.dstack([np.where(al > .01, q[..., :3] / np.maximum(al, .01), 255), q[..., 3]]).clip(0, 255)

def over(top, under):
    ta, ua = top[..., 3:] / 255, under[..., 3:] / 255; o = ta + ua * (1 - ta)
    return np.dstack([(top[..., :3] * ta + under[..., :3] * ua * (1 - ta)) / np.maximum(o, 1e-3), o * 255])

def face_of(a):
    """Visible face: its centre x, width and lowest row."""
    lum, sat = a[..., :3].mean(2), np.ptp(a[..., :3], axis=2)
    m = nd.binary_opening((a[..., 3] > 18) & (sat < 45) & (lum > 120), iterations=2); lab, n = nd.label(nd.binary_closing(m, iterations=5))
    k = 1 + int(np.argmax(nd.sum(m, lab, range(1, n + 1)))); ys, xs = np.where(lab == k)
    return (xs.min() + xs.max()) / 2, float(np.ptp(xs) + 1), float(ys.max())

def fit(a, who, act):
    r, g, b, al = (a[..., k] for k in range(4)); cx, fw, fy = face_of(a); chin = fy + 5; rx = fw / 2 + 5
    head = ((xx - cx) / (rx + 5)) ** 2 + ((yy - (chin - rx)) / (rx + 5)) ** 2 < 1
    skin = head & (np.ptp(a[..., :3], axis=2) < 60) & (a[..., :3].mean(2) > 110); a[skin, :3] = 255; a[skin, 3] = 255
    # one pink and one blue, whatever sheet the pose came from
    hair = (al > 120) & (((r > 170) & (g < 120) & (b > 70)) if who == "twin_tails" else ((b > 130) & (r < 110)))
    if hair.any(): a[al > 0, :3] += ((np.array(HAIR[who]) - np.median(a[hair][:, :3], 0)) * hair_weight(a, who)[..., None])[al > 0]; a[..., :3] = a[..., :3].clip(0, 255)
    ink = (r < 150) & (g < 95) & (b < 95) & (r >= b)
    body = np.where((ink & ~head)[..., None], a, 0); rest = np.where((ink & ~head)[..., None], 0, a)
    disc = np.clip((1 - np.sqrt(((xx - cx) / (rx - 2)) ** 2 + ((yy - (chin - rx)) / (rx - 2)) ** 2)) * rx, 0, 1) * 255
    rest = over(rest, np.dstack([np.full((H, W, 3), 255.), disc]))
    k = FACE / fw
    thick = nd.grey_dilation(body[..., 3], size=(3, 3)); col = np.stack([nd.grey_erosion(np.where(body[..., 3] > 60, body[..., c], 255), size=(3, 3)) for c in range(3)], 2)
    body = np.dstack([col * .8, thick]); legs = FOOT - chin
    tall = {"idle": 92.0, "parry": 92.0, "pull": legs}.get(act, legs * (k if who == "pompadour" else 1.0)) if who == "pompadour" else legs
    if act == "parry": tall = legs * k * 92.0 / PARRY
    if act == "hang": tall = 88.0
    sy, sx = tall / legs, (k if who == "pompadour" else 1.0); nc = FOOT - tall; ncx = MID + (cx - MID) * sx
    # hanging arms reach past the head: only what is below the chin is squeezed
    by = np.where(yy > nc, chin + (yy - nc) / sy, chin + (yy - nc) / (.8 if act == "hang" else max(sx, .85)))
    body = warp(body, by, MID + (xx - MID) / sx)
    # the head grows or shrinks about the chin; hair beyond it just moves along
    dx, dy = xx - ncx, yy - nc; d = np.hypot(dx, dy) + 1e-6; reach = 2 * rx
    if who == "pompadour": s = d / k
    else: s = np.where(d < reach * k, d / k, d - reach * (k - 1))
    rest = warp(rest, chin + dy / d * s, cx + dx / d * s)
    return over(rest, body), (round(fw), round(legs), round(tall))

PARRY = 80.0
HAIR = {"twin_tails": (234, 28, 142), "pompadour": (24, 66, 214)}

def hair_weight(a, who):
    r, g, b = (a[..., k] for k in range(3))
    return np.clip(((np.minimum(r, b) - g) if who == "twin_tails" else (b - np.maximum(r, g))) / 60.0, 0, 1)

# Her tails hang close unless they are doing something: scissors only hurt the body, so a
# wide head of hair looked hit when it wasn't. Open tails now mean gliding or catching.
CLOSE = {"idle", "run", "jump", "fall", "hang"}
def gather(a, keep=.6, head=34):
    pink = hair_weight(a, "twin_tails") > .25; tails, rest = a.copy(), a.copy(); tails[~pink, 3] = 0; rest[pink, 3] = 0
    dx = xx - MID; tails = warp(tails, yy, MID + np.sign(dx) * np.where(abs(dx) < head, abs(dx), head + (abs(dx) - head) / keep))
    tails[..., 3] = (tails[..., 3] * 1.15).clip(0, 255); return over(rest, tails)

def hatch(a, seed):
    """The parry sheet filled his hair in solid: let the paper through again."""
    rng = np.random.default_rng(seed); inner = nd.binary_erosion((hair_weight(a, "pompadour") > .4) & (a[..., 3] > 120), iterations=4); ys, xs = np.where(inner)
    u = np.array([np.cos(np.radians(-58)), np.sin(np.radians(-58))]); d = -(xx - xs.mean()) * u[1] + (yy - ys.mean()) * u[0]; t = (xx - xs.mean()) * u[0] + (yy - ys.mean()) * u[1]
    gap = np.zeros((H, W)); k = -95.0
    while k < 95:
        wide = rng.uniform(.8, 2.1); bow = rng.uniform(-.0016, .0016) * t * t + 1.1 * np.sin(t / 7 + k); gap = np.maximum(gap, np.clip(wide - abs(d - k - bow), 0, 1) * np.clip(nd.gaussian_filter1d(rng.standard_normal(400), 5)[(t + 200).astype(int).clip(0, 399)] * 3 + 1.1, 0, 1)); k += rng.uniform(4.6, 8.2)
    a = a.copy(); w = (gap * nd.gaussian_filter(inner.astype(float), .8) * .92)[..., None]; a[..., :3] = a[..., :3] * (1 - w) + np.array([222., 232, 252]) * w; return a

for who in HAIR:  # HUD portraits: nothing is ever behind them, so the face is simply bare
    f = OUT / "portraits" / (who + ".png"); a = np.asarray(Image.open(f).convert("RGBA")).astype(float)
    skin = (np.ptp(a[..., :3], axis=2) < 60) & (a[..., :3].mean(2) > 200) & (a[..., 3] > 40); a[skin, 3] = 0
    Image.fromarray(a.astype("uint8"), "RGBA").save(f)
for who in ("twin_tails", "pompadour"):
    for f in sorted((SRC / who).glob("*.png")):
        im = np.asarray(Image.open(f).convert("RGBA")).astype(float); out = np.zeros_like(im); info = []
        for i in range(im.shape[1] // W):
            o, t = fit(im[:, i * W:(i + 1) * W].copy(), who, f.stem)
            if who == "twin_tails" and f.stem in CLOSE: o = gather(o)
            if f.stem == "parry": o = hatch(o, i)
            out[:, i * W:(i + 1) * W] = o
            ys, xs = np.where(o[..., 3] > 60); info.append(t + (FOOT - ys.min(), int(xs.min()), int(xs.max())))
        (OUT / who).mkdir(exist_ok=True); Image.fromarray(out.clip(0, 255).astype("uint8"), "RGBA").save(OUT / who / f.name)
        print(who, f.stem, "(face, chin->foot before, after, height, x0, x1)", info)
