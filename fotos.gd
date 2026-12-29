extends Node
## Update 125 Foto-Kamera und Foto-Wand.
## - [P] nimmt die Kamera hoch: Ich-Sicht mit Sucher, unten steht das Motiv (Freund, Kapi, Begleiter, Affe, Baum).
##   Nochmal [P]: Klick! Blitz (sehen alle), das Bild landet in user://fotos und als echtes Bild an der Foto-Wand.
## - Foto-Wand neben der Taverne: die letzten 12 Fotos des Teams, mit Motiv und Fotograf. [E] auf ein Foto: groß ansehen.
## - Fotos von Motiven erfüllen Dorf-Aufträge ("Mach ein Foto von einem Affen").
## Daten: main.prog.fotowand {liste: [{id, von, motiv}]}. Bilder (JPG, klein) liegen beim Host in user://fotowand/<id>.jpg,
## Mitspieler bekommen sie per RPC und halten sie im Speicher.
## Update 132 Fotomodus: [1] wechselt zwischen Sucher, freier Kamera um den Spieler und Selfie. Maus dreht, Mausrad fährt näher ran,
##   [W]/[S] hoch und runter, [Q]/[E] Pose (sehen alle), [R] Look, [P] oder Klick löst aus, [Esc] packt die Kamera weg.
## - Foto-Album (rotes Buch an der Bonsai-Bank, natur.gd): die letzten 48 Fotos des Teams zum Durchblättern.
##   Daten: main.prog.fotowand.album [{id, von, motiv, z}], "liste" ist unverändert. Eine Bild-Datei verschwindet erst,
##   wenn sie weder an der Wand noch im Album ist.

var main: Node
var fk: Node
var headless := DisplayServer.get_name() == "headless"

const PLATZ := AABB(Vector3(-2.6, 0.1, -2.6), Vector3(5.2, 3.4, 3.4))
const PLAETZE := 12
const BREITE := 320
const HOEHE := 180
const MAX_BYTES := 120000
const ORDNER := "user://fotowand"
const ALBUM_MAX := 48
const ORIGINALE_MAX := 200   # so viele große Bilder legt das Spiel höchstens in user://fotos ab (gelöscht wird nie eins)
const MODI := ["Sucher", "Freie Kamera", "Selfie"]
const LOOKS := ["Normal", "Warm", "Schwarzweiß", "Altes Foto", "Kräftig", "Traum"]
## Posen: [Name, Arm links x, z, Arm rechts x, z, Beine x, Hüpfen, tiefer]
const POSEN := [["Locker", 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0], ["Winken", 0.0, -0.1, 2.7, 0.35, 0.0, 0.0, 0.0], ["Jubel", 2.8, -0.45, 2.8, 0.45, 0.0, 0.18, 0.0],
	["Starke Arme", 1.35, -1.2, 1.35, 1.2, 0.0, 0.0, 0.0], ["Da lang!", 0.0, -0.1, 1.6, 0.2, 0.0, 0.0, 0.0], ["Hände in die Hüften", 0.35, -0.75, 0.35, 0.75, 0.0, 0.0, 0.0],
	["Hinsetzen", 0.5, -0.2, 0.5, 0.2, -1.45, 0.0, -0.42], ["Tanzen", 2.4, -0.3, 0.6, 0.3, 0.0, 0.12, 0.0]]
const SELFIE_POSE := 99
const KAMERA_POSE := 98      # Figur hält die alte Kamera vors Gesicht (so sehen es die Freunde)
const KAMERA_ORT := Vector3(0, 1.32, -0.52)
const FREI_ZEIT := 180.0
const MOTIV_NAME := {"selfie": "Selfie", "freund": "Freund", "kapi": "Kapi", "tier": "Begleiter", "affe": "Affe", "baum": "Baum", "gruppe": "Gruppenfoto", "opa": "Opas erstes Foto", "hochzeit": "Hochzeit", "": "Dschungel"}
const SUCHER_ZEIT := 25.0
## Kleine Foto-Ideen auf den leeren Plätzen der Wand
const IDEEN := ["Ein Foto von\ndir selbst", "Ein Foto von\neinem Affen", "Ein Foto vom\ngrößten Baum", "Ein Foto von\neinem Freund", "Ein Foto vom\nLagerfeuer", "Ein Foto bei\nRegen",
	"Ein Foto von\neinem Tier", "Ein Foto in\nder Nacht", "Ein Foto von\nallen zusammen", "Ein Foto vom\nWasserfall", "Ein Foto von\nKapi", "Ein Foto vom\nCamp von oben"]

var node: Node3D
var rahmen: Array = []       # je Platz {quad: MeshInstance3D, mat, schild: Label3D, pos}
var bilder := {}             # id -> ImageTexture
var angefragt := {}          # id -> true (Client hat schon gefragt)
var sig := ""
var oben := false            # Kamera hoch
var oben_t := 0.0
var war_ego := false
var war_oben := false  # Handy: vorher Ansicht von oben
var motiv := ""
var motiv_name := ""
var motiv_t := 0.0
var sucher: Control
var sucher_txt: Label
var gross: TextureRect
var letzte := {}             # Host: peer -> ms (nicht spammen)
var platz_t := 0.0
var platziert := 0
var modus := 0               # 0 Sucher, 1 freie Kamera, 2 Selfie
var fcam: Camera3D
var f_yaw := 0.0
var f_pitch := -0.15
var f_abst := 4.0
var f_hoch := 0.0
var f_ort := Vector3.INF     # weiche Kamera-Position
var pose_nr := 0
var look := 0
var look_layer: CanvasLayer
var look_mat: ShaderMaterial
var knipst := false


