extends Node
## Update 114 Camp-Leben: hängt die vier Teile an (gleiche Knotennamen auf jedem Rechner, damit die RPCs passen):
## Stammkunden (stammkunden.gd), Feierabend am Lagerfeuer (feierabend.gd), Nachtleben (nachtleben.gd),
## Abschied beim Neustart (abschied.gd). Die Launen der Begleiter stecken in tiere.gd.
## main.gd: var campleben, Ziel-Kette ["cl", teil, ...], Selbsttest, --u114 / --u114check.
## Modelle: art/campleben.py -> models/campleben.glb.

var main: Node
var headless := DisplayServer.get_name() == "headless"
const GLB := "res://models/campleben.glb"
const PLATZ := "res://models/platz.glb"  # Update 149: Kreidetafel, Schaukasten, Truhe (art/platz.py)
const TEILE := {"Stammkunden": "res://stammkunden.gd", "Feierabend": "res://feierabend.gd", "Nachtleben": "res://nachtleben.gd", "Abschied": "res://abschied.gd"}

var teile: Array = []


func _ready() -> void:
	for nm in TEILE:
		var t: Node = load(TEILE[nm]).new()
		t.name = nm
		t.set("main", main)
		t.set("cl", self)
		add_child(t)
		teile.append(t)


func bauen() -> void:
	for t in teile:
		t.bauen()


var platz_t := 0.0
var platziert := 0


var platz_nr := 0
var sucht := false


func _process(delta: float) -> void:
	if main == null or not main.in_game or platziert >= 2:
		return
	platz_t += delta
	if sucht:
		return
	if platz_t > [6.0, 10.0][platziert] + platz_nr * 0.2:  # nach Bäumen, Holzhof und Deko nochmal freie Plätze suchen, ein Teil nach dem anderen (sonst steht das Bild)
		if platz_nr < teile.size():
			if teile[platz_nr].has_method("platzieren"):
				sucht = true
				await teile[platz_nr].platzieren()
				sucht = false
			platz_nr += 1
		else:
			platziert += 1
			platz_nr = 0


func teil(nm: String) -> Node:
	return get_node_or_null(nm)


func mesh(nm: String) -> Mesh:
	return main.glb_mesh(GLB, nm)


func mi(nm: String, parent: Node, pos := Vector3.ZERO, ry := 0.0, glb := GLB) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = main.glb_mesh(glb, nm)
	m.position = pos
	m.rotation.y = ry
	parent.add_child(m)
	return m


## Alle Geld-Boni aus dem Camp-Leben (läuft über tiere.geld_mult -> main.sell_mult)
func geld_mult(peer: int) -> float:
	var m := 1.0
	for t in teile:
		if t.has_method("geld_mult"):
			m *= float(t.geld_mult(peer))
	return m


func target(pos: Vector3) -> Array:
	if main.local_player == null:
		return []
	for t in teile:
		var z: Array = t.target(pos)
		if not z.is_empty():
			return ["cl", String(t.name)] + z
	return []


func prompt(t: Array) -> String:
	var n := teil(str(t[1]))
	return n.prompt(t.slice(2)) if n else ""


func use(t: Array) -> void:
	var n := teil(str(t[1]))
	if n:
		n.use(t.slice(2))


## Schaut die Kamera des lokalen Spielers auf einen Weltpunkt (Pyramiden-Prinzip: erst hinschauen, dann Karte/[E])
func schaut(wo: Vector3, reich: float, genau := 0.82) -> bool:
	var lp = main.local_player
	if lp == null or lp.cam == null or main.overlay_kind != "" or main.build_mode:
		return false
	if main._flat(lp.global_position).distance_to(main._flat(wo)) > reich:
		return false
	return main.interact.blick(wo, self) > genau


## Freier Platz für einen Knoten: Ring um mitte absuchen, Vorderseite zum Camp (nichts darf ineinander stecken)
func platz(n: Node3D, box: AABB, mitte: Vector3, radien: Array, zu: Vector3, alle: Array = []) -> void:
	if main.lager_platz(n, box):  # Update 132: fester Platz im Lagerplan
		return
	if alle.is_empty():
		alle = main.find_children("*", "MeshInstance3D", true, false)
	var best := 1e9
	var wahl := n.position
	var dw := n.rotation.y
	for r in radien:
		for w in 24:
			if float(r) * 2.0 + w * 0.01 >= best:  # weiter draußen kann es nicht besser werden
				break
			var ang := w * TAU / 24.0
			var p: Vector3 = mitte + Vector3(cos(ang), 0, sin(ang)) * float(r)
			p.y = 0.0
			n.position = p
			var d: Vector3 = Vector3(zu.x, 0, zu.z) - p
			n.rotation.y = atan2(-d.x, -d.z) if d.length() > 1.0 else 0.0
			var s: float = main.lplan.strafe(n, box) + float(r) * 2.0 + w * 0.01
			if s < best:
				s += main.stationen._treffer(n, alle, box).size() * 1000.0
			if s < best:
				best = s
				wahl = p
				dw = n.rotation.y
	n.position = wahl
	n.rotation.y = dw


## Prüf-Hilfe (--u114check): alles, was in den Plätzen der neuen Dinge steckt
func pruef() -> Array:
	var alle: Array = main.find_children("*", "MeshInstance3D", true, false)
	var out := []
	for t in teile:
		if t.has_method("plaetze"):
			for pl in t.plaetze():
				if pl[0] != null and (pl[0] as Node3D).is_visible_in_tree():
					for z in main.stationen._treffer(pl[0], alle, pl[1]):
						out.append([String(t.name), pl[0].name, z])
	return out


