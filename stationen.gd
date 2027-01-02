extends Node
## Update 95 "Stationen einzeln ausbauen" + Update 99 "Baumeister-Hütte" (Adrian 20:02: "erfinder werkstatt irgendwie
## überarbeiten vieleicht ne hütte mit den stationen zum upgraden"). Am alten Erfinder-Platz steht die Baumeister-Hütte:
## drinnen ein Modelltisch pro Station mit einer kleinen Nachbildung der Station. Vorne am Tisch hängen ihre Upgrades als
## Plaketten, das Namensschild baut die Station aus (Holz + Geld). Hinschauen zeigt eine Holzkarte am Ding, [E] kauft.
## Jede Stufe baut draußen an der echten Station sichtbar etwas an (eigene Teile je Station, siehe ausbau.gd),
## und das Modell auf dem Tisch wächst mit. Daten: prog.st_lvl {station: 1..5}.
## Modelle: art/stationen.py -> models/stationen.glb, art/baumeister.py -> models/baumeister.glb.

var main: Node
var headless := DisplayServer.get_name() == "headless"
const GLB := "res://models/stationen.glb"
const KAT_ST := ["schmiede", "rucksack", "muehle", "garage", "werkbank", "huette", "trophaeen"]  # Index = main.UPG_CATS
const MAX_STUFE := 5
const ST_ZONE := [0, 1, 2, 5, 8, 14]        # Zone, ab der Stufe i gebaut werden kann
const ST_HOLZ := [0, 0, 40, 120, 320, 800]  # Holz aus dem Lager für Stufe i
const BLICK := 0.965                        # wie genau man hinschauen muss (cos)
const REICH := 4.2

var tische := {}       # station -> {node: Modelltisch, schild: Label3D, plak: {key: {node, lbl, mi}}, deko: Node3D an der Station, mini: Node3D}
var sig := ""
var acc := 0.0
var ziel: Array = []   # aktuell angeschaut: ["st", "upg", key] / ["st", "ausbau", station]
var karte: PanelContainer
var karte_txt: RichTextLabel
var karte_icon: TextureRect
var karte_roh := ""
var fremd: Array = []  # [Weltpunkt, Icon, Text]: Karte für andere Dinge (Talent-Baum), wenn hier nichts angeschaut wird
var scharf_k := ""     # teurer Kauf: zweites [E] innerhalb kurzer Zeit
var scharf_t := 0.0
var platz_t := 0.0     # Sekunden seit Spielstart; bei 0.1 s und 3 s wird geprüft
var platziert := 0     # nach dem Weltbau nochmal freie Seiten suchen (manche Deko entsteht erst nach den Tischen)


func stufe(st: String) -> int:
	return clampi(int(main.prog.get("st_lvl", {}).get(st, 1)), 1, MAX_STUFE)


func station_von(k: String) -> String:
	return KAT_ST[int(main.UPGRADES[k][0])] if main.UPGRADES.has(k) else ""


## Update 101 (Frage 7: "eine Kette"): Zone -> Station-Stufe -> Upgrade. Die alte Zonen-Sperre der Upgrades
## steckt jetzt in der Station-Stufe: ab welchem Stern ein Upgrade überhaupt hängt.
func noetig(k: String) -> int:
	var z: int = int(main.UPGRADES[k][7])
	var r := 1
	for l in range(1, MAX_STUFE + 1):
		if ST_ZONE[l] <= z:
			r = l
	return r


## Höchste Upgrade-Stufe, die die Station gerade erlaubt (die eine Zahl, die man sieht)
func cap(k: String) -> int:
	var lv := stufe(station_von(k))
	if lv < noetig(k):
		return 0
	var mx: int = int(main.UPGRADES[k][4])
	return mini(mx, ceili(float(mx) * float(lv) / float(MAX_STUFE)))


func upgs(st: String) -> Array:
	var out := []
	var i := KAT_ST.find(st)
	for k in main.UPGRADES:
		if int(main.UPGRADES[k][0]) == i:
			out.append(k)
	return out.slice(0, 5)


func ausbau_preis(st: String) -> float:
	var n := stufe(st) + 1
	return main.zone_preis_fest(ST_ZONE[n]) * 0.5 * main.helfer2.rabatt() if n <= MAX_STUFE else 0.0


## "" = kann ausgebaut werden, sonst der Grund
func ausbau_lock(st: String) -> String:
	var n := stufe(st) + 1
	if n > MAX_STUFE:
		return "Höchste Stufe erreicht"
	if main.unlocked_zone < ST_ZONE[n]:
		return "Ab Zone %d" % ST_ZONE[n]
	if main.baustellen.zu(st):
		return "Steht noch nicht, erst bauen lassen"
	if main.baustellen.offen().has("st:" + st):
		return "Der Baumeister ist schon dran"
	return ""


## Alte Spielstände: Stationen starten so hoch, dass gekaufte Upgrades nicht über der Grenze liegen
func migrieren() -> void:
	if main.prog.has("st_lvl"):
		_nachziehen()
		return
	var d := {}
	for st in KAT_ST:
		var lv := 1
		for k in upgs(st):
			var mx: int = int(main.UPGRADES[k][4])
			while lv < MAX_STUFE and main.u(k) > ceili(float(mx) * lv / float(MAX_STUFE)):
				lv += 1
		d[st] = lv
	main.prog["st_lvl"] = d
	_nachziehen()


