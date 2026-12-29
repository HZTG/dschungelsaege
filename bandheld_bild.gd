extends Control
## Update 184: Was man beim Mitspielen über der Notenbahn sieht: Punkte, Serie, Sterne, die Band, kurze Rufe und am Ende die Holzkarte mit dem Ergebnis.
## Nur gemalt, gerechnet wird in bandheld.gd.

const CREME := Color(1.0, 0.95, 0.84)
const GOLD := Color(1.0, 0.82, 0.3)
const RUF := [Color(1.0, 0.85, 0.3), Color(0.75, 1.0, 0.6), Color(1.0, 0.6, 0.45)]
const ART_S := 7.0
const HANDY_MALEN_S := 0.03  # Runde 210: am Handy genügt es 30-mal in der Sekunde, das Malen der Schrift ist dort das Teuerste an der Band
const KARTE_S := 11.0        # so lange wie die drei Knöpfe von bandwahl.gd

var b: Node                 # bandheld.gd
var ruf := ""
var ruf_i := 0
var ruf_t := 0.0
var gross := ""
var gross_t := 0.0
var karte := {}
var karte_t := 0.0
var seit := 0.0
var art := ""               # Runde 207: was an diesem Instrument besonders ist (bandart.gd)
var art_t := 0.0
var mal_t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func neu() -> void:
	ruf_t = 0.0
	gross_t = 0.0
	karte_t = 0.0
	seit = 0.0


func wort(t: String, art: int) -> void:
	ruf = t
	ruf_i = art
	ruf_t = 0.6 if t.length() < 12 else 1.6


func reihe(l: RefCounted) -> void:
	if l.serie in [10, 20, 30]:
		gross = "%d am Stück! Alles zählt %dfach."
		gross_t = 1.8
		karte["mal"] = [l.serie, l.mal()]
	elif l.serie > 0 and l.serie % 50 == 0:
		gross = "%d am Stück! Das ganze Camp hört zu."
		gross_t = 1.8
		karte["mal"] = [l.serie]


func ergebnis(l: RefCounted, titel: String, rekord: bool) -> void:
	karte = {"titel": titel, "st": l.sterne(), "p": int(l.punkte), "q": int(l.quote() * 100.0), "s": l.beste, "rek": rekord}
	karte_t = KARTE_S
	b.main.play_sfx("buy" if l.sterne() >= 4 else "ping", null, -6.0)


## Der Host hat gerechnet (bandhut.gd): was in den Hut geflogen ist
func trinkgeld(t: String, warum: String) -> void:
	karte["geld"] = t
	karte["warum"] = warum
	karte_t = maxf(karte_t, KARTE_S - 1.0)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	seit += delta
	ruf_t = maxf(0.0, ruf_t - delta)
	gross_t = maxf(0.0, gross_t - delta)
	karte_t = maxf(0.0, karte_t - delta)
	if b and b.ueb == null:
		art_t = maxf(0.0, art_t - delta)
	mal_t -= delta
	if mal_t <= 0.0 or b == null or not b.main.mobile:
		mal_t = HANDY_MALEN_S
		queue_redraw()


func _text(t: String, p: Vector2, gr: int, c: Color, mitte := false) -> void:
	var f: Font = b.main.font_bold
	if mitte:
		p.x -= f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, gr).x * 0.5
	draw_string_outline(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, gr, maxi(4, gr / 5), Color(0.12, 0.06, 0.02, c.a))
	draw_string(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, gr, c)


func _absatz(t: String, mitte: Vector2, breit: float, gr: int, c: Color) -> void:
	var f: Font = b.main.font_bold
	var p := mitte - Vector2(breit * 0.5, 0)
	draw_multiline_string_outline(f, p, t, HORIZONTAL_ALIGNMENT_CENTER, breit, gr, -1, 5, Color(0.12, 0.06, 0.02, c.a))
	draw_multiline_string(f, p, t, HORIZONTAL_ALIGNMENT_CENTER, breit, gr, -1, c)


func _stern(m: Vector2, r: float, c: Color) -> void:
	var p := PackedVector2Array()
	for i in 10:
		p.append(m + Vector2.UP.rotated(i * PI / 5.0) * (r if i % 2 == 0 else r * 0.46))
	draw_colored_polygon(p, c)
	p.append(p[0])
	draw_polyline(p, Color(0.2, 0.1, 0.04), maxf(1.5, r * 0.1), true)


