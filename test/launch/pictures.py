"""For test/launchersheet.sh. raw <picture without .png> <out>: what is see-through, from the picture over black and over white. sheet <folder> <out>: all of them, over a bright and a dark desktop."""
import sys, os
import numpy as np
from PIL import Image, ImageDraw, ImageFont
def raw(name, out):
    b, w = [np.asarray(Image.open(f"{name}.{c}.png").convert("RGB")).astype(int) for c in ("black", "white")]; a = np.clip(255 - (w - b).mean(2), 0, 255); p = np.zeros((692, 792, 4), np.uint8)
    for i, c in enumerate((2, 1, 0)): p[..., i] = np.minimum(b[..., c], a)
    p[..., 3] = a; p.tofile(out)
def desk(bright, w=836, h=736): # nothing of anybody's: a bright and a dark ground with something in it
    y, x = np.mgrid[0:h, 0:w]; wave = np.sin(x / 37) * np.sin(y / 23) * .5 + .5; lo, hi = ((205, 220, 235), (255, 255, 250)) if bright else ((8, 12, 20), (60, 45, 70)); return np.stack([lo[i] + (hi[i] - lo[i]) * wave for i in range(3)], 2)
def over(f, bright): p = np.fromfile(f, np.uint8, offset=54).reshape(692, 792, 4).astype(float); d = desk(bright); d[22:714, 22:814] = p[..., 2::-1] + d[22:714, 22:814] * (1 - p[..., 3:] / 255); return Image.fromarray(np.clip(d, 0, 255).astype(np.uint8))
def sheet(folder, out):
    rows = [("own", "stretched, as in the real one"), ("1_0_1_0", "not stretched")]; what = [("start", "start, DualSense", 0), ("ours", "our button chosen", 1), ("options", "options", 0), ("list", "a list", 1), ("quit", "a question", 0), ("licence", "licence, nothing chosen yet", 1), ("licence2", "licence, chosen", 0), ("letters", "controller with letters", 1), ("mouse", "mouse used last, on our button", 1), ("nopad", "mouse, no controller", 0)]
    W, H, N = 836, 772, 5; s = Image.new("RGB", (W * N, H * 2 * len(rows)), (40, 40, 40)); d = ImageDraw.Draw(s); f = ImageFont.load_default(24)
    for r, (lay, name) in enumerate(rows):
        for i, (n, t, bright) in enumerate(what):
            x, y = i % N * W, (r * 2 + i // N) * H; d.text((x + 12, y + 4), f"{t} ({name})", (255, 255, 255), f); q = os.path.join(folder, f"{lay}-{n}.bmp")
            if os.path.exists(q): s.paste(over(q, bright), (x, y + 36))
            else: print("missing:", q)
    s.save(out); print(out)
{"raw": raw, "sheet": sheet}[sys.argv[1]](*sys.argv[2:])
