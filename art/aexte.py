# Update 60 "Aexte sammeln & schmieden": 20 Sammler-Aexte aus Kopf (5 Formen), Metall, Stiel-Holz und Griff,
# plus die Axt-Wand fuers Camp. Griffpunkt = Ursprung, Stiel entlang +Z, Schneide nach +Y (wie art/werkzeuge.py).
# -> models/aexte.glb (SAxt0..SAxt19, AxtWand), icons/sa_<n>.png, icons/wk_axtwand.png
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models"); I = os.path.join(D, "..", "icons")
METAL = {
    "eisen": mat("MEisen", (0.55, 0.56, 0.6), 0.85, 0.35), "kupfer": mat("MKupfer", (0.85, 0.45, 0.25), 0.9, 0.35),
    "obsidian": mat("MObsidian", (0.16, 0.1, 0.22), 0.4, 0.15), "gold": mat("MGold", (1.0, 0.75, 0.22), 0.95, 0.25),
    "kristall": mat("MKristall", (0.45, 0.9, 1.0), 0.2, 0.1, emit=(0.15, 0.4, 0.5)), "glut": mat("MGlut", (1.0, 0.4, 0.08), 0.3, 0.4, emit=(1.2, 0.35, 0.05)),
    "mond": mat("MMond", (0.85, 0.9, 1.0), 0.6, 0.2, emit=(0.4, 0.45, 0.7)),
}
EDGE = mat("Schneide", (0.97, 0.97, 1.0), 1.0, 0.12)
WOOD = {"eiche": mat("HEiche", (0.62, 0.4, 0.22)), "dunkel": mat("HDunkel", (0.28, 0.17, 0.1)), "harzholz": mat("HHarz", (0.8, 0.45, 0.12)),
        "eisenholz": mat("HEisenholz", (0.35, 0.33, 0.32)), "bernsteinholz": mat("HBernstein", (0.95, 0.62, 0.2)), "goldholz": mat("HGold", (0.95, 0.75, 0.3), 0.4, 0.4),
        "bossholz": mat("HBoss", (0.42, 0.2, 0.28)), "kristallholz": mat("HKristall", (0.6, 0.85, 0.95), 0.1, 0.3), "hell": mat("HHell", (0.85, 0.7, 0.48))}
LEDER = mat("Leder", (0.38, 0.2, 0.08)); HARZ = mat("GriffHarz", (1.0, 0.55, 0.1), 0.1, 0.2, emit=(0.3, 0.12, 0.0))
GDRAHT = mat("Golddraht", (1.0, 0.8, 0.3), 0.95, 0.25); FELL = mat("Fell", (0.55, 0.42, 0.3)); FELL2 = mat("FellHell", (0.85, 0.8, 0.72))
WD = mat("WandHolz", (0.5, 0.32, 0.18)); WL = mat("WandHell", (0.72, 0.52, 0.32)); MET = mat("Haken", (0.3, 0.3, 0.32), 0.8, 0.4)

def head(shape, z, m, s=1.0):
    P = []
    if shape == "beil":
        P = [[(-0.04, z + 0.06), (0.1, z + 0.05), (0.22, z + 0.12), (0.23, z - 0.1), (0.1, z - 0.05), (-0.04, z - 0.06)]]
    elif shape == "bart":
        P = [[(-0.04, z + 0.06), (0.1, z + 0.06), (0.25, z + 0.14), (0.27, z - 0.04), (0.16, z - 0.24), (0.1, z - 0.06), (-0.04, z - 0.06)]]
    elif shape == "doppel":
        P = [[(-0.02, z + 0.06), (0.08, z + 0.05), (0.24, z + 0.17), (0.26, z - 0.17), (0.08, z - 0.05), (-0.02, z - 0.06)],
             [(0.02, z + 0.06), (-0.08, z + 0.05), (-0.24, z + 0.17), (-0.26, z - 0.17), (-0.08, z - 0.05), (0.02, z - 0.06)]]
    elif shape == "sichel":
        pts = [(-0.04, z + 0.05), (0.08, z + 0.05)]
        for k in range(9):
            a = -1.2 + k * 0.3
            pts.append((0.12 + 0.16 * math.cos(a), z + 0.2 * math.sin(-a)))
        pts += [(0.08, z - 0.05), (-0.04, z - 0.05)]
        P = [pts]
    elif shape == "wikinger":
        P = [[(-0.05, z + 0.07), (0.1, z + 0.07), (0.18, z + 0.2), (0.32, z + 0.24), (0.33, z - 0.2), (0.2, z - 0.16), (0.1, z - 0.07), (-0.05, z - 0.07)]]
    out = []
    for pts in P:
        pts = [(a * s, z + (b - z) * s) for a, b in pts]
        far = max(range(len(pts)), key=lambda i: abs(pts[i][0]))
        sharp = {i for i in range(len(pts)) if abs(pts[i][0]) > abs(pts[far][0]) * 0.8}
        out.append(prism(pts, 0.08, m=m, sharp=sharp))
    out.append(box((0.1, 0.11, 0.12), (0, -0.03 if shape != "doppel" else 0, z), METAL["eisen"] if m != METAL["eisen"] else WOOD["dunkel"], 0.01))
    return out

