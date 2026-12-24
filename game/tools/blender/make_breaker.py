"""THE VEIL - the store's breaker box (Chapters 5 and 9) and the petrol pump's nozzle and holster (car quest). Python bpy, no Meshy.   python3 game/tools/blender/make_breaker.py
Game axes, metres. The box: its back on the wall (+z), its front to the room (-z), the middle of the box at the origin. Moving parts are nodes of their own: Door, Main, Tog_0 .. 11, Lamp_0 .. 11, CableEnd.
The nozzle: the tip of the spout at the origin, the spout along -y, the hose leaves at HoseEnd."""
import math, os, random
import bpy
from PIL import Image, ImageDraw, ImageFont, ImageFilter
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "prototypes", "breaker")
r = random.Random(4)


def font(n):
    return ImageFont.load_default(size=n)


def grime(im, k=26, streaks=60):
    d = im.load(); w, h = im.size
    n = Image.effect_noise((w // 6, h // 6), 60).resize((w, h)).load()
    for y in range(h):
        for x in range(w):
            f = 1 + (n[x, y] - 128) / 128 * k / 100
            d[x, y] = tuple(max(0, min(255, int(c * f))) for c in d[x, y][:3])
    o = Image.new("RGBA", im.size, (0, 0, 0, 0)); q = ImageDraw.Draw(o)
    for _ in range(streaks):
        x, y, l = r.randrange(w), r.randrange(h), r.randrange(6, 46)
        q.line((x, y, x + r.randrange(-2, 3), y + l), fill=(60, 34, 18, r.randrange(20, 80)), width=r.choice((1, 1, 2)))
    im.paste(o.filter(ImageFilter.GaussianBlur(.7)), (0, 0), o)
    return im


def sheet():
    os.makedirs(OUT + "/tex", exist_ok=True)
    s = {}
    im = grime(Image.new("RGB", (128, 160), (112, 120, 116))); s["shell"] = im                    # painted steel
    im = grime(Image.new("RGB", (128, 160), (120, 128, 124)), 22); d = ImageDraw.Draw(im)       # the door's outside
    d.polygon([(64, 26), (30, 84), (98, 84)], fill=(226, 180, 30), outline=(20, 18, 12)); d.polygon([(66, 38), (54, 62), (63, 62), (58, 80), (76, 56), (66, 56), (72, 38)], fill=(20, 18, 12))
    d.rectangle((36, 96, 92, 112), fill=(170, 40, 30)); d.text((64, 104), "400 V", font=font(14), fill=(240, 230, 210), anchor="mm")
    s["door"] = im
    im = Image.new("RGB", (128, 160), (206, 196, 164)); d = ImageDraw.Draw(im)                    # the chart on its inside: numbers and scribbles
    for i in range(12):
        y = 12 + i * 12; d.text((8, y), str(i + 1), font=font(10), fill=(40, 36, 30), anchor="lm"); d.line((22, y + 5, 122, y + 5), fill=(150, 140, 112))
        x = 26
        while x < 60 + r.randrange(50):
            w = r.randrange(6, 16); d.line([(x + k, y + r.randrange(-3, 3)) for k in range(0, w, 2)], fill=(34, 44, 88), width=1); x += w + 5
    s["chart"] = grime(im, 14, 14).transpose(Image.FLIP_LEFT_RIGHT)      # (seen from the inside of the door)
    im = Image.new("RGB", (128, 160), (26, 27, 29)); d = ImageDraw.Draw(im)                       # the panel behind the breakers: their numbers
    for i in range(12):
        c, w = i % 2, i // 2; d.text((14 if c == 0 else 114, 15 + w * 19), str(i + 1), font=font(12), fill=(214, 206, 180), anchor="mm")
    d.rectangle((6, 122, 122, 154), outline=(150, 40, 30), width=2); d.text((22, 146), "0", font=font(12), fill=(214, 206, 180), anchor="mm"); d.text((22, 130), "I", font=font(12), fill=(214, 206, 180), anchor="mm")
    s["panel"] = grime(im, 20, 10)
    for k, v in s.items():
        v.save(f"{OUT}/tex/bx_{k}.png")
    return s


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


MAT = {}


def mat(name, col=None, tex=None, rough=.8, metal=0.0):
    if name in MAT and MAT[name].name in bpy.data.materials:
        return MAT[name]
    m = bpy.data.materials.new(name); m.use_nodes = True; b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Roughness"].default_value = rough; b.inputs["Metallic"].default_value = metal
    if tex:
        t = m.node_tree.nodes.new("ShaderNodeTexImage"); t.image = bpy.data.images.load(f"{OUT}/tex/{tex}.png"); t.interpolation = "Closest"
        m.node_tree.links.new(t.outputs[0], b.inputs["Base Color"])
    else:
        b.inputs["Base Color"].default_value = tuple(((c / 255) ** 2.2) for c in col) + (1,)
    MAT[name] = m
    return m


P = lambda x, y, z: (x, -z, y)


def node(name, at=(0, 0, 0), parent=None):
    o = bpy.data.objects.new(name, None); bpy.context.collection.objects.link(o); o.location = P(*at); o.parent = parent
    return o


def mesh(name, vs, fs, m, parent=None, at=(0, 0, 0), uvs=None, smooth=False):
    me = bpy.data.meshes.new(name); me.from_pydata([P(*v) for v in vs], [], fs)
    me.materials.append(m)
    if uvs:
        l = me.uv_layers.new().data
        for k, uv in enumerate(uvs):
            l[k].uv = uv
    if smooth:
        for p in me.polygons: p.use_smooth = True
    o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o); o.parent = parent; o.location = P(*at)
    return o


def box(name, c, s, m, parent=None, at=(0, 0, 0), bevel=0.0):
    """c the middle, s the size (in the parent's frame, `at` = the origin of the node); every face shows the whole texture"""
    x, y, z = [k / 2 for k in s]; a, b, d = c
    v = [(a + i * x, b + j * y, d + k * z) for i in (-1, 1) for j in (-1, 1) for k in (-1, 1)]
    f = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
    f = [tuple(reversed(q)) for q in f] if False else f
    uv = []
    for q in f:
        for i in q:
            p = v[i]; uv.append(((a + x - p[0]) / (2 * x), (p[1] - b + y) / (2 * y)) if q in (f[4], f[5]) else ((p[2] - d + z) / (2 * z) * .3, (p[1] - b + y) / (2 * y)))
    o = mesh(name, v, f, m, parent, at, uv)
    bpy.context.view_layer.objects.active = o
    import bmesh
    bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if bevel:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=bevel, segments=1, affect="EDGES")
    bm.to_mesh(o.data); bm.free()
    return o


