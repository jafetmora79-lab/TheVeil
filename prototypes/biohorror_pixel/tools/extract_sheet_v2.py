"""Cut the real Stage I artwork out of asset_sheet_v2_untouched.png (offline; the reference stays untouched)."""
import json, sys
from PIL import Image
import numpy as np
from scipy import ndimage as ndi
SRC='assets/reference/asset_sheet_v2_untouched.png'; OUT='assets/extracted_v2/'
im=Image.open(SRC).convert('RGB'); a=np.array(im).astype(int)
BG=np.array([10,7,10])
# name: (bbox in sheet px, threshold)
BOX={'core':(36,479,202,656,34),'eye':(222,551,299,627,34),'pupil':(344,573,382,611,34),'glint':(418,583,440,604,34),
     'leg_a':(50,758,126,886,70),'leg_b':(158,758,214,884,70),'claw':(258,767,308,881,70),'tentacle':(361,750,437,886,70),
     'stage1_full':(48,125,196,268,34)}
meta={}
for k,(x0,y0,x1,y1,th) in BOX.items():
    pad=3; c=a[y0-pad:y1+pad,x0-pad:x1+pad]
    d=np.abs(c-BG).sum(2)
    m=d>th
    m=ndi.binary_opening(m,structure=np.ones((2,2)))|(d>th*2.2)           # drop 1px dust, keep real dark pixels
    lab,n=ndi.label(ndi.binary_closing(m,iterations=2))
    if n>1:
        sz=ndi.sum(m,lab,range(1,n+1)); keep=1+int(np.argmax(sz)); m=m&(lab==keep)
    if k in('core','eye','pupil','stage1_full'): m=ndi.binary_fill_holes(m)
    ys,xs=np.where(m); bx=(xs.min(),ys.min(),xs.max()+1,ys.max()+1)
    rgba=np.zeros(c.shape[:2]+(4,),np.uint8); rgba[...,:3]=c; rgba[...,3]=m*255
    out=Image.fromarray(rgba).crop(bx); out.save(OUT+k+'.png')
    meta[k]={'sheet_bbox':[int(v) for v in (x0-pad+bx[0],y0-pad+bx[1],x0-pad+bx[2],y0-pad+bx[3])],'size':list(out.size)}
    print(k,out.size)
json.dump(meta,open(OUT+'extract.json','w'),indent=1)
