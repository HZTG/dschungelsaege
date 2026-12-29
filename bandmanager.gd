extends "res://spassort.gd"
## Runde 219: der schmierige Manager. Nach ein paar Liedern steht vor der Bühne ein Wiesel im Anzug. Es verspricht euch die Welt, und im Vertrag
## steht immer etwas Merkwürdiges, das dann drei Lieder lang wirklich gilt: Kohlköpfe im Publikum, Mondschwerkraft, nur noch Hühner ...
## Spielt ihr alle drei Lieder halbwegs ordentlich, zahlt er. Fast nichts, aber mit großer Geste. Jeder Vertrag kommt erst wieder, wenn alle dran waren.
## Der Host entscheidet. Gemerkt: main.prog.bandvertrag {i: Vertrag ab 0, n: erfüllte, rest: so viele Lieder noch, alt: schon gehabte}

const BK := preload("res://baukasten.gd")
const AB_LIEDER := 3
const LIEDER := 3
const GUT := 0.5
const LOHN := 9.0               # x Holzwert für einen erfüllten Vertrag
const ORT := Vector3(1.6, 0, -2.6)
const PLATZ := AABB(Vector3(-0.9, 0, -0.7), Vector3(1.8, 2.1, 1.4))
enum {KOHL, SOCKEN, MOND, SINGT, HUEHNER, KLEIN, RAD, FALSCH}
## [Versprechen, was klein im Vertrag steht]
const VERTRAG := [
	["Ihr werdet Weltstars! Euer Gesicht auf jeder Keksdose!", "Paragraf 7: Alle Zuhörer tragen einen Kohlkopf."],
	["Goldene Socken für alle! Echtes Gold!", "Paragraf 12: Die Socken werden vom Publikum geworfen. Dauernd."],
	["Ein Konzert auf dem Mond! Mit Meerblick!", "Paragraf 3: Der Mond kommt zu euch. Das Publikum fällt sehr langsam herunter."],
	["Doppelter Ruhm! Dreifacher Glanz!", "Paragraf 1: Der Manager singt mit. Man kann ihn nicht abstellen."],
	["Eine Million Fans! Alle jubeln!", "Paragraf 9: Alle Fans sind Hühner."],
	["Eine Welttournee! Alle Fans reisen mit!", "Paragraf 4: Damit sie in den Koffer passen, werden die Fans halb so groß."],
	["Eine eigene Limousine mit Fahrer!", "Paragraf 15: Die Limousine ist ein rotes Fahrrad. Es fährt oben über das Publikum."],
	["Fernsehen! Radio! Und im Kino!", "Paragraf 2: Das Publikum schaut in die andere Richtung. Dort ist die Kamera."]]
const SPRUECHE := ["Pssst! Ihr da! Ihr seht berühmt aus!", "Ich habe schon Fische groß rausgebracht. Kleine Fische!", "Vertrauen Sie mir. Ich trage eine Sonnenbrille.", "Bitte das Kleingedruckte nicht lesen!",
	"Meine Karte. Ach, das ist ein Käse.", "Zeit ist Geld. Und Geld habe ich gerade keine Zeit."]

var acc := 0.0
var spruch := 8.0
var blase: Label3D
var kopf: Node3D
var arm: Node3D
var sing_t := 3.0
var gezaehlt := -1
var auf_buehne: MeshInstance3D


func daten() -> Dictionary:
	return {"i": 0, "n": 0, "rest": 0, "alt": []}.merged(main.prog.get("bandvertrag", {}), true).duplicate(true)


func offen() -> bool:
	return alle or int(main.prog.get("bandlieder", 0)) >= AB_LIEDER


## Was gerade gilt, -1 = kein Vertrag (bandpogo.gd fragt danach)
func gilt() -> int:
	var d: Dictionary = main.prog.get("bandvertrag", {})
	return clampi(int(d.get("i", 0)), 0, VERTRAG.size() - 1) if int(d.get("rest", 0)) > 0 else -1


