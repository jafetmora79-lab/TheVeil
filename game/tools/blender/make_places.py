"""THE VEIL - the places of Chapters 13 - 16, whole: the maintenance station (outside, inside, its tunnels and the sealed chamber), the guard office and the yard of the closed district, the service galleries with the
sealed doorway, the ancient passage, the great chamber and the way out; and everything in them that is worked by hand (fuse box, door button, gate winch and its crank, slab hoist, levers, wheel).
   python3 game/tools/blender/make_place_art.py ; python3 game/tools/blender/make_places.py [name ...]     (Python with `bpy`; no Meshy)
Output: game/prototypes/places/<place>.glb and solids.json (the boxes that are solid). The rooms stand exactly inside the colliders of chapter12.gd / chapter13.gd / chapter15.gd: change both together.
Frames: station = facility-local (FAC), station_ext = STATION, district = D, galleries and deep = U. Checked by game/tests/places_test.gd (no gap anywhere, nothing floats, everything you can use can be seen)."""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from place_kit import M, Place, V, QUART, X, Y, Z, finish

pi = math.pi


# ------------------------------------------------------------------ furniture (each stands on the floor at the origin, front to +z)
def locker(m, w=.5, h=1.95, d=.48, n=1, open_at=-1, pan="green"):
    """a row of steel lockers; the one at `open_at` has no door here (its door is a part of its own)"""
    W = w * n
    for i in range(n + 1):
        m.box((-W / 2 + i * w, h / 2, 0), (.02, h, d), pan)
    m.box((0, h / 2, -d / 2 + .01), (W, h, .02), pan)
    for y in (.06, h - .01, 1.55, .5):
        m.box((0, y, 0), (W, .02, d - .02), pan)
    m.box((0, .025, .0), (W, .05, d - .04), "black")
    for i in range(n):
        if i != open_at:
            m2 = m.m
            m.m = m2 @ __import__("mathutils").Matrix.Translation((-W / 2 + i * w, .07, d / 2))
            locker_door(m, w, h - .09, pan)
            m.m = m2


def locker_door(m, w, h, pan="green"):
    m.box((w / 2, h / 2, 0), (w - .02, h, .02), pan)
    for i in range(4):
        m.box((w / 2, h - .16 - i * .05, .012), (w * .5, .016, .006), "black")
    m.box((w - .07, h * .5, .02), (.03, .16, .03), "galv")
    m.box((w / 2, h - .42, .012), (.14, .05, .006), "paper")


def chair(m, pan="steel_dark", seat="cloth"):
    for sx in (-.19, .19):
        m.tube([(sx, 0, .2), (sx, .44, .18), (sx, .44, -.18), (sx, .9, -.24)], .013, pan, 5)
        m.tube([(sx, 0, -.24), (sx, .44, -.16)], .013, pan, 5)
    m.box((0, .46, 0), (.42, .05, .4), seat, bevel=.015)
    m.box((0, .76, -.22), (.4, .24, .04), seat, bevel=.012)


def crate(m, w, h, d, pan="wood"):
    m.box((0, h / 2, 0), (w, h, d), pan)
    for s in (-1, 1):
        for y in (.05, h - .05):
            m.box((0, y, s * (d / 2 + .012)), (w + .02, .08, .024), "wood_dark")
        for x in (-1, 1):
            m.box((x * (w / 2 - .05), h / 2, s * (d / 2 + .01)), (.08, h - .1, .02), "wood_dark")


def drum(m, r=.29, h=.88, pan="rust"):
    m.lathe([(0, r, pan), (h * .33, r, pan), (h * .345, r * 1.04, pan), (h * .36, r, pan), (h * .66, r, pan), (h * .675, r * 1.04, pan), (h * .69, r, pan), (h, r, pan)], 14, cap0=pan, cap1=pan)
    m.tube([(r * .5, h, 0), (r * .5, h + .02, 0)], .035, "black", 7)


def reel(m, r=.42, w=.42):
    """a cable reel on its side rims (axis along x)"""
    for s in (-1, 1):
        for a, b in ((0, r),):
            pts = [V((s * w / 2, r + math.cos(t * math.tau / 14) * r, math.sin(t * math.tau / 14) * r)) for t in range(14)]
            for e in (0, .035):
                m.face([p + V((s * e, 0, 0)) for p in pts], "wood", None, (s if e else -s, 0, 0))
            for i in range(14):
                q = [pts[i], pts[(i + 1) % 14], pts[(i + 1) % 14] + V((s * .035, 0, 0)), pts[i] + V((s * .035, 0, 0))]
                m.face(q, "wood_dark", None, sum(q, V((0, 0, 0))) / 4 - V((s * w / 2, r, 0)))
    for i in range(5):
        x = -w / 2 + .04 + i * (w - .08) / 4
        m.tube([(x - .05, r, 0), (x + .05, r, 0)], r * .62, "black", 12)


def shelf(m, w=1.8, h=1.9, d=.42, seed=1):
    r = m.r
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.box((sx * (w / 2 - .02), h / 2, sz * (d / 2 - .02)), (.04, h, .04), "steel_dark")
    for y in (.12, .72, 1.32, h - .02):
        m.box((0, y, 0), (w, .03, d), "galv")
    for y in (.135, .735, 1.335):
        x = -w / 2 + .1
        while x < w / 2 - .25:
            k = r.random()
            if k < .35:
                a = r.uniform(.24, .4)
                m.box((x + a / 2, y + .14, 0), (a, .28, .3), "cardboard", {"+z": "carton"})
                x += a + .05
            elif k < .6:
                m.tube([(x + .08, y, 0), (x + .08, y + .19, 0)], .075, r.choice(["red", "white", "steel"]), 9)
                x += .2
            elif k < .8:
                m.box((x + .17, y + .08, 0), (.34, .16, .22), "red" if r.random() < .5 else "steel", bevel=.02)
                m.tube([(x + .06, y + .16, 0), (x + .1, y + .23, 0), (x + .24, y + .23, 0), (x + .28, y + .16, 0)], .012, "black", 5)
                x += .42
            else:
                m.ring((x + .16, y + .03, 0), .12, .025, "black", 12, "xz")
                m.ring((x + .16, y + .08, 0), .115, .025, "black", 12, "xz")
                x += .36


