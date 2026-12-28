extends Node
## Update 106 "Helfer aufräumen" (Adrian):
## - "Antreiber" und "Nachtwache" sind raus (alte Spielstände: Geld zurück, migrieren()), dafür das kleine Upgrade "Gute Laune".
## - Namen über Helfern und Bewerbern nur beim Hinschauen oder mit [Alt]; die Laune steht im Gesicht (art/helfer.py).
## - Helfer-Werkplatz im Camp: Sägebock, Bogensäge, Bretter-Stapel. Säger (am Sägebock abgesetzt) sägen dort,
##   tragen Bretter und stapeln sie.
## Helfer-Plan: Nachtschicht, Morgenpost und Offline-Geld sind raus, nachts schlafen alle am Feuer.
## Daten: prog.h2_v (Migration). Zustände der Helfer (workers[k].state): 10 zum Sägebock, 11 sägen, 12 Brett tragen, 13 Brett stapeln.

var main: Node
var headless := DisplayServer.get_name() == "headless"
const GLB := "res://models/helfer2.glb"
const ALT_UPG := {"fleiss": [1000.0, 1.7], "offline": [10000.0, 2.0]}  # Grundpreis, Faktor der entfernten Upgrades
const SAEGE_ZEIT := 5.0
const STAPEL_MAX := 24
const PLATZ := AABB(Vector3(-1.1, 0.05, -1.5), Vector3(4.9, 2.2, 3.0))
const SAEGE_SLOT := [Vector3(0.25, 0, 0.95), Vector3(0.25, 0, -0.95)]
const STAPEL_SLOT := [Vector3(2.3, 0, 0.85), Vector3(2.3, 0, -0.85)]
const STAPEL_POS := Vector3(2.3, 0, 0)
const LATERNE_POS := Vector3(3.3, 0, -0.7)
const LAUNEN := ["froh", "ok", "muede", "grummel"]

var node: Node3D
var saege: MeshInstance3D
var bretter: Array = []
var gezeigt := -1             # so viele Bretter liegen gerade zu sehen auf dem Stapel
var stapel_t := 0.0
var licht: OmniLight3D
var saegt := 0.0
var platz_t := 0.0
var platziert := 0
var acc := 0.0
var t := 0.0
var namen_taste := false


# ================================================================ Laune

func laune(hw: Dictionary) -> String:
	var m := float(hw.get("mood", 100.0))
	if m < 15.0:
		return "grummel"
	if bool(hw.get("tired", false)) or m < 40.0:
		return "muede"
	return "froh" if m >= 75.0 else "ok"


# ================================================================ Migration (Host)

## Alte Spielstände: gekaufte Stufen von "Antreiber" und "Nachtwache" werden erstattet
func migrieren() -> void:
	if int(main.prog.get("h2_v", 0)) >= 1:
		return
	main.prog.h2_v = 1
	var upg: Dictionary = main.prog.get("upg", {})
	var geld := erstattung(upg)
	for k in ALT_UPG:
		upg.erase(k)
		for nm in main.prog.get("upg_von", {}):
			if typeof(main.prog.upg_von[nm]) == TYPE_DICTIONARY:
				main.prog.upg_von[nm].erase(k)
	if geld > 0.0:
		main.money += geld
		main._send_team(0, "Antreiber und Nachtwache gibt es nicht mehr: %s Geld zurück." % main.fmt(geld))


func erstattung(upg: Dictionary) -> float:
	var geld := 0.0
	for k in ALT_UPG:
		for j in int(upg.get(k, 0)):
			geld += float(ALT_UPG[k][0]) * pow(float(ALT_UPG[k][1]), j)
	return geld


# ================================================================ Namen nur beim Hinschauen, Laune im Gesicht

func _schaut(pos: Vector3, reich: float, dot := 0.96) -> bool:
	var lp = main.local_player
	if lp == null or lp.cam == null:
		return false
	if lp.global_position.distance_to(pos) > reich:
		return false
	return main.interact.blick(pos, self) > dot