func liste() -> Array:
	return main.prog.get("fotowand", {}).get("liste", [])


func album() -> Array:
	return main.prog.get("fotowand", {}).get("album", [])


## player._playing(): bei freier Kamera steht die Figur still
func frei() -> bool:
	return oben and modus > 0


# ---------------------------------------------------------------- Kamera

## Taste [P]: erst hoch, dann auslösen
func taste() -> void:
	if main.local_player == null or main.overlay_kind != "":
		return
	if gross and gross.visible:
		gross.visible = false
		return
	if not oben:
		_hoch(true)
	else:
		_ausloesen()


func _hoch(an: bool) -> void:
	var lp = main.local_player
	if lp == null or an == oben:
		return
	if an and main.build_mode:
		main.toggle_build()  # Kamera hoch heißt Hammer weg
	if an:
		main.funktionen.campmusik.weglegen()  # [R] und [1] gehören jetzt der Kamera
	oben = an
	oben_t = 0.0
	if an:
		war_oben = lp.mob
		if war_oben:
			lp.sicht_oben(false)
		war_ego = lp.first_person
		if not lp.first_person:
			lp.toggle_view()
		modus = 0
		pose_nr = 0
		_sucher_bauen()
		_look_setzen(look)
		sucher.visible = true
		_pose_melden(KAMERA_POSE)
		main.play_sfx("ticktack", null, -4.0, 1.0)
	else:
		_modus_setzen(0)
		_pose_melden(0)
		if sucher:
			sucher.visible = false
		if look_layer:
			look_layer.visible = false
		if lp.first_person != war_ego:
			lp.toggle_view()
		if war_oben:
			lp.sicht_oben(true)


## Sucher (Ich-Sicht) oder eigene Kamera um die Figur herum
func _modus_setzen(m: int) -> void:
	var lp = main.local_player
	if lp == null or m == modus:
		return
	modus = m
	oben_t = 0.0
	if m > 0:
		if lp.first_person:
			lp.toggle_view()
		if fcam == null:
			fcam = Camera3D.new()
			fcam.far = lp.cam.far
			add_child(fcam)
		fcam.fov = 62.0 if m == 1 else 74.0
		fcam.attributes = lp.cam.attributes
		f_yaw = lp.yaw + PI + (0.5 if m == 1 else 0.28)  # vor der Figur
		f_pitch = -0.12
		f_abst = 4.2 if m == 1 else 1.25
		f_hoch = 0.0
		f_ort = Vector3.INF
		_pose_melden(SELFIE_POSE if m == 2 else 0)
		_frei_kamera(1.0)
		fcam.make_current()
	else:
		if fcam and fcam.current:
			lp.cam.make_current()
		_pose_melden(KAMERA_POSE)
		if oben and not lp.first_person:
			lp.toggle_view()


## Kamera kreist um den Kopf der Figur, Wände halten sie auf
func _frei_kamera(delta: float) -> void:
	var lp = main.local_player
	var mitte: Vector3 = lp.global_position + Vector3(0, 1.35 if modus == 1 else 1.6, 0)
	var ri := Vector3(sin(f_yaw) * cos(f_pitch), -sin(f_pitch), cos(f_yaw) * cos(f_pitch))
	var ziel := mitte + ri * f_abst + Vector3(0, f_hoch, 0)
	var q := PhysicsRayQueryParameters3D.create(mitte, ziel, 1)
	q.exclude = [lp.get_rid()]
	var treffer: Dictionary = lp.get_world_3d().direct_space_state.intersect_ray(q)
	if not treffer.is_empty():
		ziel = treffer.position + (mitte - ziel).normalized() * 0.25
	ziel.y = maxf(ziel.y, 0.25)
	f_ort = ziel if f_ort == Vector3.INF else f_ort.lerp(ziel, minf(1.0, delta * 10.0))
	fcam.global_position = f_ort
	var blick := mitte + (Vector3(0, f_hoch * 0.35, 0) if modus == 1 else Vector3(0, 0.05, 0))
	if f_ort.distance_to(blick) > 0.1:
		fcam.look_at(blick)


func _pose_melden(p: int) -> void:
	req_pose.rpc(p)


## Pose einer Figur, alle sehen sie (0 = keine)
@rpc("any_peer", "call_local", "reliable")
func req_pose(p: int) -> void:
	var pl: Node3D = main._player(main._sender() if multiplayer.get_remote_sender_id() != 0 else multiplayer.get_unique_id())
	if pl == null or (not p in [SELFIE_POSE, KAMERA_POSE] and (p < 0 or p >= POSEN.size())):
		return
	pl.set_meta("foto_pose", p)
	if not headless:
		var ka: Node3D = pl.model.get_node_or_null("FotoKamera")
		if ka == null and p == KAMERA_POSE:
			ka = main.haende.foto_bauen(pl.model)
			ka.position = KAMERA_ORT
		if ka:
			ka.visible = p == KAMERA_POSE
	if p == 0:
		pl.arm_l.rotation.z = 0.0
		pl.arm_r.rotation.z = 0.0