func _draw() -> void:
	if b == null or not b.spiele:
		return
	var k: float = clampf(minf(size.y / 720.0, size.x / 1150.0), 0.6, 2.2) * clampf(float(b.main.cfg.get("hud", 1.0)), 0.8, 1.2)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(k, k))
	var g := size / k
	var ba = b.bahnen.get(b.main._my_id())
	var l: RefCounted = ba.l if ba else null
	if b.ueb:
		_ueben(g)
	elif l:
		_punkte(l, g, 110.0 if b.main.mobile else 18.0)
		b.fk.banddschungel.karte(self, 110.0 if b.main.mobile else 18.0, 232.0)
	_band(g)
	b.fk.bandduell.malen(self, g)   # Runde 219
	if ruf_t > 0.0:
		var c: Color = RUF[ruf_i]
		c.a = minf(1.0, ruf_t * 4.0)
		_text(tr(ruf), Vector2(g.x * 0.5, g.y * 0.6 - (0.6 - minf(ruf_t, 0.6)) * 40.0), 40 if ruf.length() < 12 else 27, c, true)
	if l and b.ueb == null and (b.fk.bandzugabe.rufen(self, g) or b.fk.bandshow.ansagen(self, g) or b.frei.malen(self, g)):
		pass
	elif gross_t > 0.0 and karte.has("mal"):
		_text(tr(gross) % karte.mal, Vector2(g.x * 0.5, g.y * 0.2), 36, Color(GOLD, minf(1.0, gross_t * 3.0)), true)
	var wahl: Node = b.fk.bandwahl
	var unten := g.y * 0.24
	if b.fk.bandsprung.rufen(self, g):   # Runde 219: solange einer ins Publikum springt, sieht man nur ihn
		return
	b.fk.bandzettel.hinweis(self, g)
	b.fk.bandsprung.hinweis(self, g)
	if karte_t > 0.0 and karte.has("titel"):
		unten = _karte(g)
	elif b.fk.bandmehr.frage.malen(self, g):
		pass
	elif l == null and b.ueb == null and not wahl.da():
		_text(tr("Erst spielt die Vorband. Danach seid ihr dran!" if b.fk.konzert.band_wartet() else "Gleich geht es los!"), Vector2(g.x * 0.5, g.y * 0.24), 34, CREME, true)
	if wahl.da():
		wahl.zeichnen(self, Vector2(g.x * 0.5, unten))
	elif wahl.text_t > 0.0 and wahl.text != "":
		_text(wahl.text, Vector2(g.x * 0.5, g.y * 0.24), 28, Color(GOLD, minf(1.0, wahl.text_t * 3.0)), true)
	if art_t > 0.0 and b.frei.welche(b.meine_zeit(), b.frei.VORHER) < 0 and not wahl.da() and b.ueb == null and karte_t <= 0.0 and (l == null or not (l.harz(b.meine_zeit()) or l.harz_voll(b.meine_zeit()))):  # dort steht sonst der Satz vom Harz
		_absatz(tr(art), Vector2(g.x * 0.5, g.y * 0.3), 700.0, 22, Color(CREME, minf(1.0, art_t * 2.0)))
	if not b.main.mobile:
		var hilfe := tr("D F J K spielen     G schüttelt die Haare     Leertaste zündet das Harz     E hört auf")
		_text(hilfe, Vector2(g.x * 0.5, g.y - 14.0), 17, Color(CREME, 0.85), true)


