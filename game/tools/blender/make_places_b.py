"""The second half of make_places.py: the closed district of Chapter 14, the galleries under it, the ancient passage and the great chamber, and the single parts the game moves about (winches, levers, rubble)."""
import math
from place_kit import M, Place, V, QUART, X, Y, Z

pi = math.pi


# ------------------------------------------------------------------ Chapter 14: the guard office, the yard behind the gate (district-local)
def district():
    from make_places import locker, locker_door, chair, crate, drum, shelf, desk_lamp
    P = Place("district")
    # ---- the guard office: x 5.86 .. 12.14, z 36.86 .. 43.55, against the checkpoint wall
    m = M(51)
    xi0, xi1, zi0, zi1, H = 6.16, 11.84, 37.16, 43.4, 2.9
    m.room(xi0, xi1, zi0, zi1, 0, H, "painted", [("w", 40.0, 1.4, 2.3, 0), ("w", 42.1, 1.1, 2.0, .3, 1.05), ("n", 9.0, 1.6, 2.0, .3, 1.05)], floor="lino", step=1.4)
    m.reveal("w", xi0, xi1, zi0, zi1, 0, 40.0, 1.4, 2.3, .3, "trim")
    m.sh = lambda p: min(1.0, .6 + .5 * max(0, p.y))
    B = [(.45, "conc_dark"), (1.0, "conc"), (99, "conc")]
    m.home()
    m.wall((5.86, 0, 36.86), Z, 6.72, 3.05, -X, B, [(2.44, 3.84, -.01, 2.3), (4.69, 5.79, 1.05, 2.0)])
    m.wall((5.86, 0, 36.86), X, 6.28, 3.05, -Z, B, [(2.34, 3.94, 1.05, 2.0)])
    m.wall((12.14, 0, 36.86), Z, 6.72, 3.05, X, B)
    m.sh = None
    m.home(); m.box((9.0, 3.13, 40.1), (7.0, .18, 7.2), "conc_dark"); m.box((9.0, 3.25, 40.1), (6.6, .06, 6.8), "tin")
    # (outside) the door: folded right back against the wall, the board over it, a lamp
    m.on(5.86, 0, 40.0, 3).frame(1.4, 2.3)
    m.at(5.8, 0, 39.28, QUART + .07); m.leaf(1.36, 2.26, "green")
    m.on(5.86, 2.68, 40.0, 3).sign("s_guard", 1.5)
    m.on(5.86, 2.1, 41.15, 3).bulkhead("lamp_on")
    m.home(); m.box((5.5, .04, 40.0), (.7, .08, 1.7), "conc_dark")
    # windows: frame, two bars, a dirty pane; a shelf under the one that looks at the gate
    for c, w, f, pos in ((42.1, 1.1, 3, (6.01, 0, 42.1)), (9.0, 1.6, 2, (9.0, 0, 37.01))):
        m.on(pos[0], 1.525, pos[2], f)
        for s in (-1, 1):
            m.box((s * (w / 2 - .025), 0, 0), (.05, .95, .08), "steel_dark"); m.box((0, s * .45, 0), (w, .05, .08), "steel_dark")
        m.box((0, 0, 0), (.04, .95, .05), "steel_dark")
        m.face([(-w / 2, -.47, 0), (w / 2, -.47, 0), (w / 2, .47, 0), (-w / 2, .47, 0)], "glass", None, (0, 0, 1))
        m.box((0, -.52, -.2), (w + .1, .04, .3), "trim")
    # inside: lamp, chair behind the desk, the steel cupboard with the crank, a cot, a stove, the keys, a radio
    m.on(9.0, H, 40.0).tubelight(1.2, "lamp_on")
    m.at(7.0, 0, 43.0, pi + .15); chair(m)
    m.on(11.58, 0, 41.6, 3); locker(m, .62, 1.95, .5, 1, 0, "yellow"); P.solid((11.58, .98, 41.6), (.5, 1.96, .64))
    m.on(11.84, 2.12, 41.6, 3).sign("s_crank", .55)
    m.at(11.75, 1.42, 41.6, -QUART); m.tube([(0, 0, 0), (0, 0, .1), (0, .04, .12)], .012, "black", 5)      # the hook inside
    m.on(10.4, 0, 37.65); m.box((0, .36, 0), (1.95, .05, .74), "steel_dark"); m.box((0, .45, 0), (1.9, .14, .7), "cloth", bevel=.04); m.box((-.75, .56, 0), (.34, .1, .5), "paper", bevel=.04)
    for sx in (-.9, .9):
        for sz in (-.32, .32):
            m.box((sx, .2, sz), (.04, .4, .04), "steel_dark")
    P.solid((10.4, .28, 37.65), (1.95, .56, .74))
    m.on(6.6, 0, 37.6); m.tube([(0, .1, 0), (0, .85, 0)], .22, "black", 12); m.tube([(0, .85, 0), (0, H, 0)], .06, "steel_dark", 8); m.box((0, .4, .21), (.2, .18, .05), "rust")
    for a in range(3):
        m.tube([(math.cos(a * 2.1) * .18, 0, math.sin(a * 2.1) * .18), (math.cos(a * 2.1) * .16, .14, math.sin(a * 2.1) * .16)], .02, "black", 5)
    P.solid((6.6, .45, 37.6), (.44, .9, .44))
    m.on(11.84, 1.55, 42.75, 3); m.box((0, 0, .012), (.6, .42, .024), "wood_dark"); m.plate((0, 0, .026), .56, .39, "keys")
    m.at(6.6, 1.055, 42.3, pi - .2); m.box((0, .11, 0), (.36, .21, .15), "steel_dark", {"+z": "radio"}, bevel=.01); m.tube([(.15, .21, -.04), (.19, .62, -.06)], .005, "galv", 4)
    m.at(8.1, 1.052, 42.4, 2.6); desk_lamp(m, "lamp_on")
    m.on(8.7, 0, 43.1, 2); shelf(m, 1.1, 1.8, .36); P.solid((8.7, .9, 43.2), (1.1, 1.8, .36))
    P.add("Office", m)
    m = M(52); locker_door(m, .62, 1.86, "yellow"); P.add("CrankDoor", m, (11.33, .07, 41.6 - .31), 3)
    m = M(53); crank(m); P.add("CrankItem", m, (11.68, 1.42, 41.6), 3, 0)
    m = M(54); m.plate((0, 0, 0), .24, .32, "note", (0, 1, 0), 0, (0, 0, -1)); P.add("NoteSheet", m, (7.15, 1.058, 42.2), 2, .12)

    # ---- behind the gate: a tool shed whose roof has come down, a broken wall, heaps of it
    m = M(55)
    m.at(9.5, 0, 69.0)
    w, h, d = 5.0, 2.45, 3.0
    m.sh = lambda p: min(1.0, .55 + .4 * max(0, p.y))
    for s in (-1, 1):
        corrugated(m, (-w / 2, 0, s * d / 2), X, w, h, (0, 0, s)); corrugated(m, (s * w / 2, 0, -d / 2), Z, d, h, (s, 0, 0))
        for sz in (-1, 1):
            m.box((s * w / 2, h / 2, sz * d / 2), (.12, h, .12), "wood_dark")
    m.box((0, h + .03, 0), (w, .06, d), "void")
    for s in (-1, 1):                                                             # the double door, chained
        m.box((s * .62, 1.02, -d / 2 - .05), (1.2, 2.04, .06), "wood")
        for y in (.3, 1.7):
            m.box((s * .62, y, -d / 2 - .09), (1.16, .13, .03), "wood_dark")
        m.box((s * .14, 1.05, -d / 2 - .1), (.04, .2, .05), "rust")
    m.chain([(-.14, 1.05, -d / 2 - .14), (0, .96, -d / 2 - .15), (.14, 1.05, -d / 2 - .14)], .025)
    m.sh = None
    for a, b in (((-w / 2 - .2, h + .12, -d / 2 - .25), (w / 2 + .2, h + .12, -d / 2 - .25)), ((-w / 2 - .2, h + .12, d / 2 + .25), (w / 2 + .2, h + .12, d / 2 + .25))):
        m.lumber(a, b, .1, .14)
    for i, (x, t) in enumerate(((-1.9, .0), (-.85, .04), (.3, -.05))):               # roof sheets: three still on, one hanging off the end, one on the ground
        m.at(9.5 + x, h + .2, 69.0, t); corrugated(m, (-.55, 0, -d / 2 - .4), X, 1.1, d + .8, (0, 1, 0), Z)
    m.at(9.5 + 1.95, h + .02, 69.2, .2, 0, -.5); corrugated(m, (-.55, 0, -d / 2 - .2), X, 1.3, d + .4, (0, 1, 0), Z)
    m.at(12.9, .16, 67.6, .7, .08, .1); corrugated(m, (-.55, 0, -1.4), X, 1.1, 2.8, (0, 1, 0), Z)
    m.home(); m.lumber((6.9, .05, 66.6), (8.3, 2.5, 67.4), .14, .14); m.lumber((11.0, .07, 66.9), (13.2, .07, 65.9), .14, .14)
    P.add("Shed", m)
    m = M(56)
    m.home(); m.heap((3.5, 0, 61.5), (3.6, 1.35, 2.2), 46, "conc", "brick", .85, 5)
    m.heap((-3.0, 0, 52.0), (2.8, 1.1, 2.6), 38, "conc", "brick", .75, 4)
    m.heap((-12.0, 0, 62.0), (3.2, 1.5, 2.4), 42, "brick", "conc", .7, 3)
    m.heap((4.9, 0, 65.0), (1.8, 1.4, 2.2), 26, "conc", "brick", .65, 0)
    P.add("Rubble", m)
    m = M(57)                                                                    # the slab of wall lying on the heap, its bars showing
    m.box((0, 0, 0), (4.0, .25, 2.0), "conc")
    for i in range(6):
        z = -.8 + i * .32
        m.tube([(1.95, 0, z), (2.25, .03, z), (2.5, .1 + .1 * m.r.random(), z + m.r.uniform(-.1, .1))], .014, "rust", 5); m.tube([(-1.95, 0, z), (-2.2, m.r.uniform(-.1, .2), z)], .014, "rust", 5)
    for i in range(7):
        m.chunk((m.r.uniform(-1.9, 1.9), .12, m.r.choice([-1, 1]) * .98), (.5, .3, .3), "conc", .2)
    P.add("FallenWall", m, (6.5, .9, 65.0))
    # ---- what the hut stands over: a stair well with its rail
    m = M(58)
    m.at(0, .12, 77.35)
    m.box((0, .018, 0), (1.7, .02, 1.3), "void")
    for s in (-1, 1):
        m.box((s * .9, .07, 0), (.1, .14, 1.5), "conc"); m.tube([(s * .9, .12, -.7), (s * .9, 1.0, -.7), (s * .9, 1.0, .62), (s * .9, .12, .62)], .022, "yellow", 7)
    m.box((0, .07, .7), (1.9, .14, .1), "conc")
    for i in range(4):
        m.box((0, .032 + 0 * i, -.6 + i * .16), (1.7, .008, .11 - i * .02), "conc_dark" if i else "conc")
    m.on(0, 1.72, 78.19, 2).sign("s_stairs", .9)
    m.on(1.38, 1.9, 77.0, 3).bulkhead("lamp_on")
    P.add("StairWell", m)
    P.save()


