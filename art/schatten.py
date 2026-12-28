"""Update 213 Schattentheater: Handschatten als bewegliche Umrisse. Aufruf (braucht shapely, numpy, PIL):
python3 art/schatten.py            schreibt schattenfiguren.gd und icons/sh_*.png
python3 art/schatten.py ORDNER     dazu ein Kontrollbild, je Figur in Ruhe und in Bewegung
Einheiten: die Leinwand ist 320 x 180, die Figur steht um (0, 0), y nach unten, schaut nach rechts.
Ein Teil: Fläche, Drehpunkt, Eltern-Teil, Drehung bei der Bewegung, Wippen (Größe, Tempo, Versatz), Schieben bei der Bewegung."""
import math, sys, os, json
import numpy as np
from shapely.geometry import Polygon, Point, LineString, MultiPolygon
from shapely.ops import unary_union
from shapely import affinity

def glatt(p, n=7, zu=True):
    """Catmull-Rom durch alle Punkte. Ein Punkt mit drittem Wert 1 bleibt eine Ecke"""
    out = []; m = len(p)
    for i in range(m if zu else m - 1):
        a, b, c, d = p[(i-1) % m], p[i], p[(i+1) % m], p[(i+2) % m]
        if not zu:
            a = p[max(i-1, 0)]; d = p[min(i+2, m-1)]
        b0, c0 = np.array(b[:2], float), np.array(c[:2], float)
        t1 = np.zeros(2) if len(b) > 2 else (c0 - np.array(a[:2], float)) * .5
        t2 = np.zeros(2) if len(c) > 2 else (np.array(d[:2], float) - b0) * .5
        for k in range(n):
            t = k / n; t_2 = t*t; t_3 = t_2*t
            out.append((2*t_3-3*t_2+1)*b0 + (t_3-2*t_2+t)*t1 + (-2*t_3+3*t_2)*c0 + (t_3-t_2)*t2)
    if not zu: out.append(np.array(p[-1][:2], float))
    return out

def F(*p, n=7): return Polygon(glatt(p, n)).buffer(0)
def finger(*p, n=6):
    """Finger: Punkte (x, y, Dicke), rund an beiden Enden"""
    q = glatt([a[:2] for a in p], n, False)
    r = np.interp(np.linspace(0, len(p)-1, len(q)), range(len(p)), [a[2] for a in p])
    # leichte Gelenke, damit es Finger bleiben und keine Schläuche
    kr = [Point(*a).buffer(b, 6) for a, b in zip(q, r)]
    return unary_union([unary_union([kr[i], kr[i+1]]).convex_hull for i in range(len(kr)-1)])
def kreis(x, y, r, ry=None):
    return affinity.scale(Point(x, y).buffer(r, 8), 1, (ry or r) / r)
def U(*a): return unary_union(a).buffer(.8).buffer(-1.6).buffer(.8)
def arm(x, y, dx, w1=15, w2=19, lang=190):
    """Unterarm vom Handgelenk nach unten aus dem Bild"""
    return F((x-w1, y, 1), (x+w1, y, 1), (x+dx+w2, y+lang*.55), (x+dx*1.8+w2+3, y+lang, 1), (x+dx*1.8-w2-3, y+lang, 1), (x+dx-w2, y+lang*.55))

FIG = {}
def fig(name, *teile): FIG[name] = teile
def T(fl, dreh=(0, 0), eltern=-1, w=0.0, wippe=(0, 1, 0), schieb=(0, 0), loch=None):
    return dict(f=fl, d=dreh, e=eltern, w=w, i=wippe, s=schieb, l=loch or [])

# ------------------------------------------------------------------ Vogel: zwei Hände, Daumen verhakt, die Finger sind die Federn
def fluegel(s):
    p = [finger((s*6, 8, 13), (s*30, -4, 15), (s*46, -10, 13)),
         finger((s*34, -8, 10), (s*68, -34, 7.5), (s*100, -50, 4.5)), finger((s*38, -4, 10), (s*78, -20, 7.5), (s*112, -28, 4.5)),
         finger((s*38, 2, 10), (s*78, -4, 7.2), (s*110, -4, 4.3)), finger((s*30, 8, 9), (s*64, 12, 6.5), (s*92, 18, 4))]
    return U(*p)
