extends "res://zielmodul.gd"
## Update 223: das Tagebuch, das man lesen will. Jeder Tag bekommt eine Seite: drei freche Sätze und Kritzeleien über das, was man wirklich gemacht hat.
## Der Host schreibt nur Zahlen mit (Unterschied von main.stats seit dem Morgen), die Sätze entstehen erst beim Lesen, also auch in der eigenen Sprache.
## Auf: Lesepult am Platz (orte6.gd) und Lesezeichen "Tagebuch" in Opas Notizbuch. Man darf auch in den Büchern der anderen schnüffeln.
## Daten: main.prog.tagebuch223 {Name: [{t: Tag, r: hat es geregnet, d: {Zahl: Menge}}]}, die neuesten zuletzt, höchstens MAX

const MAX := 24
const EINBAND := Color(0.2, 0.34, 0.42)
const TINTE := Color(0.17, 0.2, 0.42)
const ROT := Color(0.72, 0.2, 0.14)
## [Zahl aus main.stats, ab wann, Kritzelei, Sätze]. Oben steht, was am seltensten passiert: das kommt zuerst ins Buch
const SACHEN := [
	["teich", 1, "teich", ["Heute jemanden in den Teich geschubst. Er war ja schon fast drin.", "Im Teich schwimmt jetzt ein Freund. Ich war das nicht. Doch."]],
	["hutklau", 1, "hut", ["Ich habe einen Hut geklaut. Er stand mir besser.", "Fremder Hut, warmer Kopf. Guter Tag."]],
	["huete", 1, "hut", ["Ich habe einen Hut geklaut. Er stand mir besser."]],
	["spezial", 1, "krone", ["Ein ganz besonderer Baum! Jetzt ist er ein ganz besonderer Stumpf.", "Seltener Baum gefunden. Jetzt ist er noch seltener."]],
	["otterrutsche", 1, "teich", ["Mit den Ottern gerutscht. Meine Hose ist immer noch nass."]],
	["rettungen", 1, "herz", ["Einen Freund gerettet. Er schuldet mir jetzt Kuchen.", "Heute war ich ein Held. Keiner hat ein Foto gemacht."]],
	["friseur", 1, "bart", ["Der Bart ist frisch gemacht. Die Späne finden ihn trotzdem."]],
	["huckepack", 1, "stiefel", ["Ich wurde getragen. So sollte jeder Tag sein."]],
	["getragen", 1, "stiefel", ["Einen Freund getragen. Der isst zu viel."]],
	["getroffen", 1, "melone", ["Obst im Gesicht. Schmeckt auch so.", "Ich habe %d-mal Obst abbekommen. Abendessen fällt aus."]],
	["wuerfe", 1, "melone", ["Ich habe mit Obst geworfen. Gesund für alle.", "%d-mal Obst geworfen. Vitamine für meine Freunde!"]],
	["streiche", 1, "hut", ["Ein kleiner Streich. Niemand ahnt etwas. Außer allen."]],
	["geschenke", 1, "herz", ["Etwas verschenkt. Mein Rucksack ist leichter, mein Herz auch."]],
	["wuensche", 1, "herz", ["Einem Helfer einen Wunsch erfüllt. Jetzt wollen es alle."]],
	["schnitzer", 1, "axt", ["Mein Axtstiel ist jetzt Kunst."]],
	["gruppenfoto", 1, "foto", ["Foto gemacht. Alle haben geblinzelt."]],
	["tanz", 1, "note", ["Ich habe getanzt. Die Bäume haben weggeschaut.", "Getanzt, bis der Boden gewackelt hat. Vielleicht war es auch ein Baum."]],
	["handschlag", 1, "hand", ["Hand drauf! Meine Hand tut immer noch weh."]],
	["schubser", 1, "stiefel", ["Ich habe geschubst. Es war ein Versehen. Alle %d Male."]],
	["zweisaege", 1, "saege", ["Zu zweit gesägt. Er hat gezogen, ich habe zugeschaut."]],
	["beutel", 1, "krone", ["Einen Beutel vom hohen Pfahl geholt. Unten war es schöner."]],
	["staub", 1, "bart", ["Sägemehl abgeschüttelt. Der halbe Baum war in meinem Hemd."]],
	["wippe", 5, "stiefel", ["Gewippt, bis mir schlecht war. Morgen wieder."]],
	["zettel", 1, "foto", ["Einen Zettel erledigt. Jetzt hängt da ein neuer. Gemein."]],
	["pfiffe", 3, "note", ["Ich habe gepfiffen. Die Vögel sind beleidigt."]],
	["boss", 5, "boss", ["Ein Riesenbaum hat mich böse angeschaut. Ich habe böse zurückgehackt.", "%d-mal auf einen Boss gehauen. Er hat angefangen!"]],
	["baeume", 120, "baum", ["%d Bäume gefällt. Der Wald redet nicht mehr mit mir.", "%d Bäume! Meine Arme sind jetzt Nudeln."]],
	["baeume", 15, "baum", ["%d Bäume gefällt. Keiner hat sich beschwert.", "%d Bäume sind umgefallen. Ich stand zufällig daneben.", "Heute %d Bäume gefällt. Einer hat mich schief angeschaut."]],
	["baeume", 1, "baum", ["Bäume heute: nur %d. Der Rest hatte Glück.", "%d Bäume gefällt. Langsam, aber mit Gefühl."]],
	["holz", 60, "holz", ["%d Stämme verkauft. Wer braucht so viel Holz? Egal!", "%d Stämme verkauft. Mein Rücken hätte gern auch Geld."]],
	["holz", 1, "holz", ["%d Stämme verkauft. Klein, aber fein.", "%d Stämme weniger im Rucksack. Ich kann wieder gerade stehen."]],
	["laufen", 4000, "stiefel", ["%d Meter gelaufen. Meine Socken riechen wie ein Sumpf.", "%d Meter gelaufen. Die Stiefel wollen kündigen."]],
	["laufen", 200, "stiefel", ["%d Meter gelaufen. Davon die Hälfte im Kreis.", "%d Meter spaziert. Der Kompass hat gelacht."]]]
