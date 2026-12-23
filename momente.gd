extends "res://zielmodul.gd"
## Update 162 Beste Momente: bei großen Momenten macht das Spiel von allein ein sauberes Bild (ohne Anzeigen, zweite kleine Kamera).
## Der Host merkt sich Titel und Spieltag für alle, das Bild knipst jeder Rechner selbst: jeder hat seinen eigenen Blick darauf.
## Anschauen im Buch [J] unter "Momente", dort liegen auch die eigenen Fotos aus dem Album.
## Daten: main.prog.momente [{id, t, tag}], Bilder: user://momente/<id>.jpg

const ORDNER := "user://momente"
const MAX := 60
const GROESSE := Vector2i(480, 270)
const JE_SEITE := 6

var bilder := {}        # id -> Texture2D
var seite := 0
var gross := -1
var knipst := false


func liste() -> Array:
	return main.prog.get("momente", [])


## Host: diesen Moment festhalten, das Bild kommt nach "warte" Sekunden
func merken(titel: String, warte := 0.8) -> void:
	if not host():
		return
	var l: Array = liste()
	var id := int(Time.get_unix_time_from_system() * 10.0) % 2000000000
	while l.any(func(e): return int(e.id) == id):
		id += 1
	l.append({"id": id, "t": titel, "tag": int(main.draussen.klima.tage()) + 1})
	while l.size() > MAX:
		_weg(int(l.pop_front().id))
	main.prog["momente"] = l
	main.sync_prog.rpc(main.prog)
	knipsen.rpc(id, warte)


func _weg(id: int) -> void:
	bilder.erase(id)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("%s/%d.jpg" % [ORDNER, id]))


@rpc("authority", "call_local", "reliable")
func knipsen(id: int, warte: float) -> void:
	if headless:
		return
	await get_tree().create_timer(clampf(warte, 0.0, 12.0)).timeout
	while knipst and is_inside_tree():  # der Host hört vielleicht gerade auf
		await get_tree().process_frame
	if not is_inside_tree():
		return
	var cam: Camera3D = main.get_viewport().get_camera_3d()
	if cam == null:
		return
	knipst = true
	var vp := SubViewport.new()
	vp.size = GROESSE
	vp.world_3d = main.get_viewport().find_world_3d()
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)
	var k := Camera3D.new()
	vp.add_child(k)
	k.global_transform = cam.global_transform
	k.fov = cam.fov
	k.far = cam.far
	k.current = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var im: Image = vp.get_texture().get_image()
	vp.queue_free()
	knipst = false
	if im == null or im.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ORDNER))
	im.save_jpg("%s/%d.jpg" % [ORDNER, id], 0.85)
	bilder[id] = ImageTexture.create_from_image(im)


func bild(id: int) -> Texture2D:
	if not bilder.has(id):
		var im := Image.new()
		var pfad := "%s/%d.jpg" % [ORDNER, id]
		bilder[id] = ImageTexture.create_from_image(im) if FileAccess.file_exists(pfad) and im.load_jpg_from_buffer(FileAccess.get_file_as_bytes(pfad)) == OK else null
	return bilder[id]


func inhalt(ob: Control) -> void:
	var g: Node = main.guistil
	var l := liste()
	var fotos: int = fk.fotos.album().size()
	g.kachel(ob, "ht_foto", g.GOLD, tr("Eigene Fotos: %d" % fotos), "Mit [P] nimmst du die Kamera hoch. Alle Fotos kleben im Album.", [["Foto-Album", true, func():
		main.open_overlay("")
		fk.fotos.album_oeffnen()], ["Erinnerungsbuch", true, func():
		main.open_overlay("")
		fk.team.rueck.buch_auf()]], "card", -1, true)
	if l.is_empty():
		g.kachel(ob, "f_stern", g.GOLD, "Noch keine Momente", "Fällt etwas Großes, macht das Spiel von allein ein Bild davon.", [], "card_off")
		return
	if gross >= 0 and gross < l.size():
		var v: VBoxContainer = g.blatt(ob)
		_bild(v, l[gross], Vector2(700, 394))
		var r := HBoxContainer.new()
		r.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_child(r)
		g.knopf(r, "Älter", gross > 0, func(): _gross(gross - 1))
		g.knopf(r, "Alle Bilder", true, func(): _gross(-1))
		g.knopf(r, "Neuer", gross < l.size() - 1, func(): _gross(gross + 1))
		return
	var seiten := ceili(l.size() / float(JE_SEITE))
	seite = clampi(seite, 0, seiten - 1)
	var raster: GridContainer = g.raster(ob, 3)
	for i in JE_SEITE:
		var nr := l.size() - 1 - seite * JE_SEITE - i  # die neuesten zuerst
		if nr < 0:
			break
		var v: VBoxContainer = g.blatt(raster)
		_bild(v, l[nr], Vector2(260, 146))
		var k: Button = g.knopf(v, "Groß ansehen", true, func(): _gross(nr))
		k.custom_minimum_size.y = 40
	if seiten > 1:
		var r := HBoxContainer.new()
		r.alignment = BoxContainer.ALIGNMENT_CENTER
		ob.add_child(r)
		g.knopf(r, "Neuere", seite > 0, func(): _blaettern(-1))
		g.knopf(r, "Ältere", seite < seiten - 1, func(): _blaettern(1))


func _gross(i: int) -> void:
	gross = i
	main._fill_overlay()


func _blaettern(d: int) -> void:
	seite += d
	main._fill_overlay()


func _bild(v: Node, e: Dictionary, gr: Vector2) -> void:
	var t := TextureRect.new()
	t.texture = bild(int(e.id))
	if t.texture == null:
		t.texture = main.icon_tex("f_stern")
		t.modulate.a = 0.5
	t.custom_minimum_size = gr
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	t.set_meta("med", true)
	v.add_child(t)
	main.guistil._label(v, tr("Tag %d: %s" % [int(e.tag), tr(str(e.t))]), 17, main.guistil.INK, true).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func selbsttest() -> Array:
	var f := []
	var alt: Array = liste().duplicate(true)
	main.prog["momente"] = []
	for i in MAX + 3:
		merken("Probe %d" % i)
	var ids := {}
	for e in liste():
		ids[int(e.id)] = true
	if liste().size() != MAX or ids.size() != MAX or str(liste()[0].t) != "Probe 3":
		f.append("momente %d %d" % [liste().size(), ids.size()])
	main.prog["momente"] = alt
	return f
