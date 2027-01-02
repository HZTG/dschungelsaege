extends RefCounted
## Update 214: gibt Augen und Mund einer Figur ihren eigenen Stoff (shaders/gesicht.gdshader). main.glb_mesh ruft das einmal je Netz.
## Erkannt wird ein Gesicht am Augenweiß: ein Augenpaar, alles darin auf einer Höhe. Buden mit gemaltem Gesicht bleiben, wie sie sind.

const Mix := preload("res://mixfarben.gd")
const AUGEN := Mix.AUGEN
const MUND := Mix.MUND
const HOCH := Vector2(0.06, 0.24)   # so hoch darf ein Augenpaar sein

static func anziehen(me: Mesh) -> void:
	var weiss := AABB()
	for si in me.get_surface_count():
		var m := me.surface_get_material(si)
		if m and m.resource_name == "EyeWhite":
			weiss = _kasten(me, si)
	if weiss.size.y < HOCH.x or weiss.size.y > HOCH.y or weiss.size.x > 0.8:
		return
	var ph := float(absi(hash(me.resource_name + str(weiss.position))) % 430) * 0.01
	for si in me.get_surface_count():
		var alt := me.surface_get_material(si) as BaseMaterial3D
		if alt == null or not (alt.resource_name in AUGEN or alt.resource_name in MUND):
			continue
		var mund: bool = alt.resource_name in MUND
		var kasten := _kasten(me, si)
		if mund and kasten.size.y > 0.1:
			continue
		var m := ShaderMaterial.new()
		m.resource_name = alt.resource_name
		m.shader = preload("res://shaders/gesicht.gdshader")
		m.set_shader_parameter("farbe", alt.albedo_color)
		m.set_shader_parameter("mitte", (kasten if mund else weiss).get_center().y)
		m.set_shader_parameter("halb", weiss.size.y * 0.5)
		m.set_shader_parameter("phase", ph)
		m.set_shader_parameter("mund", mund)
		me.surface_set_material(si, m)


static func _kasten(me: Mesh, si: int) -> AABB:
	var fertig: Dictionary = me.get_meta("kasten", {})  # modell_import.gd
	return fertig[si] if fertig.has(si) else Mix.kasten_um(preload("res://flaechen.gd").lies(me, si, true)[Mesh.ARRAY_VERTEX])


## Wer gerade eine Sprechblase hat, bewegt den Mund (sprechblasen.gd). offen 0..1
static func reden(wer: Node, offen: float) -> void:
	if wer.get("bew"):  # ein Spieler
		wer.bew.mund = maxf(wer.bew.mund, offen)
		return
	var teile = wer.get_meta("maul") if wer.has_meta("maul") else null  # get_meta mit null als Ersatz schreibt jedes Mal einen Fehler ins Protokoll
	if teile == null:
		teile = _maeuler(wer)
		wer.set_meta("maul", teile)
	for n in teile:
		if n is ShaderMaterial:
			n.set_shader_parameter("redet", offen)
		elif is_instance_valid(n):  # eine Figur aus figurbau.gd: ihr Kopf
			var h = n.get_instance_shader_parameter("haltung")
			n.set_instance_shader_parameter("haltung", Vector4(h.x if h is Vector4 else 0.0, offen, 0, 0))


static func _maeuler(wer: Node) -> Array:
	var aus := []
	for n: MeshInstance3D in wer.find_children("*", "MeshInstance3D", true, false):
		if n.mesh == null:
			continue
		for si in n.mesh.get_surface_count():
			var m := n.mesh.surface_get_material(si) as ShaderMaterial
			if m == null:
				continue
			if m.resource_name in MUND:
				aus.append(m)
			elif n.name == &"Head" and m == preload("res://figurbau.gd").stoff():
				aus.append(n)
	return aus