def corrugated(m, o, u, w, h, n, v=Y, pan="tin"):
    """a sheet of corrugated iron from o along u and v"""
    o, u, n, v = V(o), V(u), V(n), V(v)
    k = max(4, int(w / .09))
    t0 = m.t
    for i in range(k):
        if i % 11 == 0:
            m.t = t0 * m.r.uniform(.7, 1.05)
        a, b = w * i / k, w * (i + 1) / k
        da, db = (.02 if i % 2 else 0), (0 if i % 2 else .02)
        q = [o + u * a + n * da, o + u * b + n * db, o + u * b + n * db + v * h, o + u * a + n * da + v * h]
        m.face(q, pan, None, n)
        m.face(q, pan, None, -n)
    m.t = t0


def crank(m):
    """the gate crank: a socket, an arm, a wooden grip (the socket's axis is z, the arm hangs down)"""
    m.tube([(0, 0, -.02), (0, 0, .1)], .035, "steel_dark", 8)
    m.box((0, -.17, .08), (.045, .38, .03), "red")
    m.tube([(0, -.35, .08), (0, -.35, .12)], .02, "steel_dark", 7)
    m.tube([(0, -.35, .12), (0, -.35, .27)], .024, "wood", 8)


# ------------------------------------------------------------------ Chapter 14 below: the service galleries and the chamber with the doorway (U frame)
def galleries():
    from make_places import crate, drum, shelf, reel
    P = Place("galleries")
    H = 2.8
    m = M(61)                                                                    # the way in: north to south
    m.room(-1.05, 1.05, .15, 13.05, 0, H, "gallery", [("w", 8.0, 2.1, 2.45, .3), ("e", 12.0, 2.1, 2.45, .3)], floor="conc", ceil="conc_dark", step=2.2)
    gutter(m, (0, .5), (0, 12.6))
    m.home()
    m.pipe([(-.82, 2.55, .2), (-.82, 2.55, 6.9)], .07, "galv", 2.5, (0, .25, 0)); m.pipe([(.8, 2.5, .2), (.8, 2.5, 10.9)], .07, "rust", 2.5, (0, .3, 0)); m.pipe([(.62, 2.56, .2), (.62, 2.56, 10.9)], .04, "galv", 3.0, (0, .24, 0))
    m.on(0, H, 6.0).tubelight(1.1, "lamp_on"); m.on(0, H, 2.2).tubelight(1.1, "white")
    ladder(m, (0, 0, .18), 0, H)                                                  # the way they came down
    m.on(.62, 1.9, .16).sign("s_surface_l", .55)
    m.on(1.04, 1.75, 10.2, 3).sign("s_chamber_r", .75)                              # (walking south the way on is to the left: the arrow on this wall points at the opening)
    m.on(0, 1.9, 13.04, 2).sign("s_chamber_l", .9)
    m.at(.8, 1.35, 7.4, -QUART); m.valve(.15); m.home(); m.pipe([(.93, .05, 7.4), (.93, 2.5, 7.4)], .045, "rust", 1.2)
    m.on(1.05, 1.4, 4.0, 3); m.box((0, 0, .09), (.5, .7, .18), "steel"); m.box((0, 0, .185), (.44, .64, .01), "green"); m.plate((0, .08, .192), .2, .24, "s_hv"); m.tube([(-.1, .35, .09), (-.1, 1.38, .09)], .02, "galv", 6)
    P.add("GalleryA", m)
    m = M(62)                                                                    # the dead end on the west (the voice): a shut steel door, chained
    m.room(-9.85, -1.35, 6.95, 9.05, 0, H, "gallery", [("e", 8.0, 2.1, 2.45, 0)], floor="conc", ceil="conc_dark", step=2.2)
    m.home(); m.pipe([(-9.8, 2.5, 8.85), (-1.4, 2.5, 8.85)], .07, "galv", 2.5, (0, .3, 0))
    m.on(-5.4, H, 8.0).tubelight(1.1, "white")
    m.on(-9.85, 0, 8.0, 1); m.box((0, 1.1, .01), (1.2, 2.2, .02), "void"); m.frame(1.1, 2.15, .1, .1); m.at(-9.83, 0, 8.55, QUART); m.leaf(1.1, 2.12, "rust")
    m.chain([(-9.74, 1.35, 7.5), (-9.72, 1.2, 8.0), (-9.74, 1.35, 8.5)], .035); m.chain([(-9.74, 1.0, 7.5), (-9.72, 1.12, 8.0), (-9.74, 1.0, 8.5)], .035)
    m.on(-9.84, 2.45, 8.0, 1).sign("s_sealed", 1.1)
    m.home(); m.heap((-7.6, 0, 7.35), (1.4, .5, .6), 16, "conc", "brick", .35); m.on(-8.6, 0, 8.7); drum(m, pan="steel"); P.solid((-8.6, .44, 8.72), (.6, .88, .6))
    P.add("GalleryWest", m)
    m = M(63)                                                                    # east
    m.room(1.35, 13.05, 10.95, 13.05, 0, H, "gallery", [("w", 12.0, 2.1, 2.45, 0), ("s", 12.0, 2.1, 2.45, .3)], floor="conc", ceil="conc_dark", step=2.2)
    m.home(); gutter(m, (1.4, 12.0), (12.0, 12.0))
    m.pipe([(1.4, 2.5, 11.15), (12.95, 2.5, 11.15)], .07, "rust", 2.5, (0, .3, 0)); m.pipe([(1.4, 2.56, 11.33), (12.95, 2.56, 11.33)], .04, "galv", 3, (0, .24, 0))
    m.on(6.0, H, 12.0).tubelight(1.1, "lamp_on"); m.on(9.6, H, 12.0).tubelight(1.1, "white")
    m.on(13.04, 1.8, 12.0, 3).sign("s_chamber_r", .9)
    for x in (4.0, 8.2):
        m.home(); m.box((x, 1.4, 11.0), (.3, 2.8, .1), "conc"); m.box((x, 1.4, 13.0), (.3, 2.8, .1), "conc"); m.box((x, 2.73, 12.0), (.3, .14, 2.1), "conc")
    m.on(3.0, .0, 10.98); m.box((0, 1.35, .06), (.9, 1.1, .12), "steel"); m.plate((0, 1.35, .125), .8, .4, "switches"); m.plate((-.2, 1.72, .125), .24, .24, "dial_p"); m.plate((.2, 1.72, .125), .24, .24, "dial_a"); m.tube([(.3, 1.9, .06), (.3, 2.5, .06)], .025, "galv", 6)
    P.add("GalleryB", m)
    m = M(64)                                                                    # north again, to the chamber
    m.room(10.95, 13.05, 13.35, 23.85, 0, H, "gallery", [("n", 12.0, 2.1, 2.45, 0), ("e", 18.35, 1.4, 2.3, .3), ("s", 12.0, 2.1, 2.7, .3)], floor="conc", ceil="conc_dark", step=2.2)
    gutter(m, (12.0, 13.4), (12.0, 23.6))
    m.home(); m.pipe([(11.15, 2.5, 13.4), (11.15, 2.5, 23.8)], .07, "rust", 2.5, (0, .3, 0))
    m.on(12.0, H, 19.0).tubelight(1.1, "lamp_on"); m.on(12, H, 15.2).tubelight(1.1, "white")
    m.on(13.05, 0, 18.35, 3).frame(1.4, 2.3); m.on(13.04, 2.5, 18.35, 3).sign("s_pump", .95)
    m.on(10.96, 1.75, 16.4, 1).sign("s_chamber_l", .75)
    m.home()
    for z in (15.0, 21.4):
        m.box((11.0, 1.4, z), (.1, 2.8, .3), "conc"); m.box((13.0, 1.4, z), (.1, 2.8, .3), "conc"); m.box((12.0, 2.73, z), (2.1, .14, .3), "conc")
    P.add("GalleryC", m)
    m = M(65)                                                                    # the pump room on the east: why the galleries are here
    m.room(13.35, 19.85, 16.95, 19.05, 0, H, "gallery", [("w", 18.35, 1.4, 2.3, 0)], floor="conc_dark", ceil="conc_dark", step=2.2)
    m.on(16.5, H, 18.0).tubelight(1.1, "white")
    m.on(17.6, 0, 17.5)
    m.box((0, .1, 0), (2.2, .2, .8), "conc"); m.tube([(-.9, .55, 0), (.1, .55, 0)], .3, "green", 14); m.tube([(.1, .55, 0), (.3, .55, 0)], .12, "steel_dark", 8); m.tube([(.3, .55, 0), (.72, .55, 0)], .36, "rust", 14)
    m.tube([(.5, .85, 0), (.5, 2.79, 0)], .1, "rust", 9); m.tube([(.7, .55, 0), (1.5, .55, 0), (1.5, .55, -.5)], .1, "rust", 9); m.at(18.1, 1.5, 17.62); m.valve(.2); m.on(17.0, .95, 17.5); m.box((0, 0, 0), (.3, .22, .2), "steel_dark"); m.plate((0, 0, .102), .2, .2, "dial_p")
    P.solid((17.6, .5, 17.5), (2.2, 1.0, .8))
    m.on(19.5, 0, 18.7); drum(m); P.solid((19.5, .44, 18.7), (.6, .88, .6))
    m.at(14.4, 0, 17.3, .2); crate(m, .7, .55, .5); P.solid((14.4, .28, 17.3), (.75, .55, .6))
    P.add("PumpRoom", m)
    # ---- the chamber: old stone, the town's concrete only in its front wall
    m = M(66)
    m.room(4.15, 19.85, 24.15, 39.8, 0, 5.0, "stone", [("w", 30.0, 2.1, 1.95, .3), ("s", 12.0, 4.0, 4.0, 0)], floor="flag", ceil="stone_dark", skip="n", course=.62, length=(.9, 1.9), out=.07)
    m.sh = lambda p: min(1.0, .62 + .5 * max(0, p.y))
    m.wall((4.15, 0, 24.15), X, 15.7, 5.0, Z, [(.3, "conc_dark"), (99, "conc")], [(6.8, 8.9, -.01, 2.7)])
    m.sh = None
    m.home()
    for x in (6.1, 17.9):                                                          # shallow piers and the ribs they carry
        for z in (24.25, 39.6):
            m.box((x, 2.4, z), (.9, 4.8, .3), "stone_dark")
        m.box((x, 4.8, 31.95), (.8, .4, 15.6), "stone_dark")
    for z in (28.0, 35.6):
        m.box((12, 4.86, z), (15.7, .28, .7), "stone_dark")
        for x in (4.25, 19.75):
            m.box((x, 2.4, z), (.24, 4.8, .8), "stone_dark")
    # the doorway's jambs and head
    for s in (-1, 1):
        m.stones((12 + s * 2.3 - .32, 0, 39.72), X, .64, 4.35, -Z, .7, (.64, .64), out=.12); m.box((12 + s * 2.3, 2.17, 39.78), (.64, 4.35, .14), "stone_dark")
        m.box((12 + s * 1.98, 2.05, 40.02), (.08, 4.1, .6), "stone_dark")
    m.stones((9.38, 4.02, 39.7), X, 5.24, .62, -Z, .62, (.6, .9), out=.14); m.box((12, 4.34, 39.8), (5.24, .64, .2), "stone_dark")
    m.box((12, -.03, 40.08), (4.0, .06, .62), "stone_dark")                          # its sill, its soffit
    m.box((12, 4.2, 40.08), (4.0, .3, .62), "stone_dark")
    # the hanging lamp; the chain from the hoist up the wall, over two pulleys and down to the slab
    m.tube([(12, 5.0, 32), (12, 4.35, 32)], .01, "black", 4); m.tube([(12, 4.35, 32), (12, 4.2, 32)], .2, "steel_dark", 10); m.ball((12, 4.17, 32), .11, "lamp_on", 8, 5)
    ch = [(19.35, 1.2, 33.0), (19.35, 4.55, 33.0), (19.3, 4.55, 39.3), (13.0, 4.55, 39.3), (13.0, 3.95, 39.45)]
    m.chain(ch, .05)
    for p, pl in (((19.35, 4.55, 33.0), "yz"), ((19.3, 4.55, 39.3), "xy"), ((13.0, 4.55, 39.3), "xy")):
        m.ring(p, .13, .035, "rust", 12, pl); m.tube([V(p), V((p[0], 5.0, p[2]))], .025, "black", 5)
    m.on(19.77, 2.15, 33.0, 3).sign("s_hoist", 1.0, backing="steel_dark")
    m.home(); m.heap((5.0, 0, 38.9), (1.6, .8, 1.5), 18, "stone", "stone_dark", .5); m.heap((19.1, 0, 25.0), (1.3, .7, 1.4), 16, "stone", "stone_dark", .45)
    panel(m, (4.235, 2.6, 37.0), 1, .8, .8); panel(m, (19.765, 2.4, 28.0), 3, 1.0, 1.0)
    for p in ((9.0, 36.0), (15.5, 35.0), (13.0, 30.5)):
        frag(m, p)
    P.add("Chamber", m)
    # ---- the broken wall and the drain behind it
    m = M(67)
    m.room(-3.85, 3.85, 28.95, 31.05, 0, 2.0, "drain", [("e", 30.0, 2.1, 1.95, 0)], floor="conc_dark", ceil=None, step=1.6)
    # its ceiling, open over the ladder: a shaft of brick up to the manhole house in the yard, daylight at the top of it
    sx, sz0, sz1, top = -2.95, 29.52, 30.48, 7.4
    m.cells((-3.85, 2.0, 28.95), X, Z, [0, sx + 3.85, 2.8, 4.8, 7.7], [0, sz0 - 28.95, sz1 - 28.95, 2.1], -Y, "conc_dark", [(-.01, sx + 3.85, sz0 - 28.95, sz1 - 28.95)])
    hs = [0, 1.2, 2.4, 3.6, 4.6, top - 2.0]
    m.sh = lambda p: min(1.25, .55 + .13 * max(0.0, p.y - 2.0))
    m.cells((-3.85, 2.0, sz0), Z, Y, [0, sz1 - sz0], hs, X, "brick"); m.cells((sx, 2.0, sz0), Z, Y, [0, sz1 - sz0], hs, -X, "brick")
    m.cells((-3.85, 2.0, sz0), X, Y, [0, sx + 3.85], hs, Z, "brick"); m.cells((-3.85, 2.0, sz1), X, Y, [0, sx + 3.85], hs, -Z, "brick")
    m.sh = None
    m.face([(-3.85, top, sz0), (sx, top, sz0), (sx, top, sz1), (-3.85, top, sz1)], "lamp_cold", None, (0, -1, 0))
    for i in range(5):
        m.box((-3.85 + (i + .5) * .18, top - .12, 30.0), (.035, .05, .96), "rust")
    for s in (-1, 1):                                                              # a frame of old iron round the hole
        m.box((-3.4, 1.98, 30 + s * .5), (.95, .07, .06), "rust")
    m.box((sx + .03, 1.98, 30.0), (.06, .07, 1.06), "rust")
    m.home()
    for s in (-1, 1):                                                              # the hole's torn edge
        for i in range(9):
            m.chunk((4.2 + m.r.uniform(-.1, .1), .15 + i * .22, 30 + s * (1.05 + m.r.uniform(-.06, .1))), (.42, .3, .34), "stone", .3)
    for i in range(8):
        m.chunk((4.2, 2.0 + m.r.uniform(-.05, .1), 29.0 + i * .29), (.4, .28, .36), "stone", .3)
    m.heap((4.95, 0, 28.75), (1.1, .5, .8), 14, "stone", "stone_dark", .32); m.heap((4.9, 0, 31.3), (1.1, .55, .8), 14, "stone", "stone_dark", .32)
    for x in (2.6, .2, -2.2):
        m.lumber((x, 0, 29.05), (x, 1.88, 29.05), .14, .14); m.lumber((x, 0, 30.95), (x, 1.88, 30.95), .14, .14); m.lumber((x, 1.92, 28.97), (x, 1.92, 31.03), .16, .14)
    ladder(m, (-3.82, 0, 30.0), 1, 7.2, "red")
    m.on(-3.0, 1.45, 28.96, 0).sign("s_surface_r", .5)
    m.on(3.0, 1.35, 31.04, 2).sign("s_surface_r", .6)
    P.add("Crawlway", m)
    P.save()


