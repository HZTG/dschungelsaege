extends Node
## Holzfäller-Duell (ab Zone 3): zwei Sägeböcke nebeneinander, dazwischen ein Affe als Schiedsrichter mit Trommel und Pendel.
## - Zwei Disziplinen: SÄGEN (flotter Takt) und HACKEN (langsamer, kräftiger). Drück [E] oder Linksklick genau auf den Trommelschlag.
##   Je besser im Takt, desto tiefer der Schnitt. Wer zuerst durch ist, gewinnt. Die Kerben-Leisten am Tor zeigen, wer führt.
## - Gegen einen Freund oder gegen Hannes (drei Stärken). Kommt 40 s kein Freund, springt Hannes ein.
## - Sieger: Früchte und ein bisschen Geld (PREIS_MAX-mal am Tag). Verlierer: Sägespäne auf den Kopf und eine Banane. Es kostet nie etwas.
## Host entscheidet (Zeit, Fortschritt, Sieger), der eigene Rechner misst nur, wie genau der Schlag im Takt war.
## Daten: main.prog.duell {siege {name: n}, rek {saegen: [Sekunden, name], hacken: ...}}

const Figuren := preload("res://figuren.gd")
var main: Node
var fk: Node
var headless := DisplayServer.get_name() == "headless"

const AB_ZONE := 3
const PLATZ := AABB(Vector3(-3.6, 0.1, -3.0), Vector3(7.2, 3.9, 5.2))
const RINGE := [26.0, 30.0, 34.0, 39.0, 44.0, 50.0, 56.0, 62.0]
const GLB := "spass"
const ARTEN := {"saegen": {"name": "Sägen", "takt": 0.75, "zuege": 22.0}, "hacken": {"name": "Hacken", "takt": 1.05, "zuege": 16.0}}
const HANNES := [["Hannes (müde)", 0.3], ["Hannes (wach)", 0.55], ["Hannes (nach drei Kaffee)", 0.82]]
const KASI := "Kasimir von Span"
const VORLAUF := 3.2            # Sekunden Trommeln vor dem ersten Schlag
const WARTE_S := 40.0
const LAUF_MAX := 75.0
const PREIS_MAX := 3
const X := [2.0, -2.0]          # Seite 0 = links vom Zuschauer aus
const SCHNITT := 0.62           # Schnitt-Stelle am Stamm (Bock-Raum)
const STAMM_Y := 0.95
const STAMM_R := 0.26
const STEH := -1.25             # hier stehen die Kämpfer (z)
const TOR_Z := 1.6

var node: Node3D
var seiten: Array = []          # je Seite {bock, kern, scheibe, saege, axt, marke, name, zug, zug_t}
var hannes: Dictionary = {}
var kasi: Dictionary = {}       # Update 179: Kasimir von Span tritt statt Hannes an (kasduell.gd)
var affe: Dictionary = {}
var pendel: Node3D
var schild: Label3D
# Zustand auf allen Rechnern
var phase := ""                 # "", "warte", "lauf", "ende"
var art := "saegen"
var peers := [0, 0]             # 0 = Hannes
var namen := ["", ""]
var fort := [0.0, 0.0]
var uhr := 0.0                  # < 0: Vorlauf
var schlag_alt := -99
var mein_schlag := -99
var mein_n := 0
# Host
var stufe := 1
var warte := 0.0
var letzt := [-9.0, -9.0]
var hannes_schlag := -1
var acc := 0.0
var wahl_art := "saegen"


func _ready() -> void:
	process_priority = 5        # nach den Spielern: ihre Arme ziehen an Säge und Axt mit


func offen() -> bool:
	return main.unlocked_zone >= AB_ZONE


func daten() -> Dictionary:
	return main.prog.get("duell", {})


func gegen_kasi() -> bool:
	return phase in ["lauf", "ende"] and peers[1] == 0 and namen[1] == KASI


func takt() -> float:
	return float(ARTEN[art].takt)


func meine_seite() -> int:
	return peers.find(main._my_id()) if phase in ["lauf", "warte"] else -1


## Wie gut liegt der Zeitpunkt t (Sekunden ab Start) auf dem Schlag? 1 = genau, 0 = daneben
static func guete(t: float, takt_s: float) -> float:
	var ab := absf(t - roundf(t / takt_s) * takt_s)
	return clampf(1.0 - (ab - 0.05) / (takt_s * 0.3), 0.0, 1.0)


