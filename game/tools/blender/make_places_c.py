"""The third part of make_places.py: what stands along the way through the woods (game/world/forest_trail.gd): the camp, the hunter's cabin, the lookout, the bar across the way. Each with its front, +z, to the path."""
import math
from place_kit import M, Place, V, QUART, X, Y, Z

pi = math.pi


def plank_wall(m, a, b, y0, y1, holes=(), pan="wood", d=.05, course=.2, out=1):
    """boards laid one over the other from a to b (x, z), cut by holes [(s0, s1, y0, y1)] along it"""
    a, b = V((a[0], 0, a[1])), V((b[0], 0, b[1]))
    l = (b - a).length
    u = (b - a) / l
    yaw = math.atan2(-u.z, u.x)
    k = max(1, round((y1 - y0) / course))
    h = (y1 - y0) / k
    for i in range(k):
        y = y0 + (i + .5) * h
        cuts = [(0.0, l)]
        for q in holes:
            if q[2] < y < q[3]:
                cuts = [s for c, e in cuts for s in ((c, min(e, q[0])), (max(c, q[1]), e)) if s[1] - s[0] > .03]
        for c, e in cuts:
            m.t = m.r.uniform(.7, 1.02)
            p = a + u * (c + e) / 2
            m.at(p.x, y, p.z, yaw)
            m.box((0, 0, 0), (e - c, h - .008, d + m.r.uniform(0, .02)), pan)
    m.t = 1.0
    m.home()


