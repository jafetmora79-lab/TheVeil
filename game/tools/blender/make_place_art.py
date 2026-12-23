"""THE VEIL - the picture sheet of the places of Chapters 13 - 16 (station, guard office, galleries, chambers): signs, plates, dials, papers, the tunnel map, the mimic board.
   python3 game/tools/blender/make_place_art.py      ->  game/prototypes/places/sheet_en.png, sheet_es.png, sheet.json (where each panel is)
Every word comes from TEXT, one line per language: nothing with letters is drawn anywhere else. make_places.py puts the panels on the models."""
import json, math, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from art_kit import C
from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "prototypes", "places")
W, H = 1536, 1028
TEXT = {
    "stores": ("STORES", "ALMACEN"), "control": ("CONTROL ROOM", "SALA DE CONTROL"), "lower": ("LOWER ACCESS", "ACCESO INFERIOR"), "office": ("OFFICE", "OFICINA"), "exit": ("EXIT", "SALIDA"),
    "fuses": ("SPARE FUSES", "FUSIBLES"), "mainfuse": ("MAIN FUSE", "FUSIBLE PRINCIPAL"), "tools": ("TOOLS", "HERRAMIENTAS"), "firstaid": ("FIRST AID  -  SUPPLIES", "BOTIQUIN  -  SUMINISTROS"),
    "door": ("DOOR", "PUERTA"), "push": ("PUSH", "PULSAR"), "sealed": ("SEALED  -  DO NOT REOPEN", "SELLADO  -  NO REABRIR"), "winch": ("GATE WINCH", "TORNO DE LA VERJA"),
    "turn": ("TURN TO OPEN", "GIRAR PARA ABRIR"), "kept": ("CRANK KEPT IN GUARD OFFICE", "MANIVELA EN LA GARITA"), "guard": ("GUARD OFFICE", "GARITA"), "crank": ("GATE CRANK", "MANIVELA"),
    "hv": ("DANGER", "PELIGRO"), "hv2": ("HIGH VOLTAGE", "ALTA TENSION"), "chamber": ("CHAMBER", "CAMARA"), "surface": ("SURFACE", "SUPERFICIE"), "hoist": ("SLAB HOIST", "TORNO DE LA LOSA"),
    "tunnel": ("SERVICE TUNNEL", "TUNEL DE SERVICIO"), "farm": ("TO FARM ROAD", "A LA CARRETERA"), "pump": ("PUMP 2  -  OUT OF ORDER", "BOMBA 2  -  AVERIADA"),
    "power": ("STATION POWER", "ENERGIA"), "grid": ("GREYHAVEN  -  DISTRIBUTION", "GREYHAVEN  -  DISTRIBUCION"), "nopower": ("NO POWER - NO DOOR", "SIN ENERGIA NO ABRE"),
    "map": ("SERVICE TUNNELS", "TUNELES DE SERVICIO"), "log": ("LOWER LEVEL SEALED", "NIVEL INFERIOR SELLADO"), "log2": ("DO NOT REOPEN", "NO REABRIR"), "report": ("INSPECTION REPORT", "INFORME DE INSPECCION"),
    "vib": ("VIBRATION PERSISTS", "LA VIBRACION PERSISTE"), "note": ("NOT TO BE OPENED", "NO DEBE ABRIRSE"), "stairs": ("GALLERY 7", "GALERIA 7"), "records": ("RECORDS", "REGISTROS")}
CREAM, INK, RED, YEL, GRN, STEEL, DARK, PAPER = (206, 198, 172), (30, 30, 30), (150, 34, 26), (206, 164, 42), (42, 84, 62), (120, 124, 122), (22, 23, 24), (188, 178, 146)
P = {}


def panel(name, w, h):
    def deco(fn):
        P[name] = (w, h, fn)
        return fn
    return deco


def wear(c, k=.35):
    c.cloud((70, 52, 36), k, 26, .55)
    c.shade(.45)
    c.grain(6)