func schnitt(q: float) -> float:
	return (0.35 + 0.65 * q) / float(ARTEN[art].zuege)


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_start(a: String, gegner: int) -> void:
	if not multiplayer.is_server() or not ARTEN.has(a) or not offen():
		return
	var s: int = main._sender()
	if not fk.steht_bei(s, node, 8.0):
		return
	if phase != "":
		if not s in peers:
			main._tell(s, ("%s wartet schon auf einen Gegner. Geh an den zweiten Sägebock und mach mit!" if phase == "warte" else "Hier läuft gerade ein Duell mit %s. Danach bist du dran.") % namen[0])
		return
	stufe = clampi(gegner, 0, 2)
	warte = WARTE_S
	peers = [s, 0]
	if gegner < 0:
		main._send_team(0, "%s sucht einen Gegner fürs Holzfäller-Duell (%s)! Komm an den zweiten Sägebock." % [main._pname(s), ARTEN[a].name])
		stand_fx.rpc("warte", a, s, 0, main._pname(s), "wer traut sich?")
	else:
		_los(a, s, 0)


@rpc("any_peer", "call_local", "reliable")
func req_dazu() -> void:
	var s: int = main._sender()
	if multiplayer.is_server() and phase == "warte" and s != peers[0] and fk.steht_bei(s, node, 8.0):
		_los(art, peers[0], s)


@rpc("any_peer", "call_local", "reliable")
func req_ab() -> void:
	var s: int = main._sender()
	if multiplayer.is_server() and phase in ["warte", "lauf"] and s in peers:
		_aufgeben(peers.find(s))


func _aufgeben(seite: int) -> void:
	if phase == "warte":
		stand_fx.rpc("", art, 0, 0, "", "")
	else:
		_ende(1 - seite, true)


func _los(a: String, p1: int, p2: int) -> void:
	letzt = [-9.0, -9.0]
	hannes_schlag = -1
	stand_fx.rpc("lauf", a, p1, p2, main._pname(p1), main._pname(p2) if p2 != 0 else (KASI if fk.kasduell.im("duell") else HANNES[stufe][0]))


@rpc("any_peer", "call_local", "reliable")
func req_zug(q: float) -> void:
	if multiplayer.is_server() and is_finite(q):
		var seite := peers.find(main._sender())
		if seite >= 0:
			zug(seite, q)


## Host: ein Schlag. Höchstens einer pro Takt (mit etwas Luft für die Leitung)
func zug(seite: int, q: float) -> bool:
	if phase != "lauf" or uhr < -0.4 or uhr - float(letzt[seite]) < takt() * 0.55 or is_nan(q):
		return false
	letzt[seite] = uhr
	q = clampf(q, 0.0, 1.0)
	var neu: float = minf(1.0, float(fort[seite]) + schnitt(q))
	if neu > 0.999:  # viele kleine Kommazahlen ergeben selten genau 1
		neu = 1.0
	zug_fx.rpc(seite, q, neu)
	if neu >= 1.0:
		_ende(seite, false)
	return true


func _ende(sieger: int, aufgegeben: bool) -> void:
	var d := daten().duplicate(true)
	var siege: Dictionary = d.get("siege", {})
	var rek: Dictionary = d.get("rek", {})
	var txt := "%s gewinnt das Duell!" % namen[sieger]
	if peers[sieger] != 0:
		siege[namen[sieger]] = int(siege.get(namen[sieger], 0)) + 1
		var alt: Array = rek.get(art, [0.0, ""])
		if not aufgegeben and (float(alt[0]) <= 0.0 or uhr < float(alt[0])):
			rek[art] = [snappedf(uhr, 0.1), namen[sieger]]
			txt += " Neuer Rekord: %.1f Sekunden!" % uhr
	for i in 2:
		var id: int = peers[i]
		if id == 0 or main._player(id) == null or (aufgegeben and i != sieger):
			continue
		if not fk.heute_frei(id, "duell", PREIS_MAX):
			main._tell(id, "Heute gibt es beim Holzfäller-Duell nur noch Ruhm und Ehre.")
			continue
		if aufgegeben:  # gegen jemanden, der wegläuft, gibt es keinen Preis
			continue
		fk.heute_plus(id, "duell")
		if i == sieger:
			var g: float = fk.preis(3.0 + (stufe if peers[1 - i] == 0 else 2))
			main.money += g
			main._give(id, "melone", 2)
			main._tell(id, "Gewonnen! 2 Melonen und %s." % main.fmt(g))
		else:
			main._give(id, "banane", 1)
			main._tell(id, "Verloren, aber lustig war's. Hier, eine Trost-Banane.")
	d["siege"] = siege
	d["rek"] = rek
	main.prog["duell"] = d
	main._send_team(0, txt)
	if gegen_kasi() and not aufgegeben:
		fk.kasduell.gewertet("duell", float(sieger == 0), float(sieger == 1))
	ende_fx.rpc(sieger)
	if not aufgegeben:
		fk.pech.reinfall(int(peers[1 - sieger]))


