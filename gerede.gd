extends "res://zielmodul.gd"
## Update 162 Leute reden über dich: wer im Camp steht, sagt ab und zu etwas, wenn du vorbeigehst, und brabbelt dabei.
## Es geht um das, was ihr wirklich getan habt (Bäume, Kapitel, Entscheidungen, Quatsch-Medaillen, geklaute Mützen). Dazwischen murmeln sie nur vor sich hin.
## Es gibt nur eine Sprechblase und eine Stimme für alle. Jeder Rechner macht das für sich, nichts geht übers Netz.

const REICH := 8.5

const PAUSE := Vector2(15.0, 28.0)  # Update 213: sie reden öfter mit dir
const MURMELN := ["Hmm hmm hmmm ...", "Grmbl. Wo ist denn mein Hammer?", "Links, rechts, links ... oder war es andersrum?", "Heute riecht es nach Harz.", "Pfff. Montag.", "La la laaa ...", "Eins, zwei, viele.", "Ich brauche eine Pause von der Pause."]

var blase: Label3D
var stimme: AudioStreamPlayer3D
var rest := 0.0
var warte := 12.0
var zuletzt := ""
var sprecher: Node3D


func bauen() -> void:
	if headless:
		return
	var halter := Node3D.new()
	add_child(halter)
	blase = fk.blase(halter, 0.0)
	blase.font_size = 30
	stimme = AudioStreamPlayer3D.new()
	stimme.unit_size = 5.0
	stimme.max_distance = 24.0
	stimme.stream = main._wav(_brabbeln(), 22050)
	add_child(stimme)


## Kleine Stimme ohne Worte: zehn Silben, jede eine Säge-Welle mit wanderndem Mund (zwei Filter-Berge)
func _brabbeln() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = 162
	var ph := 0.0
	var a := 0.0
	var b := 0.0
	var a2 := 0.0
	var b2 := 0.0
	for silbe in 10:
		var lang := rng.randi_range(1900, 3300)
		var ton := rng.randf_range(115.0, 175.0)
		var m1 := rng.randf_range(320.0, 780.0)
		var m2 := rng.randf_range(900.0, 1900.0)
		var ende := rng.randf_range(0.7, 1.3)
		for i in lang:
			var t := float(i) / lang
			ph = fposmod(ph + ton * lerpf(1.0, ende, t) / 22050.0, 1.0)
			var q := (ph * 2.0 - 1.0) * sin(t * PI)
			var f1 := TAU * m1 * lerpf(0.75, 1.15, t) / 22050.0
			a += f1 * b
			b += f1 * (q - a - 0.22 * b)
			var f2 := TAU * m2 / 22050.0
			a2 += f2 * b2
			b2 += f2 * (q - a2 - 0.3 * b2)
			out.append(clampf(b * 0.16 + b2 * 0.07, -0.9, 0.9))
		for i in rng.randi_range(200, 1500):
			out.append(0.0)
	return out


## Jemand sagt etwas: Blase über dem Kopf und Gebrabbel
func sagt(wer: Node3D, text: String, sek := 5.0, hoch := 3.05) -> void:
	if headless or wer == null or not is_instance_valid(wer):
		return
	rest = sek
	frage = -1
	sprecher = wer
	blase.text = text
	blase.global_position = wer.global_position + Vector3(0, hoch, 0)
	blase.visible = true
	stimme.global_position = blase.global_position
	stimme.pitch_scale = [0.75, 0.9, 1.1, 1.35, 1.6][absi(hash(str(wer.name))) % 5] * randf_range(0.95, 1.05)
	stimme.volume_db = -9.0 + linear_to_db(maxf(0.001, float(main.cfg.sfx) / 100.0))
	stimme.play(randf_range(0.0, 0.5))


func _process(delta: float) -> void:
	if headless or main == null or not main.in_game or blase == null:
		return
	if rest > 0.0:
		if not is_instance_valid(sprecher) or wer_ruft(sprecher):  # auch wenn der Sprecher gerade verschwunden ist
			rest = 0.0
		rest -= delta
		blase.modulate.a = clampf(rest * 2.0, 0.0, 1.0)
		if rest <= 0.0:
			blase.visible = false
			stimme.stop()
		return
	warte -= delta
	if warte > 0.0:
		return
	warte = 3.0
	var lp = main.local_player
	if lp == null or main.overlay_kind != "" or main.film.an or fk.bandheld.spiele or fk.schattentheater.spiele or main.anfang.aktiv() or main.hud2.ruhe() or not main.tutor.fertig() or main._dist_c(lp.global_position) > main.ZR[0] + 20.0:
		return
	var wer := naechster(lp.global_position)
	if wer == null:
		return
	warte = randf_range(PAUSE.x, PAUSE.y)
	if randf() < 0.45:  # Update 213: ein kleines Gespräch, du darfst antworten
		_ansprechen(wer)
		return
	var s := satz()
	sagt(wer, s, 3.0 + s.length() * 0.045)


