"""Generate PLACEHOLDER sprite packs (native 1x and x2) + manifests + templates.
The placeholders are deliberately ugly: they exist only to validate pivots, layering, bending, variants and scaling.
Run: python3 -I tools/make_placeholders.py
"""
import json, os, math
from PIL import Image
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PAL = {
 'flesh': ['#0e0408','#240a0e','#3e1014','#5a181a','#78261f','#9a3c2c','#c46a48'],
 'bone': ['#150e0c','#2e211b','#50402f','#76634a','#9d8a68','#c2b088','#e6d8b0'],
 'iris': ['#1c0306','#4a0c10','#7c1a18','#a8382a','#c8603a'],
 'glow': ['#5a1408','#b4440c','#f08a20','#ffc050','#fff0a0'],
 'maw': ['#040102','#12030a','#26060e','#46101a','#6e1c24'],
 'fleshDark': ['#0a0306','#1a070b','#2c0b10','#431419','#5a1c1f']}
def rgb(h): return tuple(int(h[i:i+2],16) for i in (1,3,5))+(255,)
def C(ramp,i): return rgb(PAL[ramp][i])

# name: (w,h, pivot, visible, anchors, variants, left)   -- all in NATIVE pixels; x2 pack multiplies by 2
RIGFR = lambda cw,ch,px,py,rx,ry,fx,fy: [round(px+fx*rx,1), round(py-fy*ry,1)]
P = {}
# ---- stage I
P['core_s1']   = dict(w=56,h=52,pivot=[28,26],visible=[48,44],anchors={'eye':[28,26],'leg0_R':RIGFR(0,0,28,26,24,22,.80,.30),'leg1_R':RIGFR(0,0,28,26,24,22,.92,.06),'crown_R':RIGFR(0,0,28,26,24,22,.22,.95),'flank_R':RIGFR(0,0,28,26,24,22,.97,.20)},variants=['core_s1_b'])
P['core_s1_b'] = dict(P['core_s1'], variants=[])
P['eye_socket_s1'] = dict(w=28,h=28,pivot=[14,14],visible=[24,24])
P['eye_ball_s1']   = dict(w=22,h=22,pivot=[11,11],visible=[18,18])
P['eye_iris_s1']   = dict(w=14,h=14,pivot=[7,7],visible=[10,10])
P['eye_pupil_s1']  = dict(w=8,h=8,pivot=[4,4],visible=[6,6])
P['eyelid_upper_s1'] = dict(w=24,h=14,pivot=[12,13],visible=[22,12])
P['eyelid_lower_s1'] = dict(w=24,h=10,pivot=[12,2],visible=[22,8])
P['leg_stub_upper_s1'] = dict(w=18,h=10,pivot=[5,5],visible=[11,6],anchors={'knee':[15,5]})
P['leg_stub_lower_s1'] = dict(w=20,h=10,pivot=[5,5],visible=[13,6],anchors={'tip':[19,5]})
P['hip_mound_s1'] = dict(w=14,h=12,pivot=[7,6],visible=[12,10])
P['nub_s1_a'] = dict(w=22,h=12,pivot=[3,6],visible=[18,10],anchors={'tip':[20,6]},variants=['nub_s1_b'])
P['nub_s1_b'] = dict(P['nub_s1_a'], variants=[])
# ---- shared
P['eye_glint'] = dict(w=4,h=4,pivot=[2,2],visible=[3,3])
# ---- stage II
P['core_s2']   = dict(w=68,h=62,pivot=[34,31],visible=[60,54],anchors={'eye':[34,31],'leg0_R':RIGFR(0,0,34,31,30,27,.80,.30),'leg1_R':RIGFR(0,0,34,31,30,27,.92,.06),'leg2_R':RIGFR(0,0,34,31,30,27,.94,-.06),'crown_R':RIGFR(0,0,34,31,30,27,.22,.95)},variants=['core_s2_b'])
P['core_s2_b'] = dict(P['core_s2'], variants=[])
P['eye_socket_s2'] = dict(w=30,h=30,pivot=[15,15],visible=[26,26])
P['eye_ball_s2']   = dict(w=24,h=24,pivot=[12,12],visible=[20,20])
P['eye_iris_s2']   = dict(w=16,h=16,pivot=[8,8],visible=[12,12])
P['eye_pupil_s2']  = dict(w=8,h=8,pivot=[4,4],visible=[6,6])
P['eyelid_upper_s2'] = dict(w=26,h=14,pivot=[13,13],visible=[24,12])
P['eyelid_lower_s2'] = dict(w=26,h=10,pivot=[13,2],visible=[24,8])
P['hip_mound_s2'] = dict(w=22,h=20,pivot=[11,10],visible=[18,16])
P['leg_upper_flesh_s2'] = dict(w=38,h=16,pivot=[6,8],visible=[30,10],anchors={'knee':[33,8]},variants=['leg_upper_flesh_s2_b'])
P['leg_upper_flesh_s2_b'] = dict(P['leg_upper_flesh_s2'], variants=[])
P['knee_cap_s2'] = dict(w=16,h=16,pivot=[8,8],visible=[12,12])
P['leg_lower_bone_s2'] = dict(w=48,h=16,pivot=[6,8],visible=[40,9],anchors={'tip':[45,8]},variants=['leg_lower_bone_s2_b'],left='leg_lower_bone_s2_L')
P['leg_lower_bone_s2_b'] = dict(P['leg_lower_bone_s2'], variants=[], left=None)
P['leg_lower_bone_s2_L'] = dict(P['leg_lower_bone_s2'], variants=[], left=None)
P['antenna_s2_a'] = dict(w=31,h=12,pivot=[3,6],visible=[27,9],anchors={'tip':[29,6]},variants=['antenna_s2_b'])
P['antenna_s2_b'] = dict(P['antenna_s2_a'], variants=[])

