extends Node
## Update 105 zentraler Holzhof (Frage 9 C): ein umzäunter Hof neben der Sägemühle, in dem ALLES Holz ankommt.
## Jeder Verkaufsweg (Rucksack, Laster, Schubkarre, Fließband, Wackel-Turm, Riesenstamm, Helfer) ruft ankunft():
## - Hebel am Tor: VERKAUFEN (Geld) oder EINLAGERN (Stämme gehen ins Holzlager, bis es voll ist).
## - Vielfalt-Bonus: jeder weitere Weg, der in den letzten 5 Minuten geliefert hat, gibt +5 % (max +30 %).
## - Man sieht es: Stämme fliegen in den Hof, der Stapel wächst, die Säge zersägt ihn, die Waage schlägt aus,
##   die Tafel zeigt, was heute über welchen Weg kam.
## Daten: main.prog.hof {tag, wege {quelle: [holz, geld]}, zuletzt {quelle: unix}, lager: bool}. Modell: art/holzhof.py.

var main: Node
var headless := DisplayServer.get_name() == "headless"
const GLB := "res://models/holzhof.glb"
const PLATZ := AABB(Vector3(-4.4, 0.1, -3.6), Vector3(8.8, 3.6, 7.0))
const WEGE := {"rucksack": "Rucksack", "laster": "Laster", "karre": "Schubkarre", "band": "Fließband", "turm": "Holzturm", "riese": "Riesenstamm", "helfer": "Helfer", "posten": "Außenposten", "bahn": "Waldbahn"}
const VIELFALT_ZEIT := 300.0
const VIELFALT_PRO := 0.05
const STAPEL_MAX := 10
const HEBEL := Vector3(-1.0, 0.82, -2.2)
const SAEGE := Vector3(2.5, 1.1, 1.9)
const ZIFFER := Vector3(3.5, 1.85, -1.2)

var node: Node3D
var blatt: Node3D
var zeiger: Node3D
var arm: Node3D
var tafel: Label3D
var stapel_nodes: Array = []
var stapel := 0          # nur Anzeige, jeder Client zählt selbst
var saege_t := 0.0
var dreh := 0.0          # Sägeblatt-Tempo
var zeiger_ziel := 0.0
var sig := ""
var platz_t := 0.0
var platziert := 0
var sync_t := 0.0
var dirty := false


func hof() -> Dictionary:
	var h: Dictionary = main.prog.get("hof", {})
	if str(h.get("tag", "")) != Time.get_date_string_from_system():
		h = {"tag": Time.get_date_string_from_system(), "wege": {}, "zuletzt": h.get("zuletzt", {}), "lager": bool(h.get("lager", false))}
		main.prog["hof"] = h
	return h


func lager_an() -> bool:
	return bool(main.prog.get("hof", {}).get("lager", false))


## Wie viele verschiedene Wege in den letzten 5 Minuten geliefert haben
func vielfalt() -> int:
	var jetzt: float = main.zeit()
	var n := 0
	var z: Dictionary = main.prog.get("hof", {}).get("zuletzt", {})
	for q in z:
		if jetzt - float(z[q]) < VIELFALT_ZEIT:
			n += 1
	return n


func vielfalt_mult() -> float:
	return 1.0 + VIELFALT_PRO * clampi(vielfalt() - 1, 0, 6)


## Server: Holz kommt im Hof an. Gibt das Geld zurück, das wirklich ausgezahlt wird (der Aufrufer bucht es).
## n = Stämme, geld = Wert beim Verkaufen (schon mit sell_mult), von = wo das Holz herkommt (für die Flug-Animation).
func ankunft(s: int, n: int, geld: float, quelle: String, von: Vector3) -> float:
	if not multiplayer.is_server() or n <= 0:
		return geld
	var h := hof()
	h.zuletzt[quelle] = main.zeit()
	var rein := 0
	if bool(h.lager) and quelle != "riese":  # Riesenstämme passen in kein Regal: die werden immer verkauft
		rein = n
	elif quelle == "helfer":
		rein = main.funktionen.lagerhaus.anteil(n)  # Update 203
	rein = clampi(main.wood_cap() - main.wood_store, 0, rein)
	if rein > 0:
		main.wood_store += rein
		main._fill_racks()
		if quelle != "band" and quelle != "helfer":
			main._tell(s, "Holzhof: %d Stämme eingelagert (Holzlager %d / %d). Der Hebel am Tor steht auf EINLAGERN." % [rein, main.wood_store, main.wood_cap()])
	var bezahlt: float = geld * float(n - rein) / float(n) * vielfalt_mult()
	if main.welt6 and n > rein:
		bezahlt *= main.welt6.spiel.windrad_mult()  # Update 115: Windrad an der Mühle bei Böen
	var w: Array = h.wege.get(quelle, [0, 0.0])
	h.wege[quelle] = [int(w[0]) + n, float(w[1]) + bezahlt]
	dirty = true
	ankunft_fx.rpc(von, mini(n, 6), bezahlt, rein)
	if quelle == "helfer":
		main.helfer_geld += bezahlt
	return bezahlt


