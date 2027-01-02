extends Node
## Update 153 "weniger Zeichen-Aufrufe": Was im Camp fest steht, wird je 24-m-Feld zu wenigen Netzen verschmolzen
## (vorher ein Aufruf pro Material jedes Teils, ~1300 im Bild plus Schatten). Für das Spiel ist das unsichtbar: die echten
## Knoten bleiben, wie sie sind (visible, layers, mesh ...), nur der RenderingServer zeichnet statt ihrer das große Netz.
## Jede Fläche eines Teils hat eine Zeile in einer kleinen Daten-Textur: Lage, Farbe, Kachel, Leuchten, an/aus. Verstecken
## (Baustelle, Film, Ausbau), Umfärben und Loslassen ändert nur diese Zeile, das Netz selbst bleibt.
## Bewegt oder verändert sich ein Teil, zeichnet es wieder selbst, bis es zur Ruhe kommt.
## Update 177: Was selbst zeichnet (Tiere, Leute, Rotoren, Häuser mit Wasser), bekommt sein Modell mit möglichst einer Fläche statt
## einer je Farbe (Flach). Auch das nur im RenderingServer, mi.mesh bleibt.

const FELD := 24.0
const FELD_WEIT := 48.0  # Handy: was man von überall sieht, in größeren Feldern, das spart Zeichen-Aufrufe
const UMKREIS := 140.0     # nur das Camp, im Wald steht zu wenig beieinander
const MIN_FLAECHEN := 6    # weniger lohnt kein eigenes Netz
const SCHRITT_US := 2000   # so lange darf das Verschmelzen pro Bild rechnen
const SCHRITT_RUHIG := 1000  # Update 224: am PC, wenn die Welt fertig ist
const SCHRITT_HANDY := 700
const SCHRITT_EILIG := 45000  # hinter dem Ladebild. Runde 211: 14 ms warteten mehr auf das nächste Bild, als sie rechneten; so bewegt sich der Balken noch 15-mal je Sekunde
const SCHRITT_EILIG_HANDY := 90000  # Runde 203: jedes Bild dazwischen kostet am Handy selbst 20 ms und mehr, für den Balken genügen 8 je Sekunde
const RUHE := 4.0          # so lange muss ein Teil still stehen
const RUHE_EILIG := 1.0
const PRO_BILD := 6        # so viele Teile pro Bild auf Bewegung prüfen, dazu PRO_BILD_NAH von denen, die man gut sieht
const PRO_BILD_NAH := 12
const NAH := 25.0
const ECKEN_MAX := 16000   # größere Flächen teilen: sonst ruckelt das Hochladen
const ECKEN_LADEN := 48000 # Handy hinter dem Ladebild: da ruckelt nichts, und jedes Stück ist später ein Zeichen-Aufruf
const ECKEN_HANDY := 8000   # Handy mitten im Spiel. Runde 212: 3000 ließ das Hochladen kaum ruckeln, machte aber für immer viele kleine Zeichen-Aufrufe
const NAH_IMMER := 8.0      # so nah ist auf dem Handy alles da, egal wo im Netz es steht
const ZAPPEL := 4          # so oft losgelassen: bleibt für immer selbst
const FLACH_AB := 3        # so viele Flächen muss ein Modell haben, damit Zusammenfassen lohnt
const FLACH_MAX := 500     # mehr verschiedene Modelle fasst das Spiel nicht zusammen (Speicher)
const PRO_BILD_FLACH := 10
const SPALTEN := 7         # Bildpunkte je Zeile der Daten-Textur
const SCHNEE_AUF := ["Roof", "Dach", "Shingle", "Schindel", "Thatch", "Reed", "Leaf", "Laub", "Bush"]  # Runde 215: darauf bleibt im Winter Schnee liegen (camp_schnee)
const KACHELN := ["grund", "haut", "haar", "holz_glatt", "rinde", "dach", "stroh", "planken", "stein", "blatt", "fell", "leder", "metall", "stoff", "erde", "papier"]

## Ein Teil (MeshInstance3D) in einem Netz
class Teil:
	var mi: MeshInstance3D
	var netz: Netz
	var zeilen: Array = []      # [Zeile, Material]
	var xf: Transform3D
	var mesh: Mesh
	var mat: Material
	var an := true
	var lose := false
	var nah := false
	var ruhe := 0.0
	var gezappelt := 0

## Ein Teil, das selbst zeichnet, aber mit dem zusammengefassten Modell
class Flach:
	var mi: MeshInstance3D
	var mesh: Mesh
	var stoffe: Array

class Netz:
	var inst: RID
	var mesh: ArrayMesh
	var bild: Image
	var tex: ImageTexture
	var sicht := 0.0
	var rand := 0.0
	var an := 0                 # Teile, die gerade zu sehen sind
	var laden := false          # hinter dem Ladebild gebaut (nur für die Messung)

const SCHRIFT := preload("res://schriftnetz.gd")
const FERN := preload("res://fern.gd")
const FL := preload("res://flaechen.gd")
const HAUS_AB := 2500      # Runde 216 (Handy): ab so vielen Dreiecken ein eigenes Netz. Die grobe Stufe gilt erst, wenn die Kamera vom ganzen Netz weit genug weg ist

var main: Node
var schrift: Node            # die Schilder (schriftnetz.gd)
var netze: Array[Netz] = []
var teile: Array[Teil] = []
var teil_zu := {}            # Knoten-Nummer -> Teil
var stoffe := {}             # Material -> {stand, nutzer: [[Teil, Zeile]], folge (Bilder hintereinander geändert), kraft (Leuchten)}
var stoff_liste: Array = []
var leuchtende: Array = []
var kandidaten := {}         # Knoten-Nummer -> [Knoten, Lage, Mesh, seit wann]
var geaendert: Array[Teil] = []
var neu := {}                # Netze, deren Daten-Textur aufzufrischen ist
var schicht_zu := {}         # Kachel-Textur -> Ebene
var kachel_tex: Texture2DArray
var flach_zu := {}           # [Modell, Materialien] -> Netz mit möglichst einer Fläche, null = lohnt nicht
var flache: Array[Flach] = []
var flach_von := {}          # Knoten-Nummer -> wie oft schon zurückgenommen, solange flach: -1
var flach_nr := 0
var flach_bau := 0           # zählt hoch, wenn ein Modell dazukommt
var vielfach_zu := {}        # MultiMeshInstance3D-Nummer -> Modell, das schon flach ist
var shader_zu := {}          # Material-Art -> Shader
var pruef_nr := 0
var nahe: Array[Teil] = []
var nah_nr := 0
var stoff_nr := 0
var pause := 3.0
var geholt := {}             # [Modell, Fläche] -> Ecken. Aus dem Grafikchip zurückholen hält ihn jedes Mal an, darum jede nur einmal je Runde
var geholt_n := 0
var vorhol_ms := 0        # nur Messung
var holt_doch := "--netze-holen" in OS.get_cmdline_user_args()  # nur Messung: wie vor Runde 217 auch mitten im Spiel holen
var geholt_us := 0
var geholt_mal := 0
var opengl := RenderingServer.get_current_rendering_method() == "gl_compatibility"  # rechnet Licht ohne Umwandlung der Farben (alte Grafikkarten)
var baut := false
var eilig := false         # das Ladebild steht davor
var fertig := DisplayServer.get_name() == "headless"  # einmal ganz durch: erst dann ist die Welt so schnell, wie sie wird
var aus := "--ohne-netze" in OS.get_cmdline_user_args() or DisplayServer.get_name() == "headless"


