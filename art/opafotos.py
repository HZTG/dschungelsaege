# Macht aus den Rohbildern (--shot --waldneu=fotos) Opas alte Fotos: braun, körnig, fleckig, mit Knick -> textures/opafoto_N.jpg
# Aufruf: python art/opafotos.py Ordner_mit_snap_wn_fotos_rohN.png
import os, sys, random
from PIL import Image, ImageOps, ImageFilter, ImageDraw, ImageChops
D = os.path.dirname(os.path.abspath(__file__))
for i in range(6):
    b = Image.open(os.path.join(sys.argv[1], "snap_wn_fotos_roh%d.png" % i)).convert("L").resize((640, 360), Image.LANCZOS)
    random.seed(i)
    b = ImageOps.autocontrast(b, cutoff=1).filter(ImageFilter.GaussianBlur(.6))
    b = Image.blend(b, Image.effect_noise(b.size, 60), .10)
    c = ImageOps.colorize(b, (46, 28, 16), (246, 226, 186), mid=(158, 118, 78))
    v = Image.new("L", b.size, 0); ImageDraw.Draw(v).ellipse((-90, -70, 730, 430), fill=255)
    c = Image.composite(c, Image.blend(c, Image.new("RGB", b.size, (70, 44, 26)), .55), v.filter(ImageFilter.GaussianBlur(70)))
    m = Image.new("L", b.size, 0); d = ImageDraw.Draw(m)
    x = random.randint(120, 520); d.line((x, 0, x + random.randint(-60, 60), 360), fill=150, width=2)
    for _ in range(26): p = random.randint(0, 640), random.randint(0, 360); r = random.random() * 2; d.ellipse((p[0] - r, p[1] - r, p[0] + r, p[1] + r), fill=200)
    e = random.choice(((0, 0), (640, 0), (0, 360), (640, 360))); d.polygon((e, (abs(e[0] - 46), e[1]), (e[0], abs(e[1] - 38))), fill=230)
    c.paste((250, 238, 210), mask=m.filter(ImageFilter.GaussianBlur(.7)))
    c.save(os.path.join(D, "..", "textures", "opafoto_%d.jpg" % i), quality=80)
