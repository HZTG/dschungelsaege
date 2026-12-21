extends Node
## Update 83 Camp-Layout (Adrian: "das kamp allgemein mal schauen wie es besser wär das layout"):
## Das Camp bekommt eine Mitte und Ordnung: runder Pflaster-Platz ums Lagerfeuer (die Bühne steht drauf),
## von dort fuehren Trampelpfade zu jeder Station, an jedem Weg-Anfang eine Laterne mit Schild.
## Die Wege folgen den Stationen: wer eine Station im Bau-Modus verschiebt, bekommt den Weg neu.

var main: Node
var headless := false
const PLATZ_R := 9.5
const ZIELE := ["schmiede", "rucksack", "muehle", "garage", "auktion", "rad", "huette", "truhe", "werkbank", "portal",
	"trophaeen", "hafen", "altar", "teich", "schreinerei"]
const EXTRA := {"Denkmal": Vector3(15, 0, 246), "Tierhaus": Vector3(28, 0, 250), "Geschenke-Baum": Vector3(-31, 0, 252), "Sternwarte": Vector3(-30, 0, 288), "Kleiderschrank": Vector3(28, 0, 264), "Bertas Brot": Vector3(-7, 0, 281), "Säge-Werkbank": Vector3(-28, 0, 262)}
## Update 87 (Adrian: "das alles bischen mehr eingeteilt ist im camp in zonen"): vier Viertel um den Platz,
## jedes mit einem Holztor. Jede Station gehoert zu dem Viertel, in dessen Richtung sie steht; ihr Weg beginnt am Tor.
const VIERTEL := [
	# Update 113: dieselben Namen wie main.LAGER_VIERTEL (die Häuser stehen seit Update 111 im Westen)
	["Markt & Feierabend", 0.0, Color(0.35, 0.55, 0.85)],   # Osten: Rucksack, Kleiderschrank, Trophaeen, Helfer-Markt, Taverne, Museum
	["Holz & Werkstatt", PI / 2, Color(0.9, 0.7, 0.25)],    # Sueden: Muehle, Holzhof, Werkstatt, Luftschiff, Koehlerei
	["Handwerk & Wohnen", PI, Color(0.85, 0.35, 0.2)],      # Westen: Schmiede, Werkbank, Schreinerei, Holzlager, Wohnstrasse, Garten
	["Wald & Abenteuer", -PI / 2, Color(0.4, 0.75, 0.35)],  # Norden: Gluecksrad, Teich, Teleporter, Altar, Turm, Expeditions-Tor
]
const TOR_R := 2.2  # Abstand des Tors vom Platzrand
const RAUS := 2.6   # Update 109: so weit läuft jeder Weg gerade aus dem Tor, bevor er abbiegt
const WEG_RAND := 0.95  # halbe Wegbreite + Luft zu Hindernissen
var mehr := {}      # Update 109: Name -> Weltpunkt, weitere Ziele (viertel.gd)
var hindernis: Array = []  # [Rect2 (XZ), Station-Knoten oder null]
var stationen_knoten := {}
var wege: Array = []  # Update 109: [von, bis] aller Weg-Stücke zu Zielen (viertel.gd stellt Laternen daneben)
var nodes: Array = []
var key := ""
var lichter: Array = []
var gluehen: Array = []
var strecken: Array = []  # Update 107: [von, bis] je Weg-Stück, für die Minikarte
var acc := 0.0


func _ready() -> void:
	headless = DisplayServer.get_name() == "headless"


func _process(delta: float) -> void:
	if headless or main == null or not main.in_game:
		return
	acc -= delta
	if acc > 0.0:
		return
	acc = 1.0
	var k := ""
	for s in ZIELE:
		if main.station_pos.has(s):
			k += "%d,%d;" % [int(main.station_pos[s].x), int(main.station_pos[s].z)]
	for n in [main.holzhof.node if main.holzhof else null, main.regal.node if main.regal else null]:
		if n:
			k += "%d,%d;" % [int(n.global_position.x), int(n.global_position.z)]
	k += str(mehr.size()) + str(main.stationen.platziert if main.stationen else 0)
	if k != key:
		key = k
		_bauen()
	var nacht: bool = main.is_night()
	for l in lichter:
		(l as OmniLight3D).visible = nacht
	for m in gluehen:
		(m as StandardMaterial3D).emission_energy_multiplier = 2.2 if nacht else 0.3