## Diesen Vertrag bietet er gerade an: der erste, den ihr noch nicht hattet
func angebot() -> int:
	var alt: Array = daten().alt.map(func(x): return int(x))
	for k in VERTRAG.size():
		var i := (k * 5 + 2) % VERTRAG.size()
		if not i in alt:
			return i
	return 2


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_vertrag(i: int) -> void:
	if multiplayer.is_server():
		unterschreiben(main._sender(), i)


func unterschreiben(s: int, i: int) -> bool:
	var p = main._player(s)
	if p == null or not offen() or gilt() >= 0 or i != angebot():
		return false
	var d := daten()
	d.i = i
	d.rest = LIEDER
	d.alt.append(i)
	if d.alt.size() >= VERTRAG.size():
		d.alt = [i]
	_merken(d)
	main._send_team(0, "%s hat für die Band einen Vertrag unterschrieben. Im Kleingedruckten steht: %s" % [main._pname(s), VERTRAG[i][1]])
	unterschrieben.rpc()
	return true


func _merken(d: Dictionary) -> void:
	main.prog["bandvertrag"] = d
	main.sync_prog.rpc(main.prog)


## Aus bandheld.ergebnis: jedes Lied zählt einmal, wenn einer es halbwegs getroffen hat
func fertig(q: float, ganz: bool) -> void:
	if gilt() < 0 or not ganz or q < GUT or gezaehlt == fk.bandheld.lied_da[1]:
		return
	gezaehlt = fk.bandheld.lied_da[1]
	var d := daten()
	d.rest = int(d.rest) - 1
	if int(d.rest) > 0:
		_merken(d)
		return
	d.n = int(d.n) + 1
	_merken(d)
	var g: float = fk.preis(LOHN)
	main.money += g
	main._send_team(0, "Der Vertrag ist erfüllt! Der Manager zahlt %s Geld. Den Rest hat er leider in Luft angelegt." % main.fmt(g))


# ---------------------------------------------------------------- Alle Rechner

@rpc("authority", "call_local", "reliable")
func unterschrieben() -> void:
	if headless or node == null:
		return
	main.play_sfx("kasse", node.global_position, -2.0)
	main.play_sfx("kicher", node.global_position, -4.0, 0.7)
	_sagen("Wunderbar! Wer hat hier Kleingedrucktes gesagt? Ich nicht!", 5.0)


func _sagen(t: String, s: float) -> void:
	if blase:
		blase.text = tr(t)
		blase.visible = true
		get_tree().create_timer(s).timeout.connect(func():
			if is_instance_valid(blase):
				blase.visible = false)