def desk_lamp(m, pan="lamp_pw"):
    m.tube([(0, 0, 0), (0, .02, 0)], .08, "black", 10)
    m.tube([(0, .02, 0), (-.05, .24, 0), (.08, .38, .04)], .01, "black", 5)
    m.tube([(.08, .38, .04), (.12, .32, .07)], .055, "green", 8)
    m.ball((.125, .31, .075), .03, pan, 6, 4)


# ------------------------------------------------------------------ Chapter 13: the station, inside (facility-local)
def station():
    P = Place("station")
    H = 3.2
    # ---- the office
    m = M(11)
    m.room(-3.85, 3.85, .15, 5.85, 0, H, "painted", [("s", 0, 1.7, 2.4, .3)], step=1.3)
    m.home()
    m.on(0, 0, 5.85, 2).frame(1.7, 2.4)
    m.on(0, 2.85, 5.83, 2).bulkhead("lamp_em")
    m.on(0, H, 2.0).tubelight()
    m.on(0, H, 4.6).tubelight(pan="white")                                     # (dead tubes)
    for sx in (-1, 1):                                                          # the two windows of the front (the same as outside), barred
        m.on(sx * 2.85, 1.65, .15)
        m.box((0, 0, .012), (1.1, 1.1, .02), "steel_dark")
        m.plate((0, 0, .026), 1.0, 1.0, "window")
        for i in range(5):
            m.tube([(-.4 + i * .2, -.52, .05), (-.4 + i * .2, .52, .05)], .011, "rust", 5)
        m.box((0, -.6, .06), (1.2, .05, .14), "trim")
    m.on(0, 2.36, .16).sign("s_exit", .44)
    m.on(-3.85, 1.55, 1.05, 1)                                                  # keys, coats
    m.box((0, 0, .012), (.6, .42, .024), "wood_dark"); m.plate((0, 0, .026), .56, .39, "keys")
    m.on(-3.85, 1.75, 4.05, 1)
    m.box((0, 0, .015), (.9, .09, .03), "wood_dark")
    for i in range(3):
        m.tube([(-.3 + i * .3, 0, .03), (-.3 + i * .3, -.02, .1), (-.3 + i * .3, .03, .12)], .009, "galv", 5)
    m.grid(lambda u, v: V((-.3 + (u - .5) * (.3 + .2 * (1 - v)), -.02 - (1 - v) * .85, .07 + .05 * math.sin(u * 9) * (1 - v * .7))), 6, 4, "coat")
    m.on(-3.72, 1.76, 3.75, 0).ball((0, 0, 0), .125, "yellow", 10, 6, (1.1, .75, .95))        # a helmet on the last hook
    m.on(3.5, 0, 5.55); m.tube([(0, 0, 0), (0, .32, 0)], .13, "steel_dark", 10)                               # the bin
    m.on(3.55, 0, 3.0, 3); chair(m)
    m.home()
    # what the desk holds: the radio, the report on its clipboard, the lamp (the desk top is 1.05)
    m.on(2.86, 1.055, 2.18, 3)
    m.box((0, .11, 0), (.36, .21, .15), "steel_dark", {"+z": "radio"}, bevel=.01)
    m.tube([(.15, .21, -.04), (.19, .62, -.06)], .005, "galv", 4)
    m.box((0, .235, 0), (.2, .02, .03), "black")
    m.at(2.8, 1.057, 3.82, -QUART - .25)
    m.box((0, .006, 0), (.25, .012, .34), "wood"); m.box((0, .018, -.15), (.1, .016, .03), "galv")
    m.plate((0, .0135, .01), .21, .28, "report", (0, 1, 0), 0, (0, 0, -1))
    m.at(3.1, 1.052, 4.02, -2.2); desk_lamp(m)
    P.add("Office", m)

    # ---- the way out: a real door, shut (the screen fades when it is used)
    m = M(12)
    m.on(0, 0, .17); m.frame(1.0, 2.08, .1, .12)
    m.at(-.5, 0, .19); m.leaf(1.0, 2.08, "green", .05, True)
    m.home(); m.box((0, .012, .55), (1.2, .02, .7), "black")                     # the mat
    P.add("ExitDoor", m)

    # ---- the corridor
    m = M(13)
    m.room(-.85, .85, 6.15, 21.85, 0, H, "painted", [("w", 11.8, 1.4, 2.3, .3), ("e", 11.8, 1.4, 2.3, .3), ("n", 0, 1.7, 2.4, 0), ("s", 0, 1.7, 2.4, .3)], step=2.0)
    m.home()
    m.t = .9
    for a, b in ((6.2, 21.8),):                                                  # the painted line on the floor: it leads to the lower access; branches into the two rooms
        m.box((.42, .004, (a + b) / 2), (.09, .006, b - a), "yellow")
    m.box((.63, .004, 11.8), (.44, .006, .09), "yellow"); m.box((-.22, .004, 11.8), (1.26, .006, .09), "yellow")
    m.t = 1
    for x, f in ((-.85, 1), (.85, 3)):
        m.on(x, 0, 11.8, f).frame(1.4, 2.3)
    m.on(0, 0, 21.85, 2).frame(1.7, 2.4)
    m.on(0, 0, 6.15, 0).frame(1.7, 2.4)
    m.on(-.85, 2.56, 11.8, 1).sign("d_stores", .7); m.on(.85, 2.56, 11.8, 3).sign("d_control", .7)
    m.on(0, 2.66, 21.84, 2).sign("s_lower", .95); m.on(0, 2.66, 6.16, 0).sign("s_exit", .5)
    m.on(-.85, 1.75, 10.55, 1).sign("s_stores", .62); m.on(.85, 1.75, 10.55, 3).sign("s_control", .62)    # seen on the way in, with their arrows
    m.home()
    m.pipe([(-.62, 3.0, 6.2), (-.62, 3.0, 21.8)], .055, "galv", 2.4, (0, .2, 0))
    m.pipe([(-.44, 3.05, 6.2), (-.44, 3.05, 21.8)], .035, "rust", 3.1, (0, .15, 0))
    for z in (8.0, 14.0, 20.0):
        m.on(.1, H, z, 1).tubelight(1.2, "lamp_pw" if z == 14.0 else "white")
    m.home(); m.box((.62, 3.0, 14.0), (.26, .05, 15.6), "steel_dark")             # the cable tray
    for i in range(4):
        m.tube([(.53 + i * .06, 3.04, 6.2), (.54 + i * .055, 3.05, 14), (.53 + i * .06, 3.04, 21.8)], .018, "black", 5)
    for z in range(7, 22, 2):
        m.tube([(.62, 3.02, z), (.62, 3.2, z)], .012, "steel_dark", 4)
    m.on(-.85, 0, 19.2, 1)                                                       # a red valve on a riser, an extinguisher
    m.pipe([(0, 0, .09), (0, 2.95, .09)], .04, "galv", 1.2); m.at(-.76, 1.2, 19.2, QUART).valve()
    m.on(.85, .35, 9.0, 3); m.tube([(0, 0, .12), (0, .42, .12)], .075, "red", 10); m.tube([(0, .42, .12), (0, .5, .12), (.05, .5, .12)], .02, "black", 6); m.box((0, .28, .03), (.12, .05, .06), "steel_dark")
    P.add("Corridor", m)

    # ---- the stores
    m = M(14)
    m.room(-6.85, -1.15, 9.15, 14.85, 0, H, "painted", [("e", 11.8, 1.4, 2.3, 0)], floor="conc", step=1.5)
    m.on(-1.15, 0, 11.8, 3).frame(1.4, 2.3)
    m.at(-1.19, 0, 12.5, QUART * 3 - .1); m.leaf(1.38, 2.26, "green")       # its door, folded back against the wall
    m.on(-4.0, H, 12.0).tubelight()
    m.on(-6.6, 0, 12.0, 1); locker(m, .5, 1.95, .48, 3, 1)
    P.solid((-6.6, .98, 12.0), (.5, 1.96, 1.5))
    m.on(-6.85, 2.12, 12.0, 1).sign("s_fuses", .5)
    m.on(-6.35, .575, 12.0, 1)                                                   # inside the open one: spare fuses on their shelf
    for i in range(3):
        m.tube([(-.13 + i * .11, .52, -.28), (-.13 + i * .11, .66, -.28)], .022, "paper", 7)
    m.on(-3.2, 0, 9.4); shelf(m, 1.9, 1.95, .42)
    P.solid((-3.2, .98, 9.4), (1.9, 1.96, .42))
    m.on(-5.4, 0, 14.5, 2)                                                      # (the pallet rack stands beside: chapter12.gd)
    m.on(-6.45, 0, 14.2, 1)                                                      # the store-keeper's stand with the log on it
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.box((sx * .3, .45, sz * .18), (.05, .9, .05), "wood_dark")
    m.box((0, .92, 0), (.72, .05, .48), "wood"); m.box((0, .3, 0), (.62, .03, .38), "wood")
    m.box((-.12, .4, 0), (.3, .17, .28), "cardboard", {"+z": "carton"})
    P.solid((-6.45, .47, 14.2), (.5, .95, .74))
    m.on(-5.35, 0, 9.55); drum(m); m.on(-1.55, 0, 9.6); drum(m, pan="steel")
    P.solid((-1.55, .44, 9.6), (.6, .88, .6)); P.solid((-5.35, .44, 9.55), (.6, .88, .6))
    m.at(-1.75, 0, 14.35, .5); reel(m); P.solid((-1.75, .42, 14.35), (.8, .84, .8))
    P.add("Stores", m)
    m = M(15); locker_door(m, .5, 1.86)
    P.add("FuseLockerDoor", m, (-6.36, .07, 12.25), 1)                             # hinged on its left; opens when it is searched
    m = M(16); m.box((0, .05, 0), (.2, .1, .13), "cardboard", {"+z": "carton"}); m.tube([(-.07, .125, 0), (.07, .125, 0)], .03, "paper", 8)
    for s in (-1, 1):
        m.tube([(s * .07, .125, 0), (s * .1, .125, 0)], .033, "brass", 8)
    P.add("FuseItem", m, (-6.55, 1.565, 12.0), 1)
    m = M(17); m.box((0, .012, 0), (.5, .024, .34), "red"); m.plate((0, .026, 0), .47, .31, "log_page", (0, 1, 0), 0, (0, 0, -1)); m.tube([(.2, .035, -.1), (.12, .035, .08)], .006, "black", 5)
    P.add("LogBook", m, (-6.42, .945, 14.2), 1, .1)

    # ---- the control room
    m = M(18)
    m.room(1.15, 6.85, 9.15, 14.85, 0, H, "painted", [("w", 11.8, 1.4, 2.3, 0)], step=1.5)
    m.on(1.15, 0, 11.8, 1).frame(1.4, 2.3)
    m.at(1.21, 0, 12.5, QUART * 3 + .06); m.leaf(1.38, 2.26, "green")
    m.on(4.0, H, 12.0).tubelight(1.4)
    m.on(4.0, 2.12, 14.85, 2)                                                    # the distribution board over the map table
    m.box((0, 0, .03), (2.5, 1.14, .06), "steel_dark"); m.plate((0, 0, .062), 2.4, 1.05, "mimic")
    m.on(3.35, 0, 9.55)                                                          # the switch desk along the wall: buttons, dials
    m.box((0, .4, 0), (2.8, .8, .7), "green"); m.box((0, .05, .01), (2.82, .1, .72), "black")
    m.face([(-1.4, .8, .4), (1.4, .8, .4), (1.4, 1.02, -.1), (-1.4, 1.02, -.1)], "steel", None, (0, 1, 1))
    m.box((0, 1.2, -.24), (2.8, .8, .22), "steel")
    for s in (-1, 1):
        m.face([(s * 1.4, .8, .4), (s * 1.4, 1.02, -.1), (s * 1.4, .8, -.1)], "steel", None, (s, 0, 0))
        m.box((s * .7, .42, .352), (1.2, .6, .01), "steel", bevel=.004); m.box((s * .2, .5, .36), (.03, .12, .02), "galv")
    tilt = V((0, .5, .22)).normalized()
    for i in range(4):
        m.plate((-1.05 + i * .7, .905, .163), .56, .28, "switches", tilt)
    for i in range(6):
        m.plate((-1.12 + i * .45, 1.3, -.128), .3, .3, ("dial_a", "dial_v", "dial_p")[i % 3])
    for i in range(12):
        m.tube([(-1.2 + i * .22, .99, -.03), (-1.2 + i * .22, 1.0 + .012, -.02)], .018, ("red", "yellow", "white")[i % 3], 7)
    P.solid((3.35, .8, 9.5), (2.8, 1.6, .75))
    m.at(3.0, 0, 10.55, pi + .5); chair(m)
    m.on(6.85, 2.02, 13.65, 3).sign("s_mainfuse", .46)
    m.on(6.85, 1.45, 13.65, 3)                                                    # the main fuse's box on the wall: its lid open, two empty clips
    m.box((0, 0, .02), (.44, .62, .04), "steel_dark")
    for s in (-1, 1):
        m.box((s * .21, 0, .09), (.02, .62, .16), "steel"); m.box((0, s * .3, .09), (.44, .02, .16), "steel")
        m.box((0, s * .15, .06), (.1, .05, .05), "black")
        m.tube([(-.03, s * .15, .085), (-.045, s * .15, .13)], .012, "brass", 5); m.tube([(.03, s * .15, .085), (.045, s * .15, .13)], .012, "brass", 5)
    m.box((-.4, 0, .17), (.36, .6, .02), "steel"); m.plate((-.4, 0, .1815), .26, .32, "s_hv")
    m.home(); m.pipe([(6.78, 1.2, 13.5), (6.78, 1.2, 12.96)], .03, "galv")          # the conduit to the power cabinet
    m.on(6.84, 0, 11.98, 3)
    P.add("Control", m)
    m = M(19); m.tube([(0, -.17, 0), (0, .17, 0)], .04, "paper", 10)
    for s in (-1, 1):
        m.tube([(0, s * .12, 0), (0, s * .19, 0)], .044, "brass", 10)
    m.box((0, 0, .041), (.03, .16, .004), "red")
    P.add("MainFuse", m, (6.73, 1.45, 13.65), 3)                                    # there once it is put in
    m = M(20); m.plate((0, 0, 0), .8, .6, "map_old", (0, 1, 0), 0, (0, 0, 1))
    P.add("OldMap", m, (4.0, .775, 14.0))                                          # on the reading table

    # ---- the access chamber
    m = M(21)
    m.room(-2.85, 2.85, 22.15, 27.85, 0, H, "painted", [("n", 0, 1.7, 2.4, 0), ("s", 0, 2.0, H, .3)], floor="conc", step=1.4)
    m.on(0, 0, 22.15).frame(1.7, 2.4)
    m.on(0, 2.66, 22.16).sign("s_exit", .5)
    m.on(0, H, 25.0).tubelight(1.4)
    m.home(); m.box((0, 3.05, 27.77), (.38, .22, .16), "steel_dark")               # what the door's own lamp sits on
    m.home()
    m.box((.42, .004, 24.4), (.09, .006, 4.5), "yellow")
    m.face([(-1.3, .008, 26.75), (1.3, .008, 26.75), (1.3, .008, 27.35), (-1.3, .008, 27.35)], "hazard", [(0, 1), (1, 1), (1, 0), (0, 0)], (0, 1, 0))
    m.on(-2.6, 0, 23.5, 1)                                                       # bench, coats, helmets
    m.box((0, .44, 0), (1.7, .05, .36), "wood")
    for s in (-1, 1):
        m.box((s * .7, .21, 0), (.05, .42, .32), "steel_dark")
    P.solid((-2.62, .24, 23.5), (.4, .48, 1.7))
    m.on(-2.85, 1.72, 23.5, 1); m.box((0, 0, .015), (1.7, .1, .03), "wood_dark")
    for i in range(5):
        m.tube([(-.7 + i * .35, 0, .03), (-.7 + i * .35, -.03, .11), (-.7 + i * .35, .03, .13)], .009, "galv", 5)
    for i in (0, 3):
        m.grid(lambda u, v, i=i: V((-.7 + i * .35 + (u - .5) * (.3 + .18 * (1 - v)), -.02 - (1 - v) * .85, .09 + .04 * math.sin(u * 8 + i) * (1 - v * .7))), 5, 4, "coat")
    m.ball((-.35, -.05, .14), .125, "yellow", 10, 6, (1.05, .75, .95)); m.ball((.7, -.05, .14), .125, "white", 10, 6, (1.05, .75, .95))
    m.on(2.6, 0, 24.0, 3); m.box((0, .2, 0), (.7, .4, .45), "red", bevel=.02); m.box((0, .41, 0), (.72, .03, .47), "steel_dark"); P.solid((2.6, .2, 24.0), (.5, .42, .74))
    # the button's post, on the right of the door
    m.on(-1.75, 0, 27.05, 2)
    m.box((0, .5, 0), (.14, 1.0, .1), "yellow"); m.box((0, .02, 0), (.3, .04, .26), "steel_dark"); m.box((0, 1.2, 0), (.26, .36, .14), "steel_dark", bevel=.012)
    m.plate((0, 1.2, .0715), .235, .323, "p_button"); m.tube([(.0, 0, -.04), (0, 1.0, -.06)], .015, "black", 5)
    m.on(-1.75, 1.52, 27.05, 2); m.box((0, 0, 0), (.36, .1, .03), "steel_dark"); m.plate((0, 0, .016), .34, .082, "s_nopower")
    P.solid((-1.75, .7, 27.05), (.24, 1.4, .16))
    P.add("Access", m)
    m = M(22); m.tube([(0, 0, 0), (0, 0, .035)], .034, "red", 12); m.ball((0, 0, .035), .034, "red", 10, 4, (1, 1, .45))
    P.add("DoorButton", m, (-1.75, 1.193, 26.977), 2)
    m = M(23); m.ball((0, 0, 0), .035, "white", 8, 5)
    P.add("DoorLamp", m, (-1.75, 1.42, 27.05), 2)

    # ---- the supplies cabinet by the wall (two doors, a red cross)
    m = M(24)
    m.on(2.6, 0, 26.2, 3)
    m.box((0, .95, -.19), (1.0, 1.9, .02), "white")
    for s in (-1, 1):
        m.box((s * .49, .95, 0), (.02, 1.9, .4), "white")
    for y in (.06, .5, .95, 1.4, 1.89):
        m.box((0, y, 0), (.98, .02, .38), "white")
    m.box((0, .025, 0), (.98, .05, .36), "black")
    P.solid((2.6, .95, 26.2), (.42, 1.9, 1.0))
    P.add("Supplies", m)
    # what is on its shelves is exactly what the player takes (chapter12.gd SUPPLIES): 3 boxes of painkillers, 2 of batteries, 2 bottles, 2 cans
    m = M(24)
    for x in (-.3, 0, .28):
        m.box((x, .468, .02), (.2, .13, .16), "white", {"+z": "s_firstaid"})
    for x in (-.2, .2):
        m.box((x, .0, .03), (.2, .1, .13), "red", bevel=.008); m.box((x, .0, .097), (.12, .05, .004), "yellow")
    for x in (-.3, -.12):
        m.tube([(x, -.5, .02), (x, -.3, .02)], .042, "galv", 10); m.tube([(x, -.3, .02), (x, -.26, .02)], .02, "white", 8)
    for x in (.12, .3):
        m.tube([(x, -.5, .02), (x, -.37, .02)], .05, "red", 12); m.tube([(x, -.37, .02), (x, -.365, .02)], .05, "galv", 12)
    P.add("SuppliesItems", m, (2.6, .95 + .06, 26.2), 3)
    for s, nm in ((-1, "SuppliesDoorL"), (1, "SuppliesDoorR")):
        m = M(25); m.box((-s * .245, .92, 0), (.48, 1.8, .02), "white"); m.box((-s * .45, .95, .02), (.02, .16, .03), "galv")
        m.box((-s * .45, 1.5, .012), (.045, .3, .004), "red"); m.box((-s * .24, 1.2, .012), (.3, .04, .004), "steel")
        P.add(nm, m, (2.39, .05, 26.2 + s * .49 * 1), 3)

    # ---- the ramp down: ribbed concrete, a rail on both sides
    m = M(26)
    f = lambda z: 0.0 if z <= 28.4 else -6.0 if z >= 40 else -6.0 * (z - 28.4) / 11.6
    c = lambda z: 3.2 - 6.6 * min(1.0, (z - 28.15) / 11.7)
    zs = [28.15, 28.4] + [28.4 + 11.6 * i / 8 for i in range(1, 9)] + [40.15]
    for a, b in zip(zs, zs[1:]):
        m.t = m.r.uniform(.8, .95)
        m.face([(-1, f(a), a), (1, f(a), a), (1, f(b), b), (-1, f(b), b)], "conc", None, (0, 1, 0))
        m.t *= .8
        m.face([(-1, c(a), a), (1, c(a), a), (1, c(b), b), (-1, c(b), b)], "conc_dark", None, (0, -1, 0))
        for s in (-1, 1):
            for lo, hi, mt, k in ((0, .3, "conc_dark", .7), (.3, 9, "conc", .95)):
                m.t = k * m.r.uniform(.92, 1.03)
                t0, t1 = (min(hi + f(z), c(z)) for z in (a, b))
                m.face([(s, f(a) + lo, a), (s, f(b) + lo, b), (s, t1, b), (s, t0, a)], mt, None, (-s, 0, 0))
    m.t = 1
    q = math.atan2(6.0, 11.6)
    for i in range(21):
        z = 28.8 + i * .53
        m.at(0, f(z) + .008, z, 0, q); m.box((0, 0, 0), (1.9, .025, .07), "conc_dark")
    m.home()
    for s in (-1, 1):
        m.tube([(s * .92, .92, 28.5), (s * .92, f(39.6) + .92, 39.6)], .022, "yellow", 7)
        for i in range(6):
            z = 28.9 + i * 2.05
            m.tube([(s * .92, f(z) + .92, z), (s * 1.0, f(z) + .86, z)], .012, "steel_dark", 5)
    m.on(.98, f(34) + 2.0, 34.0, 3).bulkhead("lamp_lo"); m.on(.98, f(30.5) + 1.9, 30.5, 3).bulkhead("white"); m.on(-.99, f(37) + 1.75, 37.0, 1).sign("s_chamber_l", .8)
    m.home()
    m.pipe([(-.86, c(28.4) - .16, 28.4), (-.86, c(39.8) - .16, 39.8)], .06, "galv", 2.5)
    for sx in (-1, 1):                                                             # the collar where it meets the tunnel
        m.box((sx * 1.05, -4.7, 40.1), (.2, 2.62, .16), "conc")
    m.box((0, -3.34, 40.1), (2.3, .16, .16), "conc")
    P.add("Ramp", m)

    # ---- the tunnels: cast concrete with ribs, a drain down the middle
    m = M(27)
    m.room(-1.05, 1.05, 40.15, 62.05, -6, 2.6, "damp", [("e", 61.0, 2.1, 2.35, .3)], floor="conc_dark", ceil="damp", skip="n", step=2.4)
    m.home()
    for z in (43, 46, 49, 52, 55, 58):
        for s in (-1, 1):
            m.box((s * 1.02, -4.7, z), (.1, 2.6, .3), "conc")
        m.box((0, -3.46, z), (2.1, .14, .3), "conc")
    drain(m, 0, 40.4, 61.6, -6)
    m.pipe([(.86, -3.72, 40.2), (.86, -3.72, 61.95)], .075, "galv", 3.0, (0, .3, 0)); m.pipe([(-.88, -3.8, 40.2), (-.88, -3.8, 61.95)], .05, "rust", 3.0, (0, .3, 0))
    m.pipe([(-.78, -3.72, 40.2), (-.78, -3.72, 61.95)], .03, "rust", 3.0)
    for z, p in ((46.0, "lamp_lo"), (56.0, "lamp_lo"), (51.2, "white")):
        m.on(-1.04, -4.0, z, 1).bulkhead(p)
    m.on(-1.04, -4.45, 60.95, 1).sign("s_chamber_l", .9)                           # the corner: straight ahead, the arrow to the left
    m.on(1.05, 0, 53.4, 3); m.at(.86, -3.72, 53.4, -QUART); m.valve(.13)
    m.on(-.8, -6, 48.0, 1); locker(m, .55, 1.8, .4, 1, 0, "steel"); P.solid((-.8, -5.1, 48.0), (.42, 1.8, .56))
    m.on(-1.04, -4.05, 48.0, 1).sign("s_tools", .4)
    P.add("TunnelA", m)
    m = M(28); locker_door(m, .55, 1.71, "steel"); P.add("LowLockerDoor", m, (-.6, -5.93, 48.275), 1)
    m = M(29); m.box((-.1, .06, 0), (.14, .12, .1), "red", bevel=.01); m.box((.08, .05, .02), (.13, .1, .09), "white", {"+z": "s_firstaid"}); P.add("LowLockerItems", m, (-.82, -4.44, 48.0), 1)

    m = M(30)
    m.room(1.35, 15.85, 59.95, 62.05, -6, 2.6, "damp", [("w", 61.0, 2.1, 2.35, 0), ("e", 61.0, 2.1, 2.6, 0)], floor="conc_dark", ceil="damp", step=2.4)
    m.home()
    for x in (3.0, 6.0, 9.2, 12.2):
        for s in (-1, 1):
            m.box((x, -4.7, 61 + s * 1.02), (.3, 2.6, .1), "conc")
        m.box((x, -3.46, 61), (.3, .14, 2.1), "conc")
    m.pipe([(1.4, -3.72, 61.86), (15.4, -3.72, 61.86)], .075, "galv", 3.0, (0, .3, 0))
    for x, p in ((8.0, "lamp_lo"), (13.6, "white")):
        m.on(x, -4.0, 62.04, 2).bulkhead(p)
    m.on(10.7, -4.25, 59.96, 0).sign("s_sealed", 1.3)       # (between two ribs: x 9.2 and 12.2)
    m.on(2.4, -4.4, 62.04, 2).sign("s_surface_r", .8)
    for i in range(3):                                                             # timbers and a barrow of what was dug out
        m.home(); m.lumber((14.2 + i * .17, -5.93, 60.12), (12.0 + i * .2, -5.93, 60.14), .14, .12)
    P.add("TunnelB", m)

    # ---- the sealed chamber: old blocks, dug out by the town and propped
    m = M(31)
    m.room(16.15, 23.85, 55.15, 66.85, -6, 3.6, "stone", [("w", 61.0, 2.1, 2.6, .3), ("e", 64.7, 1.4, 1.0, .3)], floor="flag", ceil="stone_dark", course=.5, length=(.7, 1.5))
    m.home()
    for z in (57.4, 60.0, 63.6):
        m.lumber((16.3, -2.52, z), (23.7, -2.52, z), .22, .2)
        for x in (16.45, 23.55):
            m.lumber((x, -6, z), (x, -2.62, z), .2, .2)
    m.on(20.0, 0, 61.0); m.tube([(20 - 20, -2.4, 0), (0, -3.0, 0)], .008, "black", 4)
    m.at(20.0, -3.12, 61.0); m.tube([(0, 0, 0), (0, .12, 0)], .05, "black", 8); m.ball((0, -.05, 0), .07, "lamp_lo", 8, 6); m.ring((0, -.05, 0), .1, .006, "black", 10, "xz")
    m.home(); m.tube([(20, -2.45, 61), (16.4, -2.46, 61.6), (16.2, -2.6, 61.9)], .008, "black", 4)
    m.on(20.0, -6, 55.75)                                                          # the surveyors' table
    m.box((0, .76, 0), (1.9, .05, .8), "wood")
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.lumber((sx * .8, 0, sz * .3), (sx * .72, .74, sz * .28), .06, .06)
    m.at(20.72, -5.215, 55.75); desk_lamp(m, "lamp_lo")
    m.at(19.35, -5.212, 55.85, .3); m.plate((0, 0, 0), .5, .375, "map_old", (0, 1, 0), 0, (0, 0, -1))
    P.solid((20.0, -5.6, 55.75), (1.9, .8, .8))
    m.home(); m.r.seed(4); m.heap((17.0, -6, 66.1), (1.5, .7, 1.2), 16, "stone", "stone_dark", .4); m.heap((23.2, -6, 55.9), (1.1, .5, 1.1), 12, "stone", "stone_dark", .35)
    m.on(22.3, -6, 57.2); m.at(22.7, -6, 57.9, 1.0); crate(m, .7, .5, .5); P.solid((22.7, -5.75, 57.9), (.75, .5, .7))
    # the sealed way on: an arch of cut stone round the slab
    for s in (-1, 1):
        m.home(); m.stones((20 + s * 1.55 - .3, -6, 66.7), X, .6, 3.3, -Z, .5, (.6, .6), out=.12)
        m.box((20 + s * 1.55, -4.35, 66.78), (.6, 3.3, .16), "stone_dark")
    m.box((20, -2.62, 66.74), (3.7, .42, .24), "stone_dark")
    m.stones((18.15, -2.83, 66.62), X, 3.7, .42, -Z, .42, (.5, .7), out=.06)
    P.add("Chamber", m)
    m = M(32)
    m.at(-.22, 0, 0, .12); m.box((0, .15, 0), (.42, .3, .32), "cardboard", {"+z": "carton"}); m.box((0, .305, 0), (.44, .04, .34), "cardboard")
    m.at(.26, 0, .02, -.2); m.box((0, .11, 0), (.36, .22, .26), "steel_dark", {"+z": "spines"})
    P.add("Records", m, (20.0, -5.215, 55.8))
    # ---- the shaft behind the grate
    m = M(33)
    m.room(24.15, 26.85, 63.75, 65.65, -6, 1.0, "drain", [("w", 64.7, 1.4, 1.0, 0)], floor="conc_dark", ceil="conc_dark", step=1.4)
    P.add("Shaft", m)
    P.save()