func _host_tick(delta: float) -> void:
	acc += delta
	if phase == "warte":
		warte -= delta
		if warte <= 0.0:
			stufe = 1
			_los(art, peers[0], 0)
	if phase != "lauf":
		if phase == "warte" and acc > 0.5:
			acc = 0.0
			if not fk.steht_bei(peers[0], node, 9.0):
				_aufgeben(0)
		return
	if peers[1] == 0:  # Hannes schlägt auf jeden Takt, mal besser, mal schlechter
		var s := int(floor(uhr / takt()))
		if s > hannes_schlag and uhr >= 0.0:
			hannes_schlag = s
			zug(1, (lerpf(0.2, 0.85, fk.kasduell.staerke()) if gegen_kasi() else float(HANNES[stufe][1])) + randf_range(-0.28, 0.28))
	if acc > 0.5:
		acc = 0.0
		for i in 2:
			if phase == "lauf" and peers[i] != 0 and not fk.steht_bei(peers[i], node, 9.0):
				_aufgeben(i)
		if phase == "lauf" and uhr > LAUF_MAX:
			_ende(0 if fort[0] >= fort[1] else 1, false)


# ---------------------------------------------------------------- Alle Rechner

@rpc("authority", "call_local", "reliable")
func stand_fx(ph: String, a: String, p1: int, p2: int, n1: String, n2: String) -> void:
	phase = ph
	art = a
	peers = [p1, p2]
	namen = [n1, n2]
	fort = [0.0, 0.0]
	uhr = -VORLAUF
	schlag_alt = -99
	mein_schlag = -99
	mein_n = 0
	if ph in ["warte", "lauf"]:
		_hinstellen()
	if headless or node == null:
		return
	_neu_aufbauen()
	if ph == "lauf":
		main.play_sfx("glocke", node.global_position + Vector3(0, 2, 0), -2.0)
	main.overlay_auffrischen()


## Host: wer dazukommt, sieht das laufende Duell oder wer auf einen Gegner wartet
func fuer_neue(id: int) -> void:
	if phase in ["warte", "lauf"]:
		stand_fx.rpc_id(id, phase, art, peers[0], peers[1], namen[0], namen[1])
		weiter_fx.rpc_id(id, uhr, fort)


@rpc("authority", "reliable")
func weiter_fx(u: float, f: Array) -> void:
	uhr = u
	fort = f


## Kämpfer an ihren Bock stellen, Blick auf den Schnitt
func _hinstellen() -> void:
	var s := peers.find(main._my_id())
	var lp = main.local_player
	if s < 0 or lp == null or node == null:
		return
	if main.overlay_kind == "fk_Duell":
		main.open_overlay("")
	lp.global_position = steh_platz(s)
	var zu: Vector3 = node.global_basis * Vector3(0, 0, 1)
	lp.yaw = atan2(-zu.x, -zu.z)
	lp.pitch = -0.28 if lp.first_person else lp.pitch
	lp.velocity = Vector3.ZERO


func steh_platz(s: int) -> Vector3:
	return node.global_transform * Vector3(X[s] + SCHNITT * 0.8, 0.05, STEH)


@rpc("authority", "call_local", "reliable")
func zug_fx(seite: int, q: float, neu: float) -> void:
	fort[seite] = neu
	if headless or seiten.is_empty():
		return
	var s: Dictionary = seiten[seite]
	s.zug = -float(s.zug)
	s.zug_t = 0.0
	var p: Vector3 = (s.bock as Node3D).global_transform * Vector3(SCHNITT, STAMM_Y + 0.25 - neu * 0.45, 0)
	main.play_sfx("saege_zug" if art == "saegen" else "chop", p, -5.0 + q * 3.0, 0.9 + q * 0.2)
	main.chips(p, Color(0.88, 0.72, 0.45), 4 + int(q * 8))
	if peers[seite] == main._my_id():
		var t := "Genau im Takt!" if q > 0.85 else ("Gut!" if q > 0.45 else "Daneben!")
		main.float_text(p + Vector3(0, 0.45, 0), t, Color(0.6, 1, 0.5) if q > 0.85 else (Color(1, 0.9, 0.5) if q > 0.45 else Color(1, 0.6, 0.5)), 46)