fig("vogel",
    T(U(F((-9, -14), (0, -20), (9, -14), (13, 6), (9, 30), (0, 38), (-9, 30), (-13, 6)), finger((0, -14, 10), (4, -30, 9.5), (10, -36, 9)), F((14, -42, 1), (32, -33, 1), (14, -29, 1)),
        F((-6, 30, 1), (6, 30, 1), (15, 60), (4, 54), (0, 64), (-4, 54), (-15, 60))), wippe=(.03, 2, 0), loch=[kreis(11, -38, 2.3)]),
    T(fluegel(-1), (-6, 6), 0, .72, (.07, 2.2, 0)), T(fluegel(1), (6, 6), 0, -.72, (-.07, 2.2, 0)))

# ------------------------------------------------------------------ Hund: Hand von der Seite, Daumen = Ohr, kleiner Finger = Kiefer
fig("hund",
    T(U(F((-36, 4), (-32, -26), (-12, -42), (12, -37), (24, -20), (46, -16), (62, -13), (67, -2), (62, 8), (34, 12), (10, 20), (0, 40), (4, 62), (-46, 62), (-40, 30)), kreis(61, -13, 8.5, 7.5), arm(-22, 52, -12, 21, 24)), (-24, 64), w=-.10, wippe=(.03, 1.3, 0),
      loch=[kreis(11, -17, 4.4, 5.2)]),
    T(U(F((-2, 10), (20, 11), (44, 11), (55, 15), (50, 24), (26, 25), (0, 26))), (0, 14), 0, .46, (.02, 2.1, 0)),
    T(U(finger((22, 17, 5), (40, 22, 5.5), (50, 32, 6))), (8, 14), 0, .30, (.05, 5, 0)),
    T(F((-12, -40), (-34, -40), (-54, -22), (-62, 6), (-54, 28), (-38, 26), (-24, 4), (-10, -22)), (-14, -34), 0, .85, (.06, 2.6, 1)),
    T(Polygon(), (-14, -34), 3, loch=[LineString(glatt([(-10, -32), (-13, -14), (-26, 6), (-36, 22)], 7, False)).buffer(1.7)]))

# ------------------------------------------------------------------ Hase: zwei Finger = Ohren, Faust = Kopf, Pfoten vorn
fig("hase",
    T(U(F((-28, -12), (-12, -29), (12, -28), (31, -14), (38, -1), (31, 10), (12, 17), (-6, 22), (-26, 16)), F((-26, 8), (4, 14), (17, 40), (12, 66), (-34, 66), (-40, 34)), arm(-12, 58, -10, 21, 23)), (-10, 60), w=.04, wippe=(.025, 1.6, 0),
      loch=[kreis(11, -10, 4.0, 4.6)]),
    T(U(finger((-4, -20, 9), (-8, -56, 9.5), (-2, -92, 5))), (-3, -20), 0, -.55, (.09, 1.9, 0)),
    T(U(finger((-18, -16, 9), (-36, -48, 9.5), (-42, -82, 5))), (-17, -16), 0, -.38, (.10, 1.9, 1.4)),
    T(U(finger((6, 14, 7), (22, 14, 6), (31, 12, 4.5))), (4, 12), 0, .26, (.03, 7, 0)),
    T(U(finger((4, 34, 7.5), (24, 38, 6.5), (36, 32, 6.5))), (6, 36), 0, -.75, (.08, 2.4, 0)),
    T(U(finger((2, 48, 7.5), (22, 54, 6.5), (34, 50, 6.5))), (4, 50), 0, -.55, (.08, 2.4, 2)))

# ------------------------------------------------------------------ Krokodil: beide Unterarme sind die Kiefer, Fingerspitzen die Zähne
def zaehne(x0, x1, n, y, h, hoch=1):
    s = (x1-x0)/n
    return unary_union([Polygon([(x0+i*s+1, y), (x0+(i+1)*s-1, y), (x0+(i+.5)*s, y+h*hoch)]) for i in range(n)])
