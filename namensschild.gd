extends Node3D
## w_8: Holzschild über einem Mitspieler. Jeder hat seine eigene Farbe, das Schild schaut immer zur Kamera
## und wird weiter weg etwas größer, damit man Freunde auch vor hellem Himmel findet.

const FARBEN := [Color(0.86, 0.2, 0.14), Color(0.13, 0.42, 0.86), Color(0.16, 0.6, 0.22), Color(0.93, 0.55, 0.05),
	Color(0.56, 0.24, 0.78), Color(0.05, 0.6, 0.62), Color(0.86, 0.28, 0.56), Color(0.45, 0.33, 0.24)]
const RAHMEN := Color(0.3, 0.17, 0.08)
const EBENE := 1 << 19      # das Gruppenfoto blendet sie aus

var main: Node
var peer_id := 0
var text := Label3D.new()
var brett := _teil(0.06, 0.0)
var rahmen := _teil(0.05, -0.02)
var alt := ""


## Jeder im Spiel sieht für denselben Spieler dieselbe Farbe: der Reihe nach, wie sie dazukamen
static func farbe(peers: Array, peer: int) -> Color:
	var reihe := peers.duplicate()
	reihe.sort()
	return FARBEN[posmod(reihe.find(peer) if peer in reihe else peer, FARBEN.size())]


func _teil(dick: float, z: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = BoxMesh.new()
	mi.mesh.size = Vector3(1, 1, dick)
	mi.position.z = z
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.layers = EBENE
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED  # auch nachts lesbar
	m.albedo_texture = preload("res://textures/mix_planken.png")
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.uv1_scale = Vector3(3, 2, 1)
	mi.material_override = m
	add_child(mi)
	return mi


func _ready() -> void:
	text.position.z = 0.045
	text.font_size = 44
	text.outline_size = 14
	text.outline_modulate = Color(0.08, 0.04, 0.02)
	text.line_spacing = -6.0
	text.layers = EBENE
	text.set_meta("schrift_frei", true)
	add_child(text)
	rahmen.material_override.albedo_color = RAHMEN


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if not is_visible_in_tree() or cam == null:
		return
	var gr := clampf(cam.global_position.distance_to(global_position) / 14.0, 1.0, 3.0)
	global_basis = cam.global_basis.orthonormalized().scaled(Vector3.ONE * gr)
	var spaet = main.draussen.spaet if main.draussen else null
	var frei: bool = spaet == null or not spaet.dinge.has(25) or not spaet.dinge[25].vor_tafel(cam.global_position, global_position, brett.scale * gr * 0.5)
	for n in [text, brett, rahmen]:
		n.visible = frei
	if text.text == alt:
		return
	alt = text.text
	if main.font_bold:
		text.font = main.font_bold
	var g: Vector2 = (text.font if text.font else ThemeDB.fallback_font).get_multiline_string_size(alt, HORIZONTAL_ALIGNMENT_CENTER, -1, text.font_size) * text.pixel_size
	brett.scale = Vector3(g.x + 0.22, g.y + 0.06, 1.0)
	rahmen.scale = brett.scale + Vector3(0.1, 0.1, 0.0)
	var f := farbe(main.players_node.get_children().map(func(p): return p.peer_id), peer_id)
	brett.material_override.albedo_color = f.lightened(0.12)
