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


## Runde 203: Zeichnen allein genügt nicht. Godot gibt die fertigen Formen nur in Auftrag und nimmt so lange eine langsame Ersatz-Form. Beim ersten Start
## einer Version (neue Shader, alle Formen fehlen) wurden Hunderte davon erst nach dem Ladebild fertig, und so lange ruckelte es. Darum jetzt: warten, bis
## alle gebaut sind, und beim ersten Mal auch das ansehen, was sonst später kommt (Schatten an und aus, Weg in Zone 1). Danach liegen sie gespeichert da.
const MERKER := "user://formen.txt"
const WARTEN_MAX_MS := 90000


static func erster_start(main: Node) -> bool:
	return main.mobile and (FileAccess.get_file_as_string(MERKER) if FileAccess.file_exists(MERKER) else "") != abdruck()


## Update 205: nicht jede Version bringt neue Shader. Sind sie, der Treiber und das Godot dieselben, liegen die Formen noch gespeichert da
static func abdruck() -> String:
	var t := "%s|%s|%s" % [Engine.get_version_info().string, RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_api_version()]
	var namen := Array(DirAccess.get_files_at("res://shaders")).map(func(n): return n.trim_suffix(".remap")).filter(func(n): return n.ends_with(".gdshader") or n.ends_with(".gdshaderinc"))
	namen.sort()
	for n in namen:
		t += load("res://shaders/" + n).code
	return t.md5_text()


static func _gemerkt(main: Node) -> void:
	var f := FileAccess.open(MERKER, FileAccess.WRITE)
	if f:
		f.store_string(abdruck())


static func _nichts() -> void:
	pass


## Godot baut die Formen der Reihe nach nebenbei. Eine leere Aufgabe hinten angestellt ist erst dran, wenn alle davor vergeben sind
static func abwarten(main: Node, hoechstens := WARTEN_MAX_MS) -> bool:
	var ab := Time.get_ticks_msec()
	var nr_ := WorkerThreadPool.add_task(_nichts, false, "Formen abwarten")
	while not WorkerThreadPool.is_task_completed(nr_):
		if Time.get_ticks_msec() - ab > hoechstens:
			_abholen(main.get_tree(), nr_)
			return false
		await main.get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(nr_)
	return true


## Zu lange gewartet: das Spiel geht los, die Aufgabe wird trotzdem noch abgeholt
static func _abholen(baum: SceneTree, nr_: int) -> void:
	while not WorkerThreadPool.is_task_completed(nr_):
		await baum.process_frame
	WorkerThreadPool.wait_for_task_completion(nr_)


## Hinter dem Ladebild (menues.ladebild): einmal ringsum schauen und zeigen, was sonst erst später kommt. Was dabei neu ist, übersetzt Godot jetzt.
## Die Stoffe stehen nirgends in einer Liste: gezeichnet wird, was in der Welt steht, also auch jeder neue Stoff.
static func waermen(main: Node) -> void:
	var erster := erster_start(main)
	var alt: Camera3D = main.get_viewport().get_camera_3d()
	if alt == null:
		return
	var ab := Time.get_ticks_msec()
	var k := Camera3D.new()
	k.fov = 65.0
	k.far = alt.far
	k.cull_mask = alt.cull_mask
	main.add_child(k)
	k.make_current()
	var probe := _spaeter(main, alt.global_position - alt.global_basis.z * 5.0)
	var orte := [alt.global_position, main.CENTER + Vector3(0, 2.5, 0)]
	var gier := alt.global_rotation.y
	if erster:
		var weg: Array = main.zonen.bild_pose(1, "weg")
		orte.append_array([weg[0] + Vector3(0, 1.6, 0)] if not weg.is_empty() else [])
		if main.unlocked_zone > 1:  # und die Zone, in der er gerade fällt
			weg = main.zonen.bild_pose(main.unlocked_zone, "weg")
			orte.append_array([weg[0] + Vector3(0, 1.6, 0)] if not weg.is_empty() else [])
	await _umsehen(main, k, orte, gier)
	if erster:  # die Automatik schaltet den Schatten im Spiel um: dann braucht jede Fläche andere Formen
		var schatten: bool = main.sun.shadow_enabled
		var gras: bool = main.plants_root.visible if main.plants_root else false
		main.sun.shadow_enabled = not schatten
		if main.plants_root:
			main.plants_root.visible = not schatten
		await _umsehen(main, k, orte, gier)
		main.sun.shadow_enabled = schatten
		if main.plants_root:
			main.plants_root.visible = gras
	var alle: bool = await abwarten(main)
	if erster and alle:  # was dabei fertig wurde, zieht noch die letzten nach
		await _umsehen(main, k, orte, gier)
		alle = await abwarten(main)
	if is_instance_valid(alt):
		alt.make_current()
	k.queue_free()
	if is_instance_valid(main.local_player):
		main.local_player._hide_weak()
	for n in probe:
		if is_instance_valid(n):
			n.queue_free()
	if alle:
		_gemerkt(main)
	print("Vorgewärmt in ", Time.get_ticks_msec() - ab, " ms", " (erster Start dieser Version)" if erster else "", "" if alle else ", nicht alles fertig")


static func _umsehen(main: Node, k: Camera3D, orte: Array, gier: float) -> void:
	for ort: Vector3 in orte:
		for i in 4:
			k.global_transform = Transform3D(Basis(Vector3.UP, gier + i * PI / 2.0), ort)
			await main.get_tree().process_frame
			await main.get_tree().process_frame


