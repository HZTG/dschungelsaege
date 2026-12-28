# Dosenwerfen und Balken-Turm für Steam (stand.gd): python art/harmlos_stand.py -> models/harmlos_stand.glb, icons/harmlos/st_rad.png
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from spass_kit import *
reset()
W = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); M = os.path.join(W, "models"); IH = os.path.join(W, "icons", "harmlos")
HOLZ = mat("WoodHell", (0.8, 0.58, 0.34)); HOLZD = mat("WoodDunkel", (0.5, 0.31, 0.18)); RINDE = mat("BarkStiel", (0.42, 0.28, 0.17)); KERN = mat("WoodKern", (0.95, 0.78, 0.5)); KERN2 = mat("WoodKern2", (0.86, 0.62, 0.36))
ROT = mat("LackRot2", (0.92, 0.24, 0.24)); WEISS = mat("LackWeiss", (1.0, 0.96, 0.88)); BLAU = mat("LackBlau2", (0.2, 0.62, 0.86)); GELB = mat("PutzGold2", (1.0, 0.76, 0.2)); KOKO = mat("Kokos2", (0.46, 0.28, 0.15)); GRUEN = mat("LackGruen2", (0.3, 0.75, 0.36))
SEIL = mat("ClothSchnur", (0.85, 0.72, 0.45)); BLECH = mat("BlechHell", (0.8, 0.84, 0.88), metal=0.2, rough=0.5); LICHT = mat("LichtBirne", (1.0, 0.85, 0.45), emit=(1.0, 0.8, 0.35)); NACHT = mat("TuchBlau", (0.16, 0.3, 0.5))

# Bude, Vorderseite +Y (Godot -Z): runde Stämme als Pfosten, Tuchwand mit Sternen, gewölbtes Streifendach mit Zacken, Theke vorn, Schiene für den Wagen
b = [kasten([(0, 0), (0, 0.1), (0.08, 0.16)], 2.9, 1.9, HOLZD, n=16, eck=6)]
for x in (-1.32, 1.32):
    for y, h in ((-0.75, 2.75), (0.78, 2.6)):
        b += [cyl(0.1, h, (x, y, h / 2 + 0.1), RINDE, 8), cyl(0.135, 0.12, (x, y, 0.2), HOLZ, 8)]
b += [box((2.55, 0.07, 2.35), (0, -0.78, 1.4), NACHT, 0.02)]
for x, z, r in ((-0.95, 2.2, 0.13), (-0.45, 1.75, 0.08), (0.1, 2.3, 0.1), (0.62, 1.85, 0.13), (1.02, 2.28, 0.08), (-1.0, 1.5, 0.08), (1.02, 1.45, 0.1)):
    b.append(form(stern(r), 0.03, (x, -0.735, z), GELB))
# Theke: Bretter vorn, dicke Platte, Korb mit Kokosnüssen
for k in range(9):
    b.append(box((0.275, 0.09, 0.72), (-1.13 + k * 0.2825, 0.72, 0.5), ROT if k % 2 else WEISS, 0.02))
b.append(box((2.75, 0.4, 0.09), (0, 0.76, 0.9), HOLZ, 0.03))
b += [dreh([(0.16, 0), (0.24, 0.16), (0.27, 0.18), (0.25, 0.22), (0.18, 0.2)], [SEIL, HOLZ], 12, (-0.98, 0.74, 0.945))]
b += [ico(0.1, (-0.98 + x, 0.74 + y, 1.09 + z), KOKO, 2) for x, y, z in ((-0.09, 0.05, 0), (0.09, 0.06, 0), (0, -0.09, 0))]   # flach, sonst verdeckt der Korb die Dosen
# Schiene auf zwei Böcken
b += [box((2.5, 0.12, 0.08), (0, -0.35, 1.0), HOLZD, 0.02)] + [box((0.12, 0.3, 0.9), (x, -0.35, 0.55), HOLZ, 0.03) for x in (-1.0, 0, 1.0)]
b += [cyl(0.07, 0.16, (x, -0.35, 1.07), GELB, 8, rot=(pi / 2, 0, 0)) for x in (-1.24, 1.24)]
# Dach: gewölbte Streifen, vorn runde Zacken
n = 10; brt = 3.0 / n
for k in range(n):
    x0 = -1.5 + k * brt; m = ROT if k % 2 else WEISS
    prof = [(-0.98, 2.62), (-0.5, 2.98), (0.05, 3.14), (0.6, 3.0), (1.02, 2.72)]
    ringe = [[Vector((x0, y, z)), Vector((x0 + brt, y, z)), Vector((x0 + brt, y, z + 0.06)), Vector((x0, y, z + 0.06))] for y, z in prof]
    b.append(loft(ringe, m))
    b.append(form([(x0, 0)] + [(x0 + brt / 2 - cos(a) * brt / 2, -0.16 - sin(a) * 0.12) for a in [pi * i / 6 for i in range(7)]] + [(x0 + brt, 0)], 0.04, (0, 1.02, 2.78), m))