def gutter(m, a, b):
    """a gutter with a grating in the floor from a to b (x, z)"""
    m.home()
    along_x = abs(a[0] - b[0]) > abs(a[1] - b[1])
    l = abs(a[0] - b[0]) + abs(a[1] - b[1])
    c = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2)
    m.box((c[0], .006, c[1]), (l, .008, .24) if along_x else (.24, .008, l), "black")
    n = int(l / .32)
    for i in range(n):
        t = (i + .5) / n
        m.box((a[0] + (b[0] - a[0]) * t, .012, a[1] + (b[1] - a[1]) * t), (.17, .008, .22) if along_x else (.22, .008, .17), "rust")


def ladder(m, at, facing, h, pan="rust"):
    m.on(at[0], at[1], at[2], facing)
    for s in (-1, 1):
        m.tube([(s * .22, 0, .1), (s * .22, h, .1)], .02, pan, 6)
    for i in range(int(h / .3)):
        m.tube([(-.22, .2 + i * .3, .1), (.22, .2 + i * .3, .1)], .015, pan, 5)


def panel(m, at, facing, w, h):
    """a smooth slab let into rough blocks, standing as far out as they do: a sign is cut into it (its face is at `at`)"""
    m.on(*at, facing); m.box((0, 0, -.06), (w, h, .12), "stone"); m.box((0, 0, -.07), (w + .16, h + .16, .12), "stone_dark"); m.home()


