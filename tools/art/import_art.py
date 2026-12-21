# One-off helper used to cut Conor's art uploads into assets/ (D-035).
# Edit the input paths (H = folder of uploads, order.txt = upload order) before re-running.
# Not part of the game build (tools/ is excluded from export).
import os, sys
import numpy as np
from PIL import Image
H='/mnt/project-files/uploads/hearth/'
R='/home/user/arena-ricochet/assets/'
fs=open('/tmp/art/order.txt').read().split()
ROSTER="rammer dash spike volt blaze frost toxic robo gravity boom shadow magnet champ saw quake spore tide void fang steam pharaoh storm thorn disco draco jester candy shogun alien knight hive chilli wizard biker target shark".split()
# poses: conor order, volt/frost/blaze swapped
POSE_ORDER="rammer dash spike frost blaze volt toxic robo gravity boom shadow magnet champ saw quake spore tide void fang steam pharaoh storm thorn disco draco jester candy alien shogun knight hive chilli wizard biker target shark".split()
os.makedirs(R+'abilities',exist_ok=True); os.makedirs(R+'poses',exist_ok=True); os.makedirs(R+'ui',exist_ok=True)
def bbox_crop(im):
    a=np.array(im)[...,3]
    ys,xs=np.where(a>8)
    return im.crop((xs.min(),ys.min(),xs.max()+1,ys.max()+1))
def segs(profile):
    on=profile>0.01; out=[];s=None
    for i,v in enumerate(on):
        if v and s is None: s=i
        if not v and s is not None:
            if i-s>40: out.append((s,i))
            s=None
    if s is not None: out.append((s,len(on)))
    return out
k=0
for g in range(4):
    im=Image.open(H+fs[g]).convert('RGBA'); a=np.array(im)[...,3]>40
    cs=segs(a.mean(0)); rs=segs(a.mean(1))
    assert len(cs)==3 and len(rs)==3,(g,cs,rs)
    for r in rs:
        for c in cs:
            cell=bbox_crop(im.crop((c[0],r[0],c[1],r[1])))
            s=max(cell.size); sq=Image.new('RGBA',(s,s)); sq.paste(cell,((s-cell.width)//2,(s-cell.height)//2))
            sq.resize((256,256),Image.LANCZOS).save(R+'abilities/%s.png'%ROSTER[k]); k+=1
# poses: trim, keep height <= 1024
for i,f in enumerate(fs[4:40]):
    im=bbox_crop(Image.open(H+f).convert('RGBA'))
    sc=min(1.0,1100/im.height); im=im.resize((round(im.width*sc),round(im.height*sc)),Image.LANCZOS)
    im.save(R+'poses/%s.png'%POSE_ORDER[i])
names=['logo','app_icon','key_art','coin','gem','drop_closed','star','drop_open','trophy','lock','button','panel','frame_blue','frame_purple','frame_gold']
for n,f in zip(names,fs[40:55]):
    im=Image.open(H+f)
    if n=='key_art':
        im.convert('RGB').resize((2560,1440),Image.LANCZOS).save(R+'ui/key_art.jpg',quality=86); continue
    if n=='app_icon':
        im.convert('RGB').save(R+'ui/app_icon.png'); continue
    im=bbox_crop(im.convert('RGBA'))
    if n=='logo': im.thumbnail((1600,1600),Image.LANCZOS)
    elif n in('button',): im.thumbnail((640,640),Image.LANCZOS)
    else: im.thumbnail((512,512),Image.LANCZOS)
    im.save(R+'ui/%s.png'%n)
    print(n, im.size)