b.append(form(schildform(1.9, 0.36), 0.08, (0, 1.0, 3.02), GELB)); b.append(form(schildform(1.78, 0.27), 0.12, (0, 1.0, 3.02), HOLZD))
b += birnen([(-1.3 + k * 0.52, 1.03, 2.5 - 0.1 * sin(pi * k / 5)) for k in range(6)], LICHT, 0.055)
bude = join(b, "Bude")

# Wagen: Standfläche der Dosen ist der Ursprung
wagen = join([box((0.95, 0.34, 0.07), (0, 0, -0.035), GRUEN, 0.03)] + [cyl(0.075, 0.05, (x, y, -0.09), GELB, 10, rot=(pi / 2, 0, 0)) for x in (-0.33, 0.33) for y in (-0.15, 0.15)], "Wagen")
def dose(nr, m):
    return join([dreh([(0.115, 0), (0.128, 0.015), (0.128, 0.03), (0.12, 0.035)], BLECH, 14), cyl(0.12, 0.21, (0, 0, 0.14), m, 14), dreh([(0.12, 0.245), (0.128, 0.25), (0.128, 0.265), (0.115, 0.28), (0.1, 0.265)], BLECH, 14),
                 cyl(0.1215, 0.07, (0, 0, 0.14), WEISS, 14), form(stern(0.055), 0.02, (0, 0.118, 0.14), GELB)], "Dose%d" % nr)
teile = [bude, wagen, dose(0, ROT), dose(1, BLAU)]
teile.append(join([ico(0.1, (0, 0, 0), KOKO, 2)] + [fleck(0.02, (x, 0.096, z), (0, 1, 0), HOLZD) for x, z in ((-0.03, 0.02), (0.03, 0.02), (0, -0.03))], "Kokosnuss"))
ZIEL = mat("LichtZiel", (1.0, 0.9, 0.2), emit=(1.0, 0.85, 0.1))
teile.append(join([rohr([(cos(k * tau / 20) * 0.15, 0, sin(k * tau / 20) * 0.15) for k in range(21)], 0.014, ZIEL, 5)] + [ico(0.022, (0, 0, 0), ZIEL, 1)], "Ziel"))

# Balken-Turm: Tisch aus einer Baumscheibe, Kran aus zwei Stämmen, Haken an der Laufkatze, Seil (1 m), Balken (1 m lang, Ende rund wie ein Stamm)
t = [cyl(0.34, 0.8, (0, 0, 0.4), RINDE, 10, r2=0.26), cyl(0.87, 0.1, (0, 0, 0.85), RINDE, 18), cyl(0.83, 0.04, (0, 0, 0.9), KERN, 18)]
t += [rohr([(cos(k * tau / 18) * r, sin(k * tau / 18) * r, 0.916) for k in range(19)], 0.008, KERN2, 4) for r in (0.62, 0.7, 0.77)]
for x in (-1.12, 1.12):
    t += [cyl(0.075, 2.45, (x, 0, 1.225), RINDE, 8), cyl(0.15, 0.1, (x, 0, 0.05), HOLZ, 8), rohr([(x, 0, 1.95), (x * 0.78, 0, 2.38)], 0.04, HOLZD, 6)]
t += [cyl(0.07, 2.5, (0, 0, 2.42), HOLZ, 8, rot=(0, pi / 2, 0))] + [cyl(0.085, 0.09, (x, 0, 2.42), SEIL, 8, rot=(0, pi / 2, 0)) for x in (-1.12, 1.12)]
teile.append(join(t, "TurmTisch"))
teile.append(join([box((0.24, 0.2, 0.08), (0, 0, 0.0), ROT, 0.03)] + [cyl(0.06, 0.05, (x, y, 0.06), GELB, 10, rot=(pi / 2, 0, 0)) for x in (-0.08, 0.08) for y in (-0.1, 0.1)], "KranHaken"))
teile.append(join([cyl(0.014, 1.0, (0, 0, 0.5), SEIL, 5)], "Seil"))
for i, (m, k) in enumerate(((KERN, HOLZ), (KERN2, HOLZD))):
    p = [(-0.15, 0.0), (-0.15, 0.09), (-0.12, 0.12), (0.12, 0.12), (0.15, 0.09), (0.15, 0.0)]
    r = [[Vector((x, y, z)) for y, z in p] for x in (-0.5, -0.49, 0.49, 0.5)]
    teile.append(join([loft(r, lambda q, b, m=m, k=k: k if q != 1 else m)], "Balken%d" % i))
export(os.path.join(M, "harmlos_stand.glb"), teile)
for o in teile: print(o.name, dreiecke(o))
render_icon(os.path.join(IH, "st_rad.png"), [bude], 128, cam_dir=(1.0, 1.6, 0.5))
if os.environ.get("VORSCHAU"):
    v = os.environ["VORSCHAU"]
    render_icon(os.path.join(v, "bude.png"), [bude], 600, cam_dir=(0.6, 1.6, 0.35))
    for i, o in enumerate(teile[1:]): o.location.x = i * 1.0
    render_icon(os.path.join(v, "teile.png"), teile[1:], 900, cam_dir=(0.1, 1.6, 0.5))