def cabin():
    P = Place("cabin")
    m = M(71)
    hx, hz, f0, H = 2.8, 2.2, .24, 2.5                      # half the room, the floor, its height
    T = f0 + H
    door, back, front = (-1.75, -.75), (.6, 1.6), (.75, 1.75)   # along x
    # ---- inside: a closed shell, warm dark boards
    m.room(-hx, hx, -hz, hz, f0, H, "cabin", [("s", -1.25, 1.0, 2.05, 0), ("n", 1.1, 1.0, 1.9, 0, 1.0), ("s", 1.25, 1.0, 1.85, 0, 1.0)], floor="wood", ceil="wood_dark", step=.9)
    for side, c, w, h, b0 in (("s", -1.25, 1.0, 2.05, 0.0), ("n", 1.1, 1.0, 1.9, 1.0), ("s", 1.25, 1.0, 1.85, 1.0)):
        m.reveal(side, -hx, hx, -hz, hz, f0, c, w, h, .22, "wood_dark", True, b0)
    # ---- outside: logs
    ox, oz = hx + .17, hz + .17
    hole = lambda s0, s1, a, b: (s0 + ox, s1 + ox, f0 + a, f0 + b)
    plank_wall(m, (-ox, oz), (ox, oz), .06, T + .1, [hole(*door, -.1, 2.05), hole(*front, 1.0, 1.85)], "log", .12, .23)
    plank_wall(m, (-ox, -oz), (ox, -oz), .06, T + .1, [hole(*back, 1.0, 1.9)], "log", .12, .23)
    for s in (-1, 1):
        plank_wall(m, (s * ox, -oz), (s * ox, oz), .06, T + .1, (), "log", .12, .23)
        for z in (-1, 1):
            m.box((s * (ox + .02), (T + .1) / 2, z * (oz + .02)), (.2, T + .1, .2), "wood_dark")
    for x in (-2.4, 0, 2.4):
        for z in (-2, 0, 2):
            m.box((x, .03, z), (.5, .16, .5), "stone_dark")
    # gables and the roof: tin, two sheets missing over the porch side's end
    R = T + 1.55
    for s in (-1, 1):
        x = s * ox
        for i in range(7):
            y0, y1 = T + .1 + i * .21, T + .1 + (i + 1) * .21
            w = lambda y: max(.05, (oz + .05) * (R - y) / (R - T - .1))
            m.t = m.r.uniform(.7, 1.0)
            for d in (-1, 1):
                m.face([(x + d * .05, y0, -w(y0)), (x + d * .05, y0, w(y0)), (x + d * .05, y1, w(y1)), (x + d * .05, y1, -w(y1))], "log", None, (d, 0, 0))
    m.t = 1.0
    for s in (-1, 1):
        e0, e1 = V((0, R + .05, 0)), V((0, T - .18, s * (oz + .62)))
        n = (e1 - e0).cross(X).normalized()
        n = n if n.y > 0 else -n
        k = 11
        for i in range(k):
            a, b = -ox - .4 + (2 * ox + .8) * i / k, -ox - .4 + (2 * ox + .8) * (i + 1) / k
            m.t = m.r.uniform(.62, 1.0)
            j = m.r.uniform(-.05, .05)
            q = [e0 + X * a, e0 + X * (b + .03), e1 + X * (b + .03) * 1 + n * j, e1 + X * a + n * j]
            up = [p + n * .03 for p in q]
            m.face(up, "tin", None, n)
            m.face(q, "tin", None, -n)
            m.face([q[2], q[3], up[3], up[2]], "tin", None, e1 - e0)
        for x in (-ox - .4, ox + .4):
            m.lumber(e0 + X * x - n * .05, e1 + X * x - n * .05, .06, .14, "wood_dark")
    m.t = 1.0
    m.lumber((-ox - .42, R + .07, 0), (ox + .42, R + .07, 0), .16, .06, "tin")
    # the chimney, on the end wall
    m.sh = None
    m.home()
    for i in range(16):
        y = i * .3
        w = 1.15 if y < 1.6 else .7
        for k in range(3 if w > 1 else 2):
            n = 3 if w > 1 else 2
            m.t = m.r.uniform(.6, 1.0)
            m.box((ox + .32, y + .15, -w / 2 + (k + .5) * w / n), (.55 + m.r.uniform(-.04, .05), .29, w / n - .015), "stone", bevel=.03)
    m.t = 1.0
    # porch: a step, boards, two posts
    m.box((-1.25, .1, oz + .55), (1.9, .2, .95), "wood_dark"); m.box((-1.25, .05, oz + 1.2), (1.3, .1, .35), "stone_dark")
    # the front window: glass, a curtain; the back one: broken in from outside, its frame split
    m.at(1.25, f0 + 1.425, oz - .02)
    for s in (-1, 1):
        m.box((s * .47, 0, 0), (.07, .85, .1), "wood_dark"); m.box((0, s * .4, 0), (1.0, .07, .1), "wood_dark")
    m.box((0, 0, 0), (.04, .8, .05), "wood_dark")
    m.face([(-.45, -.38, 0), (.45, -.38, 0), (.45, .38, 0), (-.45, .38, 0)], "glass", None, (0, 0, 1))
    m.box((-.24, .02, -.28), (.5, .95, .03), "cloth"); m.box((.33, .02, -.28), (.3, .95, .03), "cloth")
    m.home(); m.at(1.1, f0 + 1.45, -oz + .02)
    m.box((-.47, 0, 0), (.07, .9, .1), "wood_dark"); m.box((0, .43, 0), (1.0, .07, .1), "wood_dark")
    m.lumber((.47, -.45, 0), (.4, .1, .22), .07, .1, "wood_dark"); m.lumber((.46, .44, 0), (.43, .2, .06), .07, .1, "wood_dark"); m.lumber((-.44, -.42, 0), (.05, -.46, .16), .06, .08, "wood_dark")
    for x, y, h, w in ((-.4, -.3, .3, .12), (-.25, -.36, .16, .16), (.3, .33, .15, .2), (-.38, .3, .22, .14)):
        m.face([(x - w / 2, y - .1, 0), (x + w / 2, y - .08, .01), (x, y + h, 0)], "glass", None, (0, 0, 1))
    m.home()
    # ---- what is in it
    F = f0
    m.at(-2.2, F, -1.2); m.box((0, .32, 0), (.95, .07, 1.9), "wood_dark"); m.box((0, .43, 0), (.9, .16, 1.84), "cloth", bevel=.04); m.box((0, .54, -.68), (.6, .1, .36), "paper", bevel=.04)
    m.box((.1, .53, .3), (.86, .05, 1.0), "red", bevel=.02)
    for x in (-.42, .42):
        for z in (-.88, .88):
            m.box((x, .16, z), (.07, .32, .07), "wood_dark")
    P.solid((-2.2, F + .27, -1.2), (.95, .54, 1.9))
    m.home(); m.at(2.2, F, .55); m.box((0, .74, 0), (.95, .05, 1.3), "wood"); P.solid((2.2, F + .38, .55), (.95, .76, 1.3))      # the table by the front window
    for x in (-.4, .4):
        for z in (-.57, .57):
            m.box((x, .37, z), (.07, .74, .07), "wood_dark")
    m.box((-.1, .775, .15), (.3, .02, .22), "paper"); m.box((.15, .8, -.3), (.16, .07, .16), "tin")
    m.tube([(.25, .765, .4), (.25, .85, .4)], .06, "tin", 8); m.tube([(.25, .85, .4), (.25, .97, .4)], .045, "glass", 8); m.tube([(.25, .97, .4), (.25, 1.0, .4)], .05, "tin", 8)
    # a chair, thrown over
    m.home(); m.at(1.2, F + .22, .75, .7)
    m.box((0, 0, 0), (.42, .42, .05), "wood"); m.box((0, -.2, -.4), (.42, .05, .5), "wood")
    for x in (-.18, .18):
        for y in (-.18, .18):
            m.box((x, y, .25), (.05, .05, .48), "wood_dark")
    # the stove by the chimney
    m.home(); m.at(2.3, F, -.75, -QUART); m.box((0, .42, 0), (.62, .6, .5), "black", bevel=.03); m.box((0, .44, .26), (.32, .3, .03), "steel_dark"); m.box((0, .74, 0), (.7, .05, .56), "steel_dark")
    m.tube([(0, .76, -.08), (0, 1.75, -.08), (0, 1.9, -.45)], .07, "black", 8)
    for x in (-.24, .24):
        for z in (-.18, .18):
            m.box((x, .06, z), (.06, .13, .06), "black")
    P.solid((2.3, F + .38, -.75), (.56, .76, .7))
    # shelf with tins, the empty rack for the rifle, a coat on its hook, antlers over the door of nothing
    m.home(); m.at(-.55, F, -hz + .16)
    for y in (.5, 1.0, 1.5):
        m.box((0, y, 0), (1.1, .035, .28), "wood")
    for x in (-.55, .55):
        m.box((x, .8, 0), (.04, 1.6, .28), "wood_dark")
    for y, xs in ((.52, (-.4, -.26, .1)), (1.02, (-.35, .2, .33)), (1.52, (-.1,))):
        for x in xs:
            m.t = m.r.uniform(.6, 1.1); m.tube([(x, y, m.r.uniform(-.05, .05)), (x, y + .13, 0)], .045, m.r.choice(["tin", "red", "paper", "tin"]), 8)
    m.t = 1.0
    P.solid((-.55, F + .8, -hz + .16), (1.14, 1.6, .3))
    m.home(); m.at(-hx + .04, F + 1.5, .55, QUART)
    m.box((0, 0, 0), (1.15, .16, .04), "wood_dark")
    for x in (-.4, .4):
        m.box((x, .02, .07), (.05, .06, .14), "wood_dark"); m.box((x, .07, .13), (.05, .06, .03), "wood_dark")
    m.home(); m.at(.05, F + 1.7, hz - .03, pi); m.tube([(0, 0, 0), (0, 0, .09), (0, .04, .11)], .012, "black", 5)
    m.box((0, -.42, .08), (.42, .85, .1), "cloth", bevel=.05); m.box((-.2, -.38, .1), (.1, .62, .1), "cloth", bevel=.04); m.box((.2, -.38, .1), (.1, .62, .1), "cloth", bevel=.04)
    # the box at the foot of the bed (its lid is a part of its own)
    m.home(); m.at(-2.25, F, .35)
    for a, s in (((0, .2, .22), (.86, .4, .03)), ((0, .2, -.22), (.86, .4, .03)), ((-.42, .2, 0), (.03, .4, .44)), ((.42, .2, 0), (.03, .4, .44)), ((0, .02, 0), (.84, .03, .44))):
        m.box(a, s, "wood")
    P.solid((-2.25, F + .2, .35), (.88, .42, .5))
    # ---- what happened: from the window across the floor to the door, and out over the step
    r = m.r
    m.home()
    m2 = M(74)                                                  # (a part of its own: before the Veil nothing had happened here)
    pts = [V((1.05, F + .006, -1.95)), V((.7, F + .006, -1.1)), V((.2, F + .006, -.2)), V((-.6, F + .006, .8)), V((-1.15, F + .006, 1.6)), V((-1.25, F + .006, 2.4))]
    for lane in (-.16, .02, .17):
        for a, b in zip(pts, pts[1:]):
            d = (b - a).normalized()
            s = d.cross(Y)
            for i in range(4):
                if r.random() < .8:
                    p, q = a.lerp(b, i / 4), a.lerp(b, (i + r.uniform(.7, 1.15)) / 4)
                    w0, w1 = r.uniform(.02, .06), r.uniform(.015, .055)
                    o = s * (lane + r.uniform(-.03, .03))
                    m2.face([p + o - s * w0, p + o + s * w0, q + o + s * w1, q + o - s * w1], "blood", None, Y)
    for c, k in ((V((.95, F + .007, -1.6)), .34), (V((-1.2, .206, oz + .5)), .22)):
        ring = [c + V((math.cos(i * pi / 5) * k * r.uniform(.6, 1.1), 0, math.sin(i * pi / 5) * k * r.uniform(.6, 1.1))) for i in range(10)]
        for i in range(10):
            m2.face([c, ring[i], ring[(i + 1) % 10]], "blood", None, Y)
    for i in range(12):                                          # glass and splinters under the window: it came in
        x, z = 1.1 + r.uniform(-.6, .6), -2.0 + r.random() * .9
        m2.face([(x, F + .01, z), (x + r.uniform(.04, .12), F + .012, z + .02), (x + .03, F + .01, z + r.uniform(.04, .1))], "glass", None, Y)
    m.home(); m.box((-1.25, 2.27, 2.385), (1.1, .1, .05), "wood_dark")      # over the top of the door leaf, outside: no slit of light
    P.add("House", m)
    P.add("Blood", m2)
    m = M(75); m.at(1.1, f0 + 1.45, -oz - .1)                    # the shutter that was before the back window
    for i in range(6):
        m.t = r.uniform(.7, 1.0); m.box((-.46 + i * .184, 0, 0), (.178, 1.05, .035), "wood")
    for y in (-.32, .32):
        m.box((0, y, -.03), (1.1, .1, .03), "wood_dark")
    P.add("Shutter", m)
    # ---- the door, the lid
    m = M(72)
    for i in range(5):
        m.t = r.uniform(.7, 1.0); m.box((.1 + i * .195, 1.0, 0), (.188, 1.99, .045), "wood")
    m.t = 1.0
    for y in (.35, 1.65):
        for s in (-1, 1):
            m.box((.49, y, s * .035), (.94, .13, .03), "wood_dark")
    m.lumber((.1, .4, -.04), (.88, 1.6, -.04), .12, .025, "wood_dark")
    for s in (-1, 1):
        m.tube([(.88, 1.0, s * .03), (.88, 1.0, s * .08), (.88, 1.16, s * .08), (.88, 1.16, s * .03)], .012, "black", 5)
    P.add("Door", m, (-1.74, f0 + .01, hz + .12))
    m = M(73); m.box((0, .02, .22), (.92, .05, .5), "wood"); m.box((-.3, .02, .22), (.05, .06, .51), "black"); m.box((.3, .02, .22), (.05, .06, .51), "black")
    P.add("Lid", m, (-2.25, f0 + .4, .13))
    # ---- solid: the walls (the door's hole open, the back window's sill), the porch
    W, D = 2 * ox + .12, 2 * oz + .12
    wx = lambda a, b, z: P.solid(((a + b) / 2, 1.45, z), (b - a, 2.9, .3))
    wx(-ox - .1, door[0], oz - .03); wx(door[1], ox + .1, oz - .03); wx(-ox - .1, ox + .1, -oz + .03)
    P.solid((-1.25, f0 + 2.35, oz - .03), (1.0, .7, .3))
    for s in (-1, 1):
        P.solid((s * (ox - .03), 1.45, 0), (.3, 2.9, D - .1))
    P.solid((0, f0 - .15, 0), (W, .3, D)); P.solid((-1.25, .1, oz + .55), (1.9, .2, .95)); P.solid((ox + .32, 2.4, 0), (.6, 4.8, 1.2))
    P.solid((0, T + .12, 0), (W, .1, D))
    P.save()


