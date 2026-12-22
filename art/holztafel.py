# Holztafel (Taste Z): Brett mit Rinden-Rand, geschnitztem Rahmen, Leder-Ecken und Seil, dazu die linke Hand, Hüte für
# die zwei Affen (Lehrer, Kurier) und die Bilder der Tafel (icons/ht_*.png).
# 1 Einheit = 125 Bildpunkte im Fenster (holztafel.gd PX), Vorderseite +Y. Von vorn gesehen ist +X links.
import sys, os, math, random
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
random.seed(7)
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models"); I = os.path.join(D, "..", "icons")
RINDE = mat("BarkTafel", (0.36, 0.23, 0.13)); RIND2 = mat("BarkHell", (0.47, 0.31, 0.18))
RAHM = mat("HolzRahmen", (0.56, 0.35, 0.18)); RAHD = mat("HolzRahmenDunkel", (0.34, 0.2, 0.1))
PLAT = mat("HolzPlatte", (0.8, 0.6, 0.37)); KERN = mat("StirnholzHell", (0.93, 0.77, 0.52)); RING = mat("StirnholzRing", (0.62, 0.42, 0.22))
LED = mat("LederTafel", (0.52, 0.26, 0.12)); LED2 = mat("LederNaht", (0.86, 0.66, 0.38)); ROPE = mat("Rope", (0.87, 0.74, 0.5)); ROP2 = mat("RopeDunkel", (0.66, 0.51, 0.3))
MES = mat("Messing", (0.95, 0.74, 0.28), 0.3, 0.4); SKIN = mat("Skin", (0.93, 0.68, 0.5)); SKIN2 = mat("SkinNagel", (0.99, 0.82, 0.68))
SH = mat("ShirtRot", (0.72, 0.17, 0.13)); SH2 = mat("ShirtDunkel", (0.42, 0.08, 0.08))
W, H = 5.5, 7.86          # Brett
OW, OH = 4.76, 6.64       # Öffnung im Rahmen
OZ = 0.22                 # Öffnung sitzt etwas über der Mitte (unten ist Platz für den runden Knopf)

r = [box((W - 0.3, 0.3, H - 0.3), (0, 0, 0), RAHM, 0.05)]
# natürlicher Rinden-Rand: ungleiche Brocken ringsum
def rand(n, seite):
    out = []
    lang = H if seite in "lr" else W
    z = -lang / 2
    for i in range(n):
        s = lang / n
        d = 0.36 + random.uniform(-0.06, 0.1)
        m = RIND2 if i % 3 == 1 else RINDE
        p = z + s * (i + 0.5)
        o = W / 2 - 0.08 if seite in "lr" else H / 2 - 0.08
        dr = random.uniform(-0.05, 0.05)
        if seite in "lr":
            out.append(box((d, 0.62, s + 0.08), (o if seite == "l" else -o, 0, p), m, 0.1, rot=(0, dr, 0)))
        else:
            out.append(box((s + 0.08, 0.6, d), (p, 0, o if seite == "o" else -o), m, 0.1, rot=(0, dr, 0)))
    return out
for s, n in (("l", 9), ("r", 8), ("o", 6), ("u", 7)):
    r += rand(n, s)
# geschnitzter Rahmen: dunkle Kante innen, Kerben oben und unten
b = 0.12
for x in (-1, 1):
    r.append(box((b, 0.34, OH + 2 * b), (x * (OW + b) / 2, 0.12, OZ), RAHD, 0.03))
for z in (-1, 1):
    r.append(box((OW + 2 * b, 0.34, b), (0, 0.12, OZ + z * (OH + b) / 2), RAHD, 0.03))
r.append(box((OW, 0.1, OH), (0, 0.12, OZ), PLAT))
for i in range(4):  # Fugen zwischen den Brettern der Platte
    r.append(box((OW, 0.02, 0.025), (0, 0.172, OZ - OH / 2 + OH * (i + 1) / 5), RAHD))
