"""THE VEIL - what is under the hoods and under the steering wheel (make_bay_art.py first).   python3 game/tools/blender/make_engine_bays.py
Output: game/props/car_parts/car_insides.glb: Bay_Van, Bay_Pickup, Bay_Sedan, UnderDash, in the vehicle's OWN coordinates (its body's origin; the front of a car is -z, so who looks in stands at -z and has +x on the left).
Placed by game/world/car_insides.gd, which cuts the bare box over the axle out of the body first. What the player works on (battery, fuse box, relay box) is not in here: it gets a tray, a bracket and cables."""
import json, math, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mesh_kit as K
from make_street_shops import At
from mathutils import Vector as V

OUT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "props", "car_parts"))
DATA = json.load(open(os.path.join(OUT, "tex", "bay.json")))
T = math.tau
UP, IN = (0, 1, 0), (0, 0, 1)                       # a picture lying on top, read by who stands at the front


def label(m, x, y, z, w, d, pan): m.plate((x, y, z), w, d, pan, UP, up=IN)


def _at(m, x, y, z, f, **k):
    with At(m, x, y, z, **k): f()


def hose(m, pts, r, pan="rubber", seg=7):
    """a hose through the points, rounded off"""
    P = [V(p) for p in pts]; q = [P[0]]
    for i in range(1, len(P) - 1):
        a, b, c = P[i - 1], P[i], P[i + 1]; k = .42
        for t in (0, .33, .67, 1): s = b.lerp(a, k); e = b.lerp(c, k); q.append(s.lerp(b, t).lerp(b.lerp(e, t), t))
    q.append(P[-1]); m.tube(q, r, pan, seg)
    for p, n in ((P[0], q[1]), (P[-1], q[-2])): d = (n - p).normalized() * .018; m.tube([p + d, p + d * 1.8], r * 1.14, "steel", seg)          # its clips


def tub(m, w, z0, z1, floor, top, slam_y, shelf, side, plain=False):
    """the bay's own walls: floor, inner fenders with their tops, firewall and its padding, the panel the hood shuts on"""
    m.box((0, floor + .008, (z0 + z1) / 2), (2 * w, .012, z1 - z0), "liner", skip="-y")
    for s in (-1, 1):
        m.face([(s * (w - .006), floor, z0), (s * (w - .006), floor, z1), (s * (w - .006), top, z1), (s * (w - .006), top, z0)], "pan", [(0, 1), (1, 1), (1, 0), (0, 0)], (-s, 0, 0))
        m.face([(s * (w - .006), top + .004, z0), (s * side, top + .004, z0), (s * side, top + .004, z1), (s * (w - .006), top + .004, z1)], "pan", [(0, 0), (.4, 0), (.4, 1), (0, 1)], UP)
        for z in (z0 + .1, (z0 + z1) / 2, z1 - .1): _at(m, s * (side - .05), top + .004, z, lambda: m.lathe([(0, .011, "bolt"), (.008, .011, "bolt"), (.011, .007, "bolt")], 6, cap1="bolt"))
    m.face([(-w, floor, z1 - .006), (w, floor, z1 - .006), (w, top + .03, z1 - .006), (-w, top + .03, z1 - .006)], "pan", [(1, 1), (0, 1), (0, 0), (1, 0)], (0, 0, -1))
    if not plain: m.box((0, (floor + top) / 2 + .05, z1 - .02), (w * 1.5, (top - floor) * .62, .022), "pad", {"-z": "pad"})
    m.box((0, slam_y, z0 - shelf / 2 + .03), (2 * w + .1, .03, shelf + .06), "liner", {"+y": "liner"})                                                    # the slam panel
    m.box((0, slam_y - .05, z0 + .058), (2 * w, .08, .01), "plastic")
    for x in (-w * .85, -w * .45, w * .45, w * .85): _at(m, x, slam_y + .015, z0 - shelf * .3, lambda: m.lathe([(0, .012, "bolt"), (.008, .012, "bolt"), (.011, .007, "bolt")], 6, cap1="bolt"))
    m.box((0, slam_y + .022, z0 - shelf * .4), (.09, .014, .05), "steel"); m.box((0, slam_y + .03, z0 - shelf * .4), (.018, .012, .035), "void"); m.tube([(-.02, slam_y + .035, z0 - shelf * .4 - .015), (-.02, slam_y + .05, z0 - shelf * .4), (.02, slam_y + .05, z0 - shelf * .4)], .004, "steel", 4)       # the latch
    label(m, w * .3, slam_y + .0165, z0 - shelf * .3, .13, .054, "warn"); label(m, -w * .62, slam_y + .0165, z0 - shelf * .3, .1, .05, "warn2")