const NICHTS := ["Heute nichts gemacht. War anstrengend.", "Ich habe einen Baum angeschaut. Er hat gewonnen.", "Nur herumgestanden. Das aber sehr gut."]
const WETTER := [["Die Sonne schien mir auf den Bart.", "Schönes Wetter. Verdächtig schön."], ["Es hat geregnet. Mein Bart tropft auf die Seite.", "Regen den ganzen Tag. Sogar die Frösche hatten Schirme."]]
const MORGEN := "Der Tag ist noch jung. Morgen früh steht hier mehr."

var grund := {}                # Host: Name -> Zahlen, von denen aus heute gezählt wird
var tag := -1
var takt := 4.0
var wem := ""                  # wessen Buch gerade offen ist


func _process(delta: float) -> void:
	if main != null and not main.in_game:  # andere Welt, andere Zahlen
		tag = -1
		grund.clear()
	if main == null or not main.in_game or main.prog.is_empty() or main.draussen == null or not host():
		return
	takt -= delta
	if takt > 0.0:
		return
	takt = 4.0
	schreiben(main.draussen.klima.tage())


## Host: die Zahlen von heute auf die Seite von heute. Ein neuer Tag fängt bei null an
func schreiben(heute: int) -> void:
	var alle := daten("tagebuch223")
	if heute != tag:
		grund.clear()
	for name_ in main.stats:
		var z: Dictionary = main.stats[name_]
		var seiten: Array = alle.get_or_add(name_, [])
		var heute_da: bool = not seiten.is_empty() and int(seiten[-1].get("t", -1)) == heute
		if not grund.has(name_):
			grund[name_] = {}
			for s in SACHEN:  # mitten am Tag geladen: was heute schon auf der Seite steht, zählt weiter
				grund[name_][s[0]] = float(z.get(s[0], 0)) - (float(seiten[-1].d.get(s[0], 0)) if heute_da and tag < 0 else 0.0)
		if not heute_da:
			seiten.append({"t": heute, "r": 0, "d": {}})
			while seiten.size() > MAX:
				seiten.pop_front()
		var e: Dictionary = seiten[-1]
		if main.draussen.klima.regnet():
			e.r = 1
		for s in SACHEN:
			var n := int(float(z.get(s[0], 0)) - float(grund[name_].get(s[0], 0)))
			if n > 0:
				e.d[s[0]] = n
	tag = heute