fig("krokodil",
    T(U(F((-190, -8, 1), (-90, -10), (-52, -16), (-34, -8), (-24, 10), (-40, 34), (-90, 38), (-190, 44, 1))), (-60, 12), wippe=(.015, 1.2, 0)),
    T(unary_union([U(F((-60, 10), (-52, -14), (-40, -30), (-26, -31), (-16, -18), (10, -13), (50, -10), (78, -16), (92, -11), (94, 0), (84, 5), (-28, 11)), kreis(83, -13, 8)), zaehne(-8, 90, 7, 2.5, 13)]), (-46, 10), 0, -.52, (.02, 1.4, 0),
      loch=[kreis(-31, -21, 4.2)]),
    T(unary_union([U(F((-60, 8), (-28, 13), (80, 14), (88, 19), (82, 27), (30, 31), (-30, 38), (-58, 34))), zaehne(0, 84, 6, 16, 11, -1)]), (-46, 16), 0, .30, (-.02, 1.4, 0)),
    T(unary_union([Polygon([(-150+i*19, -4), (-132+i*19, -4), (-141+i*19, -19)]) for i in range(5)]), (0, 0), 0))

# ------------------------------------------------------------------ Affe: Faust mit zwei runden Ohren, ein Arm kratzt am Kopf, Schwanz aus dem kleinen Finger
fig("affe",
    T(U(F((-24, 26), (0, 20), (24, 26), (32, 54), (30, 84), (-30, 84), (-32, 54)), arm(0, 78, -6, 24, 24)), (0, 80), wippe=(.03, 1.5, 0)),
    T(U(F((-29, -22), (-16, -40), (0, -36), (16, -40), (29, -22), (30, -2), (24, 18), (10, 29), (-10, 29), (-24, 18), (-30, -2)), kreis(-36, -10, 14.5, 15.5), kreis(36, -10, 14.5, 15.5), finger((0, -34, 6), (3, -46, 4), (10, -50, 2.5))), (0, 24), 0, .16, (.06, 1.5, .6),
      loch=[kreis(-11, -12, 4.6, 5.6), kreis(11, -12, 4.6, 5.6), kreis(-36, -10, 6, 7), kreis(36, -10, 6, 7), kreis(-3.4, 1.5, 1.7), kreis(3.4, 1.5, 1.7), F((-14, 9), (-6, 13), (0, 14), (6, 13), (14, 9), (8, 18), (0, 20.5), (-8, 18))]),
    T(U(finger((24, 38, 9), (52, 48, 8), (62, 22, 7.5))), (26, 40), 0, -.35, (.05, 1.5, 0)),
    T(U(finger((62, 24, 7.5), (58, 2, 7), (50, -14, 7)), finger((50, -10, 5), (40, -20, 4)), finger((52, -14, 5), (46, -26, 4))), (62, 22), 2, -.25, (.10, 6, 0)),
    T(U(finger((-24, 38, 9), (-46, 58, 8), (-36, 80, 7.5))), (-26, 40), 0, 1.5, (.06, 1.5, 1)),
    T(U(finger((-20, 78, 7), (-54, 88, 6.5), (-84, 70, 6), (-90, 38, 5.5), (-74, 22, 5), (-62, 36, 4.5))), (-24, 80), 0, .16, (.09, 1.7, 0)))

# ------------------------------------------------------------------ Elefant: Mittelfinger = Rüssel (vier Glieder), Zeigefinger = Stoßzahn, zweite Hand = Ohr
fig("elefant",
    T(U(F((-52, -8), (-40, -42), (-6, -56), (28, -46), (46, -22), (48, 4), (34, 24), (8, 36), (-20, 54), (-60, 50), (-64, 20)), arm(-34, 44, -14, 28, 30)), (-30, 80), w=-.05, wippe=(.02, 1.1, 0),
      loch=[F((16, -22), (24, -27), (32, -21), (24, -17))]),
    T(U(finger((38, -4, 17), (52, 12, 14), (56, 26, 12.5))), (38, 0), 0, -.62, (.05, 1.4, 0)),
    T(U(finger((56, 24, 12.5), (58, 44, 10.5))), (56, 26), 1, -.62, (.06, 1.4, .5)),
    T(U(finger((58, 42, 10.5), (56, 62, 8.5))), (58, 44), 2, -.62, (.08, 1.4, 1)),
    T(U(finger((56, 60, 8.5), (62, 76, 6.5), (72, 80, 5.5))), (56, 62), 3, -.55, (.10, 1.4, 1.5)),
    T(U(finger((22, 20, 7), (36, 40, 5), (54, 44, 2))), (24, 20), 0, 0),
    T(U(F((-20, -40), (-46, -58), (-78, -50), (-92, -20), (-84, 14), (-62, 34), (-40, 24), (-24, 0))), (-24, -14), 0, .30, (.07, 2.0, 0)),
    T(Polygon(), (0, 0), 0, loch=[LineString(glatt([(-23, -36), (-14, -16), (-22, 6), (-40, 26)], 7, False)).buffer(1.9)]))