# ---------------------------------------------------------------- Update 213: Gespräch mit [E]

## [Er spricht dich an, seine Antwort, wenn du mit [E] antwortest]
const GESPRAECH := [
	["Hallo %s! Sag schnell: Banane oder Kokosnuss?", "Beides? Das habe ich mich nie getraut."],
	["%s, sitzt meine Mütze gerade?", "Dann ist wohl der Kopf schief. Danke!"],
	["Na, %s? Schwer, so ein Rucksack?", "Ich trage nur Sorgen. Die sind leichter."],
	["%s! Kannst du mir das Jodeln beibringen?", "Jodeliiii! Oh. Das war ein Elch."],
	["Hast du heute schon gelacht, %s?", "Hahaha! Jetzt habe ich angefangen."],
	["Psst, %s. Glaubst du, die Bäume hören uns?", "Dann sagen wir lieber etwas Nettes. Schöne Rinde!"],
	["%s, was würdest du mit hundert Hüten machen?", "Alle übereinander? Genau mein Plan!"],
	["Riechst du das auch, %s?", "Gut, dass du ehrlich bist. Ich gehe baden."],
	["%s, wie nennt man einen Baum, der schläft?", "Schlafholz! Hihi. Den erzähle ich weiter."],
	["Ich habe heute Nacht von dir geträumt, %s.", "Du warst eine Ente. Aber eine sehr fleißige."],
	["%s! Links oder rechts herum ums Feuer?", "Mutig! Ich gehe seit Jahren nur geradeaus."],
	["Darf ich dich etwas fragen, %s?", "Danke, das war schon die Frage."],
]
var frage := -1
var frage_zuletzt := -1


func _ansprechen(wer: Node3D) -> void:
	frage = randi() % GESPRAECH.size()
	if frage == frage_zuletzt:
		frage = (frage + 1) % GESPRAECH.size()
	frage_zuletzt = frage
	var i := frage
	sagt(wer, tr(GESPRAECH[i][0]) % fk.ich(), 8.0)
	frage = i  # sagt() räumt eine alte Frage weg


func target(_pos: Vector3) -> Array:
	if frage < 0 or rest <= 0.0 or not is_instance_valid(sprecher) or not fk.schaut(sprecher.global_position + Vector3(0, 1.4, 0), 5.0, 0.86):
		return []
	return ["antwort"]


func prompt(_t: Array) -> String:
	return "[E] Antworten"


func use(_t: Array) -> void:
	if frage < 0:
		return
	var i := frage
	sagt(sprecher, tr(GESPRAECH[i][1]), 5.0)
	fk.campstreit.huepfen(sprecher)


## Sagt er gerade selbst etwas (Begrüßung im Museum, am Stand)? Dann macht unsere Blase Platz.
func wer_ruft(wer: Node3D) -> bool:
	for m in fk.module:
		for feld in ["kurator", "rosi", "figur", "wirt", "gast", "hannes"]:
			var f = m.get(feld)
			if f is Dictionary and f.has("n") and is_same(f.n, wer):
				return _redet(f)
	return false


## f = Figur eines Moduls: manche zählen "ruf" herunter, die anderen zeigen nur ihre Blase
func _redet(f: Dictionary) -> bool:
	return float(f.get("ruf", 0.0)) > 0.0 or (f.has("blase") and (f.blase as Label3D).visible)


## Wer steht gerade in der Nähe? Nur Leute, die einen Körper im Camp haben und selbst gerade nichts sagen.
func naechster(p: Vector3) -> Node3D:
	var best: Node3D = null
	var bd := REICH
	for f in _figuren():
		if _redet(f) and (f.n as Node3D).global_position.distance_to(p) <= 14.0:
			return null  # er redet schon selbst, zwei Sprechblasen übereinander kann keiner lesen
	for n in leute():
		if n is Node3D and n.is_visible_in_tree():
			var d: float = n.global_position.distance_to(p)
			if d < bd:
				bd = d
				best = n
	return best


