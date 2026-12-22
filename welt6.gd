extends Node
## Update 115 "Kleine Sachen groß" (Adrian: Wünsche wurden immer zu klein gebaut). Verteiler für sechs Teile:
## - kisten6.gd  Baumkisten mit Seltenheit (Farben), Schloss + Team-Schlüsselbund, Brecheisen-Animation, Inhalt fliegt raus
## - ritz6.gd    Namen ritzen mit Sinn: Freunde ritzen dazu (Herz), Erinnerungs-Stümpfe, Ritz-Sammlung als Tafel im Camp
## - spiel6.gd   Wind mit Folgen (Böen: Bäume fallen schneller, Späne fliegen, Windrad an der Mühle), Laub-Sprung,
##               Schlammrutschen, Fußspuren, Matsch am Outfit, Waschbach
## - hacke6.gd   Spitzhacke mit eigenem Weg: Erzfelsen im Wald, Hacken-Stufe, Erz-Bank mit Upgrade-Fenster
## - bau6.gd     Holz als Baumaterial: Baustellen mit Gerüst, Stämme aus dem Rucksack einbauen, Teil wächst hoch
## - orte6.gd    die letzten Fenster ohne Ort: Lesepult (Tagebuch), Kartentisch (Weltkarte), Team-Brett
## Gemeinsamer Spielstand: main.prog.w6 (Host schreibt, sync_prog verteilt). Modelle: art/welt6.py -> models/welt6.glb.

var main: Node
var headless := DisplayServer.get_name() == "headless"
const GLB := "res://models/welt6.glb"
const PLATZ_GLB := "res://models/platz.glb"  # Update 149: art/platz.py

var kisten: Node
var ritz: Node
var spiel: Node
var hacke: Node
var bau: Node
var orte: Node
var teile: Array = []
var dirty := false
var sync_t := 0.0
var karte_mein := false


func _ready() -> void:
	for p in [["kisten", preload("res://kisten6.gd")], ["ritz", preload("res://ritz6.gd")], ["spiel", preload("res://spiel6.gd")],
			["hacke", preload("res://hacke6.gd")], ["bau", preload("res://bau6.gd")], ["orte", preload("res://orte6.gd")]]:
		var n: Node = p[1].new()
		n.name = str(p[0]).capitalize()
		n.set("main", main)
		n.set("w", self)
		add_child(n)
		set(str(p[0]), n)
		teile.append(n)


func bauen() -> void:
	for t in teile:
		if t.has_method("bauen"):
			t.bauen()


func klaenge(rate: int) -> void:
	# Klopf: Hammer auf Holz
	var n := int(rate * 0.18)
	var b := PackedFloat32Array()
	b.resize(n)
	for i in n:
		var t := float(i) / n
		b[i] = (sin(TAU * 420.0 * float(i) / rate) * 0.6 + randf_range(-0.4, 0.4)) * exp(-t * 18.0)
	main.sfx["klopf"] = main._wav(b, rate)
	# Knack: Deckel springt auf
	n = int(rate * 0.25)
	b = PackedFloat32Array()
	b.resize(n)
	for i in n:
		var t := float(i) / n
		b[i] = (randf_range(-1.0, 1.0) * exp(-t * 30.0) + sin(TAU * (900.0 - 600.0 * t) * float(i) / rate) * 0.4 * exp(-t * 9.0)) * 0.8
	main.sfx["knack"] = main._wav(b, rate)
	# Pling: Münze / Erz
	n = int(rate * 0.4)
	b = PackedFloat32Array()
	b.resize(n)
	for i in n:
		var t := float(i) / n
		b[i] = (sin(TAU * 1320.0 * float(i) / rate) + 0.5 * sin(TAU * 1980.0 * float(i) / rate)) * exp(-t * 8.0) * 0.45
	main.sfx["pling"] = main._wav(b, rate)


## Gemeinsame Daten (Host schreibt, sync_prog verteilt)
func d() -> Dictionary:
	if not main.prog.has("w6") or typeof(main.prog.w6) != TYPE_DICTIONARY:
		main.prog["w6"] = {}
	return main.prog.w6


## Host: Spielstand gebündelt verteilen
func senden() -> void:
	dirty = true


func _process(delta: float) -> void:
	if main == null or not main.in_game:
		return
	if dirty and multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		sync_t -= delta
		if sync_t <= 0.0:
			sync_t = 0.8
			dirty = false
			main.sync_prog.rpc(main.prog)
	if headless:
		return
	_karte()