def plate(name, key, w, h, bg, fg, fnt="oswald", arrow=0, second=None, edge=True):
    def fn(c, t):
        c.rect(0, 0, w, h, bg)
        if edge:
            c.rect(4, 4, w - 4, h - 4, bg, 3, fg, 2)
        x0, x1 = 12, w - 12
        if arrow:
            a = h * .5
            ax = w - 12 - a if arrow > 0 else 12 + a
            s = 1 if arrow > 0 else -1
            c.rect(min(ax, ax - s * a * .9), h / 2 - a * .13, max(ax, ax - s * a * .9), h / 2 + a * .13, fg)
            c.poly([(ax - s * 2, h / 2 - a * .45), (ax + s * a * .8, h / 2), (ax - s * 2, h / 2 + a * .45)], fg)
            if arrow > 0: x1 = w - 24 - a * 1.9
            else: x0 = 24 + a * 1.9
        if second:
            c.text(t(key), (x0 + x1) / 2, h * .34, x1 - x0, h * .34, fnt, fg)
            c.text(t(second), (x0 + x1) / 2, h * .7, x1 - x0, h * .2, fnt, fg)
        else:
            c.text(t(key), (x0 + x1) / 2, h / 2, x1 - x0, h * .55, fnt, fg)
        wear(c)
    P[name] = (w, h, fn)


plate("s_stores", "stores", 256, 72, GRN, CREAM, arrow=-1)
plate("s_control", "control", 256, 72, GRN, CREAM, arrow=1)
plate("s_lower", "lower", 256, 72, YEL, INK)
plate("d_stores", "stores", 200, 56, CREAM, INK)
plate("d_control", "control", 200, 56, CREAM, INK)
plate("s_office", "office", 200, 56, CREAM, INK)
plate("s_exit", "exit", 176, 64, (24, 96, 56), (226, 232, 220), "archivo-black")
plate("s_fuses", "fuses", 176, 48, CREAM, RED)
plate("s_mainfuse", "mainfuse", 176, 48, YEL, INK)
plate("s_tools", "tools", 176, 48, CREAM, INK)
plate("s_sealed", "sealed", 384, 72, RED, CREAM, "archivo-black")
plate("s_winch", "winch", 384, 128, YEL, INK, "archivo-black", second="kept")
plate("s_guard", "guard", 320, 72, GRN, CREAM)
plate("s_crank", "crank", 176, 48, YEL, INK)
plate("s_chamber_r", "chamber", 256, 72, CREAM, RED, arrow=1)
plate("s_chamber_l", "chamber", 256, 72, CREAM, RED, arrow=-1)
plate("s_surface_l", "surface", 256, 72, GRN, CREAM, arrow=-1)
plate("s_surface_r", "surface", 256, 72, GRN, CREAM, arrow=1)
plate("s_hoist", "hoist", 256, 56, YEL, INK, "archivo-black")
plate("s_tunnel", "tunnel", 384, 112, GRN, CREAM, arrow=1, second="farm")
plate("s_pump", "pump", 256, 56, CREAM, RED)
plate("s_power", "power", 256, 56, CREAM, INK)
plate("s_nopower", "nopower", 200, 48, RED, CREAM)
plate("s_records", "records", 160, 48, PAPER, INK, "special-elite")
plate("s_stairs", "stairs", 256, 72, YEL, INK)


@panel("s_firstaid", 256, 72)
def _(c, t):
    c.rect(0, 0, 256, 72, (222, 220, 208))
    c.rect(26, 10, 44, 62, RED); c.rect(9, 27, 61, 45, RED)
    c.text(t("firstaid"), 162, 36, 172, 26, "oswald", INK)
    wear(c, .25)