## Update 101: wer ein Upgrade schon hat, behält die Station-Stufe, an der es hängt
func _nachziehen() -> void:
	for k in main.UPGRADES:
		var st := station_von(k)
		if st != "" and main.u(k) > 0 and stufe(st) < noetig(k):
			main.prog.st_lvl[st] = noetig(k)


# ================================================================ Welt

const PLATZ := AABB(Vector3(-5.0, 0.1, -2.6), Vector3(7.7, 3.4, 3.5))  # Standard-Platz für _treffer (Helfer-Schule nutzt eigenen)
const ARBEIT := [AABB(Vector3(2.2, 0.1, -1.0), Vector3(2.2, 2.5, 1.4)), AABB(Vector3(1.6, 0.1, 1.9), Vector3(3.3, 2.5, 2.4)), AABB(Vector3(-6.3, 0.1, 0.3), Vector3(2.2, 2.5, 1.5))]
const DEKO_PLATZ := AABB(Vector3(-3.4, 0.1, -1.2), Vector3(5.6, 3.7, 2.4))  # Ausbau-Wand und die Teile der Stufen 2-5 neben der Station
const HUT_PLATZ := AABB(Vector3(-3.9, 0.1, -3.7), Vector3(7.8, 4.6, 7.0))
const BM_GLB := "res://models/baumeister.glb"
const HAUS_GLB := "res://models/werkviertel.glb"  # Update 149: art/werkviertel.py
## Tisch-Plätze in der Hütte (Eingang bei -Z): hinten drei, links und rechts je zwei, alle schauen zur Mitte
const TISCH_PLATZ := [[Vector3(-2.2, 0, 2.2), 0.0], [Vector3(0, 0, 2.2), 0.0], [Vector3(2.2, 0, 2.2), 0.0],
	[Vector3(-2.85, 0, 0.5), -PI / 2], [Vector3(-2.85, 0, -1.3), -PI / 2], [Vector3(2.85, 0, 0.5), PI / 2], [Vector3(2.85, 0, -1.3), PI / 2]]

var hut: Node3D


func bauen() -> void:
	_huette_bauen()
	var alle: Array = main.find_children("*", "MeshInstance3D", true, false)
	var slot := 0
	for st in KAT_ST:
		if not main.station_nodes.has(st) or hut == null:
			continue
		var n := Node3D.new()
		n.name = "Tisch_" + st
		n.position = TISCH_PLATZ[slot][0]
		n.rotation.y = TISCH_PLATZ[slot][1]
		slot += 1
		hut.add_child(n)
		var mi := MeshInstance3D.new()
		mi.mesh = main.glb_mesh(BM_GLB, "Modelltisch")
		n.add_child(mi)
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(1.6, 0.95, 0.95)
		cs.shape = bs
		cs.position = Vector3(0, 0.47, 0)
		body.add_child(cs)
		n.add_child(body)
		var sch := Label3D.new()
		sch.font = main.font_bold
		sch.font_size = 34
		sch.pixel_size = 0.0019
		sch.modulate = Color(0.25, 0.13, 0.05)
		sch.outline_size = 0
		sch.position = Vector3(0, 0.98, -0.495)
		sch.rotation.y = PI
		n.add_child(sch)
		var plak := {}
		var ks := upgs(st)
		for i in ks.size():
			var p := Node3D.new()
			p.position = Vector3(0.56 - i * 0.28, 0.72, -0.5)  # an den Haken der Vorderleiste, von links nach rechts
			p.scale = Vector3.ONE * 0.45
			n.add_child(p)
			var pm := MeshInstance3D.new()
			pm.mesh = main.glb_mesh(GLB, "Plakette")
			pm.rotation.y = PI
			p.add_child(pm)
			var ic := Sprite3D.new()
			ic.texture = main.icon_tex(main.UPGRADES[ks[i]][3])
			if ic.texture:
				ic.pixel_size = 0.44 / float(ic.texture.get_width())
			ic.position = Vector3(0, -0.3, -0.06)
			ic.rotation.y = PI
			ic.shaded = false
			p.add_child(ic)
			var l := Label3D.new()
			l.font = main.font_bold
			l.font_size = 44
			l.pixel_size = 0.004
			l.outline_size = 10
			l.position = Vector3(0, -0.72, -0.06)
			l.rotation.y = PI
			p.add_child(l)
			plak[ks[i]] = {"node": p, "lbl": l, "mi": pm}
		var mini := Node3D.new()
		mini.name = "Mini"
		mini.position = Vector3(0, 0.95, 0.04)
		n.add_child(mini)
		var deko := Node3D.new()
		deko.name = "StDeko"
		var sn: Node3D = main.station_nodes[st]
		sn.add_child(deko)
		_platz_waehlen(sn, deko, alle, DEKO_PLATZ)
		tische[st] = {"node": n, "schild": sch, "plak": plak, "deko": deko, "mini": mini}
	auffrischen()