## Schild zeigen? Hinschauen (bis 10 m) oder [Alt] halten (bis 35 m)
func zeig(pos: Vector3) -> bool:
	if namen_taste and main.local_player and main.local_player.global_position.distance_to(pos) < 35.0:
		return true
	return _schaut(pos, 10.0)


## aus main._make_helper: Gesicht an die Figur
func gesicht_dran(n: Node3D, kind: int) -> void:
	var name := "Gesicht%d_froh" % kind
	if not main._glb_cache.get("res://models/helfer.glb", {}).has(name):
		return
	var g := MeshInstance3D.new()
	g.name = "gesicht"
	g.mesh = main.glb_mesh("res://models/helfer.glb", name)
	g.set_meta("l", "froh")
	n.add_child(g)


func gesicht(n: Node3D, kind: int, l: String) -> void:
	var g := n.get_node_or_null("gesicht") as MeshInstance3D
	if g == null or str(g.get_meta("l", "")) == l:
		return
	var name := "Gesicht%d_%s" % [kind, l]
	if main._glb_cache.get("res://models/helfer.glb", {}).has(name):
		g.mesh = main.glb_mesh("res://models/helfer.glb", name)
		g.set_meta("l", l)


# ================================================================ Werkplatz im Camp (Welt)

func bauen() -> void:
	if node:
		node.queue_free()
	node = Node3D.new()
	node.name = "HelferWerkplatz"
	main.add_child(node)
	_teil("Saegebock", Vector3.ZERO)
	var dach := MeshInstance3D.new()  # Update 149: Sonnensegel mit Riesen-Säge
	dach.mesh = main.glb_mesh("res://models/helferhof.glb", "WerkplatzSegel")
	node.add_child(dach)
	saege = _teil("Bogensaege", Vector3(0.25, 1.06, 0))
	_teil("Stapelbett", STAPEL_POS)
	_teil("Laterne", LATERNE_POS)
	bretter.clear()
	gezeigt = -1
	for i in STAPEL_MAX:
		var b := _teil("Brett", STAPEL_POS + Vector3(0, 0.155 + float(i / 3) * 0.075, (float(i % 3) - 1.0) * 0.28))
		bretter.append(b)
	licht = OmniLight3D.new()
	licht.light_color = Color(1.0, 0.7, 0.35)
	licht.omni_range = 7.0
	licht.light_energy = 1.4
	licht.position = LATERNE_POS + Vector3(0.4, 1.6, 0)
	licht.visible = false
	node.add_child(licht)
	for p in [[Vector3(0, 0.6, 0), Vector3(1.7, 1.2, 0.7)], [STAPEL_POS + Vector3(0, 0.3, 0), Vector3(1.2, 0.6, 0.9)], [LATERNE_POS, Vector3(0.2, 4.0, 0.2)]]:
		var bd := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = p[1]
		cs.shape = bs
		cs.position = p[0]
		bd.add_child(cs)
		node.add_child(bd)
	_stapel_zeigen()
	_platz()