for s in (-1, 1):  # geschnitzte Blätter unten links und rechts vom Knopf
    for i in range(4):
        r.append(box((0.3, 0.05, 0.1), (s * (0.85 + i * 0.27), 0.17, -3.44), RAHD, 0.03, rot=(0, (0.6 if i % 2 else -0.6) * s, 0)))
# runder Knopf unten: Baumscheibe
r += [cyl(0.4, 0.4, (0, 0.14, -3.44), RINDE, 10, rot=(math.pi / 2, 0, 0)), cyl(0.33, 0.44, (0, 0.16, -3.44), KERN, 10, rot=(math.pi / 2, 0, 0)),
      cyl(0.22, 0.46, (0, 0.165, -3.44), RING, 10, rot=(math.pi / 2, 0, 0)), cyl(0.17, 0.48, (0, 0.17, -3.44), KERN, 10, rot=(math.pi / 2, 0, 0)),
      cyl(0.06, 0.5, (0, 0.175, -3.44), RING, 6, rot=(math.pi / 2, 0, 0))]
# Leder-Ecken mit Messing-Nagel und Naht
for sx in (-1, 1):
    for sz in (-1, 1):
        cx, cz = sx * (W / 2 + 0.12), sz * (H / 2 + 0.12)
        pts = [(cx, cz), (cx - sx * 0.98, cz), (cx - sx * 0.8, cz - sz * 0.38), (cx - sx * 0.38, cz - sz * 0.8), (cx, cz - sz * 0.98)]
        r.append(prism(pts, 0.8, (0, 0, 0), LED, 0.05, 'XZ'))
        r.append(cyl(0.11, 0.1, (cx - sx * 0.31, 0.42, cz - sz * 0.31), MES, 8, rot=(math.pi / 2, 0, 0), bevel=0.02))
        for t in (0.15, 0.5, 0.85):
            px = (cx - sx * 0.7) + sx * 0.36 * t; pz = (cz - sz * 0.34) - sz * 0.36 * t
            r.append(box((0.12, 0.03, 0.045), (px, 0.41, pz), LED2, rot=(0, math.pi / 4 * sx * sz, 0)))
# Seil-Wicklung am rechten Rand und oben die Schlaufe mit Perle und Feder
for i in range(5):
    r.append(cyl(0.075, 0.62, (-W / 2 + 0.08, 0.32, 0.9 + i * 0.145), ROPE if i % 2 == 0 else ROP2, 6, rot=(0, math.pi / 2 + 0.08, 0)))
for i in range(4):
    r.append(cyl(0.075, 0.62, (W / 2 - 0.08, 0.32, 2.0 + i * 0.145), ROPE if i % 2 == 0 else ROP2, 6, rot=(0, math.pi / 2 - 0.08, 0)))
out = [join(r, "Tafel")]

# linke Hand am linken Rand: Ärmel, Handrücken hinter dem Brett, Daumen liegt vorn auf dem Rahmen
X = W / 2
h = [box((0.62, 0.6, 1.15), (X + 0.08, -0.25, -2.3), SKIN, 0.16),
     box((1.05, 0.34, 0.36), (X - 0.12, 0.42, -1.86), SKIN, 0.13, rot=(0, 0.42, 0)),
     box((0.4, 0.32, 0.33), (X - 0.62, 0.42, -1.64), SKIN, 0.12, rot=(0, 0.3, 0)),
     box((0.17, 0.05, 0.19), (X - 0.7, 0.585, -1.61), SKIN2, 0.03, rot=(0, 0.3, 0)),
     box((0.72, 0.75, 0.62), (X + 0.02, -0.2, -3.0), SH, 0.12, rot=(0, 0.12, 0)),
     box((0.8, 0.83, 0.26), (X + 0.0, -0.2, -2.68), SH2, 0.08, rot=(0, 0.12, 0)),
     box((0.76, 0.85, 1.1), (X + 0.06, -0.3, -3.72), SH, 0.12, rot=(0, 0.1, 0)),
     box((0.8, 0.9, 0.14), (X + 0.06, -0.28, -3.5), SH2, 0.02, rot=(0, 0.1, 0))]
out.append(join(h, "Hand"))

