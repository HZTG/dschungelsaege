@tool
extends EditorScenePostImport
## Update 173: rechnet den Grafik-Mix (main.mix_mesh) schon beim Importieren ins Modell. Vorher tat das jedes Spiel bei jedem Start
## für jede Ecke, und Modelle, die erst später dazukamen, ruckelten dabei. Vereinfachte Stufen, Schatten-Netze und Tangenten
## bleiben weg: mix_mesh hat sie immer verworfen, und nichts im Spiel braucht sie.
## project.godot trägt dieses Skript für alle neuen Modelle ein. Die Bäume haben ihre eigene Schattierung und bleiben, wie sie sind.

const Mix := preload("res://mixfarben.gd")


func _post_import(szene: Node) -> Object:
	if get_source_file().contains("baeume"):
		return szene
	for c in szene.find_children("*", "MeshInstance3D", true, false):
		var alt := (c as MeshInstance3D).mesh as ArrayMesh
		if alt == null or alt.get_blend_shape_count() > 0 or alt.has_meta("mix"):
			continue
		var ab := alt.get_aabb()
		var neu := ArrayMesh.new()
		neu.resource_name = alt.resource_name
		for si in alt.get_surface_count():
			var arr := alt.surface_get_arrays(si)
			arr[Mesh.ARRAY_COLOR] = Mix.farben(arr, ab)
			arr[Mesh.ARRAY_TANGENT] = null
			neu.add_surface_from_arrays(alt.surface_get_primitive_type(si), arr, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
			neu.surface_set_name(si, alt.surface_get_name(si))
			var sm := alt.surface_get_material(si)
			if sm is StandardMaterial3D and not sm.emission_enabled and sm.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED:
				sm.vertex_color_use_as_albedo = true
			neu.surface_set_material(si, sm)
		neu.set_meta("mix", true)
		c.mesh = neu
	return szene
