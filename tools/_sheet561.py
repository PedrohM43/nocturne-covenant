import sys, glob, os
from PIL import Image, ImageDraw
phase=sys.argv[1]
base=r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523\build\VisualContinuous\screenshots"
files=sorted(glob.glob(os.path.join(base,f"rev561_*_{phase}_*.png")))
cols=3; tw=560; th=300; label=22
rows=(len(files)+cols-1)//cols
sheet=Image.new('RGB',(cols*tw,rows*(th+label)),(18,16,22))
d=ImageDraw.Draw(sheet)
for i,f in enumerate(files):
    im=Image.open(f).convert('RGB'); im.thumbnail((tw-8,th-8))
    x=(i%cols)*tw+4; y=(i//cols)*(th+label)+label+4
    sheet.paste(im,(x,y)); d.text(((i%cols)*tw+6,(i//cols)*(th+label)+5),os.path.basename(f),fill=(240,220,180))
out=os.path.join(base,f"_sheet_rev561_{phase}.jpg"); sheet.save(out,quality=82)
print(out, len(files))