# ------------------------------------------------------------------ Hirsch: gespreizte Finger beider Hände sind das Geweih
def geweih(s, x, y):
    return U(finger((x, y, 7), (x+s*14, y-22, 6.2), (x+s*32, y-46, 5.2), (x+s*34, y-72, 3)), finger((x+s*11, y-18, 5.2), (x-s*4, y-34, 4.2), (x-s*5, y-50, 2.8)),
             finger((x+s*22, y-32, 5), (x+s*42, y-36, 4), (x+s*54, y-50, 2.8)), finger((x+s*29, y-42, 4.6), (x+s*14, y-60, 3.8), (x+s*13, y-74, 2.6)))
fig("hirsch",
    T(U(F((-26, -4), (-18, -26), (2, -34), (20, -26), (36, -8), (60, 6), (66, 15), (60, 22), (40, 21), (16, 22), (4, 40), (4, 70), (-42, 72), (-34, 30)), kreis(61, 12, 6), arm(-18, 62, -12, 22, 24)), (-20, 80), w=-.10, wippe=(.02, 1.1, 0),
      loch=[F((8, -15), (15, -18), (21, -12), (14, -9))]),
    T(geweih(-1, -8, -26), (-8, -24), 0, -.13, (.03, 1.3, 0)), T(geweih(1, 6, -28), (6, -26), 0, .13, (.03, 1.3, 1)),
    T(U(finger((14, 20, 8), (34, 26, 6), (52, 27, 5))), (12, 18), 0, .34, (.02, 1.8, 0)),
    T(U(F((-16, -18), (-34, -26), (-50, -20), (-36, -10), (-20, -8))), (-18, -16), 0, .4, (.12, 2.2, 0)))

# ------------------------------------------------------------------ Schnecke: Faust = Haus, zwei Finger = Fühler
def spirale():
    p = [(-20 + (5+a*4.9)*math.cos(a*1.0+.6), -18 + (5+a*4.9)*math.sin(a*1.0+.6)) for a in np.linspace(0, 8.2, 60)]
    q = LineString(p[:46]).buffer(2.3)
    return q
fig("schnecke",
    T(U(F((-190, 34, 1), (-90, 26), (-40, 20), (20, 20), (44, 14), (56, -6), (68, -16), (84, -14), (92, 0), (88, 18), (72, 36), (40, 46), (-60, 50), (-190, 56, 1))), (-60, 36), wippe=(.012, 1.0, 0), schieb=(16, 0),
      loch=[kreis(80, -1, 2.6), LineString(glatt([(90, 12), (82, 15), (75, 12)], 5, False)).buffer(1.2)]),
    T(U(kreis(-20, -16, 45, 43)), (-20, 26), 0, -.05, (.02, 1.0, 1), schieb=(-14, 0), loch=[spirale()]),
    T(U(finger((72, -8, 5), (70, -30, 4), (66, -46, 3.6)), kreis(66, -50, 6.5)), (72, -8), 0, -.35, (.10, 1.7, 0)),
    T(U(finger((82, -8, 5), (92, -28, 4), (98, -42, 3.6)), kreis(100, -46, 6.5)), (82, -8), 0, .35, (.10, 1.7, 1.5)))

