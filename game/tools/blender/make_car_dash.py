"""THE VEIL - the dashboard of the player's sedan.   python3 game/tools/blender/make_car_dash.py   (then --import)
Output: game/props/car_parts/car_dash.glb: Dash (in the car's own coordinates, front = -z; it takes the place of the plain box cut out of the body), RadioKnob, RadioButton, GearLever (each at its own middle, facing +z).
The faces of the instruments and of the radio are not in here: they are drawn live by game/vehicles/car_dash.gd on two sheets laid where CLUSTER / RADIO say; the same numbers stand there.
Uses the texture sheet of the engine bays (make_bay_art.py)."""
import json, math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mesh_kit as K
from make_street_shops import At
from make_engine_bays import OUT, DATA
from mathutils import Vector as V

W = .795                                             # half the dash's width
DX = -.37                                            # the driver
CLUSTER = dict(c=(DX, .9275, -.410), w=.40, h=.118, tilt=.13)
RADIO = dict(c=(0, .782, -.3695), w=.128, h=.046)
PROFILE = [(.592, -.43), (.60, -.405), (.70, -.386), (.80, -.390), (.852, -.402), (.884, -.424), (.903, -.462), (.910, -.53), (.905, -.62), (.888, -.70), (.872, -.742)]      # (y, z) from under the front edge over the top to the glass


def dash(m):
    n = 8
    for i in range(n):
        a, b = -W + 2 * W * i / n, -W + 2 * W * (i + 1) / n
        L = [0.0]
        for p, q in zip(PROFILE, PROFILE[1:]): L.append(L[-1] + math.dist(p, q))
        for k in range(len(PROFILE) - 1):
            (y0, z0), (y1, z1) = PROFILE[k], PROFILE[k + 1]
            u0, u1 = (i % 2) * .5, (i % 2) * .5 + .5
            m.face([(a, y0, z0), (b, y0, z0), (b, y1, z1), (a, y1, z1)], "grain", [(u0, 1 - L[k] / L[-1]), (u1, 1 - L[k] / L[-1]), (u1, 1 - L[k + 1] / L[-1]), (u0, 1 - L[k + 1] / L[-1])], (0, z0 - z1 if z0 != z1 else .001, y1 - y0))
    for s in (-1, 1): m.face([(s * W, y, z) for y, z in PROFILE], "plastic", None, (s, 0, 0))
    m.face([(-W, .592, -.43), (W, .592, -.43), (W, .60, -.742), (-W, .60, -.742)], "plastic", None, (0, -1, 0))
    m.tube([(-W + .01, .846, -.3985), (-.62, .846, -.3985)], .004, "alud", 5); m.tube([(.13, .846, -.3985), (W - .01, .846, -.3985)], .004, "alud", 5)       # a bright line along the edge
    m.box((0, .892, -.715), (1.2, .012, .016), "black", {"+y": "ribs"})                                                                             # the slot the windscreen is blown clear from
    binnacle(m); stack(m); vents(m); glovebox(m); column(m)


def binnacle(m):
    """the hood over the instruments: a shell squared off like a bread tin, a lip in front, the well behind it"""
    rx, ry, y0, seg = .222, .139, .864, 18
    pt = lambda t, g=0.0: (DX + (rx + g) * math.copysign(abs(math.cos(t)) ** .42, math.cos(t)), y0 + (ry + g) * max(math.sin(t), 0) ** .42)
    ts = [math.pi * i / seg for i in range(seg + 1)]
    for t, u in zip(ts, ts[1:]):
        (ax, ay), (bx, by) = pt(t), pt(u); (cx, cy), (dx, dy) = pt(t, .011), pt(u, .011); mid = V(((ax + bx) / 2 - DX, (ay + by) / 2 - y0, 0))
        m.face([(cx, cy, -.385), (dx, dy, -.385), (dx, dy - .012, -.60), (cx, cy - .012, -.60)], "grain", [(t / math.pi, 0), (u / math.pi, 0), (u / math.pi, 1), (t / math.pi, 1)], mid)      # outside
        m.face([(ax, ay, -.385), (bx, by, -.385), (bx, by, -.44), (ax, ay, -.44)], "black", None, -mid)                                                    # inside
        m.face([(ax, ay, -.385), (bx, by, -.385), (dx, dy, -.385), (cx, cy, -.385)], "plastic2", None, (0, 0, 1))                                              # its lip
    pts = [pt(t, .011) for t in ts]
    m.face([(x, y - .012, -.60) for x, y in pts], "plastic", None, (0, 0, -1))
    m.face([(DX - rx, y0 - .002, -.386), (DX + rx, y0 - .002, -.386), (DX + rx, y0 - .002, -.445), (DX - rx, y0 - .002, -.445)], "black", None, (0, 1, 0)); m.box((DX, y0 - .008, -.392), (2 * rx + .02, .014, .022), "plastic2", bevel=.005)
    m.face([(DX - rx, y0, -.438), (DX + rx, y0, -.438), (DX + rx, y0 + ry, -.438), (DX - rx, y0 + ry, -.438)], "black", None, (0, 0, 1))                            # behind the dials