func _process(delta: float) -> void:
	if fertig and speicher_auftrag >= 0 and WorkerThreadPool.is_task_completed(speicher_auftrag):
		_speicher_da()
	if not teile.is_empty() and (not main.mobile or Engine.get_process_frames() % 2 == 0):  # Handy: jedes zweite Bild genügt, es war das Zweitteuerste im Camp
		_pruefen()
	for i in mini(PRO_BILD_FLACH, flache.size()):
		flach_nr = (flach_nr + 1) % flache.size()
		if not _flach_stimmt(flache[flach_nr]):
			_flach_weg(flach_nr)
			if flache.is_empty():
				break
	if aus or baut or eilig or main == null or not main.in_game or main.perf_laeuft or (fertig and main.funktionen and main.funktionen.bandheld.ruhe.an):  # Runde 210: im Lied nicht, die Suche hielt das Bild 20 ms an. Runde 212: hinter dem Ladebild sucht nur laden(), sonst ließ es den zweiten Durchgang aus
		return
	pause -= delta
	if pause <= 0.0:
		pause = 20.0 if main.mobile else 10.0  # die Suche geht durch alle 16 000 Knoten
		_runde()


func _exit_tree() -> void:
	_speicher_da()
	for n in netze:
		RenderingServer.free_rid(n.inst)
	netze.clear()
	FL.wunsch_schreiben()
	for n: String in FL.da.keys():  # ohne Namen gilt nur in dieser Welt
		if n.begins_with("#"):
			FL.da.erase(n)
	FL.spiel = false


## Hinter dem Ladebild alles auf einmal (menues.ladebild). Was sich danach doch bewegt, zeichnet wieder selbst
## nebenbei: was in der Sekunde läuft, in der alles still stehen muss
func laden(nebenbei := Callable()) -> void:
	if aus or fertig:
		return
	eilig = true
	FL.an = true  # Update 224: auch am PC. Jede Fläche, die erst mitten im Spiel aus der Grafikkarte kam, hielt sie an
	while baut:
		await get_tree().process_frame
	_speicher_da()
	var schilder: bool = main.mobile and not "--ohne-schriftnetz" in OS.get_cmdline_user_args()
	if schilder:
		schrift = SCHRIFT.new()
		schrift.main = main
		add_child(schrift)
		await schrift.merken()
	await _runde()
	var ruhe := get_tree().create_timer(RUHE_EILIG)
	if nebenbei.is_valid():
		await nebenbei.call()
	if ruhe.time_left > 0.0:
		await ruhe.timeout
	if not baut:
		await _runde()
	if schilder:
		await schrift.bauen()
	if main.funktionen:
		main.funktionen.bandheld.ruhe.saal.vorab(main)  # Runde 210: sonst stünde das Bild beim ersten Lied
	main.holztafel.vorab()
	await _vorholen()
	eilig = false
	_speicher_schreiben()
	_vergessen()
	fertig = true
	FL.spiel = true


## Runde 217 (seit 224 auch am PC): auch das holen, was erst im Spiel zusammengefasst wird (was sich gerade bewegt oder versteckt ist) und was letztes Mal fehlte.
## Danach fasst netze.gd nur noch zusammen, was schon hier liegt: jedes Zurückholen hielt den Grafikchip mitten im Spiel an
const VORHOL_MS := 2500
func _vorholen() -> void:
	var start := Time.get_ticks_msec()
	var ende := Time.get_ticks_usec() + SCHRITT_EILIG_HANDY
	var weg := {}
	for x in main.find_children("*", "GeometryInstance3D", true, false):
		var mesh: Mesh = x.mesh if x is MeshInstance3D and x.skin == null else (x.multimesh.mesh if x is MultiMeshInstance3D and x.multimesh else null)
		if mesh is ArrayMesh and mesh.get_blend_shape_count() == 0:
			weg[mesh] = true
	for d: Dictionary in main._glb_cache.values():  # Leute mit losen Beinen und die Hand werden beim ersten Auftritt zerlegt
		for n: String in preload("res://figuren.gd").BEINE.keys() + ["HandOffen"]:
			if d.has(n):
				weg[d[n]] = true
	FL.wunsch_lesen()
	var pfade := {}
	for n: String in FL.wunsch:
		if not FL.da.has(n + "|0"):
			pfade[n.get_slice("::", 0)] = true
	var liste: Array = weg.keys() + pfade.keys()
	for x in liste:  # Pfade kommen zuletzt
		if Time.get_ticks_msec() - start > VORHOL_MS:
			break
		var meshes: Array = [x]
		if x is String:
			if not ResourceLoader.exists(x):
				continue
			main.glb_mesh(x, "")
			meshes = main._glb_cache.get(x, {}).values().filter(func(m): return m is ArrayMesh and FL.wunsch.has(m.resource_path))
		for m: Mesh in meshes:
			for s in m.get_surface_count():
				FL.lies(m, s, true)
		if Time.get_ticks_usec() > ende:
			await get_tree().process_frame
			ende = Time.get_ticks_usec() + SCHRITT_EILIG_HANDY
	vorhol_ms = Time.get_ticks_msec() - start


## Handy, mitten im Spiel: liegt etwas nicht bereit, bleibt das Modell, wie es ist, und kommt beim nächsten Laden dazu
func _fehlt(mesh: Mesh) -> bool:
	if not main.mobile or holt_doch or not FL.spiel or FL.liegt(mesh):
		return false
	FL.wuenschen(mesh)
	return true


# ---------------------------------------------------------------- Suchen und Verschmelzen

## Neue feste Teile suchen, was seit RUHE Sekunden still steht, kommt ins Netz seines Felds
func _runde() -> void:
	baut = true
	await _abraeumen()
	var ende := Time.get_ticks_usec() + _schritt()
	var gruppen := {}
	var jetzt := Time.get_ticks_msec() / 1000.0
	var st: Array = main.get_children()
	st.erase(main.players_node)
	while not st.is_empty():
		if Time.get_ticks_usec() > ende:
			await get_tree().process_frame
			ende = Time.get_ticks_usec() + _schritt()
		var x = st.pop_back()
		if is_instance_valid(x) and x is MultiMeshInstance3D and x.is_inside_tree():
			if x.multimesh and x.multimesh.mesh and x.material_override == null and x.multimesh.mesh.get_surface_count() >= FLACH_AB and not vielfach_zu.has(x.get_instance_id()):
				if _fehlt(x.multimesh.mesh):
					continue
			_vielfach(x)
			continue
		if not is_instance_valid(x) or x is CanvasLayer or x is Control or x is Skeleton3D or x.has_meta("baustelle"):
			continue
		if x.has_meta("fest"):
			for c in x.get_children():
				c.set_meta("fest", true)
		st.append_array(x.get_children())
		var id: int = x.get_instance_id()
		if not x is MeshInstance3D or not x.has_meta("perf"):
			continue
		if teil_zu.has(id):
			if teil_zu[id].lose:
				await _flach_ruhig(x)
			continue
		if not _fest(x):
			kandidaten.erase(id)
			await _flach_ruhig(x)
			continue
		var k = kandidaten.get(id)
		if k == null or k[0] != x.global_transform or k[1] != x.mesh:
			if k:  # bewegt sich
				await _flach_ruhig(x)
				if not is_instance_valid(x):
					continue
			kandidaten[id] = [x.global_transform, x.mesh, jetzt]
		elif jetzt - k[2] >= (RUHE_EILIG if eilig else RUHE) and not _fehlt(x.mesh):
			var m: Vector3 = x.global_transform * x.get_aabb().get_center()
			var weit: float = _klasse(x.visibility_range_end) if main.mobile else x.visibility_range_end
			var fern: bool = main.mobile and FERN.hat(x.mesh)
			if fern and range(x.mesh.get_surface_count()).reduce(func(n, i): return n + x.mesh.surface_get_array_index_len(i), 0) > HAUS_AB * 3:
				gruppen[x] = [x]
			else:
				gruppen.get_or_add([floori(m.x / FELD), floori(m.z / FELD), x.cast_shadow, weit, 0.0 if main.mobile else x.visibility_range_end_margin], []).append(x)
	_vergessen()
	if main.mobile:
		gruppen = _reste(gruppen)
	for g in gruppen:
		if await verschmelzen(gruppen[g], true) == null:
			for x in gruppen[g]:  # steht allein
				if is_instance_valid(x):
					await _flach_ruhig(x)
	if main.mobile:  # Runde 201: am Handy sieht man sich von hinten, jeder Spieler kostete über 50 Zeichen-Aufrufe
		for x in main.players_node.find_children("*", "MeshInstance3D", true, false):
			if is_instance_valid(x):
				await _flach_ruhig(x)
			if Time.get_ticks_usec() > ende:
				await get_tree().process_frame
				ende = Time.get_ticks_usec() + _schritt()
	_vergessen()
	if speicher_an and FL.neue >= SPAETE_AB and speicher_auftrag < 0:
		_schreiben_los()
	FL.wunsch_schreiben()
	baut = false


