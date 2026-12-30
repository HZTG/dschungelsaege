extends RefCounted
## Runde 222: Bilderbogen (--lookbogen): jeder Hut mit jeder Frisur, jeder Brille und jedem Bart, dazu Sitz, Größe, Ärmel und Tattoos.
## So sieht man auf einen Blick, ob etwas durchsticht. Im Spiel selbst läuft hiervon nichts.

const BAU := preload("res://figurbau.gd")
const L := preload("res://lookliste.gd")
const WINKEL := [0.55, -1.75, 2.7]      # halb von vorn, von der Seite, von hinten

var main: Node
var sv: SubViewport
var welt: Node3D
var kam: Camera3D


func los(m: Node) -> void:
	main = m
	sv = SubViewport.new()
	sv.own_world_3d = true
	sv.msaa_3d = Viewport.MSAA_4X
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	main.add_child(sv)
	kam = Camera3D.new()
	kam.projection = Camera3D.PROJECTION_ORTHOGONAL
	sv.add_child(kam)
	var sonne := DirectionalLight3D.new()
	sonne.rotation = Vector3(-0.7, PI + 0.5, 0)
	sonne.light_energy = 1.3
	sv.add_child(sonne)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.5, 0.6, 0.66)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.8, 0.78, 0.74)
	we.environment = e
	sv.add_child(we)
	main.prog["bart"] = {}
	for h in range(-2, 11):
		var reihen := []
		for w in WINKEL:
			reihen.append(range(9).map(func(i): return [{"hut": h, "ha": i, "bf": [1, 4, 3, 2, 7, 5, 1, 10, 4][i], "bs": 6, "ob": 1}, w]))
		reihen.append(range(9).map(func(i): return [{"hut": h, "ha": [1, 3, 6][i % 3], "bf": 4, "bl": i % 8, "bs": i % 7, "ob": 1}, 0.4]))
		reihen.append(range(9).map(func(i): return [{"hut": h, "ha": i, "hs": 0 if i < 5 else 100, "hw": [0, 50, 100][i % 3], "bf": 4, "bl": (i + 5) % 8, "bs": (i + 2) % 7, "ob": 1}, [0.4, 0.9][i % 2]]))
		await bild("hut%02d" % (h + 2), reihen, 1.35, 1.72)
	var koerper := []
	var T: Array = main.look.TATTOOS
	for w in [0.35, 2.6]:
		for ae in [1, 2, 3]:
			koerper.append(range(12).map(func(i): return [{"ob": i, "ja": 0 if ae < 3 else i % 9, "ae": ae, "tp": [0, 1, 2][ae - 1] if w < 1.0 else [0, 1, 3][ae - 1], "tat": T[i % 5], "tg": [20, 60, 100][i % 3], "bs": 6, "hut": -1, "hf": [0, 4, 6][i % 3]}, w + (0.8 if ae < 3 else 0.0)]))
	await bild("tattoo", koerper, 1.75, 1.0)
	var laengen := []
	for t in [0, 100]:
		laengen.append(range(9).map(func(i): return [{"hut": -2, "ha": i, "hv": t, "bv": t, "bs": i % 7, "bf": 4, "kb": 50 + 25 * (i % 3), "ja": [0, 0, 1][i % 3]}, 0.4]))
		laengen.append(range(9).map(func(i): return [{"hut": [-2, -1, 7][i % 3], "ha": i, "hv": t, "bv": t, "bs": i % 7, "bf": 4, "ob": i, "um": [0, 0, 1][i % 3], "hs": i * 12}, 2.4]))
	await bild("laenge", laengen, 1.75, 1.0)
	var rest := [[], [], [], []]
	for i in 9:
		rest[0].append([{"wb": i - 1}, 0.4])
		rest[1].append([{"ha": i, "narr": true}, 0.4 if i % 2 else 2.4])
		rest[2].append([{"affe": [0, 1, 7, 0, 7, 9, 0, 1, 2][i], "h": [0.45, 0.45, 0.45, 0.44, 0.42, 0.44, 0.45, 0.45, 0.45][i], "s": [1.35, 1.35, 1.35, 0.8, 0.8, 0.8, 1.35, 1.35, 1.35][i]}, 0.4 if i < 6 else 1.7])
		rest[3].append([{"hut": [3, 5, 8][i % 3], "ha": 1 + i % 8, "hs": i * 12, "tat": T[i % 5], "ae": 3, "tp": 2, "tg": 70, "um": 0, "bs": [6, 1, 0][i % 3], "tr": 1}, 0.0])
	await bild("ronny", rest, 1.75, 1.0)