# Hüte, Ursprung = Hals-Gelenk des Affen (AffeKopf), Scheitel bei z 0.55
SCHW = mat("StoffSchwarz", (0.13, 0.14, 0.2)); QUA = mat("StoffGold", (0.98, 0.76, 0.22)); GLAS = mat("White", (0.93, 0.97, 1.0))
l = [cyl(0.25, 0.16, (0, -0.02, 0.54), SCHW, 8), box((0.66, 0.66, 0.05), (0, -0.02, 0.645), SCHW, 0.015),
     cyl(0.035, 0.04, (0, -0.02, 0.69), QUA, 6), box((0.3, 0.025, 0.02), (-0.16, -0.02, 0.68), QUA), box((0.04, 0.04, 0.26), (-0.32, -0.02, 0.56), QUA, 0.01)]
for s in (-1, 1):  # runde Brille
    bpy.ops.mesh.primitive_torus_add(major_radius=0.105, minor_radius=0.018, major_segments=10, minor_segments=4, location=(0.12 * s, 0.4, 0.27), rotation=(math.pi / 2, 0, 0))
    o = bpy.context.active_object; o.data.materials.append(MES); l.append(o)
l.append(box((0.06, 0.02, 0.025), (0, 0.41, 0.28), MES))
out.append(join(l, "LehrerHut"))
out.append(join([cyl(0.018, 0.95, (0, 0, 0.3), RAHM, 6, r2=0.01), cyl(0.028, 0.16, (0, 0, -0.12), LED, 6)], "Zeigestock"))
BLAU = mat("StoffBlau", (0.16, 0.4, 0.62)); FED = mat("FederWeiss", (0.96, 0.93, 0.85))
k = [cyl(0.3, 0.17, (0, -0.02, 0.5), BLAU, 8, r2=0.27), cyl(0.33, 0.07, (0, -0.02, 0.62), BLAU, 8, r2=0.2), box((0.38, 0.24, 0.04), (0, 0.3, 0.45), SCHW, 0.02, rot=(-0.2, 0, 0)),
     box((0.5, 0.03, 0.05), (0, 0.27, 0.49), MES, 0.01), box((0.07, 0.03, 0.34), (0.27, -0.1, 0.72), FED, 0.02, rot=(-0.4, 0.2, 0))]
out.append(join(k, "KurierHut"))
# Trage auf dem Rücken (Ursprung Hüfte = Boden 0) und die Stämme darauf
t = [box((0.06, 0.06, 0.95), (s * 0.24, -0.4, 0.95), RAHM, 0.015) for s in (-1, 1)] + [box((0.6, 0.05, 0.06), (0, -0.4, z), RAHD, 0.01) for z in (0.62, 0.95, 1.3)] + \
    [box((0.6, 0.42, 0.06), (0, -0.62, 0.55), RAHM, 0.015)] + [box((0.05, 0.04, 0.5), (s * 0.24, 0.24, 0.85), LED, 0.01) for s in (-1, 1)]
out.append(join(t, "KurierTrage"))
def stamm(x, y, z, l=0.86, r0=0.115):
    return [cyl(r0, l, (x, y, z), RINDE, 8, rot=(0, math.pi / 2, 0)), cyl(r0 * 0.82, l + 0.02, (x, y, z), KERN, 8, rot=(0, math.pi / 2, 0)), cyl(r0 * 0.4, l + 0.03, (x, y, z), RING, 6, rot=(0, math.pi / 2, 0))]
hz = []
for x, y, z in ((0, -0.56, 0.7), (0.05, -0.8, 0.7), (-0.03, -0.66, 0.9), (0.02, -0.56, 1.11), (0, -0.78, 1.1), (-0.02, -0.66, 1.3)):
    hz += stamm(x, y, z)
out.append(join(hz, "KurierHolz"))
export(os.path.join(M, "holztafel.glb"), out)

