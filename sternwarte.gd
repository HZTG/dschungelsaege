extends Node3D
## Update 149 Sternwarte (Adrian: "sternwarte ordentlich machen"): runder Turm mit Wendeltreppe zum Balkon, blaue Sternen-Kuppel
## und großes Messing-Fernrohr im Spalt. Nachts dreht sich die Kuppel langsam und drinnen brennt Licht.
## Beim [E] fährt die Kamera nach draußen: man sieht, wie sich Kuppel und Fernrohr drehen, dann kommt das Himmel-Fenster.
## Jeder angeklickte Stern bewegt das Fernrohr dorthin. Modell: art/abenteuer.py (Warte, WarteKuppel, WarteRohr).

const GLB := "res://models/abenteuer.glb"
const LP := preload("res://lagerplan.gd")
const Himmel := preload("res://sternhimmel.gd")
const BALKON := 2.8              # Höhe wie in art/abenteuer.py
const TREPPE_AB := 132.0         # Winkel (Grad, Blender) am Fuß und oben
const TREPPE_BIS := 370.0
const KUPPEL_Y := 5.04
const RUHE_KIPP := 0.62          # Fernrohr steht schräg aus dem Spalt
const ANSICHT := Vector3(3.9, 3.7, -4.6)   # Kamera beim Durchschauen (lokal, Vorderseite = -Z)

var main: Node
var headless := DisplayServer.get_name() == "headless"
var kuppel: MeshInstance3D
var rohr: MeshInstance3D
var licht: OmniLight3D
var kamera: Camera3D
var schaut := false              # Kamera steht draußen, Fernrohr folgt den Sternen
var zeit := 0.0
var ziel_dreh := 0.0
var ziel_kipp := RUHE_KIPP
var geschafft := -1              # fertig gezeichnetes oder unten angetipptes Sternbild (Anzeige), -1 = keins
var dran := -1                   # Update 207: unten ausgesucht, das wird jetzt gezeichnet


func _ready() -> void:
	position = LP.ort("Sternwarte")
	rotation.y = LP.dreh("Sternwarte")
	_kollision()
	if headless:
		return
	_teil("Warte", self, Vector3.ZERO)
	kuppel = _teil("WarteKuppel", self, Vector3(0, KUPPEL_Y, 0))
	rohr = _teil("WarteRohr", kuppel, Vector3(0, 0.26, 0))
	rohr.rotation.x = RUHE_KIPP
	licht = OmniLight3D.new()
	licht.light_color = Color(1.0, 0.78, 0.45)
	licht.light_energy = 1.3
	licht.omni_range = 7.0
	licht.position = Vector3(0, BALKON + 1.3, -1.7)
	licht.visible = false
	add_child(licht)


