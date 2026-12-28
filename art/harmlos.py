# Ersatz-Modelle für Steam (plattform.gd ERSATZ, Adrian: "Nur für Steam austauschen"): Kaugummi, Minze und Zuckerbeeren statt Rauchzeug,
# Kokos-Klopfer statt Automaten. Läuft in art/geheim.py mit: HARMLOS=1 python art/geheim.py
# -> models/harmlos_geheim.glb (Hütte, Pflanzen), models/harmlos_items.glb, models/harmlos_klopfer.glb, icons/harmlos/*.png
from spass_kit import *
IH = os.path.join(I, "harmlos"); os.makedirs(IH, exist_ok=True)
MINZ = mat("LeafMinze", (0.3, 0.78, 0.46)); MINZD = mat("LeafMinzeDunkel", (0.2, 0.6, 0.36)); BUSCH = mat("LeafBusch", (0.36, 0.66, 0.26)); BEERE = mat("Beere", (0.98, 0.3, 0.5)); BEEREH = mat("BeereHell", (1.0, 0.55, 0.68))
STIEL = mat("BarkStiel", (0.45, 0.32, 0.2)); SCHNUR = mat("ClothSchnur", (0.85, 0.72, 0.45)); KORB = mat("WoodKorb", (0.72, 0.5, 0.28))
ROSA = mat("GummiRosa", (1.0, 0.52, 0.7)); TUERK = mat("GummiTuerkis", (0.35, 0.86, 0.8)); BLAU = mat("GummiBlau", (0.4, 0.6, 1.0)); GELB = mat("GummiGelb", (1.0, 0.84, 0.3)); WEISS = mat("GummiWeiss", (1.0, 0.97, 0.92))
ROTL = mat("LackRot2", (0.92, 0.24, 0.24)); HOLZ = mat("WoodHell", (0.8, 0.58, 0.34)); HOLZD = mat("WoodDunkel", (0.5, 0.31, 0.18)); MESSING = mat("PutzGold2", (1.0, 0.76, 0.2)); KOKO = mat("Kokos2", (0.46, 0.28, 0.15)); GRUENL = mat("LackGruen2", (0.3, 0.75, 0.32))


def minze(stufe):
    """Büschel aus kleinen Blattpaaren"""
    s = [0.45, 0.8, 1.15][stufe]; p = []
    for t in range([3, 5, 7][stufe]):
        w = t * 2.4; ax = cos(w) * 0.22 * (t > 0); ay = sin(w) * 0.22 * (t > 0); h = s * (1.1 - 0.12 * (t % 3))
        p.append(rohr([(ax * 0.4, ay * 0.4, 0.5), (ax * 1.3, ay * 1.3, 0.55 + h)], 0.022, MINZD, 5))
        for k in range([2, 3, 4][stufe]):
            z = 0.62 + h * (k + 0.6) / [2, 3, 4][stufe]; f = 0.4 + 0.9 * (z - 0.5) / h
            for q in (0, 1):
                a = w + k * pi / 2 + q * pi
                p.append(blatt((ax * f, ay * f, z), (cos(a), sin(a), 0.35), 0.2 + 0.16 * s, 0.13 + 0.1 * s, MINZ if (k + t) % 2 else MINZD, 0.5, 2))
    return join(p, "Tabak%d" % (stufe + 1))


def beerenbusch(stufe):
    s = [0.45, 0.8, 1.15][stufe]
    p = [rohr([(0, 0, 0.5), (0.03, 0, 0.6 + 0.5 * s)], 0.05 * s + 0.02, STIEL, 6)]
    for k in range([3, 5, 7][stufe]):
        a = k * 2.4; r = 0.3 * s * (k > 0)
        p.append(ico(0.34 * s + 0.05, (cos(a) * r, sin(a) * r, 0.62 + s * (0.35 + 0.13 * k)), BUSCH if k % 2 else MINZD, 1))
    for k in range([0, 4, 14][stufe]):
        a = k * 2.4; z = 0.75 + s * (0.1 + 0.075 * k)
        r = 0.62 * s + 0.08 * s * sin(k * 1.1)
        p.append(ico(0.1, (cos(a) * r, sin(a) * r, z), BEERE if k % 3 else BEEREH, 1))
    return join(p, "Gras%d" % (stufe + 1))


