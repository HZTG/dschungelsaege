extends RefCounted
## Runde 217 (Handy): die Ecken eines Modells noch einmal lesen heißt, sie aus dem Grafikchip zurückzuholen, und der hält dafür das Bild an.
## Darum liest hier jeder über lies(). Was hinter dem Ladebild einmal da war, bleibt gemerkt, netze.gd legt es in eine Datei.
## Was im Spiel trotzdem fehlte, steht auf dem Wunschzettel: beim nächsten Laden ist es dabei, auch nach einem Update.

const NUR_VIER := Mesh.ARRAY_FORMAT_TANGENT | Mesh.ARRAY_FORMAT_TEX_UV | Mesh.ARRAY_FORMAT_TEX_UV2 | Mesh.ARRAY_FORMAT_CUSTOM0 | Mesh.ARRAY_FORMAT_BONES
const WUNSCH := "user://flaechen_wunsch.json"
const WUNSCH_MAX := 1500

static var da := {}          # Name -> Listen wie bei surface_get_arrays, sicher sind nur Ecken, Normalen, Farben, Dreiecke
static var neue := 0         # so viele stehen noch nicht in der Datei
static var an := false       # nur Handy (netze.laden)
static var spiel := false    # das Ladebild ist weg
static var wunsch := {}      # Modell-Name -> true
static var wunsch_neu := false
static var gpu_n := 0
static var im_spiel := {}    # nur Messung: was mitten im Spiel aus dem Grafikchip kam


## Umgefärbte Kopien und zerlegte Figuren haben keinen eigenen Pfad, nur eine Quelle. "#" gilt nur bis zum Spielende
static func name(mesh: Mesh, s: int) -> String:
	var von: String = mesh.resource_path if mesh.resource_path.begins_with("res://") else str(mesh.get_meta("quelle", ""))
	return "%s|%d" % [von if von != "" else "#%d" % mesh.get_instance_id(), s]


static func passt(alt: Array, mesh: Mesh, s: int) -> bool:
	return mesh is ArrayMesh and alt.size() == Mesh.ARRAY_MAX and alt[Mesh.ARRAY_VERTEX].size() == mesh.surface_get_array_len(s) \
		and (alt[Mesh.ARRAY_INDEX].size() if alt[Mesh.ARRAY_INDEX] != null else 0) == mesh.surface_get_array_index_len(s)


static func liegt(mesh: Mesh) -> bool:
	return mesh is PrimitiveMesh and not mesh.flip_faces or range(mesh.get_surface_count()).all(func(s): return passt(da.get(name(mesh, s), []), mesh, s))


static func wuenschen(mesh: Mesh) -> void:
	if mesh.resource_path.begins_with("res://") and not wunsch.has(mesh.resource_path) and wunsch.size() < WUNSCH_MAX:
		wunsch[mesh.resource_path] = true
		wunsch_neu = true


## nur_vier: der Aufrufer braucht nur Ecken, Normalen, Farben und Dreiecke. Sonst zählt Gemerktes nur, wenn das Modell gar nicht mehr hat
static func lies(mesh: Mesh, s: int, nur_vier := false) -> Array:
	if mesh is PrimitiveMesh and not mesh.flip_faces:  # Kisten und Zylinder rechnet Godot selbst aus, dafür muss der Grafikchip nicht anhalten
		return mesh.get_mesh_arrays()
	if not an or not mesh is ArrayMesh or OS.get_thread_caller_id() != OS.get_main_thread_id():
		return mesh.surface_get_arrays(s)
	var n := name(mesh, s)
	var alt: Array = da.get(n, [])
	var vier: bool = nur_vier or mesh.surface_get_format(s) & NUR_VIER == 0 or _ohne_bild(mesh, s)
	if vier and passt(alt, mesh, s):
		return alt
	var arr := mesh.surface_get_arrays(s)
	gpu_n += 1
	if spiel:
		im_spiel[n] = int(im_spiel.get(n, 0)) + 1
		wuenschen(mesh)
	if arr.size() == Mesh.ARRAY_MAX and not passt(alt, mesh, s):
		da[n] = arr
		neue += int(not n.begins_with("#"))
	return arr


## Unsere Modelle haben Bild-Koordinaten, die keiner braucht: die Muster liegen über den Ort (triplanar) auf
static func _ohne_bild(mesh: Mesh, s: int) -> bool:
	var m := mesh.surface_get_material(s)
	if m is ShaderMaterial and m.shader and m.shader.resource_path == "res://shaders/gesicht.gdshader":  # Augen und Mund: der Shader nimmt nur die Ecken
		return true
	return m is BaseMaterial3D and mesh.surface_get_format(s) & (Mesh.ARRAY_FORMAT_BONES | Mesh.ARRAY_FORMAT_CUSTOM0) == 0 \
		and (m.uv1_triplanar or range(BaseMaterial3D.TEXTURE_MAX).all(func(i): return m.get_texture(i) == null))


static func wunsch_lesen() -> void:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(WUNSCH)) if FileAccess.file_exists(WUNSCH) else null
	for n in d if d is Array else []:
		if n is String and n.begins_with("res://models/") and n.contains(".glb::"):
			wunsch[n] = true


static func wunsch_schreiben() -> void:
	if not wunsch_neu:
		return
	wunsch_neu = false
	var f := FileAccess.open(WUNSCH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(wunsch.keys()))