def radiator(m, w, z, y0, y1):
    m.box((0, (y0 + y1) / 2, z), (w, y1 - y0, .035), "black", {"+z": "fins", "-z": "fins"}); m.box((0, y1, z), (w + .02, .03, .05), "plastic", bevel=.008)
    _at(m, w * .3, y1 + .012, z, lambda: m.lathe([(0, .02, "black"), (.012, .024, "black"), (.022, .024, "black"), (.026, .012, "black")], 8, cap1="yellow"))


def fan(m, x, y, z, r):
    m.box((x, y, z - .012), (r * 2.15, r * 2.05, .012), "black", {"+z": "black"}); m.plate((x, y, z), r * 2, r * 2, "fan")


def tank(m, x, y, z, w, h, d, cap="black", pan="tank"):
    """a translucent bottle with its marks and a cap"""
    m.box((x, y + h / 2, z), (w, h, d), "tank", {"+x": pan, "-x": pan, "+z": pan, "-z": pan, "+y": "sw_tank"}, bevel=min(w, d) * .18)
    _at(m, x, y + h, z, lambda: m.lathe([(-.004, .024, "tank"), (.012, .024, "tank"), (.013, .031, cap), (.034, .031, cap), (.04, .02, cap)], 10, cap1=cap))


def pulley(m, x, y, z, r, d=.026):
    """its face to the front"""
    with At(m, x, y, z, rx=-math.pi / 2): m.lathe([(0, r, "alud"), (d * .3, r, "rubber"), (d * .7, r, "alud"), (d, r * .96, "alu"), (d * .8, r * .55, "alud"), (d, r * .3, "bolt")], 12, cap1="bolt")


def belt(m, wheels, z):
    P = [V((x + math.cos(a) * r, y + math.sin(a) * r, z)) for x, y, r, a in wheels]
    m.tube(P + [P[0]], .007, "rubber", 4)


def alternator(m, x, y, z):
    with At(m, x, y, z, rx=math.pi / 2):
        m.lathe([(-.07, .02, "iron"), (-.06, .058, "alud"), (-.03, .064, "alu"), (-.02, .056, "copper"), (.02, .056, "copper"), (.03, .064, "alu"), (.05, .058, "alud"), (.06, .02, "iron")], 10, cap0="iron", cap1="iron")
    pulley(m, x, y, z - .06, .03)


def booster(m, x, y, z1):
    """the brake servo on the firewall, its cylinder and the little bottle with the yellow cap"""
    with At(m, x, y, z1, rx=-math.pi / 2): m.lathe([(0, .09, "black"), (.02, .1, "black"), (.05, .1, "plastic"), (.075, .07, "black"), (.085, .03, "steel")], 14, cap1="steel")
    m.box((x, y, z1 - .13), (.04, .045, .1), "alu"); m.box((x, y + .05, z1 - .135), (.07, .06, .085), "brake", bevel=.01); _at(m, x, y + .08, z1 - .135, lambda: m.lathe([(0, .024, "yellow"), (.018, .024, "yellow"), (.022, .015, "yellow")], 8, cap1="yellow"))
    for i in (0, 1): m.tube([(x + .02, y - .01, z1 - .11 - i * .04), (x + .07 + i * .02, y - .03, z1 - .12 - i * .04), (x + .1 + i * .02, y - .09, z1 - .1 - i * .05)], .004, "steel", 4)