## Ein Wiesel im Anzug, vorne = -Z, 1,6 m hoch. teil: 0 Körper mit Koffer, 1 Kopf (um den Hals), 2 Arm mit Vertrag (um die Schulter), 3 alles zusammen
static func netz(teil: int, stoff: Material) -> ArrayMesh:
	var b := BK.new(77)
	var fell := BK.f("a8703c")
	var hell := BK.f("f0dcb4")
	var anzug := BK.f("6a3a8a")
	if teil in [0, 3]:
		for x in [-0.11, 0.11]:
			b.kiste(Vector3(x, 0.05, -0.05), Vector3(0.13, 0.1, 0.27), BK.f("f3ecdc"))
			b.rohr([Vector3(x, 0.08, 0), Vector3(x, 0.52, 0)], [0.075, 0.09], 6, anzug)
		b.loft([BK.ring(Vector3(0, 0.46, 0), 0.2, 8), BK.ring(Vector3(0, 0.8, 0), 0.22, 8), BK.ring(Vector3(0, 1.08, 0), 0.19, 8), BK.ring(Vector3(0, 1.17, 0), 0.08, 8)], anzug)
		b.kiste(Vector3(0, 0.95, -0.185), Vector3(0.14, 0.3, 0.05), BK.f("fbf6ea"))
		b.kiste(Vector3(0, 0.92, -0.215), Vector3(0.06, 0.26, 0.02), BK.f("ffce3a"))
		for x in [-1.0, 1.0]:
			b.kiste(Vector3(x * 0.09, 0.98, -0.2), Vector3(0.07, 0.28, 0.03), BK.f("8a54ac"), Vector3(0, 0, x * 0.25))
		b.rohr([Vector3(-0.19, 1.05, 0), Vector3(-0.32, 0.8, -0.02), Vector3(-0.33, 0.56, -0.04)], [0.07, 0.065, 0.055], 6, anzug)
		b.kugel(Vector3(-0.33, 0.52, -0.04), 0.06, fell, 6, 4)
		b.kiste(Vector3(-0.36, 0.26, -0.04), Vector3(0.12, 0.34, 0.46), BK.f("7a3f22"))   # Koffer, da schaut eine Socke heraus
		b.kiste(Vector3(-0.36, 0.36, -0.29), Vector3(0.05, 0.14, 0.05), BK.f("ff6a5a"), Vector3(0.5, 0, 0))
		b.rohr([Vector3(0, 0.5, 0.16), Vector3(0.05, 0.42, 0.45), Vector3(0.12, 0.6, 0.66), Vector3(0.1, 0.82, 0.7)], [0.07, 0.08, 0.07, 0.02], 6, fell)
	if teil in [1, 3]:
		var o := Vector3.ZERO if teil == 1 else Vector3(0, 1.14, 0)
		b.rohr([o, o + Vector3(0, 0.16, -0.01)], [0.085, 0.09], 7, fell)
		b.kugel(o + Vector3(0, 0.3, -0.03), 0.17, fell, 9, 5, Vector3(0.95, 0.9, 1.1))
		b.rohr([o + Vector3(0, 0.26, -0.15), o + Vector3(0, 0.23, -0.34)], [0.1, 0.05], 7, hell)
		b.kugel(o + Vector3(0, 0.25, -0.36), 0.035, BK.f("1b1620"), 6, 4)
		for x in [-1.0, 1.0]:
			b.kugel(o + Vector3(x * 0.14, 0.44, 0.0), 0.055, fell, 6, 4)
			b.kiste(o + Vector3(x * 0.075, 0.34, -0.19), Vector3(0.125, 0.085, 0.03), BK.f("14121a"))   # Sonnenbrille
			b.kiste(o + Vector3(x * 0.03, 0.17, -0.3), Vector3(0.016, 0.03, 0.02), BK.f("ffce3a"))   # Goldzahn
		b.kiste(o + Vector3(0, 0.36, -0.19), Vector3(0.28, 0.02, 0.035), BK.f("ffce3a"))
		b.kugel(o + Vector3(0, 0.42, 0.02), 0.15, BK.f("241a1a"), 8, 4, Vector3(0.95, 0.42, 1.15))   # Haare mit viel Gel
		b.rohr([o + Vector3(0, 0.45, 0.14), o + Vector3(0, 0.36, 0.24)], [0.05, 0.01], 5, BK.f("241a1a"))
	if teil in [2, 3]:
		var o := Vector3.ZERO if teil == 2 else Vector3(0.19, 1.05, 0)
		b.rohr([o, o + Vector3(0.16, -0.12, -0.12), o + Vector3(0.12, 0.04, -0.36)], [0.07, 0.065, 0.055], 6, anzug)
		b.kugel(o + Vector3(0.12, 0.06, -0.4), 0.06, fell, 6, 4)
		b.kiste(o + Vector3(0.12, 0.16, -0.44), Vector3(0.28, 0.4, 0.01), BK.f("fbf6ea"), Vector3(0.2, 0, 0))
		for i in 6:   # das Kleingedruckte wird nach unten immer kleiner
			b.kiste(o + Vector3(0.12, 0.3 - i * 0.045, -0.452 + i * 0.009), Vector3(0.22 - i * 0.02, 0.02 - i * 0.0025, 0.006), BK.f("6a6470"), Vector3(0.2, 0, 0))
	return b.mesh("Wiesel%d" % teil, stoff)