def tint(name):  # placeholder look per variant so that variant selection is visible in tests
    if name.endswith('_b'): return 1
    if name.endswith('_L'): return 2
    return 0

def draw(name, d, k):
    w,h = d['w']*k, d['h']*k; im = Image.new('RGBA',(w,h),(0,0,0,0)); px = im.load(); cx,cy = d['pivot'][0]*k+k/2, d['pivot'][1]*k+k/2
    vw,vh = d['visible'][0]*k, d['visible'][1]*k; v = tint(name)
    def put(x,y,c):
        if 0<=x<w and 0<=y<h: px[x,y]=c
    base = name.split('_')[0]
    if base=='core':
        rx,ry = vw/2, vh/2
        for y in range(h):
            for x in range(w):
                dx,dy = (x+.5-cx)/rx,(y+.5-cy)/ry
                lump = 0
                if v==1: lump = max(0, 1-math.hypot(dx+0.55,dy-0.25)/0.45)*0.35   # asymmetric lump on _b
                r2 = dx*dx+dy*dy - lump*2
                if r2<=1:
                    l = -(dx*.45)-(dy*.6)+ (1-r2)*.5
                    i = max(1,min(6,int(2+l*3.2+ (k-1)*((x*7+y*3)%3==0)*0.6)))      # x2 pack gets extra texture to look different
                    put(x,y,C('flesh',i))
    elif name.startswith('eye_socket'):
        for y in range(h):
            for x in range(w):
                r = math.hypot(x+.5-cx,y+.5-cy)/(vw/2)
                if r<=1: put(x,y,C('fleshDark',1 if r>.8 else 3))
    elif name.startswith('eye_ball'):
        for y in range(h):
            for x in range(w):
                r = math.hypot(x+.5-cx,y+.5-cy)/(vw/2)
                if r<=1: put(x,y,C('bone',5 if (x+y)%2==0 or r<.7 else 4))
    elif name.startswith('eye_iris'):
        for y in range(h):
            for x in range(w):
                r = math.hypot(x+.5-cx,y+.5-cy)/(vw/2)
                if r<=1: put(x,y,C('iris',3 if r<.6 else 2))
    elif name.startswith('eye_pupil'):
        for y in range(h):
            for x in range(w):
                if math.hypot(x+.5-cx,y+.5-cy)<=vw/2: put(x,y,C('maw',0))
    elif name=='eye_glint':
        for y in range(h):
            for x in range(w):
                if x<2*k and y<2*k: put(x,y,C('bone',6))
    elif name.startswith('eyelid_upper'):
        for y in range(h):
            for x in range(w):
                dx,dy = (x+.5-cx)/(vw/2),(y+.5-(cy))/(vh)
                if dy<=0.0 and dx*dx+ (dy*1.0)**2<=1.0 and dy>-1: put(x,y,C('flesh',3 if y<cy-3*k else 4))
    elif name.startswith('eyelid_lower'):
        for y in range(h):
            for x in range(w):
                dx,dy = (x+.5-cx)/(vw/2),(y+.5-cy)/(vh)
                if dy>=0 and dx*dx+dy*dy<=1: put(x,y,C('flesh',3))
    elif name.startswith('hip_mound') or name.startswith('knee_cap'):
        ramp,i0 = ('flesh',4) if name.startswith('hip') else ('bone',3)
        for y in range(h):
            for x in range(w):
                dx,dy = (x+.5-cx)/(vw/2),(y+.5-cy)/(vh/2)
                if dx*dx+dy*dy<=1: put(x,y,C(ramp,i0+(1 if dx+dy<-.3 else 0)))
    else:  # limb strips: leg segments, nubs, antennae. painted straight along +x from the pivot
        tipx = d.get('anchors',{}).get('tip', d.get('anchors',{}).get('knee',[d['w']-3,d['pivot'][1]]))[0]*k+k/2
        x0 = cx - 5*k if not base in ('nub','antenna') else cx-2.5*k
        ramp = 'bone' if name.startswith('leg_lower') or name.startswith('leg_stub_lower') else 'flesh'
        if name.startswith('leg_stub_lower'): ramp='flesh'
        t0 = (d['visible'][1]/2)*k; t1 = t0*0.12 if name.startswith('leg_lower') else (t0*0.2 if base in ('nub','antenna','leg_stub') else t0*0.85)
        if name.startswith('leg_upper') or name.startswith('leg_stub_upper'): t1 = t0*0.85
        for x in range(w):
            f = (x+.5-cx)/max(1,(tipx-cx))
            if x+.5 < x0 or f>1.0: continue
            tt = t0 + (t1-t0)*max(0,min(1,f)); band = (int((x-cx)/(4*k))%2==0)
            for y in range(h):
                dy = (y+.5-cy)
                if abs(dy)<=tt:
                    top = dy < -tt*0.35
                    i = (4 if top else 3) if band else (3 if top else 2)
                    if v==1: i = min(6,i+1)
                    if v==2: ramp2,i = 'iris',(3 if band else 2)
                    put(x,y,C('iris' if v==2 else ramp, i))
    return im

