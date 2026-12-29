# Runde 216: Bild für die Kachel "Musik zum Stummfilm" (bandfilm.gd): icons/bi_film.png. Aufruf: python3 art/bandfilm216.py
import os
from PIL import Image, ImageDraw
BRAUN, HELL, DUNKEL = (92, 51, 26), (237, 219, 178), (43, 28, 18)
a = Image.new("RGBA", (512, 512)); d = ImageDraw.Draw(a); s = lambda *k: tuple(x * 2 for x in k)
d.rounded_rectangle(s(8, 36, 248, 220), 28, BRAUN); d.rectangle(s(22, 50, 234, 206), HELL)
for i in range(8):
    for y in (56, 188): d.rectangle(s(30 + i * 26, y, 43 + i * 26, y + 11), DUNKEL)
d.ellipse(s(92, 96, 164, 172), DUNKEL); d.ellipse(s(112, 112, 162, 164), HELL); d.rectangle(s(84, 98, 176, 106), DUNKEL); d.pieslice(s(100, 70, 158, 130), 180, 360, DUNKEL)
for x in (128, 146): d.ellipse(s(x, 124, x + 8, 134), DUNKEL)
d.arc(s(122, 130, 156, 156), 20, 160, DUNKEL, 7)
a.resize((128, 128), Image.LANCZOS).save(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "icons", "bi_film.png"))