## Die Sätze eines Tages: [[Text, Zahl, Kritzelei], ...], immer dieselben für denselben Tag
static func saetze(e: Dictionary, name_: String) -> Array:
	var aus := []
	var schon := {}
	var h := absi(hash("%s%d" % [name_, int(e.get("t", 0))]))
	for s in SACHEN:
		var n := int(e.get("d", {}).get(s[0], 0))
		if n < s[1] or schon.has(s[0]) or schon.has(s[2]):
			continue
		schon[s[0]] = true
		schon[s[2]] = true
		aus.append([s[3][h % s[3].size()], n, s[2]])
	if aus.size() > 3:  # das Seltenste zuerst, aber die Bäume gehören dazu
		var baum := aus.filter(func(a): return a[2] == "baum")
		aus = aus.slice(0, 3)
		if not baum.is_empty() and not baum[0] in aus:
			aus[2] = baum[0]
	if aus.is_empty():
		aus.append([NICHTS[h % NICHTS.size()], 0, "schlaf"])
	if aus.size() < 3:
		var r := clampi(int(e.get("r", 0)), 0, 1)
		aus.append([WETTER[r][h % 2], 0, ["sonne", "regen"][r]])
	return aus


# ---------------------------------------------------------------- Lesen

func auf(name_ := "") -> void:
	var ich: String = main._pname(main._my_id())
	if host():
		schreiben(main.draussen.klima.tage())
	wem = name_ if name_ != "" else ich
	var b: Node = fk.natur.buch
	main.open_overlay("")
	if b.aktiv:
		b.zu()
	var marken := []
	var andere: Array = main.prog.get("tagebuch223", {}).keys().filter(func(n): return n != wem)
	if ich in andere:  # das eigene Buch steht vorn
		andere.erase(ich)
		andere.push_front(ich)
	for n in andere.slice(0, 3):
		marken.append([n if n != ich else tr("Mein Tagebuch"), auf.bind(n)])
	marken.append(["Erfolge", func(): main.open_overlay("tagebuch")])
	b.zeigen(EINBAND, maxi(2, _seiten().size()), _seite, marken, 0)


func _seiten() -> Array:
	return main.prog.get("tagebuch223", {}).get(wem, [])


## Seite 0 ist heute, dahinter geht es zurück
func _seite(seite: Control, i: int) -> void:
	var b: Node = fk.natur.buch
	var alle := _seiten()
	if i >= alle.size():
		if i == 0:
			b.text(seite, MORGEN, Rect2(60, 300, 480, 160), 32, TINTE)
		return
	var e: Dictionary = alle[alle.size() - 1 - i]
	var heute: bool = int(e.get("t", -1)) == main.draussen.klima.tage()
	b.text(seite, tr("Heute") if heute else tr("Tag %d") % (int(e.get("t", 0)) + 1), Rect2(50, 34, 380, 50), 40, ROT, true, false)
	if i == 0:
		b.text(seite, wem, Rect2(50, 82, 380, 30), 22, Color(0.45, 0.35, 0.25), false, false)
	_malen(seite, ["sonne", "regen"][clampi(int(e.get("r", 0)), 0, 1)], Rect2(470, 24, 90, 90), 3)
	var l := saetze(e, wem)
	var y := 128.0
	for k in l.size():
		var links: bool = (k + i) % 2 == 0
		_malen(seite, l[k][2], Rect2(44 if links else 386, y + 8, 170, 170), k + int(e.get("t", 0)) * 7)
		var t: String = tr(l[k][0])
		b.text(seite, t % int(l[k][1]) if t.contains("%d") else t, Rect2(232 if links else 44, y, 326, 186), 30, TINTE, false, false).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		y += 200.0


