extends Node
## Update 83/109 Camp-Wege, Update 132 neu (Adrian: "alles so eng", "man soll richtig verstehen was was ist"):
## Runder Pflaster-Platz ums Lagerfeuer, vier Tore zu den vier Hauptstraßen, vier am Ringweg und drei Außentore. Die Straßen selbst malt der
## Boden-Shader aus lagerplan.gd, hier stehen Platz, Tore, Laternen und die Strecken für Karte und Straßen-Laternen.

var main: Node
var headless := false
const LP := preload("res://lagerplan.gd")
const PLATZ_R := LP.PLATZ_R
const TRICHTER: Vector3 = preload("res://campmusik.gd").TRICHTER  # der große Liedertrichter steht am Platzrand
## [Aufschrift nach innen, Aufschrift nach außen, Richtung in Grad, Abstand, Farbe, (Ringweg: Versatz nach Süden)]
const TORE := [
	["Handwerk & Spaß", "Dorfplatz", 0.0, PLATZ_R + 2.0, Color(0.95, 0.6, 0.25)],
	["Spielwiese", "Dorfplatz", 90.0, PLATZ_R + 2.0, Color(0.95, 0.8, 0.3)],
	["Handel & Wohnen", "Dorfplatz", 180.0, PLATZ_R + 2.0, Color(0.35, 0.62, 0.95)],
	["Abenteuer", "Dorfplatz", -90.0, PLATZ_R + 2.0, Color(0.3, 0.8, 0.7)],
	["Zur Fabrik", "Handwerk & Spaß", 0.0, LP.TOR_X, Color(0.95, 0.6, 0.25)],
	["Holzfällerviertel", "Spielwiese", 90.0, LP.TOR_R, Color(0.45, 0.85, 0.42)],
	["Ewiger Hain", "Handel & Wohnen", 180.0, LP.TOR_X, Color(0.35, 0.62, 0.95)],
	["Handwerk", "Dorfplatz", 0.0, 3.6, Color(0.95, 0.6, 0.25), LP.RING_R],  # die vier Eingänge vom Ringweg, an Nord- und Südstraße
	["Handel", "Dorfplatz", 180.0, 3.6, Color(0.35, 0.62, 0.95), LP.RING_R],
	["Spaß", "Dorfplatz", 0.0, 3.6, Color(0.7, 0.48, 0.92), -LP.RING_R],
	["Wohnen", "Dorfplatz", 180.0, 3.6, Color(0.92, 0.42, 0.35), -LP.RING_R],
]                       # im Norden steht das Erkundungs-Tor
var mehr := {}          # Update 109: Name -> Weltpunkt, weitere Ziele (viertel.gd)
var wege: Array = []    # [von, bis, Abstand der Laternen von der Straßenmitte] (viertel.gd stellt Laternen daneben)
var strecken: Array = []  # [von, bis, Breite] für die Karten
var ohne_weg: Array = []  # Stationen, die weit von jeder Straße stehen (umgezogen), --u109check zeigt sie
var nodes: Array = []
var key := ""
var lichter: Array = []
var gluehen: Array = []
var acc := 0.0
var tor_holz: Array = []     # Update 159 Camp-Farben: Materialien der Pfosten
var tor_wimpel: Array = []   # [Material, Farbe vom Viertel]
const TORHOLZ := Color(0.45, 0.28, 0.14)
const WAHRZEICHEN := {"Handwerk": "WzHandwerk", "Handel": "WzHandel", "Spaß": "WzSpass", "Wohnen": "WzWohnen"}  # oben auf den Gassen-Toren, von weitem zu sehen


func _ready() -> void:
	headless = DisplayServer.get_name() == "headless"
	for l in LP.linien():
		strecken.append(l)
		wege.append([l[0], l[1], float(l[2]) * 0.5 + 0.8])


func _process(delta: float) -> void:
	if headless or main == null or not main.in_game:
		return
	acc -= delta
	if acc > 0.0:
		return
	acc = 1.0
	if key == "":
		key = "u132"
		_bauen()
	var nacht: bool = main.is_night()
	for l in lichter:
		(l as OmniLight3D).visible = nacht
	for m in gluehen:
		(m as StandardMaterial3D).emission_energy_multiplier = 1.1 if nacht else 0.3


func _mat(c: Color) -> StandardMaterial3D:
	var m: StandardMaterial3D = main._mat(c)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	return m


func _bauen() -> void:
	ohne_weg.clear()
	for k in main.station_pos:
		var nah := false
		for r in [4.0, 8.0, 12.0, 16.0]:
			nah = nah or LP.auf_strasse(main.station_pos[k], r)
		if not nah:
			ohne_weg.append(k)
	if not nodes.is_empty():
		return  # Tore, Platz und Laternen hängen nicht an den Stationen
	var mitte: Vector3 = main._flat(main.FIRE_POS)
	var root := Node3D.new()
	root.name = "CampPlatz"
	main.add_child(root)
	nodes.append(root)
	for t in TORE:
		_tor(root, mitte, t)
	var glas := StandardMaterial3D.new()
	glas.albedo_color = Color(1, 0.7, 0.3)
	glas.emission_enabled = true
	glas.emission = Color(1.0, 0.42, 0.09)
	gluehen.append(glas)
	var lmesh: Mesh = main.glb_mesh("res://models/werkstatt.glb", "GLaterne")
	for p in platz_laternen():  # Laternen am Platzrand zwischen den Toren
		var lat := MeshInstance3D.new()
		lat.mesh = lmesh
		root.add_child(lat)
		lat.global_position = p
		lat.rotation.y = -atan2(p.z - mitte.z, p.x - mitte.x) + PI
		if lmesh:
			for si in lmesh.get_surface_count():
				var sm := lmesh.surface_get_material(si)
				if sm and str(sm.resource_name).to_lower().contains("glas"):
					lat.set_surface_override_material(si, glas)
	for i in 4:  # vier warme Lichter am Platz (nur nachts an)
		var a := PI / 4 + i * PI / 2
		var l := OmniLight3D.new()
		l.light_color = Color(1, 0.75, 0.45)
		l.omni_range = 15.0
		l.light_energy = 0.9
		root.add_child(l)
		l.global_position = mitte + Vector3(cos(a), 0, sin(a)) * (PLATZ_R - 6.0) + Vector3(0, 3.0, 0)
		l.visible = false
		lichter.append(l)