## player._update_visuals ruft das zum Schluss, solange die Figur eine Pose hat
func pose_anwenden(pl: Node3D) -> void:
	var p := int(pl.get_meta("foto_pose", 0))
	if p == 0:
		return
	var t := Time.get_ticks_msec() * 0.001
	if p == SELFIE_POSE:  # rechter Arm hält die Kamera, links ein Winken
		pl.arm_r.rotation = Vector3(1.75, 0, 0.12)
		pl.arm_l.rotation = Vector3(2.5 + sin(t * 7.0) * 0.12, 0, -0.35)
		return
	if p == KAMERA_POSE:
		pl.arm_r.rotation = Vector3(1.75, 0, -0.35)
		pl.arm_l.rotation = Vector3(1.75, 0, 0.35)
		return
	var w: Array = POSEN[p]
	var wackel := sin(t * 8.0) * 0.22 if p in [1, 7] else 0.0
	pl.arm_l.rotation = Vector3(w[1] - wackel, 0, w[2])
	pl.arm_r.rotation = Vector3(w[3] + wackel, 0, w[4] + wackel)
	pl.leg_l.rotation.x = w[5]
	pl.leg_r.rotation.x = w[5]
	pl.model.position.y = pl.grund_y() + float(w[7]) + (pl.sitz_y if float(w[5]) > 1.0 and not pl.riding else 0.0) + absf(sin(t * 5.0)) * float(w[6])


func _look_setzen(l: int) -> void:
	look = posmod(l, LOOKS.size())
	if look_layer == null:
		look_layer = CanvasLayer.new()
		look_layer.layer = 0  # über der Welt, unter der Anzeige: der Look kommt mit aufs Bild
		main.add_child(look_layer)
		var r := ColorRect.new()
		r.set_anchors_preset(Control.PRESET_FULL_RECT)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		look_mat = ShaderMaterial.new()
		look_mat.shader = preload("res://shaders/fotolook.gdshader")
		r.material = look_mat
		look_layer.add_child(r)
	look_mat.set_shader_parameter("look", look)
	look_layer.visible = oben and look > 0


func _input(event: InputEvent) -> void:
	if not oben or main.overlay_kind != "" or knipst:
		return
	var weg := true
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_1:
				_modus_setzen((modus + 1) % MODI.size())
			KEY_R:
				_look_setzen(look + 1)
			KEY_ESCAPE:
				_hoch(false)
			KEY_Q, KEY_E:
				if modus == 0:
					weg = false
				elif modus == 1:
					pose_nr = posmod(pose_nr + (1 if event.physical_keycode == KEY_E else -1), POSEN.size())
					_pose_melden(pose_nr)
			_:
				weg = event.physical_keycode >= KEY_2 and event.physical_keycode <= KEY_9 or modus > 0 and event.physical_keycode in [KEY_V, KEY_F, KEY_G, KEY_H, KEY_X, KEY_B, KEY_TAB]
	elif event is InputEventMouseMotion and modus > 0 and main.steuert():
		var e: float = 0.003 * float(main.cfg.sens)
		var weg_maus: Vector2 = main.maus_weg(event)
		f_yaw -= weg_maus.x * e
		f_pitch = clampf(f_pitch - weg_maus.y * e, -1.2, 0.5 if modus == 1 else 0.3)
	elif event is InputEventMouseButton and event.pressed and modus > 0 and main.steuert():
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				f_abst = maxf(f_abst * 0.9, 1.8 if modus == 1 else 0.95)
			MOUSE_BUTTON_WHEEL_DOWN:
				f_abst = minf(f_abst * 1.1, 9.0 if modus == 1 else 2.0)
			MOUSE_BUTTON_LEFT:
				_ausloesen()
	else:
		weg = event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]  # sonst wechselt das Rad hinter dem Sucher die Sache in der Hand
	if weg:
		oben_t = 0.0
		get_viewport().set_input_as_handled()


