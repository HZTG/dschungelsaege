extends Node
## Update 166: die Winterinsel. Schneetannen (der Schnee fällt dir auf den Kopf), Eisbäume (zerspringen), drei Riesentannen mit
## Lichtern, Pinguine, die alles nachmachen, Hauke Frost (ein alter Freund von Opa) und drei Feuerstellen: je Feuer reicht ein Schlag
## weniger. Eigenes Holz ("Scheite") für Feuer und Luftpumpe. Kleine Ziele der Reihe nach (ZIELE), sie stehen auf dem Schild am Steg.
## Gebaut wird erst bei der Ankunft (errichten) und danach wieder abgerissen (weg). Baum-Treffer zählt nur der Host.

const M := Vector3(0, 0, -1900)          # Mitte der Insel, Süden (+Z) = Steg
const R := 46.0
const LANDUNG := Vector3(0, 0.12, -1847)
const SICHT := 210.0
const TIEF := -8.0                       # Meeresboden (main._build_inseln)
const FEUER := [Vector3(4.5, 0, 21), Vector3(-23, 0, -7), Vector3(21, 0, -13)]
const Schnee := preload("res://insel_schnee.gd")
const FEUER_KOST := 8
const RIESEN := [Vector3(-1, 0, -29), Vector3(-32, 0, 9), Vector3(32, 0, 7)]
const RIESEN_HIEBE := 12
const HUETTE := Vector3(-14, 0, 21)
const HUETTE_RY := PI + 0.6
const FIETE := Vector3(-9.6, 0, 26.2)
const REGAL := Vector3(-20.5, 0, 28.5)
const TEICH := Vector3(6, 0, 1)
const SCHILD := Vector3(3.6, 0, 39)
const BAUM_N := 34
const HIEBE := 6
const NEU_S := 70.0                      # so schnell wächst ein Baum nach
const PINGUINE := 8
const LEINE := 5.0
const ZIELE := [
	["hallo", 1, "Sag Hauke Frost hallo", "Er steht vor seiner Hütte."],
	["baum", 5, "Fäll 5 Bäume auf der Insel", "Schneetannen und Eisbäume zählen beide."],
	["feuer", 1, "Bau eine Feuerstelle", "Du brauchst 8 Scheite von den Bäumen hier."],
	["tanz", 1, "Tanz vor den Pinguinen", "Sie machen alles nach, was du tust."],
	["licht", 3, "Bring drei Riesentannen zum Leuchten", "Hack dagegen, dann gehen die Lichter an."],
	["funde", 3, "Hol 3 Fundstücke aus dem Wrack", "Spring beim Floß ins Wasser."],
	["feuer", 3, "Lass alle drei Feuer brennen", "Jedes Feuer macht euch stärker."],
	["funde", 8, "Hol alle 8 Fundstücke", "Eine bessere Luftpumpe hilft dir beim Tauchen."],
]
const FIETE_SAGT := [
	"Na so was, Besuch! Ich bin Hauke Frost. Mit Opa Ewald habe ich früher Bäume gefällt. Er war immer brummig, ich hatte immer kalte Füße.",
	"Die Bäume hier sind anders. Pass auf deinen Kopf auf! Und die Eisbäume gehen kaputt wie Omas Vase.",
	"Holz hast du. Jetzt mach mal ein Feuer an. An warmen Händen klebt die Axt nicht fest.",
	"Siehst du die Pinguine? Die machen alles nach. Tanz ihnen doch mal was vor!",
	"In den Riesentannen hängen alte Lichter. Opa und ich haben sie aufgehängt. Hau mal kräftig dagegen!",
	"Beim Floß liegt mein altes Schiff unter Wasser. Ja, ich war der Kapitän. Nein, ich will nicht darüber reden.",
	"Drei Feuer, dann ist es hier so gemütlich wie bei Opa am Lagerfeuer.",
	"Da unten liegt noch mehr. Auch Opas Taschenuhr. Die sucht er seit vierzig Jahren!",
	"Alles gefunden! Pip kommt mit euch nach Hause. Er passt jetzt auf euer Schiff auf. Grüß mir den alten Brummbär!",
]

var main: Node
var insel: Node
var headless := DisplayServer.get_name() == "headless"
var node: Node3D
var baeume: Array = []         # [{p, art, r, h, gr, ry}] art 0 Schneetanne, 1 Eisbaum, 2 Riesentanne
var hiebe: Array = []          # Host und alle: Treffer je Baum
var weg_bis: Array = []        # Host: ms, bis er nachwächst, 0 = steht
var steht: Array = []          # alle
var b_node: Array = []         # [{n, schnee, body, stumpf}]
var riesen: Array = []         # [{licht, stern, lampe}]
var feuer: Array = []          # [{holz, flamme, licht, rauch}]
var fiete: Array = []          # [Rumpf, Kopf, Arm]
var ping: Array = []
var schild: Label3D
var regal: Node3D
var stapel: Array = []
var flocken: CPUParticles3D
var splitter: Array = []       # [Node, Geschwindigkeit]
var split_t := 0.0
var muetzen: Array = []        # [Schneehaufen auf dem Kopf, Rest-Zeit]
var spur: Array = []           # die letzten zwei Sekunden vom Vorbild
var spur_t := 0.0
var vorbild: Node3D
var uhr := 0.0
var host_t := 0.0
var last_ms := {}
var tanz_t := 0.0
var bild_t := 0.0


var tag: Node                     # hauke_tag.gd: jeden Camp-Tag eine Aufgabe, wenn die acht Ziele geschafft sind (Update 180)
var land: Node3D                  # Hügel, kleine Hütten, Schatten und Spuren (insel_schnee.gd)


func _ready() -> void:
	_baeume_setzen()
	tag = preload("res://hauke_tag.gd").new()
	tag.name = "HaukeTag"
	tag.main = main
	tag.insel = insel
	tag.ort = self
	add_child(tag)


