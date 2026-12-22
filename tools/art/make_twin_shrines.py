"""Builds assets/arenas/arena_07.jpg (Twin Shrines) from Conor's painted arena_05.jpg:
the middle shrine is paved over, two smaller ones go on the side motifs, and the
whole scene is graded to night. Needs Pillow and numpy. Run from the repo root.
"""
from PIL import Image, ImageFilter, ImageDraw, ImageChops
import numpy as np
S=1.6
src=Image.open('assets/arenas/arena_05.jpg').convert('RGB')
b=lambda *v: tuple(round(x*S) for x in v)
base=src.copy()
def paste(img,xy,feather):
    m=Image.new('L',img.size,0); f=round(feather*S)
    ImageDraw.Draw(m).rectangle((f,f,img.width-f,img.height-f),fill=255)
    base.paste(img,b(*xy),m.filter(ImageFilter.GaussianBlur(f/2)))
# open the middle: mirrored paving over the old shadow, then the carved square motif
patch=src.crop(b(128,192,541,708)); paste(patch,(528,192),6)
strip=src.crop(b(128,192,267,708)).transpose(Image.FLIP_LEFT_RIGHT); paste(strip,(933,192),6)
# plain slabs over the carved square, so only things that matter stand out (D-047)
slab=src.crop(b(312,585,538,815)); slab=slab.resize(b(290,276),Image.LANCZOS); paste(slab,(655,312),7)
# plain tiles over the six blue diamonds, copied from the tile beside each one
for cx in(294,693,1305):
    for cy in(230,673):
        side=-68 if cx>800 else 66
        tile=base.crop(b(cx+side-34,cy-32,cx+side+34,cy+32)); paste(tile,(cx-34,cy-32),4)
def grade(im,mul,sat,gamma):
    a=np.asarray(im,dtype=np.float32)/255
    l=(a@np.array([.3,.59,.11],dtype=np.float32))[...,None]
    a=l+(a-l)*sat
    a=np.clip(a,0,1)**gamma*np.array(mul,dtype=np.float32)
    return Image.fromarray((np.clip(a,0,1)*255).astype('uint8'))
night=grade(base,(.60,.66,1.12),.45,1.15)
# keep the tile inlays glowing
a=np.asarray(base).astype(int); blue=((a[...,2]-a[...,0])>25)
m=Image.fromarray((blue*255).astype('uint8')).filter(ImageFilter.GaussianBlur(2))
night=Image.composite(grade(base,(1.3,1.7,1.7),1.5,.8),night,m)
glow=m.resize((640,360)).filter(ImageFilter.GaussianBlur(9)).resize(src.size)
night=ImageChops.screen(night,Image.merge('RGB',[glow.point(lambda v:v*.10),glow.point(lambda v:v*.55),glow.point(lambda v:v*.8)]))
# shrines on the two side motifs
K=.66
sh=src.crop(b(610,262,992,642)); sz=(round(sh.width*K),round(sh.height*K))
mask=Image.new('L',sh.size,0); d=ImageDraw.Draw(mask)
def R(x0,y0,x1,y1): d.rounded_rectangle(b(x0-610,y0-262,x1-610,y1-262),6,fill=255)
R(619,272,983,632)
for x0,x1 in((612,700),(902,990)):
    for y0,y1 in((263,352),(552,640)): R(x0,y0,x1,y1)
g=grade(sh,(1.0,.93,.98),1.0,1.05).resize(sz,Image.LANCZOS); mask=mask.resize(sz,Image.LANCZOS)
for cx in(400,1200):
    pos=(round(cx*S-sz[0]/2),round(450*S-sz[1]/2))
    shd=Image.new('L',src.size,0); shd.paste(mask,(pos[0]+26,pos[1]+30)); shd=shd.resize((640,360)).filter(ImageFilter.GaussianBlur(5)).resize(src.size).point(lambda v:v*.65)
    night.paste((8,8,26),(0,0),shd)
    halo=Image.new('L',src.size,0); halo.paste(mask,pos); halo=halo.resize((640,360)).filter(ImageFilter.GaussianBlur(26)).resize(src.size).point(lambda v:v*.42)
    night=ImageChops.screen(night,Image.merge('RGB',[halo,halo.point(lambda v:v*.62),halo.point(lambda v:v*.25)]))
    night.paste(g,pos,mask)
night.save('assets/arenas/arena_07.jpg',quality=90)