def frag(m, p):
    """a piece of carved stone on the floor, half of a ring still on it"""
    x, z = p
    a = m.r.uniform(0, 6)
    m.at(x, .0, z, a)
    m.box((0, .13, 0), (.62, .26, .46), "stone", bevel=.05)
    for i in range(6):
        t = math.pi * (i + .5) / 6
        m.box((math.cos(t) * .17, .265, math.sin(t) * .17 - .08), (.07, .012, .05), "joint")
    m.chunk((.5, .07, .2), (.24, .15, .2), "stone")


# ------------------------------------------------------------------ Chapter 16: the ancient passage, the great chamber, the tunnel out (U frame)
def deep():
    from make_places import crate, desk_lamp
    P = Place("deep")
    m = M(71)
    H = 3.15
    m.room(10.0, 14.0, 40.35, 61.8, 0, H, "stone", [("e", 51.4, 6.4, 2.75, .3)], floor="flag", ceil="stone_dark", skip="ns", course=.52, length=(.8, 1.5))
    m.home()
    for z in (42.6, 46.2, 56.4, 60.0):
        for s in (-1, 1):
            m.box((12 + s * 1.92, 1.4, z), (.2, 2.8, .7), "stone_dark"); m.box((12 + s * 1.86, .2, z), (.34, .4, .86), "stone")
            m.face([(12 + s * 1.84, 2.3, z - .3), (12 + s * 1.84, 2.3, z + .3), (12 + s * 1.2, 3.0, z + .3), (12 + s * 1.2, 3.0, z - .3)], "stone_dark", None, (-s, -1, 0))
            for q in (-.3, .3):
                m.face([(12 + s * 1.84, 2.3, z + q), (12 + s * 1.2, 3.0, z + q), (12 + s * 1.84, 3.0, z + q)], "stone_dark", None, (0, 0, q))
        m.box((12, 3.05, z), (4.0, .22, .6), "stone_dark")
    m.tube([(12, H, 50), (12, 2.75, 50)], .008, "black", 4); m.tube([(12, 2.75, 50), (12, 2.66, 50)], .13, "steel_dark", 9); m.ball((12, 2.63, 50), .07, "lamp_on", 7, 5)
    m.box((12, 3.65, 40.42), (4.4, 1.04, .12), "stone_dark")                          # (the wall over its mouth, inside the taller doorway)
    P.add("Passage", m)
    m = M(72)
    m.room(14.3, 21.85, 47.15, 54.85, 0, H, "stone", [("w", 51.4, 6.4, 2.75, 0)], floor="flag", ceil="stone_dark", course=.52, length=(.8, 1.5))
    m.home(); m.heap((20.7, 0, 53.8), (2.0, 1.4, 1.8), 30, "stone", "stone_dark", .7); m.heap((20.8, 0, 48.0), (1.8, .9, 1.5), 20, "stone", "stone_dark", .55)
    for z in (49.5, 52.6):
        m.box((18, 3.06, z), (7.6, .2, .6), "stone_dark")
    P.add("Pocket", m)
    # ---- the great chamber
    m = M(73)
    G = 8.95
    x0, x1, z0, z1 = -5.8, 29.8, 62.2, 95.8
    for side in "nswe":                                                            # (a mesh for each side: a mesh is lit by eight lights at most)
        m.room(x0, x1, z0, z1, 0, G, "stone", [("n", 12.0, 4.0, H, .4)] if side == "n" else [("e", 70.0, 2.6, 2.8, .4)] if side == "e" else [],
               floor=None, ceil=None, skip="nswe".replace(side, ""), course=.95, length=(1.5, 3.0), out=.09)
        for at, f, w in {"w": (((-5.695, 3.0, 70.0), 1, 1.6), ((-5.695, 2.4, 80.0), 1, 1.2), ((-5.695, 3.4, 90.0), 1, 1.8)), "e": (((29.695, 3.0, 80.0), 3, 1.4), ((29.695, 3.4, 90.0), 3, 1.6)),
                         "s": (((2.0, 3.0, 95.695), 2, 1.4), ((22.0, 3.0, 95.695), 2, 1.4))}.get(side, ()):
            panel(m, at, f, w, w)
        P.add("Great_" + side, m)
        m = M(74 + ord(side))
    for i in range(2):                                                             # floor and ceiling in halves
        m = M(80 + i)
        a, b = (x0, 12.0) if i == 0 else (12.0, x1)
        for j in range(12):
            m.t = m.r.uniform(.75, 1.0)
            za, zb = z0 + (z1 - z0) * j / 12, z0 + (z1 - z0) * (j + 1) / 12
            m.cells((a, 0, za), X, Z, [(b - a) * k / 8 for k in range(9)], [0, zb - za], Y, "flag")
        m.t = .7
        m.cells((a, G, z0), X, Z, [(b - a) * k / 5 for k in range(6)], [(z1 - z0) * k / 8 for k in range(9)], -Y, "stone_dark")
        m.t = .9
        for z in (67.0, 77.0, 86.0):
            m.box(((a + b) / 2, G - .25, z), (b - a, .5, 1.1), "stone_dark")
        m.box(((1.0 if i == 0 else 23.0), G - .22, (z0 + z1) / 2), (1.1, .44, z1 - z0), "stone_dark")
        m.t = 1
        for p in ((0, 80), (12, 70)) if i == 0 else ((24, 80),):                   # the cracks in the vault the cold light comes through
            for k in range(6):
                q = m.r.uniform(-.5, .5)
                m.at(p[0] + q * 1.2 + k * .1, G - .035, p[1] - 1.6 + k * .62, m.r.uniform(-.5, .5)); m.box((0, 0, 0), (.1 + .1 * m.r.random(), .05, .75), "lamp_cold")
        m.home()
        P.add("GreatFloor%d" % i, m)
    # the structure: a block of the old people's masonry, open in the middle (the frame and the seal are models of their own)
    m = M(90)
    big = dict(course=.95, length=(1.4, 2.4), out=.1)
    for a in (3.0, 16.0):
        m.stones((a, 0, 84.0), X, 5.0, 7.0, -Z, **big); m.stones((a, 0, 92.0), X, 5.0, 7.0, Z, **big)
    m.stones((8.0, 5.0, 84.0), X, 8.0, 2.0, -Z, **big); m.stones((8.0, 0, 92.4), X, 8.0, 7.0, Z, **big)
    m.stones((3.0, 0, 84.0), Z, 8.0, 7.0, -X, **big); m.stones((21.0, 0, 84.0), Z, 8.0, 7.0, X, **big)
    m.home(); m.box((12, 7.12, 88.1), (18.6, .3, 9.0), "stone_dark")
    for s in (-1, 1):                                                              # inside: stone for two metres, then the dark
        for za, zb, mt in ((84.0, 85.6, "stone_dark"), (85.6, 91.95, "void")):
            m.face([(12 + s * 4.0, 0, za), (12 + s * 4.0, 0, zb), (12 + s * 4.0, 5.0, zb), (12 + s * 4.0, 5.0, za)], mt, None, (-s, 0, 0))
    for za, zb, mt in ((84.0, 85.6, "stone_dark"), (85.6, 91.95, "void")):
        m.face([(8, 5, za), (16, 5, za), (16, 5, zb), (8, 5, zb)], mt, None, (0, -1, 0))
    m.face([(8, .012, 85.6), (16, .012, 85.6), (16, .012, 91.95), (8, .012, 91.95)], "void", None, (0, 1, 0))
    m.face([(8, 0, 91.95), (16, 0, 91.95), (16, 5, 91.95), (8, 5, 91.95)], "void", None, (0, 0, -1))
    panel(m, (12.0, 5.95, 83.705), 2, 1.8, 1.7)
    for s in (-1, 1):                                                              # a stepped foot
        m.box((12 + s * 6.5, .2, 83.85), (5.2, .4, .5), "stone_dark")
    P.add("Structure", m)
    # channels in the floor: from the two levers to the wheel, from the wheel to the seal (they light as each is worked)
    for nm, pts in (("LineA", ((-2.5, 74.0), (5.0, 74.0), (5.0, 80.4), (11.3, 80.4))), ("LineB", ((26.5, 74.0), (19.0, 74.0), (19.0, 80.4), (12.7, 80.4))), ("LineC", ((12.0, 81.1), (12.0, 84.6)))):
        m = M(91)
        for a, b in zip(pts, pts[1:]):
            c = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2)
            lx, lz = abs(a[0] - b[0]), abs(a[1] - b[1])
            m.box((c[0], .005, c[1]), (lx + .34, .01, lz + .34), "joint"); m.box((c[0], .011, c[1]), (lx + .12, .008, lz + .12), "line_" + nm[-1].lower())
        P.add(nm, m)
    # what lies about: broken seals, the iron box of records on its stone table, a surveyor's lamp
    m = M(92)
    m.at(8.3, 0, 82.3, .3); disc(m, .85, .24); m.at(8.95, .62, 82.75, .3, -1.05); disc(m, .8, .2)
    m.home(); m.heap((7.5, 0, 82.7), (1.3, .5, 1.0), 14, "stone", "stone_dark", .32)
    P.solid((8.5, .3, 82.5), (1.7, .6, 1.2))
    m.on(26.0, 0, 92.2, 2)
    m.box((0, .36, 0), (1.5, .72, .6), "stone_dark"); m.box((0, .78, 0), (1.9, .14, .9), "stone"); P.solid((26.0, .42, 92.2), (1.9, .85, .9))
    m.box((.35, .97, -.05), (.7, .24, .42), "rust"); m.box((.35, 1.1, -.05), (.62, .02, .34), "void")
    for i in range(4):
        m.tube([(.05 + i * .2, .86, .17), (.05 + i * .2, 1.09, .17)], .012, "black", 4)
    m.box((.35, 1.28, -.3), (.7, .42, .05), "rust")
    m.at(26.45, .858, 91.95, pi + .15); m.plate((0, 0, 0), .42, .315, "old_page", (0, 1, 0), 0, (0, 0, -1)); m.at(26.75, .861, 92.3, pi - .5); m.plate((0, 0, 0), .36, .27, "old_page", (0, 1, 0), 0, (0, 0, -1))
    m.at(25.55, 1.115, 92.25, pi + .2); m.plate((0, 0, 0), .4, .3, "old_page", (0, 1, 0), 0, (0, 0, -1))
    m.at(25.0, .85, 92.4, 2.6); candle(m)
    P.add("Relics", m)
    # ---- the way out: a concrete tunnel the town drove into the chamber, its board, its door
    m = M(93)
    m.room(30.2, 44.05, 68.75, 71.25, 0, 2.8, "damp", [("w", 70.0, 2.5, 2.8, 0)], floor="conc_dark", ceil="damp", step=2.4)
    m.home()
    for x in (33.0, 36.0, 39.0, 42.0):
        for s in (-1, 1):
            m.box((x, 1.4, 70 + s * 1.2), (.3, 2.8, .1), "conc")
        m.box((x, 2.73, 70), (.3, .14, 2.5), "conc")
    m.pipe([(30.3, 2.5, 71.03), (43.9, 2.5, 71.03)], .07, "galv", 3.0, (0, .3, 0))
    for x in (34.4, 40.6):
        m.on(x, 2.1, 68.77).bulkhead("lamp_on")
    m.on(44.05, 0, 70.0, 3); m.box((0, 1.12, .01), (1.3, 2.24, .02), "lamp_cold"); m.frame(1.2, 2.2, .12, .14)
    m.at(43.98, .03, 69.4, -QUART); m.leaf(1.17, 2.13, "rust", .07); m.at(43.93, 1.1, 70.25, -QUART); m.valve(.17, "red")
    m.on(44.0, 2.5, 70.0, 3).sign("s_exit", .6)
    P.add("OuterTunnel", m)
    m = M(94)
    m.on(29.8, 0, 70.0, 3).frame(2.6, 2.8, .3, .3, "conc")
    m.on(29.68, 2.0, 72.4, 3).sign("s_tunnel", 1.7); m.on(29.7, 2.55, 72.4, 3).bulkhead("lamp_on")
    m.at(28.9, 0, 67.2, .4); crate(m, .8, .6, .6); P.solid((28.9, .3, 67.2), (.9, .6, .8))
    P.add("TunnelMouth", m)
    P.save()