func _mat(c: Color) -> StandardMaterial3D:
	var m: StandardMaterial3D = main._mat(c)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	return m


func _bauen() -> void:
	for n in nodes:
		n.queue_free()
	nodes.clear()
	wege.clear()
	ohne_weg.clear()
	lichter.clear()
	strecken.clear()
	gluehen.clear()
	var mitte: Vector3 = main._flat(main.FIRE_POS)
	var root := Node3D.new()
	main.add_child(root)
	nodes.append(root)
	# Pflaster-Platz: zwei Ringe, aussen dunkler
	var aussen := MeshInstance3D.new()
	aussen.mesh = main._cyl(PLATZ_R + 0.6, PLATZ_R + 0.6, 0.04, 40)
	aussen.material_override = _mat(Color(0.36, 0.29, 0.21))
	aussen.position = mitte + Vector3(0, 0.02, 0)  # oben 0.04
	root.add_child(aussen)
	var platz := MeshInstance3D.new()
	platz.mesh = main._cyl(PLATZ_R, PLATZ_R, 0.04, 40)
	platz.material_override = _mat(Color(0.5, 0.43, 0.34))
	platz.position = mitte + Vector3(0, 0.045, 0)  # Update 109: oben 0.065, deutlich über dem Ring (kein Flimmern)
	root.add_child(platz)
	var ziele := {}
	stationen_knoten.clear()
	for s in ZIELE:
		if main.station_pos.has(s):
			var nm: String = str(main.BUILDINGS[s].name) if main.BUILDINGS.has(s) else s
			ziele[nm] = main._flat(main.station_pos[s])
			stationen_knoten[nm] = main.station_nodes.get(s)
	for n in EXTRA:
		ziele[n] = EXTRA[n]
	for n in mehr:  # Update 109: neue Ziele aus anderen Modulen (Holzfäller-Viertel)
		ziele[n] = mehr[n]
	var weg_mat := _mat(Color(0.43, 0.33, 0.22))
	weg_mat.uv1_world_triplanar = true  # Update 109: Wege kreuzen sich deckungsgleich, mit Welt-Textur flimmert da nichts
	var tor_weg := {}  # Update 109: Stück Platz -> Tor nur einmal je Tor
	var glas := StandardMaterial3D.new()
	glas.albedo_color = Color(1, 0.8, 0.4)
	glas.emission_enabled = true
	glas.emission = Color(1, 0.7, 0.3)
	gluehen.append(glas)
	var lmesh: Mesh = main.glb_mesh("res://models/werkstatt.glb", "GLaterne")
	for v in VIERTEL:
		_tor(root, mitte, v)
	# Update 109 (Adrian: "Wege durch Häuser"): jeder Weg läuft vom Tor erst gerade raus und sucht sich dann
	# um Häuser herum den kürzesten freien Weg (gerade, mit einem Knick oder von einer anderen Seite an die Station).
	hindernis = _hindernisse(mitte)
	_gitter(mitte)
	for v in VIERTEL:  # Platz für die Wegweiser freihalten
		var td := Vector3(cos(v[1]), 0, sin(v[1]))
		var wp: Vector3 = _weiser_pos(mitte, td)
		hindernis.append([Rect2(wp.x - 0.3, wp.z - 0.3, 0.6, 0.6), null])
	for i in 8:  # und für die Platz-Laternen (werden erst nach den Wegen gebaut)
		var lp: Vector3 = mitte + Vector3(cos(PI / 8 + i * PI / 4), 0, sin(PI / 8 + i * PI / 4)) * (PLATZ_R + 0.9)
		hindernis.append([Rect2(lp.x - 0.5, lp.z - 0.5, 1.0, 1.0), null])
	_sperren(null, true)
	var schilder := {}  # Tor -> [[Name, Richtung]]
	for n in ziele:
		var z: Vector3 = ziele[n]
		var d := z - mitte
		if d.length() < PLATZ_R + 5.0:
			continue
		var tor := _tor_dir(atan2(d.z, d.x))
		var tp: Vector3 = mitte + tor * (PLATZ_R + TOR_R)
		var raus: Vector3 = tp + tor * RAUS
		if not tor_weg.has(tor):
			tor_weg[tor] = true
			_weg(root, mitte + tor * (PLATZ_R + 0.6), raus, weg_mat)
			schilder[tor] = []
		var punkte := _route(raus, z, stationen_knoten.get(n))
		for i in (punkte.size() - 1 if route_ok else 0):
			_weg(root, punkte[i], punkte[i + 1], weg_mat, z)
		if not route_ok:
			ohne_weg.append(n)
			if "--u109karte" in OS.get_cmdline_user_args():  # wer steht im Weg? (Rechtecke nahe Tor und Ziel)
				for h in hindernis:
					var hr: Rect2 = h[0]
					for q in [raus, z]:
						if h.size() > 2 and hr.grow(4.0).has_point(Vector2(q.x, q.z)):
							print("U109CHECK KARTE ", n, " block ", h[2].get_path(), " ", hr)
		schilder[tor].append([n, (punkte[1] - punkte[0]).normalized()])
	for tor in schilder:
		_wegweiser(root, _weiser_pos(mitte, tor), schilder[tor])
	# sechs Laternen rund um den Platz
	for i in 8:  # Update 109: Laternen zwischen den Toren (vorher standen zwei mitten auf den Wegen)
		var a := PI / 8 + i * PI / 4
		var lat := MeshInstance3D.new()
		lat.mesh = lmesh
		root.add_child(lat)
		lat.global_position = mitte + Vector3(cos(a), 0, sin(a)) * (PLATZ_R + 0.9)
		lat.rotation.y = -a + PI
		if lmesh:
			for si in lmesh.get_surface_count():
				var sm := lmesh.surface_get_material(si)
				if sm and str(sm.resource_name).to_lower().contains("glas"):
					lat.set_surface_override_material(si, glas)
	# vier warme Lichter am Platz (nur nachts an)
	for i in 4:
		var a := PI / 4 + i * PI / 2
		var l := OmniLight3D.new()
		l.light_color = Color(1, 0.75, 0.45)
		l.omni_range = 9.0
		l.light_energy = 0.9
		root.add_child(l)
		l.global_position = mitte + Vector3(cos(a), 0, sin(a)) * (PLATZ_R - 1.0) + Vector3(0, 2.5, 0)
		l.visible = false
		lichter.append(l)



