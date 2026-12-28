extends "res://waldklein.gd"
## Update 214 "Verstecke": in jeder Zone zwei bis drei leichte (am Weg) und ein bis zwei schwere (tief zwischen den Bäumen, man hört es dort
## leise klopfen). Sechs Arten: hohler Stumpf, Laubhaufen, Fass, Fels aus Pappe, Wurzelhöhle mit Augen, Busch. Darin von allem etwas: Funde,
## Zettel, eine Ente, ein Frosch, ein kleiner Schreck. Nach FRIST Camp-Tagen steckt wieder etwas darin.
## Host entscheidet. Daten: main.prog.versteck {"x,y": Camp-Tag vom letzten Fund}

const FRIST := 5
const SCHRITTE := {10: {"melone": 2}, 30: {"glueck": 3}, 60: {"gold": 2}, 100: {"bernstein": 5}}
## [Name fürs [E], Augenhöhe, Hindernis-Radius, Größe]
const ARTEN := [
	["Unter den Deckel schauen", 0.7, 0.55, 0.85],
	["Im Laub wühlen", 0.5, 0.0, 0.9],
	["Ins Fass schauen", 0.6, 0.55, 1.0],
	["Den Pappfelsen anheben", 0.6, 0.6, 0.95],
	["In die Höhle greifen", 0.6, 0.75, 0.72],
	["Den Busch teilen", 0.7, 0.0, 1.0]]
const LEICHT := [["splitter", 2], ["banane", 2], ["kokos", 1], ["harz", 2], ["fisch", 1], ["melone", 1], ["sandale", 1]]
const SCHWER := [["splitter", 4], ["glueck", 2], ["melone", 2], ["kokos", 3], ["harz", 3]]
const SPAET := [["juwel", 1], ["gold", 1], ["karte", 1], ["bernstein", 1]]  # erst ab Zone 8, vorher wäre das zu viel Geld
const ZETTEL := ["\"Hier war ich schon. Gezeichnet: der Affe.\"", "\"Kalt. Kälter. Oh, jetzt ganz heiß!\"", "\"Wer das findet, muss einmal im Kreis hüpfen. Ich sehe das.\"",
	"\"Suche: meine Brille. Finder bitte laut rufen, ich sehe ja nichts.\"", "\"Dieses Versteck ist belegt. Nächstes Versteck: woanders.\"", "\"Gut versteckt ist halb verloren.\""]
const SCHRECK := ["Buh! ... Erschrocken? Ich auch.", "Huhuuu! Ich bin ein Gespenst! Also fast.", "Wer greift mir da in die Nase?", "Buh! Moment, noch mal. Ich war nicht bereit."]
const FROSCH := ["Quak! Jetzt hüpfst du wie ich!", "Quak! Danke, hier war es eng."]

var klopf_t := 4.0


func _init() -> void:
	arten = ["versteck", "schwer"]


static func art_von(k: Vector2i) -> int:
	return posmod(k.x * 5 + k.y * 11 + floori(k.x / 13.0), ARTEN.size())


func leer(k: Vector2i) -> bool:
	var t: int = int(main.prog.get("versteck", {}).get("%d,%d" % [k.x, k.y], -99))
	var her: int = main.draussen.klima.tage() - t
	return t >= 0 and her >= 0 and her < FRIST  # nach einer neuen Runde zählen die Tage vielleicht wieder von vorn


func aufbau(k: Vector2i, d: Dictionary) -> void:
	var a := art_von(k)
	var gr: float = ARTEN[a][3]
	d.art = a
	d.t = randf() * 9.0
	d.offen = false
	var n := gelenk(Vector3.ZERO, d.n)
	n.scale = Vector3.ONE * gr
	d.b = n
	if ARTEN[a][2] > 0.0:
		saeule(d.n, ARTEN[a][2], 0.75 * gr)
	match a:
		0:
			teil("VStumpf", n)
			d.k = gelenk(Vector3(0, 0.7, 0.6), n)
			teil("VDeckel", d.k, Vector3(0, 0, -0.6))
		1:
			d.k = teil("VLaub", n)
		2:
			teil("VFass", n)
			d.k = teil("VFassDeckel", n, Vector3(0, 0.32, -0.75))
			d.k.rotation.x = -PI / 2
		3:
			d.k = gelenk(Vector3(0, 0, 0.75), n)
			teil("VFels", d.k, Vector3(0, 0, -0.75))
		4:
			teil("VHoehle", n)
			d.k = teil("VAugen", n, Vector3(0, 0.44, -1.02), 1.15)
		5:
			d.k = teil("VBusch", n)
	if leer(k):
		_stellung(d, true, 0.0)