def drain(m, x, z0, z1, y):
    """a gutter with its grating down the middle of a tunnel"""
    m.home()
    m.box((x, y + .006, (z0 + z1) / 2), (.26, .008, z1 - z0), "black")
    n = int((z1 - z0) / .3)
    for i in range(n):
        m.box((x, y + .012, z0 + (i + .5) * (z1 - z0) / n), (.24, .008, .16), "rust")


# ------------------------------------------------------------------ Chapter 13: the station from outside (STATION frame: x -4..4, z -3..3, the door on +z), its rear wing and transformer yard
def station_ext():
    P = Place("station_ext")
    m = M(41)
    m.sh = lambda p: min(1.0, .6 + .5 * max(0, p.y))
    H = 3.6
    win = [(.65, 1.65, 1.15, 2.15), (6.35, 7.35, 1.15, 2.15)]
    B = [(.45, "conc_dark"), (1.05, "brick"), (3.1, "conc"), (99, "brick")]
    m.wall((-4, 0, 3), X, 8, H, Z, B, win + [(3.45, 4.55, 0, 2.15)])
    m.wall((-4, 0, -3), Z, 6, H, -X, B); m.wall((4, 0, -3), Z, 6, H, X, B)
    m.sh = None
    for a, b, c, d in win:
        cx, cy = -4 + (a + b) / 2, (c + d) / 2
        m.at(cx, cy, 2.86); m.plate((0, 0, 0), 1.0, 1.0, "window")
        for s in (-1, 1):
            m.face([(s * .5, -.5, 0), (s * .5, .5, 0), (s * .5, .5, .14), (s * .5, -.5, .14)], "conc_dark", None, (-s, 0, 0)); m.face([(-.5, s * .5, 0), (.5, s * .5, 0), (.5, s * .5, .14), (-.5, s * .5, .14)], "conc_dark", None, (0, -s, 0))
        m.box((0, -.56, .18), (1.2, .1, .16), "conc")
        for i in range(5):
            m.tube([(-.4 + i * .2, -.5, .12), (-.4 + i * .2, .5, .12)], .012, "rust", 5)
    # the door in its frame, a step, a hood with a lamp
    m.at(0, 0, 2.86); m.frame(1.0, 2.05, .06, .3); m.box((0, 1.1, -.03), (1.12, 2.2, .02), "black")
    m.at(-.5, 0, 2.9); m.leaf(1.0, 2.05, "green")
    m.at(0, 0, 3.0); m.box((0, .05, .55), (1.7, .1, 1.1), "conc"); P.solid((0, .03, 3.5), (1.7, .06, 1.0))
    m.box((0, 2.32, .4), (1.7, .06, .8), "steel_dark")
    for s in (-1, 1):
        m.tube([(s * .78, 2.3, .76), (s * .78, 1.95, .01)], .015, "steel_dark", 5)
    m.on(.95, 1.95, 3.0).bulkhead("lamp_on")
    m.at(0, 2.72, 3.0); m.box((0, 0, .06), (3.0, .5, .12), "green"); m.box((0, 0, .05), (3.08, .58, .1), "steel_dark")     # the board the name stands on
    m.on(-1.15, 1.55, 3.0).sign("s_hv", .34)
    # roof: slab, parapet, vents, gutter and down-pipe
    m.home(); m.box((0, H + .1, 0), (8.5, .2, 6.5), "conc_dark")
    for s in (-1, 1):
        m.box((s * 4.17, H + .32, 0), (.16, .26, 6.5), "conc"); m.box((0, H + .32, s * 3.17), (8.2, .26, .16), "conc")
    m.at(-2.2, H + .2, 0); m.box((0, .3, 0), (.9, .6, .9), "galv", {"+z": "louvre", "-z": "louvre", "+x": "louvre", "-x": "louvre"}); m.box((0, .63, 0), (1.05, .06, 1.05), "steel_dark")
    m.at(2.4, H + .2, -1.0); m.tube([(0, 0, 0), (0, .9, 0)], .09, "galv", 8); m.tube([(0, .95, 0), (0, 1.05, 0)], .15, "steel_dark", 8)
    m.home(); m.pipe([(3.8, H - .1, 3.08), (3.8, .05, 3.08)], .045, "galv", 1.3, (0, 0, -.08))
    P.add("Front", m)
    P.solid((0, 1.9, 0), (8.0, 3.8, 6.0))
    # the wing behind, where the machines are: wider, higher, a shutter and louvres
    m = M(42)
    m.sh = lambda p: min(1.0, .6 + .5 * max(0, p.y))
    x0, x1, z0, h = -7.6, 7.6, -11.6, 4.3
    m.wall((x0, 0, -3), X, x1 - x0, h, Z, B); m.wall((x0, 0, z0), X, x1 - x0, h, -Z, B); m.wall((x0, 0, z0), Z, -3 - z0, h, -X, B); m.wall((x1, 0, z0), Z, -3 - z0, h, X, B)
    m.sh = None
    m.home(); m.box((0, h + .1, (z0 - 3) / 2), (x1 - x0 + .5, .2, -3 - z0 + .5), "conc_dark")
    for s in (-1, 1):
        m.box((s * 7.77, h + .32, (z0 - 3) / 2), (.16, .26, -3 - z0 + .5), "conc")
    for z in (z0 - .17, -2.83):
        m.box((0, h + .32, z), (15.4, .26, .16), "conc")
    m.on(x1, 0, -7.5, 1); m.box((0, 1.45, .02), (3.1, 2.9, .06), "steel_dark"); m.plate((0, 1.4, .055), 2.9, 2.75, "shutter"); m.box((0, 2.95, .14), (3.2, .3, .3), "galv")
    for z in (-5.0, -9.6):
        m.on(x0, 2.7, z, 3); m.box((0, 0, .02), (1.5, 1.1, .05), "steel_dark"); m.plate((0, 0, .047), 1.4, 1.0, "louvre")
    for x in (-5.9, 5.9):
        m.on(x, 2.7, -3, 0); m.box((0, 0, .02), (1.5, 1.1, .05), "steel_dark"); m.plate((0, 0, .047), 1.4, 1.0, "louvre")
    for x in (-3.0, 0.0, 3.0):
        m.at(x, h + .2, -7.0); m.tube([(0, 0, 0), (0, .5, 0)], .24, "galv", 10); m.lathe([(.5, .34, "steel_dark"), (.62, .34, "steel_dark"), (.78, .05, "steel_dark")], 10, cap0="steel_dark", cap1="steel_dark")
    P.solid((0, 2.2, -7.3), (15.2, 4.4, 8.6))
    P.add("Wing", m)
    # the transformer yard on the west side: two transformers under a steel gantry, wires into the wing, a fence round it
    m = M(43)
    m.home(); m.box((-10.2, .04, -6.8), (4.4, .08, 7.6), "conc")
    for z in (-4.9, -8.7):
        m.at(-10.1, .08, z)
        m.box((0, .12, 0), (1.7, .24, 1.3), "conc_dark"); m.box((0, .95, 0), (1.35, 1.4, .9), "green", bevel=.03); m.box((0, 1.68, 0), (1.45, .08, 1.0), "steel_dark")
        for s in (-1, 1):
            for i in range(7):
                m.box((-.54 + i * .18, .9, s * .55), (.05, 1.1, .2), "green")
        m.tube([(-.55, 1.72, 0), (-.55, 2.02, 0), (.2, 2.02, 0)], .035, "steel_dark", 6); m.tube([(-.5, 2.02, 0), (.3, 2.02, 0)], .13, "green", 9)
        for i in range(3):
            insulator(m, (-.42 + i * .42, 1.72, .28))
            m.tube([(-.42 + i * .42, 2.12, .28), (-.42 + i * .42, 3.0, .4), (-.42 + i * .42, 3.72, .0)], .01, "black", 4)
        m.on(-10.1 + .69, .95, z, 1).sign("s_hv", .34)
        P.solid((-10.1, .9, z), (1.6, 1.8, 1.4))
    m.home()
    for z in (-3.6, -6.8, -10.0):
        for x in (-11.6, -8.7):
            lattice(m, (x, .08, z), 4.1)
            P.solid((x, 2.0, z), (.24, 4.0, .24))
        m.box((-10.15, 4.1, z), (3.3, .12, .12), "galv")
    for z in (-4.9, -8.7):
        m.box((-10.15, 4.1, z), (3.3, .1, .1), "galv")
        for i in range(3):
            insulator(m, (-10.52 + i * .42, 4.05, z), -1)
    for i in range(3):
        x = -10.52 + i * .42
        m.tube([(x, 3.66, -10.0), (x, 3.55, -8.7), (x, 3.5, -6.8), (x, 3.55, -4.9), (x, 3.66, -3.6)], .012, "black", 4)
        m.tube([(x, 3.52, -7.4 + i * .25), (-9.0, 3.3, -7.3 + i * .25), (-7.6, 3.2, -7.2 + i * .25)], .012, "black", 4)
        m.at(-7.62, 3.2, -7.2 + i * .25, -QUART); m.tube([(0, 0, 0), (0, 0, .16)], .04, "bone", 8)
    # fence: posts, rails, wire mesh of crossing bars
    m.home()
    ring = [(-12.4, -3.0), (-8.0, -3.0)], [(-12.4, -3.0), (-12.4, -10.6)], [(-12.4, -10.6), (-8.0, -10.6)]
    for a, b in ring:
        fence(m, a, b)
        P.solid(((a[0] + b[0]) / 2, 1.0, (a[1] + b[1]) / 2), (abs(a[0] - b[0]) + .1, 2.0, abs(a[1] - b[1]) + .1))
    m.on(-10.2, 1.35, -2.96).sign("s_hv", .5)
    P.add("Yard", m)
    P.save()