# ---------------------------------------------------------------- Kritzeleien: mit dem Stift, ein bisschen zittrig. Alles in einem Feld 100 x 100

func _malen(seite: Control, was: String, r: Rect2, saat: int) -> void:
	var c := Control.new()
	c.position = r.position
	c.size = r.size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(_kritzel.bind(c, was, r.size.x / 100.0, saat))
	seite.add_child(c)


func _kritzel(c: Control, was: String, g: float, saat: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = saat + hash(was)
	c.draw_set_transform(Vector2.ZERO, rng.randf_range(-0.06, 0.06), Vector2(g, g))
	var st := func(p: Array, zu := false, f := TINTE, d := 2.2) -> void:  # ein Strich, zweimal nachgezogen
		for mal in 2:
			var q := PackedVector2Array()
			for i in p.size() + (1 if zu else 0):
				var a: Vector2 = p[i % p.size()]
				q.append(a + Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)))
			c.draw_polyline(q, Color(f, 0.85 - 0.35 * mal), d, true)
	var v := func(l: Array) -> Array:
		var aus := []
		for i in range(0, l.size(), 2):
			aus.append(Vector2(l[i], l[i + 1]))
		return aus
	var kreis := func(x: float, y: float, r: float, f := TINTE, platt := 1.0) -> void:
		var p := []
		for i in 14:
			p.append(Vector2(x + cos(TAU * i / 14.0) * r, y + sin(TAU * i / 14.0) * r * platt))
		st.call(p, true, f)
	var voll := func(l: Array, f: Color) -> void:
		c.draw_colored_polygon(PackedVector2Array(v.call(l)), Color(f, 0.45))
	var gesicht := func(x: float, y: float, froh: float) -> void:
		for s in [-1.0, 1.0]:
			c.draw_circle(Vector2(x + 6 * s, y), 1.8, TINTE)
		st.call(v.call([x - 6, y + 8, x, y + 8 + 4 * froh, x + 6, y + 8]))
	match was:
		"baum":  # er fällt und schaut erschrocken
			voll.call([30, 70, 62, 28, 72, 36, 42, 78], Color(0.6, 0.4, 0.2))
			st.call(v.call([30, 70, 62, 28, 72, 36, 42, 78]), true)
			kreis.call(76, 22, 20, Color(0.2, 0.5, 0.2))
			gesicht.call(76, 18, -1.0)
			st.call(v.call([18, 92, 20, 80, 40, 82, 44, 92]), true)
			st.call(v.call([36, 20, 44, 28]))
			st.call(v.call([28, 32, 38, 38]))
			st.call(v.call([8, 93, 92, 93]))
		"boss":
			voll.call([32, 92, 28, 36, 72, 36, 68, 92], Color(0.55, 0.35, 0.2))
			st.call(v.call([32, 92, 28, 36, 20, 18, 34, 28, 42, 8, 50, 26, 60, 6, 66, 28, 80, 18, 72, 36, 68, 92]), false)
			for s in [-1.0, 1.0]:
				st.call(v.call([50 + 18 * s, 42, 50 + 6 * s, 50]), false, ROT, 3.0)
				c.draw_circle(Vector2(50 + 11 * s, 54), 3.0, ROT)
			st.call(v.call([36, 72, 42, 66, 46, 73, 50, 66, 54, 73, 58, 66, 64, 72]))
			st.call(v.call([8, 93, 92, 93]))
		"holz":
			for p in [[28, 76], [56, 76], [42, 52]]:
				c.draw_circle(Vector2(p[0], p[1]), 13, Color(0.85, 0.65, 0.35, 0.5))
				kreis.call(p[0], p[1], 14.0)
				kreis.call(p[0], p[1], 7.0)
			kreis.call(80, 30, 11.0, Color(0.75, 0.55, 0.1))
			st.call(v.call([80, 24, 80, 36]), false, Color(0.75, 0.55, 0.1))
			st.call(v.call([8, 92, 92, 92]))
		"stiefel":
			voll.call([30, 20, 54, 20, 55, 58, 82, 66, 84, 82, 30, 82], Color(0.55, 0.35, 0.2))
			st.call(v.call([30, 20, 54, 20, 55, 58, 82, 66, 84, 82, 30, 82]), true)
			st.call(v.call([28, 30, 56, 30]))
			for x in [66.0, 76.0, 86.0]:
				st.call(v.call([x, 50, x + 3, 42, x - 2, 34, x + 2, 26]), false, Color(0.35, 0.55, 0.25))
		"herz":
			voll.call([50, 84, 18, 50, 20, 28, 36, 20, 50, 34, 64, 20, 80, 28, 82, 50], ROT)
			st.call(v.call([50, 84, 18, 50, 20, 28, 36, 20, 50, 34, 64, 20, 80, 28, 82, 50]), true, ROT)
			gesicht.call(50, 46, 1.0)
		"hut":
			voll.call([30, 58, 34, 26, 66, 26, 70, 58], Color(0.4, 0.3, 0.2))
			st.call(v.call([30, 58, 34, 26, 50, 30, 66, 26, 70, 58]))
			st.call(v.call([10, 60, 30, 58, 70, 58, 90, 60, 70, 68, 30, 68]), true)
			st.call(v.call([31, 50, 69, 50]), false, ROT, 4.0)
			st.call(v.call([24, 84, 34, 78]))
			st.call(v.call([50, 88, 50, 78]))
			st.call(v.call([76, 84, 66, 78]))
		"teich":
			for y in [70.0, 82.0]:
				st.call(v.call([8, y, 20, y - 5, 32, y, 44, y - 5, 56, y, 68, y - 5, 80, y, 92, y - 5]), false, Color(0.15, 0.45, 0.7))
			st.call(v.call([40, 66, 36, 40, 32, 30]))
			st.call(v.call([56, 66, 60, 40, 66, 32]))
			st.call(v.call([26, 28, 32, 30, 38, 26]), false, TINTE, 4.0)
			st.call(v.call([60, 28, 66, 32, 72, 29]), false, TINTE, 4.0)
			for p in [[16, 44], [48, 20], [82, 46]]:
				st.call(v.call([p[0], p[1], p[0] + 3, p[1] + 8, p[0] - 3, p[1] + 8]), true, Color(0.15, 0.45, 0.7))
		"melone":
			voll.call([12, 36, 88, 36, 76, 66, 50, 80, 24, 66], ROT)
			st.call(v.call([12, 36, 88, 36, 76, 66, 50, 80, 24, 66]), true, Color(0.2, 0.5, 0.2), 3.0)
			for p in [[34, 48], [50, 46], [66, 48], [42, 60], [58, 60]]:
				c.draw_circle(Vector2(p[0], p[1]), 2.0, TINTE)
			st.call(v.call([78, 20, 90, 10]))
			st.call(v.call([86, 26, 97, 22]))
		"note":
			kreis.call(28, 74, 9.0, TINTE, 0.75)
			kreis.call(68, 66, 9.0, TINTE, 0.75)
			st.call(v.call([37, 72, 37, 26, 77, 18, 77, 64]), false, TINTE, 3.0)
			st.call(v.call([10, 40, 16, 34, 20, 42]), false, ROT)
			st.call(v.call([86, 84, 90, 76, 95, 84]), false, ROT)
		"krone":
			voll.call([18, 74, 14, 32, 34, 52, 50, 22, 66, 52, 86, 32, 82, 74], Color(0.95, 0.75, 0.15))
			st.call(v.call([18, 74, 14, 32, 34, 52, 50, 22, 66, 52, 86, 32, 82, 74]), true, Color(0.7, 0.48, 0.05), 3.0)
			for p in [[14, 26], [50, 15], [86, 26]]:
				kreis.call(p[0], p[1], 4.0, ROT)
		"bart":
			kreis.call(50, 36, 22.0)
			gesicht.call(50, 30, 1.0)
			voll.call([28, 42, 34, 74, 42, 66, 50, 90, 58, 66, 66, 74, 72, 42], Color(0.55, 0.33, 0.15))
			st.call(v.call([28, 42, 34, 74, 42, 66, 50, 90, 58, 66, 66, 74, 72, 42]), false, Color(0.45, 0.26, 0.1))
			for p in [[20, 78], [80, 72], [74, 90], [30, 92]]:
				st.call(v.call([p[0], p[1], p[0] + 6, p[1] + 3]), false, Color(0.75, 0.55, 0.2), 3.0)
		"foto":
			st.call(v.call([16, 22, 84, 18, 88, 78, 20, 82]), true)
			st.call(v.call([24, 30, 76, 26, 79, 62, 27, 66]), true)
			for x in [40.0, 62.0]:
				kreis.call(x, 46, 8.0)
				st.call(v.call([x - 4, 45, x - 1, 46]))
				st.call(v.call([x + 1, 46, x + 4, 45]))
		"hand":
			voll.call([30, 88, 26, 50, 66, 50, 64, 88], Color(0.95, 0.75, 0.6))
			st.call(v.call([30, 88, 26, 50, 24, 20, 33, 20, 35, 46, 37, 12, 46, 12, 46, 46, 49, 16, 57, 17, 56, 48, 60, 26, 68, 28, 66, 56, 82, 46, 86, 54, 64, 74, 64, 88]))
			st.call(v.call([8, 30, 16, 36]), false, ROT)
			st.call(v.call([76, 14, 82, 6]), false, ROT)
		"axt", "saege":
			st.call(v.call([24, 88, 66, 22]), false, Color(0.5, 0.3, 0.12), 5.0)
			voll.call([56, 20, 78, 6, 92, 34, 70, 42], Color(0.6, 0.65, 0.7))
			st.call(v.call([56, 20, 78, 6, 92, 34, 70, 42]), true)
			if was == "saege":
				st.call(v.call([8, 60, 14, 66, 20, 60, 26, 66, 32, 60, 38, 66, 44, 60, 50, 66]))
			else:
				st.call(v.call([40, 60, 46, 64, 40, 70]), false, ROT)
		"schlaf":
			st.call(v.call([12, 70, 30, 80, 60, 80, 88, 66]), false, Color(0.5, 0.3, 0.12), 3.0)
			kreis.call(26, 60, 10.0)
			st.call(v.call([36, 66, 60, 68, 82, 64]))
			for p in [[46, 46, 8.0], [60, 32, 11.0], [76, 14, 14.0]]:
				st.call(v.call([p[0], p[1], p[0] + p[2], p[1], p[0], p[1] + p[2], p[0] + p[2], p[1] + p[2]]))
		"sonne":
			c.draw_circle(Vector2(50, 50), 21, Color(0.98, 0.8, 0.2, 0.55))
			kreis.call(50, 50, 22.0, Color(0.85, 0.55, 0.05))
			gesicht.call(50, 46, 1.0)
			for i in 9:
				var a := TAU * i / 9.0
				st.call([Vector2(50, 50) + Vector2(cos(a), sin(a)) * 29.0, Vector2(50, 50) + Vector2(cos(a), sin(a)) * 43.0], false, Color(0.85, 0.55, 0.05))
		"regen":
			voll.call([18, 48, 24, 30, 42, 20, 60, 24, 80, 32, 84, 48], Color(0.5, 0.6, 0.72))
			st.call(v.call([18, 48, 14, 38, 24, 30, 32, 20, 46, 18, 56, 24, 70, 20, 82, 32, 84, 48]), true)
			gesicht.call(50, 34, -1.0)
			for x in [24.0, 40.0, 56.0, 72.0]:
				st.call(v.call([x, 58, x - 4, 70]), false, Color(0.15, 0.45, 0.7))
				st.call(v.call([x + 6, 74, x + 2, 86]), false, Color(0.15, 0.45, 0.7))