def airbox(m, x, y, z, w, h, d, to, r=.036):
    """the filter's box with its clips, the ribbed hose to the engine"""
    m.box((x, y + h * .3, z), (w, h * .6, d), "plastic", bevel=.012); m.box((x, y + h * .62, z), (w + .014, .014, d + .014), "black"); m.box((x, y + h * .82, z), (w * .96, h * .36, d * .96), "plastic2", bevel=.02)
    for i in (-1, 1): m.box((x + i * w * .3, y + h * .64, z - d / 2 - .008), (.022, .05, .008), "steel")
    label(m, x, y + h + .002, z, w * .55, w * .23, "warn")
    a = V((x - w / 2 if to[0] < x else x + w / 2, y + h * .75, z)); b = V(to); n = 9
    P = [a.lerp(b, i / n) + V((0, math.sin(i / n * math.pi) * .02, 0)) for i in range(n + 1)]
    for i in range(n): m.tube([P[i], P[i].lerp(P[i + 1], .55)], r, "plastic", 9); m.tube([P[i].lerp(P[i + 1], .5), P[i + 1]], r * .86, "rubber", 9)


def loom(m, pts, seed=0):
    """a taped bundle, here and there a wire of its own"""
    hose(m, pts, .011, "black", 5); R = random.Random(seed); P = [V(p) for p in pts]
    for c in ("red", "yellow", "green", "blue"):
        o = V((R.uniform(-.02, .02), R.uniform(.004, .016), R.uniform(-.02, .02))); m.tube([p + o * (1 + i % 2) for i, p in enumerate(P)], .0032, c, 3)


def cables(m, bx, by, bz, eng, side):
    """the battery's own two cables: they lie ready beside its tray"""
    hose(m, [(bx - .05 * side, by, bz - .16), (bx - .13 * side, by - .02, bz - .1), eng], .009, "red", 6); hose(m, [(bx + .05 * side, by, bz - .16), (bx + .1 * side, by - .06, bz - .2), (bx + .1 * side, by - .16, bz - .1)], .009, "rubber", 6)


def cover_engine(m, x, z, w, d, y0, y1, pan="cover"):
    """a transverse engine: block, head, four intake runners down its front, the plastic cover with the oil cap"""
    m.box((x, (y0 + y1 - .06) / 2, z), (w * .96, y1 - .06 - y0, d * .82), "iron", {"-z": "liner"}); m.box((x, y1 - .055, z), (w, .05, d * .9), "alud", bevel=.01)
    m.box((x, y1 - .015, z + .01), (w * 1.02, .05, d * .94), "plastic", {"+y": "cover", "bevel": "sw_plastic2"}, bevel=.022)
    m.face([(x - w * .49, y1 + .0115, z - d * .44), (x + w * .49, y1 + .0115, z - d * .44), (x + w * .49, y1 + .0115, z + d * .46), (x - w * .49, y1 + .0115, z + d * .46)], pan, [(1, 1), (0, 1), (0, 0), (1, 0)], UP)
    _at(m, x + w * .33, y1 + .01, z + d * .27, lambda: (m.lathe([(0, .034, "black"), (.012, .036, "black"), (.02, .03, "black")], 10, cap1="black"), m.box((0, .026, 0), (.05, .014, .014), "plastic2")))
    for i in range(4):
        X = x - w * .36 + i * w * .24; hose(m, [(X, y1 - .05, z - d * .3), (X, y1 - .03, z - d * .62), (X, y0 + (y1 - y0) * .35, z - d * .66), (X, y0 + (y1 - y0) * .2, z - d * .4)], w * .055, "plastic", 7)
    hose(m, [(x - w * .4, y1 - .03, z - d * .72), (x + w * .4, y1 - .03, z - d * .72)], .03, "alu", 8)
    m.tube([(x - w * .52, y1 - .07, z - d * .3), (x - w * .53, y1 + .005, z - d * .36)], .005, "steel", 4); m.tube([(x - w * .53 + math.cos(a * T / 8) * .014, y1 + .02 + math.sin(a * T / 8) * .014, z - d * .36) for a in range(9)], .004, "yellow", 4)     # the dipstick