func _sucher_bauen() -> void:
	if sucher:
		return
	sucher = Control.new()
	sucher.set_anchors_preset(Control.PRESET_FULL_RECT)
	sucher.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main.ui_root.add_child(sucher)
	for e in [[0.08, 0.1, 1, 1], [0.92, 0.1, -1, 1], [0.08, 0.9, 1, -1], [0.92, 0.9, -1, -1]]:  # Sucher-Ecken
		for lang in [true, false]:
			var r := ColorRect.new()
			r.color = Color(1, 1, 1, 0.85)
			r.mouse_filter = Control.MOUSE_FILTER_IGNORE
			r.anchor_left = e[0]
			r.anchor_right = e[0]
			r.anchor_top = e[1]
			r.anchor_bottom = e[1]
			var w := 60.0 if lang else 5.0
			var h := 5.0 if lang else 60.0
			r.offset_left = 0.0 if e[2] > 0 else -w
			r.offset_right = w if e[2] > 0 else 0.0
			r.offset_top = 0.0 if e[3] > 0 else -h
			r.offset_bottom = h if e[3] > 0 else 0.0
			sucher.add_child(r)
	var punkt := ColorRect.new()
	punkt.color = Color(1, 0.3, 0.2, 0.9)
	punkt.set_anchors_preset(Control.PRESET_CENTER)
	punkt.offset_left = -4
	punkt.offset_right = 4
	punkt.offset_top = -4
	punkt.offset_bottom = 4
	punkt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sucher.add_child(punkt)
	sucher_txt = Label.new()
	sucher_txt.add_theme_font_override("font", main.font_bold)
	sucher_txt.add_theme_font_size_override("font_size", 22)
	sucher_txt.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	sucher_txt.add_theme_constant_override("outline_size", 8)
	sucher_txt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sucher_txt.anchor_left = 0.0
	sucher_txt.anchor_right = 1.0
	sucher_txt.anchor_top = 0.12  # oben: unten hält man die Kamera
	sucher_txt.anchor_bottom = 0.12
	sucher_txt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sucher.add_child(sucher_txt)


func _ausloesen() -> void:
	if knipst:
		return
	knipst = true
	var lp = main.local_player
	var m := motiv
	if frei() and m != "freund":  # die eigene Figur ist drauf (mit Freund im Bild zählt der Freund)
		m = "selfie"
	main.ui_root.visible = false
	main.haende.foto_weg = true
	if modus == 0 and main.haende.rig:
		main.haende.rig.visible = false
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img: Image = main.get_viewport().get_texture().get_image()
	main.ui_root.visible = true
	main.haende.foto_weg = false
	knipst = false
	if img == null or img.is_empty():  # ohne Bildschirm gibt es kein Bild
		_hoch(false)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://fotos"))
	var pfad := "user://fotos/foto_%s.jpg" % Time.get_datetime_string_from_system().replace(":", "-")
	var platz_da := DirAccess.get_files_at("user://fotos").size() < ORIGINALE_MAX
	if platz_da:
		img.save_jpg(pfad, 0.92)
	var klein := img.duplicate() as Image
	klein.resize(BREITE, HOEHE, Image.INTERPOLATE_BILINEAR)
	var bytes: PackedByteArray = klein.save_jpg_to_buffer(0.8)
	req_foto.rpc_id(1, bytes, m)
	main.draussen.neu.teile.fotos.geknipst(klein)  # Update 168: Opas alte Fotos
	fk.tierbuch.foto(bytes)  # Update 163: ist ein Tier drauf, kommt es ins Tierbuch
	blitz.rpc(lp.global_position + Vector3(0, 1.7, 0) if lp else Vector3.ZERO)
	main.notify_local("Klick! %s hängt an der Foto-Wand und klebt im Album. %s" % [MOTIV_NAME.get(m, "Foto"),
		("Großes Bild: " + pfad.get_file()) if platz_da else "Der Ordner für große Bilder ist voll (%d Stück), dieses liegt nur im Spiel." % ORIGINALE_MAX])
	if modus == 0:  # frei und Selfie: Kamera bleibt oben fürs nächste Bild
		knipst = true
		await get_tree().create_timer(1.0).timeout  # Blitz, Ruck und Kurbel sehen, dann die Kamera runter
		knipst = false
		_hoch(false)


@rpc("any_peer", "call_local", "unreliable")
func blitz(pos: Vector3) -> void:
	if headless or main.local_player == null or main.local_player.global_position.distance_to(pos) > 60.0:
		return
	var l := OmniLight3D.new()
	l.light_energy = 1.0 if main.cfg.sanft else 6.0
	l.omni_range = 9.0
	l.light_color = Color(1, 1, 0.95)
	main.add_child(l)
	l.global_position = pos
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, 0.25)
	tw.tween_callback(l.queue_free)
	main.play_sfx("kamera", pos, -3.0, 1.0)