func selbsttest() -> Array:
	var f := []
	var da := {}
	for s in SACHEN:
		for t in s[3]:
			if t.count("%") > 1:
				f.append("tageblatt: zwei Zahlen in \"%s\"" % t)
		da[s[0]] = true
	if saetze({"t": 3, "d": {}}, "Ada").size() != 2 or saetze({"t": 3, "r": 1, "d": {"baeume": 30, "holz": 20, "laufen": 900, "teich": 1, "tanz": 2}}, "Ada").size() != 3:
		f.append("tageblatt: falsche Zahl Sätze")
	if not saetze({"t": 3, "d": {"baeume": 30, "holz": 20, "tanz": 1, "teich": 1, "geschenke": 2}}, "Ada").any(func(a): return a[2] == "baum"):
		f.append("tageblatt: Bäume fehlen")
	# ein Tag mit 7 Bäumen, nachts weitergeblättert, mitten am Tag neu geladen
	var alt := [main.stats.duplicate(true), daten("tagebuch223").duplicate(true), grund.duplicate(true), tag]
	main.prog["tagebuch223"] = {}
	main.stats = {"Ada": {"baeume": 100, "holz": 5}}
	grund = {}
	tag = 1
	schreiben(1)
	main.stats.Ada.baeume = 107
	schreiben(1)
	grund = {}
	tag = -1
	main.stats.Ada.baeume = 108
	schreiben(1)
	main.stats.Ada.baeume = 110
	schreiben(1)
	schreiben(2)
	var b: Array = main.prog.tagebuch223.Ada
	if b.size() != 2 or int(b[0].d.get("baeume", 0)) != 9 or not b[1].d.is_empty():
		f.append("tageblatt: falsch gezählt %s" % [b])
	main.stats = alt[0]
	main.prog["tagebuch223"] = alt[1]
	grund = alt[2]
	tag = alt[3]
	return f