## Runde 215 (Handy): Was in seinem Feld und seiner Sichtweite fast allein steht, war je Teil ein Aufruf. Solche Reste kommen in ein Netz mit
## der weitesten Sicht, das kostet nur ein paar Dreiecke mehr
func _reste(gruppen: Dictionary) -> Dictionary:
	var gut := {}
	for g in gruppen:
		var flaechen: int = gruppen[g].reduce(func(n, x): return n + (x.mesh.get_surface_count() if is_instance_valid(x) and x.mesh else 0), 0)
		if flaechen >= MIN_FLAECHEN or g is Node:
			gut[g] = gruppen[g]
			continue
		var teile_da: Array = gruppen[g].filter(func(y): return is_instance_valid(y) and y.is_inside_tree())  # Runde 217: inzwischen abgebaut
		if teile_da.is_empty():
			continue
		var x: MeshInstance3D = teile_da[0]
		var m: Vector3 = x.global_transform * x.get_aabb().get_center()
		gut.get_or_add(["rest", floori(m.x / FELD_WEIT), floori(m.z / FELD_WEIT), g[2]], []).append_array(teile_da)
	return gut


## Netze, deren Teile es alle nicht mehr gibt (Tore werden nur in der Nähe gebaut)
func _abraeumen(alle := false) -> void:
	var leer := {}
	for n in netze:
		if n.an == 0:
			leer[n] = true
	if leer.size() < (1 if alle else 12):  # das Aufräumen geht durch alle Teile, unsichtbare Netze kosten nichts
		return
	for t in teile:
		if is_instance_valid(t.mi):
			leer.erase(t.netz)
	if leer.is_empty():
		return
	var ende := Time.get_ticks_usec() + _schritt()  # Runde 201: verteilt, auf einmal hielt es das Bild am Handy an
	var bleibt := func(t: Teil) -> bool: return not leer.has(t.netz)
	teile.assign(teile.filter(bleibt))
	nahe.assign(nahe.filter(bleibt))
	for m in stoffe.keys():
		if not alle and Time.get_ticks_usec() > ende:
			await get_tree().process_frame
			ende = Time.get_ticks_usec() + _schritt()
		stoffe[m].nutzer = stoffe[m].nutzer.filter(func(u): return not leer.has(u[0].netz))
	for id in teil_zu.keys():
		if not alle and Time.get_ticks_usec() > ende:
			await get_tree().process_frame
			ende = Time.get_ticks_usec() + _schritt()
		if teil_zu.has(id) and leer.has(teil_zu[id].netz):
			teil_zu.erase(id)
	for n in leer:
		netze.erase(n)
		RenderingServer.free_rid(n.inst)


func _fest(mi: MeshInstance3D) -> bool:
	if mi.mesh == null or mi.skin != null or mi.layers != 1 or mi.get_script() != null or not _unberuehrt(mi) or mi.visibility_range_begin > 0.0:
		return false
	if mi.cast_shadow > GeometryInstance3D.SHADOW_CASTING_SETTING_ON or mi.visibility_range_fade_mode != GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED:
		return false
	if (not mi.has_meta("fest") and main._flat(mi.global_position).distance_to(main._flat(main.CENTER)) > UMKREIS) or absf(mi.global_basis.determinant()) < 0.000001:
		return false
	if mi.mesh is ArrayMesh and mi.mesh.get_blend_shape_count() > 0:
		return false
	for s in mi.mesh.get_surface_count():
		if art(mi.get_active_material(s)) == "" or (mi.mesh is ArrayMesh and mi.mesh.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES):
			return false
	return mi.mesh.get_surface_count() > 0


func _unberuehrt(mi: MeshInstance3D) -> bool:
	return mi.material_overlay == null and mi.transparency == 0.0 and mi.extra_cull_margin == 0.0


## Shader-Art eines Materials ("" = passt nicht ins Netz: durchsichtig, eigener Shader, Bild nach UV ...)
func art(ma: Material) -> String:
	var m := ma as StandardMaterial3D
	if m == null or m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or m.shading_mode == BaseMaterial3D.SHADING_MODE_PER_VERTEX \
			or m.next_pass != null or m.billboard_mode != BaseMaterial3D.BILLBOARD_DISABLED or m.render_priority != 0 or m.no_depth_test or m.grow \
			or m.normal_enabled or m.rim_enabled or m.ao_enabled or m.clearcoat_enabled or m.backlight_enabled or m.subsurf_scatter_enabled \
			or m.vertex_color_is_srgb or m.uv1_world_triplanar or m.metallic_texture or m.roughness_texture or m.emission_texture \
			or m.distance_fade_mode != BaseMaterial3D.DISTANCE_FADE_DISABLED or m.proximity_fade_enabled or m.heightmap_enabled or m.anisotropy_enabled \
			or m.refraction_enabled or m.detail_enabled or m.disable_receive_shadows or m.blend_mode != BaseMaterial3D.BLEND_MODE_MIX or m.depth_draw_mode != BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY:
		return ""
	if m.albedo_texture:
		_kacheln()
		if not schicht_zu.has(m.albedo_texture) or not m.uv1_triplanar or m.uv1_triplanar_sharpness != 1.0 or m.texture_filter != BaseMaterial3D.TEXTURE_FILTER_NEAREST:
			return ""
	if m.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:  # Runde 215: die grauen Pokale an der Rangtafel waren 19 Aufrufe
		return "" if m.emission_enabled else "cull_%s, unshaded" % ["back", "front", "disabled"][m.cull_mode]
	return "cull_%s, diffuse_%s, specular_%s" % [["back", "front", "disabled"][m.cull_mode], ["burley", "lambert", "lambert_wrap", "toon"][m.diffuse_mode], ["schlick_ggx", "toon", "disabled"][m.specular_mode]]


