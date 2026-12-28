extends Node
## Opa knipst: bei der Übergabe seiner Axt macht er ein Bild von dir, verwackelt und mit dem Daumen drauf. Es ist das erste Foto im Album
## und macht dort nie Platz (fotos.gd). Läuft nur beim Beschenkten: eine zweite kleine Kamera schaut aus Opas Augen, ein zweites
## Bild legt sie fünfmal versetzt übereinander und malt den Daumen dazu.

const WACKEL := [Vector2(0, 0), Vector2(5, 2), Vector2(-4, 3), Vector2(8, -3), Vector2(-7, -2)]
const HAUT := Color(0.86, 0.6, 0.46)

var main: Node


## auge: Opas Kopf, zu: der Beschenkte
func los(auge: Vector3, zu: Vector3) -> void:
	var g := Vector2i(main.funktionen.fotos.BREITE, main.funktionen.fotos.HOEHE)
	var welt := _bild(g)
	welt.world_3d = main.get_viewport().world_3d
	var cam := Camera3D.new()
	cam.fov = 58.0
	cam.cull_mask = main.local_player.cam.cull_mask
	welt.add_child(cam)
	cam.look_at_from_position(auge, zu + Vector3(0, 0.15, 0))
	cam.rotate_object_local(Vector3.BACK, 0.13)  # schief hält er sie auch
	cam.current = true
	var blatt := _bild(g)
	for i in WACKEL.size():
		var r := TextureRect.new()
		r.texture = welt.get_texture()
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.position = WACKEL[i] - Vector2(10, 6)
		r.size = Vector2(g) + Vector2(20, 12)
		r.modulate.a = 1.0 / (i + 1.0)
		blatt.add_child(r)
	for d in [[Vector2(218, 92), Vector2(74, 140), HAUT], [Vector2(230, 102), Vector2(44, 46), HAUT.lightened(0.35)]]:  # Daumen und Nagel
		var p := Panel.new()
		var s := StyleBoxFlat.new()
		s.bg_color = d[2]
		s.set_corner_radius_all(int(d[1].x * 0.5))
		s.shadow_color = Color(d[2].darkened(0.35), 0.7)
		s.shadow_size = 7
		p.add_theme_stylebox_override("panel", s)
		p.position = d[0]
		p.size = d[1]
		p.rotation = -0.5
		blatt.add_child(p)
	var figur: Node3D = main.local_player.model
	var sicht := figur.visible
	figur.visible = true
	main.funktionen.fotos.blitz.rpc(auge)
	for i in 4:
		await RenderingServer.frame_post_draw
	if is_instance_valid(figur):
		figur.visible = sicht or main.film.an
	var img := blatt.get_texture().get_image()
	if img and not img.is_empty() and main.in_game:
		main.funktionen.fotos.req_foto.rpc_id(1, img.save_jpg_to_buffer(0.8), "opa")
		main.notify_local("Opa hat ein Foto von dir gemacht. Sein Daumen ist auch drauf. Es klebt jetzt im Album.")
	queue_free()


func _bild(g: Vector2i) -> SubViewport:
	var v := SubViewport.new()
	v.size = g
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(v)
	return v