## Was beim Laden noch nirgends steht: Bäume von ganz nah, Späne, Zahlen, die weiche Stelle am Stamm
static func _spaeter(main: Node, p: Vector3) -> Array:
	var probe := []
	for form in [main.BAUM[1][0], main.BAUM[1][2]]:
		var mmi: MultiMeshInstance3D = main._baum_mmi(form, 1)
		mmi.multimesh.set_instance_transform(0, Transform3D(Basis(), p))
		main.add_child(mmi)
		probe.append(mmi)
	main.chips(p, Color(0.6, 0.4, 0.2), 4)
	main.hg.zahl(p, "1", Color.WHITE, 50)
	probe.append(main.unwetter.probe(p))
	main.local_player._place_weak({"pos": p, "r": 0.3, "h": 4.0})
	return probe


# ---------------------------------------------------------------- Lampen

var lampen: Array = []  # alle OmniLight3D (main._on_node_added)
var dunkel: Array = []  # davon die ohne Kraft, die passt jedes Bild auf
var nr := 0
const LAMPEN_JE_BILD := 8


## Godot rechnet an jeder Fläche bis zu acht Lampen, auch die ohne Kraft und die längst ausgeblendeten, und übersetzt für jede Anzahl eine eigene
## Form. Solche Lampen schaltet nur der RenderingServer ab. Der Knoten bleibt, wie er ist, im Bild ändert sich nichts.
func lampen_takt(kamera: Vector3) -> void:
	for i in range(dunkel.size() - 1, -1, -1):
		if not is_instance_valid(dunkel[i]) or dunkel[i].light_energy > 0.001:
			if is_instance_valid(dunkel[i]):
				_lampe(dunkel[i], kamera)
			dunkel.remove_at(i)
	for i in mini(LAMPEN_JE_BILD, lampen.size()):
		nr = (nr + 1) % lampen.size()
		var l = lampen[nr]
		if not is_instance_valid(l):
			lampen[nr] = lampen[-1]
			lampen.pop_back()
			if lampen.is_empty():
				return
		elif l.is_inside_tree() and l.is_visible_in_tree():
			_lampe(l, kamera)
			if l.light_energy <= 0.001 and not dunkel.has(l):
				dunkel.append(l)


func _lampe(l: OmniLight3D, kamera: Vector3) -> void:
	RenderingServer.instance_set_visible(l.get_instance(), l.is_visible_in_tree() and leuchtet(l, kamera))


## 4 m Vorsprung: bis alle wieder dran waren, ist man ein Stück gelaufen
static func leuchtet(l: OmniLight3D, kamera: Vector3) -> bool:
	return l.light_energy > 0.001 and (not l.distance_fade_enabled or l.global_position.distance_to(kamera) < l.distance_fade_begin + l.distance_fade_length + 4.0)


static func selbsttest(main: Node) -> Array:
	var f := []
	var erwartet := {true: [Viewport.MSAA_DISABLED, 1.4], false: [Viewport.MSAA_DISABLED, 1.001]}
	for glatt in erwartet:
		var v := SubViewport.new()
		v.msaa_3d = Viewport.MSAA_4X if glatt else Viewport.MSAA_DISABLED
		ansicht(v)
		if v.msaa_3d != erwartet[glatt][0] or absf(v.scaling_3d_scale - erwartet[glatt][1]) > 0.0001:
			f.append("handyformen Ansicht %s" % glatt)
		v.free()
	var h = main.HANDYFORMEN.new()
	var l := OmniLight3D.new()
	l.distance_fade_enabled = true
	l.distance_fade_begin = 10.0
	l.distance_fade_length = 5.0
	main.add_child(l)
	var da: Vector3 = l.global_position
	if not leuchtet(l, da) or not leuchtet(l, da + Vector3(18, 0, 0)) or leuchtet(l, da + Vector3(20, 0, 0)):
		f.append("handyformen Lampe Weite")
	l.light_energy = 0.0
	h.lampen.append(l)
	h.lampen_takt(da)
	h.lampen_takt(da)
	var merkt: bool = h.dunkel == [l]
	l.light_energy = 1.0
	h.lampen_takt(da)
	if leuchtet(l, da) != true or not merkt or not h.dunkel.is_empty() or not l.visible:
		f.append("handyformen Lampe ohne Kraft")
	l.free()
	h.lampen_takt(da)
	if not h.lampen.is_empty():
		f.append("handyformen Lampe weg")
	var alt := FileAccess.get_file_as_string(MERKER) if FileAccess.file_exists(MERKER) else ""
	_gemerkt(main)
	var danach := erster_start(main)
	var m := FileAccess.open(MERKER, FileAccess.WRITE)
	m.store_string("alt")
	m.close()
	if danach or erster_start(main) != main.mobile:  # nur am Handy, und für jede neue Grafik genau einmal
		f.append("handyformen erster Start %s" % danach)
	m = FileAccess.open(MERKER, FileAccess.WRITE)
	m.store_string(alt)
	m.close()
	if not await abwarten(main, 20000):
		f.append("handyformen Warten")
	var c := ConfigFile.new()  # beide Wege (user://grafik.cfg und neue Handy-Datei) müssen dasselbe sagen
	var p := ConfigFile.new()
	if c.parse(VORGABE) != OK or c.get_section_keys("rendering").size() != 2:
		f.append("handyformen Vorgabe")
	elif p.load("res://project.godot") == OK:  # in der fertigen Handy-Datei liegt project.godot nicht als Text
		for k in c.get_section_keys("rendering"):
			if p.get_value("rendering", k + ".mobile") != c.get_value("rendering", k):
				f.append("handyformen project.godot " + k)
	return f