func _kacheln() -> void:
	if kachel_tex:
		return
	var bilder: Array[Image] = [Image.create(32, 32, false, Image.FORMAT_RGBA8)]
	bilder[0].fill(Color.WHITE)
	for k in KACHELN:
		var t: Texture2D = load("res://textures/mix_%s.png" % k)
		var b := t.get_image()
		if b.is_compressed():
			b.decompress()
		b.convert(Image.FORMAT_RGBA8)
		if b.get_size() != Vector2i(32, 32):
			continue
		b.clear_mipmaps()
		schicht_zu[t] = bilder.size()
		bilder.append(b)
	kachel_tex = Texture2DArray.new()
	kachel_tex.create_from_images(bilder)


func _shader(a: String) -> Shader:
	if not shader_zu.has(a):
		var s := Shader.new()
		var quelle: Shader = load("res://shaders/netz.gdshader")
		s.code = (main.handy_shader(quelle) if main.mobile else quelle).code.replace("cull_disabled, diffuse_lambert_wrap, specular_disabled", a)
		shader_zu[a] = s
	return shader_zu[a]


## Farbe und Leuchten eines Materials als Bildpunkte 3 bis 6
func _stand(m: StandardMaterial3D) -> Array:
	var e := (m.emission if opengl else m.emission.srgb_to_linear()) * m.emission_energy_multiplier if m.emission_enabled else Color.BLACK
	var a := m.albedo_color if opengl else m.albedo_color.srgb_to_linear()
	return [Color(a.r, a.g, a.b, schicht_zu.get(m.albedo_texture, 0)), Color(m.roughness, m.metallic, m.metallic_specular, 1.0 if SCHNEE_AUF.any(func(w): return m.resource_name.contains(w)) else 0.0),
		Color(e.r, e.g, e.b, 1.0 if m.vertex_color_use_as_albedo else 0.0), Color(m.uv1_scale.x, m.uv1_scale.y, m.uv1_scale.z, 0)]


func _schritt() -> int:
	if eilig:
		return SCHRITT_EILIG_HANDY if main.mobile else SCHRITT_EILIG
	if main.mobile and not fertig:  # Runde 201: ohne die Netze zeichnet das Camp siebenmal so viel, also schnell fertig werden
		return maxi(6000, int(get_process_delta_time() * 250000.0))
	if main.mobile:  # Runde 212: alle 20 s gingen dafür ein paar Sekunden lang 2 ms je Bild weg, dann lieber länger und kaum spürbar
		return maxi(SCHRITT_HANDY, int(get_process_delta_time() * 40000.0))
	if fertig:
		return maxi(SCHRITT_RUHIG, int(get_process_delta_time() * 40000.0))
	return maxi(SCHRITT_US, int(get_process_delta_time() * 100000.0))  # läuft es ohnehin langsam: ein Zehntel des Bildes


## Teile zu einem Netz verschmelzen (verteilt: über mehrere Bilder)
func verschmelzen(mis: Array, verteilt := false) -> Netz:
	mis = mis.filter(func(mi): return is_instance_valid(mi))
	var n := 0
	for mi in mis:
		n += mi.mesh.get_surface_count() if is_instance_valid(mi) and mi.mesh else 0
	if n < (2 if main.mobile else MIN_FLAECHEN):
		return null
	var ende := Time.get_ticks_usec() + _schritt()
	var netz := Netz.new()
	netz.bild = Image.create(SPALTEN, n, false, Image.FORMAT_RGBAF)
	var mitte: Vector3 = main._flat(mis[0].global_position)
	var flaechen := {}  # Art -> [Ecken, Normalen, Farben, Zeilen, Nummern]
	var neue: Array[Teil] = []
	var zeile := 0
	for mi in mis:
		if not is_instance_valid(mi) or not mi.is_inside_tree() or not _fest(mi) or zeile + mi.mesh.get_surface_count() > n:
			continue
		var t := Teil.new()
		t.mi = mi
		t.netz = netz
		t.xf = mi.global_transform
		t.mesh = mi.mesh
		t.mat = mi.material_override
		var xf := Transform3D(t.xf.basis, t.xf.origin - mitte)
		for s in t.mesh.get_surface_count():
			if verteilt and Time.get_ticks_usec() > ende:
				await get_tree().process_frame
				ende = Time.get_ticks_usec() + _schritt()
			var ma: StandardMaterial3D = mi.get_active_material(s) if is_instance_valid(mi) and mi.mesh == t.mesh else null
			if ma == null:
				break
			_flaeche(netz, flaechen, t.mesh, s, art(ma), xf, zeile, ma.uv1_scale)
			t.zeilen.append([zeile, ma])
			zeile += 1
		if t.zeilen.size() == t.mesh.get_surface_count():
			neue.append(t)
	for a in flaechen:
		if verteilt and (not eilig or Time.get_ticks_usec() > ende):
			await get_tree().process_frame
			ende = Time.get_ticks_usec() + _schritt()
		_netz_flaeche(netz, a, flaechen[a])
	neue.assign(neue.filter(func(t): return is_instance_valid(t.mi) and t.mi.is_inside_tree()))
	if neue.is_empty():
		return null
	netz.laden = eilig
	netz.inst = RenderingServer.instance_create2(netz.mesh.get_rid(), main.get_world_3d().scenario)
	RenderingServer.instance_set_transform(netz.inst, Transform3D(Basis(), mitte))
	var vor: MeshInstance3D = neue[0].mi
	RenderingServer.instance_geometry_set_cast_shadows_setting(netz.inst, vor.cast_shadow as int)
	netz.sicht = vor.visibility_range_end
	netz.rand = vor.visibility_range_end_margin
	for t in neue:  # am Handy liegen ähnliche Sichtweiten in einem Netz (_klasse): die weiteste gilt
		netz.sicht = maxf(netz.sicht, t.mi.visibility_range_end)
		netz.rand = maxf(netz.rand, t.mi.visibility_range_end_margin)
	_sicht(netz)
	RenderingServer.instance_set_visible(netz.inst, false)
	netze.append(netz)
	for t in neue:
		_aufnehmen(t)
	_auffrischen()
	return netz


## Handy: statt neun Sichtweiten je Feld nur vier Klassen, jede Klasse ist ein Zeichen-Aufruf. 0 heißt immer zu sehen
func _klasse(weit: float) -> float:
	var w: float = weit / main.PERF_STUFE[clampi(int(main.cfg.quality), 0, 3)]
	for k in [30.0, 61.0, 120.0]:
		if w > 0.0 and w <= k:
			return k
	return 0.0 if w <= 0.0 else 999.0


func _sicht(netz: Netz) -> void:
	if netz.sicht > 0.0:
		var weit := netz.sicht
		if main.mobile:  # Runde 212: gemessen wird bis zur Mitte des Netzes. Am Rand verschwand Kleinkram auf "Flüssig" sonst direkt vor den Füßen
			var g := netz.mesh.get_aabb().size
			weit = maxf(weit, Vector2(g.x, g.z).length() * 0.5 + NAH_IMMER)
		RenderingServer.instance_geometry_set_visibility_range(netz.inst, 0.0, weit, 0.0, netz.rand, RenderingServer.VISIBILITY_RANGE_FADE_DISABLED)


## Handy: andere Grafik-Stufe, andere Sichtweite (main._perf_stufe)
func sicht_mal(f: float) -> void:
	for n in netze:
		n.sicht *= f
		_sicht(n)


