"""Rahmen, Grund und graue Fassung der Erfolgs-Bilder für Steam.
Aufruf: python art/erfolgsrahmen.py ORDNER_VON_ERFOLGSBILDER AUSGABEORDNER
Schreibt ERF_KÜRZEL_ACHIEVED.png und ERF_KÜRZEL_UNACHIEVED.png (256), dazu das Symbol des Spiels. Das sind die Namen, die Steam beim Hochladen erkennt (Kürzel wie plattform.gd api_name)."""
import os, re, sys
from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter

HIER = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
REIN, AUS = sys.argv[1:3]
G = 512
GRUND = {"wald": ((150, 214, 96), (30, 104, 62)), "himmel": ((170, 226, 255), (38, 112, 190)), "gold": ((255, 226, 120), (206, 112, 24)), "abend": ((255, 190, 120), (188, 62, 60)),
         "nacht": ((112, 128, 220), (28, 26, 84)), "tuerkis": ((150, 240, 214), (16, 124, 130)), "lila": ((222, 176, 255), (104, 48, 160))}
FARBE = {"wald": "baum1 baum100 baum1k baum10k zone3 hoch still theater packesel hut1 hut10 affenfoto wankel", "himmel": "licht5 basis3 huepf segel dusche fenster verlaufen platt frueh paparazzi",
         "gold": "mio mrd leer schnaps sorge antwort blatt stiefel", "abend": "boss1 buch10 feuer ritt gitarre obst rempler bauch marathon", "nacht": "zone6 nachttanz nachteule sitz knall leise zone10",
         "tuerkis": "team kapi enten bananen selfie helfer20 marke", "lila": "mega gefuehle rausch schenker seiten"}


def rund(rand, radius):
    m = Image.new("L", (G * 2, G * 2))
    ImageDraw.Draw(m).rounded_rectangle((rand * 2, rand * 2, (G - rand) * 2 - 1, (G - rand) * 2 - 1), radius * 2, fill=255)
    return m.resize((G, G), Image.LANCZOS)


def grund(a, b):
    """Heller Schein in der Mitte, dunkler Rand"""
    r = Image.radial_gradient("L").resize((G, G)).point(lambda v: min(255, int(v * 1.25)))
    return Image.composite(Image.new("RGB", (G, G), b), Image.new("RGB", (G, G), a), r)


def rahmen():
    """Holzrahmen mit goldener Innenkante"""
    holz = Image.open(os.path.join(HIER, "textures", "mix_planken.png")).convert("L").resize((G // 2, G // 2), Image.NEAREST)
    platte = Image.new("L", (G, G))
    for i in range(4):
        platte.paste(holz, (i % 2 * G // 2, i // 2 * G // 2))
    f = Image.merge("RGB", [platte.point(lambda v, c=c: min(255, int(v * c))) for c in (0.78, 0.46, 0.22)])
    voll = lambda c: Image.new("RGB", (G, G), c)
    b = Image.new("RGBA", (G, G))
    b.paste(voll((58, 28, 12)), (0, 0), rund(0, 92))
    b.paste(f, (0, 0), rund(9, 84))
    licht = ImageChops.subtract(rund(9, 84), ImageChops.offset(rund(9, 84), 0, 7))
    b.paste(voll((255, 208, 130)), (0, 0), licht.point(lambda v: v * 0.6))
    for rand, radius, c in ((35, 62, (92, 46, 14)), (39, 58, (255, 204, 74)), (48, 50, (120, 62, 16))):
        b.paste(voll(c), (0, 0), rund(rand, radius))
    return b


def kuerzel(datei, anfang, ende):
    text = open(os.path.join(HIER, datei), encoding="utf-8").read()
    return re.findall(r'^\t\["(\w+)"', text[text.index(anfang):].split(ende)[0], re.M)


def kachel(k, farbe, platz=372):
    """Szene k im Rahmen, 512"""
    b = rahmen()
    innen = rund(52, 46)
    b.paste(grund(*GRUND[farbe]), (0, 0), innen)
    d = Image.open(os.path.join(REIN, k + ".png")).convert("RGBA")
    d = d.crop(d.getbbox())
    g = platz / max(d.size)
    d = d.resize((round(d.width * g), round(d.height * g)), Image.LANCZOS)
    ganz = Image.new("RGBA", (G, G))
    ganz.paste(d, ((G - d.width) // 2, (G - d.height) // 2))
    a = ganz.getchannel("A")
    schatten = ImageChops.multiply(ImageChops.offset(a.filter(ImageFilter.GaussianBlur(9)), -7, 12).point(lambda v: v * 0.55), innen)
    b.paste(Image.new("RGB", (G, G), (10, 14, 24)), (0, 0), schatten)
    b.paste(Image.new("RGB", (G, G), (30, 18, 14)), (0, 0), a.filter(ImageFilter.MaxFilter(7)).filter(ImageFilter.GaussianBlur(1)))
    b.alpha_composite(ganz)
    return b


if __name__ == "__main__":
    alle = kuerzel("main.gd", "const ERFOLGE := [", "\n]") + kuerzel("lustig.gd", "const LISTE := [", "]]")
    farbe = {k: f for f, ks in FARBE.items() for k in ks.split()}
    assert len(alle) == 59 and set(alle) == set(farbe), set(alle) ^ set(farbe)
    os.makedirs(AUS, exist_ok=True)
    for k in alle:
        b = kachel(k, farbe[k]).resize((256, 256), Image.LANCZOS)
        name = os.path.join(AUS, "ERF_" + k.upper())
        b.save(name + "_ACHIEVED.png")
        grau = ImageEnhance.Brightness(ImageEnhance.Contrast(b.convert("L")).enhance(0.8)).enhance(0.62).convert("RGBA")
        grau.putalpha(b.getchannel("A"))
        grau.save(name + "_UNACHIEVED.png")
    b = kachel("symbol", "wald", 440)
    b.resize((256, 256), Image.LANCZOS).save(os.path.join(AUS, "shortcut_icon_256.png"))
    b.save(os.path.join(AUS, "shortcut_icon.ico"), sizes=[(x, x) for x in (16, 32, 48, 64, 128, 256)])
    flach = Image.new("RGB", (G, G), (58, 28, 12))   # JPG kann nicht durchsichtig sein
    flach.paste(b, (0, 0), b)
    flach.resize((184, 184), Image.LANCZOS).save(os.path.join(AUS, "app_icon_184x184.jpg"), quality=95)