def camp():
    P = Place("camp")
    m = M(81)
    r = m.r
    # the tent, off to the left and back: canvas over a ridge pole, one side slit open from inside, sagging where a pole has gone
    m.at(-2.6, 0, -1.8, .5)
    L, W, R = 2.5, 1.0, 1.35
    ridge = [(0, R - (.42 if i == 4 else .2 if i == 3 else .05 if i == 2 else 0), L / 2 - L * i / 4) for i in range(5)]
    for s in (-1, 1):
        for i in range(4):
            a, b = V(ridge[i]), V(ridge[i + 1])
            for k in range(3):
                if s > 0 and i == 1 and k in (0, 1):
                    continue                                       # (torn)
                q0, q1 = k / 3, (k + 1) / 3
                f = lambda p, q: V((s * W * q, p.y * (1 - q) + .02 - .07 * math.sin(pi * q), p.z))
                m.t = r.uniform(.6, 1.0)
                for n in (-1, 1):
                    m.face([f(a, q0), f(b, q0), f(b, q1), f(a, q1)], "canvas", None, V((s * n, .8 * n, 0)))
    a = V(ridge[1])
    for z0, z1, dx in ((.62, .42, .1), (.36, .12, -.05), (.1, -.05, .14)):               # rags of the slit side
        for n in (-1, 1):
            m.t = .7; m.face([(W * .02, a.y - .05, z0), (W * .02, a.y - .05, z1), (W * .3 + dx, .55, z1 + .05)], "canvas", None, (n, 0, 0))
    m.t = .8
    for n in (-1, 1):                                             # the back, and one flap in front thrown aside
        m.face([(-W, .02, -L / 2), (W, .02, -L / 2), (0, ridge[4][1], -L / 2)], "canvas", None, (0, 0, n))
        m.face([(-W, .02, L / 2), (-W * .55, .02, L / 2 + .3), (0, R, L / 2)], "canvas", None, (0, 0, n))
    m.t = 1.0
    m.tube([(0, 0, L / 2), (0, R + .06, L / 2)], .02, "wood", 6); m.tube([(.1, .03, -L / 2 - .1), (.75, .06, -L / 2 - .9)], .02, "wood", 6)
    for s in (-1, 1):
        for z in (-L / 2, 0, L / 2):
            m.tube([(s * W, .03, z), (s * (W + .3), .02, z)], .006, "paper", 3); m.box((s * (W + .3), .05, z), (.03, .12, .03), "wood")
    m.box((-.3, .05, 0), (.65, .1, 1.9), "red", bevel=.04); m.box((-.3, .11, -.75), (.5, .1, .3), "cloth", bevel=.04)
    tm, m2 = m.m, M(82)
    m2.m = tm
    for i in range(8):
        x, z, w = .35 + r.uniform(-.2, .3), .3 + r.uniform(-.7, .7), r.uniform(.05, .12)
        m2.face([(x, .035, z), (x + w, .036, z + w * .3), (x + w * .5, .035, z + w * 1.6)], "blood", None, Y)
    m.home()
    P.solid((-2.6, .5, -1.8), (1.5, 1.0, 2.2))
    # the fire: a ring of stones, black ends of logs, a pot on its side
    for i in range(11):
        a = math.tau * i / 11
        m.t = r.uniform(.5, .9); m.chunk((math.cos(a) * .55 + .9, .09, math.sin(a) * .55 + .6), (.26, .2, .22), "stone_dark")
    m.t = 1.0
    ring = [V((.9 + math.cos(i * pi / 5) * .5, .02, .6 + math.sin(i * pi / 5) * .5)) for i in range(10)]
    for i in range(10):
        m.face([V((.9, .06, .6)), ring[i], ring[(i + 1) % 10]], "black", None, Y)
    for a in (.3, 1.5, 2.6, 4.4):
        m.tube([(.9 + math.cos(a) * .42, .07, .6 + math.sin(a) * .42), (.9 - math.cos(a) * .12, .16, .6 - math.sin(a) * .1)], .05, "black", 7)
    P.solid((.9, .1, .6), (1.2, .2, 1.2))
    m.tube([(1.75, .1, 1.1), (1.92, .1, 1.24)], .11, "tin", 10)
    # two logs to sit on
    for a, b in (((.1, .2, 1.95), (1.9, .2, 2.0)), ((2.45, .19, -.4), (2.3, .19, 1.0))):
        m.tube([a, b], .2, "log", 10)
        for e in (a, b):
            m.ball(e, .195, "wood", 9, 4, (.12 if abs(a[0] - b[0]) > 1 else 1, 1, .12 if abs(a[0] - b[0]) < 1 else 1))
    P.solid((1.0, .2, 1.98), (1.8, .4, .42)); P.solid((2.38, .2, .3), (.44, .4, 1.4))
    # a rucksack slumped against the log, a lantern, a wooden box
    m.at(2.0, 0, -.9, -.5); m.box((0, .24, 0), (.38, .46, .24), "cloth", bevel=.07); m.box((0, .44, .02), (.4, .12, .28), "wood_dark", bevel=.04); m.box((0, .2, .15), (.24, .22, .08), "cloth", bevel=.03)
    m.home(); m.at(.35, .4, 1.96); m.tube([(0, 0, 0), (0, .06, 0)], .06, "tin", 8); m.tube([(0, .06, 0), (0, .19, 0)], .05, "glass", 8); m.tube([(0, .19, 0), (0, .24, 0)], .055, "tin", 8); m.tube([(-.05, .22, 0), (0, .33, 0), (.05, .22, 0)], .005, "black", 4)
    from make_places import crate
    m.home(); m.at(-.7, 0, -2.5, .3); crate(m, .6, .42, .45); P.solid((-.7, .21, -2.5), (.62, .42, .5))
    P.add("Camp", m)
    P.add("Blood", m2)
    m = M(83); m.box((0, .012, 0), (.085, .008, .05), "white", bevel=.002); m.box((0, .017, -.012), (.082, .002, .02), "red"); m.box((.004, .017, .012), (.05, .001, .012), "paper"); m.tube([(-.03, .006, .02), (.03, .006, .02)], .002, "galv", 4)
    P.add("Badge", m, (1.55, .06, -.25), 0, .5)
    P.save()


