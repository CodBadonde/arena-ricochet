# One-off helper used to cut Conor's art uploads into assets/ (D-035).
# Edit the input paths (H = folder of uploads, order.txt = upload order) before re-running.
# Not part of the game build (tools/ is excluded from export).
import os, numpy as np
from PIL import Image
R='/home/user/arena-ricochet/assets/'
os.makedirs(R+'portraits',exist_ok=True)
S=Image.new('RGB',(12*110,3*110),(50,50,50))
for i,f in enumerate(sorted(os.listdir(R+'poses'))):
    if not f.endswith('.png'): continue
    im=Image.open(R+'poses/'+f); a=np.array(im)[...,3]>60
    h,w=a.shape
    side=int(min(w, h*0.5))
    top_rows=a[:int(h*0.35)]
    ys,xs=np.where(top_rows)
    cx=int(np.median(xs)) if len(xs) else w//2
    # head top
    y0=max(0,int(np.where(a.any(1))[0][0])-int(side*0.04))
    OV={'volt.png':(0.10,0.45),'wizard.png':(0.17,0.42),'target.png':(0.0,0.5),'knight.png':(0.05,0.47)}
    if f in OV:
        y0+=int(h*OV[f][0]); cx=int(w*OV[f][1])
    x0=min(max(0,cx-side//2),w-side)
    p=im.crop((x0,y0,x0+side,y0+side)).resize((320,320),Image.LANCZOS)
    p.save(R+'portraits/'+f)
    k=len([x for x in os.listdir(R+'portraits')])-1
    t=p.resize((100,100)); S.paste(t,((k%12)*110,(k//12)*110),t)
S.save('/tmp/art/view/portraits.jpg')
