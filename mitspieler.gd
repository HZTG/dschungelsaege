extends Node
## Update 159: jeder, der je mitgespielt hat, bekommt seinen Platz im Camp.
## - Wand "Unsere Gesichter" am Lagerfeuer-Platz: ein geschnitztes Holzbild von jedem (Hemd, Mütze und Bart wie die Figur). Wer gerade da ist, hat einen Wimpel.
## - Freunde-Hütten an der Südwest-Gasse: der erste Besuch eines Freundes baut ihm eine kleine Hütte. Ist er da, brennt die Laterne und
##   die Tür steht offen. [E] klopft an und sagt, wann er zuletzt da war.
## Daten: main.prog.leute {Name: {sk: Aussehen, bis: Tag, nr: Reihenfolge}}. Der Gastgeber schreibt, sync_prog verteilt.
## Modelle: art/funde.py

const LP := preload("res://lagerplan.gd")
const Figuren := preload("res://figuren.gd")
const PLATZ := AABB(Vector3(-8, 0.1, -3), Vector3(16, 4.2, 6))
const WAND := AABB(Vector3(-2.6, 0.1, -0.6), Vector3(5.2, 4.2, 1.2))
const BILDER := 8
const HUETTEN := 4
const BLAETTERN := 7.0        # s, wenn mehr Leute da waren als Bilder hinpassen
const HOLZ := Color(0.86, 0.62, 0.36)

var main: Node
var fk: Node
var headless := DisplayServer.get_name() == "headless"
var node: Node3D              # Hütten-Reihe
const WAND_G := 0.9          # Update 194: etwas schmaler, damit die Team-Wand in ihr Viertel passt

var wand: Node3D
var bilder: Array = []        # [{n, name, zeile, wimpel, bueste, wer, sk}]
var huetten: Array = []       # [{n, haus, tuer, mat, licht, schild, frei, form, wer}]
var acc := 0.0
var uhr := 0.0
var seite := 0
var sig := ""
var neu_da := {}              # frisch dazugekommen: Bild und Hütte ploppen auf
static var _holz := {}


func leute() -> Dictionary:
	return main.prog.get("leute", {})


## Namen in der Reihenfolge, in der sie dazukamen
func namen() -> Array:
	var l := leute()
	var n := l.keys()
	n.sort_custom(func(a, b): return int(l[a].get("nr", 0)) < int(l[b].get("nr", 0)))
	return n


## Der Erste ist der Besitzer der Welt, die anderen sind Freunde und bekommen eine Hütte
func freunde() -> Array:
	return namen().slice(1)


# ---------------------------------------------------------------- Host

## Trägt jemanden ein. true = zum ersten Mal da
func merken(wer: String, sk: int) -> bool:
	if wer == "":
		return false
	var l := leute()
	var neu := not l.has(wer)
	var tag := Time.get_date_string_from_system()
	if neu and l.is_empty():  # Welt von früher: alle, die in der Rangliste stehen, waren schon da
		l[wer] = {"sk": sk, "bis": tag, "nr": 0}
		for n in main.stats:
			if not str(n).begins_with("_") and n != wer:
				l[n] = {"sk": absi(str(n).hash()) % main.SKINS.size(), "bis": "", "nr": l.size()}
	l[wer] = {"sk": sk, "bis": tag, "nr": int(l[wer].nr) if l.has(wer) else l.size()}
	main.prog["leute"] = l
	return neu


func _host() -> void:
	var neu := []
	var anders := false
	for p in main.players_node.get_children():
		var wer := str(p.get("player_name"))
		if wer == "" or wer == "<null>" or int(p.skin) < 0 or not p.bekannt():
			continue
		var e: Dictionary = leute().get(wer, {})
		if e.is_empty() or int(e.sk) != int(p.skin) or str(e.bis) != Time.get_date_string_from_system():
			anders = true
			if merken(wer, int(p.skin)):
				neu.append(wer)
	if anders:
		main.sync_prog.rpc(main.prog)
	for wer in neu:
		if wer != namen()[0]:
			willkommen.rpc(wer)


@rpc("authority", "call_local", "reliable")
func willkommen(wer: String) -> void:
	neu_da[wer] = true
	main.notify_local("%s gehört jetzt dazu! Sein Bild hängt am Lagerfeuer an der Wand Unsere Gesichter." % wer)


