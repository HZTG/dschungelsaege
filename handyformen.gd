extends RefCounted
## Runde 202: Am Handy hielt jeder neue Stoff das Bild an, bis der Grafikchip seine "Form" (Pipeline) übersetzt hatte, bis zu 1,8 Sekunden.
## - Godot 4.4 übersetzt nebenbei vor, was in die Welt kommt, aber nur für die Einstellungen aus project.godot und nur, solange jede Ansicht
##   gleich gezeichnet wird. Darum gleichen vorgabe() und ansicht() beides an.
## - waermen() zeichnet hinter dem Ladebild, was sonst erst mitten im Spiel zum ersten Mal kommt.

## Für user://grafik.cfg (komfort.zeichnen): gilt so auch, wenn nur das Update neu ist und nicht die Handy-Datei. Dasselbe steht für neue Handy-Dateien in project.godot.
## Kantenglättung: das Handy zeichnet ohne, vorübersetzt wurde aber für zweifache. Speicher: ein weggewischtes Spiel sichert nicht mehr, darum schon ab 0,5 MB Neuem.
const VORGABE := "[rendering]\nanti_aliasing/quality/msaa_3d=0\nrendering_device/pipeline_cache/save_chunk_size_mb=0.5\n"


## Kleine Ansichten (Vorschau, Fotos): eigene Kantenglättung oder Auflösung 1 brauchen eigene Formen, bei der ersten übersetzt Godot sogar die ganze Welt noch einmal.
static func ansicht(v) -> void:
	if not is_instance_valid(v) or v.disable_3d:
		return
	v.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	v.scaling_3d_scale = 1.001 if v.msaa_3d == Viewport.MSAA_DISABLED else 1.4  # 1.001: gleich viele Bildpunkte. 1.4: feiner gezeichnet statt geglättet
	v.msaa_3d = Viewport.MSAA_DISABLED


## Hinter dem Ladebild (menues.ladebild): einmal ringsum schauen und zeigen, was sonst erst später kommt. Was dabei neu ist, übersetzt Godot jetzt.
## Die Stoffe stehen nirgends in einer Liste: gezeichnet wird, was in der Welt steht, also auch jeder neue Stoff.
static func waermen(main: Node) -> void:
	var alt: Camera3D = main.get_viewport().get_camera_3d()
	if alt == null:
		return
	var k := Camera3D.new()
	k.fov = 65.0
	k.far = alt.far
	k.cull_mask = alt.cull_mask
	main.add_child(k)
	k.make_current()
	for ort: Vector3 in [alt.global_position, main.CENTER + Vector3(0, 2.5, 0)]:
		for i in 4:
			k.global_transform = Transform3D(Basis(Vector3.UP, alt.global_rotation.y + i * PI / 2.0), ort)
			if i == 0:
				_effekte(main, ort - k.global_basis.z * 4.0)
			await main.get_tree().process_frame
			await main.get_tree().process_frame
	if is_instance_valid(alt):
		alt.make_current()
	k.queue_free()


static func _effekte(main: Node, p: Vector3) -> void:
	main.chips(p, Color(0.6, 0.4, 0.2), 4)
	main.hg.treffer(p, true, 1.0, Color(0.6, 0.4, 0.2), 2)
	main.hg.aufprall(p, Vector3(1, 0, 0), 4.0, 0.3, 1, Color(0.3, 0.6, 0.2))