def slats(m, x, y, z, w, h, n):
    with At(m, x, y, z):
        m.box((0, 0, 0), (w + .016, h + .016, .012), "plastic2", {"+z": "plastic2"}, bevel=.004); m.box((0, 0, .003), (w, h, .009), "void")
        for i in range(n): m.box((0, -h / 2 + (i + .5) * h / n, .007), (w - .004, .0035, .007), "plastic")
        m.box((0, 0, .012), (.008, h * .6, .008), "alud")


def vents(m):
    slats(m, -.70, .775, -.388, .12, .06, 5); slats(m, .70, .775, -.388, .12, .06, 5)


def stack(m):
    """the middle: two vents, the radio's frame, three knobs for the heater, the tray"""
    m.box((0, .738, -.392), (.226, .262, .036), "plastic", {"+z": "plastic"}, bevel=.008)
    for x in (-.052, .052): slats(m, x, .842, -.373, .086, .034, 4)
    c = RADIO["c"]; m.box((0, c[1], -.3735), (.208, .064, .005), "plastic2", bevel=.003); m.box((0, c[1], -.3712), (.2, .056, .0025), "black")
    m.plate((0, .7205, -.3734), .075, .018, "switch")
    for x in (-.07, 0, .07):
        with At(m, x, .688, -.374, rx=math.pi / 2): m.lathe([(0, .021, "plastic2"), (.005, .021, "plastic2"), (.006, .0155, "black"), (.018, .0135, "black")], 14, cap1="knob")
    m.box((0, .638, -.3735), (.19, .034, .006), "plastic2", bevel=.003); m.box((0, .638, -.3705), (.176, .022, .003), "void")
    with At(m, .064, .6385, -.372, rx=math.pi / 2): m.lathe([(0, .0085, "steel"), (.004, .0085, "steel"), (.006, .007, "black")], 10, cap1="black")            # the lighter


def glovebox(m):
    m.box((.45, .688, -.389), (.40, .165, .012), "plastic2", {"+z": "grain"}, bevel=.006); m.box((.45, .688, -.3825), (.386, .151, .002), "plastic", {"+z": "grain"})
    m.box((.45, .742, -.379), (.07, .018, .008), "black", bevel=.003); m.box((.45, .744, -.374), (.05, .008, .004), "alud")


def column(m):
    """what holds the wheel (24 degrees), the stalks, the lock of the ignition"""
    hub, d = V((DX, .87, -.27)), V((0, -math.sin(math.radians(24)), -math.cos(math.radians(24))))
    P = lambda k: hub + d * k
    m.tube([P(.045), P(.10), P(.16), P(.30)], .037, "plastic", 10, flat=.9)
    m.tube([P(.055), P(.085)], .043, "plastic2", 10)
    for s in (-1, 1):
        a = P(.07) + V((s * .03, 0, 0)); m.tube([a, a + V((s * .05, .008, .004)), a + V((s * .115, .02, .012))], .0055, "black", 6); m.tube([a + V((s * .085, .0145, .0085)), a + V((s * .12, .0208, .0125))], .008, "plastic2", 6)
    m.box((-.135, .79, -.386), (.052, .052, .012), "plastic2", bevel=.006)


def knob(m):
    with At(m, 0, 0, 0, rx=math.pi / 2): m.lathe([(0, .0145, "plastic2"), (.003, .0145, "plastic2"), (.004, .0125, "black"), (.015, .0112, "black"), (.017, .0098, "alud")], 16, cap1="black")
    m.box((0, .0068, .0174), (.0022, .0062, .0012), "white")


def button(m): m.box((0, 0, .003), (.0205, .0092, .007), "plastic2", {"+z": "plastic2"}, bevel=.0015)


if __name__ == "__main__":
    K.clear()
    for n, f in {"Dash": dash, "RadioKnob": knob, "RadioButton": button}.items():
        m = K.Mesh(DATA["size"], DATA["panels"]); f(m); ob = m.build(n, 34.0)
        bb = [V(c) for c in ob.bound_box]; lo, hi = [min(c[i] for c in bb) for i in range(3)], [max(c[i] for c in bb) for i in range(3)]
        print("%-12s %6d triangles   x %.2f..%.2f  y %.2f..%.2f  z %.2f..%.2f" % (n, K.tris(ob), lo[0], hi[0], lo[2], hi[2], -hi[1], -lo[1]))
    K.export(os.path.join(OUT, "car_dash.glb"))