# ------------------------------------------------------------------ Krabbe: beide Hände nebeneinander, Zeigefinger und Daumen sind die Scheren
def schere(s):
    a = U(finger((s*32, 4, 8), (s*62, 2, 8), (s*72, -22, 9)), F((s*62, -20), (s*82, -20), (s*90, -36), (s*84, -58), (s*70, -40), (s*62, -30)))
    b = U(F((s*64, -18), (s*76, -30), (s*62, -44), (s*50, -60), (s*48, -40), (s*54, -24)))
    return a, b
teile = [T(U(F((-44, 6), (-30, -14), (0, -21), (30, -14), (44, 6), (34, 26), (0, 34), (-34, 26))), (0, 10), wippe=(.03, 2, 0),
           loch=[LineString(glatt([(-12, 13), (0, 19), (12, 13)], 6, False)).buffer(1.8)])]
for s in (-1, 1):
    teile.append(T(U(finger((s*12, -14, 4.5), (s*14, -32, 4)), kreis(s*14, -38, 8.5)), (s*12, -14), 0, s*.18, (s*.08, 2.3, 0), loch=[kreis(s*14, -39, 3.6)]))
for s in (-1, 1):
    a, b = schere(s); k = len(teile)
    teile.append(T(a, (s*34, 4), 0, -s*.16, (s*.06, 2, .5)))
    teile.append(T(b, (s*66, -20), k, -s*.42 - s*.0, (0, 1, 0)))
for s in (-1, 1):
    for i in range(3):
        x = s*(36 - i*9)
        teile.append(T(U(finger((x, 14 + i*5, 6.5), (s*(68 - i*14), 26 + i*9, 5.6), (s*(76 - i*16), 56 + i*4, 3.4))), (x, 14 + i*5), 0, s*(.2 if i % 2 else -.2), (.11, 9, i*2.1 + (0 if s > 0 else 1.5))))
teile.append(T(U(arm(-22, 26, -26, 13, 17), arm(22, 26, 26, 13, 17)), (0, 40), 0))
fig("krabbe", *teile)

# ------------------------------------------------------------------ Opa: Mütze, dicke Nase, Bart. Der Daumen ist das Kinn
fig("opa",
    T(U(F((-46, -26), (-20, -31), (30, -29), (34, -20), (39, -12, 1), (58, -7), (65, 4), (56, 14), (40, 13), (35, 16), (43, 21), (38, 26), (12, 27), (-2, 44), (-6, 70), (-50, 72), (-44, 30), (-50, 4)), kreis(-42, -4, 11), arm(-28, 62, -10, 23, 25)), (-20, 70), w=.03, wippe=(.03, 1.4, 0),
      loch=[F((17, -15), (24, -18), (30, -13), (23, -10)), LineString([(12, -21), (31, -24)]).buffer(1.6)]),
    T(U(F((-50, -28, 1), (-52, -44), (-40, -64), (-8, -72), (22, -62), (32, -40), (32, -30)), finger((20, -31, 6), (46, -30, 5.5), (64, -25, 4.5)), kreis(-10, -74, 9)), (-30, -30), 0, -.13, (.02, 1.4, .5)),
    T(U(F((0, 26), (20, 28), (38, 29), (44, 36), (38, 48), (33, 66), (22, 84), (14, 66), (4, 60), (-4, 42))), (-2, 30), 0, .26, (.03, 1.4, 1)))

def tiefer(name, y):
    for q in FIG[name]:
        q["f"] = affinity.translate(q["f"], 0, y); q["l"] = [affinity.translate(l, 0, y) for l in q["l"]]; q["d"] = (q["d"][0], q["d"][1] + y)
tiefer("hirsch", 22); tiefer("hase", 18); tiefer("vogel", 10); tiefer("elefant", -8); tiefer("opa", 4)

# ================================================================== Rechnen wie im Spiel, Bild malen, ausgeben

def lage(teile, a, t):
    """wie schattenfiguren.gd lage(): Matrix je Teil"""
    out = []
    for q in teile:
        w = q["w"]*a + q["i"][0]*math.sin(t*q["i"][1] + q["i"][2]); c, s = math.cos(w), math.sin(w); x, y = q["d"]
        m = np.array([[c, -s, x - c*x + s*y + q["s"][0]*a], [s, c, y - s*x - c*y + q["s"][1]*a], [0, 0, 1]])
        out.append(m if q["e"] < 0 else out[q["e"]] @ m)
    return out