func _teil(name: String, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(GLB, name)
	mi.position = pos
	node.add_child(mi)
	return mi


## Nichts darf ineinander stecken: freie Seite rund um den Helfer-Markt suchen, die zum Camp zeigt zuerst
func _platz() -> void:
	var st: Node3D = main.station_nodes.get("huette")
	if st == null or node == null or main.stationen == null:
		return
	if main.lager_platz(node, PLATZ):  # Update 132: fester Platz im Lagerplan
		if multiplayer.is_server():
			main.prog.h2_platz = [node.global_position.x, node.global_position.z, node.rotation.y]
		return
	var alle: Array = main.find_children("*", "MeshInstance3D", true, false)
	var o: Vector3 = main._flat(st.global_position)
	var zum_camp: Vector3 = main._flat(-st.global_basis.z).normalized()
	var best := 9999
	var wahl := []
	for abst in [7.0, 9.0, 11.5, 14.0]:
		for i in 12:
			var a := (i / 2) * 0.45 * (1 if i % 2 == 0 else -1)
			var gp: Vector3 = o + zum_camp.rotated(Vector3.UP, a) * abst
			gp.y = st.global_position.y
			node.global_position = gp
			node.rotation = Vector3(0, atan2(zum_camp.x, zum_camp.z) + a + PI / 2, 0)
			var n: int = main.stationen._treffer(node, alle, PLATZ).size()
			if n < best:
				best = n
				wahl = [gp, node.rotation.y]
			if n == 0:
				break
		if best == 0:
			break
	if not wahl.is_empty():
		node.global_position = wahl[0]
		node.rotation.y = wahl[1]
	if multiplayer.is_server():  # Clients nehmen den Platz vom Host (dort laufen die Helfer)
		main.prog.h2_platz = [node.global_position.x, node.global_position.z, node.rotation.y]


func _wp(lokal: Vector3) -> Vector3:
	return main._flat(node.global_transform * lokal)


## Bretter auf dem Stapel (prog.bretter): der Säger und wer selbst sägt füllen ihn, verbaut werden sie auf den Bauplätzen (bretter.gd)
func stapel() -> int:
	return maxi(0, int(main.prog.get("bretter", 0)))


func stapel_ort() -> Vector3:
	return node.global_transform * STAPEL_POS


## Jedes fertige Bauwerk aus Brettern macht den Ausbau billiger
func rabatt() -> float:
	return 1.0 - main.funktionen.bretter.rabatt()


func rabatt_satz() -> String:
	var n := roundi(main.funktionen.bretter.rabatt() * 100.0)
	return "\n" + main.tr("Durch eure Bauwerke aus Brettern %d %% billiger.") % n if n > 0 else ""


## Der Stapel wächst und schrumpft Brett für Brett
func _stapel_zeigen() -> void:
	var soll := mini(stapel(), bretter.size())
	if gezeigt == soll:
		return
	gezeigt += signi(soll - gezeigt) if gezeigt >= 0 else soll + 1
	for i in bretter.size():
		(bretter[i] as Node3D).visible = i < gezeigt


## Prüf-Hilfe (--u106check): steckt etwas Fremdes im Werkplatz oder im Zettel?
func pruef() -> Array:
	if node == null:
		return []
	var out := []
	for z in main.stationen._treffer(node, main.find_children("*", "MeshInstance3D", true, false), PLATZ):
		var helfer := false
		for v in main.worker_vis:
			if v.node == z or v.node.is_ancestor_of(z):
				helfer = true
		if not helfer:
			out.append(z)
	return out


# ================================================================ Arbeit am Werkplatz (Host, aus main._workers_tick)

func _freier_slot(k: int) -> int:
	var belegt := {}
	for j in main.workers.size():
		var o: Dictionary = main.workers[j]
		if j != k and int(o.state) >= 10 and int(o.state) <= 13:
			belegt[int(o.get("slot", 0))] = true
	for s in SAEGE_SLOT.size():
		if not belegt.has(s):
			return s
	return -1


## true = dieser Helfer arbeitet gerade am Werkplatz (main überspringt die Wald-Logik)
func tick(k: int, w: Dictionary, hw: Dictionary, delta: float) -> bool:
	if node == null:
		return false
	var st := int(w.state)
	if st == 0 and main.hw_job(hw) == "saeger":  # Helfer-Plan: nur wer am Sägebock sitzt, sägt hier
		var s := _freier_slot(k)
		if s >= 0:
			w.slot = s
			w.state = 10
			w.t = 0.0
			st = 10
	if st < 10 or st > 13:
		return false
	if main._hw_wants_rest(hw):
		w.state = 5
		return false
	var sl := int(w.get("slot", 0))
	match st:
		10:
			if main._worker_walk(w, _wp(SAEGE_SLOT[sl]), delta):
				w.state = 11
				w.t = 0.0
		11:
			var zu: Vector3 = _wp(Vector3(0.25, 0, 0)) - main._flat(w.pos)
			w.yaw = atan2(-zu.x, -zu.z)
			w.t += delta * main.hw_speed(hw)
			if w.t >= SAEGE_ZEIT:
				w.state = 12
		12:
			if main._worker_walk(w, _wp(STAPEL_SLOT[sl]), delta):
				w.state = 13
				w.t = 0.0
		13:
			var zu2: Vector3 = _wp(STAPEL_POS) - main._flat(w.pos)
			w.yaw = atan2(-zu2.x, -zu2.z)
			w.t += delta
			if w.t >= 0.8:
				main._hw_work(k, hw)  # Bretter bringen kein Geld (Helfer-Plan): damit baut man (bretter.gd)
				if stapel() < STAPEL_MAX:
					main.prog["bretter"] = stapel() + 1
					main.sync_prog.rpc(main.prog)
				w.state = 0
				w.t = 0.0
	return true


# ================================================================ Alle: Bild der Helfer (aus main._workers_visual)

func visual(vi: int, v: Dictionary, n: Node3D, delta: float) -> void:
	v.lb.visible = zeig(n.global_position + Vector3(0, 2.0, 0))
	v.ft = float(v.get("ft", 0.0)) - delta
	var hw: Array = main.prog.get("hw", [])
	if float(v.ft) <= 0.0 and vi < hw.size():
		v.ft = 1.0
		gesicht(n, int(v.kind), laune(hw[vi]))
	var st := int(v.state)
	var br: MeshInstance3D = v.get("brett")
	if st < 10 or st > 13:
		if br:
			br.visible = false
		return
	if br == null:
		br = MeshInstance3D.new()
		br.mesh = main.glb_mesh(GLB, "Brett")
		br.position = Vector3(0, 1.05, -0.4)
		n.add_child(br)
		v.brett = br
	br.visible = st == 12
	match st:
		10, 12:
			n.position.y = absf(sin(v.t)) * 0.12
			if v.arm:
				v.arm.rotation.x = -1.1 if st == 12 else sin(v.t) * 0.4
		11:
			saegt = 0.3
			n.position.y = 0.0
			if v.arm:
				v.arm.rotation.x = -0.9 + sin(v.t * 1.3) * 0.45
			v["saege_t"] = float(v.get("saege_t", 0.0)) - delta
			if v.saege_t <= 0.0 and not headless and main.local_player and main.local_player.global_position.distance_to(n.global_position) < 18.0:
				v.saege_t = randf_range(1.5, 2.4)
				main.play_sfx("ritsch", n.global_position + Vector3(0, 0.9, 0), -14.0, randf_range(0.85, 1.05))
			if not headless and randf() < delta * 4.0 and main.local_player and main.local_player.global_position.distance_to(n.global_position) < 20.0:
				main.chips(node.global_transform * Vector3(0.25, 0.85, 0), Color(0.9, 0.75, 0.5), 3)
		13:
			n.position.y = -0.1
			if v.arm:
				v.arm.rotation.x = 0.4


# ================================================================ Takt

func _process(delta: float) -> void:
	if main == null or not main.in_game:
		return
	t += delta
	namen_taste = InputMap.has_action("namen") and Input.is_action_pressed("namen")
	if node:
		platz_t += delta
		if (platziert == 0 and platz_t > 0.3) or (platziert == 1 and platz_t > 4.0):
			platziert += 1
			_platz()
		stapel_t -= delta
		if stapel_t <= 0.0:
			stapel_t = 0.07
			_stapel_zeigen()
		saegt -= delta
		if saege:
			saege.position.z = sin(t * 9.0) * 0.22 if saegt > 0.0 else 0.0
	acc -= delta
	if acc > 0.0:
		return
	acc = 0.5
	if multiplayer.is_server():
		migrieren()
	else:
		var pl = main.prog.get("h2_platz")
		if node and typeof(pl) == TYPE_ARRAY and pl.size() == 3:
			node.global_position = Vector3(float(pl[0]), node.global_position.y, float(pl[1]))
			node.rotation.y = float(pl[2])
	if licht:
		licht.visible = main.is_night() and not headless