func _weg(root: Node3D, von: Vector3, bis: Vector3, m: Material, ziel := Vector3.INF) -> void:
	var len := von.distance_to(bis)
	if len < 0.5:
		return
	strecken.append([von, bis])
	var dir := (bis - von) / len
	var weg := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.6, 0.04, len + 1.0)
	weg.mesh = bm
	weg.material_override = m
	root.add_child(weg)
	weg.global_position = (von + bis) * 0.5 + Vector3(0, 0.0, 0)  # Update 109: oben 0.02, unter Ring und Platz
	weg.rotation.y = atan2(dir.x, dir.z)
	weg.set_meta("weg_ziel", ziel)  # Update 109: --u109check prüft, ob ein Weg durch ein fremdes Haus läuft
	if ziel != Vector3.INF:
		wege.append([von, bis])


func _tor_dir(a: float) -> Vector3:
	var best: float = VIERTEL[0][1]
	for v in VIERTEL:
		if absf(wrapf(a - float(v[1]), -PI, PI)) < absf(wrapf(a - best, -PI, PI)):
			best = v[1]
	return Vector3(cos(best), 0, sin(best))


## Holztor: zwei Pfosten, Querbalken, ein Schild mit gemaltem Namen und ein Wimpel in der Farbe des Viertels
func _tor(root: Node3D, mitte: Vector3, v: Array) -> void:
	var a: float = v[1]
	var dir := Vector3(cos(a), 0, sin(a))
	var t := Node3D.new()
	root.add_child(t)
	t.global_position = mitte + dir * (PLATZ_R + TOR_R)
	t.rotation.y = atan2(dir.x, dir.z)  # lokales +Z zeigt nach aussen
	t.scale = Vector3.ONE * 1.35
	var holz := _mat(Color(0.45, 0.28, 0.14))
	var hell := _mat(Color(0.72, 0.52, 0.3))
	for sx in [-2.0, 2.0]:
		_teil(t, Vector3(0.28, 3.6, 0.28), Vector3(sx, 1.8, 0), holz)
		_teil(t, Vector3(0.42, 0.2, 0.42), Vector3(sx, 0.1, 0), holz)
	_teil(t, Vector3(4.8, 0.3, 0.34), Vector3(0, 3.55, 0), holz)
	_teil(t, Vector3(3.8, 0.75, 0.12), Vector3(0, 3.0, 0), hell)
	var farbe := _mat(v[2])
	for sx in [-2.0, 2.0]:
		var w := _teil(t, Vector3(0.05, 0.6, 0.4), Vector3(sx, 3.3, 0.0), farbe)
		w.position.z = 0.0
		w.rotation.x = 0.15
	for seite in [1.0, -1.0]:  # gemalter Name auf beiden Seiten des Schilds
		var l := Label3D.new()
		l.text = str(v[0])
		l.font = main.font_bold
		l.font_size = 60  # Update 113: längere Namen passen aufs Brett
		l.pixel_size = 0.005
		l.outline_size = 0
		l.modulate = Color(0.28, 0.15, 0.06)
		l.position = Vector3(0, 3.0, 0.07 * seite)
		l.rotation.y = 0.0 if seite > 0 else PI
		t.add_child(l)


