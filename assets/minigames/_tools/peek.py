import sys, glob, os
from PIL import Image
# usage: peek.py out.png scale files...  (checker bg)
out, scale, files = sys.argv[1], float(sys.argv[2]), sys.argv[3:]
ims = [Image.open(f).convert('RGBA') for f in files]
ims = [i.resize((int(i.width*scale), int(i.height*scale)), Image.LANCZOS) for i in ims]
W = max(i.width for i in ims); H = sum(i.height+4 for i in ims)
bg = Image.new('RGBA', (W, H), (30, 40, 52, 255))
for yy in range(0, H, 16):
    for xx in range(0, W, 16):
        if (xx//16+yy//16) % 2: bg.paste((38, 50, 64, 255), (xx, yy, xx+16, yy+16))
y = 0
for i in ims: bg.alpha_composite(i, (0, y)); y += i.height+4
bg.save(out)