def tower(m, x, y, z):
    _at(m, x, y, z, lambda: (m.lathe([(0, .1, "liner"), (.02, .092, "steel"), (.03, .05, "steel"), (.04, .045, "rubber"), (.052, .02, "bolt")], 12, cap1="bolt"), [_at(m, math.cos(a) * .07, .022, math.sin(a) * .07, lambda: m.lathe([(0, .009, "bolt"), (.012, .008, "bolt")], 5, cap1="bolt")) for a in (.4, 2.5, 4.6)]))


def tray(m, x, y, z, w=.24, d=.32):
    m.box((x, y - .012, z), (w, .02, d), "iron", {"+y": "liner"})
    for a in ((x - w / 2, z, .012, d), (x + w / 2, z, .012, d), (x, z - d / 2, w, .012), (x, z + d / 2, w, .012)): m.box((a[0], y + .014, a[1]), (a[2], .045, a[3]), "rust")
    m.tube([(x - w / 2 - .012, y, z + d * .2), (x - w / 2 - .012, y + .14, z + d * .2)], .005, "rust", 4)


# ====================================================================== the van: a shallow bay under a short hood (battery on +x, at z -2.1)
def van(m):
    w, z0, z1, f, t = .672, -2.31, -1.905, .66, 1.005
    tub(m, w, z0, z1, f, t, 1.012, .1, .93, True)
    m.box((0, 1.03, z1 + .015), (1.7, .1, .03), "plastic", {"-z": "liner"}); m.box((.42, 1.03, z1 - .004), (.42, .06, .012), "ribs", {"-z": "ribs"}); m.box((-.42, 1.03, z1 - .004), (.42, .06, .012), "ribs", {"-z": "ribs"})      # the scuttle and its grilles
    radiator(m, .9, z0 + .035, f + .02, .93)
    cover_engine(m, -.06, -2.06, .5, .27, f, .985)
    tray(m, .36, .735, -2.1); m.box((.36, .69, -2.1), (.18, .08, .24), "iron")
    tank(m, -.45, .8, -2.02, .15, .15, .17, "black"); hose(m, [(-.45, .82, -2.1), (-.44, .78, -2.2), (-.3, .8, -2.24)], .016)
    m.box((-.6, .86, -2.0), (.08, .1, .1), "brake", bevel=.012); _at(m, -.6, .91, -2.0, lambda: m.lathe([(0, .026, "yellow"), (.02, .026, "yellow"), (.024, .016, "yellow")], 8, cap1="yellow"))
    m.tube([(.585, .75, -2.2), (.585, .94, -2.21)], .02, "tank", 7); _at(m, .585, .94, -2.21, lambda: m.lathe([(0, .03, "blue"), (.02, .03, "blue"), (.028, .018, "blue")], 9, cap1="blue"))
    hose(m, [(.2, .96, -2.0), (.24, 1.0, -1.95), (.52, .99, -1.96), (.6, .9, -1.98)], .036, "plastic", 9)
    alternator(m, -.36, .78, -2.2); hose(m, [(.12, .9, -2.24), (.2, .93, -2.19), (.22, .82, -2.2)], .02)
    loom(m, [(-.62, .98, -1.94), (-.2, 1.0, -1.935), (.1, 1.0, -1.935), (.62, .98, -1.94)], 1); loom(m, [(.62, .97, -2.27), (.3, .99, -2.275), (-.25, .985, -2.275), (-.62, .97, -2.27)], 2)