def grip(kind):
    if kind == "leder":
        return [box((0.07, 0.075, 0.18), (0, 0, -0.03), LEDER, 0.012)] + [box((0.075, 0.08, 0.015), (0, 0, -0.1 + i * 0.045), mat("LederDunkel", (0.22, 0.11, 0.04))) for i in range(4)]
    if kind == "harz":
        return [box((0.075, 0.08, 0.18), (0, 0, -0.03), HARZ, 0.02), ico(0.05, (0, 0, -0.14), HARZ, 1)]
    if kind == "golddraht":
        return [box((0.065, 0.07, 0.18), (0, 0, -0.03), LEDER, 0.01)] + [cyl(0.045, 0.012, (0, 0, -0.1 + i * 0.03), GDRAHT, 8) for i in range(6)]
    return [box((0.09, 0.095, 0.2), (0, 0, -0.03), FELL, 0.03), ico(0.055, (0, 0, -0.15), FELL2, 1), box((0.02, 0.02, 0.12), (0, 0.03, -0.2), LEDER)]

AXES = [  # Reihenfolge = aexte.gd SAMMEL
    ("beil", "eisen", "eiche", "leder"), ("beil", "kupfer", "eiche", "leder"), ("bart", "eisen", "eiche", "leder"), ("bart", "kupfer", "harzholz", "harz"),
    ("doppel", "obsidian", "dunkel", "leder"), ("doppel", "glut", "dunkel", "golddraht"), ("bart", "eisen", "eisenholz", "leder"), ("sichel", "gold", "bernsteinholz", "harz"),
    ("sichel", "kristall", "hell", "golddraht"), ("wikinger", "kupfer", "eiche", "fell"), ("wikinger", "gold", "goldholz", "golddraht"), ("beil", "mond", "hell", "fell"),
    ("doppel", "eisen", "bossholz", "fell"), ("bart", "gold", "goldholz", "golddraht"), ("sichel", "glut", "dunkel", "fell"), ("wikinger", "obsidian", "bossholz", "leder"),
    ("beil", "kristall", "kristallholz", "harz"), ("wikinger", "mond", "eisenholz", "fell"), ("doppel", "gold", "kristallholz", "golddraht"), ("wikinger", "kristall", "goldholz", "golddraht"),
]
out = []
for i, (sh, me, wo, gr) in enumerate(AXES):
    big = 1.25 if i >= 17 else (1.1 if i >= 12 else 1.0)
    L = 0.78 + 0.06 * big
    a = [box((0.055, 0.06, L), (0, 0, L / 2 - 0.08), WOOD[wo], 0.015, taper=(0.9, 0.9))]
    a += head(sh, L - 0.16, METAL[me], big)
    a += grip(gr)
    if i >= 17:  # Legendaere: Edelstein am Kopf + Spitze oben
        a += [ico(0.045, (0.06, -0.06, L - 0.16), METAL["kristall"] if me != "kristall" else METAL["gold"], 1), box((0.05, 0.05, 0.14), (0, 0, L - 0.02), METAL[me], 0.01, taper=(0.1, 0.1))]
    out.append(join(a, "SAxt%d" % i))

# Axt-Wand: Holzwand 4.4 x 2.6 mit 20 Haken in 2 Reihen, Schild oben (Axt-Positionen in aexte.gd WALL_SLOT)
w = [box((4.6, 0.25, 2.8), (0, -0.1, 1.6), WD, 0.04), box((4.8, 0.35, 0.2), (0, -0.05, 3.05), WL, 0.03), box((4.8, 0.35, 0.2), (0, -0.05, 0.15), WL, 0.03),
     box((0.25, 0.4, 3.2), (-2.4, -0.05, 1.6), WL, 0.03), box((0.25, 0.4, 3.2), (2.4, -0.05, 1.6), WL, 0.03), box((1.8, 0.1, 0.4), (0, 0.06, 3.3), WL, 0.03)]
for r in range(2):
    for c in range(10):
        w.append(box((0.05, 0.14, 0.05), (-2.0 + c * 0.444, 0.08, 2.35 - r * 1.25), MET))
out.append(join(w, "AxtWand"))

export(os.path.join(M, "aexte.glb"), out)
for i in range(20):
    render_icon(os.path.join(I, "sa_%d.png" % i), [out[i]], 128, cam_dir=(1.6, 0.2, 0.15))
render_icon(os.path.join(I, "wk_axtwand.png"), [out[20]], 128, cam_dir=(0.4, 1.6, 0.5))
print("ok aexte")
