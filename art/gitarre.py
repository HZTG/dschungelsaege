# Fritz' zweite Gitarre, die sich jeder Spieler verdienen oder kaufen kann -> models/gitarre.glb + icons/item_gitarre.png
# Holzfäller-Gitarre: Decke aus einer Baumscheibe mit Jahresringen, Rinde am Rand, Blätter ums Schallloch, Kopf wie eine kleine Axt.
# Teile: Gitarre (Ursprung Mitte Korpus, Saiten nach vorn, Hals nach oben, 1 m lang), GitarrenStaender (Stumpf mit Pfosten und Brett, Ursprung am Boden).
#   python art/gitarre.py [--icon]
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *
reset()
D = os.path.dirname(os.path.abspath(__file__))
RINDE = mat("BarkGitarre", (0.36, 0.23, 0.13)); DECKE = mat("WoodDecke", (0.93, 0.66, 0.33)); RING = mat("WoodRing", (0.78, 0.48, 0.2))
DUNKEL = mat("WoodDunkel", (0.27, 0.15, 0.08)); HALS = mat("WoodHals", (0.55, 0.33, 0.16)); LOCH = mat("SoundHole", (0.09, 0.05, 0.03))
METALL = mat("MetalAxt", (0.72, 0.76, 0.8), 0.4, 0.4); SCHNEIDE = mat("MetalHell", (0.93, 0.95, 0.97), 0.4, 0.3)
SAITE = mat("String", (0.95, 0.94, 0.86), 0.6, 0.3); BLATT = mat("LeafGitarre", (0.3, 0.62, 0.22)); ROT = mat("ClothRot", (0.78, 0.18, 0.14))
STUMPF = mat("BarkStumpf", (0.4, 0.27, 0.16)); SCHNITT = mat("WoodSchnitt", (0.86, 0.68, 0.43)); BRETT = mat("WoodBrett", (0.72, 0.5, 0.27))

UMRISS = [(-0.24, 0.05), (-0.228, 0.115), (-0.195, 0.17), (-0.14, 0.198), (-0.08, 0.192), (-0.025, 0.16), (0.02, 0.137), (0.065, 0.137),
          (0.115, 0.153), (0.16, 0.143), (0.192, 0.1), (0.205, 0.045)]


def form(f, rand=0.0):
    """Gitarren-Umriss, f mal so groß um die Mitte des Bauchs"""
    p = [(x * f, -0.03 + (z + 0.03) * f) for z, x in UMRISS]
    return p + [(-x, z) for x, z in reversed(p)]


def bauen():
    o = [prism(form(1.0), 0.1, (0, 0, 0), RINDE, 0.012, 'XZ')]
    for i, (f, m) in enumerate(((0.95, DECKE), (0.74, RING), (0.68, DECKE), (0.47, RING), (0.41, DECKE))):  # Jahresringe
        o.append(prism(form(f), 0.004, (0, 0.05 + i * 0.0015, 0), m, 0, 'XZ'))
    o.append(prism(form(0.95), 0.004, (0, -0.05, 0), HALS, 0, 'XZ'))
    o.append(cyl(0.047, 0.006, (0, 0.059, 0.055), LOCH, 12, rot=(math.pi / 2, 0, 0)))
    for k in range(9):  # Blätterkranz ums Schallloch (oben sitzt der Hals)
        a = math.pi / 2 + math.tau * (k + 1) / 10
        o.append(box((0.034, 0.006, 0.016), (math.cos(a) * 0.063, 0.059, 0.055 + math.sin(a) * 0.063), BLATT, rot=(0, -a + 0.5, 0), taper=(0.4, 1)))
    o += [box((0.13, 0.018, 0.026), (0, 0.062, -0.115), DUNKEL, 0.004), box((0.075, 0.012, 0.006), (0, 0.073, -0.108), SCHNITT)]  # Steg
    o += [box((0.052, 0.034, 0.46), (0, 0.042, 0.4), HALS, 0.008), box((0.056, 0.012, 0.52), (0, 0.063, 0.37), DUNKEL)]  # Hals, Griffbrett
    o += [box((0.057, 0.005, 0.005), (0, 0.069, 0.13 + 0.482 * (1 - 0.5 ** (n / 7.0)) * 1.62), SAITE) for n in range(1, 9)]  # Bünde
    for z in (0.33, 0.45, 0.55):
        o.append(box((0.014, 0.003, 0.014), (0, 0.0695, z), SCHNITT, rot=(0, math.pi / 4, 0)))
    o.append(box((0.058, 0.02, 0.01), (0, 0.064, 0.632), SCHNITT))  # Sattel
    for k in range(6):
        x = (k - 2.5) * 0.0078
        o.append(box((0.003, 0.003, 0.745), (x, 0.0755, 0.262), SAITE))
    # Kopf: Stiel mit Wirbeln, obendrauf eine kleine Axt
    o.append(box((0.07, 0.032, 0.17), (0, 0.045, 0.72), HALS, 0.008, taper=(0.85, 1)))
    for s in (-1, 1):
        for z in (0.665, 0.705):
            o += [cyl(0.006, 0.04, (0.05 * s, 0.045, z), METALL, 6, rot=(0, math.pi / 2, 0)), box((0.016, 0.02, 0.024), (0.074 * s, 0.045, z), RINDE, 0.004)]
    axt = [(-0.045, 0.735), (-0.045, 0.795), (0.04, 0.795), (0.1, 0.83), (0.125, 0.765), (0.1, 0.7), (0.04, 0.735)]
    o.append(prism(axt, 0.05, (0, 0.045, 0), METALL, 0.004, 'XZ', sharp={3, 4, 5}))
    o.append(prism([(0.1, 0.832), (0.128, 0.765), (0.1, 0.698), (0.116, 0.765)], 0.012, (0, 0.045, 0), SCHNEIDE, 0, 'XZ'))
    o += [box((0.075, 0.04, 0.018), (0, 0.045, 0.645), ROT, 0.004), box((0.016, 0.01, 0.07), (0.044, 0.05, 0.615), ROT, rot=(0, 0.35, 0), taper=(0.6, 1))]  # rotes Tuch am Hals
    return join(o, "Gitarre")


