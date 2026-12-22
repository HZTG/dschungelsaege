# Bilder für die Fenster-Medaillons (icons/f_*.png), die bisher fehlten: Zahnrad, Wappen, Stern, Brief, Glückskarten, Pokal,
# Schnitzfigur, Münzwalze, Buch, Hand mit Winken, Axt-Fund. Blender: z oben, Vorderseite +Y.
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
AUS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "icons")
HOLZ = mat("WoodLight", (0.76, 0.5, 0.27)); DUNKEL = mat("WoodDark", (0.4, 0.24, 0.12)); MESS = mat("Messing", (0.95, 0.7, 0.2), 0.3, 0.5)
EISEN = mat("Eisen", (0.5, 0.54, 0.6), 0.2, 0.5); ROT = mat("TuchRot", (0.82, 0.17, 0.13)); WEISS = mat("PapierHell", (0.97, 0.92, 0.78))
GELB = mat("Gelb", (1.0, 0.78, 0.15)); NACHT = mat("Nacht", (0.12, 0.18, 0.42)); GRUEN = mat("Blatt", (0.32, 0.62, 0.22)); TINTE = mat("Tinte", (0.3, 0.18, 0.1))
OCKER = mat("Ocker", (0.75, 0.32, 0.12)); STEIN = mat("Stein", (0.62, 0.58, 0.5)); LILA = mat("Lila", (0.5, 0.28, 0.7))
P2 = math.pi / 2

def stern(r, dick, loc, m, z=5, inn=0.45, dreh=P2):
    return prism([(math.cos(dreh + i * math.pi / z) * (r if i % 2 == 0 else r * inn), math.sin(dreh + i * math.pi / z) * (r if i % 2 == 0 else r * inn)) for i in range(z * 2)], dick, loc, m, plane='XZ')

def rad(r, zaehne, loc, m):
    pts = []
    for i in range(zaehne):
        a = math.tau * i / zaehne; w = math.tau / zaehne
        for da, q in ((-0.3, 0.76), (-0.2, 1.0), (0.2, 1.0), (0.3, 0.76)):
            pts.append((math.cos(a + da * w) * r * q, math.sin(a + da * w) * r * q))
    return [prism(pts, 0.24, loc, m, plane='XZ', bevel=0.02)]

def bild(name, objs, dir=(0.35, 1.7, 0.35), vor="f_"):
    render_icon(os.path.join(AUS, "%s%s.png" % (vor, name)), objs, size=160, cam_dir=dir)
    for o in objs: o.hide_render = True; o.location.z -= 50

# Einstellungen: großes Eisen-Zahnrad mit Messing-Nabe, kleines Messing-Rad daneben
bild("zahnrad", rad(0.6, 8, (0, 0, 0), EISEN) + [cyl(0.24, 0.32, (0, 0, 0), MESS, 8, (P2, 0, 0)), cyl(0.1, 0.36, (0, 0, 0), TINTE, 8, (P2, 0, 0))] + rad(0.34, 7, (0.72, 0, 0.62), MESS) + [cyl(0.1, 0.3, (0.72, 0, 0.62), TINTE, 8, (P2, 0, 0))])
# Wappen: Schild rot/gold mit Baum
S = [(-0.5, 0.6), (0.5, 0.6), (0.5, 0.0), (0.28, -0.42), (0, -0.66), (-0.28, -0.42), (-0.5, 0.0)]
bild("wappen", [prism([(x * 1.16, z * 1.14) for x, z in S], 0.1, (0, -0.06, 0), MESS, plane='XZ'), prism(S, 0.12, (0, 0.02, 0), ROT, plane='XZ'),
    prism([(-0.3, -0.05), (0.3, -0.05), (0, 0.46)], 0.08, (0, 0.1, 0), GRUEN, plane='XZ'), prism([(-0.34, -0.28), (0.34, -0.28), (0, 0.18)], 0.08, (0, 0.09, 0), GRUEN, plane='XZ'), box((0.12, 0.08, 0.2), (0, 0.09, -0.36), DUNKEL)])
