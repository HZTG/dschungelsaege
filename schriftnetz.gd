extends Node
## Runde 215 (Handy): Feste Schrift in der Welt (Schilder, Tafeln, Zettel) war im Camp ein Drittel aller Zeichen-Aufrufe: jedes Label3D
## braucht zwei (Rand und Schrift), und jede Schriftgröße ihr eigenes Buchstaben-Bild. Hier kommen die Buchstaben aller stehenden Schilder
## in ein gemeinsames Bild und die Schilder je Feld in ein Netz: ein Aufruf statt fünfzig. Wie bei netze.gd bleiben die Knoten, wie sie sind,
## nur der RenderingServer zeichnet das Netz. Je Schild steht in einer Daten-Textur, ob und bis wohin man es sieht.
## Ändert sich ein Schild (Text, Farbe, Ort), zeichnet es sofort wieder selbst.
## shortcut: das bleibt dann bis zum nächsten Laden so. Lohnt erst, wenn im langen Spiel viele Schilder ihren Text wechseln

const FELD := 60.0
const BREIT := 2048        # Buchstaben-Bild
const HOCH := 4096
const LUFT := 4            # Bildpunkte zwischen zwei Buchstaben, sonst laufen sie in der Ferne ineinander
const PRO_BILD := 10

const CODE := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_opaque, %s;
uniform sampler2D schrift : filter_linear_mipmap, repeat_disable;
uniform highp sampler2D daten : filter_nearest, repeat_disable; // je Schild: 0 Mitte und Sichtweite (0 immer, unter 0 aus), 1 Ort, zur Kamera gedreht (1 ganz, 2 nur seitlich)
void vertex() {
	int z = int(CUSTOM0.x + 0.5);
	vec4 mitte = texelFetch(daten, ivec2(0, z), 0);
	vec4 ort = texelFetch(daten, ivec2(1, z), 0);
	if (ort.w > 0.5) {
		vec3 re = ort.w < 1.5 ? INV_VIEW_MATRIX[0].xyz : normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz));
		vec3 ho = ort.w < 1.5 ? INV_VIEW_MATRIX[1].xyz : vec3(0.0, 1.0, 0.0);
		VERTEX = ort.xyz + re * VERTEX.x + ho * VERTEX.y + cross(re, ho) * VERTEX.z;
	}
	if (mitte.w < 0.0 || (mitte.w > 0.0 && distance(mitte.xyz, CAMERA_POSITION_WORLD) > mitte.w)) {
		VERTEX = vec3(0.0);
	}
	COLOR.rgb = mix(pow((COLOR.rgb + vec3(0.055)) * (1.0 / 1.055), vec3(2.4)), COLOR.rgb * (1.0 / 12.92), lessThan(COLOR.rgb, vec3(0.04045)));
}
void fragment() {
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a * texture(schrift, UV).a;
}
"""

class Feld:
	var inst: RID
	var mesh: ArrayMesh
	var bild: Image
	var tex: ImageTexture

class Schild:
	var l: Label3D
	var feld: Feld
	var zeile := 0
	var lage: Transform3D
	var stand: Array
	var weit := 0.0
	var mitte: Vector3
	var fertig := false      # hat sich geändert, zeichnet wieder selbst

var main: Node
var felder: Array[Feld] = []
var schilder: Array[Schild] = []
var kandidaten := {}         # Label3D -> Lage vor einer Sekunde
var bild_groesse := Vector2i.ZERO
var geaendert := {}          # Feld -> true
var nr := 0


func _exit_tree() -> void:
	for f in felder:
		RenderingServer.free_rid(f.inst)
	felder.clear()


func _process(_d: float) -> void:
	for i in mini(PRO_BILD, schilder.size()):
		nr = (nr + 1) % schilder.size()
		var s := schilder[nr]
		if not is_instance_valid(s.l):
			_zeigen(s, false)
			s.fertig = true
		elif not s.fertig and (s.l.global_transform != s.lage or _stand(s.l) != s.stand):
			_loslassen(s)
		if s.fertig:
			schilder[nr] = schilder[-1]
			schilder.pop_back()
			if schilder.is_empty():
				break
	for f in geaendert:
		f.tex.update(f.bild)
	geaendert.clear()


static func _stand(l: Label3D) -> Array:
	return [l.text, l.modulate, l.outline_modulate, l.font_size, l.outline_size, l.pixel_size, l.billboard, l.visibility_range_end, l.layers, l.material_override, l.transparency, l.width]


static func geht(l: Label3D) -> bool:
	return l.text != "" and not l.fixed_size and not l.shaded and l.alpha_cut == Label3D.ALPHA_CUT_DISABLED and l.layers == 1 and l.get_script() == null \
		and l.transparency == 0.0 and l.material_override == null and l.material_overlay == null and l.render_priority == 0 and l.visibility_range_begin == 0.0 \
		and l.visibility_range_fade_mode == GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED and l.texture_filter == BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


## Vor der Ruhe-Sekunde (netze.laden)
func merken() -> void:
	for l: Label3D in main.find_children("*", "Label3D", true, false):
		main.schrift._welt(l)
	for f in [main.font_med, main.font_bold]:  # Runde 216: wirft alle Buchstaben-Bilder weg, die beim Bauen der Welt entstanden und niemand mehr braucht. Was noch da ist, malt sich neu
		if f is FontFile:
			var fein: float = f.oversampling
			f.oversampling = fein + 1.0
			f.oversampling = fein
	var offen := -1
	while main.schrift.neu_da.size() != offen:  # erst alle Schilder im Camp auf ihr Brett einpassen, sonst ändern sie sich beim ersten Näherkommen
		offen = main.schrift.neu_da.size()
		main.schrift.pruefen(main.CENTER, false, true)
		await get_tree().process_frame
	for i in 3:
		main.schrift.pruefen(main.CENTER, false, true)
		await get_tree().process_frame
	for l: Label3D in main.find_children("*", "Label3D", true, false):
		if geht(l) and not l.is_in_group("wname") and not main.players_node.is_ancestor_of(l):
			kandidaten[l] = l.global_transform


## Danach: was stehen blieb, kommt ins Netz
func bauen() -> void:
	var wohin := {}          # Buchstaben-Bild -> [Schrift, Größe, Nummer]
	var teile := []          # [Schild, Ecken, Bild-Orte, Farben, Buchstaben-Bilder je Fläche]
	var stuecke := {}        # [Bild, Ausschnitt] -> Platz im gemeinsamen Bild
	var ende := Time.get_ticks_usec() + 60000
	for l in kandidaten:
		if not is_instance_valid(l) or not l.is_inside_tree() or not geht(l) or l.global_transform != kandidaten[l]:
			continue
		var fl := _flaechen(l, wohin, stuecke)
		if not fl.is_empty():
			teile.append([l, fl])
		if Time.get_ticks_usec() > ende:
			await get_tree().process_frame
			ende = Time.get_ticks_usec() + 60000
	kandidaten.clear()
	if teile.is_empty():
		return
	var bild := await _packen(stuecke, wohin)
	if bild == null:
		push_warning("Schriftnetz: Buchstaben-Bild zu hoch (%s)" % bild_groesse)  # Runde 216: das blieb am feinen Handy unbemerkt, dort lief es nie
		return
	if "--handymess" in OS.get_cmdline_user_args():
		print("Schriftnetz: %d Schilder von %d, Buchstaben-Bild %s" % [teile.size(), main.find_children("*", "Label3D", true, false).size(), bild_groesse])
	var gruppen := {}
	for t in teile:
		var l = t[0]
		if is_instance_valid(l) and l.is_inside_tree():
			gruppen.get_or_add([floori(l.global_position.x / FELD), floori(l.global_position.z / FELD), l.double_sided, l.no_depth_test], []).append(t)
	for g in gruppen:
		_feld(gruppen[g], stuecke, bild, ("cull_disabled" if g[2] else "cull_back") + (", depth_test_disabled" if g[3] else ""))
		await get_tree().process_frame


## [[Ecken, Bild-Orte in Bildpunkten, Farben, Buchstaben-Bild], ...], der Rand (weiter hinten) zuerst. Leer: passt nicht
func _flaechen(l: Label3D, wohin: Dictionary, stuecke: Dictionary) -> Array:
	var out := []
	var form := l.get_base()
	for s in RenderingServer.mesh_get_surface_count(form):
		var arr := RenderingServer.mesh_surface_get_arrays(form, s)
		var tex = RenderingServer.material_get_param(RenderingServer.mesh_surface_get_material(form, s), "texture_albedo")
		if not tex is RID or not _bild_da(tex, l, wohin):
			return []
		var gross: Vector2 = wohin[tex][3]
		var uv: PackedVector2Array = Transform2D().scaled(gross) * (arr[Mesh.ARRAY_TEX_UV] as PackedVector2Array)
		for i in range(0, uv.size(), 4):
			var r := Rect2i(Rect2(uv[i], Vector2.ZERO).expand(uv[i + 1]).expand(uv[i + 2]).expand(uv[i + 3]).grow(0.01).abs())
			stuecke[[tex, _ausschnitt(uv, i)]] = Vector2i.ZERO
			if r.size.x > BREIT / 2:
				return []
		out.append([arr[Mesh.ARRAY_VERTEX], uv, arr[Mesh.ARRAY_COLOR], tex, arr[Mesh.ARRAY_INDEX]])
	out.sort_custom(func(a, b): return a[0][0].z < b[0][0].z)
	return out


static func _ausschnitt(uv: PackedVector2Array, i: int) -> Rect2i:
	var a := uv[i].min(uv[i + 1]).min(uv[i + 2]).min(uv[i + 3])
	var b := uv[i].max(uv[i + 1]).max(uv[i + 2]).max(uv[i + 3])
	var p := Vector2i((a + Vector2(0.01, 0.01)).floor()) - Vector2i(1, 1)
	return Rect2i(p, Vector2i((b - Vector2(0.01, 0.01)).ceil()) + Vector2i(1, 1) - p)


## Zu welcher Schrift gehört dieses Buchstaben-Bild? Der TextServer hat es noch im Speicher, sonst müsste es aus dem Grafikchip zurück
func _bild_da(tex: RID, l: Label3D, wohin: Dictionary) -> bool:
	if wohin.has(tex):
		return wohin[tex] != null
	var ts := TextServerManager.get_primary_interface()
	var f: Font = l.font if l.font else ThemeDB.fallback_font
	for r in f.get_rids():
		for g in ts.font_get_size_cache_list(r):
			for b in ts.font_get_glyph_list(r, g):
				var t := ts.font_get_glyph_texture_rid(r, g, b)
				var k := ts.font_get_glyph_texture_idx(r, g, b)
				if t.is_valid() and k >= 0 and not wohin.has(t):
					var im := ts.font_get_texture_image(r, g, k)
					wohin[t] = [r, g, k, Vector2(im.get_size()), im] if im and im.get_format() == Image.FORMAT_LA8 else null
	if not wohin.has(tex):
		wohin[tex] = null
	return wohin[tex] != null


## Alle Buchstaben in ein Bild, in Reihen nach Höhe
func _packen(stuecke: Dictionary, wohin: Dictionary) -> Texture2D:
	var ks := stuecke.keys()
	ks.sort_custom(func(a, b): return a[1].size.y > b[1].size.y)
	var p := Vector2i(LUFT, LUFT)
	var reihe := 0
	for k in ks:
		if p.x + k[1].size.x + LUFT > BREIT:
			p = Vector2i(LUFT, p.y + reihe + LUFT)
			reihe = 0
		stuecke[k] = p
		p.x += k[1].size.x + LUFT
		reihe = maxi(reihe, k[1].size.y)
	bild_groesse = Vector2i(BREIT, (p.y + reihe + LUFT + 255) / 256 * 256)
	if bild_groesse.y > HOCH:
		return null
	var bild := Image.create(bild_groesse.x, bild_groesse.y, false, Image.FORMAT_LA8)
	bild.fill(Color(1, 1, 1, 0))
	for k in ks:
		bild.blit_rect(wohin[k[0]][4], k[1], stuecke[k])
	await get_tree().process_frame
	bild.generate_mipmaps()
	return ImageTexture.create_from_image(bild)


func _feld(teile: Array, stuecke: Dictionary, bild: Texture2D, art: String) -> void:
	var f := Feld.new()
	f.bild = Image.create(2, teile.size(), false, Image.FORMAT_RGBAF)
	var ecken := PackedVector3Array()
	var orte := PackedVector2Array()
	var farben := PackedColorArray()
	var zeilen := PackedFloat32Array()
	var idx := PackedInt32Array()
	var kasten := AABB()
	var neue: Array[Schild] = []
	for t in teile:
		var s := Schild.new()
		s.l = t[0]
		s.feld = f
		s.zeile = neue.size()
		s.lage = s.l.global_transform
		s.stand = _stand(s.l)
		s.weit = s.l.visibility_range_end
		var k: AABB = s.lage * s.l.get_aabb()
		s.mitte = k.get_center()
		if s.l.billboard != BaseMaterial3D.BILLBOARD_DISABLED:
			k = k.grow(k.size.length())
		kasten = k if neue.is_empty() else kasten.merge(k)
		var xf := s.lage if s.l.billboard == BaseMaterial3D.BILLBOARD_DISABLED else Transform3D(Basis.from_scale(s.lage.basis.get_scale()))
		for fl in t[1]:
			var ab := ecken.size()
			ecken.append_array(xf * (fl[0] as PackedVector3Array))
			farben.append_array(fl[2])
			var uv: PackedVector2Array = fl[1]
			for i in range(0, uv.size(), 4):
				var r := _ausschnitt(uv, i)
				var um := Vector2((stuecke[[fl[3], r]] as Vector2i) - r.position)
				for j in 4:
					orte.append((uv[i + j] + um) / Vector2(bild_groesse))
			for i in fl[4]:
				idx.append(i + ab)
		var n := ecken.size() - zeilen.size()
		var z := PackedFloat32Array()
		z.resize(n)
		z.fill(s.zeile)
		zeilen.append_array(z)
		f.bild.set_pixel(1, s.zeile, Color(s.lage.origin.x, s.lage.origin.y, s.lage.origin.z, s.l.billboard))
		neue.append(s)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = ecken
	arr[Mesh.ARRAY_TEX_UV] = orte
	arr[Mesh.ARRAY_COLOR] = farben
	arr[Mesh.ARRAY_CUSTOM0] = zeilen
	arr[Mesh.ARRAY_INDEX] = idx
	f.mesh = ArrayMesh.new()
	f.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_R_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	f.mesh.custom_aabb = kasten
	f.tex = ImageTexture.create_from_image(f.bild)
	var m := ShaderMaterial.new()
	m.shader = _shader(art)
	m.set_shader_parameter("schrift", bild)
	m.set_shader_parameter("daten", f.tex)
	f.mesh.surface_set_material(0, m)
	f.inst = RenderingServer.instance_create2(f.mesh.get_rid(), main.get_world_3d().scenario)
	var sicht := 0.0
	for s in neue:
		sicht = INF if s.weit <= 0.0 else maxf(sicht, s.weit + s.mitte.distance_to(kasten.get_center()))
	if sicht < INF:  # das ganze Feld ist zu weit weg
		RenderingServer.instance_geometry_set_visibility_range(f.inst, 0.0, sicht, 0.0, 0.0, RenderingServer.VISIBILITY_RANGE_FADE_DISABLED)
	RenderingServer.instance_geometry_set_cast_shadows_setting(f.inst, RenderingServer.SHADOW_CASTING_SETTING_OFF)
	felder.append(f)
	for s in neue:
		schilder.append(s)
		s.l.visibility_changed.connect(_sichtbar.bind(s))
		s.l.tree_exiting.connect(_zeigen.bind(s, false))
		s.l.tree_entered.connect(_sichtbar.bind(s))
		RenderingServer.instance_set_layer_mask(s.l.get_instance(), 0)
		_sichtbar(s)


var shader_zu := {}
func _shader(art: String) -> Shader:
	if not shader_zu.has(art):
		var sh := Shader.new()
		sh.code = CODE % art
		shader_zu[art] = sh
	return shader_zu[art]


func _sichtbar(s: Schild) -> void:
	_zeigen(s, not s.fertig and is_instance_valid(s.l) and s.l.is_visible_in_tree())


func _zeigen(s: Schild, an: bool) -> void:
	s.feld.bild.set_pixel(0, s.zeile, Color(s.mitte.x, s.mitte.y, s.mitte.z, s.weit if an else -1.0))
	geaendert[s.feld] = true


func _loslassen(s: Schild) -> void:
	s.fertig = true
	_zeigen(s, false)
	RenderingServer.instance_set_layer_mask(s.l.get_instance(), s.l.layers)


## Welche Schilder ins Netz dürfen, und der Ausschnitt um einen Buchstaben (auch gespiegelt, mit einem Bildpunkt Rand)
static func selbsttest() -> Array:
	var l := Label3D.new()
	l.text = "Test"
	var ok := geht(l)
	l.fixed_size = true
	ok = ok and not geht(l)
	l.free()
	var r := _ausschnitt(PackedVector2Array([Vector2(9, 9), Vector2(20, 4), Vector2(10, 4), Vector2(10, 8.5), Vector2(20, 8.5)]), 1)
	return [] if ok and r == Rect2i(9, 3, 12, 7) else ["schriftnetz %s %s" % [ok, r]]