@panel("s_hv", 144, 176)
def _(c, t):
    c.rect(0, 0, 144, 176, YEL); c.rect(4, 4, 140, 172, YEL, 4, INK, 3)
    c.poly([(84, 14), (44, 74), (70, 74), (54, 116), (102, 54), (76, 54)], INK)
    c.text(t("hv"), 72, 132, 120, 22, "archivo-black", RED)
    c.text(t("hv2"), 72, 156, 120, 14, "oswald", INK)
    wear(c, .3)


@panel("s_turn", 192, 192)
def _(c, t):
    c.rect(0, 0, 192, 192, YEL); c.rect(4, 4, 188, 188, YEL, 4, INK, 3)
    c.arc(96, 80, 52, 52, 150, 420, INK, 11)
    a = math.radians(60); x, y = 96 + 52 * math.cos(a), 80 + 52 * math.sin(a)
    c.poly([(x - 26, y + 6), (x + 8, y - 24), (x + 12, y + 18)], INK)
    c.text(t("turn"), 96, 166, 168, 22, "archivo-black", RED)
    wear(c, .25)


@panel("p_button", 128, 176)
def _(c, t):                                            # the face of the door button's box
    c.rect(0, 0, 128, 176, YEL)
    c.rect(6, 6, 122, 170, (58, 60, 60), 6)
    c.text(t("door"), 64, 24, 96, 20, "archivo-black", CREAM)
    c.ell(64, 92, 42, 42, (36, 36, 36)); c.ell(64, 92, 38, 38, YEL)
    c.text(t("push"), 64, 156, 96, 18, "archivo-black", CREAM)
    wear(c, .2)


@panel("hazard", 512, 32)
def _(c, t):
    c.rect(0, 0, 512, 32, YEL)
    for i in range(-1, 17):
        c.poly([(i * 32, 32), (i * 32 + 16, 32), (i * 32 + 32, 0), (i * 32 + 16, 0)], (28, 27, 25))
    wear(c, .4)


def dial(name, lo, hi, red_from):
    def fn(c, t):
        c.rect(0, 0, 96, 96, (40, 42, 42)); c.ell(48, 48, 45, 45, (18, 18, 18)); c.ell(48, 48, 40, 40, CREAM)
        for i in range(11):
            a = math.radians(-220 + i * 26)
            col = RED if i >= red_from else INK
            c.line([(48 + 30 * math.cos(a), 48 + 30 * math.sin(a)), (48 + 38 * math.cos(a), 48 + 38 * math.sin(a))], col, 2.4)
        a = math.radians(-220 + lo * 26)
        c.line([(48, 48), (48 + 30 * math.cos(a), 48 + 30 * math.sin(a))], RED, 2.6)
        c.ell(48, 48, 5, 5, INK)
        c.text(hi, 48, 74, 24, 11, "oswald", INK)
        wear(c, .15)
    P[name] = (96, 96, fn)


dial("dial_v", 0, "V", 9); dial("dial_a", 1, "A", 8); dial("dial_p", 3, "BAR", 7)