def staender():
    o = [cyl(0.34, 0.34, (0, 0, 0.17), STUMPF, 11, r2=0.29), cyl(0.27, 0.02, (0, 0, 0.345), SCHNITT, 11), cyl(0.17, 0.006, (0, 0, 0.357), RING, 11), cyl(0.14, 0.006, (0, 0, 0.359), SCHNITT, 11)]
    for a in (0.4, 1.9, 3.3, 4.6, 5.6):  # Wurzeln
        o.append(cyl(0.1, 0.34, (math.cos(a) * 0.33, math.sin(a) * 0.33, 0.1), STUMPF, 6, rot=(0, 1.95, a), r2=0.04))
    o += [cyl(0.055, 1.5, (0, -0.17, 1.05), STUMPF, 7, r2=0.045), cyl(0.03, 0.16, (0.07, -0.11, 1.28), STUMPF, 6, rot=(-0.9, 0.5, 0), r2=0.02),
          cyl(0.03, 0.16, (-0.07, -0.11, 1.28), STUMPF, 6, rot=(-0.9, -0.5, 0), r2=0.02)]  # Astgabel hält den Hals
    o += [box((0.98, 0.05, 0.4), (0, -0.12, 1.75), BRETT, 0.012), box((1.02, 0.035, 0.045), (0, -0.11, 1.965), STUMPF, 0.01), box((1.02, 0.035, 0.045), (0, -0.11, 1.535), STUMPF, 0.01)]
    for s in (-1, 1):
        o.append(cyl(0.012, 0.02, (0.44 * s, -0.092, 1.75), METALL, 6, rot=(math.pi / 2, 0, 0)))
    o += [box((0.1, 0.02, 0.05), (0.5 * s, -0.09, 1.95), BLATT, rot=(0, 0.6 * s, 0), taper=(0.4, 1)) for s in (-1, 1)]
    return join(o, "GitarrenStaender")


g = bauen()
s = staender()
print({o.name: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in (g, s)})
if "--icon" in sys.argv:
    g.rotation_euler = (0, 0.78, 0); g.scale = (1.25, 1.25, 0.9)
    ziel = os.path.join(D, "..", "icons", "item_gitarre.png")
    render_icon(ziel, [g], 512, (0.25, 1.6, 0.25))
    import bpy, numpy as np  # schmales Ding: auf den Rand zuschneiden, damit es das Feld füllt
    b = bpy.data.images.load(os.path.abspath(ziel)); a = np.array(b.pixels[:]).reshape(b.size[1], b.size[0], 4)
    ys, xs = np.where(a[:, :, 3] > 0.05); a = a[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    k = max(a.shape[:2]) + 16; q = np.zeros((k, k, 4)); y, x = (k - a.shape[0]) // 2, (k - a.shape[1]) // 2
    q[y:y + a.shape[0], x:x + a.shape[1]] = a
    n = bpy.data.images.new("icon", k, k, alpha=True); n.pixels = q.ravel().tolist(); n.scale(128, 128)
    n.filepath_raw = os.path.abspath(ziel); n.file_format = 'PNG'; n.save()
    g.rotation_euler = (0, 0, 0); g.scale = (1, 1, 1)
export(os.path.join(D, "..", "models", "gitarre.glb"), [g, s])