func _teil(nm: String, eltern: Node3D, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(GLB, nm)
	mi.position = pos
	eltern.add_child(mi)
	return mi


# ---------------------------------------------------------------- Kollision: Turm, Wendeltreppe (glatte Rampe), Balkon, Geländer

static func kreis(r: float, grad: float, y: float) -> Vector3:
	var a := deg_to_rad(grad)
	return Vector3(cos(a) * r, y, -sin(a) * r)


func _form(b: StaticBody3D, s: Shape3D, t: Transform3D) -> void:
	var cs := CollisionShape3D.new()
	cs.shape = s
	cs.transform = t
	b.add_child(cs)


func _walze(b: StaticBody3D, r: float, unten: float, oben: float) -> void:
	var z := CylinderShape3D.new()
	z.radius = r
	z.height = oben - unten
	_form(b, z, Transform3D(Basis(), Vector3(0, (unten + oben) * 0.5, 0)))


## Brett von a nach b (Oberkante auf der Linie), breit quer zur Laufrichtung
func _brett(b: StaticBody3D, a: Vector3, e: Vector3, breit: float, dick: float, laenger := 1.12) -> void:
	var z := (e - a).normalized()
	var x := Vector3(a.x + e.x, 0, a.z + e.z).normalized()
	x = (x - z * x.dot(z)).normalized()
	var y := z.cross(x)
	if y.y < 0.0:
		x = -x
		y = -y
	var s := BoxShape3D.new()
	s.size = Vector3(breit, dick, a.distance_to(e) * laenger)
	_form(b, s, Transform3D(Basis(x, y, z), (a + e) * 0.5 - y * dick * 0.5))


func _kollision() -> void:
	var b := StaticBody3D.new()
	add_child(b)
	_walze(b, 2.0, 0.0, 0.14)
	_walze(b, 1.06, 0.0, 4.9)
	_walze(b, 1.6, 4.9, 6.6)
	var n := 14
	for i in n:
		var g0 := lerpf(TREPPE_AB, TREPPE_BIS - 8.0, float(i) / n)  # etwas früher oben: keine Kante zum Balkon
		var g1 := lerpf(TREPPE_AB, TREPPE_BIS - 8.0, float(i + 1) / n)
		_brett(b, kreis(1.56, g0, lerpf(0.12, BALKON, float(i) / n)), kreis(1.56, g1, lerpf(0.12, BALKON, float(i + 1) / n)), 1.05, 0.14)
	for i in 7:  # Balkon
		var g0 := 8.0 + 164.0 * i / 7.0
		_brett(b, kreis(1.56, g0, BALKON), kreis(1.56, g0 + 164.0 / 7.0, BALKON), 1.05, 0.15, 1.3)
	for i in 6:  # Geländer am Balkon (die Treppe kommt bei 10° an)
		var g0 := 26.0 + 146.0 * i / 6.0
		_brett(b, kreis(2.06, g0, BALKON + 0.95), kreis(2.06, g0 + 146.0 / 6.0, BALKON + 0.95), 0.08, 0.95)


# ---------------------------------------------------------------- Bewegung

func _process(delta: float) -> void:
	if headless or main == null or not main.in_game or main.local_player == null:
		return
	if schaut and main.overlay_kind != "sterne" and zeit <= 0.0:
		_zurueck()
	var nah: bool = schaut or main.local_player.global_position.distance_to(global_position) < 90.0
	if not nah:
		return
	var nacht: bool = main.is_night()
	licht.visible = nacht
	if zeit > 0.0:
		zeit -= delta
		if zeit <= 0.0:
			main.play_sfx("ticktack", global_position + Vector3(0, 5, 0), 0.0, 0.8)
			if main.overlay_kind == "":
				main.open_overlay("sterne")
	if schaut:
		kuppel.rotation.y = lerp_angle(kuppel.rotation.y, ziel_dreh, minf(1.0, delta * 2.6))
		rohr.rotation.x = lerpf(rohr.rotation.x, ziel_kipp, minf(1.0, delta * 2.6))
		return
	if nacht:  # sucht langsam den Himmel ab
		kuppel.rotation.y = wrapf(kuppel.rotation.y + delta * 0.09, -PI, PI)
		rohr.rotation.x = lerpf(rohr.rotation.x, RUHE_KIPP + 0.18 * sin(Time.get_ticks_msec() * 0.00025), minf(1.0, delta))
	else:
		kuppel.rotation.y = lerp_angle(kuppel.rotation.y, 0.0, minf(1.0, delta * 0.4))
		rohr.rotation.x = lerpf(rohr.rotation.x, 0.45, minf(1.0, delta * 0.4))


## Fernrohr auf einen Punkt im Fenster-Himmel richten (x, y in 0..1)
func richte(p: Vector2) -> void:
	ziel_dreh = -0.35 + (0.5 - p.x) * 1.5
	ziel_kipp = lerpf(1.15, 0.3, p.y)


## [E]: Kamera nach draußen, Kuppel dreht sich, dann geht das Fenster auf
func durchschauen() -> void:
	if schaut or headless:
		return
	geschafft = -1
	dran = -1
	schaut = true
	zeit = 1.7
	if kamera == null:
		kamera = Camera3D.new()
		kamera.fov = 62.0
		kamera.far = 600.0
		add_child(kamera)
	var ziel := Transform3D(Basis(), ANSICHT).looking_at(Vector3(-3.0, 5.6, -2.7), Vector3.UP)  # Kuppel links neben dem Fenster
	kamera.global_transform = main.local_player.cam.global_transform
	kamera.make_current()
	var tw := create_tween()
	tw.tween_property(kamera, "transform", ziel, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	richte(Vector2(0.5, 0.35))
	main.play_sfx("kette", global_position + Vector3(0, 5, 0), -2.0, 0.7)


func _zurueck() -> void:
	schaut = false
	geschafft = -1
	if main.local_player.cam:
		main.local_player.cam.make_current()


# ---------------------------------------------------------------- Fenster

func fuellen(bilder: Array, wahl: Array) -> void:
	var g: Node = main.guistil
	var body: VBoxContainer = main.overlay_body
	var found: Array = main.prog.get("sternbilder", [])
	main.overlay_title.text = "STERNWARTE  %d / %d" % [maxi(found.size(), 0), bilder.size()]
	var i := dran if geschafft < 0 and not dran in found else geschafft
	if i < 0:
		for k in bilder.size():
			if not k in found:
				i = k
				break
	if i < 0:
		g.kachel(body, "f_stern", g.GOLD, "Alle 6 Sternbilder gefunden!", "Du kennst den ganzen Himmel. Klick unten auf ein Bild, dann siehst du es groß.", [], "card_max")
		_leiste(body, bilder, found, wahl)
		return
	g.leiste(body, "Sternbild: %s" % main.tr(bilder[i].name))
	var h: Control = Himmel.new()
	h.custom_minimum_size = Vector2(620, 236)  # höher, und die Reihe unten passt nicht mehr ins Fenster
	h.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	h.punkte = bilder[i].p
	h.gewaehlt = wahl
	h.fertig = geschafft >= 0
	h.schrift = main.font_bold
	h.stern.connect(func(k: int): _stern(k, i, bilder[i].p, wahl))
	body.add_child(h)
	if geschafft >= 0:
		g.knopf(body, "Nächstes Sternbild" if found.size() < bilder.size() else "Fertig", true, func():
			geschafft = -1
			main._fill_overlay())
	else:
		g.hinweis(body, "Falscher Stern? Dann fängst du wieder bei 1 an.")
	_leiste(body, bilder, found, wahl)


func _stern(k: int, i: int, punkte: Array, wahl: Array) -> void:
	if k == wahl.size():
		wahl.append(k)
		richte(Vector2(punkte[k][0], punkte[k][1]))
		main.play_sfx("spieluhr", null, -6.0, 1.0)
		if wahl.size() >= punkte.size():
			geschafft = i
			main.geschichten.req_stern.rpc_id(1, i)
			main.play_sfx("klingel", null, -4.0)
			wahl.clear()
	elif k != wahl.size() - 1:
		wahl.clear()
		main.play_sfx("klack", null, -6.0)
	main._fill_overlay()


## Reihe mit allen Sternbildern: gefundene golden, der Rest noch blass. Update 207: Antippen zeigt es oben groß mit Namen,
## ein blasses kann man dann gleich zeichnen
func _leiste(body: VBoxContainer, bilder: Array, found: Array, wahl: Array) -> void:
	var r := HBoxContainer.new()
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	r.add_theme_constant_override("separation", 8)
	body.add_child(r)
	for k in bilder.size():
		var da: bool = k in found or k == geschafft
		var b: Button = main._btn(r, "", true, func(): _aussuchen(k, da, wahl))
		b.custom_minimum_size = Vector2(130 if main.mobile else 96, 62)
		b.set_meta("finger", main.FINGER_ENG)
		b.tooltip_text = bilder[k].name if da else "Noch nicht gefunden"
		var h: Control = Himmel.new()
		h.klein = true
		h.bekannt = da
		h.punkte = bilder[k].p
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(h)
		h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
		h.offset_bottom = -12  # der Knopf hat unten einen Sockel, das Bild lag darauf


func _aussuchen(k: int, da: bool, wahl: Array) -> void:
	geschafft = k if da else -1
	dran = k
	wahl.clear()
	main._fill_overlay()


# ---------------------------------------------------------------- Prüfen

## Treppe und Balkon lückenlos und nicht zu steil (max. 45°), Kopf frei unter dem Balkon
static func selbsttest() -> String:
	var weg := 1.56 * deg_to_rad(TREPPE_BIS - TREPPE_AB)
	var steil := rad_to_deg(atan(BALKON / weg))
	if steil > 35.0:
		return "warte treppe steil %.0f" % steil
	var h := BALKON * (172.0 - TREPPE_AB) / (TREPPE_BIS - TREPPE_AB)
	if BALKON - 0.22 - h < 1.9:
		return "warte kopf %.2f" % (BALKON - 0.22 - h)
	return ""