## Was ist gerade im Sucher? Freund > Kapi > Begleiter > Affe > Baum
func _motiv_suchen() -> void:
	var lp = main.local_player
	if lp == null or lp.cam == null:
		return
	var k3: Camera3D = fcam if frei() else lp.cam
	fk.tierbuch.suchen(k3, frei())  # Update 163
	var co: Vector3 = k3.global_position
	var fw: Vector3 = -k3.global_transform.basis.z
	var im_bild := func(p: Vector3, r: float) -> bool:
		var d: Vector3 = p - co
		return d.length() < r and d.length() > 0.5 and fw.dot(d.normalized()) > (0.8 if frei() else 0.94)
	motiv = ""
	motiv_name = ""
	for p in main.players_node.get_children():
		if p != lp and im_bild.call(p.global_position + Vector3(0, 1.0, 0), 30.0):
			motiv = "freund"
			motiv_name = str(p.player_name)
			return
	for k in fk.kapistall.kapis:
		if (k.n as Node3D).is_visible_in_tree() and im_bild.call((k.n as Node3D).global_position + Vector3(0, 0.6, 0), 25.0):
			motiv = "kapi"
			return
	for nm in (main.tiere.comps if main.tiere else {}):
		var c: Dictionary = main.tiere.comps[nm]
		var cn = c.get("node")
		if cn is Node3D and (cn as Node3D).is_visible_in_tree() and im_bild.call((cn as Node3D).global_position + Vector3(0, 0.3, 0), 20.0):
			motiv = "tier"
			return
	for mk in main.monkeys:
		var mn = mk.get("node")
		if mn is Node3D and (mn as Node3D).is_visible_in_tree() and im_bild.call(mk.pos + Vector3(0, 0.8, 0), 30.0):
			motiv = "affe"
			return
	var lp2: Vector2 = Vector2(co.x, co.z)
	for i in main.t_pos.size():  # Bäume: nur stehende, nah genug
		if main.t_state[i] != 0 or main.t_pos[i].distance_squared_to(lp2) > 900.0:
			continue
		if im_bild.call(Vector3(main.t_pos[i].x, co.y, main.t_pos[i].y), 30.0):
			motiv = "baum"
			motiv_name = str(main.tree_name(i))
			return


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_foto(bytes: PackedByteArray, m: String) -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var jetzt := Time.get_ticks_msec()
	if jetzt - int(letzte.get(s, -99999)) < 2000 or bytes.size() < 4 or bytes.size() > MAX_BYTES or not MOTIV_NAME.has(m):
		return
	if bytes[0] != 0xFF or bytes[1] != 0xD8:  # kein JPG
		return
	var test := Image.new()
	if test.load_jpg_from_buffer(bytes) != OK or test.get_width() > BREITE or test.get_height() > HOEHE:
		return
	letzte[s] = jetzt
	var id := int(Time.get_unix_time_from_system() * 1000.0) % 2000000000
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ORDNER))
	var f := FileAccess.open("%s/%d.jpg" % [ORDNER, id], FileAccess.WRITE)
	if f:
		f.store_buffer(bytes)
		f.close()
	var fw: Dictionary = main.prog.get("fotowand", {})
	var l: Array = fw.get("liste", [])
	var al: Array = fw.get("album", l.duplicate(true))  # alter Spielstand: die Wand-Fotos kleben schon im Album
	var pl: Node3D = main._player(s)
	l.append({"id": id, "von": main._pname(s), "motiv": m})
	al.append({"id": id, "von": main._pname(s), "motiv": m, "t": snappedf(main.day_time, 0.01), "z": main.zone_at(pl.global_position) if pl and main._dist_c(pl.global_position) > main.ZR[0] else 0})
	var raus := []
	while l.size() > PLAETZE:
		raus.append(int(l.pop_front().id))
	while al.size() > ALBUM_MAX:
		raus.append(int(al.pop_at(1 if str(al[0].motiv) == "opa" else 0).id))  # Opas Bild bleibt für immer vorne
	for r in raus:
		if not (l + al).any(func(e): return int(e.id) == r) and not fk.team.rueck.braucht(r) and not fk.fotowett.braucht(r) and not fk.fotoraetsel.braucht(r):
			DirAccess.remove_absolute(ProjectSettings.globalize_path("%s/%d.jpg" % [ORDNER, r]))
	fw["liste"] = l
	fw["album"] = al
	main.prog["fotowand"] = fw
	if m == "gruppe":
		fk.team.foto_fertig(s, id)  # Update 161: kommt auch ins Erinnerungsbuch
	bild.rpc(id, bytes)
	fk.fotowett.neu(s, al.back())  # Update 168
	fk.fotoraetsel.foto(s, al.back())  # Update 216
	main.sync_prog.rpc(main.prog)
	if m != "":
		fk.ereignis(s, "foto_" + m)


@rpc("any_peer", "call_local", "reliable")
func req_bild(id: int) -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var f := FileAccess.open("%s/%d.jpg" % [ORDNER, id], FileAccess.READ)
	if f == null:
		return
	var b := f.get_buffer(MAX_BYTES)
	f.close()
	if s == 1:
		bild(id, b)
	else:
		bild.rpc_id(s, id, b)


@rpc("authority", "call_local", "reliable")
func bild(id: int, bytes: PackedByteArray) -> void:
	if headless:
		return
	var img := Image.new()
	if bytes.size() < 2 or bytes.size() > MAX_BYTES or bytes[0] != 0xFF or img.load_jpg_from_buffer(bytes) != OK:
		return
	bilder[id] = ImageTexture.create_from_image(img)
	for alt_id in bilder.keys():  # Bilder, die nirgends mehr kleben, aus dem Speicher
		if alt_id != id and not (liste() + album()).any(func(e): return int(e.id) == alt_id) and not fk.team.rueck.braucht(alt_id) and not fk.fotowett.braucht(alt_id) and not fk.fotoraetsel.braucht(alt_id):
			bilder.erase(alt_id)
	sig = ""
	if album_offen:
		fk.natur.buch.neu()


# ---------------------------------------------------------------- Foto-Album (rotes Buch, natur.gd)

var album_offen := false


func album_oeffnen() -> void:
	album_offen = true
	var n := 1 + maxi(1, ceili(album().size() / 2.0))
	fk.natur.buch.zeigen(fk.natur.EINBAND.foto, n, _album_seite, [["Neueste", 0], ["Älteste", n - 1], ["Tierbuch", func(): fk.tierbuch.oeffnen()]])