## Fläche s eines Modells anhängen
func _flaeche(netz: Netz, flaechen: Dictionary, mesh: Mesh, s: int, a: String, xf: Transform3D, zeile: int, kachel: Vector3) -> void:
	geholt_mal += 1
	var arr := _geholt(mesh, s)
	while flaechen.has(a) and flaechen[a][0].size() > (ECKEN_MAX if not main.mobile else (ECKEN_LADEN if eilig else ECKEN_HANDY)):
		a += "|"
	var f: Array = flaechen.get_or_add(a, [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedFloat32Array(), PackedInt32Array(), PackedVector3Array(), PackedVector3Array(), PackedInt32Array(), false])
	var fern: Array = FERN.flaeche(mesh, s) if main.mobile else []
	_anhaengen(f, arr, xf, zeile, kachel, [4, 7] if fern.is_empty() else [4])
	if fern.size():  # Runde 216: die einfache Form hängt hinten dran, nur die grobe Stufe (f[7]) zeigt darauf
		_anhaengen(f, fern, xf, zeile, kachel, [7])
		f[8] = true
	var inv := xf.affine_inverse()
	for r in 3:
		netz.bild.set_pixel(r, zeile, Color(inv.basis.x[r], inv.basis.y[r], inv.basis.z[r], inv.origin[r]))


func _anhaengen(f: Array, arr: Array, xf: Transform3D, zeile: int, kachel: Vector3, listen: Array) -> void:
	var ab: int = f[0].size()
	var ecken: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var normalen := PackedVector3Array()
	if arr[Mesh.ARRAY_NORMAL] != null:
		normalen = arr[Mesh.ARRAY_NORMAL]
	else:  # ohne Licht (unshaded) hat manches Modell keine
		normalen.resize(ecken.size())
		normalen.fill(Vector3.UP)
	f[0].append_array(xf * ecken)
	f[1].append_array(Transform3D(xf.basis.inverse().transposed(), Vector3.ZERO) * normalen)
	var farben := PackedColorArray()
	if arr[Mesh.ARRAY_COLOR] != null:
		farben = arr[Mesh.ARRAY_COLOR]
	if farben.size() != ecken.size():
		farben.resize(ecken.size())
		farben.fill(Color.WHITE)
	f[2].append_array(farben)
	if main.mobile:  # für den Handy-Shader, siehe netz.gdshader
		f[5].append_array(Transform3D(Basis.from_scale(kachel * Vector3(1, -1, 1)), Vector3.ZERO) * ecken)
		f[6].append_array(normalen)
	var nr := PackedFloat32Array()
	nr.resize(ecken.size())
	nr.fill(zeile)
	f[3].append_array(nr)
	var idx := PackedInt32Array()
	if arr[Mesh.ARRAY_INDEX] != null:
		idx = (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).duplicate()  # sonst ändert das Umrechnen unten die gemerkte Fläche
	if idx.is_empty():
		idx = PackedInt32Array(range(ecken.size()))
	if xf.basis.determinant() < 0.0:
		idx.reverse()  # gespiegelt: Vorderseite bleibt vorn
	for i in idx.size():
		idx[i] += ab
	for i in listen:
		f[i].append_array(idx)


func _netz_flaeche(netz: Netz, a: String, f: Array) -> void:
	_kacheln()
	if netz.tex == null:
		netz.tex = ImageTexture.create_from_image(netz.bild)
		netz.mesh = ArrayMesh.new()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = f[0]
	arr[Mesh.ARRAY_NORMAL] = f[1]
	arr[Mesh.ARRAY_COLOR] = f[2]
	arr[Mesh.ARRAY_CUSTOM0] = f[3]
	arr[Mesh.ARRAY_INDEX] = f[4]
	var form: int = Mesh.ARRAY_CUSTOM_R_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	if main.mobile:
		arr[Mesh.ARRAY_CUSTOM1] = (f[5] as PackedVector3Array).to_byte_array().to_float32_array()
		arr[Mesh.ARRAY_CUSTOM2] = (f[6] as PackedVector3Array).to_byte_array().to_float32_array()
		form |= (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) | (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT)
	netz.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], _grob(f) if f[8] else {}, form)
	var sm := ShaderMaterial.new()
	sm.shader = _shader(a.rstrip("|"))
	sm.set_shader_parameter("daten", netz.tex)
	sm.set_shader_parameter("kacheln", kachel_tex)
	netz.mesh.surface_set_material(netz.mesh.get_surface_count() - 1, sm)


func _grob(f: Array) -> Dictionary:
	var idx: PackedInt32Array = f[7] if f[7].size() else PackedInt32Array([0, 0, 0])  # alles verdeckt
	return {FERN.KANTE: idx} if idx.size() < f[4].size() else {}  # Godot nimmt nur Stufen, die kleiner sind


## Hecken und andere MultiMeshes aus vielen Materialien: dasselbe Modell mit einer Fläche (auch nur im RenderingServer)
func _vielfach(mmi: MultiMeshInstance3D) -> void:
	var mesh: Mesh = mmi.multimesh.mesh if mmi.multimesh else null
	if mesh == null or mmi.material_override != null or mesh.get_surface_count() < FLACH_AB or vielfach_zu.get(mmi.get_instance_id()) == mesh:
		return
	var netz := _flach(mesh, range(mesh.get_surface_count()).map(func(s): return mesh.surface_get_material(s)))
	if netz:
		vielfach_zu[mmi.get_instance_id()] = mesh
		RenderingServer.multimesh_set_mesh(mmi.multimesh.get_rid(), netz.mesh.get_rid())


## Das Modell mit möglichst einer Fläche. Was nicht hineinpasst (Wasser, Glas), hängt mit seinem eigenen Material hinten dran.
func _flach(mesh: Mesh, mats: Array) -> Netz:
	return _buendeln([mesh, mats], range(mats.size()).map(func(s): return [mesh, s, mats[s], Transform3D()]))


## Runde 210: ein Modell für Teile, die ihre Farben behalten (Notenbahn). Ohne Bild oder wenn es nicht lohnt, bleibt es das alte
func flach(mesh: Mesh) -> Mesh:
	var n: Netz = null if aus or mesh == null or _fehlt(mesh) else _flach(mesh, range(mesh.get_surface_count()).map(func(s): return mesh.surface_get_material(s)))
	return n.mesh if n else mesh


## Runde 210: mehrere Modelle, die immer zusammen bleiben, in einem. stuecke: [[Modell, Lage], ...], null = lohnt nicht
func buendel(name: String, stuecke: Array) -> Mesh:
	var fl := []
	for t in stuecke:
		for s in t[0].get_surface_count():
			fl.append([t[0], s, t[0].surface_get_material(s), t[1]])
	var n: Netz = null if aus or stuecke.any(func(t): return _fehlt(t[0])) else _buendeln(name, fl)
	return n.mesh if n else null


