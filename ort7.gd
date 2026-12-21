extends Node
## Grundgerüst der neuen Camp-Orte (Badehaus, Wetterstation, Papiermühle, Zeitung, Harz-Küche, Leuchtturm, Ruhmeshalle).
## Ein Ort entsteht erst, wenn seine Zone frei ist (ab): vorher gibt es keinen Knoten, das kostet am Anfang nichts.
## Der Platz kommt aus funktionen.platz (Host sucht einmal, steht in prog.fk_platz). Kinder füllen _ort/_takt/_nah aus.
## Höchste je erreichte Zone steht in prog.orte7: nach einer neuen Saison bleiben die Orte stehen.

const GLB := "res://models/orte7.glb"
const ERST := 15.6           # neue Plätze erst suchen, wenn alle anderen Orte sitzen (letzte Suche bei 15.5 s)
const RINGE := [24.0, 28.0, 32.0, 36.0, 40.0, 45.0, 50.0, 56.0, 63.0, 70.0]
const NAH := 45.0
const VORPLATZ := 6.0        # so weit vor dem Ort stehen keine Bäume

var main: Node
var fk: Node
var headless := DisplayServer.get_name() == "headless"
var PLATZ := AABB(Vector3(-2, 0.1, -2), Vector3(4, 3, 4))
var ab := 2                  # ab dieser Zone
var titel := ""
var neu_text := ""
var icon := "st_werkbank"
var node: Node3D
var uhr := 0.0
var war_zu := false
var saison := 0
var ruf := 0.0
var figur: Dictionary = {}
var laterne_n: Node3D       # warmes Hänge-Licht, nur nachts


func offen() -> bool:
	return fk.orte_alle or maxi(int(main.unlocked_zone), int(main.prog.get("orte7", 1))) >= ab


func bauen() -> void:
	pass  # erst in _process, wenn die Zone frei ist


func _ort() -> void:
	pass


## jedes Bild, auch weit weg (nur Zustände, nichts Teures)
func _takt(_delta: float) -> void:
	pass


## jedes Bild, nur in der Nähe: Bewegung
func _nah(_delta: float) -> void:
	pass


## jedes Bild, nur Host
func _host(_delta: float) -> void:
	pass


func _process(delta: float) -> void:
	if not main.in_game:
		return
	uhr += delta
	if node == null:
		if not offen():
			war_zu = war_zu or uhr > 20.0
			return
		var fest: bool = main.prog.get("fk_platz", {}).get(str(name), []).size() == 4
		if not fest and (not multiplayer.is_server() or uhr < ERST + (0.1 if fk.orte_alle else 0.3) * (get_index() - 5)):
			return
		if fest and uhr < 1.0:
			return
		errichten()
		return
	if multiplayer.is_server():
		if saison != int(main.season):  # neue Saison: nachgewachsene Bäume im Ort wieder weg
			saison = int(main.season)
			_lichten()
		if int(main.prog.get("orte7", 1)) < int(main.unlocked_zone):
			main.prog["orte7"] = int(main.unlocked_zone)
		_host(delta)
	_takt(delta)
	if headless:
		return
	if fk.fenster == self and main.overlay_kind == "ort7" and not fk.nah(node, 13.0):
		main.open_overlay("")  # weggegangen
	if fk.nah(node, NAH):
		_blase(delta)
		if laterne_n:
			laterne_n.visible = main.is_night()
		_nah(delta)


