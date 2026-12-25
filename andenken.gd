extends "res://spassort.gd"
## Update 196 "Erinnerungs-Ecke": drei Sammlungen bekommen ihren Abschluss, sichtbar in der Welt:
## - geheime Orte (ecken.gd): bei 10, 25 und 50 Orten. Im Camp steht ein Globus, er wächst mit und ist am Ende aus Gold. [E] dreht ihn, dann
##   zeigt er einen Ort, den ihr schon kennt, und der bunte Vogel fliegt vor.
## - Opas sechs alte Fotos (opafotos.gd): sie hängen daneben an der Tafel, Opa sagt zu jedem etwas. Alle sechs: goldener Rahmen.
## - die zwölf Funde in der Mitte vom Museum: der Riesen-Holzschuh steppt (museum.gd).
## Wer fertig wird, sieht sofort ein Feuerwerk im Wald. Das Fest am Lagerfeuer wartet, bis jemand zu Hause ist.
## Host entscheidet. Daten: main.prog.andenken {o: erreichte Stufe, f: 1, m: 1, fest: [noch zu feiern]}

const PLATZ := AABB(Vector3(-2.7, 0.1, -0.95), Vector3(5.1, 3.6, 1.7))
const RINGE := [14.5, 16.0, 18.0, 20.0, 23.0]
const STUFEN := [10, 25, 50]
const GLOBUS := Vector3(-1.75, 0.0, -0.05)
const TAFEL := Vector3(0.95, 1.75, 0.0)
const FOTO := Vector2(0.8, 0.45)
const GOLD := Color(1.0, 0.8, 0.25)
## Fest: [große Meldung, Zeile, Satz fürs Fest, Lohn, was Opa am Feuer sagt]
const FESTE := {
	"o1": ["10 GEHEIME ORTE", "Ihr seid jetzt richtige Entdecker.", "Zehn geheime Orte sind gefunden!", 12.0, []],
	"o2": ["25 GEHEIME ORTE", "Die Hälfte vom großen Geheimnis ist gelüftet.", "Fünfundzwanzig geheime Orte sind gefunden!", 25.0, []],
	"o3": ["ALLE 50 GEHEIMEN ORTE", "Der ganze Wald hat kein Versteck mehr vor euch.", "Alle fünfzig geheimen Orte sind gefunden!", 60.0,
		["Alle fünfzig? Ich selbst kenne nur neunundvierzig.", "Einen habe ich nämlich gesucht und nie gefunden.", "Verratet mir nicht, wo er ist. Ich suche noch."]],
	"f": ["ALLE SECHS FOTOS", "Opas ganzes Album ist jetzt doppelt.", "Opas sechs Fotos sind alle nachgemacht!", 40.0,
		["Zeigt her. Ja. Genau so sah es aus.", "Nur ich war damals schöner. Der Wald ist gleich geblieben.", "Ich hänge sie an die Tafel. Finger weg, die Farbe ist noch nass."]],
	"m": ["ALLE ZWÖLF FUNDE", "Der große Schuh im Museum kann nicht mehr stillstehen.", "Alle zwölf Funde stehen im Museum!", 40.0, []]}
const OPA_SAGT := ["Drei Stunden habe ich da oben gesessen. Dann war die Leiter weg.", "Mein Wunsch hängt immer noch da. Ihr dürft ihn nicht lesen.",
	"Zwölfmal gehüpft. Beim dreizehnten Mal wollte der Pilz nicht mehr.", "Die Hose habe ich noch. Sie ist immer noch ein bisschen nass.",
	"Um fünf Uhr früh war ich schon wach. Die Nachbarn dann auch.", "Der Baum hat geantwortet. Was, das sage ich euch nicht."]

var kugel: Node3D
var kugel_teil: MeshInstance3D
var tempo := 0.4
var kugel_text: Label3D
var fotos_n: Array = []       # je Foto {n, rahmen, bild, frage}
var gold_n: Node3D            # goldener Rahmen und Lichter, wenn alle da sind
var gold: StandardMaterial3D
var dran := -1                # über dieses Foto redet Opa gerade
var dran_t := 0.0
var sprecher := {}
var sig := ""
var acc := 0.0
var fest_t := 0.0