def disc(m, r, t):
    """a stone seal, cracked across, the sign cut in its face"""
    for h, s in ((0, 1), (1, -1)):
        n = 9
        pts = [(math.cos(pi * i / n) * r, math.sin(pi * i / n) * r * s) for i in range(n + 1)]
        off = V((.02 * s, .015 * h, .03 * s))
        top = [V((x, t, z)) + off for x, z in pts]
        bot = [V((x, 0, z)) + off for x, z in pts]
        m.t = .95 - .12 * h
        m.face(top, "stone", None, (0, 1, 0)); m.face(bot, "stone_dark", None, (0, -1, 0))
        for i in range(n):
            q = [bot[i], bot[i + 1], top[i + 1], top[i]]
            m.face(q, "stone_dark", None, (pts[i][0] + pts[i + 1][0], 0, pts[i][1] + pts[i + 1][1]))
        m.face([bot[0], bot[-1], top[-1], top[0]], "stone_dark", None, (0, 0, -s))
    m.t = 1
    for i in range(18):
        a = math.tau * i / 18
        m0 = m.m
        m.m = m0 @ __import__("mathutils").Matrix.Translation((math.cos(a) * r * .68, t + .012, math.sin(a) * r * .68)) @ __import__("mathutils").Matrix.Rotation(-a, 4, "Y")
        m.box((0, 0, 0), (.06, .012, r * .2), "joint")
        m.m = m0
    m.box((0, t + .012, 0), (.06, .012, r * 1.5), "joint")
    for s in (-1, 1):
        m0 = m.m
        m.m = m0 @ __import__("mathutils").Matrix.Translation((s * r * .22, t + .012, -r * .4)) @ __import__("mathutils").Matrix.Rotation(s * .8, 4, "Y")
        m.box((0, 0, 0), (r * .6, .012, .06), "joint")
        m.m = m0