pflanzen = [f(i) for f in (minze, beerenbusch) for i in range(3)]
export(os.path.join(M, "harmlos_geheim.glb"), [huette] + pflanzen)


def bonbon(name, r, farben, stern_m=None):
    """Kugel im gedrehten Papier: zwei Fächer links und rechts"""
    p = [dreh([(0.02, -r), (r * 0.7, -r * 0.72), (r, 0), (r * 0.7, r * 0.72), (0.02, r)], farben, 12, (0, 0, r))]
    for s in (-1, 1):
        for k in range(6):
            a = k * tau / 6
            p.append(netz([(s * r * 0.9, 0, r), (s * r * 1.75, cos(a) * r * 0.62, r + sin(a) * r * 0.62), (s * r * 1.75, cos(a + 1.0) * r * 0.62, r + sin(a + 1.0) * r * 0.62), (s * r * 1.7, cos(a + 0.5) * r * 0.4, r + sin(a + 0.5) * r * 0.4)],
                          [(0, 1, 3), (0, 3, 2), (0, 2, 1)], [WEISS if k % 2 else farben[k % len(farben)]]))
    if stern_m:
        p.append(form(stern(r * 0.55), 0.06, (0, r * 0.97, r), stern_m))
    return join(p, name)


def fertig(o, kante=1.0):
    """wie items.py: größte Kante 1 m, steht auf dem Boden, Mitte im Ursprung"""
    v = [p.co.copy() for p in o.data.vertices]
    mn = [min(p[i] for p in v) for i in range(3)]; mx = [max(p[i] for p in v) for i in range(3)]
    s = kante / max(b - a for a, b in zip(mn, mx))
    for p in o.data.vertices:
        p.co = ((p.co.x - (mn[0] + mx[0]) / 2) * s, (p.co.y - (mn[1] + mx[1]) / 2) * s, (p.co.z - mn[2]) * s)
    return o


tab = join([blatt((0, 0, 0.12), (cos(a), sin(a), 0.5), 0.85, 0.5, [MINZ, MINZD][k % 2], 0.6, 3) for k, a in enumerate((0.7, 1.57, 2.45))] + [blatt((0, 0, 0.1), (cos(a), sin(a), 0.1), 0.6, 0.36, MINZD, 0.4, 3) for a in (0.1, 3.0)]
           + [cyl(0.07, 0.34, (0, -0.05, 0.05), MINZD, 7, rot=(1.2, 0, 0)), cyl(0.1, 0.08, (0, 0, 0.08), SCHNUR, 8, rot=(1.2, 0, 0))], "tabak")
gra = join([dreh([(0.3, 0), (0.46, 0.34), (0.5, 0.36), (0.5, 0.42), (0.42, 0.42)], [KORB, HOLZD], 14)] + [ico(0.15, (cos(k * 2.4) * 0.09 * sqrt_k, sin(k * 2.4) * 0.09 * sqrt_k, 0.62 - 0.05 * sqrt_k), BEERE if k % 3 else BEEREH, 1) for k in range(12) for sqrt_k in (k ** 0.5,)]
           + [blatt((0, 0, 0.72), (cos(a), sin(a), 0.6), 0.3, 0.2, MINZ, 0.5, 2) for a in (0.4, 2.6)], "gras")
dinge = [tab, gra, bonbon("zigarette", 0.3, [TUERK, WEISS]), bonbon("joint", 0.3, [ROSA, GELB, TUERK, BLAU]), bonbon("zigarre", 0.42, [ROSA, ROSA, BEERE], GELB)]
for o in dinge:
    fertig(o)
for q, n in ((pflanzen[2], "tabakpflanze"), (pflanzen[5], "graspflanze")):
    c = q.copy(); c.data = q.data.copy(); c.name = n; bpy.context.scene.collection.objects.link(c); dinge.append(fertig(c))