func daten() -> Dictionary:
	return main.prog.get("andenken", {})


func _fotos_da() -> Dictionary:
	return main.prog.get("wn", {}).get("fotos", {}).get("f", {})


func offen() -> bool:
	return alle or int(daten().get("o", 0)) > 0 or int(daten().get("f", 0)) > 0


## Der Schuh im Museum: tanzt er? (museum.gd)
func schuh_tanzt() -> bool:
	return int(daten().get("m", 0)) > 0


# ---------------------------------------------------------------- Host

func _host() -> void:
	var d := daten().duplicate(true)
	var neu := []
	var n: int = main.draussen.ecken.zahl_gefunden()
	var st := STUFEN.filter(func(s): return n >= s).size()
	if st > int(d.get("o", 0)):
		d["o"] = st
		neu.append("o%d" % st)
	if int(d.get("f", 0)) == 0 and _fotos_da().size() >= OPA_SAGT.size():
		d["f"] = 1
		neu.append("f")
	if int(d.get("m", 0)) == 0 and fk.museum.funde().size() >= fk.museum.FUNDE.size():
		d["m"] = 1
		neu.append("m")
	if neu.is_empty():
		_fest_im_camp()
		return
	d["fest"] = d.get("fest", []) + neu
	main.prog["andenken"] = d
	for k in neu:
		main.money += fk.preis(FESTE[k][3])
		geschafft.rpc(k, main.fmt(fk.preis(FESTE[k][3])))
	main.sync_prog.rpc(main.prog)


## Das Fest wartet, bis jemand am Feuer ist und dort gerade nichts anderes läuft
func _fest_im_camp() -> void:
	var l: Array = daten().get("fest", [])
	if l.is_empty() or fk.campfest.laeuft() or fk.konzert.still() or fk.karaoke.phase != "" or not fk.bandheld.wer.is_empty():
		return
	if not main.players_node.get_children().any(func(p): return main._flat(p.global_position).distance_to(main._flat(main.FIRE_POS)) < 30.0):
		return
	var k: String = str(l[0])
	main.prog.andenken["fest"] = l.slice(1)
	main.sync_prog.rpc(main.prog)
	if not FESTE.has(k):
		return
	fk.campfest.feiern(FESTE[k][2], not k in ["o1", "o2"])
	if not FESTE[k][4].is_empty():
		opa_redet.rpc(k)


# ---------------------------------------------------------------- Alle Rechner

## Mitten im Wald: Feuerwerk um jeden herum, die Meldung wartet kurz, bis die vom Fund selbst gelesen ist
@rpc("authority", "call_local", "reliable")
func geschafft(k: String, geld: String) -> void:
	if headless or not FESTE.has(k):
		return
	await get_tree().create_timer(5.0).timeout
	if not main.in_game or main.local_player == null:
		return
	main.meld.gross(FESTE[k][0], FESTE[k][1] + " +%s Geld" % geld, "Am Lagerfeuer wartet ein Fest auf euch.", GOLD, "f_pokal", "fanfare")
	for i in 8:
		if not main.in_game or main.local_player == null:
			return
		var p: Vector3 = main.local_player.global_position
		var w := i * 2.4
		main._firework_launch(p + Vector3(cos(w), 0, sin(w)) * (5.0 + i % 3) + Vector3(0, 0.5, 0))
		if i % 3 == 0:
			main.confetti_at(p + Vector3(cos(w), 0, sin(w)) * 2.5 + Vector3(0, 2.0, 0))
		await get_tree().create_timer(0.8).timeout


@rpc("authority", "call_local", "reliable")
func opa_redet(k: String) -> void:
	if headless or not FESTE.has(k):
		return
	var cl: Node = fk.campleute
	cl.opa_text = FESTE[k][4].duplicate()
	cl.opa_ort = Vector3.INF
	cl.opa_t = 0.0
	cl.opa_i = -1