def candle(m):
    m.tube([(0, 0, 0), (0, .02, 0)], .06, "rust", 9); m.tube([(0, .02, 0), (0, .12, 0)], .022, "bone", 7)


# ------------------------------------------------------------------ parts on their own (origin on the floor unless said, front to +z)
def parts():
    P = Place("gate_winch")                                                       # Chapter 14: beside the checkpoint gate, its crank gone
    m = M(101)
    m.box((0, .05, -.1), (.95, .1, .7), "conc_dark")
    for s in (-1, 1):
        m.box((s * .36, .62, -.12), (.06, 1.1, .42), "yellow"); m.box((s * .36, .16, .13), (.1, .12, .1), "yellow")
        m.tube([(s * .33, .95, -.1), (s * .42, .95, -.1)], .1, "steel_dark", 10)
    m.box((0, .3, -.12), (.68, .06, .3), "yellow"); m.box((0, 1.19, -.12), (.84, .05, .46), "yellow")
    m.tube([(-.33, .66, -.02), (.33, .66, -.02)], .03, "galv", 7)
    # the gear on the front with the square socket the crank goes on, the arrow plate, the board above
    m.box((.0, .92, .12), (.62, .46, .05), "steel_dark", bevel=.01)
    m.plate((-.17, .92, .1465), .24, .24, "s_turn")
    m.tube([(.16, .92, .13), (.16, .92, .19)], .06, "galv", 12); m.box((.16, .92, .2), (.05, .05, .06), "brass")
    m.tube([(-.27, .3, -.35), (-.27, 3.0, -.35)], .045, "yellow", 8); m.tube([(.27, .3, -.35), (.27, 3.0, -.35)], .045, "yellow", 8)
    m.box((0, 3.0, -.33), (.7, .1, .12), "yellow")
    m.at(0, 1.72, -.28); m.sign("s_winch", 1.15)
    m.on(0, 2.25, -.28).bulkhead("lamp_em")
    m.home(); m.ring((0, 2.85, -.33), .12, .03, "rust", 12, "yz")
    # the chain: from the drum up over the pulley, along the wall top to the gate (which stands to its right when you face it)
    m.chain([(0, 1.2, -.345), (0, 2.85, -.345)], .035); m.chain([(-.02, 2.97, -.33), (.95, 2.97, -.3)], .035)
    m.ring((.95, 2.9, -.3), .09, .025, "rust", 10); m.chain([(1.02, 2.88, -.3), (1.06, 1.75, -.3)], .035)
    m.box((1.06, 1.6, -.3), (.18, .34, .16), "rust", bevel=.02)
    m.box((0, .06, .26), (.95, .02, .05), "yellow")
    P.add("Body", m)
    m = M(102)
    m.tube([(-.3, 0, 0), (.3, 0, 0)], .13, "rust", 14)
    for i in range(7):
        m.tube([(-.24 + i * .08 - .025, 0, 0), (-.24 + i * .08 + .025, 0, 0)], .165, "steel_dark", 12)
    for s in (-1, 1):
        m.tube([(s * .29, 0, 0), (s * .32, 0, 0)], .2, "rust", 14)
        for i in range(8):
            a = i * math.tau / 8
            m.box((s * .305, math.cos(a) * .2, math.sin(a) * .2), (.03, .05, .05), "rust")
    P.add("Drum", m, (0, .95, -.12))
    m = M(103); crank(m); P.add("Crank", m, (.16, .92, .22))
    P.solid((0, .62, -.1), (.95, 1.24, .6))
    P.save()

    P = Place("slab_hoist")                                                       # Chapter 14 below: the chain hoist that takes the weight of the slab
    m = M(104)
    m.box((0, .06, 0), (1.1, .12, .8), "stone_dark")
    for s in (-1, 1):
        m.box((s * .38, .75, -.05), (.08, 1.3, .4), "steel_dark"); m.box((s * .38, .16, .2), (.12, .1, .16), "rust")
        m.lumber((s * .38, .15, .26), (s * .38, 1.1, .05), .07, .07, "steel_dark")
    m.box((0, 1.42, -.05), (.92, .07, .44), "steel_dark")
    m.box((.56, 1.0, -.05), (.26, .5, .1), "yellow"); m.at(.565, 1.42, -.0); m.plate((0, -.42, .002), .24, .24, "s_turn")
    P.add("Body", m)
    m = M(105)
    m.tube([(-.34, 0, 0), (.34, 0, 0)], .16, "rust", 14); m.chain([(-.24, .19, 0), (.24, .19, 0)], .04); m.chain([(-.24, -.19, 0), (.24, -.19, 0)], .04); m.chain([(-.24, 0, .19), (.24, 0, .19)], .04)
    P.add("Drum", m, (0, 1.05, -.05))
    m = M(106)
    wheel(m, .42)
    P.add("Wheel", m, (0, 1.05, .28))
    m = M(107); m.tube([(0, 1.05, -.05), (0, 1.05, .28)], .035, "galv", 8); P.add("Shaft", m)
    P.solid((0, .75, 0), (1.05, 1.5, .8))
    P.save()

    for nm, whl in (("old_lever", False), ("old_wheel", True)):                      # Chapter 16: what the old people worked the seal with
        P = Place(nm)
        m = M(108)
        m.box((0, .12, 0), (1.15, .24, 1.15), "stone_dark", bevel=.05)
        m.stones((-.42, .24, .42), X, .84, .7, Z, .35, (.42, .42), out=.03); m.stones((-.42, .24, -.42), X, .84, .7, -Z, .35, (.42, .42), out=.03)
        m.stones((-.42, .24, -.42), Z, .84, .7, -X, .35, (.42, .42), out=.03); m.stones((.42, .24, -.42), Z, .84, .7, X, .35, (.42, .42), out=.03)
        m.box((0, 1.0, 0), (1.05, .14, 1.05), "stone", bevel=.04)
        for i in range(3):
            m.tube([(-.24 + i * .24, .62, .44), (-.24 + i * .24, .62, .462)], .085, "joint", 10)
        m.chain([(-.3, .3, -.58), (-.3, .06, -.62), (-.3, .03, -.9)], .04); m.chain([(.3, .3, -.58), (.3, .06, -.62), (.3, .03, -.9)], .04)
        if not whl:
            for s in (-1, 1):                                                        # the slotted rack the lever moves in
                n = 9
                pts = [V((s * .09, 1.07 + math.sin(pi * i / n) * .3, -math.cos(pi * i / n) * .42)) for i in range(n + 1)]
                for a, b in zip(pts, pts[1:]):
                    m.lumber(a, b, .05, .07, "rust")
                m.box((s * .1, 1.09, 0), (.08, .06, .9), "rust")
            m.tube([(-.18, 1.16, 0), (.18, 1.16, 0)], .05, "brass", 9)
        else:
            m.box((0, 1.42, -.1), (.34, .79, .3), "stone_dark", bevel=.03); m.tube([(0, 1.7, -.1), (0, 1.7, .16)], .09, "rust", 10)      # (high enough for the grip to go round clear of the stone)
        P.add("Body", m)
        for i in range(3):
            m = M(109); m.tube([(0, 0, 0), (0, 0, .03)], .055, "steel_dark", 10); P.add("Rune%d" % (i + 1), m, (-.24 + i * .24, .62, .455))
        if not whl:
            m = M(110); m.box((0, .42, 0), (.075, .84, .06), "rust"); m.tube([(0, .8, 0), (0, .98, 0)], .035, "brass", 8); m.tube([(-.19, .93, 0), (.19, .93, 0)], .032, "wood", 8); m.ball((0, 1.0, 0), .05, "brass", 8, 6)
            P.add("Lever", m, (0, 1.16, 0))
        else:
            m = M(111); wheel(m, .52, 6); P.add("Wheel", m, (0, 1.7, .2))
        P.solid((0, .55, 0), (1.05, 1.1, 1.05))
        P.save()

    P = Place("beam")                                                             # the fallen girder (centred, along z)
    m = M(112)
    for s in (-1, 1):
        m.box((0, s * .17, 0), (.3, .04, 3.4), "rust")
        for i in range(9):
            for x in (-.1, .1):
                m.ball((x, s * .195, -1.5 + i * .375), .018, "rust", 5, 3)
    m.box((0, 0, 0), (.04, .34, 3.4), "rust")
    for z in (-1.1, 0, 1.1):
        for s in (-1, 1):
            m.box((s * .08, 0, z), (.13, .32, .03), "rust")
    P.add("Beam", m); P.save()

    P = Place("rubble_plug")                                                      # what comes down in the mouth of the chamber (centred like its collider, 2.6 x 3.2 x 1.2)
    m = M(113)
    for i in range(5):
        m.chunk((m.r.uniform(-.25, .25), -1.35 + i * .66, m.r.uniform(-.1, .1)), (2.9, .9, 1.25), "stone" if i % 2 else "conc", .12, .06)
    for i in range(70):
        y = m.r.uniform(-1.5, 1.35)
        k = (1.6 - y) / 3.2
        m.chunk((m.r.uniform(-1.45, 1.45), y, m.r.choice([-1, 1]) * (.55 + k * m.r.uniform(.0, .7))), (m.r.uniform(.35, .85), m.r.uniform(.25, .55), m.r.uniform(.3, .6)), m.r.choice(["conc", "stone", "stone", "brick"]), .7)
    m.heap((0, -1.6, 1.2), (3.4, .6, 1.4), 22, "stone", "conc", .4); m.heap((0, -1.6, -1.1), (2.6, .5, 1.0), 14, "conc", "stone", .35)
    m.lumber((-1.1, -1.4, .9), (.7, 1.2, .75), .16, .16); m.lumber((1.2, -1.5, .95), (.3, .6, .9), .14, .14)
    P.add("Rubble", m); P.save()

    P = Place("rubble_hole")                                                      # Chapter 16: the same fall dug through, a low hole on the right (origin on the floor at x 12, z of the fall)
    m = M(114)
    for i in range(5):
        m.chunk((-.78 + m.r.uniform(-.05, .03), .3 + i * .6, 0), (1.12, .75, 1.4), "conc" if i % 2 else "stone", .1, .05)
    for i in range(3):
        m.chunk((.6, 1.72 + i * .52, 0), (1.7, .66, 1.4), "stone" if i % 2 else "conc", .06, .05)
    m.lumber((-.35, 1.43, -.62), (1.5, 1.43, -.62), .16, .18); m.lumber((-.35, 1.43, .62), (1.5, 1.43, .62), .16, .18)
    for z in (-.62, .62):
        m.lumber((1.27, 0, z), (1.27, 1.36, z), .14, .14); m.lumber((-.14, 0, z), (-.14, 1.36, z), .12, .14)
    for i in range(5):                                                             # (closes the sides, so nothing shows past the fall)
        m.chunk((1.62, .3 + i * .6, .1), (.75, .75, 1.3), "stone", .1, .06); m.chunk((-1.55, .3 + i * .6, .1), (.7, .75, 1.3), "conc", .1, .06)
    for i in range(44):
        s = m.r.choice([-1, 1]); x = m.r.uniform(-1.5, 1.6); y = m.r.uniform(.1, 2.8)
        if -.3 < x < 1.45 and y < 1.65:
            continue
        m.chunk((x, y, s * m.r.uniform(.65, .95)), (m.r.uniform(.3, .75), m.r.uniform(.22, .5), m.r.uniform(.25, .5)), m.r.choice(["conc", "stone", "brick"]), .7)
    m.heap((-.95, 0, 1.15), (1.2, .7, 1.1), 16, "stone", "conc", .4); m.heap((-.85, 0, -1.15), (1.1, .7, 1.0), 16, "conc", "stone", .4)
    P.add("Rubble", m); P.save()

    P = Place("evidence")                                                         # the rubbing somebody took from the doorway, and their bag
    m = M(115)
    m.at(0, .012, 0, .3); m.box((0, 0, 0), (.62, .02, .62), "wood"); m.plate((0, .012, 0), .54, .54, "rubbing", (0, 1, 0), 0, (0, 0, -1))
    m.at(.55, 0, -.12, -.5); m.box((0, .13, 0), (.42, .26, .18), "cloth", bevel=.04); m.box((0, .2, .095), (.38, .14, .02), "wood_dark"); m.tube([(-.2, .22, 0), (-.1, .36, -.05), (.12, .35, -.06), (.2, .22, 0)], .014, "wood_dark", 5)
    m.at(-.42, .015, .2, .9); m.tube([(-.05, 0, 0), (.05, 0, 0)], .014, "black", 6)
    P.add("Evidence", m); P.save()

    P = Place("drain_hatch")                                                      # Chapter 14: the manhole house in the yard the red ladder comes up in (origin on the ground, its open side to +z)
    m = M(117)
    for s in (-1, 1):
        m.box((s * .72, .28, 0), (.2, .56, 1.64), "conc", bevel=.03); m.box((0, .28, s * .72), (1.24, .56, .2), "conc", bevel=.03)
    m.face([(-.62, .03, -.62), (.62, .03, -.62), (.62, .03, .62), (-.62, .03, .62)], "void", None, (0, 1, 0))
    for s in (-1, 1):
        m.box((s * .6, .3, 0), (.03, .52, 1.2), "damp"); m.box((0, .3, s * .6), (1.2, .52, .03), "damp")
        m.box((s * .63, .57, 0), (.07, .03, 1.3), "rust"); m.box((0, .57, s * .63), (1.3, .03, .07), "rust")
    m.on(0, 0, -.62, 0)                                                           # the top of the red ladder, standing out of it
    for s in (-1, 1):
        m.tube([(s * .22, .04, .1), (s * .22, 1.35, .1), (s * .22, 1.48, .0), (s * .22, 1.45, -.24), (s * .22, .56, -.3)], .022, "red", 7)
    for i in range(3):
        m.tube([(-.22, .14 + i * .3, .1), (.22, .14 + i * .3, .1)], .016, "red", 6)
    m.home()
    m0 = m.m                                                                      # the steel lid, thrown right back on its hinges
    m.m = __import__("mathutils").Matrix.Translation((-.84, .6, 0)) @ __import__("mathutils").Matrix.Rotation(-.42, 4, "Z")
    m.box((0, .66, 0), (.05, 1.3, 1.3), "yellow", bevel=.01); m.box((.035, .66, 0), (.02, 1.18, 1.18), "rust")
    for y in (.3, 1.0):
        m.box((.05, y, 0), (.04, .07, 1.2), "steel_dark")
    m.ring((.07, 1.12, 0), .09, .014, "galv", 10, "yz")
    m.m = m0
    for s in (-1, 1):
        m.tube([(-.83, .58, s * .45 - .06), (-.83, .58, s * .45 + .06)], .035, "steel_dark", 8)
    m.on(0, .32, .825, 0).sign("s_surface_r", .5)
    m.home(); m.heap((1.0, 0, -.7), (.7, .25, .6), 8, "conc", "brick", .22)
    P.add("Hatch", m)
    P.solid((0, .28, 0), (1.64, .56, 1.64))
    P.save()

    P = Place("joist")                                                            # the timber across the companion's leg (centred, along x)
    m = M(116); m.lumber((-1.0, .12, 0), (1.0, .2, .12), .2, .18); m.heap((-.95, 0, 0), (.7, .3, .7), 8, "conc", "stone", .25)
    P.add("Joist", m); P.save()


def wheel(m, r, spokes=5):
    """a hand wheel with a grip on its rim (axis z)"""
    m.ring((0, 0, 0), r, .032, "rust", 22, "xy", 6)
    m.tube([(0, 0, -.05), (0, 0, .06)], .08, "steel_dark", 10)
    for i in range(spokes):
        a = i * math.tau / spokes + .3
        m.tube([(0, 0, 0), (math.cos(a) * r, math.sin(a) * r, 0)], .022, "rust", 6)
    a = .3
    m.tube([(math.cos(a) * r, math.sin(a) * r, 0), (math.cos(a) * r, math.sin(a) * r, .2)], .026, "wood", 8)