## Figuren der Module, die an ihrem Ort stehen
func _figuren() -> Array:
	var out := []
	for m in fk.module:
		for feld in ["kurator", "rosi", "figur", "wirt", "gast", "hannes"]:
			var f = m.get(feld)
			if f is Dictionary and f.has("n") and is_instance_valid(f.n):
				out.append(f)
	return out


## Alle Leute, die gerade einen Körper im Camp haben und nicht reden (auch campstreit.feiern)
func leute() -> Array:
	var leute: Array = _figuren().filter(func(f): return not _redet(f)).map(func(f): return f.n)
	if main.kunden:
		for e in main.kunden.figs.values():
			if is_instance_valid(e.n):
				leute.append(e.n)
	for n in get_tree().get_nodes_in_group("camp_leute"):  # andere Module melden ihre Figuren einfach in dieser Gruppe an
		leute.append(n)
	return leute


## Ein Satz über euch (nur was stimmt), jeder dritte ist Gemurmel
func satz() -> String:
	var l: Array = fk.sondertag.saetze().map(func(t): return tr(t))  # Update 213: Mondtag und Rückwärtstag
	if l.is_empty():
		l = saetze()
	if l.is_empty() or fk.sondertag.an == "" and randf() < 0.3:
		l = MURMELN.map(func(t): return tr(t))
	l.erase(zuletzt)
	zuletzt = l.pick_random()
	return zuletzt


func saetze() -> Array:
	var out := []
	var best := ""
	var viel := 0
	var hut := 0
	for n in main.stats:
		if str(n).begins_with("_"):
			continue
		var b := int(main.stats[n].get("baeume", 0))
		hut += int(main.stats[n].get("hutklau", 0))
		if b > viel:
			viel = b
			best = str(n)
	if viel >= 25:
		out.append(tr("Psst, das ist %s! %d Bäume, sagt man." % [best, viel]))
		out.append(tr("%s hackt sogar im Schlaf. Habe ich gehört.") % best)
	if hut > 0:
		out.append(tr("Schon %d Mützen weg. Diese Affen!" % hut))
	var k: Node = fk.kapitel
	if k.fertig() > 0:
		out.append(tr("%s? Das haben die da geschafft!") % tr(k.NAMEN[mini(k.fertig(), 5) - 1]))
	for w in k.WAHL.size():
		if k.gewaehlt(w) >= 0:
			out.append(tr("%s im Camp. Das war die richtige Wahl!") % tr(k.WAHL[w][k.gewaehlt(w) + 1][0]))
	var m: Array = main.prog.get("lustig", [])
	if not m.is_empty():
		for e in fk.lustig.LISTE:
			if e[0] == str(m[-1]):
				out.append(tr("Hast du das gehört? \"%s\"! Ich lach mich schief.") % tr(e[1]))
	if main.unlocked_zone >= 3:
		out.append(tr("Die waren schon in Zone %d. Ich traue mich nicht mal bis zur Hecke." % main.unlocked_zone))
	out.append_array(main.draussen.megawelt.saetze())
	out.append_array(preload("res://runde_gedaechtnis.gd").saetze(main).map(func(t): return tr(t)))
	if main.is_night():
		out.append(tr("So spät noch wach? Hut ab."))
	return out


func selbsttest() -> Array:
	var f := []
	var alt: Dictionary = main.stats
	main.stats = {"Testhilde": {"baeume": 812, "hutklau": 3}}
	var l := saetze()
	if l.size() < 3 or not l.any(func(t): return "812" in t) or l.any(func(t): return "%" in t):
		f.append("gerede %s" % [l])
	main.stats = alt
	if GESPRAECH.any(func(g): return g[0].count("%s") != 1 or g[1] == ""):
		f.append("gerede gespräch")
	if _brabbeln().size() < 20000:
		f.append("gerede stumm")
	return f


func posen() -> void:
	main.shot_posen.append(["gerede", func():
		main.open_overlay("")
		var n: Node3D = main.funktionen.museum.kurator.n
		var v: Vector3 = n.global_basis.z.normalized()
		main._pose(main._flat(n.global_position) + v * -3.0 + Vector3(0, 0.1, 0), n.global_position + Vector3(0, 1.6, 0), 0.05)
		sagt(n, tr("Schon %d Mützen weg. Diese Affen!" % 3), 30.0)])