## Plätze sind auf jedem Rechner gleich
func _baeume_setzen() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1660
	var frei := [[HUETTE, 6.5], [FIETE, 4.0], [REGAL, 4.5], [TEICH, 8.5], [SCHILD, 4.0], [Vector3(0, 0, 36), 7.0], [Vector3(0, 0, 28), 5.0], [Vector3(41, 0, -4), 6.0]] + Schnee.frei()
	for p in FEUER:
		frei.append([p, 4.6])
	for p in RIESEN:
		frei.append([p, 8.2])
	frei.append_array(preload("res://rodeln.gd").frei() + preload("res://schneeball.gd").frei() + preload("res://hauke_tag.gd").frei())  # Update 168, 180
	var versuche := 0
	while baeume.size() < BAUM_N and versuche < 3000:
		versuche += 1
		var a := rng.randf() * TAU
		var p := Vector3(cos(a), 0, sin(a)) * sqrt(rng.randf()) * (R - 5.0)
		if frei.any(func(e): return p.distance_to(e[0]) < e[1]) or baeume.any(func(b): return b.p.distance_to(p) < 5.2):
			continue
		var gr := rng.randf_range(0.85, 1.35)
		var eis: bool = p.x > 4.0 and p.z < 12.0 or rng.randf() < 0.15
		baeume.append({"p": p, "art": 1 if eis else 0, "r": (0.42 if eis else 0.36) * gr, "h": (4.9 if eis else 6.4) * gr, "gr": gr, "ry": rng.randf() * TAU})
	for p in RIESEN:
		baeume.append({"p": p, "art": 2, "r": 1.15, "h": 21.0, "gr": 1.0, "ry": 0.3})
	for b in baeume:
		hiebe.append(0)
		weg_bis.append(0)
		steht.append(true)


func hier(p: Vector3) -> bool:
	return main._flat(p).distance_to(M) < 110.0


func st(k: String, sonst = 0):
	return insel.st(k, sonst)


func feuer_n() -> int:
	return int(st("feuer", [0, 0, 0]).reduce(func(a, b): return int(a) + int(b), 0))


func licht_n() -> int:
	return int(st("licht", [0, 0, 0]).reduce(func(a, b): return int(a) + int(b), 0))


## Je brennendem Feuer reicht ein Schlag weniger
func braucht(i: int) -> int:
	return RIESEN_HIEBE if baeume[i].art == 2 else maxi(2, HIEBE - feuer_n())


# ================================================================ Bauen

func strom(p: Vector3) -> void:
	var weit: float = main._flat(p).distance_to(M)
	if node == null and weit < SICHT and insel.offen():
		errichten()
		var lp = main.local_player   # wer hier wieder einsteigt, ist schon durch den fehlenden Boden gefallen
		if lp and weit < R and lp.global_position.y < 0.0:
			lp.global_position.y = 0.3
			lp.velocity = Vector3.ZERO
	elif node and weit > SICHT + 30.0:
		weg()


func weg() -> void:
	tag.weg()
	if node:
		node.queue_free()
		node = null
	b_node = []
	riesen = []
	feuer = []
	fiete = []
	ping = []
	stapel = []
	splitter = []
	muetzen = []
	vorbild = null


func errichten() -> void:
	if node:
		return
	node = Node3D.new()
	node.name = "Winterinsel"
	main.add_child(node)
	node.position = M
	insel.rohr(R, 4.0, Vector3(0, -4, 0), node)
	insel.kiste(Vector3(2.6, 0.3, 13.0), Vector3(0, -0.05, 51.0), node)
	land = Schnee.new()
	land.ort = self
	land.main = main
	node.add_child(land)
	land.errichten()
	if headless:
		return
	var t: Callable = insel.teil
	var boden: MeshInstance3D = t.call("Wehe1", node)
	boden.mesh = _boden_mesh()
	boden.scale = Vector3(R, 1, R)
	for i in boden.mesh.get_surface_count():
		var m := boden.mesh.surface_get_material(i)
		if m and m.resource_name in ["InselTop", "Sand"]:
			boden.set_surface_override_material(i, land.stoff_fuer_boden)
	_scheibe(TEICH, 6.6, Color(0.62, 0.85, 0.97), 0.03, 0.12)
	for k in 9:   # getrampelter Pfad vom Steg zur Mitte
		_scheibe(Vector3(sin(k * 1.7) * 0.7, 0, 42.0 - k * 4.2), 1.5 + 0.3 * (k % 2), Color(0.72, 0.8, 0.92), 0.015 + 0.002 * (k % 3), 0.9)
	var steg: MeshInstance3D = t.call("Stumpf", node, Vector3(0, 0.12, 57))
	steg.mesh = main.glb_mesh("res://models/inseln.glb", "Steg")
	var s: Node3D = insel.schiff(node, 5)
	s.position = Vector3(-4.5, -0.45, 57)
	insel.kiste(Vector3(5.2, 4.0, 14.0), Vector3(-4.5, 1.0, 57), node)
	# Hütte, Fiete, Regal, Schild
	t.call("Huette", node, HUETTE, HUETTE_RY)
	insel.kiste(Vector3(5.6, 5.0, 4.8), HUETTE + Vector3(0, 2.5, 0), node, HUETTE_RY)
	_licht(HUETTE + Basis(Vector3.UP, HUETTE_RY) * Vector3(1.2, 1.8, -3.0), Color(1, 0.75, 0.4), 9.0, 1.6)
	var fn := Node3D.new()
	node.add_child(fn)
	fn.position = FIETE
	fn.rotation.y = PI + 0.25
	fiete = [t.call("FieteRumpf", fn), t.call("FieteKopf", fn, main.glb_pos(insel.GLB, "FieteKopf")), t.call("FieteArm", fn, main.glb_pos(insel.GLB, "FieteArm")), fn]
	insel.rohr(0.4, 1.9, FIETE, node)
	regal = Node3D.new()
	node.add_child(regal)
	regal.position = REGAL
	regal.rotation.y = PI + 0.7
	t.call("Fundregal", regal)
	insel.kiste(Vector3(4.2, 2.6, 1.0), REGAL + Vector3(0, 1.3, 0), node, PI + 0.7)
	var zs: Node3D = t.call("Zielschild", node, SCHILD, PI)
	insel.kiste(Vector3(3.0, 2.8, 0.3), SCHILD + Vector3(0, 1.4, 0), node)
	schild = insel.schild(zs, 25)
	t.call("Schneemann", node, Vector3(-4.6, 0, 37), PI - 0.4)
	insel.rohr(0.7, 2.6, Vector3(-4.6, 0, 37), node)
	for k in 10:   # Holzstapel neben der Hütte zeigt die Scheite
		var h: MeshInstance3D = t.call("Scheit", node, HUETTE + Basis(Vector3.UP, HUETTE_RY) * Vector3(3.5 + 0.33 * (k % 4), 0.02 + 0.3 * (k / 4), -1.2), HUETTE_RY, 1.1, false)
		stapel.append(h)
	# Schneewehen am Rand und Steine
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for k in 22:
		var a := k * TAU / 22.0 + rng.randf_range(-0.08, 0.08)
		if absf(wrapf(a - PI / 2.0, -PI, PI)) < 0.22 or absf(wrapf(a, -PI, PI)) < 0.2 or absf(wrapf(a + PI / 2.0, -PI, PI)) < 0.46:   # Steg, Tauchplatz und Rodelberg bleiben frei
			continue
		var w: MeshInstance3D = t.call(["Wehe1", "Wehe2", "SchneeStein"][k % 3], node, Vector3(cos(a), 0, sin(a)) * (R - rng.randf_range(2.6, 4.2)), rng.randf() * TAU, rng.randf_range(0.7, 1.15) * (1.4 if k % 3 == 2 else 1.0))
		w.visibility_range_end = 180.0
	for i in baeume.size():
		_baum_bauen(i)
	for i in FEUER.size():
		_feuer_bauen(i)
	for i in PINGUINE:
		var pi := pinguin(node, i % 3 == 0)
		var a := i * TAU / PINGUINE
		var heim := TEICH + Vector3(cos(a), 0, sin(a)) * (4.0 + (i % 2) * 2.6)
		pi.position = heim
		ping.append({"n": pi, "heim": heim, "i": i, "t": i * 1.7, "gleit": 0.0})
	for k in 22:
		splitter.append([t.call("EisSplitter", node, Vector3(0, -20, 0), 0.0, 1.0, false), Vector3.ZERO])
	flocken = insel.d.spaet.dinge.values()[0].staub(Vector3(0, 16, 0), Color(1, 1, 1), 70 if main.mobile else 200, 9.0, Vector3(0.6, -1.4, 0.2), 1.0, 0.11, 0.1, node)
	flocken.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	flocken.emission_box_extents = Vector3(24, 3, 24)
	flocken.preprocess = 6.0
	insel.wrack.errichten(node)
	tag.bauen(node)
	zeigen()