# ---------------------------------------------------------------- Bauen

func bauen() -> void:
	wand = Node3D.new()
	wand.name = "BilderWand"
	main.add_child(wand)
	fk.teil(wand, "funde", "LeuteWand", Vector3.ZERO)
	_schrift(wand, "UNSERE GESICHTER", Vector3(0, 3.32, 0.06), 56, Color(0.35, 0.16, 0.05))
	wand.scale = Vector3.ONE * WAND_G
	fk.kollision(wand, [[Vector3(4.5, 3.4, 0.36), Vector3(0, 1.7, 0.22)]]).scale = Vector3.ONE / WAND_G  # Körper behalten echte Meter
	for i in BILDER:
		var n := Node3D.new()
		n.position = Vector3(1.695 - (i % 4) * 1.13, 2.42 - (i / 4) * 1.32, 0.18)  # von vorn gesehen links oben anfangen
		n.visible = false
		wand.add_child(n)
		fk.teil(n, "funde", "LeuteRahmen", Vector3.ZERO)
		var b := {"n": n, "wer": "", "sk": -1, "bueste": null}
		var zettel := MeshInstance3D.new()  # helles Papier, sonst liest man im Schatten vom Dach nichts
		zettel.mesh = BoxMesh.new()
		zettel.mesh.size = Vector3(0.82, 0.27, 0.02)
		zettel.position = Vector3(0, -0.47, -0.088)
		zettel.material_override = main.schrift.papier()
		n.add_child(zettel)
		b["name"] = _schrift(n, "", Vector3(0, -0.42, -0.1), 32, Color(0.15, 0.07, 0.02))
		b["zeile"] = _schrift(n, "", Vector3(0, -0.55, -0.1), 22, Color(0.2, 0.1, 0.03))
		b["wimpel"] = fk.teil(n, "funde", "LeuteWimpel", Vector3(0.36, 0.44, -0.09))
		for l in [b.name, b.zeile]:
			l.visibility_range_end = 18.0
			l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED if l == b.name else Node.AUTO_TRANSLATE_MODE_INHERIT
		bilder.append(b)
	node = Node3D.new()
	node.name = "FreundeHuetten"
	main.add_child(node)
	for i in HUETTEN:
		var n := Node3D.new()
		n.position = Vector3(5.9 - i * 3.93, 0, -0.9 if i % 2 else -0.3)  # leicht versetzt, keine Kaserne
		node.add_child(n)
		var h := {"n": n, "wer": "-", "sk": -1, "frei": fk.teil(n, "funde", "FreundPlatz", Vector3(0, 0, -1.5)), "haus": Node3D.new()}
		h.haus.visible = false
		n.add_child(h.haus)
		h["frei_text"] = _schrift(h.frei, "Platz für\neinen Freund", Vector3(0, 1.05, -0.105), 24, Color(0.3, 0.16, 0.06))
		fk.teil(h.haus, "funde", "FreundHuette", Vector3.ZERO)
		h["tuer"] = fk.teil(h.haus, "funde", "FreundTuer", Vector3(0.46, 0.2, -1.25), PI)
		h["licht"] = fk.teil(h.haus, "funde", "FreundLicht", Vector3.ZERO)
		h["schild"] = _schrift(h.haus, "", Vector3(0, 2.3, -1.465), 26, Color(0.25, 0.13, 0.04))
		h.schild.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		var k: StaticBody3D = fk.kollision(n, [[Vector3(3.0, 3.4, 2.9), Vector3(0, 1.7, 0)]])
		h["form"] = k.get_child(0)
		h.form.disabled = true
		huetten.append(h)
	_platz()


## Schrift direkt auf dem Holz, ohne Zettel dahinter
func _schrift(n: Node3D, text: String, pos: Vector3, gr: int, farbe: Color) -> Label3D:
	var l: Label3D = fk.schild(n, text, pos, gr, farbe)
	l.set_meta("schrift_frei", true)
	return l


func _platz() -> void:
	main.lager_platz(wand, WAND)
	main.lager_platz(node, PLATZ)