# ====================================================================== the pickup: an old straight V-engine, its round air filter, fan and belts at the front (relay box on -x, at z -1.75)
def pickup(m):
    w, z0, z1, f, t = .601, -2.44, -1.1, .62, 1.035
    tub(m, w, z0, z1, f, t, 1.045, .1, .88)
    radiator(m, .86, z0 + .05, f + .03, .99); fan(m, 0, .8, z0 + .1, .17)
    m.box((0, .74, -1.7), (.34, .22, .86), "iron"); m.box((0, .86, -1.72), (.2, .07, .7), "alud", {"+y": "liner"})
    for s in (-1, 1):                                                                            # the two heads, leaning out, with their covers
        with At(m, s * .185, .845, -1.7, rz=-s * .62):
            m.box((0, 0, 0), (.15, .09, .72), "iron"); m.box((0, .062, 0), (.115, .05, .68), "rust", {"+y": "rust"}, bevel=.02)
            for i in range(4): m.face([(-.05, .0885, -.33 + i * .165), (.05, .0885, -.33 + i * .165), (.05, .0885, -.18 + i * .165), (-.05, .0885, -.18 + i * .165)], "rocker", [(0, 1), (0, 0), (.24, 0), (.24, 1)], UP)
        for i in range(4):
            z = -2.0 + i * .2; hose(m, [(s * .27, .8, z), (s * .36, .82, z), (s * .36, .7, z + .03)], .022, "rust", 6); hose(m, [(s * .31, .86, z + .06), (s * .3, .96, z + .06), (s * .1, .97, -1.32)], .0075, "rubber", 5)
    _at(m, 0, .9, -1.32, lambda: m.lathe([(0, .055, "black"), (.05, .06, "black"), (.07, .045, "orange"), (.1, .04, "orange")], 10, cap1="orange"))                     # the distributor
    _at(m, 0, .9, -1.72, lambda: m.lathe([(0, .07, "alud"), (.05, .07, "alud"), (.052, .185, "black"), (.115, .19, "black"), (.125, .15, "black"), (.128, .02, "bolt"), (.14, .016, "bolt")], 20, cap1="bolt"))   # the filter's pot
    m.box((.16, .985, -1.94), (.09, .06, .2), "black", bevel=.012); m.plate((0, 1.0295, -1.62), .13, .05, "warn", UP, up=IN)
    pulley(m, 0, .72, -2.16, .07); pulley(m, .0, .88, -2.15, .055); alternator(m, .24, .88, -2.07); pulley(m, -.22, .84, -2.13, .045)
    belt(m, [(0, .72, .07, -1.6), (.24, .88, .03, -.4), (.24, .88, .03, 1.3), (0, .88, .055, 1.57), (-.22, .84, .045, 2.2), (-.22, .84, .045, 3.9)], -2.17)
    hose(m, [(.16, .97, -2.38), (.15, .99, -2.2), (.04, .96, -2.05)], .027); hose(m, [(-.3, .7, -2.38), (-.3, .7, -2.2), (-.12, .72, -2.12)], .027)
    booster(m, -.38, .9, z1 - .02); tank(m, .47, .78, -2.24, .13, .18, .2, "black"); hose(m, [(.45, .95, -2.32), (.38, 1.0, -2.36), (.27, 1.0, -2.39)], .009)
    tray(m, .43, .8, -1.85); m.box((.43, .75, -1.85), (.18, .1, .24), "iron"); cables(m, .43, .84, -1.85, (.3, .75, -1.6), 1)       # (its battery is gone: somebody was here before)
    m.box((-.45, .86, -1.75), (.26, .02, .2), "iron"); m.box((-.55, .74, -1.75), (.03, .24, .16), "iron")                           # the bracket under the relay box
    loom(m, [(-.45, .87, -1.62), (-.47, .9, -1.4), (-.3, 1.0, -1.16), (.3, 1.0, -1.15), (.5, .96, -1.3)], 3); loom(m, [(-.5, .87, -1.88), (-.53, .9, -2.1), (-.5, .98, -2.34)], 4)
    m.box((.35, .93, -1.19), (.2, .13, .11), "plastic", bevel=.015); hose(m, [(.3, .92, -1.25), (.2, .95, -1.34), (.14, .9, -1.4)], .018); hose(m, [(.4, .92, -1.25), (.36, .96, -1.4), (.2, .9, -1.46)], .018)


