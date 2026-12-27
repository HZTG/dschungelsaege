extends RefCounted
## Runde 211: Am Handy enden die Bäume bei 75 m. Über eine große Lichtung sah man dahinter leeren Boden bis zum Horizont. Hier stehen in den
## Blöcken dahinter nur die dicksten Bäume, am selben Platz und mit den einfachen Formen. Kommt man näher, übernimmt der ganze Block.

const JE_BLOCK := 8      # die dicksten; ihre Kronen schließen den Waldrand
const WEITE := 55.0      # so weit hinter main.vis_r

var main: Node
var tempo: RefCounted
var bloecke := {}        # Vector2i -> [Instanzen]


## alle 0,15 s ein Block, der nächste zuerst (alle: sofort, für Kontrollbilder)
func tick(cp: Vector3, alle := false) -> void:
	for key in bloecke.keys():
		if _ab(key, cp) > main.vis_r + WEITE + main.CHUNK * 2.0:
			weg(key)
	var c := Vector2i(floori(cp.x / main.CHUNK), floori(cp.z / main.CHUNK))
	var rad := int(ceil((main.vis_r + WEITE) / main.CHUNK))
	var naechster := Vector2i.ZERO
	var nah := INF
	for dx in range(-rad, rad + 1):
		for dz in range(-rad, rad + 1):
			var k := c + Vector2i(dx, dz)
			var ab := _ab(k, cp)
			if ab > main.vis_r + WEITE or ab < main.vis_r - main.CHUNK or bloecke.has(k) or not main.chunk_trees.has(k):
				continue
			if alle:
				_bauen(k)
			elif ab < nah:
				nah = ab
				naechster = k
	if nah < INF:
		_bauen(naechster)


func _ab(key: Vector2i, cp: Vector3) -> float:
	return Vector2((key.x + 0.5) * main.CHUNK - cp.x, (key.y + 0.5) * main.CHUNK - cp.z).length()


## Ein Baum fiel oder wuchs nach: beim nächsten Mal neu bauen
func weg(key: Vector2i) -> void:
	for mmi in bloecke.get(key, []):
		mmi.queue_free()
	bloecke.erase(key)


func sicht() -> void:
	for key in bloecke:
		for mmi in bloecke[key]:
			_weite(mmi)


func _weite(mmi: MultiMeshInstance3D) -> void:
	mmi.visibility_range_begin = main.vis_r - 2.0
	mmi.visibility_range_end = main.vis_r + WEITE
	mmi.visible = int(main.cfg.spar) < 3  # auf der letzten Spar-Stufe zählt jeder Zeichen-Aufruf


func auswahl(key: Vector2i) -> Array:
	var ids := Array(main.chunk_trees[key]).filter(func(i): return main.t_state[i] == 0)
	ids.sort_custom(func(a, b): return main.t_size[a] > main.t_size[b])
	return ids.slice(0, JE_BLOCK)


func _bauen(key: Vector2i) -> void:
	var formen := {}  # Form -> [Teile aus main.tree_teile]
	for i in auswahl(key):
		for teil in main.tree_teile(i):
			formen.get_or_add(teil[0], []).append(teil)
	bloecke[key] = []
	for form in formen:
		var mmi: MultiMeshInstance3D = main._baum_mmi(form, formen[form].size())
		mmi.multimesh.mesh = main.baum_mesh[form + "Weit"]
		mmi.material_override = tempo._stoffe()[int(form.begins_with("Stamm"))]
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for j in formen[form].size():
			mmi.multimesh.set_instance_transform(j, formen[form][j][1])
			mmi.multimesh.set_instance_color(j, formen[form][j][2])
			mmi.multimesh.set_instance_custom_data(j, formen[form][j][3])
		_weite(mmi)
		main.add_child(mmi)
		bloecke[key].append(mmi)


func selbsttest() -> Array:
	var f := []
	var key: Vector2i = main._chunk_of(main.chunk_trees.values()[0][0])
	for k in main.chunk_trees:
		if main.chunk_trees[k].size() > JE_BLOCK * 2:
			key = k
			break
	var cp := Vector3((key.x + 0.5) * main.CHUNK + main.vis_r + 20.0, 0, (key.y + 0.5) * main.CHUNK)
	tick(cp, true)
	var ids := auswahl(key)
	if not bloecke.has(key) or ids.size() != JE_BLOCK:
		f.append("waldsaum: Block fehlt")
	else:
		var alt: int = main.t_state[ids[0]]
		main.t_state[ids[0]] = 1
		main._set_tree_visual(ids[0])
		if bloecke.has(key) or auswahl(key).has(ids[0]):
			f.append("waldsaum: gefällter Baum steht noch")
		main.t_state[ids[0]] = alt
		main._set_tree_visual(ids[0])
	tick(cp + Vector3(9999, 0, 0), true)
	if not bloecke.is_empty():
		f.append("waldsaum: räumt nicht auf")
	return f