# Sternwarte: Nachtscheibe mit Sternen und Linie
bild("stern", [cyl(0.72, 0.1, (0, -0.06, 0), NACHT, 8, (P2, math.pi / 8, 0)), stern(0.36, 0.1, (0.0, 0.05, 0.12), GELB), stern(0.17, 0.08, (-0.42, 0.05, -0.2), WEISS), stern(0.15, 0.08, (0.4, 0.05, -0.28), WEISS), stern(0.13, 0.08, (0.4, 0.05, 0.4), WEISS)], (0.15, 1.7, 0.15))
# Brief: Umschlag mit rotem Siegel
bild("brief", [box((1.2, 0.1, 0.8), (0, 0, 0), WEISS, 0.02), prism([(-0.6, 0.4), (0.6, 0.4), (0, -0.1)], 0.05, (0, 0.07, 0), mat("PapierBeige", (0.85, 0.72, 0.5)), plane='XZ'), cyl(0.16, 0.08, (0, 0.12, -0.08), ROT, 8, (P2, 0, 0))])
# Glückskarten: drei aufgefächert
def karte(x, dreh, y, m, zeichen):
    o = [box((0.56, 0.05, 0.84), (x, y, -abs(x) * 0.25), WEISS, 0.02, rot=(0, dreh, 0)), box((0.44, 0.06, 0.7), (x, y + 0.01, -abs(x) * 0.25), m, 0.01, rot=(0, dreh, 0))]
    return o + ([stern(0.18, 0.04, (x, y + 0.05, -abs(x) * 0.25), GELB)] if zeichen else [])
bild("karten", karte(-0.4, -0.35, 0, LILA, False) + karte(0.4, 0.35, 0.08, GRUEN, False) + karte(0, 0, 0.16, ROT, True))
# Ende / Rekorde: Pokal
bild("pokal", [cyl(0.26, 0.6, (0, 0, 0.36), MESS, 8, r2=0.44), cyl(0.09, 0.3, (0, 0, -0.06), MESS, 6), cyl(0.28, 0.1, (0, 0, -0.24), MESS, 8), box((0.66, 0.5, 0.2), (0, 0, -0.4), DUNKEL, 0.02),
    box((0.1, 0.1, 0.36), (-0.52, 0, 0.42), MESS), box((0.1, 0.1, 0.36), (0.52, 0, 0.42), MESS), box((0.2, 0.1, 0.1), (-0.44, 0, 0.6), MESS), box((0.2, 0.1, 0.1), (0.44, 0, 0.6), MESS), box((0.2, 0.1, 0.1), (-0.42, 0, 0.24), MESS), box((0.2, 0.1, 0.1), (0.42, 0, 0.24), MESS), stern(0.2, 0.08, (0, 0.38, 0.38), WEISS)], (0.25, 1.7, 0.4))