# ---------------------------------------------------------------- Bilder
def affe(teile):
    vor = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(M, "affe.glb"))
    neu = [o for o in bpy.data.objects if o not in vor]
    for o in neu:
        o.rotation_mode = 'XYZ'
        if o.name in ("AffeArmR",): o.rotation_euler = (2.4, 0, 0)   # winkt
    bpy.context.view_layer.update()
    for n in teile:
        q = next(o for o in out if o.name == n)
        c = q.copy(); bpy.context.scene.collection.objects.link(c)
        c.location = (0, 0, 1.08) if "Hut" in n else (0, 0, 0)
        neu.append(c)
    bpy.context.view_layer.update()
    return neu
CAM = (-0.55, 1.6, 0.55)
if "--ohnebild" not in sys.argv:
    render_icon(os.path.join(I, "ht_kurier.png"), affe(["KurierHut", "KurierTrage", "KurierHolz"]), 256, (-0.95, 1.4, 0.5))
    render_icon(os.path.join(I, "ht_lehrer.png"), affe(["LehrerHut"]), 256, CAM)
    # Kamera
    GRU = mat("HolzGruen", (0.24, 0.45, 0.3)); GL = mat("GlasDunkel", (0.1, 0.16, 0.24), 0.2, 0.2); GLH = mat("GlasHell", (0.55, 0.8, 0.95))
    c = [box((1.7, 0.6, 1.1), (0, 0, 0), RAHM, 0.08), box((1.74, 0.64, 0.4), (0, 0, -0.1), LED, 0.05), box((0.6, 0.5, 0.25), (0, 0, 0.64), RAHD, 0.05),
         cyl(0.46, 0.35, (0, 0.4, -0.02), MES, 14, rot=(math.pi / 2, 0, 0), bevel=0.03), cyl(0.36, 0.42, (0, 0.42, -0.02), GL, 14, rot=(math.pi / 2, 0, 0)),
         cyl(0.1, 0.44, (0.12, 0.43, 0.12), GLH, 8, rot=(math.pi / 2, 0, 0)), cyl(0.12, 0.16, (-0.6, 0, 0.62), mat("Rot", (0.85, 0.2, 0.15)), 8), box((0.26, 0.1, 0.2), (0.6, 0.3, 0.36), GLH, 0.03)]
    render_icon(os.path.join(I, "ht_foto.png"), [join(c, "Kamera")], 512, (-0.6, 1.6, 0.6))
    # Die Tafel selbst (Symbol am Bildrand, hud2.gd): das Brett mit sechs dicken Kacheln
    k6 = []
    for i, c6 in enumerate([(0.3, 0.72, 0.68), (0.98, 0.66, 0.2), (0.4, 0.74, 0.25), (0.92, 0.32, 0.2), (0.93, 0.85, 0.62), (0.6, 0.42, 0.85)]):
        x6, z6 = (1.13 if i % 2 == 0 else -1.13), OZ + 2.12 - (i // 2) * 2.12
        k6 += [box((1.95, 0.5, 1.8), (x6, 0.3, z6), mat("Kachel%d" % i, c6), 0.12), box((0.8, 0.12, 0.7), (x6, 0.56, z6), KERN, 0.1)]
    tb = next(o for o in out if o.name == "Tafel").copy(); bpy.context.scene.collection.objects.link(tb)
    render_icon(os.path.join(I, "ht_tafel.png"), [tb, join(k6, "Kacheln")], 512, (-0.45, 1.6, 0.3))
    # Preise: Stamm-Scheibe mit Preisschild und Münzen
    p = stamm(0, 0, 0, 1.5, 0.42)
    def muenze(x, y, z): return [cyl(0.26, 0.09, (x, y, z), MES, 12, bevel=0.015), cyl(0.18, 0.1, (x, y, z), mat("MuenzeHell", (1.0, 0.87, 0.45)), 12)]
    for x, y, n in ((-0.75, 0.72, 4), (-0.15, 0.85, 2), (0.42, 0.75, 6)):
        for i in range(n): p += muenze(x + 0.02 * (i % 2), y, -0.38 + i * 0.095)
    render_icon(os.path.join(I, "ht_preise.png"), [join(p, "Preis")], 512, (-0.8, 1.5, 0.85))
    # Heimweg: Lagerfeuer mit Sitzstamm-Ring
    FE = mat("FeuerRot", (0.95, 0.35, 0.08), emit=(0.9, 0.2, 0.02)); FG = mat("FeuerGelb", (1.0, 0.8, 0.2), emit=(1.0, 0.6, 0.1)); ST = mat("Stein", (0.55, 0.55, 0.58))
    f = []
    for i in range(9):
        a = i * math.tau / 9
        f.append(ico(0.2, (math.cos(a) * 0.72, math.sin(a) * 0.72, 0.1), ST, 1, (1, 1, 0.8)))
    for i in range(5):
        a = i * math.tau / 5
        f.append(cyl(0.11, 1.0, (math.cos(a) * 0.26, math.sin(a) * 0.26, 0.38), RINDE, 7, rot=(-math.sin(a) * -0.6, -math.cos(a) * 0.6, 0)))
    f += [cyl(0.36, 0.95, (0, 0, 0.75), FE, 7, r2=0.02), cyl(0.22, 0.5, (0.2, 0.2, 0.6), FE, 6, r2=0.02), cyl(0.22, 0.62, (-0.12, 0.26, 0.6), FG, 6, r2=0.02), cyl(0.2, 0.45, (-0.25, 0.05, 0.6), FE, 6, r2=0.02)]
    render_icon(os.path.join(I, "ht_heim.png"), [join(f, "Feuer")], 512, (-0.6, 1.6, 0.8))
    # Karte: aufgerolltes Pergament von vorn
    PAP = mat("PapierKarte", (0.95, 0.86, 0.62)); GRN = mat("KarteGruen", (0.45, 0.66, 0.32)); BLA = mat("KarteBlau", (0.36, 0.64, 0.82)); ROT = mat("KarteRot", (0.85, 0.16, 0.12))
    q = [box((1.9, 0.05, 1.4), (0, 0, 0), PAP, 0.02), cyl(0.13, 1.44, (1.0, 0.03, 0), PAP, 8), cyl(0.13, 1.44, (-1.0, 0.03, 0), PAP, 8),
         prism([(0.8, 0.6), (0.2, 0.62), (0.05, 0.25), (0.45, 0.05), (0.82, 0.2)], 0.03, (0, 0.04, 0), GRN, 0, 'XZ'), prism([(-0.8, -0.6), (-0.1, -0.6), (-0.05, -0.3), (-0.5, -0.1), (-0.82, -0.25)], 0.03, (0, 0.04, 0), GRN, 0, 'XZ'),
         prism([(0.8, -0.1), (0.35, -0.2), (-0.1, 0.15), (-0.8, 0.25), (-0.8, 0.1), (-0.12, 0.0), (0.3, -0.38), (0.8, -0.28)], 0.03, (0, 0.04, 0), BLA, 0, 'XZ'),
         box((0.34, 0.04, 0.09), (-0.45, 0.06, 0.42), ROT, rot=(0, 0.78, 0)), box((0.34, 0.04, 0.09), (-0.45, 0.06, 0.42), ROT, rot=(0, -0.78, 0))]
    for i in range(5): q.append(box((0.1, 0.03, 0.05), (0.6 - i * 0.2, 0.06, -0.45 + i * 0.17), RAHD, rot=(0, 0.7, 0)))
    render_icon(os.path.join(I, "ht_karte.png"), [join(q, "Karte")], 512, (-0.45, 1.6, 0.35))
    # Rand weg, damit die Bilder auf den Kacheln groß sind (python3 mit Pillow; ohne Pillow bleibt der Rand)
    import subprocess
    subprocess.run(["python3", "-c", """import sys
from PIL import Image
for f in sys.argv[1:]:
    b = Image.open(f).convert('RGBA'); b = b.crop(b.getbbox()); n = max(b.size) + 8
    q = Image.new('RGBA', (n, n)); q.paste(b, ((n - b.width) // 2, (n - b.height) // 2)); q.resize((256, 256), Image.LANCZOS).save(f)
"""] + [os.path.join(I, "ht_%s.png" % x) for x in ("kurier", "lehrer", "foto", "preise", "heim", "karte")], check=False)
print("OK holztafel")
