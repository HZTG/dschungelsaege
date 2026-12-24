"""Schriftzug "Tree's a Crowd" und die fertigen Steam-Bilder aus den gerenderten Kapseln (art/titelbild.py --freunde).
Aufruf: python art/steamlogo.py RENDERORDNER AUSGABEORDNER      Größen: partner.steamgames.com/doc/store/assets (Dezember 2026)"""
import os, sys
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

HIER = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SCHRIFT = os.path.join(HIER, "fonts", "Fredoka-Bold.ttf")


def logo(hoehe, zeilen=("Tree's", "a Crowd")):
    """Durchsichtiges Bild, Buchstaben hoehe Pixel groß: goldener Verlauf, dicker dunkler Rand, nach unten ausgezogen wie geschnitztes Holz"""
    f = ImageFont.truetype(SCHRIFT, hoehe)
    rand, tief, enge = round(hoehe * 0.13), round(hoehe * 0.1), round(hoehe * 0.92)
    br = max(round(f.getlength(z)) for z in zeilen) + rand * 4
    ho = enge * len(zeilen) + rand * 4 + tief + round(hoehe * 0.15)

    def maske(dick):
        m = Image.new("L", (br, ho))
        d = ImageDraw.Draw(m)
        for i, z in enumerate(zeilen):
            d.text((br / 2, rand * 2 + hoehe * 0.5 + i * enge), z, font=f, fill=255, stroke_width=dick, anchor="mm")
        return m
    dick, dunn = maske(rand), maske(0)
    aus = Image.new("RGBA", (br, ho))
    for k in range(tief, -1, -1):  # Tiefe
        aus.paste((38, 18, 8, 255) if k else (74, 37, 14, 255), (0, k), dick)
    verlauf = Image.new("RGB", (1, ho))
    for y in range(ho):
        t = ((y - rand * 2 - hoehe * 0.1) % enge) / enge
        verlauf.putpixel((0, y), tuple(round(a + (b - a) * t) for a, b in zip((255, 236, 120), (250, 158, 34))))
    aus.paste(verlauf.resize((br, ho)), (0, 0), dunn)
    glanz = ImageChops.subtract(dunn, ImageChops.offset(dunn, 0, max(1, round(hoehe * 0.035))))  # helle Oberkante
    aus.paste((255, 252, 215, 255), (0, 0), glanz.point(lambda v: v * 0.85))
    return aus.crop(aus.getbbox())


def drauf(bild, breite, mitte, zeilen=("Tree's", "a Crowd")):
    """Logo mit breite (Anteil) um mitte (Anteile) auf das Bild, dahinter ein weicher dunkler Hof"""
    l = logo(400, zeilen)
    w = round(bild.width * breite)
    l = l.resize((w, round(l.height * w / l.width)), Image.LANCZOS)
    x, y = round(bild.width * mitte[0] - w / 2), round(bild.height * mitte[1] - l.height / 2)
    hof = Image.new("L", bild.size)
    hof.paste(l.getchannel("A"), (x, y))
    hof = hof.filter(ImageFilter.GaussianBlur(bild.width * 0.018)).point(lambda v: v * 0.6)
    b = bild.convert("RGB")
    b.paste((14, 30, 26), (0, 0), hof)
    b.paste(l, (x, y), l)
    return b


if __name__ == "__main__":
    REIN, AUS = sys.argv[1:3]
    os.makedirs(AUS, exist_ok=True)
    da = lambda n: Image.open(os.path.join(REIN, n + ".png")).convert("RGB")
    ab = lambda b, n: b.save(os.path.join(AUS, n), quality=95)
    EINE = ("Tree's a Crowd",)
    ab(drauf(da("main_1232x706"), 0.5, (0.5, 0.225)), "main_capsule_1232x706.png")
    h = drauf(da("header_920x430"), 0.8, (0.5, 0.19), EINE)
    ab(h, "header_capsule_920x430.png")
    ab(h, "library_header_920x430.png")
    k = drauf(da("small_924x348"), 0.97, (0.5, 0.29), EINE).resize((462, 174), Image.LANCZOS)
    ab(k, "small_capsule_462x174.png")
    ab(drauf(da("vertical_748x896"), 0.86, (0.5, 0.185)), "vertical_capsule_748x896.png")
    ab(drauf(da("library_600x900"), 0.92, (0.5, 0.17)), "library_capsule_600x900.png")
    ab(da("hero_3840x1240"), "library_hero_3840x1240.png")
    l = logo(500)
    g = min(1280 / l.width, 720 / l.height)
    ab(l.resize((round(l.width * g), round(l.height * g)), Image.LANCZOS), "library_logo.png")
    ab(drauf(da("main_1232x706").crop((0, 6, 1232, 699)).resize((800, 450), Image.LANCZOS), 0.5, (0.5, 0.225)), "event_cover_800x450.png")
