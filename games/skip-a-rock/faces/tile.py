import sys,glob
from PIL import Image,ImageDraw
files=sorted(glob.glob(sys.argv[1]))
cols=int(sys.argv[3]);w=int(sys.argv[4]);rows=int(sys.argv[5])
per=cols*rows
for s in range(0,len(files),per):
    chunk=files[s:s+per]
    ims=[Image.open(f) for f in chunk]
    h=int(ims[0].height*w/ims[0].width)
    sheet=Image.new('RGB',(cols*w,rows*h))
    d=ImageDraw.Draw(sheet)
    for i,(f,im) in enumerate(zip(chunk,ims)):
        x,y=(i%cols)*w,(i//cols)*h
        sheet.paste(im.resize((w,h)),(x,y))
        d.text((x+2,y+2),f.split('/')[-1][:-4],fill=(255,255,0))
    sheet.save(f"{sys.argv[2]}_{s//per:02d}.jpg",quality=85)