def write_pack(name, k):
    out = f'{ROOT}/assets/sprites/{name}'; os.makedirs(out,exist_ok=True); parts={}
    for n,d in P.items():
        draw(n,d,k).save(f'{out}/{n}.png')
        e = {'file':n+'.png','size':[d['w']*k,d['h']*k],'pivot':[d['pivot'][0]*k+(k-1)//1*0,d['pivot'][1]*k],'visible':[d['visible'][0]*k,d['visible'][1]*k],'overlap_px':0}
        e['pivot']=[d['pivot'][0]*k,d['pivot'][1]*k]
        if 'anchors' in d: e['anchors']={a:[round(p[0]*k),round(p[1]*k)] for a,p in d['anchors'].items()}
        if d.get('variants'): e['variants']=d['variants']
        if d.get('left'): e['left']=d['left']
        parts[n]=e
    pack = {'name':name,'res':k,'art_px_per_unit':1.6*k,'rotation':'vote','palette':'palette.json','placeholder':True,
            '_note':'All coordinates are in THIS pack\'s pixels, origin top-left, y down. pivot/anchors name a pixel; rotation is about that pixel centre.','parts':parts}
    json.dump(pack,open(f'{out}/pack.json','w'),indent=1)
    json.dump({'_note':'Any number of shades per ramp. Ramps named flesh/bone/iris/glow/maw/fleshDark are recoloured by the themes; other ramp names are kept as painted.','ramps':PAL},open(f'{out}/palette.json','w'),indent=1)
write_pack('native',1); write_pack('x2',2)
# ---- templates for the artist (empty-ish, documented)
T = f'{ROOT}/assets/sprites/_templates'
tp = json.load(open(f'{ROOT}/assets/sprites/native/pack.json'))
tp['name']='my_pack'; tp['placeholder']=False
tp['_how']='Copy this folder, replace the PNGs, edit pivot/anchors/visible/overlap_px per part. res=1 for native, 2 for a 2x pack (all numbers then in 2x pixels). art_px_per_unit = 1.6*res.'
json.dump(tp,open(f'{T}/pack.template.json','w'),indent=1)
json.dump({'_note':'Add shades freely: any number per ramp, dark -> light. Pixels must use exactly these colours (or any colour if you accept it will not be recoloured).','ramps':PAL},open(f'{T}/palette.template.json','w'),indent=1)
open(f'{T}/FILENAMES.txt','w').write('\n'.join(f"{n}.png  canvas {d['w']}x{d['h']} (x2 pack: {d['w']*2}x{d['h']*2})  pivot {d['pivot']}  visible {d['visible']}" + (f"  anchors {d.get('anchors')}" if d.get('anchors') else '') for n,d in P.items())+'\n')
print(len(P),'parts x 2 packs')