def insulator(m, at, s=1):
    x, y, z = at
    for i in range(4):
        m.tube([(x, y + s * (.05 + i * .09), z), (x, y + s * (.08 + i * .09), z)], .07, "bone", 8)
    m.tube([(x, y, z), (x, y + s * .4, z)], .03, "bone", 6)


def lattice(m, at, h):
    x, y, z = at
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.box((x + sx * .1, y + h / 2, z + sz * .1), (.035, h, .035), "galv")
    n = int(h / .45)
    for i in range(n):
        a, b = y + h * i / n, y + h * (i + 1) / n
        for s in (-1, 1):
            m.tube([(x - .1, a, z + s * .1), (x + .1, b, z + s * .1)], .009, "galv", 3); m.tube([(x + s * .1, a, z - .1), (x + s * .1, b, z + .1)], .009, "galv", 3)
    m.box((x, y + .06, z), (.4, .12, .4), "conc_dark")


def fence(m, a, b, h=1.95):
    a, b = V((a[0], 0, a[1])), V((b[0], 0, b[1]))
    l = (b - a).length
    u = (b - a) / l
    n = max(1, round(l / 1.9))
    for i in range(n + 1):
        p = a + u * (l * i / n)
        m.tube([p, p + Y * (h + .1)], .03, "galv", 6)
        m.tube([p + Y * (h + .08), p + Y * (h + .35) + u.cross(Y) * .2], .014, "galv", 4)
    for y in (.08, h):
        m.tube([a + Y * y, b + Y * y], .02, "galv", 5)
    k = int(l / .24)
    for i in range(k):
        s = l * i / k
        for d in (1, -1):
            e = s + d * h * .62
            p, q = a + u * s + Y * (.08 if d > 0 else .08), None
            t = min(1.0, ((l - s) if d > 0 else s) / (h * .62))
            if t > .02:
                m.tube([p, a + u * (s + d * h * .62 * t) + Y * (.08 + (h - .08) * t)], .0045, "galv", 3)
    for j in range(3):
        m.tube([a + Y * (h + .14 + j * .09) + u.cross(Y) * (.05 + j * .07), b + Y * (h + .14 + j * .09) + u.cross(Y) * (.05 + j * .07)], .005, "rust", 3)


from make_places_b import district, galleries, deep, parts      # noqa: E402  (the second half: the closed district and what lies under it)
from make_places_c import woods      # noqa: E402  (the way through the woods: the camp, the hunter's cabin, the lookout, the bar across the way)

if __name__ == "__main__":
    want = sys.argv[1:]
    for fn in (station, station_ext, district, galleries, deep, parts, woods):
        if not want or fn.__name__ in want:
            fn()
    finish()