## Update 99: aus der alten Erfinder-Werkstatt wird die Baumeister-Hütte (gleicher Platz)
func _huette_bauen() -> void:
	if not main.station_nodes.has("erfinder"):
		return
	hut = main.station_nodes["erfinder"]
	main._hide_meshes(hut, [])
	var alt := hut.get_node_or_null("lbl")
	if alt:
		alt.visible = false
	hut.visible = true
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(HAUS_GLB, "BaumHuette")
	hut.add_child(mi)
	var last := MeshInstance3D.new()  # Bretter am Kran, pendeln (main._camp2_tick)
	last.mesh = main.glb_mesh(HAUS_GLB, "KranLast")
	last.position = Vector3(-2.75, 7.1, -3.3)
	last.add_to_group("camp_sway")
	hut.add_child(last)
	var body := StaticBody3D.new()
	for w in [[Vector3(7.4, 2.9, 0.3), Vector3(0, 1.45, 3.0)], [Vector3(0.3, 2.9, 5.6), Vector3(-3.6, 1.45, 0.3)],
			[Vector3(0.3, 2.9, 5.6), Vector3(3.6, 1.45, 0.3)], [Vector3(0.3, 2.9, 0.3), Vector3(-1.2, 1.45, -3.0)],
			[Vector3(0.3, 2.9, 0.3), Vector3(1.2, 1.45, -3.0)], [Vector3(0.3, 2.9, 0.3), Vector3(-3.6, 1.45, -3.0)],
			[Vector3(0.3, 2.9, 0.3), Vector3(3.6, 1.45, -3.0)]]:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = w[0]
		cs.shape = bs
		cs.position = w[1]
		body.add_child(cs)
	hut.add_child(body)
	var sch := Label3D.new()
	sch.font = main.font_bold
	sch.text = "BAUMEISTER"
	sch.font_size = 64
	sch.pixel_size = 0.006
	sch.modulate = Color(0.3, 0.16, 0.06)
	sch.outline_size = 0
	sch.position = Vector3(0, 3.55, -3.19)
	sch.rotation.y = PI
	hut.add_child(sch)
	if not headless:
		var li := OmniLight3D.new()
		li.light_color = Color(1, 0.8, 0.5)
		li.omni_range = 6.5
		li.light_energy = 1.1
		li.position = Vector3(0, 2.6, 0)
		hut.add_child(li)


## Arbeitsplätze einer Station (in ihrem eigenen Raum), die frei bleiben müssen: Esse, Amboss mit Wassereimer, Schleifstein
func _arbeit(sn: Node3D) -> Array:
	return ARBEIT if sn == main.station_nodes.get("schmiede") else []


## Adrian: nichts soll ineinander buggen. Die Ausbau-Teile kommen an die Seite der Station, wo nichts anderes steht.
func _platz_waehlen(sn: Node3D, n: Node3D, alle: Array, platz := PLATZ) -> void:
	var box := _aabb(sn)
	var c := box.get_center()
	var kandidaten := []
	for abst in [1.4, 2.6, 4.0, 5.2]:
		var seiten := [[Vector3(box.end.x + abst, 0, c.z), -PI / 2], [Vector3(box.position.x - abst, 0, c.z), PI / 2],
			[Vector3(c.x, 0, box.end.z + abst), PI], [Vector3(c.x, 0, box.position.z - abst), 0.0]]
		for sd in seiten:
			for schub in [0.0, 2.5, -2.5]:
				var b: Basis = Basis(Vector3.UP, sd[1])
				kandidaten.append([sd[0] + b * Vector3(schub, 0, 0), sd[1]])
	var best := 9999
	var wahl: Array = kandidaten[0]
	for k in kandidaten:
		n.position = k[0]
		n.rotation.y = k[1]
		var treffer := _treffer(n, alle, platz).size()
		for a in _arbeit(sn):  # sonst steht die Wand mitten im Amboss und vor der Kamera der Schmiede-Szene
			if (n.transform * platz).intersects(a):
				treffer += 10
		if main.LP.auf_strasse(n.global_position, 0.8):  # Update 132: Ausbau-Deko nicht auf die Straße
			treffer += 3
		if platz == DEKO_PLATZ and _in_halle(n.global_position):  # Runde 209: der Turm-Anbau der Werkbank ragte durchs Hallendach und verdeckte ihr Schild
			treffer += 50
		if treffer < best:
			best = treffer
			wahl = k
		if treffer == 0:
			break
	n.position = wahl[0]
	n.rotation.y = wahl[1]


## In einer Halle, oder da, wo später die Wolken-Maschine gleich daneben steht
func _in_halle(p: Vector3) -> bool:
	return main.LP.HALLEN.values().any(func(h): return main.LP._drin(h, p, 1.5)) or main.LP._drin(main.LP.PLAN["WolkenMaschine"], p, 1.5)


func neu_platzieren() -> void:
	var alle: Array = main.find_children("*", "MeshInstance3D", true, false)
	for st in tische:
		_platz_waehlen(main.station_nodes[st], tische[st].deko, alle, DEKO_PLATZ)
		_mini_bauen(st)


## Was steckt im Platz? Feste Körper (Häuser, Hecken, Podeste) genau über die Physik,
## kleine Deko ohne Kollision über ihre Box.
## Update 131 (Ruckler nach dem Laden): eine Platz-Suche prüft bis zu ~150 Kandidaten gegen ~2800 Meshes.
## Die Welt-Boxen der anderen Meshes ändern sich während einer Suche nicht (nur n bewegt sich),
## darum einmal pro Suche (gleiche Liste, gleicher Knoten) ausrechnen statt bei jedem Kandidaten.
var _tc_src: Array = []
var _tc_n: Node3D = null
var _tc_m: Array = []
var _tc_b: Array[AABB] = []
var _tc_c: PackedVector3Array = PackedVector3Array()
var _tc_frame := -1
var _tc_g := {}            # Raster-Feld -> Nummern: sonst geht jede Probe-Stelle alle 2500 Modelle durch
const TC_FELD := 16.0