@rpc("authority", "call_local", "unreliable")
func ankunft_fx(von: Vector3, n: int, geld: float, rein: int) -> void:
	if headless or node == null or main.local_player == null:
		return
	if minf(main.local_player.global_position.distance_to(node.global_position), main.local_player.global_position.distance_to(main.station_pos.get("truhe", von))) > 70.0:
		stapel = mini(STAPEL_MAX, stapel + n)
		return
	zeiger_ziel = clampf(log(geld + 1.0) / log(10.0) / 7.0, 0.08, 1.0)
	var am_lager: bool = main._flat(von).distance_to(main._flat(main.station_pos.get("truhe", von))) < 8.0
	if not am_lager and main._flat(von).distance_to(main._flat(node.global_position)) > 35.0:
		von = node.global_transform * Vector3(0, 4.0, -7.0)  # von weit weg: kommt durchs Tor
	for i in n:
		var l := MeshInstance3D.new()
		l.mesh = main.log_mesh
		l.material_override = main.log_mat
		main.add_child(l)
		l.global_position = von + Vector3(0, 1.0, 0)
		l.rotation = Vector3(0, randf() * TAU, PI / 2)
		var ziel: Vector3 = node.global_transform * Vector3(-2.35, 1.6, 1.75)
		if rein > 0:  # eingelagert: fliegt nur übers Tor und weiter zum Holzlager
			ziel = main.station_pos.get("truhe", ziel) + Vector3(0, 1.5, 0)
		var a: Vector3 = l.global_position
		var mitte: Vector3 = (a + ziel) * 0.5 + Vector3(0, 4.0, 0)
		var tw := l.create_tween()
		tw.tween_interval(i * 0.15)
		tw.tween_method(func(t: float):
			l.global_position = a.lerp(mitte, t).lerp(mitte.lerp(ziel, t), t)
			l.rotation.y += 0.15, 0.0, 1.0, 0.9)
		tw.tween_callback(func():
			l.queue_free()
			if rein <= 0:
				stapel = mini(STAPEL_MAX, stapel + 1)
				main.play_sfx("kiste", ziel, -12.0, 0.8 + randf() * 0.3))
	if rein > 0:
		main.float_text(main.station_pos.truhe + Vector3(0, 3.2, -1.4) if am_lager else node.global_position + Vector3(0, 3.8, 0), "+%d ins Lager" % rein, Color(0.5, 0.75, 1.0), 70)