## Update 159: Fahnen und Tore in der gewählten Farbe (durchsichtig = wie am Anfang)
func streichen(fahne: Color, tor: Color) -> void:
	for m in tor_holz:
		m.albedo_color = tor if tor.a > 0.0 else TORHOLZ
	for w in tor_wimpel:
		w[0].albedo_color = fahne if fahne.a > 0.0 else w[1]


const LATERNEN := 16

## Plätze der Laternen am Lagerfeuer-Platz (auch für den Laternen-Opa, dorf.gd). Steht dort etwas, rückt sie ein Stück am Rand oder nach außen weiter.
static func platz_laternen() -> Array:
	var out := []
	for i in LATERNEN:
		for w in range(14):
			var a: float = (i + 0.5) * TAU / LATERNEN + [0.0, 0.03, -0.03, 0.06, -0.06, 0.09, -0.09][w % 7]
			var p: Vector3 = LP.MITTE + Vector3(cos(a), 0, sin(a)) * (PLATZ_R + (0.9 if w < 7 else 1.7))
			var frei: bool = not LP.davor(p) and p.distance_to(LP.MITTE + TRICHTER) > 1.6
			for k in LP.PLAN:
				frei = frei and not LP._drin(LP.PLAN[k], p, 0.75)
			for q in LP.gruppen_pfosten():
				frei = frei and p.distance_to(q) > 0.8
			if frei:
				out.append(p)
				break
	return out


## Füße aller Torpfosten: dort steht weder Laterne noch Deko
static func torfuesse() -> Array:
	var out := []
	for v in TORE:
		var a := deg_to_rad(float(v[2]))
		var dir := Vector3(cos(a), 0, sin(a))
		var quer := Vector3(-dir.z, 0, dir.x) * (3.2 if v.size() > 5 else LP.STR_B * 0.5 + 0.5)
		var m: Vector3 = LP.MITTE + dir * float(v[3]) + Vector3(0, 0, v[5] if v.size() > 5 else 0.0)
		out.append_array([m + quer, m - quer])
	return out


## Holztor über der ganzen Straße: zwei Pfosten, Querbalken, Schild mit gemaltem Namen und Wimpel in der Farbe des Viertels
func _tor(root: Node3D, mitte: Vector3, v: Array) -> void:
	var a := deg_to_rad(float(v[2]))
	var dir := Vector3(cos(a), 0, sin(a))
	var halb: float = 3.2 if v.size() > 5 else LP.STR_B * 0.5 + 0.5
	var t := Node3D.new()
	root.add_child(t)
	t.global_position = mitte + dir * float(v[3]) + Vector3(0, 0, v[5] if v.size() > 5 else 0.0)
	t.rotation.y = atan2(dir.x, dir.z)  # lokales +Z zeigt nach aussen
	var holz := _mat(TORHOLZ)
	var hell: Material = main.schrift.papier()
	var farbe := _mat(v[4])
	tor_holz.append(holz)
	tor_wimpel.append([farbe, v[4]])
	if WAHRZEICHEN.has(v[0]):
		var wz := MeshInstance3D.new()
		wz.name = str(WAHRZEICHEN[v[0]])
		wz.mesh = main.glb_mesh("res://models/camp159.glb", WAHRZEICHEN[v[0]])
		wz.position = Vector3(0, 5.3, 0)
		wz.scale = Vector3.ONE * 1.25
		t.add_child(wz)
	for sx in [-halb, halb]:
		_teil(t, Vector3(0.42, 5.2, 0.42), Vector3(sx, 2.6, 0), holz)
		_teil(t, Vector3(0.64, 0.3, 0.64), Vector3(sx, 0.15, 0), holz)
		var w := _teil(t, Vector3(0.06, 0.9, 0.6), Vector3(sx, 5.65, 0), farbe)
		w.rotation.x = 0.15
	_teil(t, Vector3(halb * 2.0 + 1.0, 0.4, 0.46), Vector3(0, 5.1, 0), holz)
	_teil(t, Vector3(5.8, 1.1, 0.16), Vector3(0, 4.3, 0), hell)
	for seite in [1.0, -1.0]:  # gemalter Name auf beiden Seiten des Schilds: vom Platz aus sieht man, wohin es geht
		var l := Label3D.new()
		l.text = str(v[1] if seite > 0 else v[0])
		l.font = main.font_bold
		l.font_size = 96
		l.pixel_size = 0.0056 if l.text.length() < 16 else 0.0048
		l.set_meta("schrift_frei", true)
		l.outline_size = 0
		l.modulate = Color(0.2, 0.1, 0.03)
		l.position = Vector3(0, 4.3, 0.1 * seite)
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