func _treffer_boxen(n: Node3D, alle: Array) -> void:
	var __a := Time.get_ticks_usec()
	_x__treffer_boxen(n, alle)
	var __k := Time.get_ticks_usec() - __a
	if __k > 800 and "mt_log" in main: main.mt_log["  stationen._treffer_boxen"] = int(main.mt_log.get("  stationen._treffer_boxen", 0)) + __k


func _x__treffer_boxen(n: Node3D, alle: Array) -> void:
	_tc_src = alle
	_tc_n = n
	_tc_m = []
	_tc_b = []
	_tc_c = PackedVector3Array()
	_tc_g = {}
	for mi in alle:
		if not is_instance_valid(mi) or not mi.is_inside_tree():
			continue
		if not mi.is_visible_in_tree() or mi.mesh == null or n.is_ancestor_of(mi):
			continue
		if main.players_node and main.players_node.is_ancestor_of(mi):  # Spieler und ihre Axt in der Hand zählen nicht
			continue
		var b: AABB = mi.global_transform * mi.get_aabb()
		if b.size.y < 0.15 or b.size.length() > 8.0:  # Boden, Wege; Grosses prueft die Physik
			continue
		_tc_m.append(mi)
		_tc_b.append(b)
		_tc_c.append(b.get_center())
		_tc_g.get_or_add(Vector2i(floori(_tc_c[-1].x / TC_FELD), floori(_tc_c[-1].z / TC_FELD)), []).append(_tc_c.size() - 1)


func _treffer(n: Node3D, alle: Array, platz := PLATZ) -> Array:
	var __a := Time.get_ticks_usec()
	var __r = _x__treffer(n, alle, platz)
	var __k := Time.get_ticks_usec() - __a
	if __k > 800 and "mt_log" in main: main.mt_log["  stationen._treffer"] = int(main.mt_log.get("  stationen._treffer", 0)) + __k
	return __r


func _x__treffer(n: Node3D, alle: Array, platz := PLATZ) -> Array:
	var out := []
	var welt: AABB = n.global_transform * platz
	var np: Vector3 = n.global_position
	if not is_same(alle, _tc_src) or _tc_n != n or Engine.get_process_frames() != _tc_frame:
		_tc_frame = Engine.get_process_frames()
		_treffer_boxen(n, alle)
	var nah := []  # Kisten sind höchstens 8 m groß: die Mitte liegt in diesen Feldern
	for fx in range(floori((welt.position.x - 4.0) / TC_FELD), floori((welt.end.x + 4.0) / TC_FELD) + 1):
		for fz in range(floori((welt.position.z - 4.0) / TC_FELD), floori((welt.end.z + 4.0) / TC_FELD) + 1):
			nah.append_array(_tc_g.get(Vector2i(fx, fz), []))
	for i in nah:
		if _tc_c[i].distance_squared_to(np) > 900.0:  # zuerst der billige Abstand (die meisten sind weit weg)
			continue
		if _tc_b[i].intersects(welt) and is_instance_valid(_tc_m[i]):
			out.append(_tc_m[i])
	if hut and n != hut and hut.is_inside_tree() and (hut.global_transform * HUT_PLATZ).intersects(welt):
		out.append(hut)  # Vorplatz der Baumeister-Hütte bleibt frei
	var hh = main.holzhof.node if main.holzhof else null
	if hh and n != hh and hh.is_inside_tree() and (hh.global_transform * main.holzhof.PLATZ).intersects(welt):
		out.append(hh)  # Update 105: der ganze Holzhof (auch die freie Mitte) ist belegt
	for st in tische:  # Plätze der Ausbau-Teile sind reserviert, auch wenn dort noch nichts steht
		var d: Node3D = tische[st].deko
		if d != n and d.is_inside_tree() and (d.global_transform * DEKO_PLATZ).intersects(welt):
			out.append(d)
	if main.station_nodes:  # Update 113: grosse Stationen (Teich, Landeplatz) fängt der Mesh-Test oben nicht, ihr Grundriss ist belegt
		for k in main.station_nodes:
			var sn: Node3D = main.station_nodes[k]
			if sn != n and is_instance_valid(sn) and sn.is_inside_tree() and not sn.is_ancestor_of(n) and not n.is_ancestor_of(sn) \
					and sn.global_position.distance_to(n.global_position) < 30.0 and (sn.global_transform * _grundriss(k)).intersects(welt):
				out.append(sn)
	var space: PhysicsDirectSpaceState3D = n.get_world_3d().direct_space_state if n.is_inside_tree() else null
	if space == null:
		return out
	var q := PhysicsShapeQueryParameters3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(platz.size.x, platz.size.y - 0.3, platz.size.z)
	q.shape = bs
	q.transform = n.global_transform * Transform3D(Basis(), platz.get_center() + Vector3(0, 0.15, 0))
	var eigen := []
	for c in n.find_children("*", "CollisionObject3D", true, false):
		eigen.append(c.get_rid())
	q.exclude = eigen
	for h in space.intersect_shape(q, 16):
		var co = h.get("collider")
		if co and not (co is CharacterBody3D) and not out.has(co):
			out.append(co)
	return out


