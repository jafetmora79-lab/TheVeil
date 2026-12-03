"""Static Stage I from the real extracted sprites + the 3-way comparison + close-ups.  python3 tools/static_stage1.py <procedural_320x200.png>"""
import sys
from PIL import Image, ImageDraw
import numpy as np
from scipy import ndimage as ndi
X='assets/extracted_v2/'; SH='assets/screenshots/'
L=lambda n:Image.open(X+n+'.png').convert('RGBA')
core,eye,full=L('core'),L('eye'),L('stage1_full')
EYE_S=0.60                                  # eye vs core: keeps one pixel density (core blocks ~3-4px, eye blocks ~5px -> 4px)
a=np.array(core)[...,3]>0
body=ndi.binary_opening(a,structure=np.ones((15,15)))            # strip the thin spikes -> the fleshy mass
cy,cx=ndi.center_of_mass(body); ys,xs=np.where(body)
print('body bbox',xs.min(),ys.min(),xs.max(),ys.max(),'centroid',round(cx),round(cy))
e=eye.resize((round(eye.width*EYE_S),round(eye.height*EYE_S)),Image.NEAREST)
comp=core.copy(); ex,ey=round(cx-e.width/2),round(cy-e.height/2+4)
# dark recessed socket: blocky (3px cells) so it matches the core's pixel grid; two shades of the core's own darks
sock=Image.new('RGBA',comp.size,(0,0,0,0)); sp=sock.load(); R0=e.width/2+7; ecx,ecy=ex+e.width/2,ey+e.height/2
for by in range(0,comp.height,3):
    for bx in range(0,comp.width,3):
        d=((bx+1.5-ecx)**2+(by+1.5-ecy)**2)**.5
        if d<R0 and np.array(core)[min(by+1,comp.height-1),min(bx+1,comp.width-1),3]>0:
            col=(26,4,9,255) if d<R0-4 else (74,12,16,255)
            if d>=R0-4 and (bx//3+by//3)%2: col=(26,4,9,255)
            for yy in range(3):
                for xx in range(3):
                    if bx+xx<comp.width and by+yy<comp.height: sp[bx+xx,by+yy]=col
comp.alpha_composite(sock)
comp.alpha_composite(e,(ex,ey)); comp.save(X+'stage1_static_composite.png')
print('eye at',ex,ey,e.size)
BGC=(20,12,16)
def panel(img,scale,w,h,label):
    p=Image.new('RGB',(w,h),BGC); i=img.resize((img.width*scale,img.height*scale),Image.NEAREST)
    p.paste(i,((w-i.width)//2,(h-i.height)//2-10),i if i.mode=='RGBA' else None)
    ImageDraw.Draw(p).text((8,h-16),label,fill=(230,210,170)); return p
proc=Image.open(sys.argv[1]).convert('RGBA').crop((60,10,260,170))
W,H=420,400
sheet=Image.new('RGB',(W*3+8,H),(0,0,0))
for i,p in enumerate([panel(full,3,W,H,'1. ORIGINAL Stage I (extracted from the sheet, x3)'),panel(proc,2,W,H,'2. PREVIOUS procedural Stage I (x2)'),panel(comp,2,W,H,'3. NEW sprite-based Stage I (core + eye sprites, x2)')]): sheet.paste(p,(i*(W+4),0))
sheet.save(SH+'v2_compare_stage1.png')
# close-ups (x6): eye, core texture, limb root, claw, tentacle
def crop(img,box,s): c=img.crop(box); return c.resize((c.width*s,c.height*s),Image.NEAREST)
tiles=[('EYE (in new creature)',crop(comp,(ex,ey,ex+e.width,ey+e.height),5)),('ORGANIC CORE texture',crop(comp,(int(cx)-45,int(cy)-95,int(cx)+45,int(cy)-35),5)),
       ('SPIKE/LIMB ROOT at body',crop(comp,(0,int(cy)-30,70,int(cy)+40),5)),('CLAW (sheet)',crop(L('claw'),(0,0,46,110),4)),('TENTACLE (sheet)',crop(L('tentacle'),(0,0,72,131),4))]
cs=Image.new('RGB',(sum(t.width for _,t in tiles)+6*len(tiles),max(t.height for _,t in tiles)+20),BGC);x=4
for n,t in tiles: cs.paste(t,(x,16),t); ImageDraw.Draw(cs).text((x,2),n,fill=(230,210,170)); x+=t.width+6
cs.save(SH+'v2_closeups_stage1.png'); print(cs.size)