func _punkte(l: RefCounted, g: Vector2, x: float) -> void:
	var da: Array = b.fk.bandbuch.stuecke(b.fk.ich())  # Runde 209: mein Schmuck unter den Sternen
	draw_style_box(b.main.guistil.brett(), Rect2(x, 14, 262, 168 if da.is_empty() else 208))
	var titel: String = tr(str(b.bahnen[b.main._my_id()].titel))
	if titel.length() > 32:
		titel = titel.left(31) + "…"
	var breit: float = b.main.font_bold.get_string_size(titel, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
	_text(titel, Vector2(x + 24, 46), mini(17, int(17.0 * 218.0 / maxf(1.0, breit))), CREME)  # lange Namen kleiner statt abgeschnitten
	_text(b.punkte_text(int(l.punkte)), Vector2(x + 24, 88), 38, GOLD)
	_text("x%d" % l.mal(), Vector2(x + 196, 88), 34 + (4 if l.mal() > 1 else 0), b.BAHN.FARBEN[[2, 1, 3, 0][l.mal() - 1]].lightened(0.35))
	_text(tr("Serie %d") % l.serie, Vector2(x + 24, 116), 19, CREME)
	var vorbei: float = maxf(1.0, l.treffer + l.daneben)
	var n: int = l.sterne_fuer(l.treffer / vorbei) if l.treffer + l.daneben > 5 else 0
	for i in 5:
		_stern(Vector2(x + 38 + i * 34, 146), 14, GOLD if i < n else Color(0.35, 0.22, 0.12))
	for i in da.size():
		draw_texture_rect(b.main.icon_tex("bb_%d" % da[i]), Rect2(x + 22 + i * minf(38.0, 218.0 / da.size()), 166, 34, 34), false)
	var t: float = b.meine_zeit()
	if b.frei.welche(t, b.frei.VORHER) >= 0:   # Runde 215: hier steht gerade alles vom freien Spiel
		return
	if l.harz_voll(t):
		var puls := 0.75 + 0.25 * sin(seit * 9.0)
		_text(tr("Das Harz-Glas ist voll! Tipp aufs Glas.") if b.main.mobile else tr("Das Harz-Glas ist voll! Drück die Leertaste."), Vector2(g.x * 0.5, g.y * 0.28), 26, Color(1.0, 0.72, 0.2, puls), true)
	elif l.harz(t):
		_text(tr("Alles zählt doppelt!"), Vector2(g.x * 0.5, g.y * 0.28), 26, GOLD, true)


## Alle, die gerade mitspielen, und was die Band zusammen hat
func _band(g: Vector2) -> void:
	if b.wer.size() < 2:
		return
	var x := g.x - 292.0
	draw_style_box(b.main.guistil.brett(), Rect2(x, 14, 278, 90 + b.wer.size() * 27))
	var y := 48.0
	var summe := 0
	for s in b.wer:
		var p := int(b.pkt.get(s, [0, 0])[0])
		summe += p
		var nm: String = b.main.SPRACHE.verdecken(b.main._pname(s))
		var breit: float = b.main.font_bold.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		_text(nm, Vector2(x + 24, y + 28), mini(18, int(18.0 * 142.0 / maxf(1.0, breit))), CREME if b.fk.bandkampf.modus != b.fk.bandkampf.GEGEN else b.fk.bandkampf.farbe(int(b.wer[s][1])))  # lange Namen kleiner statt abgeschnitten
		_text(b.punkte_text(p), Vector2(x + 172, y + 28), 18, GOLD)
		y += 27.0
	b.zauber.malen(self, x, 116.0 + b.wer.size() * 27, 278.0)
	var kampf: Node = b.fk.bandkampf
	_text(tr("Eure Band: %s") % b.punkte_text(summe) if kampf.modus != kampf.GEGEN else tr("Gegeneinander!"), Vector2(x + 24, 46), 20, GOLD)
	kampf.malen(self, x, 224.0 + b.wer.size() * 27, 278.0)


func _ueben(g: Vector2) -> void:
	_text(tr("So geht es: Die Scheibe rutscht auf dich zu."), Vector2(g.x * 0.5, g.y * 0.15), 28, CREME, true)
	if b.ueb_freund != "":
		_text(tr("%s übt noch. Übt zusammen, gleich geht es los!") % b.main.SPRACHE.verdecken(b.ueb_freund), Vector2(g.x * 0.5, g.y * 0.15 + 34.0), 22, GOLD, true)
	var s: int = b.ueb_saite()
	if s < 0:
		return
	var c: Color = b.BAHN.FARBEN[s].lightened(0.25)
	var gr := 1.0 + 0.08 * sin(seit * 8.0)
	if b.main.mobile:
		_text(tr("Jetzt! Tipp auf das bunte Feld."), Vector2(g.x * 0.5, g.y * 0.27), int(34 * gr), c, true)
		return
	_text(tr("Jetzt drücken!"), Vector2(g.x * 0.5, g.y * 0.25), 30, c, true)
	var m := Vector2(g.x * 0.5, g.y * 0.36)
	draw_style_box(b.main.guistil.taste_sb(), Rect2(m - Vector2(42, 42) * gr, Vector2(84, 84) * gr))
	_text(b.BAHN.TASTEN[s], m + Vector2(0, 20), int(56 * gr), c, true)


## Gibt zurück, wo die Karte unten aufhört
func _karte(g: Vector2) -> float:
	var auf := minf(1.0, (KARTE_S - karte_t) * 4.0) * minf(1.0, karte_t * 4.0)
	var r := Rect2(g.x * 0.5 - 230, g.y * 0.2 - 40 * (1.0 - auf), 460, (254 if karte.rek else 222) + (34 if karte.has("geld") else 0) + (24 if karte.get("warum", "") != "" else 0) + (26 if karte.has("stufe") else 0))
	draw_style_box(b.main.guistil.brett(), r)
	var mx := g.x * 0.5
	var y := r.position.y
	_text(tr(karte.titel), Vector2(mx, y + 48), 26, CREME, true)
	for i in 5:
		var da: bool = i < karte.st and KARTE_S - karte_t > 0.3 + i * 0.25
		_stern(Vector2(mx - 132 + i * 66, y + 96), 30 if da else 25, GOLD if da else Color(0.35, 0.22, 0.12))
	_text(tr("%s Punkte") % b.punkte_text(karte.p), Vector2(mx, y + 168), 34, GOLD, true)
	_text(tr("%d von 100 Scheiben getroffen, %d am Stück") % [karte.q, karte.s], Vector2(mx, y + 200), 18, CREME, true)
	if karte.has("geld"):
		_text(karte.geld, Vector2(mx, y + 234), 24, GOLD, true)
		y += 34
	if karte.get("warum", "") != "":
		_text(karte.warum, Vector2(mx, y + 230), 16, CREME, true)
		y += 24
	if karte.has("stufe"):
		_text(tr(karte.stufe), Vector2(mx, y + 230), 16, Color(0.75, 1.0, 0.6), true)
		y += 26
	if karte.rek:
		_text(tr("Das ist dein bestes Mal!"), Vector2(mx, y + 232), 20, Color(0.75, 1.0, 0.6), true)
	if karte.has("schmuck"):
		b.fk.bandbuch.auf_karte(self, r)
	return r.end.y