## fl: [[Modell, Fläche, Material, Lage], ...]
func _buendeln(key: Variant, fl: Array) -> Netz:
	if flach_zu.has(key) or flach_zu.size() >= FLACH_MAX:
		return flach_zu.get(key)
	flach_zu[key] = null
	var netz := Netz.new()
	netz.bild = Image.create(SPALTEN, maxi(1, fl.size()), false, Image.FORMAT_RGBAF)
	var t := Teil.new()  # nur für die Farben: ohne Knoten, immer an
	t.netz = netz
	var flaechen := {}
	var extra := []
	for i in fl.size():
		var mesh: Mesh = fl[i][0]
		if mesh is ArrayMesh and mesh.surface_get_primitive_type(fl[i][1]) != Mesh.PRIMITIVE_TRIANGLES:
			return null
		if art(fl[i][2]) == "":
			extra.append(fl[i])
			continue
		_flaeche(netz, flaechen, mesh, fl[i][1], art(fl[i][2]), fl[i][3], i, fl[i][2].uv1_scale)
		t.zeilen.append([i, fl[i][2]])
	if flaechen.size() + extra.size() > fl.size() - 2 or extra.any(func(e): return e[3] != Transform3D()):
		return null
	for z in t.zeilen:
		_nutzen(t, z)
		_zeile(t, z)
	for a in flaechen:
		_netz_flaeche(netz, a, flaechen[a])
	for e in extra:
		netz.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _geholt(e[0], e[1]))
		netz.mesh.surface_set_material(netz.mesh.get_surface_count() - 1, e[2])
	flach_zu[key] = netz
	return netz


## Runde 202: hinter dem Ladebild bleibt alles bis zum Schluss gemerkt, die zweite Runde fragt fast dieselben Flächen
func _vergessen() -> void:
	if not eilig:
		geholt.clear()
		FERN.gemerkt.clear()


func _geholt(mesh: Mesh, s: int) -> Array:
	var schluessel := [mesh, s]
	if not geholt.has(schluessel):
		var t0 := Time.get_ticks_usec()
		var vor := FL.gpu_n
		geholt[schluessel] = FL.lies(mesh, s, true)
		if FL.gpu_n > vor or not FL.an:
			geholt_us += Time.get_ticks_usec() - t0
			geholt_n += 1
	return geholt[schluessel]


# ---------------------------------------------------------------- Runde 203: die Flächen der Modelle merken (nur Handy)

## Beim Laden holt sich das Spiel über 3000 Flächen aus dem Grafikchip zurück, und jede hält ihn dreimal an (Ecken, Farben, Dreiecke). Dieselben
## Flächen stehen beim nächsten Mal in einer Datei. Sie gilt für eine Version, der erste Start nach einem Update schreibt sie neu.
const SPEICHER := "user://flaechen_%d.bin"
const SPEICHER_NEU_AB := 20  # so viele neue Flächen, dann lohnt Schreiben
const SPAETE_AB := 20
var gespeichert: Dictionary = FL.da  # Name -> die vier Listen, die _flaeche braucht (Plätze wie bei surface_get_arrays)
var gelesen := {}             # füllt der Hintergrund-Faden, _speicher_da nimmt es
var speicher_auftrag := -1    # WorkerThreadPool
var speicher_an: bool = OS.has_feature("template") and OS.has_feature("mobile") or "--flaechen" in OS.get_cmdline_user_args()  # beim Entwickeln ändern sich Modelle ohne neue Version


## Gleich wenn das Ladebild kommt (menues.ladebild): bis die Netze dran sind, ist alles da
func speicher_lesen() -> void:
	if speicher_an and not aus and not fertig and speicher_auftrag < 0:
		var ziel := gelesen  # eine eigene Liste: FL.da liest der Haupt-Faden vielleicht gerade
		speicher_auftrag = WorkerThreadPool.add_task(_datei_lesen.bind(SPEICHER % main.VERSION, ziel), false, "Flächen lesen")


static func _datei_lesen(pfad: String, ziel: Dictionary) -> void:
	var f := FileAccess.open_compressed(pfad, FileAccess.READ, FileAccess.COMPRESSION_ZSTD) if FileAccess.file_exists(pfad) else null
	while f and f.get_position() < f.get_length():
		var d: Variant = f.get_var()
		if not d is Array or d.size() != 5:  # abgeschnitten oder kaputt: der Rest kommt wieder aus dem Grafikchip
			break
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = d[1]
		arr[Mesh.ARRAY_NORMAL] = d[2]
		arr[Mesh.ARRAY_COLOR] = d[3]
		arr[Mesh.ARRAY_INDEX] = d[4]
		ziel[d[0]] = arr


func _speicher_da() -> void:
	if speicher_auftrag >= 0:
		WorkerThreadPool.wait_for_task_completion(speicher_auftrag)
		speicher_auftrag = -1
		gespeichert.merge(gelesen)
		gelesen = {}


func _speicher_schreiben() -> void:
	if speicher_an and FL.neue >= (SPEICHER_NEU_AB if FileAccess.file_exists(SPEICHER % main.VERSION) else 1):
		_schreiben_los()


func _schreiben_los() -> void:
	FL.neue = 0
	speicher_auftrag = WorkerThreadPool.add_task(_datei_schreiben.bind(SPEICHER % main.VERSION, gespeichert.duplicate()), false, "Flächen merken")  # eine Kopie: im Spiel kommen noch welche dazu


## Erst in eine zweite Datei: bricht das Spiel dabei ab, bleibt keine halbe liegen
static func _datei_schreiben(pfad: String, was: Dictionary) -> void:
	var f := FileAccess.open_compressed(pfad + ".neu", FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		return
	for n: String in was:
		if n.begins_with("#"):
			continue
		var a: Array = was[n]
		if a[Mesh.ARRAY_NORMAL] == null:  # ohne Licht: davon gibt es nur eine Handvoll
			continue
		f.store_var([n, a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_NORMAL], a[Mesh.ARRAY_COLOR], a[Mesh.ARRAY_INDEX]])
	var gut := f.get_error() == OK
	f.close()
	var dir := DirAccess.open(pfad.get_base_dir())
	for alt in dir.get_files() if dir else PackedStringArray():
		if alt.begins_with("flaechen_") and not alt.ends_with(".neu"):  # die von der alten Version
			dir.remove(alt)
	if gut and dir:
		dir.rename(pfad.get_file() + ".neu", pfad.get_file())


func _flach_ruhig(mi: MeshInstance3D) -> void:
	if main.mobile and fertig and _flach_geht(mi) and not flach_zu.has([mi.mesh, _stoffe_von(mi)]):
		if _fehlt(mi.mesh):
			return
	if is_instance_valid(mi) and mi.is_inside_tree():
		_flach_machen(mi)


func _stoffe_von(mi: MeshInstance3D) -> Array:
	return range(mi.mesh.get_surface_count()).map(func(s): return mi.get_active_material(s))


func _flach_geht(mi: MeshInstance3D) -> bool:
	var id := mi.get_instance_id()
	var mesh := mi.mesh as ArrayMesh
	if mesh == null or mesh.get_surface_count() < FLACH_AB or int(flach_von.get(id, 0)) < 0 or int(flach_von.get(id, 0)) > ZAPPEL or mi.has_meta("eigen"):
		return false
	return mi.skin == null and mesh.get_blend_shape_count() == 0 and mi.material_override == null and _unberuehrt(mi) and mi.is_visible_in_tree() \
			and mi.visibility_range_fade_mode == GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED


func _flach_machen(mi: MeshInstance3D) -> void:
	var id := mi.get_instance_id()
	var mesh := mi.mesh as ArrayMesh
	if not _flach_geht(mi):
		return
	var f := Flach.new()
	f.mi = mi
	f.mesh = mesh
	f.stoffe = _stoffe_von(mi)
	var netz := _flach(mesh, f.stoffe)
	if netz == null:
		flach_von[id] = ZAPPEL + 1
		return
	for s in mesh.get_surface_count():  # sonst färbt die Farbe von Fläche 0 das ganze Modell
		if mi.get_surface_override_material(s):
			RenderingServer.instance_set_surface_override_material(mi.get_instance(), s, RID())
	RenderingServer.instance_set_base(mi.get_instance(), netz.mesh.get_rid())
	flach_von[id] = -1 - int(flach_von.get(id, 0))
	flache.append(f)
	flach_bau += 1