func _teil(p: Node3D, size: Vector3, pos: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	p.add_child(mi)
	return mi


## Update 109: alles, was am Boden steht und wo kein Weg durch darf (Grundriss als Rechteck, dazu die Station, zu der es gehört)
func _hindernisse(mitte: Vector3) -> Array:
	var out := []
	for mi in main.find_children("*", "MeshInstance3D", true, false):
		if not mi.is_visible_in_tree() or mi.mesh == null:
			continue
		if (main.players_node and main.players_node.is_ancestor_of(mi)) or (main.piece_root and main.piece_root.is_ancestor_of(mi)):
			continue
		var w: AABB = mi.global_transform * mi.get_aabb()
		if w.end.y < 0.3 or w.position.y > 1.2 or (minf(w.size.x, w.size.z) > 18.0 and not _in_halle(mi)):
			continue  # Böden und Wege nicht, lange Zäune und die Halle (21 m) schon
		if Vector2(w.position.x - mitte.x, w.position.z - mitte.z).length() > 70.0:
			continue
		var st: Node = null
		var weg := false
		var p: Node = mi
		while p != null and p != main:
			if str(p.name).begins_with("station_"):
				st = p
			weg = weg or p.is_queued_for_deletion()  # alte Wege/Schilder, die gerade abgerissen werden
			p = p.get_parent()
		if weg:
			continue
		out.append([Rect2(w.position.x, w.position.z, w.size.x, w.size.z), st, mi])
	for mmi in main.get_children():  # Update 109: Zaun und Holzstapel im Holzfäller-Viertel (MultiMesh)
		if mmi is MultiMeshInstance3D and mmi.has_meta("camp_mm") and mmi.multimesh:
			var mm: MultiMesh = mmi.multimesh
			for xf in mmi.get_meta("xfs", []):
				var w: AABB = mmi.global_transform * (xf as Transform3D) * mm.mesh.get_aabb()
				out.append([Rect2(w.position.x, w.position.z, w.size.x, w.size.z), null])
	return out


func _in_halle(n: Node) -> bool:
	while n != null and n != main:
		if str(n.name) == "Halle":
			return true
		n = n.get_parent()
	return false


const GITTER := 0.5
const GITTER_R := 72.0  # Halbmesser des Weg-Gitters um die Platz-Mitte
var astar: AStarGrid2D
var gitter_null := Vector2.ZERO
var gitter_mitte := Vector3.ZERO
var rand := WEG_RAND
var route_ok := true
var ohne_weg: Array = []  # Ziele ohne freien Weg (--u109check meldet sie)


func _zelle(p: Vector3) -> Vector2i:
	return Vector2i(floori((p.x - gitter_null.x) / GITTER), floori((p.z - gitter_null.y) / GITTER))


func _welt(c: Vector2i) -> Vector3:
	return Vector3(gitter_null.x + (c.x + 0.5) * GITTER, 0, gitter_null.y + (c.y + 0.5) * GITTER)


func _rect_zellen(r: Rect2) -> Rect2i:
	var a := Vector2i(floori((r.position.x - gitter_null.x) / GITTER), floori((r.position.y - gitter_null.y) / GITTER))
	var b := Vector2i(ceili((r.end.x - gitter_null.x) / GITTER), ceili((r.end.y - gitter_null.y) / GITTER))
	return Rect2i(a, b - a).intersection(astar.region)


## Update 109: Weg-Gitter (AStarGrid2D, läuft in C++): Hindernisse + Platz + Tore sind gesperrt
func _gitter(mitte: Vector3) -> void:
	astar = AStarGrid2D.new()
	gitter_null = Vector2(mitte.x - GITTER_R, mitte.z - GITTER_R)
	var n := int(GITTER_R * 2.0 / GITTER)
	astar.region = Rect2i(0, 0, n, n)
	astar.cell_size = Vector2.ONE
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.default_compute_heuristic = AStarGrid2D.HEURISTIC_EUCLIDEAN
	astar.default_estimate_heuristic = AStarGrid2D.HEURISTIC_EUCLIDEAN
	astar.update()
	gitter_mitte = mitte
	_fuellen(mitte, WEG_RAND)


## Gitter mit Rand r neu sperren (schmaler Rand = Ausweich-Lauf, wenn A* sonst keinen Weg findet)
func _fuellen(mitte: Vector3, r: float) -> void:
	rand = r
	astar.fill_solid_region(astar.region, false)
	_sperren(null, true)
	_baeume_sperren(mitte)
	var pr := ceili((PLATZ_R + 0.6) / GITTER)
	var mc := _zelle(mitte)
	for x in range(-pr, pr + 1):
		for z in range(-pr, pr + 1):
			if Vector2(x, z).length() * GITTER <= PLATZ_R + 0.6 and astar.is_in_boundsv(mc + Vector2i(x, z)):
				astar.set_point_solid(mc + Vector2i(x, z), true)


## Update 109: Waldbäume sind auch Hindernisse (sonst laufen Umwege durch den Wald)
func _baeume_sperren(mitte: Vector3) -> void:
	var rad := GITTER_R + 4.0
	for i in main.t_pos.size():
		var q: Vector2 = main.t_pos[i]
		if absf(q.x - mitte.x) > rad or absf(q.y - mitte.z) > rad or main.t_state[i] != 0:
			continue
		var r: float = main.tree_r(i) + rand
		astar.fill_solid_region(_rect_zellen(Rect2(q.x - r, q.y - r, r * 2.0, r * 2.0)), true)


func _sperren(eigen: Node, an: bool) -> void:
	for h in hindernis:
		if eigen == null or h[1] == eigen:
			astar.fill_solid_region(_rect_zellen((h[0] as Rect2).grow(rand)), an)


func _frei_g(a: Vector3, b: Vector3) -> bool:
	var n := maxi(2, ceili(a.distance_to(b) / (GITTER * 0.5)))
	for i in n + 1:
		var c := _zelle(a.lerp(b, float(i) / n))
		if not astar.is_in_boundsv(c) or astar.is_point_solid(c):
			return false
	return true


func _frei_zelle(p: Vector3) -> Vector2i:
	var c := _zelle(p)
	for r in 14:
		for x in range(-r, r + 1):
			for z in range(-r, r + 1):
				if maxi(absi(x), absi(z)) != r:
					continue
				var q := c + Vector2i(x, z)
				if astar.is_in_boundsv(q) and not astar.is_point_solid(q):
					return q
	return c


## Kürzester freier Weg von raus zur Station (A* im Gitter), dann zu wenigen geraden Stücken gestrafft
func _route(raus: Vector3, z: Vector3, eigen: Node) -> Array:
	var punkte := _route_r(raus, z, eigen)
	for r in [0.82, 0.6]:  # kein Weg mit vollem Rand (enge Gasse): schmaler versuchen, dann Gitter zurück
		if punkte[1] is Vector3:
			break
		_fuellen(gitter_mitte, r)
		punkte = _route_r(raus, z, eigen)
		_fuellen(gitter_mitte, WEG_RAND)
	if not punkte[1] is Vector3:
		route_ok = false  # lieber kein Weg als einer durchs Haus; der Wegweiser zeigt trotzdem hin
		punkte[1] = z - (z - raus).normalized() * 3.0
	return punkte


func _route_r(raus: Vector3, z: Vector3, eigen: Node) -> Array:
	route_ok = true
	if eigen:
		_sperren(eigen, false)  # in die eigene Station darf der Weg hinein
	else:
		for h in hindernis:  # Ziel ohne Station (Denkmal ...): nur sein eigenes Modell freigeben
			var hr: Rect2 = h[0]
			if hr.get_center().distance_to(Vector2(z.x, z.z)) < 2.5 or hr.has_point(Vector2(z.x, z.z)):
				astar.fill_solid_region(_rect_zellen((h[0] as Rect2).grow(rand)), false)
	var ende: Vector3 = z - (z - raus).normalized() * 3.0
	var von := _frei_zelle(raus)
	var bis := _frei_zelle(ende)
	var pfad: PackedVector2Array = astar.get_id_path(von, bis) if von != bis else PackedVector2Array()
	var punkte := [raus]
	if pfad.size() >= 2:
		var roh := []
		for c in pfad:
			roh.append(_welt(Vector2i(c)))
		roh[roh.size() - 1] = ende if _frei_g(roh[roh.size() - 1], ende) else roh[roh.size() - 1]
		var i := 0
		var cur: Vector3 = raus
		while i < roh.size() - 1:
			var j := roh.size() - 1
			while j > i + 1 and not _frei_g(cur, roh[j]):
				j -= 1
			cur = roh[j]
			punkte.append(cur)
			i = j
	else:
		punkte.append(null)  # Marker: kein Weg gefunden
	_sperren(null, true)
	return punkte


func _weiser_pos(mitte: Vector3, tor: Vector3) -> Vector3:
	return mitte + tor * (PLATZ_R + TOR_R + 1.2) + Vector3(-tor.z, 0, tor.x) * 1.75


## Update 109: Wegweiser aus Holz am Tor: Pfahl mit einem Pfeil-Brett je Ziel, in dessen Richtung gedreht
func _wegweiser(root: Node3D, p: Vector3, ziele: Array) -> void:
	var w := Node3D.new()
	root.add_child(w)
	w.global_position = p
	var holz := _mat(Color(0.42, 0.27, 0.14))
	var brett := _mat(Color(0.7, 0.5, 0.29))
	var hoehe := 1.15 + ziele.size() * 0.27
	_teil(w, Vector3(0.16, hoehe + 0.2, 0.16), Vector3(0, (hoehe + 0.2) * 0.5, 0), holz)
	_teil(w, Vector3(0.26, 0.12, 0.26), Vector3(0, hoehe + 0.26, 0), holz)
	for i in ziele.size():
		var dir: Vector3 = ziele[i][1]
		var b := Node3D.new()
		w.add_child(b)
		b.position = Vector3(0, 1.0 + i * 0.27, 0)
		b.rotation.y = atan2(-dir.z, dir.x)  # lokales +X zeigt zum Ziel
		_teil(b, Vector3(1.25, 0.21, 0.05), Vector3(0.72, 0, 0.11), brett)
		var spitze := _teil(b, Vector3(0.15, 0.15, 0.05), Vector3(1.34, 0, 0.11), brett)
		spitze.rotation.z = PI / 4
		for seite in [1.0, -1.0]:
			var l := Label3D.new()
			l.text = str(ziele[i][0])
			l.font = main.font_bold
			l.font_size = 40
			l.pixel_size = 0.0032
			l.outline_size = 0
			l.modulate = Color(0.25, 0.13, 0.05)
			l.position = Vector3(0.7, 0, 0.11 + 0.03 * seite)
			l.rotation.y = 0.0 if seite > 0 else PI
			l.visibility_range_end = 14.0
			b.add_child(l)