func bauen() -> void:
	node = Node3D.new()
	node.name = "Holzhof"
	main.add_child(node)
	var m := MeshInstance3D.new()
	m.mesh = main.glb_mesh("res://models/handel.glb", "Holzhof")  # Update 149: art/handel.py
	node.add_child(m)
	blatt = _teil("HofBlatt", SAEGE)
	zeiger = _teil("HofZeiger", ZIFFER + Vector3(0, 0, -0.03))
	arm = _teil("HofHebelArm", HEBEL)
	var body := StaticBody3D.new()
	node.add_child(body)
	for b in [[Vector3(8.4, 1.2, 0.25), Vector3(0, 0.6, 3.1)], [Vector3(0.25, 1.2, 6.4), Vector3(-4.1, 0.6, 0)], [Vector3(0.25, 1.2, 6.4), Vector3(4.1, 0.6, 0)],
			[Vector3(2.35, 1.2, 0.25), Vector3(-2.925, 0.6, -3.1)], [Vector3(2.35, 1.2, 0.25), Vector3(2.925, 0.6, -3.1)],
			[Vector3(0.35, 3.4, 0.35), Vector3(-1.75, 1.7, -3.1)], [Vector3(0.35, 3.4, 0.35), Vector3(1.75, 1.7, -3.1)],
			[Vector3(2.6, 1.0, 1.0), Vector3(2.5, 0.5, 1.9)], [Vector3(2.0, 2.6, 0.25), Vector3(-2.7, 1.3, -1.3)],
			[Vector3(0.25, 2.1, 0.25), Vector3(3.5, 1.05, -1.0)], [Vector3(0.5, 0.8, 0.42), Vector3(-1.0, 0.4, -2.2)], [Vector3(2.4, 1.0, 2.2), Vector3(-2.35, 0.5, 1.75)]]:
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = b[0]
		cs.shape = bx
		cs.position = b[1]
		body.add_child(cs)
	_schild("HOLZHOF", Vector3(0, 2.82, -3.34), 40, Color(0.3, 0.16, 0.06))
	_schild("VERKAUFEN", HEBEL + Vector3(-0.45, 0.42, -0.25), 24, Color(0.25, 0.55, 0.25)).outline_size = 6
	_schild("EINLAGERN", HEBEL + Vector3(0.45, 0.42, -0.25), 24, Color(0.22, 0.4, 0.7)).outline_size = 6
	tafel = _schild("", Vector3(-2.7, 1.78, -1.42), 20, Color(0.25, 0.14, 0.05))
	tafel.width = 420
	tafel.autowrap_mode = TextServer.AUTOWRAP_OFF
	if not headless:
		for k in STAPEL_MAX:  # Pyramide: 4 + 3 + 2 + 1
			var reihe := 0 if k < 4 else (1 if k < 7 else (2 if k < 9 else 3))
			var start: int = [0, 4, 7, 9][reihe]
			var anz := 4 - reihe
			var l := MeshInstance3D.new()
			l.mesh = main.log_mesh
			l.material_override = main.log_mat
			l.rotation = Vector3(0, 0, PI / 2)
			l.scale = Vector3(0.9, 1.4, 0.9)
			l.position = Vector3(-2.35, 0.48 + reihe * 0.39, 1.75 + (k - start - (anz - 1) * 0.5) * 0.46)
			l.visible = false
			node.add_child(l)
			stapel_nodes.append(l)
	_platz()


func _teil(name: String, pos: Vector3) -> Node3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(GLB, name)
	mi.position = pos
	node.add_child(mi)
	return mi


func _schild(text: String, pos: Vector3, size: int, col: Color, ry := PI) -> Label3D:
	var l := Label3D.new()
	l.font = main.font_bold
	l.text = text
	l.font_size = size
	l.pixel_size = 0.0045
	l.modulate = col
	l.outline_size = 0
	l.position = pos
	l.rotation.y = ry
	node.add_child(l)
	return l


## Freier Platz neben der Sägemühle, Tor zur Camp-Mitte (nichts darf ineinander stecken)
func _platz() -> void:
	if main.lager_platz(node, PLATZ):  # Update 132: fester Platz im Lagerplan
		return
	var c: Vector3 = main.station_pos.get("muehle", main.CENTER)
	var alle: Array = main.find_children("*", "MeshInstance3D", true, false)
	var best := 1e9
	var wahl := c
	var dw := 0.0
	for abst in [10.0, 12.0, 14.0, 16.5, 19.0, 22.0, 26.0]:
		for w in 20:
			var ang := w * TAU / 20.0
			var p: Vector3 = c + Vector3(cos(ang), 0, sin(ang)) * float(abst)
			p.y = 0
			node.position = p
			var zu: Vector3 = Vector3(main.CENTER.x, 0, main.CENTER.z) - p
			node.rotation.y = atan2(-zu.x, -zu.z) if zu.length() > 1.0 else 0.0
			var s: float = main.stationen._treffer(node, alle, PLATZ).size() * 1000.0 + p.distance_to(c)
			if s < best:
				best = s
				wahl = p
				dw = node.rotation.y
	node.position = wahl
	node.rotation.y = dw
	if multiplayer.is_server() and main.funktionen:  # Update 113: kein Waldbaum im Hof
		main.funktionen._roden(node, PLATZ)