var grundriss := {}  # Station -> Kiste um alle ihre Modelle (lokal), Stationen stehen fest
func _grundriss(k: String) -> AABB:
	if not grundriss.has(k):
		grundriss[k] = _aabb(main.station_nodes[k])
	return grundriss[k]


func _aabb(sn: Node3D) -> AABB:
	var box := AABB(Vector3(-2, 0, -2), Vector3(4, 3, 4))
	var first := true
	for mi in sn.find_children("*", "MeshInstance3D", true, false):
		if not mi.visible or mi.mesh == null or _ist_deko(sn, mi):
			continue
		var t: Transform3D = sn.global_transform.affine_inverse() * mi.global_transform
		var b: AABB = t * mi.get_aabb()
		if b.size.length() > 40.0:  # Boden-Platten und Ähnliches nicht mitzählen
			continue
		box = b if first else box.merge(b)
		first = false
	return box


func _ist_deko(sn: Node3D, mi: Node) -> bool:
	var d := sn.get_node_or_null("StDeko")
	return d != null and d.is_ancestor_of(mi)


## Kleine Nachbildung der echten Station auf dem Modelltisch (mit ihren Ausbau-Teilen), wird bei jedem Ausbau neu gebaut
func _mini_bauen(st: String) -> void:
	if headless or not tische.has(st):
		return
	var mini: Node3D = tische[st].mini
	for c in mini.get_children():
		mini.remove_child(c)
		c.queue_free()
	var sn: Node3D = main.station_nodes[st]
	var schild_mesh: Mesh = main.glb_mesh("res://models/camp2.glb", "Wegschild")  # Wegweiser gehört nicht aufs Modell
	var inv: Transform3D = sn.global_transform.affine_inverse()
	var teile := []
	var box := AABB()
	for mi in sn.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.is_visible_in_tree() or mi.mesh == schild_mesh:
			continue
		var t: Transform3D = inv * mi.global_transform
		var b: AABB = t * mi.get_aabb()
		if b.size.length() > 40.0:
			continue
		box = b if teile.is_empty() else box.merge(b)
		teile.append([mi, t])
	if teile.is_empty():
		return
	var s := minf(minf(1.25 / maxf(box.size.x, 0.1), 0.6 / maxf(box.size.z, 0.1)), 0.85 / maxf(box.size.y, 0.1))
	var c := box.get_center()
	var halter := Node3D.new()
	halter.scale = Vector3.ONE * s
	halter.position = Vector3(-c.x, -box.position.y, -c.z) * s
	mini.add_child(halter)
	for tp in teile:
		var src: MeshInstance3D = tp[0]
		var m := MeshInstance3D.new()
		m.mesh = src.mesh
		m.transform = tp[1]
		m.material_override = src.material_override
		for i in src.get_surface_override_material_count():
			m.set_surface_override_material(i, src.get_surface_override_material(i))
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		halter.add_child(m)


func auffrischen() -> void:
	for st in tische:
		var b: Dictionary = tische[st]
		var lv := stufe(st)
		b.schild.text = "%s\n%s" % [str(main.BUILDINGS[st].name).to_upper(), "★".repeat(lv) + "☆".repeat(MAX_STUFE - lv)]
		for k in b.plak:
			var lbl: Label3D = b.plak[k].lbl
			var lock: String = main.upg_lock(k)
			lbl.text = "%d/%d" % [main.u(k), cap(k)]
			if lock == "MAX":
				lbl.modulate = Color(1, 0.85, 0.3)
			elif lock == "" and main.money >= main.upg_price(k):
				lbl.modulate = Color(0.6, 1, 0.5)
			else:
				lbl.modulate = Color(0.9, 0.9, 0.85)
			(b.plak[k].mi as MeshInstance3D).transparency = 0.45 if lock.begins_with("Ab ") else 0.0
		_deko(st, lv)


## Sichtbarer Ausbau an der echten Station: jede Stufe bringt ein Teil dazu, und das Modell auf dem Tisch wächst mit
func _deko(st: String, lv: int) -> void:
	var deko: Node3D = tische[st].deko
	if int(deko.get_meta("lv", 0)) == lv:
		return
	deko.set_meta("lv", lv)
	for c in deko.get_children():
		if str(c.name) != "Wand":
			deko.remove_child(c)
			c.queue_free()
	main.ausbau.station_bauen(st, deko, lv)  # ausbau.gd: eigene Teile je Station
	_mini_bauen(st)


func _process(delta: float) -> void:
	if main == null or not main.in_game or tische.is_empty():
		return
	platz_t += delta
	if (platziert == 0 and platz_t > 0.1) or (platziert == 1 and platz_t > 3.0):
		platziert += 1
		neu_platzieren()
	scharf_t -= delta
	acc -= delta
	if acc <= 0.0:
		acc = 0.4
		var s := str(main.prog.get("st_lvl", {})) + str(main.prog.get("upg", {})) + str(main.unlocked_zone) + str(int(log(maxf(main.money, 1.0)) * 4.0))
		if s != sig:
			sig = s
			auffrischen()
	_karte_zeigen()


# ================================================================ Hinschauen + Karte am Ding

func _cam() -> Camera3D:
	var lp = main.local_player
	return lp.cam if lp and is_instance_valid(lp) and lp.cam else null


