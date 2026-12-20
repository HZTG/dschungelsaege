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
	["Wohnviertel", 0.0, Color(0.35, 0.55, 0.85)],          # Osten: Rucksack, Kleiderschrank, Trophaeen, Helfer-Markt, Tierhaus
	["Handelsplatz", PI / 2, Color(0.9, 0.7, 0.25)],        # Sueden: Muehle, Auktion, Werkstatt, Luftschiff, Bertas Brot
	["Handwerker-Gasse", PI, Color(0.85, 0.35, 0.2)],       # Westen: Schmiede, Werkbank, Erfinder, Schreinerei, Holzlager
	["Spielwiese", -PI / 2, Color(0.4, 0.75, 0.35)],        # Norden: Gluecksrad, Teich, Teleporter, Altar, Denkmal
]
const TOR_R := 2.2  # Abstand des Tors vom Platzrand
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
	aussen.position = mitte + Vector3(0, 0.02, 0)
	root.add_child(aussen)
	var platz := MeshInstance3D.new()
	platz.mesh = main._cyl(PLATZ_R, PLATZ_R, 0.04, 40)
	platz.material_override = _mat(Color(0.5, 0.43, 0.34))
	platz.position = mitte + Vector3(0, 0.035, 0)
	root.add_child(platz)
	var ziele := {}
	for s in ZIELE:
		if main.station_pos.has(s):
			ziele[str(main.BUILDINGS[s].name) if main.BUILDINGS.has(s) else s] = main._flat(main.station_pos[s])
	for n in EXTRA:
		ziele[n] = EXTRA[n]
	var weg_mat := _mat(Color(0.43, 0.33, 0.22))
	var glas := StandardMaterial3D.new()
	glas.albedo_color = Color(1, 0.8, 0.4)
	glas.emission_enabled = true
	glas.emission = Color(1, 0.7, 0.3)
	gluehen.append(glas)
	var lmesh: Mesh = main.glb_mesh("res://models/werkstatt.glb", "GLaterne")
	for v in VIERTEL:
		_tor(root, mitte, v)
	for n in ziele:
		var z: Vector3 = ziele[n]
		var d := z - mitte
		var dist := d.length()
		if dist < PLATZ_R + 5.0:
			continue
		var dir := d / dist
		var tor := _tor_dir(atan2(d.z, d.x))
		var tp: Vector3 = mitte + tor * (PLATZ_R + TOR_R)
		# erst vom Platz gerade durchs Tor, dann zur Station
		_weg(root, mitte + tor * (PLATZ_R + 0.3), tp, weg_mat)
		dir = (z - tp).normalized()
		var von := tp
		var bis := z - dir * 3.0
		var len := von.distance_to(bis)
		if len < 1.0:
			continue
		_weg(root, von, bis, weg_mat)
		# kleines Schild am Weg-Anfang, nur aus der Naehe lesbar
		var sch: Label3D = main._label(n, Vector3.ZERO, root, 26)
		sch.global_position = von + dir * 0.8 + Vector3(0, 0.9, 0)
		sch.visibility_range_end = 9.0
		sch.visibility_range_end_margin = 2.0
		sch.modulate = Color(1, 0.92, 0.75)
	# sechs Laternen rund um den Platz
	for i in 6:
		var a := PI / 6 + i * TAU / 6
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



func _weg(root: Node3D, von: Vector3, bis: Vector3, m: Material) -> void:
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
	weg.global_position = (von + bis) * 0.5 + Vector3(0, 0.03, 0)
	weg.rotation.y = atan2(dir.x, dir.z)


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
		l.font_size = 72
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