func bild(name: String, reihen: Array, b: float, y: float) -> void:
	welt = Node3D.new()
	sv.add_child(welt)
	var sp: int = reihen[0].size()
	for r in reihen.size():
		for i in sp:
			var e: Array = reihen[r][i]
			var ort := Vector3((i - (sp - 1) / 2.0) * -b, -r * (b if b < 1.4 else 2.1), 0)
			if e[0].has("wb"):
				var wf: Node3D = preload("res://waschfigur.gd").neu(main, welt, preload("res://waschfigur.gd").RONNY.merged({"hut": e[0].wb}, true), ort, e[1])
				wf.schild.visible = false
				continue
			if e[0].has("affe"):
				var f: Dictionary = preload("res://figuren.gd").bauen(main, welt, "affe", ort, e[1], 0, "")
				var h := MeshInstance3D.new()
				h.mesh = main.glb_mesh("res://models/look.glb", "Hut%d" % e[0].affe)
				h.position.y = e[0].h
				h.scale = Vector3.ONE * float(e[0].s)
				f.kopf.add_child(h)
				continue
			var a: Dictionary = main.look.aussehen("", 0, null, e[0])
			if e[0].get("narr", false):
				a["narr"] = true
				a.extra = [{"teil": "Head", "key": "narr", "datei": "res://models/kasduell.glb", "netz": "NarrenHut", "ort": BAU.hut_ort(a)}]
			BAU.bauen(main, welt, a, ort, e[1])
	var h := b if b < 1.4 else 2.1
	sv.size = Vector2i(sp * 210, int(reihen.size() * h / b * 210))
	kam.size = reihen.size() * h
	kam.position = Vector3(0, y - (reihen.size() - 1) * h / 2.0, -8)
	kam.rotation = Vector3(0, PI, 0)
	if b < 1.4:      # nur Köpfe: der Körper darunter gehört nicht ins nächste Feld
		for f in welt.get_children():
			for k in f.get_child(0).get_children():
				if not k.name in ["Head"]:
					k.visible = false
	for i in 4:
		await main.get_tree().process_frame
	await RenderingServer.frame_post_draw
	sv.get_texture().get_image().save_png("user://snap_%s.png" % name)
	print("LOOKBOGEN ", name)
	welt.free()


## --lookbild: das Fenster "Mein Look" und der eigene Arm in der Ich-Sicht
static func posen(m: Node) -> void:
	var lo: Node = m.look
	m.unlocked_zone = 25
	var zieh := func(d: Dictionary): lo.req_aussehen({"tat": "", "ae": 0, "hs": 50, "hw": 50, "hf": 0, "ob_a": 0, "tc": 0, "hut": -1, "kap": 31, "tp": 0}.merged(d, true))
	for e in [["gesicht", 0, {}, ""], ["koerper", 1, {"kb": 83, "kg": 37}, ""], ["kleidung", 2, {"ob_a": L.FREI + 0x1fd0c8}, "ob_a"], ["hut", 3, {"hut": 1, "ha": 2, "hs": 70, "hw": 60}, ""], ["extras", 4, {"tat": "Anker", "tp": 0, "tg": 70, "ae": 1}, ""],
			["ruecken", 4, {"tat": "Axt", "tp": 3, "tg": 80, "ae": 3, "tc": L.FREI + 0xe030a0}, "tc"]]:
		m.shot_posen.append(["look_" + e[0], func():
			m._pose(m._flat(m.CENTER) + Vector3(0, 0, 14), m._flat(m.CENTER), 0.0)
			zieh.call(e[2])
			lo.fenster.tab = e[1]
			lo.fenster.kreis = e[3]
			m.open_overlay("look")
			lo.fenster.winkel = 0.3 if e[0] == "ruecken" else PI - 0.7
			lo.fenster.nah = 1.8 if e[1] == 4 else 1.0
			m._fill_overlay()
			await m.get_tree().create_timer(1.0).timeout
			if e[1] == 4:
				lo.fenster.liste.scroll_vertical = 0 if e[0] == "extras" else 260])
	for e in [["hemd", {}, ""], ["tat", {"tat": "Herz", "ae": 1, "tg": 60}, ""], ["ohne", {"tat": "Blatt", "ae": 2, "tg": 100, "hf": 6}, ""], ["hand", {"tat": "Anker", "ae": 2, "tg": 60}, "kaufen"], ["tragen", {"tat": "Stern", "ae": 1, "tg": 60}, "tragen"],
			["hieb", {"tat": "Herz", "ae": 1, "tg": 60}, "hieb"], ["hieb_hemd", {}, "hieb"], ["knopf", {"tat": "Axt", "ae": 2, "tg": 80}, "knopf"]]:
		m.shot_posen.append(["arm_" + e[0], func():
			m.open_overlay("")
			m._pose(m._flat(m.CENTER) + Vector3(0, 0, 14), m._flat(m.CENTER), 0.0)
			zieh.call(e[1])
			lo._apply(m.local_player)
			var p: Node3D = m.local_player
			p.set_process(e[2] != "hieb")
			p.set_physics_process(e[2] != "hieb")
			if e[2] == "hieb":      # die Axt steckt im Holz, wie in player._viewmodel
				p.view_pivot.rotation = p.vm_dreh + Vector3(-0.95, 0.35, 0.42)
				p.view_pivot.position = p.vm_ort + Vector3(-0.16, 0.05, -0.1)
			m.haende.anim = e[2] if e[2] in ["kaufen", "knopf"] else ""
			m.haende.frei_t = {"kaufen": 0.4, "knopf": 0.15}.get(e[2], -1.0)
			m.carry[m._my_id()] = 3 if e[2] == "tragen" else 0
			await m.get_tree().create_timer(1.0).timeout])
