import sys
from PIL import Image
# grid.py out cols scale cell files...
out, cols, scale = sys.argv[1], int(sys.argv[2]), float(sys.argv[3]); files = sys.argv[4:]
ims = [Image.open(f).convert('RGBA') for f in files]
ims = [i.resize((int(i.width*scale), int(i.height*scale)), Image.LANCZOS) for i in ims]
cw = max(i.width for i in ims)+6; ch = max(i.height for i in ims)+6
rows = (len(ims)+cols-1)//cols
bg = Image.new('RGBA', (cw*cols, ch*rows), (34, 46, 60, 255))
for k, i in enumerate(ims): bg.alpha_composite(i, ((k%cols)*cw+3, (k//cols)*ch+3))
bg.save(out)