@rpc("authority", "call_local", "reliable")
func ende_fx(sieger: int) -> void:
	phase = "ende"
	get_tree().create_timer(4.5).timeout.connect(func():
		if phase == "ende":
			phase = ""
			peers = [0, 0]
			if not headless and node:
				_neu_aufbauen()
				main.overlay_auffrischen())
	if headless or seiten.is_empty():
		return
	var s: Dictionary = seiten[sieger]
	var sch: Node3D = s.scheibe
	(s.kern as Node3D).visible = false
	var tw := sch.create_tween()  # Scheibe fällt ab und rollt nach vorn
	tw.tween_property(sch, "position:y", STAMM_R, 0.3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_property(sch, "position:z", -0.95, 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(sch, "rotation:x", -3.6, 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	main.play_sfx("plumps", sch.global_position, -9.0, 0.8)
	var kopf := kopf_pos(sieger)
	main.confetti_at(kopf + Vector3(0, 0.8, 0))
	main.play_sfx("fanfare", kopf, -2.0)
	var p = main._player(peers[sieger]) if peers[sieger] != 0 else null
	if p:
		p.cheer()
	var arm := kopf_pos(1 - sieger)  # Verlierer: Sägespäne-Dusche
	for i in 5:
		get_tree().create_timer(0.5 + i * 0.12).timeout.connect(func(): main.chips(arm + Vector3(0, 0.9, 0), Color(0.92, 0.78, 0.5), 14))
	get_tree().create_timer(0.7).timeout.connect(func():
		main.play_sfx("raschel", arm, -2.0)
		main.float_text(arm + Vector3(0, 0.7, 0), "Hatschi!", Color(1, 0.9, 0.6), 50))


func kopf_pos(seite: int) -> Vector3:
	var p = main._player(peers[seite]) if peers[seite] != 0 else null
	return (p.global_position if p else node.global_transform * Vector3(X[seite] + 0.4, 0, STEH)) + Vector3(0, 1.7, 0)


# ---------------------------------------------------------------- Bauen

func bauen() -> void:
	node = Node3D.new()
	node.name = "DuellPlatz"
	main.add_child(node)
	fk.teil(node, "spassviertel", "DuellTor", Vector3(0, 0, TOR_Z))
	pendel = fk.teil(node, GLB, "DuellPendel", Vector3(0, 3.18, TOR_Z))
	schild = fk.schild(node, "", Vector3(0, 3.3, TOR_Z - 0.2), 30, Color(0.3, 0.17, 0.07))
	for i in 2:
		var b := Node3D.new()
		b.position = Vector3(X[i], 0, 0)
		node.add_child(b)
		fk.teil(b, "spassviertel", "DuellBock", Vector3.ZERO)
		var s := {"bock": b, "zug": 1.0, "zug_t": 9.0}
		var lang: MeshInstance3D = fk.rolle(b, STAMM_R, 1.5, Vector3(SCHNITT - 0.775, STAMM_Y, 0), Color.WHITE, 9, Vector3(0, 0, PI / 2))
		s["kern"] = fk.rolle(b, STAMM_R - 0.004, 0.05, Vector3(SCHNITT, STAMM_Y, 0), Color.WHITE, 9, Vector3(0, 0, PI / 2))
		s["scheibe"] = Node3D.new()
		b.add_child(s.scheibe)
		var sch: MeshInstance3D = fk.rolle(s.scheibe, STAMM_R, 0.26, Vector3.ZERO, Color.WHITE, 9, Vector3(0, 0, PI / 2))
		for m in [lang, s.kern, sch]:
			m.material_override = main.log_mat_z(2)
			m.set_meta("eigen", true)
		s["saege"] = fk.teil(b, "helfer2", "Bogensaege", Vector3(SCHNITT, STAMM_Y + STAMM_R, 0))
		s["axt"] = Node3D.new()
		b.add_child(s.axt)
		fk.teil(s.axt, "aexte", "SAxt4", Vector3.ZERO, PI)
		s["marke"] = fk.teil(node, GLB, "DuellMarke", Vector3(1.62 * signf(X[i]), 0.45, TOR_Z))
		s["name"] = fk.schild(node, "", Vector3(1.62 * signf(X[i]), 3.08, TOR_Z - 0.07), 26, Color(1, 0.94, 0.8))
		seiten.append(s)
	fk.teil(node, GLB, "Trommel", Vector3(0, 0, 0.35))
	affe = Figuren.bauen(main, node, "affe", Vector3(0, 0, 0.95), 0.0)
	for a in ["arm_l", "arm_r"]:
		var st: MeshInstance3D = fk.teil(node, GLB, "ISchlegel", Vector3.ZERO)
		node.remove_child(st)
		Figuren.in_hand(affe, a, st, Vector3(0, 0.05, 0), Vector3(PI, 0, 0))
	hannes = Figuren.bauen(main, node, "holz", Vector3(X[1] + 0.4, 0, STEH), PI, 5)
	hannes["blase"] = fk.blase(hannes.n, 2.5)
	fk.kollision(node, [[Vector3(1.9, 1.25, 0.7), Vector3(X[0] - 0.05, 0.62, 0)], [Vector3(1.9, 1.25, 0.7), Vector3(X[1] - 0.05, 0.62, 0)],
		[Vector3(0.7, 1.4, 1.1), Vector3(0, 0.7, 0.65)], [Vector3(0.9, 3.0, 0.3), Vector3(1.4, 1.5, TOR_Z)], [Vector3(0.9, 3.0, 0.3), Vector3(-1.4, 1.5, TOR_Z)]])
	_neu_aufbauen()
	fk.verstecken(self)


func _neu_aufbauen() -> void:
	for i in 2:
		var s: Dictionary = seiten[i]
		(s.kern as Node3D).visible = true
		(s.scheibe as Node3D).position = Vector3(SCHNITT + 0.155, STAMM_Y, 0)
		(s.scheibe as Node3D).rotation = Vector3.ZERO
		(s.saege as Node3D).visible = art == "saegen"
		(s.axt as Node3D).visible = art == "hacken"
		s.zug_t = 9.0
		(s.name as Label3D).text = str(namen[i])
	_schnitt_zeigen(0)
	_schnitt_zeigen(1)


## Kerbe: der dünne Mittelteil wird von oben her kleiner
func _schnitt_zeigen(i: int) -> void:
	var k: Node3D = seiten[i].kern
	var p: float = fort[i]
	k.scale.x = maxf(0.02, 1.0 - p)
	k.position.y = STAMM_Y - p * STAMM_R
	(seiten[i].marke as Node3D).position.y = lerpf((seiten[i].marke as Node3D).position.y, 0.45 + p * 2.2, 0.15)


# ---------------------------------------------------------------- Ablauf

func _process(delta: float) -> void:
	if node == null or not main.in_game:
		return
	fk.setzen(self, 15.3)
	if phase == "lauf":
		uhr += delta
	if multiplayer.is_server():
		_host_tick(delta)
	var ich := meine_seite()
	if ich >= 0 and main.local_player:  # am Bock stehen bleiben
		var lp = main.local_player
		var soll := steh_platz(ich)
		if main._flat(lp.global_position).distance_to(main._flat(soll)) < 3.0:
			lp.global_position = Vector3(soll.x, lp.global_position.y, soll.z)
			lp.velocity.x = 0.0
			lp.velocity.z = 0.0
	if headless or not node.visible or (phase == "" and not fk.nah(node, 45.0)):
		return
	_bild(delta)


func _bild(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	var tk := takt()
	# Trommel und Pendel: Umkehrpunkt des Pendels = Trommelschlag = richtiger Moment
	if phase == "lauf":
		var b := uhr / tk
		pendel.rotation.z = 0.5 * cos(b * PI)
		var n := int(floor(b + 0.02))
		if n != schlag_alt:
			schlag_alt = n
			main.play_sfx("bongo", node.global_transform * Vector3(0, 0.7, 0.35), 1.0, 1.5 if n % 4 == 0 else 1.2)
			if n < 0 and ich_dabei():
				main.float_text(node.global_transform * Vector3(0, 2.2, 0.2), str(-n), Color(1, 0.9, 0.5), 90)
		var f: float = b - floor(b)
		var hoch: float = sin(f * PI)
		(affe.arm_l as Node3D).rotation.x = 0.75 + (hoch * 1.1 if n % 2 == 0 else 0.35)
		(affe.arm_r as Node3D).rotation.x = 0.75 + (hoch * 1.1 if n % 2 != 0 else 0.35)
		(affe.k as Node3D).position.y = 0.05 * hoch
		schild.text = "%s  %.1f" % [ARTEN[art].name.to_upper(), maxf(0.0, uhr)]
	else:
		pendel.rotation.z = lerpf(pendel.rotation.z, sin(t * 1.1) * 0.06, minf(1.0, delta * 3.0))
		(affe.arm_l as Node3D).rotation.x = 0.7 + sin(t * 1.3) * 0.1
		(affe.arm_r as Node3D).rotation.x = 0.7 - sin(t * 1.3) * 0.1
		(affe.kopf as Node3D).rotation.y = sin(t * 0.7) * 0.4
		schild.text = "HOLZFÄLLER-DUELL"
	for i in 2:
		_schnitt_zeigen(i)
		_werkzeug(i, delta)
	_hannes_bild(t)


func ich_dabei() -> bool:
	return main._my_id() in peers


## Säge zieht bei jedem Zug auf die andere Seite, die Axt holt aus und schlägt; die Arme gehen mit
func _werkzeug(i: int, delta: float) -> void:
	var s: Dictionary = seiten[i]
	s.zug_t = float(s.zug_t) + delta
	var u := clampf(float(s.zug_t) / 0.3, 0.0, 1.0)
	var tief: float = float(fort[i]) * STAMM_R * 2.0
	var arm := 0.0
	if art == "saegen":
		var ziel: float = float(s.zug) * 0.24
		var sg: Node3D = s.saege
		sg.position = Vector3(SCHNITT, STAMM_Y + STAMM_R - tief + 0.06, lerpf(sg.position.z, ziel if phase == "lauf" else 0.0, minf(1.0, delta * 12.0)))
		arm = 1.15 + sg.position.z * 1.6
	else:
		var a: Node3D = s.axt
		var w := 1.62 - 1.25 * sin(clampf((float(s.zug_t) - 0.12) / (takt() * 0.8), 0.0, 1.0) * PI) if phase == "lauf" else 1.62
		a.position = Vector3(SCHNITT, STAMM_Y + STAMM_R + 0.16 - tief, -0.82)
		a.rotation.x = w
		arm = 2.6 - w
	if phase != "lauf" or u < 0.0:
		return
	var fig = null
	if peers[i] == 0:
		fig = [kasi.arm_l, kasi.arm_r] if gegen_kasi() and not kasi.is_empty() else [hannes.arm_l, hannes.arm_r]
	else:
		var p = main._player(peers[i])
		if p and "arm_r" in p:
			fig = [p.arm_l, p.arm_r]
	if fig:
		(fig[0] as Node3D).rotation.x = arm - 0.1
		(fig[1] as Node3D).rotation.x = arm + 0.1


func _hannes_bild(t: float) -> void:
	var k := gegen_kasi()
	if k and kasi.is_empty():
		kasi = fk.rivale.figur_bauen(node, Vector3(X[1] + 0.45, 0, STEH), PI)
	if not kasi.is_empty():
		kasi.n.visible = k
		kasi.k.position.y = absf(sin(t * 8.0)) * 0.12 if phase == "ende" and fort[1] >= 1.0 else 0.0
	var dran: bool = not k and not fk.kasduell.im("duell") and (phase == "" or peers[1] == 0)
	var h: Node3D = hannes.n
	h.position = Vector3(X[1] + 0.45, 0, STEH) if dran else Vector3(-3.2, 0, 0.9)  # spielt ein Freund, schaut Hannes von der Seite zu
	h.rotation.y = PI if phase in ["lauf", "ende"] and dran else (0.0 if dran else -1.9)
	if phase != "lauf" or not dran:
		var lp = main.local_player
		var nah: bool = phase == "" and lp and fk.nah(node, 9.0)
		(hannes.arm_r as Node3D).rotation.x = 2.7 + sin(t * 7.0) * 0.3 if nah and fmod(t, 9.0) < 2.5 else sin(t * 1.4) * 0.08
		(hannes.arm_l as Node3D).rotation.x = -sin(t * 1.4) * 0.08
		(hannes.blase as Label3D).visible = nah and fmod(t, 18.0) < 4.0 and offen()
		if (hannes.blase as Label3D).visible:
			(hannes.blase as Label3D).text = ["Na, traust du dich?", "Ich säge schneller als mein Schatten!", "Immer schön auf die Trommel hören."][int(t / 18.0) % 3]
	else:
		(hannes.blase as Label3D).visible = false
	(hannes.k as Node3D).position.y = absf(sin(t * 8.0)) * 0.12 if phase == "ende" and fort[1] >= 1.0 and dran else 0.0


## Schlag mit [E] oder Linksklick: hier abgefangen, damit er sofort zählt
func _input(event: InputEvent) -> void:
	if phase != "lauf" or main.overlay_kind != "" or meine_seite() < 0 or not event.is_pressed() or event.is_echo():
		return
	if event.is_action("interact") or event.is_action("chop"):
		get_viewport().set_input_as_handled()
		schlagen()


func schlagen() -> void:
	if uhr < -takt() * 0.5:
		return
	var n := roundi(uhr / takt())
	if n == mein_schlag:
		return  # pro Trommelschlag zählt nur einer
	mein_schlag = n
	req_zug.rpc_id(1, guete(uhr, takt()))


# ---------------------------------------------------------------- Ziel, Fenster

func target(_pos: Vector3) -> Array:
	if node == null or not node.visible:
		return []
	if phase == "lauf" and meine_seite() >= 0:
		return ["takt"]
	for p in [Vector3(X[0], 1.0, 0), Vector3(X[1], 1.0, 0), Vector3(0, 1.0, 0.6), Vector3(X[1] + 0.4, 1.3, STEH)]:
		if fk.schaut(node.global_transform * p, 4.8, 0.88):
			return ["platz"]
	return []


func prompt(t: Array) -> String:
	if t[0] == "takt":
		return "[E] genau auf den Trommelschlag! (%s)" % ARTEN[art].name
	if not offen():
		return "Holzfäller-Duell: ab Zone %d" % AB_ZONE
	if phase == "warte":
		return "Warte auf einen Gegner ... [E] doch nicht" if meine_seite() >= 0 else "[E] Gegen %s antreten!" % namen[0]
	return "[E] Holzfäller-Duell" if phase == "" else "Duell läuft: %s gegen %s" % [namen[0], namen[1]]


func use(t: Array) -> void:
	if t[0] == "takt":
		schlagen()
	elif not offen():
		return
	elif phase == "warte":
		if meine_seite() >= 0:
			req_ab.rpc_id(1)
		else:
			req_dazu.rpc_id(1)
	elif phase == "":
		fk.oeffnen(self)


func fill() -> void:
	var g: Node = main.guistil
	var body: VBoxContainer = main.overlay_body
	main.overlay_title.text = "HOLZFÄLLER-DUELL"
	var arten := ARTEN.keys()
	g.reiter(body, arten.map(func(a): return ARTEN[a].name), arten.find(wahl_art), func(i: int):
		wahl_art = arten[i]
		main._fill_overlay())
	g.hinweis(body, "Sägen: flotter Takt." if wahl_art == "saegen" else "Hacken: langsamer Takt, große Kerben.")
	if fk.kasduell.im("duell"):
		g.kachel(body, "ks_kopf", main.guistil.GOLD, KASI, "Er hat heute die Säge selbst mitgebracht. Wer zuerst zwei Duelle gewinnt, ist besser.", [["Los!", phase == "", func(): req_start.rpc_id(1, wahl_art, 1)]], "card", -1, true)
		return
	for i in 3:
		var st: int = i
		g.kachel(body, "helfer%d" % [2, 0, 5][i], [Color(0.6, 0.85, 0.5), main.guistil.GOLD, Color(0.95, 0.5, 0.35)][i], HANNES[i][0], ["Gähnt noch. Gut zum Üben.", "Ein fairer Gegner.", "Sehr schnell. Sehr zappelig."][i],
			[["Los!", phase == "", func(): req_start.rpc_id(1, wahl_art, st)]], "card", -1, true)
	var freund: bool = main.players_node.get_child_count() > 1
	g.kachel(body, "f_sprechen", Color(0.5, 0.75, 1.0), "Gegen einen Freund", "Er drückt am zweiten Bock [E]." if freund else "Dafür muss ein Freund im Spiel sein.", [["Rufen", phase == "", func(): req_start.rpc_id(1, wahl_art, -1)]] if freund else [], "card" if freund else "card_off", -1, true)
	var d := daten()
	var ra: GridContainer = g.raster(body)
	g.kachel(ra, "item_melone", main.guistil.GOLD, "Der Sieger bekommt", "2 Melonen und etwas Geld. Heute noch %d-mal." % maxi(0, PREIS_MAX - fk.heute_n(main._my_id(), "duell")), [])
	var txt := "Deine Siege: [b]%d[/b]" % int(d.get("siege", {}).get(fk.ich(), 0))
	for a in ARTEN:
		if d.get("rek", {}).has(a):
			txt += "\nRekord %s: [b]%.1f s[/b] von %s" % [ARTEN[a].name, float(d.rek[a][0]), g.roh(str(d.rek[a][1]))]
	g.kachel(ra, "f_pokal", main.guistil.GOLD, "Rekorde", txt, [])


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	for tk in [0.75, 1.05]:
		if guete(tk * 3.0, tk) < 0.99 or guete(tk * 3.5, tk) > 0.01 or guete(tk * 3.0 + 0.15, tk) <= guete(tk * 3.0 + 0.2, tk):
			f.append("duell takt %.2f" % tk)
	var alt_d = main.prog.get("duell")
	var alt_l = main.prog.get("tag_limit")
	var geld: float = main.money
	var inv: Dictionary = main.inv.get(1, {}).duplicate()
	main.prog.erase("duell")
	main.prog.erase("tag_limit")
	stufe = 0
	var stand: Vector3 = main.local_player.global_position if main.local_player else Vector3.ZERO
	stand_fx("lauf", "saegen", 1, 0, "Test", "Hannes")
	uhr = 0.0
	var n := 0
	while phase == "lauf" and n < 60:
		if not zug(0, 1.0) or zug(0, 1.0):  # zweiter Schlag im selben Takt zählt nicht
			f.append("duell doppelschlag")
			break
		n += 1
		uhr += takt()
	if phase != "ende" or n != int(ARTEN.saegen.zuege) or int(daten().siege.get("Test", 0)) != 1 or main.money <= geld or main.hat(1, "melone") < 2:
		f.append("duell sieg %s n=%d %s" % [phase, n, str(daten())])
	phase = "lauf"
	fort = [0.0, 1.0]
	var m1: float = main.money
	_ende(1, false)
	if main.money != m1 or fk.heute_n(1, "duell") != 2:
		f.append("duell verlieren kostet")
	phase = ""
	peers = [0, 0]
	fort = [0.0, 0.0]
	if main.local_player:
		main.local_player.global_position = stand
	main.money = geld
	main.inv[1] = inv
	for z in [["duell", alt_d], ["tag_limit", alt_l]]:
		if z[1] == null:
			main.prog.erase(z[0])
		else:
			main.prog[z[0]] = z[1]
	return f


func innen_check() -> Array:
	return []


func posen() -> void:
	var ma = main
	var n: Node3D = node
	ma.shot_posen.append(["duell", func():
		ma.day_time = 0.5
		ma._pose(n.global_transform * Vector3(0.8, 0.8, -6.6), n.global_transform * Vector3(0, 1.4, 0), -0.02)])
	ma.shot_posen.append(["duell_lauf", func():
		stufe = 1
		peers = [0, 0]
		stand_fx("lauf", "saegen", 0, 0, "Adrian", "Hannes")
		uhr = -0.5
		fort = [0.35, 0.6]
		ma._pose(n.global_transform * Vector3(-4.2, 0.5, -3.6), n.global_transform * Vector3(-1.0, 1.2, 0), -0.05)
		await get_tree().create_timer(1.0).timeout])
	ma.shot_posen.append(["duell_hacken", func():
		stand_fx("lauf", "hacken", 0, 0, "Adrian", "Hannes")
		uhr = -0.5
		fort = [0.5, 0.4]
		await get_tree().create_timer(1.4).timeout])
	ma.shot_posen.append(["duell_ende", func():
		fort = [0.5, 1.0]
		ende_fx(1)
		await get_tree().create_timer(0.2).timeout])
	ma.shot_posen.append(["duell_fenster", func():
		phase = ""
		ma._pose(n.global_transform * Vector3(0.8, 0.8, -6.6), n.global_transform * Vector3(0, 1.4, 0), -0.02)
		fk.zeig_fenster(self)])