func bauen() -> void:
	node = Node3D.new()
	node.name = "BandManager"
	main.add_child(node)
	var p: Vector3 = main.FIRE_POS + ORT
	node.position = Vector3(p.x, main._ground_y(p, main.FIRE_POS.y), p.z)
	node.rotation.y = atan2(ORT.x, ORT.z)
	node.visible = false
	if headless:
		return
	var st: Material = main.zonen.blick_stoff
	for i in 3:
		var mi := MeshInstance3D.new()
		mi.mesh = netz(i, st)
		mi.visibility_range_end = 60.0
		if i == 1:
			kopf = mi
			mi.position = Vector3(0, 1.14, 0)
		elif i == 2:
			arm = mi
			mi.position = Vector3(0.19, 1.05, 0)
		node.add_child(mi)
	blase = fk.blase(node, 1.95)
	blase.visible = false


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or node == null or fk.bandheld == null:
		return
	acc -= delta
	if acc <= 0.0:
		acc = 1.0
		var da: bool = offen()
		if da and not node.visible and not headless:
			fk.kollision(node, [[Vector3(0.6, 1.6, 0.5), Vector3(0, 0.8, 0)]])
		node.visible = da and not (fk.bandheld.spiele and gilt() == SINGT)   # dann steht er schon auf der Bühne
	if headless:
		return
	if fk.bandheld.spiele:
		_mitsingen(delta)
		return
	if not node.visible or not fk.nah(node, 18.0):
		return
	var t := Time.get_ticks_msec() * 0.001
	var zu: Vector3 = node.to_local(main.local_player.global_position)
	kopf.rotation.y = lerp_angle(kopf.rotation.y, clampf(atan2(-zu.x, -zu.z), -1.1, 1.1), minf(1.0, delta * 5.0))
	kopf.position.y = 1.14 + 0.012 * sin(t * 5.0)
	arm.rotation.x = 0.16 * sin(t * 3.0) + (0.4 if fk.nah(node, 5.0) else 0.0) * absf(sin(t * 6.0))
	spruch -= delta
	if spruch < 0.0:
		spruch = randf_range(14.0, 26.0)
		if fk.nah(node, 9.0) and main.overlay_kind == "" and main.cfg.tut >= main.tutor.basis:
			_sagen(SPRUECHE.pick_random(), 4.5)


## Paragraf 1: er steht auf der Bühne und singt mit
func _mitsingen(delta: float) -> void:
	var an := gilt() == SINGT
	if auf_buehne == null:
		if not an:
			return
		auf_buehne = MeshInstance3D.new()
		auf_buehne.mesh = netz(3, fk.bandshow.BUEHNE.stoff(0))
		auf_buehne.layers = fk.bandheld.ruhe.saal.BIT
		auf_buehne.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fk.bandheld.ruhe.saal.saal.add_child(auf_buehne)
	auf_buehne.visible = an
	if not an:
		return
	var p: float = main.juke.puls()
	auf_buehne.position = Vector3(3.6, 0.16 * absf(sin(p * PI)), -1.75)
	auf_buehne.rotation = Vector3(0, PI / 2.0 + 0.5 * sin(p * PI * 0.5), 0.12 * sin(p * PI))
	sing_t -= delta
	if sing_t < 0.0 and main.juke.playing:
		sing_t = randf_range(2.5, 5.0)
		main.play_sfx(["br_brummig", "quak", "huhu", "st_ohh"][randi() % 4], main.drum_p, -5.0, randf_range(0.8, 1.5))


# ---------------------------------------------------------------- Benutzen

func target(_p: Vector3) -> Array:
	return ["vertrag"] if node and node.visible and fk.schaut(node.global_transform * Vector3(0, 1.2, 0), 3.4, 0.8) else []


func prompt(_t: Array) -> String:
	return "[E] Mit dem Manager reden"


