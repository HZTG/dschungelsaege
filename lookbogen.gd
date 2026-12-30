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
	sonne.rotation = Vector3(-0.7, 0.5, 0)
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
		await bild("hut%02d" % (h + 2), reihen, 1.05, 1.68)
	var koerper := []
	for w in [0.35, 2.6]:
		for r in [{}, {"kb": 100, "ks": 100, "kl": 10}]:
			koerper.append(range(12).map(func(i): return [r.merged({"ob": i, "ae": 0, "tat": "Anker", "bs": 6 if i % 2 else 1}), w]))
	await bild("ober_a", koerper, 1.75, 1.0)


func bild(name: String, reihen: Array, b: float, y: float) -> void:
	welt = Node3D.new()
	sv.add_child(welt)
	var sp: int = reihen[0].size()
	for r in reihen.size():
		for i in sp:
			var e: Array = reihen[r][i]
			BAU.bauen(main, welt, main.look.aussehen("", 0, null, e[0]), Vector3((i - (sp - 1) / 2.0) * -b, -r * (b if b < 1.5 else 2.1), 0), e[1])
	var h := b if b < 1.5 else 2.1
	sv.size = Vector2i(sp * 220, int(reihen.size() * h / b * 220))
	kam.size = reihen.size() * h
	kam.position = Vector3(0, y - (reihen.size() - 1) * h / 2.0, -8)
	kam.rotation = Vector3(0, PI, 0)
	if b < 1.5:      # nur Köpfe: der Körper darunter gehört nicht ins nächste Feld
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