@panel("switches", 192, 96)
def _(c, t):
    c.rect(0, 0, 192, 96, (74, 80, 76))
    for i in range(8):
        x = 16 + (i % 4) * 46; y = 10 + (i // 4) * 44
        c.rect(x, y, x + 22, y + 32, (24, 24, 24), 3)
        c.rect(x + 4, y + (4 if i in (2, 5) else 16), x + 18, y + (16 if i in (2, 5) else 28), (170, 60, 40) if i in (2, 5) else (120, 120, 116), 2)
        c.rect(x + 26, y + 6, x + 40, y + 12, CREAM)
    wear(c, .3)


@panel("radio", 192, 112)
def _(c, t):
    c.rect(0, 0, 192, 112, (52, 54, 48)); c.rect(3, 3, 189, 109, (52, 54, 48), 6, (22, 22, 20), 2)
    for j in range(9):
        for i in range(9):
            c.ell(18 + i * 8, 26 + j * 8, 2.4, 2.4, (16, 16, 15))
    c.rect(100, 14, 180, 42, (180, 160, 96)); [c.line([(106 + i * 8, 18), (106 + i * 8, 28 if i % 2 else 34)], INK, 1.4) for i in range(9)]
    c.line([(148, 14), (148, 42)], RED, 2)
    for x in (116, 164):
        c.ell(x, 74, 15, 15, (20, 20, 20)); c.ell(x, 74, 11, 11, (112, 108, 96)); c.line([(x, 74), (x + 7, 66)], INK, 2)
    c.text("PWD-3", 140, 100, 50, 9, "oswald", CREAM)
    wear(c, .2)


@panel("symbol", 128, 128)
def _(c, t):
    c.rect(0, 0, 128, 128, (96, 90, 80)); sym(c, 64, 64, 54, (24, 21, 18), 6); wear(c, .3)


def sym(c, x, y, r, col, w):
    c.arc(x, y, r * .72, r * .72, 0, 360, col, w)
    c.line([(x, y - r * .84), (x, y + r * .84)], col, w)
    for s in (-1, 1):
        c.line([(x, y - r * .24), (x + s * r * .5, y - r * .24 - r * .45)], col, w)


def hand(c, x0, x1, y0, y1, n, col, seed, heavy=()):
    """lines of handwriting: words as small waves"""
    r = random.Random(seed)
    for i in range(n):
        y = y0 + (y1 - y0) * (i + .5) / n
        x = x0
        end = x1 - r.random() * (x1 - x0) * .25
        while x < end:
            w = r.uniform(8, 26)
            pts = [(x + w * k / 8, y + r.uniform(-1, 1) * 3) for k in range(9)]
            c.line(pts, col, 2.0 if i in heavy else 1.2)
            x += w + 5


def paper(c, w, h, col=PAPER):
    c.rect(0, 0, w, h, col); c.cloud((120, 96, 58), .4, 30, .5)


@panel("map_old", 384, 288)
def _(c, t):                                            # the old map of the tunnels: this building, the way down, the chamber ringed in red with the symbol beside it
    paper(c, 384, 288, (196, 184, 146))
    B = (52, 62, 84)
    c.rect(8, 8, 376, 280, None, 0, B, 2)
    c.text(t("map"), 110, 26, 180, 18, "special-elite", B)
    c.rect(40, 60, 96, 116, None, 0, B, 2.5); c.text("3", 68, 88, 20, 26, "special-elite", B)
    for a, b in (((68, 116), (68, 216)), ((78, 116), (78, 206)), ((78, 206), (228, 206)), ((68, 216), (228, 216))):
        c.line([a, b], B, 2)
    for i in range(7):
        c.line([(68, 124 + i * 10), (78, 124 + i * 10)], B, 1)
    c.rect(228, 178, 292, 246, None, 0, B, 2.5)
    c.line([(292, 200), (356, 200)], B, 1.2); c.line([(292, 208), (356, 208)], B, 1.2)
    c.arc(260, 212, 54, 50, 0, 360, (150, 30, 22), 3.5); c.arc(259, 211, 57, 47, 20, 330, (150, 30, 22), 2)
    sym(c, 330, 140, 34, (150, 30, 22), 3)
    hand(c, 116, 210, 60, 110, 3, B, 5)
    c.line([(192, 8), (192, 280)], (150, 136, 100), 2); c.line([(8, 144), (376, 144)], (150, 136, 100), 2)
    wear(c, .3)


@panel("log_page", 288, 192)
def _(c, t):                                            # the maintenance log, open: the same entry over and over
    paper(c, 288, 192)
    for s in (0, 144):
        for i in range(9):
            y = 22 + i * 19
            c.line([(s + 10, y + 7), (s + 134, y + 7)], (130, 140, 150), 1)
            c.text("%d.%d" % (3 + i % 9, 4 + i % 8), s + 22, y, 20, 9, "special-elite", (40, 44, 70))
            c.text(t("log") if i % 2 == 0 else t("log2"), s + 84, y, 90, 10, "special-elite", (40, 44, 70))
    c.rect(140, 0, 148, 192, (110, 96, 70))
    wear(c, .25)


@panel("report", 144, 192)
def _(c, t):
    paper(c, 144, 192, (200, 194, 172)); c.text(t("report"), 72, 18, 120, 12, "special-elite", INK)
    hand(c, 14, 130, 34, 120, 6, (60, 60, 66), 9); c.text(t("vib"), 72, 134, 116, 11, "special-elite", RED); c.line([(14, 143), (130, 143)], RED, 2)
    hand(c, 14, 130, 150, 182, 2, (60, 60, 66), 10); c.ell(110, 160, 26, 18, None, (90, 60, 40), 3); wear(c, .5)


@panel("note", 144, 192)
def _(c, t):
    paper(c, 144, 192, (206, 200, 170)); hand(c, 12, 132, 14, 84, 5, (34, 38, 66), 21); c.text(t("note"), 72, 100, 124, 13, "special-elite", (34, 38, 66)); c.line([(12, 110), (132, 110)], (34, 38, 66), 2)
    hand(c, 12, 132, 118, 180, 4, (34, 38, 66), 22); wear(c, .3)


@panel("rubbing", 192, 192)
def _(c, t):                                            # the evidence: charcoal rubbed over a sheet laid on the carving
    paper(c, 192, 192, (204, 198, 178)); c.cloud((40, 38, 36), .8, 20, .3); sym(c, 96, 96, 82, (214, 208, 190), 8); c.grain(9)


@panel("old_page", 192, 144)
def _(c, t):
    paper(c, 192, 144, (170, 146, 100)); hand(c, 10, 90, 12, 132, 7, (58, 36, 20), 31); hand(c, 104, 182, 12, 70, 4, (58, 36, 20), 32); sym(c, 143, 104, 30, (58, 36, 20), 3); c.rect(94, 0, 98, 144, (110, 88, 54)); wear(c, .5)


@panel("mimic", 512, 224)
def _(c, t):                                            # the distribution board on the wall of the control room
    c.rect(0, 0, 512, 224, (54, 66, 60)); c.rect(5, 5, 507, 219, None, 4, (24, 28, 26), 4)
    c.text(t("grid"), 256, 24, 380, 20, "oswald", CREAM)
    y = {0: 70, 1: 120, 2: 170}
    for i in range(3):
        c.line([(40, y[i]), (470, y[i])], (190, 60, 44) if i == 0 else (200, 170, 60) if i == 1 else (90, 140, 170), 4)
    r = random.Random(3)
    for k in range(9):
        x = 70 + k * 46; a, b = r.sample([0, 1, 2], 2)
        c.line([(x, y[a]), (x, y[b])], CREAM, 3); c.rect(x - 7, (y[a] + y[b]) / 2 - 7, x + 7, (y[a] + y[b]) / 2 + 7, (24, 28, 26), 0, CREAM, 2)
        c.ell(x, y[a], 6, 6, (60, 18, 14), (20, 20, 20), 2)
    for i in range(3):
        c.rect(20, y[i] - 11, 44, y[i] + 11, INK, 2, CREAM, 2); c.text("ABC"[i], 32, y[i], 12, 14, "oswald", CREAM)
    c.text("ST 3", 460, 200, 50, 14, "oswald", YEL)
    wear(c, .3)


@panel("louvre", 128, 128)
def _(c, t):
    c.rect(0, 0, 128, 128, (70, 74, 72))
    for i in range(9):
        c.rect(8, 8 + i * 13, 120, 16 + i * 13, (28, 30, 30)); c.rect(8, 15 + i * 13, 120, 18 + i * 13, (122, 126, 120))
    wear(c, .5)


@panel("shutter", 256, 224)
def _(c, t):
    c.rect(0, 0, 256, 224, (92, 98, 92))
    for i in range(16):
        c.grad((112, 118, 110), (58, 62, 58), i * 14, i * 14 + 14)
    c.rect(112, 196, 144, 206, INK); wear(c, .7)


@panel("window", 128, 128)
def _(c, t):                                            # a dirty wired pane with the night behind it
    c.grad((74, 88, 104), (40, 48, 58)); c.cloud((120, 124, 120), .5, 30, .45)
    for i in range(-8, 16):
        c.line([(i * 16, 0), (i * 16 + 128, 128)], (36, 42, 48), 1); c.line([(i * 16 + 128, 0), (i * 16, 128)], (36, 42, 48), 1)
    c.shade(.7); c.grain(6)


@panel("coat", 96, 160)
def _(c, t):
    c.rect(0, 0, 96, 160, (176, 88, 24)); c.cloud((70, 40, 20), .5, 24, .4); c.rect(0, 92, 96, 106, (190, 190, 170)); c.rect(16, 0, 28, 160, (190, 190, 170)); c.rect(68, 0, 80, 160, (190, 190, 170)); c.line([(48, 0), (48, 160)], (60, 30, 10), 2); c.shade(.6); c.grain(7)


@panel("keys", 160, 112)
def _(c, t):
    c.rect(0, 0, 160, 112, (110, 84, 54))
    for i in range(10):
        x, y = 20 + (i % 5) * 30, 18 + (i // 5) * 48
        c.ell(x, y, 3, 3, (30, 26, 22))
        if i not in (2, 6, 7):
            c.arc(x, y + 7, 5, 5, 0, 360, (190, 170, 100), 2); c.line([(x, y + 12), (x, y + 28)], (190, 170, 100), 3); c.rect(x - 1, y + 22, x + 6, y + 25, (190, 170, 100))
    wear(c, .3)


@panel("carton", 128, 96)
def _(c, t):
    c.rect(0, 0, 128, 96, (150, 114, 72)); c.rect(0, 40, 128, 50, (180, 150, 104)); c.text(t("records"), 64, 72, 90, 14, "black-ops-one", (60, 40, 24)); wear(c, .5)


@panel("spines", 192, 64)
def _(c, t):
    r = random.Random(8); x = 0
    while x < 192:
        w = r.uniform(8, 17); col = r.choice([(84, 40, 34), (44, 58, 72), (62, 74, 52), (116, 96, 60), (52, 48, 44)])
        c.rect(x, 0, x + w - 1, 64, col); c.rect(x + 2, 12, x + w - 3, 22, CREAM); x += w
    wear(c, .4)


def main():
    todo = sorted(P.items(), key=lambda k: (-k[1][1], -k[1][0], k[0]))
    pos, x, y, row = {}, 4, 4, 0
    for n, (w, h, _) in todo:                               # shelves, tallest first, 4 px apart
        if x + w + 4 > W:
            x, y, row = 4, y + row + 4, 0
        pos[n] = [x, y, w, h]
        x += w + 4; row = max(row, h)
    assert y + row < H, y + row
    for li, lang in enumerate(("en", "es")):
        im = Image.new("RGB", (W, H), (40, 40, 40))
        for n, (w, h, fn) in todo:
            c = C(w, h, (0, 0, 0), sum(map(ord, n)))
            fn(c, lambda k: TEXT[k][li])
            o = c.out()
            px, py = pos[n][:2]
            im.paste(o.resize((w + 4, h + 4)), (px - 2, py - 2)); im.paste(o, (px, py))         # (a 2 px bleed round every panel)
        im.quantize(192, method=Image.MEDIANCUT, dither=Image.FLOYDSTEINBERG).convert("RGB").save(os.path.join(OUT, "sheet_%s.png" % lang), optimize=True)
    json.dump({"size": [W, H], "panels": pos}, open(os.path.join(OUT, "sheet.json"), "w"), indent=0)
    print("used height", y + row, len(P), "panels")


main()