export(os.path.join(M, "harmlos_items.glb"), dinge)

# ---------------------------------------------------------------- Kokos-Klopfer: hinten die Leiter mit bunten Feldern, vorn das Kissen, oben die Glocke
def klopfer(nr, m):
    a = [box((1.2, 0.95, 0.16), (0, 0, 0.08), HOLZD, 0.03), box((0.62, 0.16, 2.5), (0, -0.18, 1.35), m, 0.05), box((0.42, 0.06, 2.2), (0, -0.08, 1.35), WEISS, 0.02)]
    for k in range(6):  # Felder: unten blau, oben rot
        a.append(box((0.36, 0.03, 0.3), (0, -0.045, 0.5 + k * 0.34), [BLAU, TUERK, GRUENL, GELB, ROSA, ROTL][k], 0.01))
    a += [box((0.05, 0.08, 2.15), (0, -0.02, 1.35), HOLZD), dreh([(0.24, 0.16), (0.27, 0.5), (0.22, 0.57), (0.0, 0.59)], [ROTL, WEISS], 12, (0, 0.3, 0)),
          form(schildform(1.15, 0.36), 0.1, (0, 0.0, 2.62), MESSING), form(schildform(1.05, 0.27), 0.14, (0, 0.0, 2.62), HOLZD),
          form(schildform(0.96, 0.34), 0.08, (0, 0.58, 0.24), MESSING), form(schildform(0.88, 0.26), 0.12, (0, 0.58, 0.24), HOLZD)]
    for s in (-1, 1):
        a.append(rohr([(s * 0.52, -0.1, 0.16), (s * 0.4, -0.16, 1.3), (s * 0.31, -0.18, 2.3)], 0.04, MESSING, 6))
    return join(a, "Klopfer%d" % nr)
kl = [klopfer(i, m) for i, m in enumerate((ROTL, BLAU, GRUENL, mat("LackOrange", (0.98, 0.6, 0.2))))]
kl.append(join([dreh([(0.17, 0), (0.15, 0.05), (0.1, 0.14), (0.05, 0.2), (0.0, 0.21)], MESSING, 12), ico(0.035, (0, 0, -0.01), HOLZD, 1)], "Glocke"))
kl.append(join([ico(0.115, (0, 0, 0), KOKO, 2)] + [fleck(0.022, (x, 0.108, z), (0, 1, 0), HOLZD) for x, z in ((-0.035, 0.02), (0.035, 0.02), (0, -0.035))], "Nuss"))
kl.append(join([cyl(0.035, 0.95, (0, 0, 0.47), HOLZ, 8), cyl(0.12, 0.34, (0, 0, 0.98), HOLZD, 10, rot=(pi / 2, 0, 0)), cyl(0.13, 0.05, (0, 0.15, 0.98), MESSING, 10, rot=(pi / 2, 0, 0)), cyl(0.13, 0.05, (0, -0.15, 0.98), MESSING, 10, rot=(pi / 2, 0, 0))], "Hammer"))
export(os.path.join(M, "harmlos_klopfer.glb"), kl)

for o in dinge:
    render_icon(os.path.join(IH, "item_%s.png" % o.name.split(".")[0]), [o], 128, cam_dir=(0.4, 0.7, 1.4) if o.name == "tabak" else (0.5, 1.5, 0.9))
render_icon(os.path.join(IH, "st_geheim.png"), [huette], 128, cam_dir=(1.3, 1.6, 0.8))
render_icon(os.path.join(IH, "automat.png"), [kl[0]], 128, cam_dir=(1.0, 1.6, 0.7))
if os.environ.get("VORSCHAU"):
    v = os.environ["VORSCHAU"]
    render_icon(os.path.join(v, "huette.png"), [huette], 500, cam_dir=(0.6, 1.6, 0.4))
    for n, objs, d in (("pfl", pflanzen, 1.6), ("kl", kl, 1.6), ("dinge", dinge, 1.3)):
        for i, o in enumerate(objs): o.location.x = i * d
        render_icon(os.path.join(v, n + ".png"), objs, 900, cam_dir=(0.1, 1.6, 0.4))
