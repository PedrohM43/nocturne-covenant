import sys, glob, os
from PIL import Image, ImageDraw
pat, out, cols = sys.argv[1], sys.argv[2], int(sys.argv[3])
files = sorted(glob.glob(pat))
tw = 640
thumbs=[]
for f in files:
    im = Image.open(f).convert('RGB'); im.thumbnail((tw, 400))
    thumbs.append((os.path.basename(f), im))
rows = (len(thumbs)+cols-1)//cols
cellh = max(t.height for _,t in thumbs)+22
sheet = Image.new('RGB', (cols*tw, rows*cellh), (20,20,20))
d = ImageDraw.Draw(sheet)
for i,(name,im) in enumerate(thumbs):
    x,y = (i%cols)*tw, (i//cols)*cellh
    sheet.paste(im,(x,y+22)); d.text((x+4,y+4), name, fill=(255,220,120))
sheet.save(out, quality=82)
print(out, sheet.size, len(files))