func bauen() -> void:
	node = Node3D.new()
	node.name = "ErinnerungsEcke"
	main.add_child(node)
	gold = StandardMaterial3D.new()
	gold.albedo_color = GOLD
	gold.emission_enabled = true
	gold.emission = Color(0.9, 0.55, 0.1)
	gold.emission_energy_multiplier = 0.25
	fk.teil(node, "funde", "FundSockelGross", GLOBUS, 0.0, 0.62)
	kugel = Node3D.new()
	kugel.position = GLOBUS + Vector3(0, 0.36, 0)
	node.add_child(kugel)
	kugel_teil = fk.teil(kugel, "spass", "Kram_globus", Vector3.ZERO)
	kugel_text = fk.schild(node, "", GLOBUS + Vector3(0, 0.2, -0.86), 24, Color(0.28, 0.14, 0.05))
	var holz := Color(0.4, 0.25, 0.14)
	fk.kiste(node, Vector3(0.95, 0.24, 0.05), GLOBUS + Vector3(0, 0.2, -0.82), Color(0.86, 0.68, 0.42))
	for x in [-1.42, 1.42]:
		fk.rolle(node, 0.09, 2.9, Vector3(TAFEL.x + x, 1.45, 0.06), holz, 7)
	fk.kiste(node, Vector3(3.2, 0.14, 0.16), Vector3(TAFEL.x, 2.84, 0.06), holz)
	fk.kiste(node, Vector3(2.76, 1.72, 0.06), TAFEL + Vector3(0, 0.02, 0.06), Color(0.62, 0.42, 0.25))
	fk.kiste(node, Vector3(1.9, 0.34, 0.06), Vector3(TAFEL.x, 3.1, 0.02), Color(0.86, 0.68, 0.42))
	fk.schild(node, "OPAS FOTOS", Vector3(TAFEL.x, 3.1, -0.03), 44, Color(0.28, 0.14, 0.05))
	for i in OPA_SAGT.size():
		var n := Node3D.new()
		n.position = TAFEL + Vector3(0.88 - (i % 3) * 0.88, 0.75 - (i / 3) * 0.78, 0.0)
		node.add_child(n)
		var ra: MeshInstance3D = fk.kiste(n, Vector3(FOTO.x + 0.09, FOTO.y + 0.13, 0.02), Vector3(0, -0.36, 0), Color(0.95, 0.9, 0.78))
		fk.kiste(n, Vector3(0.06, 0.12, 0.05), Vector3(0, -0.08, -0.01), Color(0.85, 0.62, 0.3))  # Klammer, daran schaukelt es
		var q := QuadMesh.new()
		q.size = FOTO
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(0.85, 0.85, 0.85)
		q.material = m
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.position = Vector3(0, -0.35, -0.016)
		mi.rotation.y = PI
		mi.visibility_range_end = 45.0
		n.add_child(mi)
		fotos_n.append({"n": n, "rahmen": ra, "bild": mi, "stoff": m, "frage": fk.schild(n, "?", Vector3(0, -0.36, -0.02), 80, Color(0.5, 0.38, 0.24))})
	gold_n = Node3D.new()
	node.add_child(gold_n)
	for e in [[Vector3(2.9, 0.09, 0.1), Vector3(0, 0.9, 0)], [Vector3(2.9, 0.09, 0.1), Vector3(0, -0.86, 0)], [Vector3(0.09, 1.84, 0.1), Vector3(1.41, 0.02, 0)], [Vector3(0.09, 1.84, 0.1), Vector3(-1.41, 0.02, 0)]]:
		fk.kiste(gold_n, e[0], TAFEL + e[1] + Vector3(0, 0, 0.02), GOLD).material_override = gold
	fk.kollision(node, [[Vector3(1.2, 1.4, 1.2), GLOBUS + Vector3(0, 0.7, 0)], [Vector3(3.1, 3.0, 0.3), Vector3(TAFEL.x, 1.5, 0.05)]])
	sprecher = {"n": Node3D.new()}
	sprecher.n.position = Vector3(TAFEL.x, 0, -0.3)
	node.add_child(sprecher.n)
	fk.verstecken(self)