## Die Insel aus inseln.glb mit steiler Küste bis zum Meeresboden, sonst sieht man sie beim Tauchen von unten
func _boden_mesh() -> ArrayMesh:
	var alt: Mesh = main.glb_mesh("res://models/inseln.glb", "Insel")
	var neu := ArrayMesh.new()
	for i in alt.get_surface_count():
		var a := alt.surface_get_arrays(i)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		for k in v.size():
			var r := Vector2(v[k].x, v[k].z).length()
			var f := (1.0 + (r - 1.0) * 0.2) / r if r > 1.0 else 1.0
			v[k] = Vector3(v[k].x * f, v[k].y if v[k].y > -1.1 else TIEF - 0.3, v[k].z * f)
		a[Mesh.ARRAY_VERTEX] = v
		neu.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		neu.surface_set_material(i, alt.surface_get_material(i))
	return neu


func _scheibe(p: Vector3, r: float, c: Color, h: float, rau: float) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r + 0.1
	cm.height = 0.05
	cm.radial_segments = 14
	cm.rings = 1
	mi.mesh = cm
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rau
	mi.material_override = m
	mi.position = p + Vector3(0, h - 0.02, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(mi)


func _licht(p: Vector3, c: Color, weit: float, stark: float, eltern: Node3D = null) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = c
	l.omni_range = weit
	l.light_energy = stark
	l.position = p
	l.distance_fade_enabled = true
	l.distance_fade_begin = 70.0
	(eltern if eltern else node).add_child(l)
	return l


func _baum_bauen(i: int) -> void:
	var b: Dictionary = baeume[i]
	var n := Node3D.new()
	node.add_child(n)
	n.position = b.p
	n.rotation.y = b.ry
	var e := {"n": n, "schnee": null, "stumpf": null, "body": null}
	var t: Callable = insel.teil
	if b.art == 2:
		t.call("Riesentanne", n)
		e.schnee = t.call("RiesenSchnee", n)
		riesen.append({"licht": t.call("RiesenLichter", n, Vector3.ZERO, 0.0, 1.0, false), "stern": t.call("RiesenStern", n, Vector3(0, 26.2, 0), 0.0, 1.3, false), "lampe": _licht(Vector3(0, 6, 4.5), Color(1.0, 0.8, 0.5), 17.0, 2.2, n)})
	else:
		t.call("Tanne" if b.art == 0 else "Eisbaum", n, Vector3.ZERO, 0.0, b.gr)
		if b.art == 0:
			e.schnee = t.call("TanneSchnee", n, Vector3.ZERO, 0.0, b.gr)
		e.stumpf = t.call("Stumpf" if b.art == 0 else "EisStumpf", node, b.p, b.ry, b.gr, false)
	var body: StaticBody3D = insel.rohr(b.r, minf(b.h, 9.0), Vector3.ZERO, n)
	body.set_meta("insel_id", i)
	e.body = body
	b_node.append(e)


func _feuer_bauen(i: int) -> void:
	var t: Callable = insel.teil
	var n := Node3D.new()
	node.add_child(n)
	n.position = FEUER[i]
	t.call("FeuerRing", n)
	for k in 3:
		var a := k * TAU / 3.0 + 0.5 + i
		t.call("Sitzstamm", n, Vector3(cos(a), 0, sin(a)) * 2.5, -a + PI / 2.0)
		insel.kiste(Vector3(1.8, 0.5, 0.5), Vector3(cos(a), 0, sin(a)) * 2.5 + Vector3(0, 0.25, 0), n, -a + PI / 2.0)
	feuer.append({"n": n, "holz": t.call("FeuerHolz", n), "flamme": t.call("Feuer", n, Vector3.ZERO, 0.0, 1.0, false), "licht": _licht(Vector3(0, 1.4, 0), Color(1.0, 0.6, 0.25), 11.0, 3.0, n),
		"rauch": insel.d.spaet.dinge.values()[0].staub(Vector3(0, 1.4, 0), Color(1.0, 0.7, 0.3), 10, 1.4, Vector3(0, 2.2, 0), 0.25, 0.07, 0.0, n)})
	main.eigenklang.dauer("l_feuer", feuer.back().flamme, Vector3(0, 0.6, 0), -5.0)


## Für die Überfahrt: so sieht die Insel von weitem aus
func kulisse(eltern: Node3D) -> void:
	var t: Callable = insel.teil
	var b: MeshInstance3D = t.call("Wehe1", eltern, Vector3.ZERO, 0.0, 1.0, false)
	b.mesh = main.glb_mesh("res://models/inseln.glb", "Insel")
	b.scale = Vector3(R, 1, 34)
	b.material_override = main._mat(Color(0.9, 0.95, 1.0))
	for e in [["Riesentanne", Vector3(-4, 0, -8), 1.0], ["Riesentanne", Vector3(-24, 0, 6), 0.9], ["Riesentanne", Vector3(25, 0, 2), 0.95], ["Tanne", Vector3(-13, 0, 14), 1.3], ["Tanne", Vector3(12, 0, 16), 1.2], ["Tanne", Vector3(4, 0, 10), 1.1], ["Tanne", Vector3(-33, 0, 8), 1.2], ["Tanne", Vector3(35, 0, 10), 1.2], ["Eisbaum", Vector3(18, 0, 18), 1.2], ["Huette", Vector3(-6, 0, 20), 1.0]]:
		t.call(e[0], eltern, e[1], PI if e[0] == "Huette" else 0.0, e[2], false)
		if e[0].ends_with("anne"):
			t.call("RiesenSchnee" if e[0] == "Riesentanne" else "TanneSchnee", eltern, e[1], 0.0, e[2], false)


# ================================================================ Pinguine

func pinguin(eltern: Node3D, muetze: bool) -> Node3D:
	var n := Node3D.new()
	eltern.add_child(n)
	var t: Callable = insel.teil
	t.call("PingKoerper", n, Vector3.ZERO, 0.0, 1.0, false).name = "Rumpf"
	var k: Node3D = t.call("PingKopf", n, Vector3(0, 0.78, 0), 0.0, 1.0, false)
	k.name = "Kopf"
	if muetze:
		t.call("PingMuetze", k, Vector3.ZERO, 0.0, 1.0, false)
	for s: float in [-1.0, 1.0]:
		t.call("PingFluegel" + ("L" if s < 0 else "R"), n, Vector3(0.33 * s, 0.68, 0), 0.0, 1.0, false).name = "L" if s < 0 else "R"
	return n


## Pip an der Werft: schaut sich um und wackelt
func pip_bild(n: Node3D, t: float) -> void:
	n.rotation.z = sin(t * 2.0) * 0.06
	n.get_node("Kopf").rotation.y = sin(t * 0.7) * 0.7
	n.get_node("R").rotation.z = 0.3 + maxf(0.0, sin(t * 0.5) - 0.7) * (5.0 + sin(t * 14.0))


## Pinguin auf dem Eisberg winkt dem Schiff
func winken(n: Node3D, t: float, zu: Vector3) -> void:
	var v: Vector3 = zu - n.global_position
	n.rotation.y = atan2(-v.x, -v.z)
	n.get_node("R").rotation.z = 2.2 + sin(t * 9.0) * 0.5
	n.get_node("L").rotation.z = -0.4
	n.rotation.z = sin(t * 4.0) * 0.1


## Wer ist den Pinguinen am nächsten? Seine letzten zwei Sekunden machen sie nach, jeder ein bisschen später.
func _spur_merken(delta: float) -> void:
	spur_t -= delta
	if spur_t > 0.0:
		return
	spur_t = 0.05
	var best := 17.0
	var alt := vorbild
	vorbild = null
	for p in main.players_node.get_children():
		var w: float = p.global_position.distance_to(M + TEICH)
		if w < best:
			best = w
			vorbild = p
	if vorbild == null:
		spur.clear()
		return
	if vorbild != alt:
		spur.clear()
	var p := vorbild
	var fp: Vector3 = p.global_position
	var geht: float = 0.0 if spur.is_empty() else main._flat(fp).distance_to(main._flat(spur[0].p)) / 0.05
	spur.push_front({"p": fp, "hoch": maxf(0.0, fp.y - 0.1), "hackt": bool(p.chopping), "geht": geht, "tanz": p.emote_t > 0.0, "yaw": p.model.global_rotation.y, "duck": bool(p.schleicht)})
	if spur.size() > 44:
		spur.pop_back()


func _ping_bild(delta: float) -> void:
	for e in ping:
		var n: Node3D = e.n
		var l: Node3D = n.get_node("L")
		var r: Node3D = n.get_node("R")
		var kopf: Node3D = n.get_node("Kopf")
		var fl := 0.12
		var fr := 0.12
		var kx := 0.0
		var y := 0.0
		var neig := 0.0
		var roll := 0.0
		var hoch := 1.0
		var ziel_yaw: float = n.rotation.y
		var k: int = 3 + int(e.i) * 3
		e.t = float(e.t) + delta
		if spur.size() > k:
			var s: Dictionary = spur[k]
			var zu: Vector3 = main._flat(s.p) - main._flat(n.global_position)
			ziel_yaw = atan2(-zu.x, -zu.z)
			y = float(s.hoch)
			if s.tanz:
				ziel_yaw = n.rotation.y + delta * 40.0
				fl = 1.6 + sin(uhr * 12.0) * 0.9
				fr = 1.6 - sin(uhr * 12.0) * 0.9
				y += absf(sin(uhr * 9.0)) * 0.28
			elif s.hackt:
				var h := absf(sin(uhr * 7.0 + e.i * 0.2))
				fl = 0.4 + h * 2.1
				fr = fl
				neig = -0.35 * (1.0 - h)
				kx = 0.3 * (1.0 - h)
			elif float(s.geht) > 1.5:
				ziel_yaw = float(s.yaw)
				roll = sin(uhr * 13.0 + e.i) * 0.22
				var vor := Vector3(-sin(n.rotation.y), 0, -cos(n.rotation.y))
				var neu: Vector3 = n.position + vor * delta * 1.9
				if main._flat(neu - e.heim).length() < LEINE:
					n.position = Vector3(neu.x, n.position.y, neu.z)
				fl = 0.5
				fr = 0.5
			elif s.duck:
				hoch = 0.72
			if y > 0.25:
				fl = 1.7 + sin(uhr * 20.0) * 0.4
				fr = fl
		else:   # allein: zurück nach Hause, umschauen, ab und zu auf dem Bauch über das Eis
			var heim: Vector3 = e.heim - n.position
			heim.y = 0.0
			if float(e.gleit) > 0.0:
				e.gleit = float(e.gleit) - delta
				neig = -1.35
				y = 0.22
				fl = 1.0
				fr = 1.0
				var m: Vector3 = n.position - TEICH
				var rund := Vector3(-m.z, 0, m.x).normalized()
				n.position += (rund * 4.5 - m.normalized() * (m.length() - 4.2)) * delta
				ziel_yaw = atan2(-rund.x, -rund.z)
			elif heim.length() > 0.5:
				ziel_yaw = atan2(-heim.x, -heim.z)
				roll = sin(uhr * 11.0 + e.i) * 0.2
				n.position += heim.normalized() * delta * 1.3
			else:
				kopf.rotation.y = sin(float(e.t) * 0.9) * 0.8
				if fposmod(float(e.t), 13.0) < delta:
					e.gleit = 5.0
		var kk := minf(1.0, delta * 10.0)
		n.rotation.y = lerp_angle(n.rotation.y, ziel_yaw, kk)
		n.rotation.x = lerpf(n.rotation.x, neig, kk)
		n.rotation.z = roll
		n.position.y = lerpf(n.position.y, y, minf(1.0, delta * 18.0))
		n.scale.y = lerpf(n.scale.y, hoch, kk)
		l.rotation.z = lerpf(l.rotation.z, -fl, kk * 1.6)
		r.rotation.z = lerpf(r.rotation.z, fr, kk * 1.6)
		kopf.rotation.x = kx


# ================================================================ Ablauf

func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty():
		return
	if multiplayer.is_server():
		host_t -= delta
		if host_t <= 0.0:
			host_t = 1.0
			for i in weg_bis.size():
				if weg_bis[i] > 0 and Time.get_ticks_msec() > weg_bis[i]:
					weg_bis[i] = 0
					hiebe[i] = 0
					baum_neu.rpc(i)
	if headless or node == null:
		return
	uhr += delta
	_spur_merken(delta)
	_ping_bild(delta)
	_fiete_bild()
	for i in feuer.size():
		var f: Dictionary = feuer[i]
		if f.flamme.visible:
			f.flamme.scale = Vector3(1.0 + sin(uhr * 11.0 + i) * 0.07, 1.0 + sin(uhr * 15.0 + i * 2.0) * 0.14, 1.0 + cos(uhr * 12.0) * 0.07)
			f.flamme.rotation.y = uhr * 0.6
			f.licht.light_energy = 2.8 + sin(uhr * 13.0 + i) * 0.35
	for r in riesen:
		if r.stern.visible:
			r.stern.rotation.y = uhr * 0.8
	if split_t > 0.0:
		split_t -= delta
		for s in splitter:
			s[1].y -= 13.0 * delta
			s[0].position += s[1] * delta
			if s[0].position.y < 0.1 and s[1].y < 0.0:
				s[1] = Vector3(s[1].x * 0.5, -s[1].y * 0.35, s[1].z * 0.5)
				s[0].position.y = 0.1
			s[0].rotation += s[1] * delta * 1.5
			s[0].scale = Vector3.ONE * clampf(split_t, 0.01, 1.0) * float(s[0].get_meta("gr", 1.0))
	for k in range(muetzen.size() - 1, -1, -1):
		muetzen[k][1] -= delta
		if muetzen[k][1] <= 0.0 or not is_instance_valid(muetzen[k][0]):
			if is_instance_valid(muetzen[k][0]):
				main.chips(muetzen[k][0].global_position, Color(1, 1, 1), 8)
				muetzen[k][0].queue_free()
			muetzen.remove_at(k)
	var lp = main.local_player
	if lp and is_instance_valid(flocken):
		flocken.position = main._flat(lp.global_position) - M + Vector3(0, 13, 0)
	bild_t -= delta
	if bild_t <= 0.0:
		bild_t = 0.5
		zeigen()
		if lp and lp.emote_t > 0.0 and vorbild == lp and int(st("tanz")) == 0 and spur.size() > 20:
			req.rpc_id(1, "tanz", 0)


func _fiete_bild() -> void:
	var fn: Node3D = fiete[3]
	fn.scale.y = 1.0 + sin(uhr * 2.0) * 0.008
	var lp = main.local_player
	var zu: Vector3 = main._flat(lp.global_position) - main._flat(fn.global_position) if lp else Vector3.FORWARD
	var nah: bool = zu.length() < 9.0
	var w := wrapf(atan2(-zu.x, -zu.z) - fn.rotation.y, -PI, PI) if nah else sin(uhr * 0.4) * 0.5
	fiete[1].rotation.y = lerp_angle(fiete[1].rotation.y, clampf(w, -1.1, 1.1), 0.08)
	fiete[2].rotation.x = lerpf(fiete[2].rotation.x, (2.7 + sin(uhr * 8.0) * 0.35) if nah and zu.length() > 4.0 else 0.0, 0.1)


## Ein neues Stück der Schneeburg springt auf
func huepf_auf(n: Node3D) -> void:
	n.scale = Vector3(1.0, 0.05, 1.0)
	n.create_tween().tween_property(n, "scale", Vector3.ONE, 0.9).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## Anzeige passend zum Stand (zweimal je Sekunde, nur wenn gebaut)
func zeigen() -> void:
	if node == null or headless:
		return
	var fe: Array = st("feuer", [0, 0, 0])
	for i in feuer.size():
		var an := int(fe[i]) == 1
		feuer[i].holz.visible = an
		feuer[i].flamme.visible = an
		feuer[i].licht.visible = an
		feuer[i].rauch.emitting = an
	var li: Array = st("licht", [0, 0, 0])
	for i in riesen.size():
		var an := int(li[i]) == 1
		riesen[i].licht.visible = an
		riesen[i].stern.visible = an
		riesen[i].lampe.visible = an
	for k in stapel.size():
		stapel[k].visible = int(st("scheit")) > k * 2
	var fu: Array = st("funde", [])
	for i in 8:
		var nm := "F%d" % i
		if fu.any(func(x): return int(x) == i) and regal.get_node_or_null(nm) == null:
			insel.teil("Fund%d" % i, regal, Vector3(-1.4 + (i % 4) * 0.93, 0.62 if i < 4 else 1.42, 0), 0.0, 0.85, false).name = nm
	var z := int(st("ziel"))
	schild.text = tr("Ziel %d von %d" % [z + 1, ZIELE.size()]) + "\n" + tr(ZIELE[z][2]) + _stand_text(z) if z < ZIELE.size() else tr("Alles geschafft!") + "\n" + tr("Danke für alles. Euer Hauke")
	for i in b_node.size():
		if baeume[i].art < 2:
			b_node[i].n.visible = steht[i]
			b_node[i].stumpf.visible = not steht[i]
			b_node[i].body.collision_layer = 1 if steht[i] else 0


func _zahl(was: String) -> int:
	match was:
		"feuer":
			return feuer_n()
		"licht":
			return licht_n()
		"funde":
			return st("funde", []).size()
	return int(st(was))


func _stand_text(z: int) -> String:
	return "" if int(ZIELE[z][1]) == 1 else "  (%d / %d)" % [mini(_zahl(ZIELE[z][0]), int(ZIELE[z][1])), int(ZIELE[z][1])]


# ================================================================ Bäume (player._local_chop fragt info)

func info(i: int) -> Dictionary:
	if i < 0 or i >= baeume.size():
		return {}
	var b: Dictionary = baeume[i]
	var n := braucht(i)
	var lebt: bool = steht[i] and not (b.art == 2 and int(st("licht", [0, 0, 0])[i - BAUM_N]) == 1)
	return {"name": tr(["Schneetanne", "Eisbaum", "Riesentanne"][b.art]), "pos": M + b.p, "r": b.r, "h": b.h, "hp": float(maxi(0, n - int(hiebe[i]))), "max": float(n), "alive": lebt,
		"locked": false, "msg": "", "color": [Color(0.36, 0.24, 0.16), Color(0.6, 0.88, 1.0), Color(0.36, 0.24, 0.16)][b.art]}


@rpc("any_peer", "call_local", "reliable")
func req_hack(i: int, _crit: bool) -> void:
	if not multiplayer.is_server() or i < 0 or i >= baeume.size() or not steht[i] or not insel.offen():
		return
	var s: int = main._sender()
	var p = main._player(s)
	var jetzt := Time.get_ticks_msec()
	var b: Dictionary = baeume[i]
	if p == null or main._flat(p.global_position).distance_to(M + b.p) > float(b.r) + 5.0 or jetzt - int(last_ms.get(s, 0)) < main.tool_cd_fuer(s) * 700.0:
		return
	last_ms[s] = jetzt
	if b.art == 2 and int(insel.daten().licht[i - BAUM_N]) == 1:
		return
	hiebe[i] = int(hiebe[i]) + 1
	baum_hieb.rpc(i, hiebe[i], s)
	if int(hiebe[i]) < braucht(i):
		return
	var da: Dictionary = insel.daten()
	if b.art == 2:
		da.licht[i - BAUM_N] = 1
		insel.geld(20.0)
		main._send_team(0, "Die Lichter gehen an! Eine Riesentanne leuchtet wieder.")
	else:
		weg_bis[i] = jetzt + int(NEU_S * 1000.0)
		da.baum = int(da.baum) + 1
		da.scheit = mini(99, int(da.scheit) + 2)
		insel.geld(1.5)
		tag.baum()
	baum_faellt.rpc(i, main._flat(M + b.p - p.global_position).normalized())
	_ziel_pruefen()
	insel.sync()


@rpc("authority", "call_local", "reliable")
func baum_hieb(i: int, n: int, peer: int) -> void:
	hiebe[i] = n
	if headless or node == null:
		return
	var b: Dictionary = baeume[i]
	var e: Dictionary = b_node[i]
	var wo: Vector3 = M + b.p
	var tw := create_tween()
	tw.tween_property(e.n, "rotation:z", 0.035 if b.art < 2 else 0.01, 0.05)
	tw.tween_property(e.n, "rotation:z", 0.0, 0.3).set_trans(Tween.TRANS_ELASTIC)
	if b.art == 1:
		main.play_sfx("z_kling", wo + Vector3(0, 1.5, 0), -2.0, 1.0 + 0.12 * n)
		return
	if e.schnee and e.schnee.visible and n >= (1 if b.art == 0 else RIESEN_HIEBE / 2):
		_schnee_faellt(i, peer)


## Der ganze Schnee rutscht herunter, und wer darunter steht, trägt ihn auf dem Kopf
func _schnee_faellt(i: int, _peer: int) -> void:
	var b: Dictionary = baeume[i]
	var s: MeshInstance3D = b_node[i].schnee
	var wo: Vector3 = M + b.p
	var gr: float = s.scale.x
	main.play_sfx("raschel", wo + Vector3(0, 3, 0), 0.0, 0.7)
	var tw := create_tween()
	tw.tween_property(s, "position:y", -float(b.h) * 0.45, 0.42).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(s, "scale", Vector3(gr * 1.25, gr * 0.35, gr * 1.25), 0.42)
	tw.tween_callback(func():
		s.visible = false
		s.position.y = 0.0
		s.scale = Vector3.ONE * gr
		main.play_sfx("plumps", wo, 2.0, 0.6)
		for k in 6:
			main.chips(wo + Vector3(cos(k * 1.05), 0.6, sin(k * 1.05)) * (1.6 if b.art == 0 else 4.0), Color(0.95, 0.98, 1.0), 9)
		for p in main.players_node.get_children():
			if main._flat(p.global_position).distance_to(wo) < (3.2 if b.art == 0 else 7.0) and p.head.get_node_or_null("Schneekopf") == null:
				var h: MeshInstance3D = insel.teil("Wehe1", p.head, Vector3(0, 0.5, 0), 0.0, 0.2, false)
				h.name = "Schneekopf"
				h.scale = Vector3(0.17, 0.42, 0.24)
				muetzen.append([h, 5.0])
				if p == main.local_player:
					p.shake(0.25)
					main.float_text(p.global_position + Vector3(0, 2.8, 0), tr("Flumpf!"), Color(0.85, 0.95, 1.0), 60))


@rpc("authority", "call_local", "reliable")
func baum_faellt(i: int, dir: Vector3) -> void:
	var b: Dictionary = baeume[i]
	if b.art < 2:
		steht[i] = false
	if headless or node == null:
		return
	var e: Dictionary = b_node[i]
	var wo: Vector3 = M + b.p
	if b.art == 2:
		main.play_sfx("sz_stern", wo + Vector3(0, 8, 0), 4.0)
		main.confetti_at(wo + Vector3(0, 6, 0))
		zeigen()
		return
	e.body.collision_layer = 0
	e.stumpf.visible = true
	main.float_text(wo + Vector3(0, 2.2, 0), tr("+2 Scheite"), Color(1, 0.86, 0.5), 54)
	if b.art == 1:   # zerspringt
		e.n.visible = false
		main.play_sfx("z_kling", wo, 4.0, 0.7)
		main.play_sfx("scheppern", wo, -4.0, 1.6)
		main.chips(wo + Vector3(0, 2, 0), Color(0.75, 0.93, 1.0), 24)
		split_t = 2.6
		for k in splitter.size():
			var a := k * 2.4
			splitter[k][0].position = b.p + Vector3(cos(a) * 0.3, 0.4 + k * 0.19, sin(a) * 0.3)
			splitter[k][0].set_meta("gr", 0.7 + 0.09 * (k % 7))
			splitter[k][1] = Vector3(cos(a), 0.0, sin(a)) * (2.0 + 0.5 * (k % 5)) + Vector3(0, 2.5 + 0.4 * (k % 6), 0)
		return
	main.play_sfx("hk_krach_0", wo, 0.0, 1.0, false, "Hacken")
	var ax := Vector3.UP.cross(dir).normalized()
	if ax.length() < 0.5:
		ax = Vector3.RIGHT
	var grund: Basis = Basis(Vector3.UP, b.ry)
	var n: Node3D = e.n
	var tw := create_tween()
	tw.tween_method(func(v: float):
		if is_instance_valid(n):
			n.basis = Basis(ax, v) * grund, 0.0, PI * 0.49, 1.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func():
		main.play_sfx("fall", wo, 0.0, 1.1)
		main.chips(wo + dir * 3.0, Color(0.95, 0.98, 1.0), 22)
		main._shake_near(wo, 0.3, 18.0))
	tw.tween_interval(0.5)
	tw.tween_callback(func():
		if is_instance_valid(n):
			n.visible = false
			n.basis = grund)


@rpc("authority", "call_local", "reliable")
func baum_neu(i: int) -> void:
	steht[i] = true
	hiebe[i] = 0
	if headless or node == null:
		return
	var e: Dictionary = b_node[i]
	e.n.visible = true
	e.n.basis = Basis(Vector3.UP, baeume[i].ry)
	if e.schnee:
		e.schnee.visible = true
	e.n.scale = Vector3.ONE * 0.1
	create_tween().tween_property(e.n, "scale", Vector3.ONE, 1.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Neu dazugekommen: wer steht gerade nicht?
func sync_neu(id: int) -> void:
	for i in steht.size():
		if not steht[i]:
			baum_faellt.rpc_id(id, i, Vector3.FORWARD)


# ================================================================ Ziele (Host)

func _ziel_pruefen() -> void:
	var da: Dictionary = insel.daten()
	while int(da.ziel) < ZIELE.size() and _zahl(ZIELE[int(da.ziel)][0]) >= int(ZIELE[int(da.ziel)][1]):
		da.ziel = int(da.ziel) + 1
		var m: float = insel.geld(25.0 if int(da.ziel) < ZIELE.size() else 120.0)
		ziel_fx.rpc(int(da.ziel), m)


@rpc("authority", "call_local", "reliable")
func ziel_fx(n: int, m: float) -> void:
	if headless:
		return
	main.play_sfx("fanfare", null, -4.0)
	if n >= ZIELE.size():
		main.show_banner(tr("DIE WINTERINSEL IST GESCHAFFT!"), tr("Der kleine Pip fährt mit euch nach Hause."))
		main.play_fanfare()
	else:
		main.notify_local(tr("Geschafft: %s. +%s Geld" % [tr(ZIELE[n - 1][2]), main.fmt(m)]) + "  " + tr("Als Nächstes: %s." % tr(ZIELE[n][2])))


@rpc("any_peer", "call_local", "reliable")
func req(was: String, i: int) -> void:
	if not multiplayer.is_server() or not insel.offen():
		return
	var s: int = main._sender()
	var p = main._player(s)
	if p == null or not hier(p.global_position):
		return
	var da: Dictionary = insel.daten()
	match was:
		"hallo", "tanz":
			if int(da[was]) == 1:
				return
			da[was] = 1
		"feuer":
			if i < 0 or i >= FEUER.size() or int(da.feuer[i]) == 1 or p.global_position.distance_to(M + FEUER[i]) > 7.0:
				return
			if int(da.scheit) < FEUER_KOST:
				main._tell(s, tr("Dafür braucht ihr %d Scheite. Ihr habt %d. Fäll Bäume hier auf der Insel." % [FEUER_KOST, int(da.scheit)]))
				return
			da.scheit = int(da.scheit) - FEUER_KOST
			da.feuer[i] = 1
			main._send_team(0, "Das Feuer brennt! Mit warmen Händen braucht ihr hier einen Schlag weniger je Baum.")
			feuer_fx.rpc(i)
		_:
			return
	_ziel_pruefen()
	insel.sync()


@rpc("authority", "call_local", "reliable")
func feuer_fx(i: int) -> void:
	if headless or node == null:
		return
	main.play_sfx("feuerzeug", M + FEUER[i], 6.0, 0.9)
	main.chips(M + FEUER[i] + Vector3(0, 0.8, 0), Color(1, 0.6, 0.2), 20)
	zeigen()


# ================================================================ [E]

func ziel() -> Array:
	if node == null or headless:
		return []
	var d: Node = insel.d
	var w: Array = insel.wrack.ziel()
	if w.is_empty():
		w = tag.ziel()
	if not w.is_empty():
		return w
	if d.schaut(M + FIETE + Vector3(0, 1.3, 0), 3.6, 0.8):
		return ["c3", insel, "fiete"]
	for i in FEUER.size():
		if int(st("feuer", [0, 0, 0])[i]) == 0 and d.schaut(M + FEUER[i] + Vector3(0, 0.3, 0), 3.6, 0.8):
			return ["c3", insel, "feuer", i]
	if d.schaut(M + Vector3(-4.5, 2.0, 55), 7.5, 0.5):
		return ["c3", insel, "heim"]
	return []


func satz(t: Array) -> String:
	match str(t[2]):
		"hw":
			return tag.satz(t)
		"fiete":
			return "[E] Mit Hauke Frost reden"
		"feuer":
			return "[E] Feuerstelle bauen (%d von %d Scheiten)" % [mini(int(st("scheit")), FEUER_KOST), FEUER_KOST]
		"heim":
			return "[E] Alle an Bord! Nach Hause fahren"
	return insel.wrack.satz(t)


func nutzen(t: Array) -> void:
	match str(t[2]):
		"hw":
			tag.nutzen(t)
		"fiete":
			if int(st("hallo")) == 0:
				req.rpc_id(1, "hallo", 0)
			main.play_sfx("huhu", M + FIETE + Vector3(0, 1.5, 0), -2.0, 0.7)
			main.open_overlay("ins_fiete")
		"feuer":
			req.rpc_id(1, "feuer", int(t[3]))
		"heim":
			insel.req_los.rpc_id(1, false)
		_:
			insel.wrack.nutzen(t)


func fenster(body: Node) -> void:
	var g: Node = main.guistil
	var z := int(st("ziel"))
	main.overlay_title.text = "HAUKE FROST"
	g.kachel(body, "opa", Color(0.45, 0.7, 0.95), "Hauke, Opas alter Freund", FIETE_SAGT[clampi(z, 0, FIETE_SAGT.size() - 1)], [], "card_max")
	if tag.offen():
		tag.fenster(body)
	g.leiste(body, "Das könnt ihr hier machen")
	for i in ZIELE.size():
		g.kachel(body, "f_stern" if i < z else ["w_pinguin", "w_tanne", "w_feuer", "w_pinguin", "w_tanne", "w_truhe", "w_feuer", "w_truhe"][i], g.GOLD if i <= z else Color(0.6, 0.6, 0.6), ("✓ " if i < z else "") + tr(ZIELE[i][2]), (tr(ZIELE[i][3]) + _stand_text(i)) if i == z else "", [], "card_max" if i == z else ("card" if i < z else "card_off"))
	g.hinweis(body, "Ihr habt %d Scheite. Feuer brennen: %d von 3." % [int(st("scheit")), feuer_n()])


func zielkarte() -> Dictionary:
	var z := int(st("ziel"))
	if z >= ZIELE.size():
		return tag.zielkarte()
	var e: Array = ZIELE[z]
	var wo := Vector3.INF
	var name := ""
	match str(e[0]):
		"hallo":
			wo = M + FIETE
			name = "Hauke"
		"tanz":
			wo = M + TEICH
			name = "Pinguine"
		"feuer":
			var fe: Array = st("feuer", [0, 0, 0])
			for i in FEUER.size():
				if int(fe[i]) == 0:
					wo = M + FEUER[i]
			name = "Feuerstelle"
		"licht":
			var li: Array = st("licht", [0, 0, 0])
			for i in RIESEN.size():
				if int(li[i]) == 0:
					wo = M + RIESEN[i]
			name = "Riesentanne"
		"funde":
			wo = insel.wrack.floss()
			name = "Tauchfloß"
	return {"icon": ["w_pinguin", "w_tanne", "w_feuer", "w_pinguin", "w_tanne", "w_truhe", "w_feuer", "w_truhe"][z], "titel": e[2], "text": tr(e[3]) + _stand_text(z), "pos": wo, "ort": name}


# ================================================================ Prüfen

func selbsttest() -> Array:
	var f := []
	if baeume.size() != BAUM_N + 3:
		f.append("winterinsel bäume %d" % baeume.size())
	if land:
		f.append_array(land.selbsttest())
	for i in baeume.size():
		for j in i:
			if baeume[i].p.distance_to(baeume[j].p) < 5.0:
				f.append("winterinsel bäume zu eng")
	var lp = main.local_player
	var da: Dictionary = insel.daten()
	req("hallo", 0)
	for i in 5:
		lp.global_position = M + baeume[i].p + Vector3(1.5, 0.5, 0)
		for k in braucht(i):
			last_ms = {}
			req_hack(i, false)
	if int(da.baum) != 5 or int(da.scheit) != 10 or int(da.ziel) != 2 or steht[0]:
		f.append("winterinsel holz %s" % [da])
	lp.global_position = M + FEUER[0] + Vector3(2, 0.5, 0)
	req("feuer", 0)
	req("feuer", 0)
	if feuer_n() != 1 or int(da.scheit) != 2 or braucht(9) != HIEBE - 1:
		f.append("winterinsel feuer %s" % [da])
	req("tanz", 0)
	for k in 3:
		lp.global_position = M + RIESEN[k] + Vector3(2.4, 0.5, 0)
		for n in RIESEN_HIEBE + 2:
			last_ms = {}
			req_hack(BAUM_N + k, false)
	if licht_n() != 3 or int(da.ziel) != 5:
		f.append("winterinsel lichter %s" % [da])
	for i in 5:
		weg_bis[i] = 0
		baum_neu(i)
	f.append_array(tag.selbsttest())
	return f


func _pose(p: Vector3, z: Vector3, neig: float, tag := 0.5) -> void:
	insel.fahrt = {}
	if insel.see:
		insel.see.queue_free()
		insel.see = null
	insel.daten().teil = 5
	main.open_overlay("")
	main.day_time = tag
	errichten()
	main._pose(M + p, M + z, neig)
	await get_tree().create_timer(1.2).timeout


func posen(sp: Array) -> void:
	tag.posen(sp)
	sp.append(["winter_steg", _pose.bind(Vector3(0.5, 0.3, 52), Vector3(0, 0, 10), 0.03)])
	sp.append(["winter_fiete", func():
		insel.daten().funde = [0, 1, 2, 5, 7]
		await _pose(Vector3(-7.4, 0.3, 31.5), Vector3(-14, 0, 24), 0.0)])
	sp.append(["winter_ping", func():
		await _pose(Vector3(6, 0.2, 9.5), Vector3(6, 0, 0), -0.12)
		main.local_player.chopping = true])
	sp.append(["winter_schnee", func():
		await _pose(baeume[0].p + Vector3(3.4, 0.3, 3.4), baeume[0].p, 0.12)
		baum_hieb(0, 1, 1)
		await get_tree().create_timer(0.3).timeout])
	sp.append(["winter_eis", func():
		var i: int = range(BAUM_N).filter(func(k): return baeume[k].art == 1)[2]
		await _pose(baeume[i].p + Vector3(-4, 0.3, 4), baeume[i].p, 0.1)
		baum_faellt(i, Vector3.FORWARD)
		await get_tree().create_timer(0.25).timeout])
	sp.append(["winter_nacht", func():
		insel.daten().licht = [1, 1, 1]
		insel.daten().feuer = [1, 1, 1]
		await _pose(Vector3(5, 0.3, 30), Vector3(-2, 0, -20), 0.15, 0.92)])
	sp.append(["winter_fenster", func():
		insel.daten().ziel = 3
		await _pose(Vector3(-8.0, 0.3, 30), FIETE, 0.0)
		main.open_overlay("ins_fiete")
		await get_tree().create_timer(0.6).timeout])
