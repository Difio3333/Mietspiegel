# Draws the app icons. Usage: python tool/make_icon.py assets/icon  (needs Pillow)
import sys
from PIL import Image, ImageDraw
OUT=sys.argv[1]; S=4096
BLUE=(0,90,159); TOP=(18,112,190); BOT=(0,70,128); WHITE=(255,255,255)
def gradient():
    im=Image.new("RGB",(S,S))
    d=ImageDraw.Draw(im)
    for y in range(S):
        t=y/(S-1); d.line([(0,y),(S,y)],fill=tuple(round(a+(b-a)*t) for a,b in zip(TOP,BOT)))
    return im
def house(d,scale,col_house,col_check,cx=S/2,cy=S/2):
    w=S*scale
    def P(x,y): return (cx+(x-0.5)*w, cy+(y-0.5)*w)
    r=0.035*w
    roof=[P(0.5,0.06),P(0.98,0.50),P(0.02,0.50)]
    d.polygon(roof,fill=col_house); d.line(roof+[roof[0]],fill=col_house,width=int(2*r),joint="curve")
    for p in roof: d.ellipse([p[0]-r,p[1]-r,p[0]+r,p[1]+r],fill=col_house)
    x0,y0=P(0.15,0.40); x1,y1=P(0.85,0.95)
    d.rounded_rectangle([x0,y0,x1,y1],radius=int(0.06*w),fill=col_house)
    # chimney
    cx0,cy0=P(0.70,0.12); cx1,cy1=P(0.80,0.36); d.rectangle([cx0,cy0,cx1,cy1],fill=col_house)
    pts=[P(0.32,0.70),P(0.45,0.82),P(0.69,0.56)]; lw=int(0.085*w)
    d.line(pts,fill=col_check,width=lw,joint="curve")
    for p in (pts[0],pts[-1]): d.ellipse([p[0]-lw/2,p[1]-lw/2,p[0]+lw/2,p[1]+lw/2],fill=col_check)
def save(im,name,size): im.resize((size,size),Image.LANCZOS).save(f"{OUT}/{name}")
# full icon (legacy Android, iOS, Play store): square, no transparency
im=gradient(); house(ImageDraw.Draw(im),0.62,WHITE,BLUE,cy=S*0.51); save(im,"icon.png",1024); save(im,"play_icon_512.png",512)  # copy to store/android/de-DE/images/icon.png
# adaptive foreground: transparent, inside the 66/108 safe zone
fg=Image.new("RGBA",(S,S),(0,0,0,0)); house(ImageDraw.Draw(fg),0.60,WHITE,(0,0,0,0),cy=S*0.51)
# punch the check out so it shows the background
fg2=Image.new("RGBA",(S,S),(0,0,0,0)); d=ImageDraw.Draw(fg2); house(d,0.60,WHITE,BLUE,cy=S*0.51)
px=fg2.load()
# simpler: keep blue check in the foreground (background is the same blue)
save(fg2,"foreground.png",1024)
# monochrome for Android 13 themed icons: house with the check cut out
mono=Image.new("L",(S,S),0); house(ImageDraw.Draw(mono),0.60,255,0,cy=S*0.51)
m=Image.new("RGBA",(S,S),(255,255,255,0)); m.putalpha(mono); save(m,"monochrome.png",1024)
# preview: full icon plus foreground masked as a circle on the background
bg=gradient(); bg.paste(fg2,(0,0),fg2); mask=Image.new("L",(S,S),0); ImageDraw.Draw(mask).ellipse([S*(1-72/108)/2]*2+[S-S*(1-72/108)/2]*2,fill=255)
c=bg; cm=Image.new("L",(S,S),0); ImageDraw.Draw(cm).ellipse([0,0,S,S],fill=255)  # visible area after the 16% inset
prev=Image.new("RGB",(2*512+60,512+40),(235,235,235)); prev.paste(im.resize((512,512),Image.LANCZOS),(20,20))
circ=Image.new("RGB",(S,S),(235,235,235)); circ.paste(c,(0,0),cm); prev.paste(circ.resize((512,512),Image.LANCZOS),(552,20))
prev.save(f"{OUT}/../preview.png")