def tube(name, pts, rad, m, parent=None, at=(0, 0, 0), n=8):
    from mathutils import Vector as V
    vs, fs = [], []; pts = [V(p) for p in pts]
    rad = rad if isinstance(rad, (list, tuple)) else [rad] * len(pts)
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        s = d.cross(V((0, 0, 1)) if abs(d.z) < .9 else V((1, 0, 0))).normalized(); u = s.cross(d)
        for k in range(n):
            a = math.tau * k / n; vs.append(tuple(p + (s * math.cos(a) + u * math.sin(a)) * rad[i]))
    for i in range(len(pts) - 1):
        for k in range(n):
            fs.append((i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n, (i + 1) * n + k))
    fs += [tuple(range(n)), tuple((len(pts) - 1) * n + k for k in range(n))]
    o = mesh(name, vs, fs, m, parent, at, None, True)
    import bmesh
    bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(o.data); bm.free()
    return o


def save(name):
    bpy.ops.export_scene.gltf(filepath=f"{OUT}/{name}.glb", export_format="GLB", export_yup=True, export_apply=True)


def breaker():
    reset(); sheet()
    shell, dark = mat("shell", tex="bx_shell", rough=.6, metal=.2), mat("dark", (22, 23, 25), rough=.9)
    W, H, D = .62, .74, .15                                       # the box is as deep as a hand
    box("Back", (0, 0, .055), (W, H, .02), shell)
    for n, c, s in (("Top", (0, H / 2 - .01, 0), (W, .02, D * .8)), ("Bottom", (0, -H / 2 + .01, 0), (W, .02, D * .8)), ("SideL", (W / 2 - .01, 0, 0), (.02, H, D * .8)), ("SideR", (-W / 2 + .01, 0, 0), (.02, H, D * .8))):
        box(n, c, s, shell, bevel=.004)
    box("Panel", (0, 0, .03), (W - .05, H - .05, .02), mat("panel", tex="bx_panel"))
    galv = mat("galv", (128, 132, 134), rough=.45, metal=.5)
    for x in (-.18, .02, .2):                                      # conduits up the wall
        tube("Conduit", [(x, H / 2, 0.01), (x, H / 2 + 1.55, .01)], .017, galv); tube("Nut", [(x, H / 2, .01), (x, H / 2 + .03, .01)], .027, galv, n=6)
    # the breakers: two columns of six
    body, tog, ring = mat("breaker", (38, 39, 42), rough=.6), mat("toggle", (222, 216, 196), rough=.5), mat("ring", (90, 92, 94), rough=.4, metal=.5)
    ph, pw = H - .05, W - .05
    for i in range(12):
        c, w = i % 2, i // 2
        y = ph / 2 - (15 + w * 19) / 160 * ph; x = .13 if c == 0 else -.13
        box(f"Body_{i}", (x, y, -.002), (.17, .07, .045), body, bevel=.005); box(f"Slot_{i}", (x, y, -.026), (.05, .05, .006), dark)
        t = node(f"Tog_{i}", (x, y, -.022)); box(f"T{i}", (0, 0, -.018), (.03, .024, .036), tog, t, bevel=.004)
        lx = x + (.066 if c == 0 else -.066); tube(f"Rim_{i}", [(lx, y, -.02), (lx, y, -.03)], .013, ring, n=10)
        tube(f"Lamp_{i}", [(0, 0, 0), (0, 0, -.008)], [.0095, .007], mat(f"lamp{i}", (60, 60, 58)), None, (lx, y, -.03), 10)
    # the main: a fork of copper blades and a big insulated handle, up = on
    cu, red = mat("copper", (176, 104, 58), rough=.35, metal=.7), mat("handle", (168, 34, 26), rough=.45)
    my = -.27
    box("MainPlate", (0, my, 0), (.3, .13, .04), mat("bakelite", (46, 30, 24), rough=.5), bevel=.006)
    for x in (-.07, 0, .07):
        box("Clip", (x, my + .05, -.03), (.022, .02, .03), cu); box("Foot", (x, my - .05, -.03), (.022, .02, .03), cu)
    m = node("Main", (0, my - .05, -.035))
    for x in (-.07, 0, .07):
        box("Blade", (x, .055, 0), (.01, .11, .02), cu, m)
    box("Yoke", (0, .112, -.004), (.18, .02, .028), mat("yoke", (24, 24, 26)), m, bevel=.003)
    tube("Handle", [(0, .11, -.01), (0, .13, -.04), (0, .14, -.095), (0, .14, -.12)], [.011, .013, .02, .016], red, m, n=10)
    # the terminals at the right-hand foot, and the cable that comes off (Chapter 9)
    for i, x in enumerate((-.19, -.225, -.26)):
        col = ((190, 40, 30), (40, 70, 170), (196, 170, 40))[i]
        box(f"Term_{i}", (x, my + .015, -.006), (.028, .05, .035), mat("breaker", None), bevel=.003); tube(f"Screw_{i}", [(0, 0, .004), (0, 0, -.004)], .009, galv, None, (x, my + .02, -.026), 6)
        if i != 0:
            tube(f"Lead_{i}", [(x, my + .0, -.026), (x, my - .035, -.034), (x + .01, my - .07, -.02)], .0055, mat(f"lead{i}", col))
        else:
            tube("LeadSound", [(x, my + .0, -.026), (x, my - .035, -.034), (x + .01, my - .07, -.02)], .0055, mat(f"lead{i}", col))
    # the door, hinged at the viewer's left (+x)
    dr = node("Door", (W / 2, 0, -.066))
    box("DoorSheet", (-W / 2, 0, 0), (W, H, .012), mat("door", tex="bx_door", rough=.6, metal=.2), dr, bevel=.003)
    box("Chart", (-W / 2, .02, .0075), (.3, .42, .002), mat("chart", tex="bx_chart"), dr)
    box("LatchPlate", (-W + .05, 0, -.01), (.045, .11, .01), galv, dr); la = node("Latch", (-W + .05, 0, -.018), dr); box("LatchBar", (0, 0, -.008), (.022, .085, .014), dark, la, bevel=.003)
    for y in (-.26, .26):
        tube("Hinge", [(0, y - .035, -.004), (0, y + .035, -.004)], .009, galv, dr)
    save("breaker_box")