## Pyramiden-Prinzip: die Teile sagen, ob man gerade auf eins ihrer Dinge schaut -> Karte daneben
func _karte() -> void:
	var st = main.stationen
	if st == null:
		return
	var k: Array = []
	if main.overlay_kind == "" and not main.build_mode:
		for t in teile:
			if t.has_method("blick"):
				k = t.blick()
				if not k.is_empty():
					break
	if not k.is_empty():
		st.fremd = k
		karte_mein = true
	elif karte_mein:
		karte_mein = false
		st.fremd = []


## Schaut die Kamera des Spielers auf diesen Punkt (in Reichweite)?
func schaut(wp: Vector3, reich: float, genau := 0.85) -> bool:
	var lp = main.local_player
	if lp == null or not is_instance_valid(lp) or lp.cam == null:
		return false
	if main._flat(lp.global_position).distance_to(main._flat(wp)) > reich:
		return false
	return main.interact.blick(wp, self) > genau


## Freien Platz suchen (nichts darf ineinander stecken): Ringe um mitte, Vorderseite (-Z) zeigt zu zu
func platz(n: Node3D, aabb: AABB, mitte: Vector3, radien: Array, zu: Vector3) -> void:
	if main.lager_platz(n, aabb):  # Update 132: fester Platz im Lagerplan
		return
	var alle: Array = main.find_children("*", "MeshInstance3D", true, false)
	var best := 1e9
	var wahl := n.position
	var dw := n.rotation.y
	for r in radien:
		for w in 24:
			var ang := w * TAU / 24.0 + float(r) * 0.37
			var p: Vector3 = mitte + Vector3(cos(ang), 0, sin(ang)) * float(r)
			p.y = 0.0
			n.position = p
			var v: Vector3 = Vector3(zu.x, 0, zu.z) - p
			n.rotation.y = atan2(v.x, v.z) + PI if v.length() > 0.5 else 0.0
			var s: float = main.lplan.strafe(n, aabb) + main.stationen._treffer(n, alle, aabb).size() * 1000.0 + p.distance_to(mitte) + (500.0 if main._tree_near(p, aabb.size.x * 0.6) else 0.0)
			if s < best:
				best = s
				wahl = p
				dw = n.rotation.y
	n.position = wahl
	n.rotation.y = dw


## Welt-Modell aus welt6.glb (mit Kollision als Kiste, wenn box.size > 0)
func modell(name: String, parent: Node, pos := Vector3.ZERO, box := AABB(), glb := GLB) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(glb, name)
	mi.position = pos
	parent.add_child(mi)
	if box.size != Vector3.ZERO:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = box.size
		cs.shape = bs
		cs.position = box.get_center()
		body.add_child(cs)
		mi.add_child(body)
	return mi


func schild(text: String, pos: Vector3, parent: Node, size := 28, col := Color(0.28, 0.15, 0.05)) -> Label3D:
	var l := Label3D.new()
	l.font = main.font_bold
	l.text = text
	l.font_size = size
	l.pixel_size = 0.0045
	l.modulate = col
	l.outline_size = 0
	l.position = pos
	l.rotation.y = PI
	parent.add_child(l)
	return l


# ================================================================ Haken aus main

func target(pos: Vector3) -> Array:
	for t in teile:
		if t.has_method("target"):
			var r: Array = t.target(pos)
			if not r.is_empty():
				return r
	return []


func prompt(t: Array) -> String:
	var n: Node = get(str(t[1]))
	return n.prompt(t) if n else ""


func use(t: Array) -> void:
	var n: Node = get(str(t[1]))
	if n:
		n.use(t)


## Neuer Mitspieler
func sync_neu(id: int) -> void:
	for t in teile:
		if t.has_method("sync_neu"):
			t.sync_neu(id)


## Wind macht Bäume schneller fällig (Host, aus req_chop)
func wind_dmg() -> float:
	return spiel.wind_dmg() if spiel else 1.0


# ================================================================ Selbsttest + Prüfung

func selbsttest(fails: Array) -> void:
	for t in teile:
		if t.has_method("selbsttest"):
			t.selbsttest(fails)
	print("SELFTEST welt6 geprüft (%d Teile)" % teile.size())


## --u115check: steckt eins der neuen Modelle in etwas anderem?
func pruef() -> Array:
	var out := []
	var alle: Array = main.find_children("*", "MeshInstance3D", true, false)
	for t in teile:
		if t.has_method("plaetze"):
			for p in t.plaetze():
				for z in main.stationen._treffer(p[0], alle, p[1]):
					out.append([str(p[0].name), z])
	return out