## Alles Holz: Farbe der Figur, halb ins Holz gemischt, mit Maserung
func _holz_stoff(von: Material, sk: int) -> Material:
	var nm := von.resource_name if von else ""
	var s: Dictionary = main.SKINS[sk]
	var c: Color = von.albedo_color if von is BaseMaterial3D else HOLZ
	match nm:
		"Shirt":
			c = (s.a as Color).lerp(s.b, 0.25)
		"Hat":
			c = s.hat
		"Beard", "BeardLight":
			c = s.get("beard", Color(0.42, 0.18, 0.06))
	c = c.lerp(HOLZ, 0.3)
	var key := c.to_html()
	if not _holz.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.albedo_texture = load("res://textures/mix_holz_glatt.png")
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * 0.5
		m.vertex_color_use_as_albedo = true
		m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
		m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		_holz[key] = m
	return _holz[key]


## Geschnitztes Brustbild: Kopf, Schultern und Arme der Figur, flach gedrückt wie ein Relief
func _bueste(parent: Node3D, sk: int, stoff: Material = null) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	var box := AABB()
	for t in ["Torso", "Head", "ArmL", "ArmR"]:
		var mi := MeshInstance3D.new()
		mi.mesh = main.glb_mesh(Figuren.HOLZ, t)
		mi.position = main.glb_pos(Figuren.HOLZ, t)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 45.0
		for i in mi.mesh.get_surface_count():
			mi.set_surface_override_material(i, stoff if stoff else _holz_stoff(mi.mesh.surface_get_material(i), sk))
		n.add_child(mi)
		var b := mi.transform * mi.mesh.get_aabb()
		box = b if box.size == Vector3.ZERO else box.merge(b)
	var g := minf(0.8 / box.size.y, 0.84 / box.size.x)
	n.scale = Vector3(g, g, g * 0.42)
	n.position = Vector3(-box.get_center().x * g, 0.07 - box.get_center().y * g, -0.06 - box.end.z * g * 0.42 + 0.06)
	return n


func _da() -> Dictionary:
	var d := {}
	for p in main.players_node.get_children():
		d[str(p.get("player_name"))] = true
	return d