func use(_t: Array) -> void:
	main.play_sfx("kicher", node.global_position, -6.0, 0.7)
	fk.oeffnen(self)


func fill() -> void:
	var g: Node = main.guistil
	var o: Control = main.overlay_body
	main.overlay_title.text = "DER MANAGER"
	var d := daten()
	if gilt() >= 0:
		g.hinweis(o, "Vertrag ist Vertrag! Erst spielen, dann reden wir weiter.")
		g.kachel(o, "f_brief", g.GOLD, VERTRAG[gilt()][0], tr(VERTRAG[gilt()][1]) + "\n" + tr("Noch %d Lieder mit der Band, dann gibt es Geld.") % int(d.rest), [], "card_max", -1, true)
	else:
		var i := angebot()
		g.hinweis(o, "Unterschreibt hier! Das Kleingedruckte ist nur Dekoration. Es gilt drei Lieder lang.")
		g.kachel(o, "f_brief", g.GOLD, VERTRAG[i][0], VERTRAG[i][1], [["Unterschreiben", true, func():
			req_vertrag.rpc_id(1, i)
			main.open_overlay("")], ["Lieber nicht", true, func(): main.open_overlay("")]], "card_max", -1, true)
	if int(d.n) > 0:
		g.hinweis(o, tr("Erfüllte Verträge: %d") % int(d.n))


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var merk := [main.prog.get("bandvertrag"), main.prog.get("bandlieder"), main.money, fk.bandheld.lied_da]
	var ich: int = main._my_id()
	main.prog.erase("bandvertrag")
	main.prog["bandlieder"] = AB_LIEDER
	var war := {}
	for k in VERTRAG.size():
		var i := angebot()
		if war.has(i):
			f.append("bandmanager: Vertrag %d kommt zweimal" % i)
		war[i] = true
		if unterschreiben(ich, (i + 1) % VERTRAG.size()) or not unterschreiben(ich, i) or gilt() != i or unterschreiben(ich, angebot()):
			f.append("bandmanager: Unterschrift %d" % i)
		var geld: float = main.money
		for n in LIEDER:
			fk.bandheld.lied_da = ["Prüfung", 100 * k + n]
			fertig(0.2, true)
			fertig(0.9, true)
			fertig(0.9, true)
		if gilt() >= 0 or main.money <= geld:
			f.append("bandmanager: zahlt nicht (%s)" % [daten()])
	if int(daten().n) != VERTRAG.size():
		f.append("bandmanager: gezählt %s" % [daten()])
	gezaehlt = -1
	main.money = merk[2]
	fk.bandheld.lied_da = merk[3]
	for e in [["bandvertrag", merk[0]], ["bandlieder", merk[1]]]:
		if e[1] == null:
			main.prog.erase(e[0])
		else:
			main.prog[e[0]] = e[1]
	return f


func posen() -> void:
	main.shot_posen.append(["bv_wiesel", func():
		main.day_time = 0.45
		main.prog["bandlieder"] = 9
		node.visible = true
		var x := node.global_transform
		_sagen(SPRUECHE[2], 20.0)
		fk.konzert._kamera(x * Vector3(1.1, 1.6, -3.0), x * Vector3(0, 1.15, 0))
		await get_tree().create_timer(1.5).timeout])
	main.shot_posen.append(["bv_fenster", func(): await fk.zeig_fenster(self)])
	for i in [KOHL, HUEHNER, SINGT]:
		main.shot_posen.append(["bv_%d" % i, func():
			main.prog["bandvertrag"] = {"i": i, "n": 1, "rest": 2, "alt": [i]}
			if not fk.bandheld.spiele:
				await fk.bandheld._szene(3, 15200.0)
				fk.bandheld.bild_t = 15200.0
			fk.bandheld.pkt[main._my_id()] = [4000, 40]
			fk.bandheld.bahnen[main._my_id()].l.serie = 40
			fk.bandpogo.key = -1
			await get_tree().create_timer(2.5).timeout])