# ====================================================================== the sedan: battery +x (0.42, -1.85), fuse box (-0.42, -1.72), relay box (-0.42, -1.36)
def sedan(m):
    w, z0, z1, f, t = .576, -2.18, -.86, .48, .716
    tub(m, w, z0, z1, f, t, .722, .09, .8)
    radiator(m, .8, z0 + .05, f + .02, .69); fan(m, .12, .585, z0 + .085, .1); fan(m, -.14, .585, z0 + .085, .1)
    cover_engine(m, -.03, -1.42, .46, .46, f, .775)
    alternator(m, .17, .585, -1.88); hose(m, [(-.16, .69, -2.12), (-.2, .71, -1.98), (-.21, .68, -1.8)], .022)
    tray(m, .42, .497, -1.85);
    airbox(m, .41, .53, -1.42, .26, .2, .3, (.19, .7, -1.3))
    tank(m, .43, .6, -1.08, .16, .13, .16, "black"); hose(m, [(.38, .62, -1.13), (.26, .66, -1.14), (.18, .66, -1.24)], .013)
    for z, d in ((-1.72, .26), (-1.36, .2)): m.box((-.42, .592, z), (.27, .016, d), "iron"); m.box((-.42, .54, z), (.2, .1, d * .8), "iron", {"-z": "liner"})
    booster(m, -.38, .69, z1 - .02)
    m.tube([(-.46, .52, -2.0), (-.46, .69, -2.02)], .018, "tank", 7); _at(m, -.46, .69, -2.02, lambda: m.lathe([(0, .03, "blue"), (.018, .03, "blue"), (.025, .018, "blue")], 9, cap1="blue"))
    for s in (-1, 1): tower(m, s * .69, .72, -1.2)
    loom(m, [(-.42, .61, -1.57), (-.29, .66, -1.52), (-.29, .72, -1.1), (.0, .75, -.9), (.45, .73, -.9)], 5); loom(m, [(-.5, .6, -1.86), (-.5, .64, -1.95), (-.28, .68, -2.09), (.45, .68, -2.09)], 6)
    hose(m, [(-.16, .7, -1.17), (-.14, .74, -1.0), (-.1, .7, -.89)], .015); hose(m, [(.05, .7, -1.17), (.07, .74, -1.0), (.04, .68, -.89)], .015)