# Schnitzbank: Holzvogel auf Klotz mit Spänen
bild("schnitzen", [box((0.7, 0.5, 0.26), (0, 0, -0.45), DUNKEL, 0.03), prism([(-0.5, 0.1), (-0.2, -0.3), (0.25, -0.3), (0.42, 0.1), (0.3, 0.42), (0.08, 0.42), (0.0, 0.12)], 0.3, (0, 0, 0), HOLZ, 0.03, plane='XZ'), prism([(0.38, 0.34), (0.66, 0.22), (0.4, 0.14)], 0.14, (0, 0, 0), GELB, plane='XZ'), box((0.07, 0.05, 0.07), (0.24, 0.17, 0.26), TINTE), prism([(-0.36, 0.06), (0.12, 0.02), (-0.06, -0.2)], 0.07, (0, 0.18, 0), DUNKEL, plane='XZ')])
# Höhlenmalerei: Steinplatte mit Ocker-Hirsch
bild("hoehle", [prism([(-0.7, -0.5), (0.62, -0.56), (0.74, 0.1), (0.5, 0.56), (-0.4, 0.6), (-0.74, 0.16)], 0.2, (0, -0.1, 0), STEIN, 0.03, plane='XZ'), prism([(-0.36, 0.12), (0.2, 0.12), (0.24, -0.1), (-0.36, -0.1)], 0.05, (0, 0.03, 0), OCKER, plane='XZ')]
    + [box((0.06, 0.05, 0.3), (x, 0.03, -0.2), OCKER) for x in (-0.3, -0.16, 0.06, 0.19)] + [prism([(0.14, 0.06), (0.3, 0.34), (0.48, 0.26), (0.26, 0.02)], 0.05, (0, 0.03, 0), OCKER, plane='XZ'), box((0.04, 0.05, 0.2), (0.28, 0.03, 0.42), OCKER, rot=(0, -0.4, 0)), box((0.04, 0.05, 0.2), (0.42, 0.03, 0.4), OCKER, rot=(0, 0.3, 0))])
# Liederbuch / Tagebuch offen
bild("buch", [box((1.3, 0.08, 0.86), (0, -0.04, 0), ROT, 0.02), box((0.58, 0.1, 0.76), (-0.31, 0.04, 0), WEISS, 0.02), box((0.58, 0.1, 0.76), (0.31, 0.04, 0), WEISS, 0.02)] + [box((0.4, 0.03, 0.05), (x, 0.1, z), TINTE) for x in (-0.31, 0.31) for z in (0.22, 0.06, -0.1)] + [box((0.1, 0.05, 0.4), (0.0, 0.1, -0.26), GELB)], (0.25, 1.7, 0.7))
# Mess-Band: Stammscheibe mit Band
bild("messen", [cyl(0.6, 0.3, (0, 0, 0), DUNKEL, 12, (P2, 0, 0)), cyl(0.52, 0.34, (0, 0, 0), HOLZ, 12, (P2, 0, 0)), cyl(0.3, 0.36, (0, 0, 0), mat("Ring", (0.6, 0.36, 0.17)), 12, (P2, 0, 0)), cyl(0.22, 0.38, (0, 0, 0), HOLZ, 12, (P2, 0, 0)), box((1.35, 0.06, 0.16), (0, 0.22, -0.02), ROT)] + [box((0.03, 0.07, 0.09), (-0.6 + i * 0.15, 0.24, 0.02), WEISS) for i in range(9)])
# Frage/Geschichte: Sprechblase mit Herz-Ausruf
bild("sprechen", [prism([(-0.66, 0.5), (0.66, 0.5), (0.74, 0.4), (0.74, -0.2), (0.66, -0.3), (0.0, -0.3), (-0.3, -0.62), (-0.26, -0.3), (-0.66, -0.3), (-0.74, -0.2), (-0.74, 0.4)], 0.16, (0, 0, 0), WEISS, 0.02, plane='XZ')] + [cyl(0.1, 0.08, (x, 0.11, 0.1), OCKER, 8, (P2, 0, 0)) for x in (-0.36, 0, 0.36)])

# Dinge von der Werkbank und aus dem Rohstoff-Regal, die nur einen Buchstaben hatten (item_*.png)
STROH = mat("Stroh", (0.93, 0.76, 0.35)); BLAU = mat("Jeans", (0.25, 0.42, 0.7)); HAUT = mat("Sack", (0.8, 0.62, 0.38))
def ding(name, objs, dir=(0.6, 1.6, 0.6)):
    bild(name, objs, dir, "item_")