def polys(g):
    if g.is_empty: return []
    l = list(g.geoms) if hasattr(g, "geoms") else [g]
    return [x for x in l if x.geom_type == "Polygon" and x.area > 1]

def bild(name, a, t, gr=2.0, B=320, H=180, ab=(0, 0), hg=255, fg=0, weich=1.2):
    from PIL import Image, ImageDraw, ImageFilter
    im = Image.new("L", (int(B*gr*2), int(H*gr*2)), hg); d = ImageDraw.Draw(im)
    M = lage(FIG[name], a, t); k = gr*2
    um = lambda pts, m: [((m[0,0]*x+m[0,1]*y+m[0,2]+ab[0]+B/2)*k, (m[1,0]*x+m[1,1]*y+m[1,2]+ab[1]+H/2)*k) for x, y in pts]
    for q, m in zip(FIG[name], M):
        for p in polys(q["f"]): d.polygon(um(p.exterior.coords, m), fill=fg)
    for q, m in zip(FIG[name], M):
        for l in q["l"]:
            for p in polys(l): d.polygon(um(p.exterior.coords, m), fill=hg)
    return im.filter(ImageFilter.GaussianBlur(weich*2)).resize((int(B*gr), int(H*gr)), Image.LANCZOS)

if __name__ == "__main__":
    from PIL import Image, ImageDraw
    hier = os.path.dirname(os.path.abspath(__file__)) + "/../"
    if len(sys.argv) > 1:
        W = Image.new("L", (3*400, len(FIG)*225), 255)
        for i, n in enumerate(FIG):
            for j, (a, t) in enumerate([(0, 0), (.5, .4), (1, .9)]):
                W.paste(bild(n, a, t, 1.25), (j*400, i*225))
            ImageDraw.Draw(W).text((5, i*225+5), n, fill=120)
        W.save(sys.argv[1] + "/schatten.png"); sys.exit()
    r = lambda p: "PackedVector2Array([%s])" % ", ".join("%g, %g" % (round(x, 1), round(y, 1)) for x, y in p)
    def aus(g):
        return "[%s]" % ", ".join(r(list(p.simplify(.35).exterior.coords)[:-1]) for p in polys(g))
    z = ["extends RefCounted", "## Handschatten fürs Schattentheater (schattentheater.gd). Geschrieben von art/schatten.py, nicht von Hand ändern.",
         "## Je Teil: [Flächen, Löcher, Drehpunkt, Eltern-Teil, Drehung bei der Bewegung, Wippen (Größe, Tempo, Versatz), Schieben]", "",
         "static var TEILE := {"]
    for n, tt in FIG.items():
        z.append('\t"%s": [' % n)
        for q in tt:
            l = [p for g in q["l"] for p in polys(g)]
            z.append("\t\t[%s, %s, Vector2(%g, %g), %d, %g, Vector3(%g, %g, %g), Vector2(%g, %g)]," % (aus(q["f"]), aus(MultiPolygon(l)) if l else "[]", *q["d"], q["e"], q["w"], *q["i"], *q["s"]))
        z.append("\t],")
    z += ["}", ""]
    open(hier + "schattenfiguren.gd", "w").write("\n".join(z).replace("Vector2Array([", "Vector2Array(["))
    for n in FIG:  # Bild für Knöpfe und Wünsche: dunkler Schatten auf warmem Rund
        s = bild(n, .35, .3, 1.0, 230, 230, (0, 8), 255, 0, .6).resize((112, 112), Image.LANCZOS)
        m = Image.new("L", (512, 512), 0); ImageDraw.Draw(m).ellipse((8, 8, 504, 504), fill=255); m = m.resize((128, 128), Image.LANCZOS)
        im = Image.new("RGB", (128, 128), (255, 214, 130)); al = Image.new("L", (128, 128), 255); al.paste(s, (8, 8))
        im = Image.composite(im, Image.new("RGB", (128, 128), (52, 28, 16)), al); im.putalpha(m)
        im.save(hier + "icons/sh_%s.png" % n)
    print(len(FIG), "Figuren")