def tower():
    """twice round four flights of 1.5 m: the platform is at 12 m, over the tops of the trees. The ramps and rails that are solid: forest_trail.gd (TOWER)"""
    P = Place("tower")
    m = M(91)
    r = m.r
    A = {0: (-1.5, 1.5), 1: (1.5, 1.5), 2: (1.5, -1.5), 3: (-1.5, -1.5)}
    top = 12.0
    for x in (-2, 2):
        for z in (-2, 2):
            m.box((x, .1, z), (.6, .3, .6), "stone_dark")
            for k in range(4):
                m.t = r.uniform(.75, 1.0); m.box((x, k * 3.5 + 1.75, z), (.22, 3.5, .22), "log")
            m.t = 1.0
            P.solid((x, 7, z), (.24, 14, .24))
    for f in range(8):
        a, b = A[f % 4], A[(f + 1) % 4]
        y0 = f * 1.5
        d = V((b[0] - a[0], 0, b[1] - a[1])) / 3.0
        s = d.cross(Y)
        p0 = V((a[0], y0, a[1])) + d * .5
        for i in range(8):                                     # treads (one is broken off here and there)
            c = p0 + d * ((i + .5) * .25) + Y * ((i + 1) * 1.5 / 8 - .025)
            m.t = r.uniform(.65, 1.0)
            m.at(c.x, c.y, c.z, math.atan2(d.x, d.z)); m.box((0, 0, 0), (.94 if r.random() > .1 else .8, .05, .27), "wood")
        m.home(); m.t = .85
        for k in (-1, 1):
            m.lumber(p0 + s * k * .46 + Y * .02, p0 + d * 2 + s * k * .46 + Y * 1.52, .05, .2, "wood_dark")
        out = s if (p0 + s).length > (p0 - s).length else -s
        c0, c1 = p0 + out * .5, p0 + out * .5 + d * 2 + Y * 1.5
        for h in (.5, 1.0):
            m.lumber(c0 + Y * h, c1 + Y * h, .05, .09, "wood")
        for i in range(3):
            q = c0.lerp(c1, i / 2); m.lumber(q, q + Y * 1.04, .07, .07, "wood_dark")
        i0, i1 = p0 - out * .5, p0 - out * .5 + d * 2 + Y * 1.5
        m.lumber(i0 + Y * .95, i1 + Y * .95, .04, .07, "wood")
        # the landing at its end
        if f < 7:
            y = y0 + 1.5
            for i in range(4):
                m.t = r.uniform(.7, 1.0); m.box((b[0] - .375 + i * .25, y - .03, b[1]), (.24, .06, 1.0), "wood")
            m.t = .85
            sx, sz = (1 if b[0] > 0 else -1), (1 if b[1] > 0 else -1)
            for h in (.5, 1.0):
                m.box((b[0] + sx * .5, y + h, b[1]), (.05, .09, 1.0), "wood"); m.box((b[0], y + h, b[1] + sz * .5), (1.0, .09, .05), "wood")
            m.box((b[0], y - .13, b[1]), (.1, .14, 1.0), "wood_dark")
    # beams round, and crosses
    for k in range(1, 8):
        y = k * 1.5 - .2
        for s in (-1, 1):
            m.box((0, y, s * 2), (4, .14, .1), "wood_dark") if k % 2 == 0 else m.box((s * 2, y, 0), (.1, .14, 4), "wood_dark")
    for k in range(3):
        y = .4 + k * 4
        m.lumber((-2, y, -2.05), (2, y + 3.4, -2.05), .05, .12, "wood_dark"); m.lumber((2.05, y, -2), (2.05, y + 3.4, 2), .05, .12, "wood_dark")
    # the platform: x -1 .. 2, z -1 .. 2, and the corner where the stairs come up
    m.t = 1.0
    for i in range(12):
        x = -.875 + i * .25
        m.t = r.uniform(.68, 1.0); m.box((x, top - .03, .5), (.24, .06, 3.0), "wood")
    for i in range(4):
        m.t = r.uniform(.68, 1.0); m.box((-1.875 + i * .25, top - .03, 1.5), (.24, .06, 1.0), "wood")
    m.t = .85
    for z in (-.9, .5, 1.9):
        m.box((0, top - .15, z), (4, .16, .1), "wood_dark")
    for a, b in (((2, 2), (2, -1)), ((2, -1), (-1, -1)), ((-1, -1), (-1, 1)), ((-2, 2), (2, 2)), ((-2, 2), (-2, 1))):
        a, b = V((a[0], top, a[1])), V((b[0], top, b[1]))
        for h in (.35, .7, 1.06):
            m.lumber(a + Y * h, b + Y * h, .05, .1, "wood")
        k = max(1, round((b - a).length / 1.0))
        for i in range(k + 1):
            q = a.lerp(b, i / k); m.lumber(q, q + Y * 1.1, .08, .08, "wood_dark")
    # the roof
    for x in (-2, 2):
        for z in (-2, 2):
            m.box((x, top + 1.9, z), (.16, .9, .16), "log")
    pk = V((0, top + 3.3, 0))
    c = [V((-2.5, top + 2.25, -2.5)), V((2.5, top + 2.25, -2.5)), V((2.5, top + 2.25, 2.5)), V((-2.5, top + 2.25, 2.5))]
    for i in range(4):
        a, b = c[i], c[(i + 1) % 4]
        for k in range(5):
            m.t = r.uniform(.62, 1.0)
            p, q = a.lerp(b, k / 5), a.lerp(b, (k + 1) / 5)
            for n in (-1, 1):
                m.face([p + Y * n * .012, q + Y * n * .012, pk + Y * n * .012], "tin", None, Y * n)
        m.lumber(a, b, .08, .12, "wood_dark")
    m.t = 1.0
    # up there: a box to sit on, an old pair of field glasses on the rail
    from make_places import crate
    m.home(); m.at(1.55, top, -.55, .2); crate(m, .6, .42, .45); P.solid((1.55, top + .21, -.55), (.62, .42, .5))
    m.home(); m.at(.6, top + 1.13, 2.0); m.tube([(-.045, .03, -.07), (-.045, .03, .09)], .034, "black", 8); m.tube([(.045, .03, -.07), (.045, .03, .09)], .034, "black", 8); m.box((0, .035, 0), (.05, .03, .06), "black")
    P.add("Tower", m)
    P.save()


