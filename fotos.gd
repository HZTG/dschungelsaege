extends Node
## Update 125 Foto-Kamera und Foto-Wand.
## - [P] nimmt die Kamera hoch: Ich-Sicht mit Sucher, unten steht das Motiv (Freund, Kapi, Begleiter, Affe, Baum).
##   Nochmal [P]: Klick! Blitz (sehen alle), das Bild landet in user://fotos und als echtes Bild an der Foto-Wand.
## - Foto-Wand neben der Taverne: die letzten 12 Fotos des Teams, mit Motiv und Fotograf. [E] auf ein Foto: groß ansehen.
## - Fotos von Motiven erfüllen Dorf-Aufträge ("Mach ein Foto von einem Affen").
## Daten: main.prog.fotowand {liste: [{id, von, motiv}]}. Bilder (JPG, klein) liegen beim Host in user://fotowand/<id>.jpg,
## Mitspieler bekommen sie per RPC und halten sie im Speicher.

var main: Node
var fk: Node
var headless := DisplayServer.get_name() == "headless"

const PLATZ := AABB(Vector3(-2.6, 0.1, -2.6), Vector3(5.2, 3.4, 3.4))
const PLAETZE := 12
const BREITE := 320
const HOEHE := 180
const MAX_BYTES := 120000
const ORDNER := "user://fotowand"
const MOTIV_NAME := {"freund": "Freund", "kapi": "Kapi", "tier": "Begleiter", "affe": "Affe", "baum": "Baum", "": "Dschungel"}
const SUCHER_ZEIT := 25.0

var node: Node3D
var rahmen: Array = []       # je Platz {quad: MeshInstance3D, mat, schild: Label3D, pos}
var bilder := {}             # id -> ImageTexture
var angefragt := {}          # id -> true (Client hat schon gefragt)
var sig := ""
var oben := false            # Kamera hoch
var oben_t := 0.0
var war_ego := false
var motiv := ""
var motiv_name := ""
var motiv_t := 0.0
var sucher: Control
var sucher_txt: Label
var gross: TextureRect
var letzte := {}             # Host: peer -> ms (nicht spammen)
var platz_t := 0.0
var platziert := 0


func liste() -> Array:
	return main.prog.get("fotowand", {}).get("liste", [])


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
	oben = an
	oben_t = 0.0
	if an:
		war_ego = lp.first_person
		if not lp.first_person:
			lp.toggle_view()
		_sucher_bauen()
		sucher.visible = true
		main.play_sfx("klack", null, -8.0, 1.8)
	else:
		if sucher:
			sucher.visible = false
		if lp.first_person != war_ego:
			lp.toggle_view()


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
	sucher_txt.add_theme_font_size_override("font_size", 26)
	sucher_txt.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	sucher_txt.add_theme_constant_override("outline_size", 8)
	sucher_txt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sucher_txt.anchor_left = 0.0
	sucher_txt.anchor_right = 1.0
	sucher_txt.anchor_top = 0.8
	sucher_txt.anchor_bottom = 0.8
	sucher_txt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sucher.add_child(sucher_txt)


func _ausloesen() -> void:
	var lp = main.local_player
	var m := motiv
	main.ui_root.visible = false
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img: Image = main.get_viewport().get_texture().get_image()
	main.ui_root.visible = true
	if img == null or img.is_empty():  # ohne Bildschirm gibt es kein Bild
		_hoch(false)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://fotos"))
	var pfad := "user://fotos/foto_%s.png" % Time.get_datetime_string_from_system().replace(":", "-")
	img.save_png(pfad)
	var klein := img.duplicate() as Image
	klein.resize(BREITE, HOEHE, Image.INTERPOLATE_BILINEAR)
	var bytes: PackedByteArray = klein.save_jpg_to_buffer(0.8)
	req_foto.rpc_id(1, bytes, m)
	blitz.rpc(lp.global_position + Vector3(0, 1.7, 0) if lp else Vector3.ZERO)
	main.notify_local("Klick! %s an der Foto-Wand. Original: %s" % [MOTIV_NAME.get(m, "Foto"), ProjectSettings.globalize_path(pfad)])
	_hoch(false)


@rpc("any_peer", "call_local", "unreliable")
func blitz(pos: Vector3) -> void:
	if headless or main.local_player == null or main.local_player.global_position.distance_to(pos) > 60.0:
		return
	var l := OmniLight3D.new()
	l.light_energy = 6.0
	l.omni_range = 9.0
	l.light_color = Color(1, 1, 0.95)
	main.add_child(l)
	l.global_position = pos
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, 0.25)
	tw.tween_callback(l.queue_free)
	main.play_sfx("klack", pos, -3.0, 2.2)


## Was ist gerade im Sucher? Freund > Kapi > Begleiter > Affe > Baum
func _motiv_suchen() -> void:
	var lp = main.local_player
	if lp == null or lp.cam == null:
		return
	var co: Vector3 = lp.cam.global_position
	var fw: Vector3 = -lp.cam.global_transform.basis.z
	var im_bild := func(p: Vector3, r: float) -> bool:
		var d: Vector3 = p - co
		return d.length() < r and d.length() > 0.5 and fw.dot(d.normalized()) > 0.94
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
	l.append({"id": id, "von": main._pname(s), "motiv": m})
	while l.size() > PLAETZE:
		var alt: Dictionary = l.pop_front()
		DirAccess.remove_absolute(ProjectSettings.globalize_path("%s/%d.jpg" % [ORDNER, int(alt.id)]))
	fw["liste"] = l
	main.prog["fotowand"] = fw
	bild.rpc(id, bytes)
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
	sig = ""


# ---------------------------------------------------------------- Foto-Wand

func bauen() -> void:
	node = Node3D.new()
	node.name = "FotoWand"
	main.add_child(node)
	var holz := Color(0.55, 0.36, 0.2)
	fk.kiste(node, Vector3(4.6, 2.4, 0.12), Vector3(0, 1.75, 0), Color(0.72, 0.55, 0.36))  # Kork-Wand
	fk.rolle(node, 0.1, 2.95, Vector3(-2.4, 1.475, 0.12), holz, 6)
	fk.rolle(node, 0.1, 2.95, Vector3(2.4, 1.475, 0.12), holz, 6)
	fk.kiste(node, Vector3(5.2, 0.12, 0.7), Vector3(0, 3.01, 0.05), Color(0.62, 0.28, 0.2))  # Dächlein
	fk.schild(node, "FOTO-WAND", Vector3(0, 2.84, -0.075), 28, Color(0.3, 0.18, 0.08))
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
		rahmen.append({"quad": q, "mat": mat, "schild": l, "pos": p, "papier": papier})
	fk.kollision(node, [[Vector3(4.6, 2.4, 0.12), Vector3(0, 1.75, 0)], [Vector3(0.2, 2.95, 0.2), Vector3(-2.4, 1.475, 0.12)], [Vector3(0.2, 2.95, 0.2), Vector3(2.4, 1.475, 0.12)]])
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
			sucher_txt.text = "Motiv: %s%s     [P] auslösen" % [nm, (" (%s)" % motiv_name) if motiv_name != "" else ""]
		if oben_t > SUCHER_ZEIT or main.overlay_kind != "" or (main.local_player and not main.local_player.first_person):
			_hoch(false)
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
	var s := "[b]Foto-Wand[/b]  ·  %d Fotos\n[P] Kamera hoch, nochmal [P] auslösen.\nMotive: Freunde, Kapis, Begleiter, Affen, Bäume." % liste().size()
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
	for e in liste():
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
