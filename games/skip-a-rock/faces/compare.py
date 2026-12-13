import sys; sys.path.insert(0,'/tmp/faces')
import preview
from PIL import Image, ImageDraw
faces={f['name']:f['f'] for f in preview.run_lua(sys.argv[1])}
pairs=[('bored','cu/0smj_19.png'),('worried','cu/0smj_43.png'),('shock','cu/0smj_66.png'),('oops','cu/0smj_57.png'),('embarrassed','cu2/vz6b_11.png'),('smug','cu2/u65p_43.png'),('grin','cu2/u65p_45.png'),('scared','cu2/vz6b_14.png'),('gasp','cu/2mgy_47.png'),('neutral','cu2/142w_14.png'),('cry','cu/0sgr_7.png'),('suspicious','cu/142w_23.png'),('laugh','cu2/vEhY_1.png'),('sly','cu2/vEhY_3.png')]
W=200
sheet=Image.new("RGB",(4*2*W,4*W),(30,30,30))
for i,(n,r) in enumerate(pairs):
    x=(i%4)*2*W; y=(i//4)*W
    sheet.paste(Image.open(r).convert('RGB').resize((W,W)),(x,y))
    sheet.paste(preview.render_face(faces[n],W),(x+W,y))
    ImageDraw.Draw(sheet).text((x+W+4,y+4),n,fill=(0,0,0))
sheet.save(sys.argv[2])