func target(pos: Vector3) -> Array:
	var cam := _cam()
	if cam == null or main.overlay_kind != "" or main.build_mode:
		ziel = []
		return []
	var best := BLICK
	var t: Array = []
	for st in tische:
		var n: Node3D = tische[st].node
		if main._flat(pos).distance_to(main._flat(n.global_position)) > REICH + 4.0:
			continue
		var punkte := [[n.global_transform * Vector3(0, 0.98, -0.5), ["st", "ausbau", st]], [n.global_transform * Vector3(0, 1.25, 0), ["st", "ausbau", st]]]
		for k in tische[st].plak:
			punkte.append([(tische[st].plak[k].node as Node3D).global_transform * Vector3(0, -0.3, 0), ["st", "upg", k]])
		for pk in punkte:
			if main._flat(pos).distance_to(main._flat(pk[0])) > REICH:
				continue
			var d: float = main.interact.blick(pk[0], self)
			if d > best:
				best = d
				t = pk[1]
	if not t.is_empty() and str(t[1]) == "upg":  # Upgrades kauft man am eigenen Baum, am Modelltisch gibt man den Ausbau in Auftrag (Update 149)
		t = ["st", "ausbau", station_von(t[2])]
	ziel = t
	return t


func grund(t: Array) -> String:
	return main.upg_lock(t[2]) if str(t[1]) == "upg" else ausbau_lock(t[2])


func prompt(t: Array) -> String:
	if str(t[1]) == "upg":
		var k: String = t[2]
		var lock: String = main.upg_lock(k)
		if lock != "":
			return ""  # die Karte am Tisch sagt schon, warum
		if scharf_k == k and scharf_t > 0.0:
			return "[E] Nochmal drücken: wirklich kaufen"
		return "[E] Kaufen"
	var st: String = t[2]
	var why := ausbau_lock(st)
	if why != "":
		return ""
	return "[E] Baumeister beauftragen"


func use(t: Array) -> void:
	if str(t[1]) != "upg":
		req_ausbau.rpc_id(1, str(t[2]))
		return
	var k: String = t[2]
	if main.upg_lock(k) != "":
		main.play_sfx("klack", null, -10.0, 0.7)
		return
	var p: float = main.upg_price(k)
	if p > 1000.0 and p >= main.money * 0.5 and not (scharf_k == k and scharf_t > 0.0):
		scharf_k = k  # teuer: erst nach dem zweiten [E]
		scharf_t = 2.5
		main.play_sfx("klack", null, -8.0, 1.2)
		return
	scharf_k = ""
	main.req_upg.rpc_id(1, k)
	_plakette_wackeln(k)