ding("keil", [prism([(-0.22, 0.5), (0.22, 0.5), (0.03, -0.55), (-0.03, -0.55)], 0.4, (0, 0, 0), HOLZ, 0.02, plane='XZ'), box((0.52, 0.48, 0.14), (0, 0, 0.52), EISEN, 0.03)])
ding("sandale", [o for x in (-0.3, 0.3) for o in (box((0.4, 1.1, 0.12), (x, 0, -0.1), HOLZ, 0.05), box((0.42, 0.14, 0.12), (x, 0.24, 0.02), ROT, 0.02), box((0.1, 0.4, 0.1), (x, 0.1, 0.06), ROT, 0.02), box((0.42, 0.12, 0.12), (x, -0.22, 0.04), ROT, 0.02))], (0.7, 1.2, 1.3))
ding("scheuche", [box((0.1, 0.1, 1.5), (0, -0.05, -0.1), DUNKEL), box((1.4, 0.1, 0.1), (0, -0.05, 0.2), DUNKEL), box((0.6, 0.26, 0.6), (0, 0.04, 0.02), ROT, 0.04), box((0.44, 0.2, 0.18), (-0.48, 0.02, 0.2), ROT, 0.03), box((0.44, 0.2, 0.18), (0.48, 0.02, 0.2), ROT, 0.03), box((0.2, 0.14, 0.2), (-0.76, 0, 0.2), STROH), box((0.2, 0.14, 0.2), (0.76, 0, 0.2), STROH),
    box((0.38, 0.32, 0.36), (0, 0.05, 0.56), HAUT, 0.06), cyl(0.38, 0.05, (0, 0.05, 0.76), STROH, 8), cyl(0.2, 0.22, (0, 0.05, 0.88), STROH, 8, r2=0.14), box((0.06, 0.04, 0.06), (-0.09, 0.22, 0.6), TINTE), box((0.06, 0.04, 0.06), (0.09, 0.22, 0.6), TINTE), box((0.18, 0.04, 0.04), (0, 0.22, 0.48), TINTE), box((0.5, 0.2, 0.14), (0, 0.03, -0.32), STROH)], (0.4, 1.7, 0.35))