## Kontrollbild-Posen (--u114): Stammkunde, Feierabend, Kreidetafel, Begleiter-Launen, Nachtleben, Abschied, Fritz
func posen(sp: Array) -> void:
	var m = main
	var sk: Node = teil("Stammkunden")
	var fe: Node = teil("Feierabend")
	var na: Node = teil("Nachtleben")
	var ab: Node = teil("Abschied")
	var vor := func(n: Node3D, abst: float, h: float) -> Vector3:  # Kamera-Punkt vor der Vorderseite (-Z) eines Knotens
		return n.global_transform * Vector3(0, 0, -abst) + Vector3(0, h, 0)
	sp.append(["u114_stammkunde", func():
		m.day_time = 0.4
		m.prog.sk = {"kunden": {"mara": 2}, "da": "mara", "zone": 1, "n": 3, "got": 1, "bis": Time.get_unix_time_from_system() + 900.0, "next": 0.0, "satz": 2}
		await m.get_tree().create_timer(1.0).timeout
		var w: Vector3 = sk.warte_pos()
		var zu: Vector3 = m._flat(m.FIRE_POS - w).normalized()
		m._pose(w + zu * 3.5 + Vector3(0, 0.6, 0), w + Vector3(0, 1.2, 0), -0.05)
		await m.get_tree().create_timer(0.6).timeout])
	sp.append(["u114_feuer", func():
		m.day_time = 0.9
		var me: int = m.local_player.peer_id
		fe.sitz_fx(me, 0)
		fe.sitz_fx(99, 2)  # zweiter Platz: Mitspieler-Stock (ohne Spieler ignoriert)
		fe.mein_gar = 12.0
		m.prog.feier = {"b0": 0, "g0": 0.0, "bonus": 0.0, "sitzer": [str(m.local_player.player_name), "Helfer Kai"], "esser": ["Helfer Kai"], "nacht": true}
		await m.get_tree().create_timer(0.5).timeout
		if m.local_player.first_person:
			m.local_player.toggle_view()
		m.local_player.pitch = -0.3])
	sp.append(["u114_tafel", func():
		fe.sitz_fx(m.local_player.peer_id, -1)
		m._pose(vor.call(fe.tafel, 2.6, 0.5), fe.tafel.global_position + Vector3(0, 1.2, 0), -0.05)])
	sp.append(["u114_begleiter_froh", func():
		m.day_time = 0.4
		m.prog.begl = {str(m.local_player.player_name): {"a": "katze", "g": 95.0, "f": 9, "n": "Mieze"}}
		m._pose(m.SPAWN + Vector3(8, 0, 8), m.SPAWN + Vector3(8, 0, 2), -0.2)
		await m.get_tree().create_timer(1.0).timeout
		if m.local_player.first_person:
			m.local_player.toggle_view()
		m.local_player.yaw += PI * 0.6
		m.local_player.pitch = -0.3])
	sp.append(["u114_begleiter_traurig", func():
		m.prog.begl = {str(m.local_player.player_name): {"a": "katze", "g": 8.0, "f": 9, "n": "Mieze"}}
		await m.get_tree().create_timer(1.5).timeout])
	sp.append(["u114_schaukasten", func():
		m.day_time = 0.92
		m.prog.nacht = {"arten": [0, 1, 3, 4], "pilze": 5, "gepflueckt": []}
		m.prog.erase("begl")
		m._pose(vor.call(na.kasten, 2.8, 0.5), na.kasten.global_position + Vector3(0, 1.3, 0), -0.05)
		await m.get_tree().create_timer(0.5).timeout])
	sp.append(["u114_leuchtpilz", func():
		var p: Node3D = na.pilze[0]
		var zu: Vector3 = m._flat(m.CENTER - p.global_position).normalized()
		m._pose(p.global_position + zu * 2.5 + Vector3(0, 0.3, 0), p.global_position, -0.35)])
	sp.append(["u114_falter", func():
		m._pose(m._flat(m.FIRE_POS) + Vector3(0, 0.4, 4.0), m._flat(m.FIRE_POS) + Vector3(0, 2.4, 0), 0.15)])
	sp.append(["u114_abschied", func():
		m.day_time = 0.45
		m.won = true
		await m.get_tree().create_timer(0.6).timeout
		m._pose(vor.call(ab.tafel, 5.0, 0.6), ab.tafel.global_position + Vector3(0, 1.5, 0), -0.05)
		await m.get_tree().create_timer(1.0).timeout])
	sp.append(["u114_truhe_camp", func():
		m.won = false
		m.season = maxi(2, int(m.season) + 1)
		await m.get_tree().create_timer(3.5).timeout
		var t: Node3D = ab.truhe
		m._pose(vor.call(t, 2.6, 0.6), t.global_position + Vector3(0, 0.5, 0), -0.2)])
	sp.append(["u114_fritz", func():
		var s: Node3D = m.sloth
		print("U114POSE fritz ", s.global_position, " truhe ", ab.truhe.global_position, " kasten ", na.kasten.global_position, " tafel ", fe.tafel.global_position)
		m._pose(s.global_transform * Vector3(0, 0, -2.6) + Vector3(0, 0.3, 0), s.global_position + Vector3(0, 1.2, 0), -0.05)])


## Selbsttest (nur Host): jedes Teil prüft seine Logik
func selbsttest(fails: Array) -> void:
	for t in teile:
		if t.has_method("selbsttest"):
			t.selbsttest(fails)
	if absf(geld_mult(1) - 1.0) > 0.5:
		fails.append("campleben geld_mult %.2f" % geld_mult(1))