# ====================================================================== under the sedan's steering wheel: the knee panel with its opening for the fuse box, column, pedals, wires, carpet
FUSE = (-.6, .505)                                   # the middle of the opening (x, y on the panel)
def under_dash(m):
    y0, y1, z0, z1 = .425, .6, -.448, -.392              # the panel leans in a little at the bottom
    Z = lambda y: z0 + (z1 - z0) * (y - y0) / (y1 - y0)
    xs, ys = (-.785, FUSE[0] - .105, FUSE[0] + .105, -.02), (y0, FUSE[1] - .072, FUSE[1] + .072, y1)
    n = (0, -.3, 1)
    for i in range(3):
        for j in range(3):
            if (i, j) == (1, 1): continue
            a, b, c, d = xs[i], xs[i + 1], ys[j], ys[j + 1]; U = lambda x, y: ((x - xs[0]) / .77, 1 - (y - y0) / (y1 - y0))
            m.face([(a, c, Z(c)), (b, c, Z(c)), (b, d, Z(d)), (a, d, Z(d))], "grain", [U(a, c), U(b, c), U(b, d), U(a, d)], n)
    a, b, c, d = xs[1], xs[2], ys[1], ys[2]                                                  # the opening's own depth
    for q, k in (([(a, c), (b, c)], (0, 1, 0)), ([(a, d), (b, d)], (0, -1, 0)), ([(a, c), (a, d)], (1, 0, 0)), ([(b, c), (b, d)], (-1, 0, 0))):
        (x0, w0), (x1, w1) = q; m.face([(x0, w0, Z(w0)), (x1, w1, Z(w1)), (x1, w1, Z(w1) - .07), (x0, w0, Z(w0) - .07)], "black", None, k)
    m.face([(a, c, Z(c) - .068), (b, c, Z(c) - .068), (b, d, Z(d) - .068), (a, d, Z(d) - .068)], "void", None, (0, 0, 1))
    m.box((-.4, y1 + .006, z1 + .008), (.78, .022, .034), "plastic2", bevel=.008); m.box((-.4, y0 - .004, z0 - .012), (.77, .014, .04), "plastic")           # its lips
    m.plate((-.45, .545, Z(.545) + .003), .07, .05, "fusemap", (0, -.5, 1)); m.plate((-.74, .56, Z(.56) + .004), .045, .045, "knob", (0, -.5, 1)); m.plate((-.2, .555, Z(.555) + .004), .075, .042, "switch", (0, -.5, 1))
    m.box((-.74, .47, Z(.47) + .012), (.07, .02, .03), "plastic2", bevel=.005)                                                                    # the hood's handle
    for x in (-.77, -.05):
        for y in (.44, .585): m.ball((x, y, Z(y) + .002), .006, "bolt", 5, 3)
    m.tube([(-.37, .43, -.655), (-.37, .36, -.77)], .016, "steel", 6)      # the column's shaft (only below the panel)
    for x, wd, ht, yy in ((-.52, .06, .055, .395), (-.35, .085, .055, .395), (-.18, .045, .1, .37)):                                              # clutch, brake, gas
        m.tube([(x, .47, -.7), (x, .44, -.63), (x, yy + .01, -.585)], .009, "steel", 5)
        with At(m, x, yy, -.58, rx=-.5): m.box((0, 0, 0), (wd, ht, .012), "rubber", {"+z": "pedal"})
    m.box((-.41, .306, -.5), (.76, .008, .5), "carpet", {"+y": "carpetp"}); m.face([(-.79, .3, -.752), (-.02, .3, -.752), (-.02, .58, -.752), (-.79, .58, -.752)], "pad", [(0, 1), (1, 1), (1, 0), (0, 0)], (0, 0, 1))
    m.face([(-.79, .3, -.34), (-.79, .3, -.75), (-.79, .58, -.75), (-.79, .58, -.34)], "carpetp", [(0, 1), (1, 1), (1, 0), (0, 0)], (1, 0, 0)); m.face([(-.79, .3, -.34), (-.79, .3, -.75), (-.79, .58, -.75), (-.79, .58, -.34)], "sw_black", None, (-1, 0, 0))
    m.tube([(-.8, .32, -.2), (-.8, .5, -.33), (-.8, .62, -.385)], .011, "rubber", 5)                                                                  # the door's rubber
    R = random.Random(4)                                                                         # the loom that has come down: wires, a plug, a relay on its lead
    for i, c in enumerate(("red", "green", "yellow", "blue", "green", "white", "black", "orange")):
        x = -.49 + i * .011; e = (-.44 + R.uniform(-.05, .06), .385 + R.uniform(-.03, .03), -.47 + R.uniform(-.03, .04))
        hose(m, [(x, y0 - .002, -.54), (x + R.uniform(-.02, .02), .395, -.5), e], .0036, c, 4) if i < 6 else m.tube([(x, y0, -.55), (x + .05, .4, -.6), (x + .12, .425, -.62)], .0036, c, 4)
    with At(m, -.435, .372, -.45, .5, .3): m.box((0, 0, 0), (.05, .034, .03), "black", bevel=.004); m.box((0, 0, .017), (.036, .02, .006), "white")
    with At(m, -.285, .385, -.485, -.4, .5): m.box((0, 0, 0), (.036, .044, .036), "black", {"+z": "warn"})
    m.tube([(-.285, .4, -.5), (-.28, .425, -.53)], .005, "yellow", 4)