func errichten(feiern := true) -> void:
	node = Node3D.new()
	node.name = str(name)
	main.add_child(node)
	node.set_meta("platz", PLATZ)
	fk.orte.append(node)
	_ort()
	saison = int(main.season)
	fk.platz(node, PLATZ, RINGE, feiern)  # Selbsttest (feiern = false) merkt sich keinen Platz
	if feiern and multiplayer.is_server():
		_lichten()
	fk.pflanzen_neu(node)
	if war_zu and feiern and not headless:  # im Spiel freigeschaltet: wächst aus dem Boden
		node.scale = Vector3.ONE * 0.05
		var tw := create_tween()
		tw.tween_property(node, "scale", Vector3.ONE, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		main.confetti_at(node.global_position + Vector3(0, 3, 0))
		main.show_banner("NEU IM CAMP: " + titel.to_upper(), neu_text)


## Host: Bauplatz und Vorplatz (-Z ist vorn) frei von Bäumen, sonst sieht man den Ort nicht
func _lichten() -> void:
	fk._roden(node, AABB(PLATZ.position - Vector3(0, 0, VORPLATZ), PLATZ.size + Vector3(0, 0, VORPLATZ)))


# ---------------------------------------------------------------- Helfer für die Kinder

func teil(mesh: String, pos := Vector3.ZERO, ry := 0.0, eltern: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(GLB, mesh)
	mi.position = pos
	mi.rotation.y = ry
	if mi.mesh.get_aabb().size.length() < 1.4:  # Kleinkram ohne Schatten, weit weg unsichtbar
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 60.0
	(eltern if eltern else node).add_child(mi)
	return mi


func schild(text: String, pos: Vector3, size := 34, col := Color(0.28, 0.16, 0.07)) -> Label3D:
	var l: Label3D = fk.schild(node, text, pos, size, col)
	l.visibility_range_end = 70.0
	l.double_sided = false
	return l


func laterne(pos: Vector3, weit := 6.0) -> void:
	laterne_n = Node3D.new()
	laterne_n.position = pos
	laterne_n.visible = false
	node.add_child(laterne_n)
	var b := teil("Laempchen", Vector3.ZERO, 0.0, laterne_n)
	b.scale = Vector3.ONE * 3.0
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1, 0.85, 0.5)
	m.emission_enabled = true
	m.emission = Color(1, 0.7, 0.3)
	m.emission_energy_multiplier = 2.0
	b.material_override = m
	var l := OmniLight3D.new()
	l.light_color = Color(1, 0.76, 0.45)
	l.light_energy = 2.4
	l.omni_range = weit
	l.position = Vector3(0, -0.25, 0)
	l.distance_fade_enabled = true
	l.distance_fade_begin = 30.0
	laterne_n.add_child(l)


func mensch(mesh: String, pos: Vector3, ry := 0.0) -> Dictionary:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = ry
	node.add_child(n)
	var k: MeshInstance3D = fk.teil(n, "helfer", mesh, Vector3.ZERO)
	figur = {"n": n, "k": k, "blase": fk.blase(n, 1.9)}
	return figur


func sagen(text: String, sek := 4.0) -> void:
	if headless or figur.is_empty():
		return
	(figur.blase as Label3D).text = text
	ruf = sek


func _blase(delta: float) -> void:
	if figur.is_empty():
		return
	ruf = maxf(0.0, ruf - delta)
	(figur.blase as Label3D).visible = ruf > 0.0


func welt(lokal: Vector3) -> Vector3:
	return node.global_transform * lokal


func t() -> float:
	return Time.get_ticks_msec() * 0.001


func jetzt() -> float:
	return Time.get_unix_time_from_system()


func partikel(pos: Vector3, farbe: Color, menge: int, leben: float, tempo: Vector3, streu: float, gr: float, schwerkraft := 0.0) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE * gr
	var m := StandardMaterial3D.new()
	m.albedo_color = farbe
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if farbe.a < 1.0 else BaseMaterial3D.TRANSPARENCY_DISABLED
	p.mesh = bm
	p.material_override = m
	p.amount = menge
	p.lifetime = leben
	p.direction = tempo.normalized()
	p.initial_velocity_min = tempo.length() * 0.7
	p.initial_velocity_max = tempo.length() * 1.2
	p.spread = 12.0
	p.gravity = Vector3(0, -schwerkraft, 0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = streu
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_range_end = 60.0
	p.emitting = false
	p.position = pos
	node.add_child(p)
	return p


func an(p: CPUParticles3D, ja: bool) -> void:
	if p.emitting != ja:
		p.emitting = ja


## Host: steht der Absender wirklich hier?
func da(s: int, reich := 11.0) -> bool:
	var p = main._player(s)
	return node != null and p != null and main._flat(p.global_position).distance_to(main._flat(node.global_position)) < reich


func daten(schluessel: String) -> Dictionary:
	if not main.prog.has(schluessel):
		main.prog[schluessel] = {}
	return main.prog[schluessel]


## Host: nimmt bis zu n Stämme, erst was man trägt, dann aus dem Holzlager
func holz_nehmen(s: int, n: int) -> int:
	var lst: Array = main.carry_list.get(s, [])
	var k := mini(n, lst.size())
	if k > 0:
		main._set_carry_list(s, lst.slice(k))
	var l := mini(n - k, int(main.wood_store))
	if l > 0:
		main.wood_store -= l
		main._fill_racks()
	return k + l


func auf() -> void:
	fk.fenster = self
	main.open_overlay("ort7")
	var lp = main.local_player  # die Kamera dreht sich zum Ort, das Fenster steht rechts daneben
	if lp and node:
		var y0: float = lp.yaw
		var ziel: float = main._yaw_to(lp.global_position, node.global_position) - 0.42
		create_tween().tween_method(func(x: float): lp.yaw = x, y0, y0 + wrapf(ziel - y0, -PI, PI), 0.4).set_trans(Tween.TRANS_SINE)


## Fenster-Inhalt (main.overlay_body), Kinder überschreiben
func fuellen() -> void:
	pass


func kopf(text: String) -> void:
	main.overlay_title.text = text


func absatz(text: String, gr := 17) -> RichTextLabel:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", main.guistil.kachel_sb("card"))
	pc.set_meta("parch", true)
	pc.custom_minimum_size = Vector2(660, 0)
	main.overlay_body.add_child(pc)
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_theme_color_override("default_color", main.guistil.INK)
	r.add_theme_font_size_override("normal_font_size", gr)
	r.add_theme_font_size_override("bold_font_size", gr + 1)
	r.text = text
	pc.add_child(r)
	return r


func target(_pos: Vector3) -> Array:
	return []


func prompt(_t: Array) -> String:
	return ""


func use(_t: Array) -> void:
	pass


func selbsttest() -> Array:
	return []


func innen_check() -> Array:
	return []


func posen() -> void:
	pass


## Kontrollbild-Pose von vorn
func pose(nm: String, von: Vector3, auf_: Vector3, neig := 0.0, tun := Callable()) -> void:
	main.shot_posen.append([nm, func():
		if tun.is_valid():
			tun.call()
		main._pose(welt(von), welt(auf_), neig)])