## Seite 0 ist das Deckblatt, danach zwei Fotos je Seite, die neuesten zuerst
func _album_seite(s: Control, i: int) -> void:
	var b: Node = fk.natur.buch
	var al := album()
	if i == 0:
		b.text(s, "Foto-Album", Rect2(40, 200, 520, 70), 58, Color(0.6, 0.18, 0.14), true)
		b.text(s, "%d von %d Fotos eingeklebt" % [al.size(), ALBUM_MAX], Rect2(40, 290, 520, 40), 26, Color(0.38, 0.26, 0.13))
		b.text(s, "[P] nimmt die Kamera hoch.\n[1] wechselt: Sucher, Freie Kamera, Selfie.\n[Q] und [E] ändern die Pose, [R] den Look.\n[P] oder Klick löst aus.", Rect2(50, 360, 500, 250), 26)
		b.text(s, "Ist das Album voll, macht das älteste Foto Platz.", Rect2(50, 640, 500, 60), 22, Color(0.38, 0.26, 0.13))
		return
	if al.is_empty():
		b.text(s, "Noch ist alles leer. Mach dein erstes Foto!", Rect2(60, 330, 480, 100), 30, Color(0.38, 0.26, 0.13))
		return
	for k in 2:
		var nr := al.size() - 1 - ((i - 1) * 2 + k)
		if nr < 0:
			continue
		var e: Dictionary = al[nr]
		var id := int(e.id)
		var o := Vector2(50 + k * 14, 50 + k * 345)
		var pap := ColorRect.new()
		pap.color = Color(1, 1, 0.98)
		pap.position = o
		pap.size = Vector2(486, 320)
		pap.rotation = -0.02 if (nr % 2) == 0 else 0.022
		s.add_child(pap)
		if bilder.has(id):
			b.bild(pap, bilder[id], Rect2(15, 15, 456, 256), Color.WHITE, 0.0, true)
		else:
			b.text(pap, "Bild kommt ...", Rect2(15, 110, 456, 40), 24, Color(0.6, 0.55, 0.45))
			if not angefragt.has(id):
				angefragt[id] = true
				req_bild.rpc_id(1, id)
		var z := int(e.get("z", 0))
		var unter := "%s  ·  %s%s" % [MOTIV_NAME.get(str(e.motiv), "Foto"), str(e.von), ("  ·  " + str(main.ZONES[z].name)) if z > 0 and z < main.ZONES.size() else ""]
		var breit: float = pap.get_theme_font("font", "Label").get_string_size(tr(unter), HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		b.text(pap, unter, Rect2(10, 278, 466, 34), clampi(int(22.0 * 455.0 / maxf(breit, 1.0)), 13, 22))  # immer eine Zeile, sonst rutscht der Rest unter das Papier


# ---------------------------------------------------------------- Foto-Wand

func bauen() -> void:
	node = Node3D.new()
	node.name = "FotoWand"
	main.add_child(node)
	fk.teil(node, "spassviertel", "FotoWand", Vector3.ZERO)  # art/spassviertel.py
	fk.schild(node, "FOTO-WAND", Vector3(0, 3.24, -0.13), 40, Color(0.3, 0.18, 0.08))
	for i in PLAETZE:
		var p := Vector3(-1.65 + (i % 4) * 1.1, 2.33 - (i / 4) * 0.72, -0.07)
		var papier = fk.kiste(node, Vector3(0.98, 0.6, 0.01), p, Color(0.95, 0.93, 0.86))
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(0.88, 0.495)
		q.mesh = qm
		q.position = p + Vector3(0, 0.035, -0.012)
		q.rotation.y = PI
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(0.85, 0.83, 0.78)
		q.material_override = mat
		node.add_child(q)
		var l = fk.schild(node, "", p + Vector3(0, -0.255, -0.012), 11, Color(0.25, 0.18, 0.1))
		var idee = fk.schild(node, IDEEN[i], p + Vector3(0, 0.035, -0.016), 48, Color(0.3, 0.2, 0.12))
		idee.pixel_size = 0.0014
		idee.width = 330.0
		idee.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		idee.set_meta("schrift_frei", true)
		rahmen.append({"idee": idee, "quad": q, "mat": mat, "schild": l, "pos": p, "papier": papier})
	fk.kollision(node, [[Vector3(4.6, 2.4, 0.12), Vector3(0, 1.75, 0)], [Vector3(0.36, 2.95, 0.3), Vector3(-2.45, 1.475, 0)], [Vector3(0.36, 2.95, 0.3), Vector3(2.45, 1.475, 0)]])
	gross = TextureRect.new()
	gross.set_anchors_preset(Control.PRESET_FULL_RECT)
	gross.offset_left = 120
	gross.offset_right = -120
	gross.offset_top = 80
	gross.offset_bottom = -80
	gross.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	gross.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	gross.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	gross.visible = false
	gross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if main.ui_root:
		main.ui_root.add_child(gross)
	_platz()


func _platz() -> void:
	var t: Node3D = fk.taverne.node if fk.taverne else null
	if t and t.is_inside_tree() and platziert > 0:
		fk.platz(node, PLATZ, [11.0, 13.0, 15.0, 18.0, 22.0, 27.0], platziert >= 2, t.global_position)
	else:
		fk.platz(node, PLATZ, [26.0, 30.0, 34.0, 38.0, 43.0])


func _process(delta: float) -> void:
	if node == null or not main.in_game:
		return
	platz_t += delta
	if (platziert == 0 and platz_t > 12.0) or (platziert == 1 and platz_t > 14.5):
		platziert += 1
		_platz()
	if headless:
		return
	if oben:
		oben_t += delta
		motiv_t -= delta
		if motiv_t <= 0.0:
			motiv_t = 0.2
			_motiv_suchen()
			var nm: String = MOTIV_NAME.get(motiv, "Dschungel")
			if fk.tierbuch.im_sucher != "" and motiv != "freund":
				nm = tr(fk.tierbuch.ARTEN[fk.tierbuch.im_sucher][0]) + ("" if fk.tierbuch.buch().has(fk.tierbuch.im_sucher) else tr(" (neu fürs Tierbuch!)"))
				motiv_name = ""
			var such := "%s   ·   Look: %s\n" % [MODI[modus], LOOKS[look]]
			if modus == 0:
				such += "Motiv: %s%s\n[P] auslösen   [1] Freie Kamera   [R] Look   [Esc] weg" % [nm, (" (%s)" % motiv_name) if motiv_name != "" else ""]
			elif modus == 1:
				such += "Pose: %s\n[P] Klick!   [Q][E] Pose   [R] Look   [1] Selfie\nMaus drehen   Mausrad näher   [W][S] hoch, runter" % POSEN[pose_nr][0]
			else:
				such += "Bitte lächeln!\n[P] Klick!   [R] Look   [1] Sucher\nMaus drehen   Mausrad näher"
			if main.mobile:  # nur die ersten zwei Zeilen: was die Knöpfe tun, steht auf den Knöpfen
				such = "\n".join(such.split("\n").slice(0, 2))
			sucher_txt.text = such
		if frei():
			f_hoch = clampf(f_hoch + (Input.get_action_strength("move_forward") - Input.get_action_strength("move_back")) * delta * 1.6, -0.9, 2.5 if modus == 1 else 0.6)
			_frei_kamera(delta)
		if oben_t > (FREI_ZEIT if modus > 0 else SUCHER_ZEIT) or main.overlay_kind != "" or (modus == 0 and not main.local_player.first_person):
			_hoch(false)
	if album_offen and not fk.natur.buch.aktiv:
		album_offen = false
	if gross and gross.visible and main.local_player and main.local_player.velocity.length() > 0.5:
		gross.visible = false
	var s := str(liste()) + str(bilder.size())
	if s != sig:
		sig = s
		_wand()
	if fk.nah(node, 8.0):
		var i := _ziel()
		if i >= 0 or fk.schaut(node.global_transform * Vector3(0, 1.8, 0), 6.0, 0.8):
			_karte(i)


func _wand() -> void:
	var l := liste()
	for i in PLAETZE:
		var r: Dictionary = rahmen[i]
		var mat: StandardMaterial3D = r.mat
		r.idee.visible = i >= l.size()
		if i >= l.size():
			mat.albedo_texture = null
			mat.albedo_color = Color(0.85, 0.83, 0.78)
			(r.schild as Label3D).text = ""
			continue
		var e: Dictionary = l[l.size() - 1 - i]  # neuestes oben links
		var id := int(e.id)
		if bilder.has(id):
			mat.albedo_texture = bilder[id]
			mat.albedo_color = Color.WHITE
		else:
			mat.albedo_texture = null
			mat.albedo_color = Color(0.6, 0.6, 0.6)
			if not angefragt.has(id):
				angefragt[id] = true
				req_bild.rpc_id(1, id)
		(r.schild as Label3D).text = "%s · %s" % [MOTIV_NAME.get(str(e.motiv), "Foto"), str(e.von)]


func _ziel() -> int:
	return main.interact.bester(range(mini(PLAETZE, liste().size())).map(func(i): return [node.global_transform * (rahmen[i].pos as Vector3), 4.0, 0.985]))


func target(_pos: Vector3) -> Array:
	if node == null or not fk.nah(node, 6.0):
		return []
	var i := _ziel()
	return ["ansehen", i] if i >= 0 else []


func prompt(_t: Array) -> String:
	return "[E] Foto groß ansehen"


func use(t: Array) -> void:
	var l := liste()
	var i := int(t[1])
	if i >= l.size():
		return
	var id := int(l[l.size() - 1 - i].id)
	if bilder.has(id) and gross:
		gross.texture = bilder[id]
		gross.visible = true


func _karte(i: int) -> void:
	var s := "[b]Foto-Wand[/b]  ·  %d Fotos\n[P] Kamera hoch, nochmal [P] auslösen, [1] Selfie.\nMotive: Freunde, Kapis, Begleiter, Affen, Bäume." % liste().size()
	var wp: Vector3 = node.global_transform * Vector3(2.9, 2.6, 0)
	if i >= 0:
		var l := liste()
		var e: Dictionary = l[l.size() - 1 - i]
		s = "[b]%s[/b]  ·  von %s\n[E] groß ansehen" % [MOTIV_NAME.get(str(e.motiv), "Foto"), str(e.von)]
		wp = node.global_transform * ((rahmen[i].pos as Vector3) + Vector3(0, 0.6, -0.1))
	fk.karte(wp, "st_trophaeen", s)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("fotowand", null)
	main.prog.erase("fotowand")
	var img := Image.create(BREITE, HOEHE, false, Image.FORMAT_RGB8)
	img.fill(Color(0.3, 0.6, 0.3))
	var b := img.save_jpg_to_buffer(0.8)
	letzte.clear()
	req_foto(b, "affe")
	if liste().size() != 1 or str(liste()[0].motiv) != "affe":
		f.append("fotos wand %s" % str(liste()))
	req_foto(b, "baum")  # zu schnell hintereinander: nichts
	if liste().size() != 1:
		f.append("fotos spam")
	letzte.clear()
	req_foto(PackedByteArray([1, 2, 3]), "baum")  # kaputtes Bild
	if liste().size() != 1:
		f.append("fotos kaputt")
	if album().size() != 1:
		f.append("fotos album")
	var erste := int(liste()[0].id) if not liste().is_empty() else 0
	for k in PLAETZE + 1:  # Wand voll: das erste Bild bleibt im Album und als Datei
		letzte.clear()
		OS.delay_msec(2)
		req_foto(b, "selfie")
	if liste().size() != PLAETZE or album().size() != PLAETZE + 2 or not FileAccess.file_exists("%s/%d.jpg" % [ORDNER, erste]):
		f.append("fotos wand voll %d %d" % [liste().size(), album().size()])
	for k in ALBUM_MAX - PLAETZE - 1:
		letzte.clear()
		OS.delay_msec(2)
		req_foto(b, "selfie")
	if album().size() != ALBUM_MAX or FileAccess.file_exists("%s/%d.jpg" % [ORDNER, erste]):
		f.append("fotos album voll %d" % album().size())
	album()[0]["motiv"] = "opa"  # Opas Bild bleibt, das zweite macht Platz
	letzte.clear()
	OS.delay_msec(2)
	req_foto(b, "selfie")
	if album().size() != ALBUM_MAX or str(album()[0].motiv) != "opa":
		f.append("fotos opas bild ist weg")
	for e in album():
		DirAccess.remove_absolute(ProjectSettings.globalize_path("%s/%d.jpg" % [ORDNER, int(e.id)]))
	letzte.clear()
	if alt == null:
		main.prog.erase("fotowand")
	else:
		main.prog["fotowand"] = alt
	return f


func innen_check() -> Array:
	return fk.innen(node)


func posen() -> void:
	var ma = main
	var n: Node3D = node
	var kn: Callable = func(m: int, p: int, l: int, abst: float):
		ma._pose(fk.taverne.node.global_transform * Vector3(0, 0.3, -7.0), fk.taverne.node.global_transform * Vector3(0, 1.5, -20.0), 0.0)
		_hoch(true)
		_modus_setzen(m)
		if m == 1:
			_pose_melden(p)
			pose_nr = p
		_look_setzen(l)
		f_abst = abst
		await get_tree().create_timer(1.2).timeout
	ma.shot_posen.append(["foto_frei", func(): await kn.call(1, 2, 0, 4.0)])
	ma.shot_posen.append(["foto_frei_sitz", func():
		pose_nr = 6
		_pose_melden(6)
		_look_setzen(3)
		await get_tree().create_timer(1.0).timeout])
	ma.shot_posen.append(["foto_selfie", func():
		_modus_setzen(2)
		_look_setzen(1)
		await get_tree().create_timer(1.0).timeout])
	ma.shot_posen.append(["foto_album", func():
		for l in 4:
			_look_setzen([0, 2, 4, 5][l])
			f_yaw += 0.5
			letzte.clear()
			await get_tree().create_timer(0.4).timeout
			await _ausloesen()
		_hoch(false)
		look = 0
		await get_tree().create_timer(0.4).timeout
		album_oeffnen()
		await get_tree().create_timer(1.0).timeout])
	ma.shot_posen.append(["foto_album_zu", func(): ma.open_overlay("")])
	ma.shot_posen.append(["foto_sucher", func():
		ma._pose(fk.taverne.node.global_transform * Vector3(0, 0.5, -14.0), fk.taverne.node.global_transform * Vector3(0, 1.5, 0), 0.0)
		_hoch(true)])
	ma.shot_posen.append(["foto_wand", func():
		_hoch(false)
		await get_tree().create_timer(0.3).timeout
		for k in 3:  # echte Bilder aus dem Spiel an die Wand
			ma._pose(n.global_transform * Vector3(-4.0 + k * 3.0, 0.5, -9.0), n.global_transform * Vector3(k * 2.0 - 2.0, 1.0, -20.0), -0.1)
			await get_tree().create_timer(0.6).timeout
			letzte.clear()
			await _ausloesen()
			await get_tree().create_timer(0.4).timeout
		ma._pose(n.global_transform * Vector3(0, 0.5, -3.6), n.global_transform * Vector3(0, 1.75, 0), 0.0)])
