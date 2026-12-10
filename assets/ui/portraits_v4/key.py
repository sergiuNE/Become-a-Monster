# Groen/magenta scherm weg -> transparante, vierkante portret-PNG (512x512).
import sys
import numpy as np
from PIL import Image, ImageFilter
src, dst = sys.argv[1], sys.argv[2]
im = np.asarray(Image.open(src).convert('RGB')).astype(np.int32)
h, w, _ = im.shape
bg = np.median(np.concatenate([im[:, :20].reshape(-1, 3), im[:, -20:].reshape(-1, 3)]), axis=0)
d = np.sqrt(((im - bg) ** 2).sum(axis=2))
# kleurafstand: dichtbij achtergrond = transparant, met zachte rand
a = np.clip((d - 60) / 60, 0, 1)
# groene/magenta zweem op randen weghalen
r, g, b = im[..., 0], im[..., 1], im[..., 2]
if bg[1] > bg[0] and bg[1] > bg[2]:
    spill = g > np.maximum(r, b) + 30
else:
    spill = (r > g + 60) & (b > g + 60) & (np.abs(r - b) < 50) & (a < 0.6)
a[spill & (a < 1)] *= 0.3
alpha = (a * 255).astype(np.uint8)
rgba = np.dstack([im.astype(np.uint8), alpha])
img = Image.fromarray(rgba, 'RGBA')
ys, xs = np.where(alpha > 40)
x0, x1, y0, y1 = xs.min(), xs.max(), ys.min(), ys.max()
img = img.crop((x0, y0, x1 + 1, y1 + 1))
side = int(max(img.size) * 1.12)
sq = Image.new('RGBA', (side, side), (0, 0, 0, 0))
sq.paste(img, ((side - img.size[0]) // 2, (side - img.size[1]) // 2))
sq = sq.resize((512, 512), Image.LANCZOS)
sq.save(dst)
print(dst, img.size)