func posen() -> void:
	main.shot_posen.append(["tagebuch_1", func():
		var ich: String = main._pname(1)
		var t: int = main.draussen.klima.tage()
		main.prog["tagebuch223"] = {ich: [{"t": t - 3, "r": 0, "d": {"rettungen": 1, "melone": 2, "getroffen": 3, "baeume": 9}}, {"t": t - 2, "r": 1, "d": {}},
			{"t": t - 1, "r": 1, "d": {"boss": 31, "holz": 84, "laufen": 5210}}, {"t": t, "r": 0, "d": {"teich": 1, "tanz": 2, "baeume": 143}}], "Lena": [{"t": t, "r": 0, "d": {"hutklau": 1}}]}
		grund = {}
		tag = -1
		auf()
		await get_tree().create_timer(0.6).timeout])
	main.shot_posen.append(["tagebuch_2", func():
		auf()
		await get_tree().create_timer(0.5).timeout
		fk.natur.buch.blaettern(1)
		await get_tree().create_timer(0.8).timeout])
	main.shot_posen.append(["tagebuch_3", func():
		main.prog.tagebuch223[main._pname(1)] = [{"t": 1, "r": 0, "d": {"spezial": 1, "getroffen": 2, "friseur": 1}}, {"t": 2, "r": 0, "d": {"hutklau": 1, "handschlag": 1, "gruppenfoto": 1}}]
		auf()
		await get_tree().create_timer(0.8).timeout])
	main.shot_posen.append(["tagebuch_zu", func(): main.open_overlay("")])