func _process(delta: float) -> void:
	if node == null or not main.in_game or main.prog.is_empty() or main.draussen == null or main.draussen.get("ecken") == null:
		return
	if multiplayer.is_server():
		fest_t -= delta
		if fest_t <= 0.0:
			fest_t = 2.0
			_host()
	if not ort_da() or headless:
		return
	acc -= delta
	if acc <= 0.0:
		acc = 0.5
		_zeigen()
	if not fk.nah(node, 45.0):
		return
	tempo = lerpf(tempo, 0.4, minf(1.0, delta * 0.7))
	kugel.rotation.y += tempo * delta
	var t := Time.get_ticks_msec() * 0.001
	dran_t = maxf(0.0, dran_t - delta)
	for i in fotos_n.size():
		var n: Node3D = fotos_n[i].n
		var vorn := 1.0 if i == dran and dran_t > 0.0 else 0.0
		n.rotation.z = sin(t * 1.3 + i * 1.7) * 0.03 * (1.0 - vorn)
		n.position.z = lerpf(n.position.z, -0.22 * vorn, minf(1.0, delta * 6.0))
		n.scale = Vector3.ONE * lerpf(n.scale.x, 1.0 + 0.3 * vorn, minf(1.0, delta * 6.0))


func _zeigen() -> void:
	var o := int(daten().get("o", 0))
	var n: int = main.draussen.ecken.zahl_gefunden()
	var s := "%d %d %s" % [o, n, str(_fotos_da())]
	if s == sig:
		return
	var erst := sig == ""
	sig = s
	kugel.scale = Vector3.ONE * [1.1, 1.3, 1.7, 2.1][o]
	kugel_teil.material_override = gold if o >= STUFEN.size() else null
	kugel_text.text = "%d von %d\ngeheimen Orten" % [n, STUFEN[-1]]
	kugel_text.pixel_size = 0.0032
	var fd := _fotos_da()
	for i in fotos_n.size():
		var da := fd.has(str(i))
		fotos_n[i].bild.visible = da
		fotos_n[i].frage.visible = not da
		if da and fotos_n[i].stoff.albedo_texture == null:
			fotos_n[i].stoff.albedo_texture = main.draussen.neu.teile.fotos.foto(i)
	gold_n.visible = fd.size() >= OPA_SAGT.size()
	if not erst:
		main.chips(node.global_transform * (GLOBUS + Vector3(0, 1.2, 0)), GOLD, 24)


# ---------------------------------------------------------------- [E]

func target(_p: Vector3) -> Array:
	if node == null or not node.is_visible_in_tree():
		return []
	if fk.schaut(node.global_transform * (GLOBUS + Vector3(0, 0.9, 0)), 4.2, 0.86):
		return ["globus"]
	if not _fotos_da().is_empty() and fk.schaut(node.global_transform * TAFEL, 4.8, 0.84):
		return ["foto"]
	return []


func prompt(t: Array) -> String:
	return "[E] Am Globus drehen" if t[0] == "globus" else "[E] Was sagt Opa zu dem Foto?"


func use(t: Array) -> void:
	if t[0] == "globus":
		_drehen()
		return
	var da := range(OPA_SAGT.size()).filter(func(i): return _fotos_da().has(str(i)))
	da = da.filter(func(i): return i > dran) + da.filter(func(i): return i <= dran)
	dran = da[0]
	dran_t = 5.5
	sagt(sprecher, 3.5, "Opa: " + OPA_SAGT[dran], 5.5)
	main.play_sfx("papier" if main.sfx.has("papier") else "ping", node.global_position, -6.0)


