# v34 Traenke (lange Wirkung): drei kantige Flaschen mit Korken, Etikett und leuchtender Fluessigkeit -> Icons + traenke.glb
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models"); I = os.path.join(D, "..", "icons")
SORTS = {  # name: (fluessigkeit, form)
    "trank_kraft": ((0.95, 0.15, 0.12), "bauch"),
    "trank_flink": ((0.2, 0.85, 1.0), "lang"),
    "trank_glueck": ((1.0, 0.8, 0.1), "herz"),
}
allobjs = []
for name, (col, form) in SORTS.items():
    reset()
    GL = mat("Glass" + name, (0.75, 0.9, 0.88), 0.0, 0.15)
    LQ = mat("Liquid" + name, col, emit=tuple(c * 0.7 for c in col))
    CORK = mat("Cork", (0.62, 0.42, 0.22)); LAB = mat("Label", (0.93, 0.86, 0.68)); STR = mat("String", (0.4, 0.2, 0.1))
    WAX = mat("Wax", (0.6, 0.1, 0.15)); HL = mat("Shine", (1, 1, 1), emit=(0.8, 0.8, 0.8))
    o = []
    if form == "bauch":
        o += [ico(0.5, (0, 0, 0.5), LQ, 1), ico(0.12, (0.22, -0.3, 0.72), HL, 0),
              cyl(0.16, 0.45, (0, 0, 1.05), GL, 8), cyl(0.13, 0.2, (0, 0, 1.33), CORK, 8)]
        o.append(box((0.5, 0.06, 0.3), (0, -0.47, 0.5), LAB, 0.01))
    elif form == "lang":
        o += [cyl(0.3, 0.9, (0, 0, 0.45), LQ, 6), box((0.06, 0.04, 0.6), (0.17, -0.26, 0.5), HL, 0.01),
              cyl(0.3, 0.25, (0, 0, 1.0), GL, 6, r2=0.12), cyl(0.12, 0.3, (0, 0, 1.25), GL, 6), cyl(0.1, 0.2, (0, 0, 1.47), CORK, 6)]
        o.append(box((0.36, 0.06, 0.32), (0, -0.28, 0.5), LAB, 0.01))
    else:
        o += [box((0.75, 0.42, 0.7), (0, 0, 0.42), LQ, 0.12, rot=(0, math.pi / 4, 0)), ico(0.09, (0.15, -0.22, 0.65), HL, 0),
              cyl(0.13, 0.4, (0, 0, 1.05), GL, 8), cyl(0.11, 0.2, (0, 0, 1.3), CORK, 8)]
    o += [cyl(0.17, 0.06, (0, 0, 1.2 if form != "lang" else 1.35), STR, 8), cyl(0.07, 0.04, (0.05, -0.15, 1.15 if form != "lang" else 1.3), WAX, 6, rot=(1.4, 0, 0))]
    b = join(o, name)
    render_icon(os.path.join(I, "item_%s.png" % name), [b], 128, cam_dir=(1.0, -1.5, 0.45))
print("ok traenke")