def dash_lid(m):
    """what shuts the opening in the knee panel where there is no fuse box behind it to be worked on (the player's own car)"""
    for y, q in ((FUSE[1], 0),):
        with At(m, FUSE[0], y, -.392 - .056 * (.6 - y) / .175 + .006, rx=-.31): m.box((0, 0, 0), (.215, .15, .012), "plastic2", {"+z": "grain"}, bevel=.006); m.box((0, -.055, .009), (.06, .014, .008), "black"); m.plate((.05, .03, .0075), .05, .034, "fusemap")


def battery(m):
    """the battery's body, in CarBattery.tscn's own place (its posts at x -/+.095, z .05; +z is its front)"""
    m.box((0, .085, 0), (.26, .17, .17), "black", {"+z": "batfront", "-z": "batfront", "+x": "batside", "-x": "batside"}, bevel=.006); m.box((0, .178, 0), (.266, .018, .176), "plastic")
    m.face([(-.133, .1885, -.088), (.133, .1885, -.088), (.133, .1885, .088), (-.133, .1885, .088)], "battop", [(0, 0), (1, 0), (1, 1), (0, 1)], UP)
    for s in (-1, 1): m.tube([(s * .115, .19, -.03), (s * .115, .2, -.03)], .008, "black", 5)
    m.tube([(-.115, .2, -.03), (-.06, .206, -.03), (.06, .206, -.03), (.115, .2, -.03)], .007, "rubber", 5)


def clamp(m):
    """round its post: a collar, its two ears with the bolt, the shoe the cable goes into (+z)"""
    m.lathe([(-.016, .021, "steel"), (.012, .021, "bolt"), (.013, .013, "steel")], 10); m.box((0, -.002, .032), (.026, .02, .034), "steel", bevel=.003); m.box((-.022, -.002, -.004), (.012, .022, .026), "steel"); m.tube([(-.034, -.002, -.004), (.03, -.002, -.004)], .0045, "bolt", 6)


def cable(pan):
    def f(m):
        P = [(0, -.012, -.09), (0, -.004, -.04), (.004, -.012, .02), (.01, -.07, .06), (.004, -.15, .072), (-.02, -.2, .05)]
        hose(m, P, .0095, pan, 7); m.tube([(0, -.012, -.092), (0, -.008, -.066)], .013, "black", 7)
    return f


ALL = {"BatteryBody": battery, "BatteryClamp": clamp, "CableRed": cable("red"), "CableBlack": cable("rubber"), "DashLid": dash_lid, "Bay_Van": van, "Bay_Pickup": pickup, "Bay_Sedan": sedan, "UnderDash": under_dash}
if __name__ == "__main__":
    K.clear()
    for n, f in ALL.items():
        m = K.Mesh(DATA["size"], DATA["panels"]); f(m); ob = m.build(n)
        bb = [V(c) for c in ob.bound_box]; lo, hi = [min(c[i] for c in bb) for i in range(3)], [max(c[i] for c in bb) for i in range(3)]
        print("%-12s %6d triangles   x %.2f..%.2f  y %.2f..%.2f  z %.2f..%.2f" % (n, K.tris(ob), lo[0], hi[0], lo[2], hi[2], -hi[1], -lo[1]))
    K.export(os.path.join(OUT, "car_insides.glb"))
