import glob, os, sys
from PIL import Image, ImageDraw
p = r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
tag = sys.argv[1] if len(sys.argv) > 1 else "antes"
files = sorted(glob.glob(os.path.join(p, "build", "VisualContinuous", "screenshots", f"rev557_*_{tag}_*.png")))
files = [f for f in files if not f.endswith(".import")]
cols, tw, th, lab = 3, 640, 360, 24
rows = (len(files) + cols - 1) // cols
sheet = Image.new("RGB", (cols*tw, rows*(th+lab)), (18,18,24))
d = ImageDraw.Draw(sheet)
for i, f in enumerate(files):
    im = Image.open(f).convert("RGB")
    im.thumbnail((tw, th))
    x, y = (i%cols)*tw, (i//cols)*(th+lab)
    sheet.paste(im, (x+(tw-im.width)//2, y+lab+(th-im.height)//2))
    d.text((x+8, y+5), os.path.basename(f), fill=(240,220,170))
out = os.path.join(p, "build", "VisualContinuous", "screenshots", f"_sheet_rev557_{tag}.jpg")
sheet.save(out, quality=88)
print(out, sheet.size, len(files))