## Der Finger landet auf einem Ort, den ihr schon kennt, der bunte Vogel zeigt den Weg
func _drehen() -> void:
	tempo = 22.0
	main.play_sfx("rad" if main.sfx.has("rad") else "klack", node.global_position, -6.0, 1.2)
	var ec: Node = main.draussen.ecken
	var da := range(ec.dinge.size()).filter(func(i): return ec.stand_von(i) == 2)
	if da.is_empty():
		return
	var i: int = da.pick_random()
	await get_tree().create_timer(1.4).timeout
	if not main.in_game or i >= ec.dinge.size():
		return
	main.notify_local("Der Globus zeigt auf: %s, Zone %d. Der bunte Vogel kennt den Weg." % [tr(ec.name_von(ec.dinge[i].art)), int(ec.ort(i).z)])
	fk.wegvogel.zeig(ec.ort(i).p)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	if OPA_SAGT.size() != preload("res://opafotos.gd").FOTOS.size() or STUFEN[-1] != main.draussen.ecken.plaetze().size():
		f.append("andenken: Zahlen passen nicht")
	var alt := [main.prog.get("andenken"), main.prog.get("eck", {}).duplicate(true), main.prog.get("wn", {}).duplicate(true), main.prog.get("museum", {}).duplicate(true), main.money, main.local_player.global_position]
	main.prog["andenken"] = {}
	var ec: Dictionary = main.draussen.ecken.daten()
	ec["f"] = {}
	for i in 26:
		ec.f[str(i)] = 2
	main.prog["wn"] = {"fotos": {"f": {"0": "A", "1": "A", "2": "A", "3": "A", "4": "A"}}}
	main.prog["museum"] = {"stuecke": [], "funde": []}
	_host()
	if int(daten().get("o", 0)) != 2 or daten().get("fest") != ["o2"] or daten().has("f") or daten().has("m") or main.money <= alt[4]:
		f.append("andenken 25 Orte %s" % str(daten()))
	main.prog.wn.fotos.f["5"] = "A"
	main.prog.museum.funde = fk.museum.FUNDE.keys()
	main.local_player.global_position = main.FIRE_POS + Vector3(300, 0, 0)
	_host()
	var geld: float = main.money
	_host()
	if daten().fest != ["o2", "f", "m"] or main.money != geld or not schuh_tanzt():
		f.append("andenken Fotos und Funde %s" % str(daten()))
	main.local_player.global_position = main.FIRE_POS + Vector3(5, 0.2, 5)
	var ruhig: bool = not fk.konzert.still() and fk.karaoke.phase == "" and fk.bandheld.wer.is_empty()
	fk.campfest.rest = 0.0
	_host()
	if ruhig and (daten().fest != ["f", "m"] or not fk.campfest.laeuft()):
		f.append("andenken Fest %s" % str(daten()))
	fk.campfest.rest = 0.0
	for e in [["andenken", alt[0]], ["eck", alt[1]], ["wn", alt[2]], ["museum", alt[3]]]:
		if e[1] == null:
			main.prog.erase(e[0])
		else:
			main.prog[e[0]] = e[1]
	main.money = alt[4]
	main.local_player.global_position = alt[5]
	return f


func posen() -> void:
	var ma = main
	ma.shot_posen.append(["andenken", func():
		ma.day_time = 0.45
		ma.prog["andenken"] = {"o": 2, "f": 0}
		var e: Dictionary = ma.draussen.ecken.daten()
		for i in 27:
			e.f[str(i)] = 2
		ma.prog.get_or_add("wn", {})["fotos"] = {"f": {"0": "A", "1": "A", "3": "A"}}
		for i in 40:
			if ort_da():
				break
			await get_tree().create_timer(0.25).timeout
		_zeigen()
		print("ANDENKEN steht bei %s, Drehung %.1f" % [str(node.position), rad_to_deg(node.rotation.y)])
		ma._pose(node.global_transform * Vector3(-0.2, 0.1, -5.2), node.global_transform * Vector3(-0.2, 1.4, 0), 0.0)
		await get_tree().create_timer(0.8).timeout])
	ma.shot_posen.append(["andenken_gold", func():
		ma.prog.andenken["o"] = 3
		for i in 50:
			ma.draussen.ecken.daten().f[str(i)] = 2
		for i in 6:
			ma.prog.wn.fotos.f[str(i)] = "A"
		_zeigen()
		use(["foto"])
		await get_tree().create_timer(1.2).timeout])
	ma.shot_posen.append(["andenken_weit", func():
		ma._pose(node.global_transform * Vector3(1.5, 0.3, -12.0), node.global_transform * Vector3(0, 1.0, 0), 0.0)
		await get_tree().create_timer(0.8).timeout])