func _process(delta: float) -> void:
	if node == null or not main.in_game:
		return
	platz_t += delta
	if (platziert == 0 and platz_t > 5.0) or (platziert == 1 and platz_t > 8.5):  # nach Bäumen, Regal und Deko
		platziert += 1
		_platz()
	if multiplayer.is_server() and dirty:
		sync_t -= delta
		if sync_t <= 0.0:  # gebündelt: das Fließband liefert Stamm für Stamm
			sync_t = 2.0
			dirty = false
			main.sync_prog.rpc(main.prog)
	if headless:
		return
	var s := str(main.prog.get("hof", {}))
	if s != sig:
		sig = s
		_tafel()
	# Säge zersägt den Stapel, Stamm für Stamm
	saege_t -= delta
	if stapel > 0 and saege_t <= 0.0:
		saege_t = 2.2
		stapel -= 1
		dreh = 30.0
		var ap: Vector3 = node.global_transform * SAEGE
		main.chips(ap, Color(0.9, 0.75, 0.5), 8)
		main.play_sfx("ratter", ap, -12.0, 1.3)
	dreh = move_toward(dreh, 2.0 if stapel > 0 else 0.0, delta * 12.0)
	blatt.rotation.z += dreh * delta
	for k in stapel_nodes.size():
		(stapel_nodes[k] as Node3D).visible = k < stapel
	zeiger_ziel = move_toward(zeiger_ziel, 0.0, delta * 0.08)
	zeiger.rotation.z = lerp_angle(zeiger.rotation.z, -deg_to_rad(-120.0 + 240.0 * zeiger_ziel), minf(1.0, delta * 6.0))
	arm.rotation.z = lerp_angle(arm.rotation.z, -0.55 if lager_an() else 0.55, minf(1.0, delta * 8.0))
	if _schaut(9.0, Vector3(-2.7, 1.8, -1.3)) or _schaut(3.0, HEBEL):
		_karte()


func _tafel() -> void:
	var h: Dictionary = main.prog.get("hof", {})
	var wg: Dictionary = h.get("wege", {})
	var t := "HEUTE IM HOF\n"
	var summe := 0.0
	for q in WEGE:
		if wg.has(q):
			t += "%s: %d Holz  %s\n" % [WEGE[q], int(wg[q][0]), main.fmt(float(wg[q][1]))]
			summe += float(wg[q][1])
	if wg.is_empty():
		t += "noch nichts geliefert\n"
	t += "Auf %d Arten geliefert: +%d %% Geld" % [vielfalt(), roundi((vielfalt_mult() - 1.0) * 100.0)] if vielfalt() > 1 else "Auf 2 Arten liefern: +5 % Geld"
	tafel.text = t


func _schaut(reich: float, wo: Vector3) -> bool:
	var lp = main.local_player
	if node == null or lp == null or lp.cam == null or main.overlay_kind != "" or main.build_mode:
		return false
	var ziel: Vector3 = node.global_transform * wo
	if main._flat(lp.global_position).distance_to(main._flat(ziel)) > reich:
		return false
	return main.interact.blick(ziel, self) > 0.82


func target(_pos: Vector3) -> Array:
	return ["hof_hebel"] if _schaut(3.0, HEBEL) else []


func prompt(_t: Array) -> String:
	return "[E] Hebel auf %s stellen" % ("VERKAUFEN" if lager_an() else "EINLAGERN")


func use(_t: Array) -> void:
	req_hebel.rpc_id(1)


@rpc("any_peer", "call_local", "reliable")
func req_hebel() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var h := hof()
	h.lager = not bool(h.lager)
	main.sync_prog.rpc(main.prog)
	hebel_fx.rpc()
	main._send_team(0, "%s hat den Holzhof auf %s gestellt." % [main._pname(s), "EINLAGERN (Holz geht ins Holzlager)" if h.lager else "VERKAUFEN (Holz wird zu Geld)"])


@rpc("authority", "call_local", "reliable")
func hebel_fx() -> void:
	if headless or node == null:
		return
	main.play_sfx("creak", node.global_transform * HEBEL, -4.0, 1.2)


func _karte() -> void:
	var st = main.stationen
	if st == null:
		return
	var s := "[b]Holzhof[/b]  ·  hier kommt alles Holz an\nHebel: "
	if lager_an():
		s += "[b]EINLAGERN[/b], Holz geht ins Lager (%d / %d)" % [main.wood_store, main.wood_cap()]
	else:
		s += "[b]VERKAUFEN[/b], Holz wird zu Geld"
	s += "\nBonus für viele Wege: [b]+%d %%[/b] (%d Wege in 5 Min.)" % [int(round((vielfalt_mult() - 1.0) * 100.0)), vielfalt()]
	s += "\n[color=#6b4a1e]Jeder neue Weg gibt +5 %, bis +30 %: Rucksack, Laster, Karre, Fließband, Turm, Helfer.[/color]"
	st.fremd = [node.global_transform * Vector3(-4.6, 2.2, -1.3), main.icon_tex("st_truhe"), s]


## Prüf-Hilfe (--u105check)
func pruef() -> Array:
	return main.stationen._treffer(node, main.find_children("*", "MeshInstance3D", true, false), PLATZ)