func _plakette_wackeln(k: String) -> void:
	for st in tische:
		if tische[st].plak.has(k):
			var p: Node3D = tische[st].plak[k].node
			var tw := p.create_tween()
			tw.tween_property(p, "rotation:z", 0.35, 0.08)
			tw.tween_property(p, "rotation:z", -0.25, 0.12)
			tw.tween_property(p, "rotation:z", 0.0, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


const KARTE_WARTEN := 350  # ms hinschauen, bis die Karte kommt
const KARTE_GR := 0.78
const KARTE_GR_HANDY := 0.95  # dafür schmaler, sonst ist die Schrift auf dem kleinen Bild zu fein
var karte_seit := 0
var karte_zuletzt := 0
const KARTE_HALT := 300  # ms: so lange bleibt eine Karte ohne neue Meldung stehen
var gemerkt: Array = []
var gemerkt_ms := 0


func _karte_bauen() -> void:
	if headless or main.ui_root == null or not main.ui_root.is_inside_tree():
		return
	var g = main.guistil
	if g == null:
		return
	if not g.umgebaut:
		g._umbauen()  # Schrift und Farben kommen aus dem Fenster-Stil
	karte = PanelContainer.new()  # gleiche Kachel wie in den Fenstern
	karte.add_theme_stylebox_override("panel", g.kachel_sb("card"))
	karte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	karte.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR  # glatte Schrift bei jeder Größe
	karte.visible = false
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	karte.add_child(h)
	var med: Control = g.medaillon("", g.GOLD, 52)
	med.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	karte_icon = med.get_child(0)
	h.add_child(med)
	karte_txt = g.absatz(h, "", 17)
	karte_txt.custom_minimum_size = Vector2(220 if main.mobile else 290, 0)
	karte_txt.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # _karte_setzen übersetzt vorher
	karte_txt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	karte_txt.add_theme_font_override("normal_font", g.schrift)
	karte_txt.add_theme_font_override("bold_font", g.schrift_fett)
	g.anpassen()  # Schrift scharf auch vor dem ersten Fenster
	main.ui_root.add_child(karte)


## Lange Karten verlieren zuerst ihre braunen Tipp-Zeilen: sie sollen nicht das halbe Bild verdecken
static func _kurz(s: String) -> String:
	var z := s.split("\n", false)
	if z.size() <= 4:
		return s
	return "\n".join(Array(z).filter(func(x): return not x.begins_with("[color=#6b4a1e]")))


## Erster fetter Text = Name, groß. Nur neu setzen, wenn sich etwas ändert (wird jeden Bild gerufen)
func _karte_setzen(bild: Texture2D, s: String) -> void:
	s = tr(s)
	if s == karte_roh and karte_icon.texture == bild:
		return
	karte_roh = s
	s = main.guistil.bunt(_kurz(s))
	karte_icon.texture = bild
	var e := s.find("[/b]")
	var rest := s.substr(e + 4)
	if rest.begins_with("  ·  "):
		rest = "\n" + rest.substr(5)
	karte_txt.text = "[font_size=21][b]" + s.substr(3, e - 3) + "[/b][/font_size]" + rest if s.begins_with("[b]") and e > 0 else s


## Pyramiden-Prinzip: die Infos stehen neben dem Ding, das man anschaut
func _karte_zeigen() -> void:
	if karte == null:
		_karte_bauen()  # erst wenn die Oberfläche steht (die Tische werden vorher gebaut)
		if karte == null:
			return
	var cam := _cam()
	var t: Array = ziel if main.overlay_kind == "" else []
	# Manche Dinge melden ihre Karte nur alle paar Bilder, der Talent-Baum leert das Feld aber in jedem:
	# kurz festhalten, sonst flackert die Karte (Schnitzerin Lotte)
	if main.overlay_kind != "" or not t.is_empty():
		gemerkt = []
	elif not fremd.is_empty():
		gemerkt = fremd
		gemerkt_ms = Time.get_ticks_msec()
	elif Time.get_ticks_msec() - gemerkt_ms < KARTE_HALT:
		fremd = gemerkt
	if t.is_empty() and not fremd.is_empty() and main.interact and not main.interact.ziel.is_empty():
		var o: Vector3 = main.interact.oben()
		if o != Vector3.INF and main._flat(o).distance_to(main._flat(fremd[0])) > 2.6:
			fremd = []  # die Karte gehört zum Nachbarn, [E] meint etwas anderes
			gemerkt = []
	if cam == null or (t.is_empty() and fremd.is_empty()) or main.local_player == null:
		karte.visible = false
		return
	var wp: Vector3
	if t.is_empty():
		wp = fremd[0]
		_karte_setzen(fremd[1], fremd[2])
	elif str(t[1]) == "upg":
		var k: String = t[2]
		var st := station_von(k)
		wp = (tische[st].node as Node3D).global_transform * Vector3(0.9, 0.9, 0)  # neben den Tisch, deckt keine Plakette zu
		var d: Array = main.UPGRADES[k]
		var lock: String = main.upg_lock(k)
		var s := "[b]%s[/b]\n%s\nStufe [b]%d[/b] von %d" % [d[1], d[2], main.u(k), cap(k)]  # Update 101: nur eine Zahl
		if cap(k) < int(d[4]):
			s += "\n[color=#6b4a1e]Mehr Sterne an der Station: mehr Stufen.[/color]"
		if lock == "MAX":
			s += "\n[color=#2f7a1f][b]Fertig![/b][/color]"
		elif lock != "":
			s += "\n[color=#9a3b1e]%s[/color]" % lock
		else:
			var p: float = main.upg_price(k)
			s += "\n[b][color=%s]%s Geld[/color][/b]" % ["#2f7a1f" if main.money >= p else "#9a3b1e", main.fmt(p)]
		_karte_setzen(main.icon_tex(d[3]), s)
	else:
		var st: String = t[2]
		wp = (tische[st].node as Node3D).global_transform * Vector3(0.9, 1.2, 0)
		var lv := stufe(st)
		var s := "[b]%s[/b]  %s\n" % [main.BUILDINGS[st].name, "★".repeat(lv) + "☆".repeat(MAX_STUFE - lv)]
		var why := ausbau_lock(st)
		if lv >= MAX_STUFE:
			s += "[color=#2f7a1f][b]Voll ausgebaut![/b][/color]"
		else:
			s += "Nächste Stufe: mehr Upgrades, und die Station wächst.%s\n" % ("  Dazu 1 Platz mehr in der Helfercrew." if st == "huette" else "")
			var h: int = ST_HOLZ[lv + 1]
			var p := ausbau_preis(st)
			s += "[b][color=%s]%d Holz[/color][/b] aus dem Lager  +  [b][color=%s]%s Geld[/color][/b]" % [
				"#2f7a1f" if main.wood_store >= h else "#9a3b1e", h, "#2f7a1f" if main.money >= p else "#9a3b1e", main.fmt(p)]
			if why != "":
				s += "\n[color=#9a3b1e]%s[/color]" % why
		_karte_setzen(main.icon_tex("st_" + st), s)
	if cam.is_position_behind(wp):
		karte.visible = false
		return
	# Update 147 (Adrian: "verdeckt ja immer gleich alles"): erst nach kurzem Hinschauen, klein, am rechten Rand
	var jetzt := Time.get_ticks_msec()
	if jetzt - karte_zuletzt > 250:
		karte_seit = jetzt
	karte_zuletzt = jetzt
	karte.visible = jetzt - karte_seit > KARTE_WARTEN and (main.funktionen == null or main.funktionen.campmusik.ich < 0)  # wer spielt, braucht den Platz für die bunten Felder
	if not karte.visible:
		return
	karte.modulate.a = clampf((jetzt - karte_seit - KARTE_WARTEN) / 180.0, 0.0, 1.0)
	karte.reset_size()
	var bild: Vector2 = main.ui_root.size
	karte.scale = Vector2.ONE * (KARTE_GR_HANDY if main.mobile else KARTE_GR) * main.menu_s() * maxf(1.0, bild.y / 720.0)  # auf jedem Bildschirm gleich gut lesbar
	var gr: Vector2 = karte.size * karte.scale
	var frei_ab := 60.0
	if main.hud2 and main.hud2.quests and main.hud2.quests.kasten.is_visible_in_tree():  # Update 178: nie auf der Ziel-Karte
		var zk: Rect2 = main.hud2.quests.kasten.get_global_rect()
		frei_ab = zk.end.y - main.ui_root.global_position.y + 8.0
	var unten: float = bild.y - 330.0 if main.mobile else bild.y * 0.62  # darunter liegen am Handy die Knöpfe
	var platz_ := Vector2(bild.x - gr.x - 16.0, minf(bild.y * 0.48 - gr.y * 0.5, unten - gr.y))
	if main.mobile and main.bauwerk and main.bauwerk.park.schnitzt:  # Figur, Säge und Messer brauchen Mitte und rechts
		platz_ = Vector2(16.0, main.stats_panel.get_rect().end.y + 8.0)
		frei_ab = 60.0
	elif t.is_empty() and fremd.size() > 3:  # rechts steht etwas zum Lesen: links unter die Anzeigen
		var mk: Control = main.meld.karte  # hier liegen auch die kleinen Meldungen
		platz_ = Vector2(16.0, maxf(main.stats_panel.get_rect().end.y, mk.position.y + mk.size.y * mk.scale.y if mk and mk.visible else 0.0) + 8.0)
		frei_ab = 60.0
	elif platz_.y < frei_ab and frei_ab + gr.y > unten:  # am Handy ist rechts kein Platz mehr: links daneben
		platz_ = Vector2(main.hud2.quests.kasten.global_position.x - main.ui_root.global_position.x - gr.x - 12.0, maxf(main.info_label.get_rect().end.y, main.meld.unten()) + 8.0)  # unter Uhrzeit und Meldung
		var lumi: Control = main.tutor.tafel if main.tutor else null
		frei_ab = lumi.get_rect().end.y + 8.0 if lumi and lumi.visible else 60.0  # Runde 210: Lumis Tafel lag halb auf dem Preis
	karte.position = platz_.clamp(Vector2(8, frei_ab), bild - gr - Vector2(8, 120)).round()  # ganze Pixel, sonst flimmert die Schrift
	if Rect2(karte.position, gr).intersects(_hinweis_rect()):  # Update 195: der [E]-Hinweis ist wichtiger, die Tafel kommt, sobald die Meldung oben weg ist
		karte.visible = false


## Wo der Hinweis in der Bildmitte wirklich Schrift hat (das Feld selbst ist viel breiter)
func _hinweis_rect() -> Rect2:
	var l: Label = main.prompt_label
	if l.text == "" or not l.visible:
		return Rect2()
	var b := minf(l.size.x, l.get_theme_font("font").get_multiline_string_size(tr(l.text), HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x)
	return Rect2(l.position + Vector2((l.size.x - b) * 0.5, 0), Vector2(b, l.size.y))


# ================================================================ Host: Station ausbauen

@rpc("any_peer", "call_local", "reliable")
func req_ausbau(st: String) -> void:
	if not multiplayer.is_server() or not KAT_ST.has(st):
		return
	var s: int = main._sender()
	var why := ausbau_lock(st)
	if why != "":
		main._tell(s, why)
		return
	var n := stufe(st) + 1
	var h: int = ST_HOLZ[n]
	var p := ausbau_preis(st)
	if main.wood_store < h:
		main._tell(s, "Zu wenig Holz im Lager: %d gebraucht, %d da." % [h, main.wood_store])
		return
	if main.money < p:
		main._tell(s, main.geld_fehlt(p))
		return
	main.wood_store -= h
	main.money -= p
	if not main.baustellen.alle:  # Update 149: der Baumeister baut es mit Gerüst, fertig wird es in baustellen._fertigstellen
		main.baustellen.beginnen("st:" + st, main.baustellen.dauer_ausbau(n), main._pname(s))
		return
	migrieren()
	main.prog.st_lvl[st] = n
	main._fill_racks()
	ausbau_fx.rpc(st, n)
	main._send_team(0, "%s hat %s auf Stufe %d ausgebaut!" % [main._pname(s), main.BUILDINGS[st].name, n])


@rpc("authority", "call_local", "reliable")
func ausbau_fx(st: String, n: int) -> void:
	if not main.prog.has("st_lvl"):
		main.prog["st_lvl"] = {}
	main.prog.st_lvl[st] = n
	sig = ""
	if not tische.has(st) or headless:
		return
	auffrischen()
	main.ausbau.station_show(st, n)
	var tp: Vector3 = (tische[st].node as Node3D).global_transform * Vector3(0, 1.2, 0)
	main.chips(tp, Color(0.75, 0.55, 0.3), 10)  # auf dem Modelltisch staubt es auch


## Prüf-Hilfe (--u95check / --u99check): welche fremden Modelle stecken in den Ausbau-Teilen oder in der Hütte? (Adrian: nichts soll ineinander buggen)
func pruef() -> Array:
	var out := []
	var alle: Array = main.find_children("*", "MeshInstance3D", true, false)
	for st in tische:
		for mi in _treffer(tische[st].deko, alle, DEKO_PLATZ):
			out.append("%s <- %s %s" % [st, str(mi.get_path()).right(60), str(mi.global_transform * mi.get_aabb()) if mi is MeshInstance3D else ""])
	if hut:
		for mi in _treffer(hut, alle, HUT_PLATZ):
			out.append("huette <- %s %s" % [str(mi.get_path()).right(60), str(mi.global_transform * mi.get_aabb()) if mi is MeshInstance3D else ""])
	return out
