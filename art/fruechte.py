# Items als Modelle + Icons: Kokosnuss, Melone, Banane, Goldene Frucht, Tempel-Juwel, Grillfisch.
import sys, os, math, random
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
import bmesh
reset()
random.seed(4)
D = os.path.dirname(__file__)
KOK = mat("Kokos", (0.45, 0.28, 0.15)); KOKD = mat("KokosDark", (0.25, 0.15, 0.08)); FIB = mat("Faser", (0.6, 0.45, 0.28))
MEL = mat("Melone", (0.22, 0.55, 0.2)); MELS = mat("MeloneStreifen", (0.1, 0.32, 0.1)); MELR = mat("MeloneRot", (0.92, 0.25, 0.25)); SEED = mat("Kern", (0.1, 0.08, 0.06))
BAN = mat("Banane", (1.0, 0.86, 0.25)); BAND = mat("BananeEnde", (0.35, 0.25, 0.12))
GLD = mat("GoldFrucht", (1.0, 0.78, 0.2), 0.7, 0.3); LEAF = mat("Blatt", (0.3, 0.7, 0.25))
GEM = mat("Juwel", (0.3, 0.9, 1.0), 0.2, 0.15); GEML = mat("JuwelHell", (0.75, 1.0, 1.0), 0.2, 0.1)
FISH = mat("Grillfisch", (0.75, 0.48, 0.22)); FISHD = mat("GrillStreifen", (0.3, 0.16, 0.08)); STICK = mat("Spiess", (0.6, 0.45, 0.25))
out = {}
# Kokosnuss: kantige Kugel, Fasern, drei Augen
k = [ico(0.3, (0, 0, 0.3), KOK, 1, (1, 1, 1.1))]
for i in range(6):  # Faserflecken
    a = random.random() * math.tau; z = random.uniform(0.15, 0.5)
    k.append(box((0.12, 0.05, 0.1), (math.cos(a) * 0.29, math.sin(a) * 0.29, z), FIB, rot=(0, 0, a + 1.57)))
for a in (0, 2.1, 4.2):
    k.append(cyl(0.045, 0.03, (math.cos(a) * 0.07, math.sin(a) * 0.07, 0.62), KOKD, 6))
out["Kokos"] = join(k, "Kokos")
# Melone: Kugel mit Laengsstreifen (abwechselnde Flaechen), oben eine rote Schnittflaeche
bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=7, radius=0.36, location=(1.2, 0, 0.32))
mo = bpy.context.active_object; mo.scale = (1.15, 1, 0.9); bpy.ops.object.transform_apply(scale=True)
mo.data.materials.append(MEL); mo.data.materials.append(MELS)
for pf in mo.data.polygons:
    ang = math.atan2(pf.center.y, pf.center.x - 1.2)
    pf.material_index = int((ang + math.pi) / (math.tau / 12)) % 2
m = [mo, box((0.26, 0.26, 0.04), (1.2, -0.2, 0.62), MELR, rot=(0.6, 0, 0))]
for i in range(3):
    m.append(box((0.03, 0.02, 0.05), (1.13 + i * 0.07, -0.25, 0.64), SEED, rot=(0.6, 0, 0)))
out["Melone"] = join(m, "Melone", origin=(1.2, 0, 0))
# Banane: gebogene Segmente
b = []
for i in range(7):
    t = i / 6; a = -0.9 + t * 1.8
    b.append(box((0.2, 0.2, 0.2), (2.4 + math.sin(a) * 0.42, 0, 0.5 - math.cos(a) * 0.4 + 0.08), BAN, 0.03, rot=(0, a, 0), taper=(0.92, 0.92)))
b.append(box((0.06, 0.06, 0.08), (2.4 - 0.33, 0, 0.36), BAND)); b.append(box((0.05, 0.05, 0.05), (2.4 + 0.34, 0, 0.36), BAND))
out["Banane"] = join(b, "Banane", origin=(2.4, 0, 0))
# Goldene Frucht: facettierter Apfel mit Blatt
g = [ico(0.3, (3.6, 0, 0.3), GLD, 1, (1, 1, 0.95)), box((0.04, 0.04, 0.14), (3.6, 0, 0.64), STICK),
     box((0.16, 0.02, 0.08), (3.68, 0, 0.66), LEAF, rot=(0, -0.4, 0))]
out["GoldFrucht"] = join(g, "GoldFrucht", origin=(3.6, 0, 0))
# Juwel: geschliffener Edelstein
j = [cyl(0.3, 0.12, (4.8, 0, 0.42), GEM, 8, r2=0.2), cyl(0.3, 0.36, (4.8, 0, 0.18), GEML, 8, r2=0.0, rot=(math.pi, 0, 0))]
out["Juwel"] = join(j, "Juwel", origin=(4.8, 0, 0))
# Grillfisch am Spiess
f = [box((0.5, 0.14, 0.24), (6.0, 0, 0.35), FISH, 0.05, taper=(0.6, 0.8)), prism([(0, 0), (0.18, 0.14), (0.18, -0.14)], 0.04, (6.0 - 0.3, 0, 0.35), FISH, plane='XZ'),
     box((0.9, 0.03, 0.03), (6.05, 0, 0.35), STICK)]
for i in range(3):
    f.append(box((0.03, 0.15, 0.2), (5.92 + i * 0.1, 0, 0.36), FISHD))
out["Grillfisch"] = join(f, "Grillfisch", origin=(6.0, 0, 0))
export(os.path.join(D, "..", "models", "fruechte.glb"))
for nm, ic in (("Kokos", "item_kokos"), ("Melone", "item_melone"), ("Banane", "item_banane"), ("GoldFrucht", "item_gold"), ("Juwel", "item_juwel"), ("Grillfisch", "item_grillfisch")):
    render_icon(os.path.join(D, "..", "icons", ic + ".png"), [out[nm]], 128, cam_dir=(0.8, -1.4, 0.9))
print("OK")