def trail_bar():
    """two posts and a pole across the way, sawn through on one side: a person walks past it, a car does not"""
    P = Place("trail_bar")
    m = M(95)
    r = m.r
    for x in (-2.1, .55, 2.15):
        m.t = r.uniform(.75, 1.0); m.box((x, .55, 0), (.2, 1.1, .2), "log"); m.box((x, 1.12, 0), (.24, .05, .24), "wood_dark"); P.solid((x, .55, 0), (.24, 1.1, .24))
    m.t = 1.0
    m.tube([(-2.5, .82, .14), (.75, .86, .14)], .07, "log", 8); m.tube([(-2.4, .4, .13), (.7, .36, .13)], .055, "log", 8)
    P.solid((-.85, .55, .1), (3.1, 1.1, .3))
    m.chain([(.55, .8, .1), (.8, .5, .12), (1.15, .12, .2), (1.25, .03, .5)])
    for x, z, k in ((-3.0, .1, .9), (-3.9, -.2, .7), (3.0, .2, .95), (3.9, 0, .7)):
        m.t = r.uniform(.6, .95); m.chunk((x, k * .3, z), (k * 1.2, k * .85, k), "stone"); P.solid((x, k * .3, z), (k, k * .8, k * .9))
    P.add("Bar", m)
    P.save()