func _flach_stimmt(f: Flach) -> bool:
	if not is_instance_valid(f.mi) or f.mi.mesh != f.mesh or f.mi.material_override != null or not _unberuehrt(f.mi):
		return false
	for s in f.stoffe.size():
		if f.mi.get_active_material(s) != f.stoffe[s]:
			return false
	return true


## Zurück zum echten Modell, die nächste Runde fasst es mit den neuen Farben wieder zusammen
func _flach_weg(nr: int) -> void:
	var f := flache[nr]
	flache[nr] = flache[-1]
	flache.pop_back()
	if not is_instance_valid(f.mi):
		return
	var id := f.mi.get_instance_id()
	flach_von[id] = -int(flach_von[id])
	RenderingServer.instance_set_base(f.mi.get_instance(), f.mi.mesh.get_rid() if f.mi.mesh else RID())
	for s in f.mi.get_surface_override_material_count():
		var m := f.mi.get_surface_override_material(s)
		RenderingServer.instance_set_surface_override_material(f.mi.get_instance(), s, m.get_rid() if m else RID())


func _nutzen(t: Teil, z: Array) -> void:
	var ma: StandardMaterial3D = z[1]
	if not stoffe.has(ma):
		stoffe[ma] = {"stand": _stand(ma), "nutzer": [], "folge": 0, "kraft": ma.emission_energy_multiplier}
		stoff_liste.append(ma)
		if ma.emission_enabled:
			leuchtende.append(ma)
	stoffe[ma].nutzer.append([t, z[0]])


func _aufnehmen(t: Teil) -> void:
	var id := t.mi.get_instance_id()
	kandidaten.erase(id)
	teile.append(t)
	teil_zu[id] = t
	for z in t.zeilen:
		_nutzen(t, z)
	t.an = false
	t.mi.visibility_changed.connect(_melden.bind(t))
	t.mi.tree_exiting.connect(_melden.bind(t))
	_selbst(t, false)
	_melden(t)


func _melden(t: Teil) -> void:
	geaendert.append(t)


## Zeichnet das Teil sich selbst (ja) oder das Netz (nein)? Nur im RenderingServer, die Eigenschaften des Knotens bleiben.
func _selbst(t: Teil, ja: bool) -> void:
	if not is_instance_valid(t.mi):
		return
	RenderingServer.instance_set_layer_mask(t.mi.get_instance(), t.mi.layers if ja else 0)
	RenderingServer.instance_geometry_set_cast_shadows_setting(t.mi.get_instance(), (t.mi.cast_shadow if ja else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF) as int)


## Geänderte Zeilen schreiben, geänderte Texturen auffrischen
func _auffrischen() -> void:
	if not geaendert.is_empty():
		for t in geaendert:
			var an: bool = not t.lose and is_instance_valid(t.mi) and t.mi.is_inside_tree() and t.mi.is_visible_in_tree()
			if an == t.an:
				continue
			t.an = an
			t.netz.an += 1 if an else -1
			neu[t.netz] = true
			for z in t.zeilen:
				_zeile(t, z)
			RenderingServer.instance_set_visible(t.netz.inst, t.netz.an > 0)
		geaendert.clear()
	for n in neu:
		n.tex.update(n.bild)
	neu.clear()


func _zeile(t: Teil, z: Array) -> void:
	var s: Array = stoffe[z[1]].stand
	t.netz.bild.set_pixel(3, z[0], s[0])
	t.netz.bild.set_pixel(4, z[0], Color(s[1].r, s[1].g, s[1].b, 1.0 + s[1].a if t.an else 0.0))
	t.netz.bild.set_pixel(5, z[0], s[2])
	t.netz.bild.set_pixel(6, z[0], s[3])


# ---------------------------------------------------------------- Aufpassen

func _pruefen(alle := false) -> void:
	var kam := get_viewport().get_camera_3d()
	var hier := kam.global_position if kam else Vector3.ZERO
	for i in (teile.size() if alle else mini(PRO_BILD, teile.size())):
		pruef_nr = (pruef_nr + 1) % teile.size()
		var t := teile[pruef_nr]
		_teil_pruefen(t)
		if not t.nah and t.xf.origin.distance_to(hier) < NAH:
			t.nah = true
			nahe.append(t)
	for i in mini(PRO_BILD_NAH, nahe.size()):
		nah_nr = (nah_nr + 1) % nahe.size()
		var t := nahe[nah_nr]
		_teil_pruefen(t)
		if t.xf.origin.distance_to(hier) > NAH + 5.0:
			t.nah = false
			nahe[nah_nr] = nahe[-1]
			nahe.pop_back()
			if nahe.is_empty():
				break
	for m in leuchtende:  # Fenster und Laternen: in jedem Bild, sonst ruckelt das Angehen
		if m.emission_energy_multiplier != stoffe[m].kraft:
			_stoff_pruefen(m)
		else:
			stoffe[m].folge = 0
	for i in (stoff_liste.size() if alle else mini(2, stoff_liste.size())):
		stoff_nr = (stoff_nr + 1) % stoff_liste.size()
		_stoff_pruefen(stoff_liste[stoff_nr])
	_auffrischen()


func _teil_pruefen(t: Teil) -> void:
	if not is_instance_valid(t.mi):
		if t.an:
			geaendert.append(t)
		return
	if t.gezappelt > ZAPPEL or not t.mi.is_inside_tree():
		return
	var gleich: bool = t.mi.global_transform == t.xf and t.mi.mesh == t.mesh and t.mi.material_override == t.mat and _unberuehrt(t.mi)
	if gleich and t.mat == null:
		for s in t.zeilen.size():
			gleich = gleich and t.mi.get_active_material(s) == t.zeilen[s][1]
	if not gleich:
		t.ruhe = Time.get_ticks_msec() / 1000.0
		if not t.lose:
			_loslassen(t)
	elif t.lose and Time.get_ticks_msec() / 1000.0 - t.ruhe > RUHE:
		t.lose = false
		_selbst(t, false)
		geaendert.append(t)


func _loslassen(t: Teil) -> void:
	t.lose = true
	t.gezappelt += 1
	_selbst(t, true)
	geaendert.append(t)


func _stoff_pruefen(m: StandardMaterial3D) -> void:
	var s: Dictionary = stoffe[m]
	var jetzt := _stand(m)
	if jetzt == s.stand:
		return
	s.stand = jetzt
	s.kraft = m.emission_energy_multiplier
	s.folge += 1
	var weg: bool = art(m) == "" or s.folge > 30  # flackert in jedem Bild: dann lieber selbst zeichnen
	if weg and s.get("flach_bau", -1) != flach_bau:  # seit dem letzten Mal kam etwas dazu (Update 224: vorher in jedem Bild durch alle)
		s["flach_bau"] = flach_bau
		# Modelle mit diesem Stoff zeichnen wieder in echt
		for i in range(flache.size() - 1, -1, -1):
			if m in flache[i].stoffe:
				var id: int = flache[i].mi.get_instance_id() if is_instance_valid(flache[i].mi) else 0
				_flach_weg(i)
				flach_von[id] = ZAPPEL + 1
	for u in s.nutzer:
		if weg and is_instance_valid(u[0].mi) and not u[0].lose:
			u[0].gezappelt = ZAPPEL
			_loslassen(u[0])
		elif u[0].an:
			_zeile(u[0], [u[1], m])
			neu[u[0].netz] = true