func _auffrischen() -> void:
	var alle := namen()
	var da := _da()
	var st: Dictionary = main.stats
	for i in BILDER:
		var b: Dictionary = bilder[i]
		var k := seite * BILDER + i
		b.n.visible = true
		if k >= alle.size():  # noch frei: Umriss statt leerer Wand
			if b.sk != -2:
				b.wer = ""
				b.sk = -2
				if b.bueste:
					b.bueste.queue_free()
				b.bueste = _bueste(b.n, 0, fk.umriss())
				var frage := tr("Wer kommt noch?")
				b.name.pixel_size = minf(0.0045, 0.74 / main.font_bold.get_string_size(frage, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x)
				b.name.text = frage
				b.zeile.text = "Hier ist Platz."
				b.wimpel.visible = false
			continue
		var wer: String = alle[k]
		var sk := clampi(int(leute()[wer].get("sk", 0)), 0, main.SKINS.size() - 1)
		if b.wer != wer or b.sk != sk:
			b.wer = wer
			b.sk = sk
			if b.bueste:
				b.bueste.queue_free()
			b.bueste = _bueste(b.n, sk)
			b.name.pixel_size = 0.0045 * minf(1.0, 9.0 / maxf(1.0, wer.length()))
			if neu_da.has(wer) and not headless:
				_plopp(b.n)
		b.name.text = main.SPRACHE.verdecken(wer)
		b.zeile.text = "%s Bäume" % main.fmt(float(st.get(wer, {}).get("baeume", 0)))
		b.wimpel.visible = da.has(wer)
	var fr := freunde()
	for i in HUETTEN:
		var h: Dictionary = huetten[i]
		var wer: String = fr[i] if i < fr.size() else ""
		var zuhause := da.has(wer)
		h.licht.visible = zuhause
		h.schild.text = main.SPRACHE.verdecken(wer)
		h.tuer.rotation.y = PI + (0.95 if zuhause else 0.0)
		if h.wer == wer and (wer == "" or h.sk == int(leute()[wer].sk)):
			continue
		h.wer = wer
		h.frei.visible = wer == ""
		h.haus.visible = wer != ""
		h.form.disabled = wer == ""
		if wer == "":
			continue
		h.sk = int(leute()[wer].sk)
		h.schild.pixel_size = 0.0045 * minf(1.0, 10.0 / maxf(1.0, wer.length()))
		h.tuer.set_surface_override_material(0, fk.mat((main.SKINS[clampi(h.sk, 0, main.SKINS.size() - 1)].a as Color).lerp(HOLZ, 0.15)))
		if neu_da.has(wer) and not headless:
			_plopp(h.haus)
	neu_da.clear()


func _plopp(n: Node3D) -> void:
	n.scale = Vector3(1.0, 0.05, 1.0)
	n.create_tween().tween_property(n, "scale", Vector3.ONE, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	main.chips(n.global_position + Vector3(0, 0.6, -0.4), Color(0.85, 0.68, 0.42), 16)
	main.play_sfx("klopf", n.global_position, -2.0, 1.0)


func _process(delta: float) -> void:
	if node == null or not main.in_game or main.prog.is_empty():
		return
	acc -= delta
	if acc > 0.0:
		return
	acc = 1.0
	uhr += 1.0
	if multiplayer.is_server():
		_host()
	var alle := leute().size()
	seite = int(uhr / BLAETTERN) % maxi(1, ceili(float(alle) / BILDER))
	var s := "%s%s%d%d" % [str(leute()), str(_da().keys()), seite, int(uhr / 30.0)]
	if s != sig:
		sig = s
		_auffrischen()


# ---------------------------------------------------------------- [E] an der Hütte

func target(_pos: Vector3) -> Array:
	if node == null or not node.is_visible_in_tree() or not fk.nah(node, 13.0):
		return []
	for i in HUETTEN:
		var h: Dictionary = huetten[i]
		if h.wer != "" and h.wer != "-" and fk.schaut(h.n.global_transform * Vector3(0, 1.2, -1.35), 4.0, 0.86):
			return ["klopf", i]
	return []


func prompt(t: Array) -> String:
	return "[E] Bei %s anklopfen" % huetten[int(t[1])].wer


func use(t: Array) -> void:
	var h: Dictionary = huetten[int(t[1])]
	main.play_sfx("klopf", h.tuer.global_position, 0.0, 1.2)
	main.notify_local(antwort(h.wer))


func antwort(wer: String) -> String:
	if _da().has(wer):
		return "%s ist heute da und irgendwo unterwegs." % wer
	var bis := str(leute().get(wer, {}).get("bis", "")).split("-")
	return "%s ist gerade nicht da. Zuletzt hier war %s am %s.%s." % [wer, wer, bis[2], bis[1]] if bis.size() == 3 else "%s ist gerade nicht da." % wer


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("leute")
	main.prog.erase("leute")
	main.prog["leute"] = {"Adam": {"sk": 0, "bis": "2026-12-01", "nr": 0}}
	if not merken("Lina", 2) or merken("Lina", 3) or int(leute().Lina.sk) != 3 or freunde() != ["Lina"]:
		f.append("mitspieler merken %s" % str(leute()))
	if not merken("Ole", 1) or namen() != ["Adam", "Lina", "Ole"]:
		f.append("mitspieler reihenfolge %s" % str(namen()))
	leute().Ole.bis = "2026-12-01"
	if not "01.12" in antwort("Ole"):
		f.append("mitspieler antwort " + antwort("Ole"))
	var gast: Node3D = main._spawn_player(78)  # gerade verbunden, sein Name ist noch unterwegs
	_host()
	if leute().has(gast.player_name):
		f.append("mitspieler: Hütte für einen Gast ohne Namen")
	gast.free()
	leute().erase(str(main.local_player.player_name))
	_auffrischen()
	if not huetten[0].haus.visible or huetten[0].form.disabled or huetten[2].haus.visible or not huetten[2].frei.visible or bilder[2].wer == "" or bilder[3].wer != "":
		f.append("mitspieler huetten")
	if alt == null:
		main.prog.erase("leute")
	else:
		main.prog["leute"] = alt
	sig = ""
	_auffrischen()
	return f


func innen_check() -> Array:
	return []


## Kontrollbilder (--u159c)
func posen() -> void:
	pass


func probe() -> void:
	var ich := str(main.local_player.player_name)
	main.prog["leute"] = {ich: {"sk": 0, "bis": "2026-12-23", "nr": 0}, "Lina": {"sk": 1, "bis": "2026-12-20", "nr": 1}, "Ole": {"sk": 2, "bis": "2026-12-11", "nr": 2}, "Mia": {"sk": 3, "bis": "2026-12-22", "nr": 3}}
	sig = ""