## auf oder zu. sek 0 = sofort
func _stellung(d: Dictionary, auf: bool, sek: float) -> void:
	d.offen = auf
	var z := {}
	match int(d.art):
		0:
			z = {"rotation:x": 1.75 if auf else 0.0}
		1:
			z = {"scale": Vector3(1.12, 0.3, 1.12) if auf else Vector3.ONE}
		2:
			z = {"position": Vector3(0.75, 0.02, -1.15) if auf else Vector3(0, 0.32, -0.75), "rotation:x": 0.0 if auf else -PI / 2}
		3:
			z = {"rotation:x": 0.85 if auf else 0.0}
		5:
			z = {"scale": Vector3(1.15, 0.72, 1.15) if auf else Vector3.ONE}
	for e in z:
		if sek <= 0.0:
			d.k.set_indexed(e, z[e])
		else:
			var tw := (d.k as Node3D).create_tween()
			tw.tween_property(d.k, e, z[e], sek).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func bewegen(k: Vector2i, d: Dictionary, delta: float) -> void:
	d.t += delta
	if d.offen and not leer(k):  # wieder etwas drin
		_stellung(d, false, 0.6)
	if d.art == 4:  # die Augen blinzeln und schauen herum
		var b: float = fposmod(d.t, 3.7)
		d.k.scale = Vector3(1.15, 1.15 * (0.08 if b < 0.12 or b > 0.3 and b < 0.4 else 1.0), 1.15)
		d.k.position.x = 0.06 * sin(d.t * 0.7)
	elif not d.offen:  # ein kleines Rucken: da ist doch was?
		var r: float = fposmod(d.t, 6.0)
		d.b.rotation.z = 0.035 * sin(r * 34.0) if r < 0.45 else 0.0
		if r < 0.45 and not d.get("ruck", false) and main.local_player.global_position.distance_to(d.o[0]) < 15.0:
			ton("klopf" if d.was == "schwer" else "raschel", d, -10.0, 1.3)
		d["ruck"] = r < 0.45


# ---------------------------------------------------------------- Benutzen

func target(p: Vector3) -> Array:
	for k in da:
		var d: Dictionary = da[k]
		if not d.offen and main._flat(p).distance_squared_to(d.o[0]) < 14.0 and fk.schaut(d.o[0] + Vector3(0, ARTEN[d.art][1], 0), 3.5, 0.8) and not leer(k):
			return ["versteck", k]
	return []


func prompt(t: Array) -> String:
	return "[E] " + tr(ARTEN[da[t[1]].art][0]) if da.has(t[1]) else ""


func use(t: Array) -> void:
	will(t[1])


func tat(s: int, k: Vector2i, _i: int) -> void:
	if leer(k):
		return
	var schwer: bool = not fk.waldplatz.platz(k, "schwer").is_empty()
	var v: Dictionary = main.prog.get_or_add("versteck", {})
	var erste := not v.has("%d,%d" % [k.x, k.y])
	var z := randi() % 100
	auf_fx.rpc(k, main.draussen.klima.tage(), z)
	fund(k, schwer)
	if z % 5 == 3:
		fk.buff(s, "hopser", 45.0)
	if erste:
		var n: int = v.size()
		main._tell(s, "Versteck gefunden! Das war das %d. auf dieser Insel." % n)
		fk.erfahrung.geben(s, "fund")
		if SCHRITTE.has(n):
			main._give_alle(SCHRITTE[n])
			main._send_team(0, "Ihr habt %d Verstecke gefunden. Dafür bekommt jeder ein kleines Geschenk!" % n)


## Host: die Funde kullern vor das Versteck
func fund(k: Vector2i, schwer: bool) -> void:
	var o := platz_von(k)
	var z: int = main.zone_at(o[0])
	var l: Array = SCHWER + (SPAET if z >= 8 else []) if schwer else LEICHT
	var e: Array = l.pick_random()
	var vor := Basis(Vector3.UP, o[1]) * Vector3(0, 0, -1)
	for i in int(e[1]):
		var p: Vector3 = o[0] + vor * 1.7 + vor.cross(Vector3.UP) * 0.5 * (i - (int(e[1]) - 1) * 0.5)
		main._server_spawn_drop(p, e[0], 1.0, z)