# ---------------------------------------------------------------- Selbsttest

## Verschmelzen, verstecken, zeigen, bewegen, zurückstellen, umfärben, löschen
func selbsttest() -> Array:
	var f := []
	var wurzel := Node3D.new()
	wurzel.position = main.SPAWN + Vector3(0, 60, 0)
	main.add_child(wurzel)
	var mis := []
	var rot: StandardMaterial3D = main._mat(Color(1, 0, 0))
	var kiste := BoxMesh.new()
	for i in 8:
		var mi := MeshInstance3D.new()
		mi.mesh = kiste
		mi.material_override = rot if i < 4 else main._mat(Color(0, 0, 1))
		mi.position = Vector3(i * 1.5, 0, 0)
		mi.rotation.y = i
		wurzel.add_child(mi)
		mis.append(mi)
	var n: Netz = await verschmelzen(mis)
	if n == null or n.an != 8 or n.mesh.get_surface_count() != 1 or n.mesh.surface_get_array_len(0) != 8 * 24:
		return ["netz"]
	geholt.clear()
	var ii: PackedInt32Array = n.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
	for i in ii.size():
		if ii[i] != ii[i % 36] + 24 * (i / 36):  # achtmal dieselbe gemerkte Fläche, jede mit ihren eigenen Ecken
			f.append("gemerkte Fläche")
			break
	var an := func(i: int) -> bool: return n.bild.get_pixel(4, i).a > 0.5
	wurzel.visible = false
	_auffrischen()
	if n.an != 0 or an.call(3):
		f.append("verstecken")
	wurzel.visible = true
	mis[2].visible = false
	_auffrischen()
	if n.an != 7 or an.call(2) or not an.call(3) or mis[3].layers != 1:
		f.append("zeigen")
	mis[3].position.y = 2.0
	_pruefen(true)
	var t: Teil = teil_zu[mis[3].get_instance_id()]
	if n.an != 6 or an.call(3) or not t.lose:
		f.append("bewegen")
	mis[3].position.y = 0.0
	t.ruhe = -100.0
	_pruefen(true)
	if n.an != 7 or not an.call(3) or t.lose:
		f.append("zurueck")
	rot.albedo_color = Color(0, 1, 0)
	_pruefen(true)
	if n.bild.get_pixel(3, 0).g < 0.9 or n.bild.get_pixel(3, 6).g > 0.1:
		f.append("umfaerben")
	mis[5].free()
	_pruefen(true)
	if n.an != 6 or an.call(5):
		f.append("loeschen")
	wurzel.free()
	_pruefen(true)
	if n.an != 0:
		f.append("weg")
	await _abraeumen(true)
	if n in netze or teile.any(func(x): return x.netz == n):
		f.append("abraeumen")
	_pruefen(true)
	f.append_array(_flach_test())
	f.append_array(_speicher_test())
	var glas: StandardMaterial3D = main._mat(Color(1, 1, 1, 0.5))
	glas.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if art(glas) != "" or art(rot) == "" or art(ShaderMaterial.new()) != "":
		f.append("art")
	return f


## Ein Modell aus 4 Farben und Glas: zeichnet mit 2 Flächen, der Knoten merkt nichts, anderer Stoff nimmt es zurück
func _flach_test() -> Array:
	var f := []
	var glas: StandardMaterial3D = main._mat(Color(1, 1, 1, 0.5)).duplicate()
	glas.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var me := ArrayMesh.new()
	for i in 5:
		me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, BoxMesh.new().get_mesh_arrays())
		me.surface_set_material(i, glas if i == 4 else main._mat(Color(0.2 * i, 0.5, 0.1)))
	var mi := MeshInstance3D.new()
	mi.mesh = me
	main.add_child(mi)
	var vor := flache.size()
	_flach_machen(mi)
	_flach_machen(mi)
	if flache.size() != vor + 1:
		f.append("flach nicht zusammengefasst")
	else:
		var netz: Netz = flach_zu[[me, flache[-1].stoffe]]
		if netz.mesh.get_surface_count() != 2 or netz.mesh.surface_get_material(1) != glas or mi.mesh != me or not _flach_stimmt(flache[-1]):
			f.append("flach Flächen")
		mi.set_surface_override_material(0, glas)
		if _flach_stimmt(flache[-1]):
			f.append("flach merkt anderen Stoff nicht")
		_flach_weg(flache.size() - 1)
		if flache.size() != vor or int(flach_von[mi.get_instance_id()]) != 1:
			f.append("flach zurück")
	mi.free()
	var zwei: Netz = _buendeln("Probe", [Transform3D(), Transform3D(Basis(), Vector3(5, 0, 0))].map(func(x): return range(3).map(func(s): return [me, s, me.surface_get_material(s), x])).reduce(func(a, b): return a + b))
	if zwei == null or zwei.mesh.get_surface_count() != 1 or not is_equal_approx(zwei.mesh.get_aabb().size.x, 6.0) or _buendeln("Probe", []) != zwei:
		f.append("Bündel aus zwei Modellen")
	flach_zu.erase("Probe")
	return f


## Schreiben und wieder lesen gibt dieselben Flächen, eine kaputte Datei wirft nichts um
func _speicher_test() -> Array:
	var f := []
	var pfad := "user://probe203/flaechen_1.bin"
	DirAccess.make_dir_recursive_absolute(pfad.get_base_dir())
	var a := BoxMesh.new().get_mesh_arrays()
	var b := a.duplicate(true)
	b[Mesh.ARRAY_COLOR] = PackedColorArray([Color.RED])
	_datei_schreiben(pfad, {"a|0": a, "b|1": b})
	var da := {}
	_datei_lesen(pfad, da)
	var me := ArrayMesh.new()
	me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	if da.size() != 2 or da["a|0"][Mesh.ARRAY_VERTEX] != a[Mesh.ARRAY_VERTEX] or da["b|1"][Mesh.ARRAY_COLOR] != b[Mesh.ARRAY_COLOR] or da["a|0"][Mesh.ARRAY_INDEX] != a[Mesh.ARRAY_INDEX]:
		f.append("flächen: gelesen ist nicht geschrieben")
	b[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO])
	if FL.passt(b, me, 0) or not FL.name(me, 0).begins_with("#"):
		f.append("flächen: fremde Fläche genommen")
	me.set_meta("quelle", "kiste|1")
	if FL.name(me, 2) != "kiste|1|2":
		f.append("flächen: Kopie ohne Namen")
	var vor := [FL.an, FL.neue, FL.gpu_n]
	FL.an = true
	var lag := FL.liegt(me)
	FL.lies(me, 0, true)
	FL.lies(me, 0, true)
	if lag or not FL.liegt(me) or FL.gpu_n != vor[2] + 1:
		f.append("flächen: zweimal aus dem Grafikchip geholt")
	FL.an = vor[0]
	FL.neue = vor[1]
	FL.da.erase("kiste|1|0")
	var h := FileAccess.open(pfad, FileAccess.WRITE)
	h.store_string("kaputt")
	h.close()
	da = {}
	_datei_lesen(pfad, da)
	if not da.is_empty():
		f.append("flächen: kaputte Datei gelesen")
	DirAccess.remove_absolute(pfad)
	DirAccess.remove_absolute(pfad.get_base_dir())
	return f