def nozzle():
    reset()
    st, bl, rd = mat("steel", (150, 154, 158), rough=.35, metal=.6), mat("rubber", (30, 31, 34), rough=.85), mat("grip", (150, 34, 24), rough=.55)
    root = node("Nozzle")
    tube("Spout", [(0, 0, 0), (0, .09, 0), (.012, .15, 0), (.04, .2, 0)], [.010, .011, .012, .013], st, root, n=10)
    tube("Collar", [(.036, .195, 0), (.05, .215, 0)], [.02, .022], st, root, n=10)
    tube("Body", [(.05, .213, 0), (.085, .25, 0), (.15, .28, 0), (.2, .285, 0)], [.022, .03, .024, .02], rd, root, n=8)
    tube("Guard", [(.075, .215, 0), (.1, .185, 0), (.16, .205, 0), (.2, .262, 0)], .006, bl, root, n=6)
    tube("Trigger", [(.09, .235, 0), (.115, .215, 0), (.16, .235, 0)], .006, st, root, n=6)
    tube("Swivel", [(.198, .285, 0), (.24, .287, 0)], [.018, .015], st, root, n=8)
    node("HoseEnd", (.24, .287, 0), root)
    save("gas_nozzle")
    reset()
    # the holster on the pump's side: its back at z = 0 (against the pump), the nozzle hangs in it (Hang: where the nozzle's origin goes)
    st, bl = mat("steel2", (120, 124, 126), rough=.4, metal=.6), mat("rubber2", (34, 35, 38), rough=.85)
    box("Plate", (0, 0, -.006), (.16, .3, .012), st, bevel=.003)
    for x in (-.045, .045):
        box("Cheek", (x, -.02, -.06), (.012, .2, .1), bl, bevel=.003)
    box("Front", (0, -.05, -.11), (.1, .14, .012), bl, bevel=.003); box("Foot", (0, -.125, -.06), (.1, .012, .1), bl)
    node("Hang", (0, -.1, -.06)); node("HoseFrom", (0, -.34, -.03))
    tube("HoseUnion", [(0, -.34, 0), (0, -.34, -.03)], .022, st, n=8)
    save("pump_holster")


breaker(); nozzle()