@rpc("authority", "call_local", "reliable")
func auf_fx(k: Vector2i, tag: int, z: int) -> void:
	main.prog.get_or_add("versteck", {})["%d,%d" % [k.x, k.y]] = tag
	if not da.has(k):
		return
	var d: Dictionary = da[k]
	_stellung(d, true, 0.0 if headless else 0.55)
	if headless:
		return
	ton(["creak", "raschel", "klack", "stein", "raschel", "raschel"][d.art], d, 1.0)
	main.chips(d.o[0] + Vector3(0, 0.7, 0), [Color(0.6, 0.42, 0.26), Color(0.85, 0.5, 0.17), Color(0.6, 0.42, 0.26), Color(0.6, 0.6, 0.58), Color(0.4, 0.55, 0.25), Color(0.3, 0.5, 0.22)][d.art], 26 if d.art == 1 else 12)
	nach(d, 0.25, func(): ton("funkeln", d, -5.0))
	if d.art == 4:
		var tw := (d.k as Node3D).create_tween()
		tw.tween_property(d.k, "position:z", -1.25, 0.12)
		tw.tween_property(d.k, "position:z", -1.02, 0.6)
	match z % 5:
		0:
			nach(d, 0.5, func(): sagen(d, 2.1, ZETTEL[z % ZETTEL.size()], 4.5))
		1:
			_springt(d, "orte7", "BadEnte", 1.5)
			ton("ente", d, 1.0)
		2:
			ton("huhu", d, 3.0, 0.8)
			sagen(d, 2.1, SCHRECK[z % SCHRECK.size()], 3.4)
			nach(d, 1.6, func(): ton("kicher", d, 0.0, 1.2))
			if main._flat(main.local_player.global_position).distance_to(d.o[0]) < 4.0:
				main._shake_near(d.o[0], 0.25, 6.0)
		3:
			ton("quak", d, 2.0)
			sagen(d, 2.1, FROSCH[z % FROSCH.size()], 3.0)
			main.chips(d.o[0] + Vector3(0, 1.0, 0), Color(0.45, 0.8, 0.3), 14)
		4:
			ton("applaus", d, -4.0)
			main.confetti_at(d.o[0] + Vector3(0, 1.6, 0))


func _springt(d: Dictionary, glb: String, mesh: String, gr: float) -> void:
	var m: Node3D = fk.teil(d.n, glb, mesh, Vector3(0, 0.4, -0.5), 0.0, gr)
	var tw := m.create_tween()
	for q in 4:
		var ziel := Vector3(0.3 * q, 0, -1.0 - 0.6 * q)
		tw.tween_property(m, "position", ziel + Vector3(0, 0.6, 0.3), 0.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.tween_property(m, "position", ziel, 0.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_property(m, "scale", Vector3.ONE * 0.01, 0.25)
	tw.tween_callback(m.queue_free)


func selbsttest() -> Array:
	var f := []
	var hatte = main.prog.get("versteck")
	var gibt := {}
	main.prog["versteck"] = {}
	var tropfen: Array = main.drops.keys()
	for z in range(1, int(main.MAX_ZONE) + 1):
		for was in arten:
			for k in fk.waldplatz.liste(z, was):
				var a := art_von(k)
				gibt[a] = int(gibt.get(a, 0)) + 1
				if gibt[a] > 1:
					continue
				var d := probe_an(k, z, was)
				if leer(k) or d.offen:
					f.append("versteck %d schon leer" % a)
				req_tat(k, 0)
				ms.clear()
				if not leer(k) or not d.offen:
					f.append("versteck %d geht nicht auf" % a)
				var n: int = main.drops.size()
				req_tat(k, 0)
				ms.clear()
				if main.drops.size() != n:
					f.append("versteck %d gibt zweimal" % a)
				main.prog["versteck"]["%d,%d" % [k.x, k.y]] = main.draussen.klima.tage() - FRIST if main.draussen.klima.tage() >= FRIST else -1
				if leer(k):
					f.append("versteck %d füllt sich nicht wieder" % a)
	if gibt.size() != ARTEN.size():
		f.append("verstecke: nur %s" % [gibt.keys()])
	if main.drops.size() <= tropfen.size():
		f.append("verstecke: nichts herausgefallen")
	for l in [LEICHT, SCHWER, SPAET]:
		for e in l:
			if not main.ITEMS.has(e[0]) or main.glb_mesh("res://models/items.glb", e[0]) == null:
				f.append("versteck: kein Modell für %s" % e[0])
	for id in main.drops.keys():
		if not id in tropfen:
			main.drop_val.erase(id)
			main.drop_zone.erase(id)
			main.remove_drop(id)
	aufraeumen()
	main.prog.erase("versteck")
	if hatte != null:
		main.prog["versteck"] = hatte
	return f


## --spass=verstecke: jede Art zu und offen
func posen() -> void:
	var gemacht := {}
	for z in range(2, int(main.MAX_ZONE) + 1):
		for was in arten:
			for k in fk.waldplatz.liste(z, was):
				var a := art_von(k)
				if gemacht.has(a):
					continue
				gemacht[a] = true
				pose("versteck%d_zu" % a, k, z, was, 0.45, func(_k, _d): pass, 0.2)
				pose("versteck%d_auf" % a, k, z, was, 0.45, func(kk, _d):
					auf_fx(kk, main.draussen.klima.tage(), [1, 2, 0, 3, 2, 4][a])
					fund(kk, was == "schwer"), 0.8)