def farmer():
    """what the farmer left in the galleries of Chapter 14: the lamp burnt dry, the full can he came for, his cap, and the mark on the wall. Its back (-z) is the wall"""
    P = Place("farmer")
    m = M(91)
    m.at(-.28, 0, .1)                                             # the can
    m.box((0, .2, 0), (.34, .38, .17), "red", bevel=.03); m.box((0, .2, .087), (.26, .28, .006), "rust"); m.tube([(-.09, .39, 0), (-.09, .45, 0), (.09, .45, 0), (.09, .39, 0)], .012, "black", 6); m.tube([(.13, .38, 0), (.15, .43, 0)], .028, "black", 8)
    m.home(); m.at(.16, 0, .16)                                   # the lamp
    m.tube([(0, 0, 0), (0, .08, 0)], .075, "tin", 10); m.tube([(0, .08, 0), (0, .24, 0)], .05, "glass", 10); m.tube([(0, .24, 0), (0, .3, 0)], .06, "tin", 10); m.tube([(-.07, .1, 0), (-.08, .28, 0), (0, .37, 0), (.08, .28, 0), (.07, .1, 0)], .006, "black", 5)
    m.home(); m.at(-.28, .45, .1, .3)                             # the cap, on the can
    m.ball((0, .02, 0), .1, "cloth", 10, 5, (1, .55, 1.1)); m.box((0, .012, .13), (.15, .012, .09), "cloth", bevel=.004)
    m.home()                                                      # chalk: a ring with a line through it, and an arrow along the gallery
    Z = -.035
    ring = [(.13 * math.cos(math.tau * i / 14) - .05, 1.28 + .13 * math.sin(math.tau * i / 14), Z) for i in range(15)]
    m.tube(ring, .007, "white", 4); m.tube([(-.05, 1.08, Z), (-.05, 1.48, Z)], .007, "white", 4)
    m.tube([(-.27, 1.28, Z), (-.72, 1.27, Z)], .007, "white", 4); m.tube([(-.62, 1.35, Z), (-.72, 1.27, Z), (-.62, 1.2, Z)], .007, "white", 4)
    P.solid((-.28, .2, .1), (.36, .4, .2))
    P.add("Farmer", m)
    P.save()


def woods():
    farmer()
    cabin()
    camp()
    tower()
    trail_bar()
