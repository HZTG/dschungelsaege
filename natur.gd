extends Node
## Update 132 Natur-Ecke im Camp: Laube mit der Bonsai-Bank, links und rechts je ein Buchpult.
## - bonsai.gd     eigener kleiner Baum je Spieler: biegen, schneiden, drehen, Schale wählen, einmal am Tag gießen
## - blaetter.gd   Blätter-Album (grünes Buch): gepresste Blätter je Baumsorte und Größe
## - morgenrot.gd  Morgenrot-Bäume: seltene Bäume, die nur zum Sonnenaufgang glühen
## - wiesen.gd     Blumenwiesen an den Zonen-Grenzen
## - buch.gd       das Buch vor den Augen (auch fürs Foto-Album aus fotos.gd, rotes Buch)

var main: Node
var fk: Node
var headless := DisplayServer.get_name() == "headless"

const GLB := "natur"
const PLATZ := AABB(Vector3(-5.1, 0.1, -2.2), Vector3(10.2, 3.1, 3.6))  # mit Rand, damit kein Camp-Weg ein Pult streift
const PULT := {"blatt": Vector3(-3.65, 0, 0), "foto": Vector3(3.65, 0, 0)}
const EINBAND := {"blatt": Color(0.26, 0.46, 0.24), "foto": Color(0.62, 0.2, 0.16)}

var node: Node3D
var bonsai: Node
var blaetter: Node
var morgenrot: Node
var wiesen: Node
var buch: Node
var platz_t := 0.0
var platziert := 0
var _mats := {}


func _ready() -> void:
	for d in [["buch", "Buch"], ["blaetter", "Blaetter"], ["bonsai", "Bonsai"], ["morgenrot", "Morgenrot"], ["wiesen", "Wiesen"]]:
		var n: Node = load("res://%s.gd" % d[0]).new()
		n.name = d[1]
		n.set("main", main)
		n.set("fk", fk)
		n.set("natur", self)
		set(d[0], n)
		add_child(n)


## Material aus der GLB in eigener Farbe (einmal je Farbe, behält die Pixel-Textur)
func farbmat(mesh: Mesh, si: int, c: Color) -> Material:
	var key := "%s_%s" % [mesh.surface_get_material(si).resource_name, c.to_html()]
	if not _mats.has(key):
		var m := mesh.surface_get_material(si).duplicate() as StandardMaterial3D
		m.albedo_color = c
		_mats[key] = m
	return _mats[key]


## Teil aus der GLB, die Fläche mit diesem Material-Namen bekommt die Farbe
func teil(parent: Node3D, mesh: String, pos: Vector3, tint := "", c := Color.WHITE) -> MeshInstance3D:
	var mi: MeshInstance3D = fk.teil(parent, GLB, mesh, pos)
	if tint != "" and mi.mesh:
		for si in mi.mesh.get_surface_count():
			if mi.mesh.surface_get_material(si).resource_name.begins_with(tint):
				mi.set_surface_override_material(si, farbmat(mi.mesh, si, c))
	return mi


func bauen() -> void:
	node = Node3D.new()
	node.name = "NaturEcke"
	main.add_child(node)
	fk.teil(node, "wohnen", "NaturLaube", Vector3.ZERO)  # Update 149: Mondtor-Laube (art/wohnen.py)
	fk.schild(node, "BONSAI-BANK", Vector3(0, 0.635, -0.47), 30, Color(0.95, 0.88, 0.7))
	for k in PULT:
		fk.teil(node, "wohnen", "NaturPult", PULT[k])
		teil(node, "AlbumBuch", PULT[k] + Vector3(0, 1.075, -0.02), "EinbandTint", EINBAND[k]).rotation.x = -0.35
		fk.schild(node, "BLÄTTER" if k == "blatt" else "FOTOS", PULT[k] + Vector3(0, 0.58, -0.29), 30, Color(0.3, 0.18, 0.08))
	fk.kollision(node, [[Vector3(5.7, 0.84, 1.1), Vector3(0, 0.42, 0)], [Vector3(5.7, 2.9, 0.18), Vector3(0, 1.45, 0.75)],
		[Vector3(0.62, 1.1, 0.52), PULT.blatt + Vector3(0, 0.55, 0)], [Vector3(0.62, 1.1, 0.52), PULT.foto + Vector3(0, 0.55, 0)]])
	bonsai.bauen()
	_platz()


func _platz() -> void:
	fk.platz(node, PLATZ, [28.0, 32.0, 36.0, 41.0, 46.0, 52.0], platziert >= 2)


func _process(delta: float) -> void:
	if node == null or not main.in_game:
		return
	platz_t += delta
	if (platziert == 0 and platz_t > 11.3) or (platziert == 1 and platz_t > 13.8):
		platziert += 1
		_platz()
	if headless or not fk.nah(node, 9.0):
		return
	var t := target(Vector3.ZERO)
	if not t.is_empty():
		_karte(t)


func _karte(t: Array) -> void:
	match str(t[0]):
		"blatt":
			fk.karte(node.global_transform * (PULT.blatt + Vector3(0, 1.75, 0)), "pc_beet", "[b]Blätter-Album[/b]\n%d von %d Blättern gepresst.\nBeim Fällen segelt manchmal ein neues Blatt herunter." % [blaetter.zahl(main.local_player.player_name), blaetter.alle()])
		"foto":
			fk.karte(node.global_transform * (PULT.foto + Vector3(0, 1.75, 0)), "st_trophaeen", "[b]Foto-Album[/b]\n%d Fotos eingeklebt.\n[P] Kamera, [1] wechselt zu Frei und Selfie." % fk.fotos.album().size())
		"bonsai":
			bonsai.karte(int(t[1]))


func target(_pos: Vector3) -> Array:
	if node == null or not fk.nah(node, 7.0):
		return []
	for k in PULT:
		if fk.schaut(node.global_transform * (PULT[k] + Vector3(0, 1.1, 0)), 2.6, 0.9):
			return [k]
	var i: int = bonsai.ziel()
	return ["bonsai", i] if i >= 0 else []


func prompt(t: Array) -> String:
	match str(t[0]):
		"blatt":
			return "[E] Blätter-Album aufschlagen"
		"foto":
			return "[E] Foto-Album aufschlagen"
	return bonsai.prompt(int(t[1]))


func use(t: Array) -> void:
	match str(t[0]):
		"blatt":
			blaetter.oeffnen()
		"foto":
			fk.fotos.album_oeffnen()
		"bonsai":
			bonsai.use(int(t[1]))


## Kamera dreht sich zum Ding, damit es neben dem Fenster-Blatt steht
func blick(ziel: Vector3) -> void:
	var lp = main.local_player
	if lp == null:
		return
	var y0: float = lp.yaw
	var d: float = wrapf(main._yaw_to(lp.global_position, ziel) - 0.42 - y0, -PI, PI)
	create_tween().tween_method(func(x: float): lp.yaw = x, y0, y0 + d, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


## Host: Baum idx gefällt
func on_fell(s: int, idx: int) -> void:
	var glut: bool = morgenrot.on_fell(s, idx)
	blaetter.on_fell(s, idx, glut)


func selbsttest() -> Array:
	return bonsai.selbsttest() + blaetter.selbsttest() + morgenrot.selbsttest() + wiesen.selbsttest()


func innen_check() -> Array:
	return fk.innen(node)


func posen() -> void:
	for m in [bonsai, blaetter, morgenrot, wiesen]:
		m.posen()
