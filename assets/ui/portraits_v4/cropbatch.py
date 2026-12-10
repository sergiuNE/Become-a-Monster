# Knipt elk dier uit een groepsfoto (boxen in viewport-punten), haalt de achtergrond weg, 512x512 PNG.
import sys, json
import numpy as np
from PIL import Image, ImageFilter
src, boxes_json, scale = sys.argv[1], sys.argv[2], float(sys.argv[3])
boxes = json.loads(open(boxes_json).read())
full = Image.open(src).convert('RGB')
W, H = full.size
arr = np.asarray(full).astype(np.int32)
bg = np.median(arr[:15].reshape(-1, 3), axis=0)
d = np.sqrt(((arr - bg) ** 2).sum(axis=2))
alpha = np.clip((d - 55) / 55, 0, 1)
a_img = Image.fromarray((alpha * 255).astype(np.uint8))
# dunne lijnen (1-2 px) weg: openen
a_img = a_img.filter(ImageFilter.MinFilter(5)).filter(ImageFilter.MaxFilter(5))
alpha2 = np.minimum(np.asarray(a_img), (alpha * 255).astype(np.uint8))
rgba = Image.fromarray(np.dstack([arr.astype(np.uint8), alpha2]), 'RGBA')
for name, (x0, y0, x1, y1) in boxes.items():
    pad = 0.06 * (x1 - x0 + y1 - y0)
    bx = (max(0, int((x0 - pad) * scale)), max(0, int((y0 - pad) * scale)), min(W, int((x1 + pad) * scale)), min(H, int((y1 + pad) * scale)))
    c = rgba.crop(bx)
    ca = np.asarray(c).copy()
    from scipy import ndimage
    lab, n = ndimage.label(ca[..., 3] > 40)
    keep = np.zeros(lab.shape, bool)
    cw = ca.shape[1]
    for k in range(1, n + 1):
        ys_, xs_ = np.where(lab == k)
        if len(xs_) < 30: continue
        cx = xs_.mean() / cw
        if 0.18 < cx < 0.82 or (xs_.min() > 0.1 * cw and xs_.max() < 0.9 * cw):
            keep |= lab == k
    ca[..., 3] = np.where(keep, ca[..., 3], 0)
    c = Image.fromarray(ca, 'RGBA')
    a = ca[..., 3]
    ys, xs = np.where(a > 40)
    if len(xs) == 0:
        print('LEEG', name); continue
    c = c.crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))
    side = int(max(c.size) * 1.12)
    sq = Image.new('RGBA', (side, side), (0, 0, 0, 0))
    sq.paste(c, ((side - c.size[0]) // 2, (side - c.size[1]) // 2))
    sq.resize((512, 512), Image.LANCZOS).save(name + '.png')
    print(name, c.size)
