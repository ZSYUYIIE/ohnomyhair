"""SalonCrayon.ttf: the Schoolbell handwriting gone over with the main page's wax stroke.
Each letter is thinned to its pen path, redrawn with the stroke from make_crayon_set.py and
traced back to outlines, so it stays a normal font: any size, any colour, same widths.
Also writes assets/art/ui/wax.png, the bare stroke that Crayon.line() lays along its path.
Needs numpy, scipy, Pillow, scikit-image and fonttools. Run: python tools/art/make_crayon_font.py"""
import pathlib, sys, zlib
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage as nd
from skimage.morphology import skeletonize
from skimage.measure import find_contours, approximate_polygon
from fontTools.ttLib import TTFont
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen
sys.path.insert(0, str(pathlib.Path(__file__).parent))
import make_crayon_set as wax

ROOT = pathlib.Path(__file__).resolve().parents[2]
SRC = ROOT / "assets/fonts/Schoolbell-Regular.ttf"
PX = 300          # em size the letters are drawn at
STROKE = 31.0     # pen width at that size
CHARS = [chr(c) for c in range(33, 127)] + list("·‹›–—’‘“”…é×")
PAD = 60

def paths(mask):
    """Walk the skeleton: one list of points per branch."""
    sk = skeletonize(mask); pts = set(map(tuple, np.argwhere(sk))); out = []
    near = lambda p: [(p[0]+a, p[1]+b) for a in (-1, 0, 1) for b in (-1, 0, 1) if (a or b) and (p[0]+a, p[1]+b) in pts]
    nodes = {p for p in pts if len(near(p)) != 2}; used = set()
    def walk(a, b):
        line = [a, b]; used.add((a, b)); used.add((b, a))
        while line[-1] not in nodes:
            nxt = [q for q in near(line[-1]) if (line[-1], q) not in used and q != line[-2]]
            if not nxt: break
            q = nxt[0]; used.add((line[-1], q)); used.add((q, line[-1])); line.append(q)
        return line
    for n in sorted(nodes):
        for q in near(n):
            if (n, q) not in used: out.append(walk(n, q))
    done = {p for l in out for p in l}
    for p in sorted(pts - done):           # closed loops have no ends
        if p in done: continue
        ns = near(p)
        if ns: l = walk(p, ns[0]); out.append(l + [l[0]]); done |= set(l)
        else: out.append([p, p])
    return [np.array(l, float)[:, ::-1] for l in out]

def ink(ch, font):
    """The letter in wax: an alpha image with the pen origin at (PAD, ascent + PAD)."""
    wax.rng = np.random.default_rng(zlib.crc32(ch.encode()) + 5)
    asc = font.getmetrics()[0]; w = int(font.getlength(ch)) + 2 * PAD; h = sum(font.getmetrics()) + 2 * PAD
    im = Image.new("L", (w, h)); ImageDraw.Draw(im).text((PAD, PAD), ch, 255, font); m = np.asarray(im) > 127
    p = wax.Pic(w, h); dots, n = nd.label(m); th = STROKE / 10.2
    for line in paths(m):
        length = np.hypot(*np.diff(line, axis=0).T).sum()
        blob = dots[int(line[0][1]), int(line[0][0])]
        if length < 14 and (dots == blob).sum() < 1500:      # a full stop, an i's dot
            x, y = line.mean(0); r = np.sqrt((dots == blob).sum() / np.pi) * 1.15
            p.hatch(wax.ell(x, y, r, r), (0, 0, 0), 9, th=1.7, drop=0); p.curve(wax.ell(x, y, r * .8, r * .8), (0, 0, 0), 1.2); continue
        if length < 6: continue          # a spur of the thinning, not a pen stroke
        if length < 40: line = np.vstack([line, line[-1] + (line[-1] - line[0]) / max(length, 1) * 9]) if len(line) > 1 else line
        k = max(2, int(length / 26)); keep = line[np.linspace(0, len(line) - 1, k + 1).astype(int)]
        keep[1:-1] += wax.rng.normal(0, 1.6, keep[1:-1].shape)
        p.line([tuple(q) for q in keep], (0, 0, 0), .12, th, 5, 1.2)
    return p.a[..., 3], asc

def main():
    font = ImageFont.truetype(str(SRC), PX); src = TTFont(SRC); upm = 2048; k = upm / PX; cmap = src.getBestCmap()
    glyphs, widths, table = {}, {}, {}
    def put(name, width, polys):
        pen = TTGlyphPen(None)
        for q in polys:
            pen.moveTo(tuple(q[0])); [pen.lineTo(tuple(t)) for t in q[1:]]; pen.closePath()
        glyphs[name] = pen.glyph(); widths[name] = (int(width), 0)
    put(".notdef", upm * .5, []); put("space", font.getlength(" ") * k, []); table[32] = "space"; table[160] = "space"
    total = 0
    for ch in CHARS:
        if ord(ch) not in cmap: print("not in Schoolbell:", ch); continue
        a, asc = ink(ch, font); a = nd.gaussian_filter(np.pad(a, 2), 1.0); polys = []
        for c in find_contours(a, .42):
            c = approximate_polygon(c, .7)[:-1]
            if len(c) < 3: continue
            area = .5 * np.sum(c[:, 1] * np.roll(c[:, 0], -1) - np.roll(c[:, 1], -1) * c[:, 0])
            if abs(area) < 22: continue
            polys.append([(round((x - 2 - PAD) * k), round((asc + PAD + 2 - y) * k)) for y, x in c][::-1]); total += len(c)
        name = "u%04X" % ord(ch); put(name, font.getlength(ch) * k, polys); table[ord(ch)] = name
    fb = FontBuilder(upm, isTTF=True); fb.setupGlyphOrder(list(glyphs)); fb.setupCharacterMap(table); fb.setupGlyf(glyphs)
    fb.setupHorizontalMetrics({n: (w, glyphs[n].xMin if glyphs[n].numberOfContours else 0) for n, (w, _) in widths.items()})
    asc, desc = (round(v * k) for v in font.getmetrics()); fb.setupHorizontalHeader(ascent=asc, descent=-desc)
    fb.setupOS2(sTypoAscender=asc, sTypoDescender=-desc, usWinAscent=asc, usWinDescent=desc); fb.setupPost()
    fb.setupNameTable({"familyName": "Salon Crayon", "styleName": "Regular", "copyright": "Derived from Schoolbell (Apache License 2.0, Font Diner Inc); redrawn in crayon for Oh No My Hair."})
    out = ROOT / "assets/fonts/SalonCrayon.ttf"; fb.save(out); print(len(glyphs), "glyphs", total, "points", out.stat().st_size // 1024, "KB")
    # the bare stroke, joined end to start so it can repeat along a line
    s = wax.WAX; n = 40; t = np.linspace(0, 1, n)[None]; s = np.concatenate([s[:, n:-n], s[:, -n:] * (1 - t) + s[:, :n] * t], 1)
    s = nd.zoom(s, (32 / s.shape[0], 512 / s.shape[1]), order=1)
    Image.fromarray(np.dstack([np.full(s.shape + (3,), 255.), s * 255]).clip(0, 255).astype("uint8"), "RGBA").save(ROOT / "assets/art/ui/wax.png")

if __name__ == "__main__": main()