ding("messer", [prism([(-0.1, -0.05), (0.14, -0.05), (0.14, 0.55), (-0.02, 0.86), (-0.1, 0.6)], 0.06, (0, 0, 0), EISEN, plane='XZ'), box((0.34, 0.14, 0.08), (0.02, 0, -0.08), MESS, 0.02), box((0.2, 0.16, 0.56), (0.02, 0, -0.38), DUNKEL, 0.04), box((0.05, 0.18, 0.05), (0.02, 0, -0.26), MESS), box((0.05, 0.18, 0.05), (0.02, 0, -0.5), MESS)])
ding("klompen", [o for x in (-0.3, 0.3) for o in (box((0.4, 0.9, 0.3), (x, -0.05, -0.1), GELB, 0.1), box((0.36, 0.4, 0.26), (x, 0.3, 0.06), GELB, 0.1), box((0.18, 0.24, 0.16), (x, 0.56, 0.0), GELB, 0.05), box((0.26, 0.4, 0.1), (x, -0.24, 0.06), TINTE, 0.02), box((0.2, 0.06, 0.06), (x, 0.36, 0.2), ROT))], (0.7, 1.4, 1.0))
ding("kiepe", [cyl(0.4, 1.0, (0, 0, 0), HAUT, 8, r2=0.52)] + [cyl(0.44 + i * 0.035, 0.07, (0, 0, -0.38 + i * 0.29), DUNKEL, 8) for i in range(4)] + [cyl(0.44, 0.06, (0, 0, 0.5), TINTE, 8), cyl(0.12, 0.5, (0.1, 0, 0.6), HOLZ, 6, (0.2, 0.2, 0)), cyl(0.1, 0.5, (-0.14, 0.08, 0.56), DUNKEL, 6, (-0.1, -0.3, 0))])
ding("hocker", [cyl(0.5, 0.14, (0, 0, 0.3), HOLZ, 10), cyl(0.4, 0.02, (0, 0, 0.38), GELB, 10)] + [cyl(0.07, 0.8, (math.cos(a) * 0.32, math.sin(a) * 0.32, -0.12), DUNKEL, 6, (-math.sin(a) * 0.2, math.cos(a) * 0.2, 0)) for a in (0.5, 2.6, 4.7)])
ding("samen", [box((0.7, 0.4, 0.8), (0, 0, -0.08), HAUT, 0.14), box((0.5, 0.3, 0.14), (0, 0, 0.36), ROT, 0.03), box((0.6, 0.36, 0.16), (0, 0, 0.48), HAUT, 0.05), box((0.05, 0.04, 0.26), (0, 0.22, -0.12), GRUEN), prism([(0, 0), (0.2, 0.06), (0.24, 0.22), (0.06, 0.18)], 0.05, (0, 0.22, -0.02), GRUEN, plane='XZ'), prism([(0, 0), (-0.2, 0.06), (-0.24, 0.22), (-0.06, 0.18)], 0.05, (0, 0.22, -0.02), GRUEN, plane='XZ')])
ding("edelholz", [cyl(0.36, 1.1, (0, 0, 0), mat("Edelrinde", (0.42, 0.16, 0.2)), 8, (P2, 0, 0.5)), cyl(0.31, 1.13, (0, 0, 0), mat("Edelkern", (0.9, 0.5, 0.42)), 8, (P2, 0, 0.5)), cyl(0.18, 1.16, (0, 0, 0), ROT, 8, (P2, 0, 0.5)), cyl(0.38, 0.12, (0, 0, 0), MESS, 8, (P2, 0, 0.5))], (0.2, 1.7, 0.7))
ding("schnipsel", [prism([(-0.62, 0.42), (-0.1, 0.5), (0.02, 0.3), (0.2, 0.46), (0.6, 0.36), (0.5, 0.02), (0.62, -0.3), (0.2, -0.24), (0.0, -0.46), (-0.3, -0.3), (-0.6, -0.4), (-0.48, 0.0)], 0.06, (0, 0, 0), WEISS, plane='XZ')] + [box((0.6 - i * 0.12, 0.03, 0.05), (-0.08, 0.05, 0.22 - i * 0.14), TINTE) for i in range(3)] + [box((0.16, 0.03, 0.05), (0.26, 0.05, -0.1), ROT, rot=(0, 0.8, 0)), box((0.16, 0.03, 0.05), (0.26, 0.05, -0.1), ROT, rot=(0, -0.8, 0))])
# Rucksack des Spielers (Inventar): Leder mit Deckel, Taschen und Schlafrolle
LEDER = mat("Leder", (0.62, 0.36, 0.16)); LEDERD = mat("LederDunkel", (0.4, 0.2, 0.09))
bild("rucksack", [box((0.92, 0.5, 1.0), (0, 0, -0.08), LEDER, 0.1), box((0.98, 0.58, 0.42), (0, 0.02, 0.3), LEDERD, 0.1), box((0.5, 0.2, 0.42), (0, 0.32, -0.28), LEDERD, 0.05), box((0.52, 0.22, 0.12), (0, 0.33, -0.1), LEDER, 0.03), box((0.09, 0.08, 0.14), (0, 0.45, -0.14), MESS, 0.01),
    box((0.1, 0.06, 0.4), (-0.28, 0.32, 0.12), HOLZ, 0.01), box((0.1, 0.06, 0.4), (0.28, 0.32, 0.12), HOLZ, 0.01), box((0.13, 0.05, 0.1), (-0.28, 0.36, 0.0), MESS), box((0.13, 0.05, 0.1), (0.28, 0.36, 0.0), MESS), cyl(0.2, 1.1, (0, 0, 0.66), ROT, 8, (0, P2, 0)), cyl(0.21, 0.1, (-0.32, 0, 0.66), HOLZ, 8, (0, P2, 0)), cyl(0.21, 0.1, (0.32, 0, 0.66), HOLZ, 8, (0, P2, 0))], (0.5, 1.6, 0.4))
