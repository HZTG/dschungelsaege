extends "res://waldding.gd"
## Update 168 "Opas alte Fotos": am Waldweg liegt ein altes Foto. Opa hat es irgendwo im Wald gemacht. Mit [P] geht die Kamera hoch,
## das alte Bild klebt in der Ecke des Suchers und sagt, wie nah man dran ist. Dasselbe Bild noch einmal: Lohn, und an der Stelle
## steht danach ein Rahmen mit Opas Bild. Immer nur ein Foto auf einmal.
## Bilder: textures/opafoto_N.jpg (gemacht mit --waldneu=fotos und art/opafotos.py).
## Stand: prog.wn.fotos {"i": Foto, "p": [x, z], "st": 0 liegt, 1 gesucht, "f": {Foto: Name des Finders}, "ab": prog.wn.t für das nächste}

const LOHN := 18.0
const PAUSE := 20.0 * 60.0
const NAH := 6.0             # so genau muss man stehen
const WINKEL := 0.955        # und schauen (etwa 17 Grad)
## [Zone, Hinweis auf der Rückseite, Satz danach]
const FOTOS := [
	[2, "Zone 2. Beim Ausguck mit dem Fernrohr. Ich habe drei Stunden lang nur Bäume gesehen. Herrlich.", "Hier hat Opa sein Fernrohr ausprobiert."],
	[3, "Zone 3. Am Baum mit den Zetteln. Mein Wunsch hängt ganz oben. Er bleibt geheim.", "Hier hat Opa seinen Wunsch aufgehängt."],
	[4, "Zone 4. Der Riesenbaum mit den roten Pilzen. Ich bin nur einmal gehüpft. Na gut, zwölfmal.", "Hier ist Opa zwölfmal gehüpft."],
	[8, "Zone 8. Vor der wilden Stammrutsche. Danach war meine Hose nass.", "Hier war Opas Hose nass."],
	[14, "Zone 14. Mein altes Sägewerk im Ahornwald. Es war das lauteste weit und breit.", "Hier stand Opa jeden Morgen um fünf."],
	[17, "Zone 17. Der Baum hier flüstert. Ich habe zurückgeflüstert.", "Hier hat Opa mit einem Baum geredet."]]

var liegt: Node3D
var rahmen := {}             # Foto -> Node3D
var _r_xf := {}
var _stellen := {}
var ecke: Control            # Opas Bild im Sucher
var ecke_bild: TextureRect
var ecke_text: Label
var t := 0.0
var neues: ImageTexture      # mein Bild von eben
var fertig_nr := -1


func _s() -> Dictionary:
	return main.prog.get("wn", {}).get(id, {})


func foto(i: int) -> Texture2D:
	var p := "res://textures/opafoto_%d.jpg" % i
	return load(p) if ResourceLoader.exists(p) else null


## Hier stand Opa: [Ort der Kamera, Blickpunkt]
func stelle(i: int) -> Array:
	if not _stellen.has(i):
		_stellen[i] = _stelle(i)
	return _stellen[i]


func _stelle(i: int) -> Array:
	var d: Node = n.d
	match i:
		0:
			var x: Transform3D = d.wald.ausguck.xf(2)
			return [x * Vector3(1.0, 0, -9.5), x * Vector3(0, 3.0, 0)]
		1: return _aus(n.teile.zettel.xf(), Vector3(-2.5, 0, -12.5), 3.2)
		2: return _aus(n.teile.pilze.xf(4), Vector3(-3.5, 0, -11.5), 4.5)
		3: return _aus(d.spaet.dinge[8].xf(), Vector3(-6.0, 0, -18.6), 5.0)
		4: return _aus(d.spaet.dinge[14].xf(), Vector3(1.5, 0, -14.0), 4.0)
	return _aus(d.spaet.dinge[17].xf(), Vector3(0.5, 0, -12.0), 3.6)


func _aus(x: Transform3D, von: Vector3, h: float) -> Array:
	var best := x * von
	for w in [0.0, 0.2, -0.2, 0.4, -0.4, 0.65, -0.65, 0.9, -0.9]:  # im Bogen darum, bis kein Baum im Weg steht
		var p: Vector3 = x * von.rotated(Vector3.UP, w)
		if n._luft(p, 0.0) > 0.7 and n._luft(p.lerp(x.origin, 0.3), 0.0) > 0.5:
			best = p
			break
	return [best, x * Vector3(0, h, 0)]


## Wie gut passt diese Kamera? [Abstand, Blick 0..1]
func passt(i: int, cam: Transform3D) -> Array:
	var s := stelle(i)
	var soll: Vector3 = (s[1] - s[0] - Vector3(0, 1.6, 0)).normalized()
	return [main._flat(cam.origin).distance_to(main._flat(s[0])), soll.dot(-cam.basis.z.normalized())]


func takt(an: bool) -> void:
	if not an:
		return
	if multiplayer.is_server() and not _s().has("i") and float(n.daten().get("t", 0.0)) >= float(fach().get("ab", 0.0)) and not n.main.ereignisse.ruht():
		_hinlegen()
	var s := _s()
	var hier: bool = s.has("i") and int(s.st) == 0
	var x := Transform3D(Basis(), Vector3(s.p[0], 0, s.p[1])) if hier else Transform3D()
	if liegt != null and hier and liegt.global_position.distance_to(x.origin) > 0.5:
		liegt.queue_free()
		liegt = null
	liegt = ort_knoten(liegt, x, hier, _foto_bauen) if hier or liegt else null
	for i in s.get("f", {}):
		rahmen[i] = ort_knoten(rahmen.get(i), _rahmen_xf(int(i)), true, _rahmen_bauen.bind(int(i)))


## Host: das nächste Foto an einen Wegrand legen, möglichst nah bei den Spielern
func _hinlegen() -> void:
	var f: Dictionary = fach().get("f", {})
	var i := -1
	for k in FOTOS.size():
		if i < 0 and not f.has(str(k)) and int(FOTOS[k][0]) <= int(main.unlocked_zone):
			i = k
	if i < 0:
		return
	var pl: Array = main.players_node.get_children()
	var best := Vector3.INF
	var bei_ := INF
	for v in 60:
		var z := clampi(int(main.unlocked_zone) - randi() % 2, 1, main.MAX_ZONE)
		var q: float = lerpf(main.ZR[z - 1] + 6.0, main.ZR[z] - 6.0, randf())
		var a: float = main.trail_angle(randi() % main.TRAILS, q)
		var p: Vector3 = main._at_q(a, q) + Vector3(-sin(a), 0, cos(a)) * (3.2 if randf() < 0.5 else -3.2)
		if main._on_trail(p, 2.0) or not main._on_trail(p, 6.0) or n.d.frei_halten(p) or n._luft(p, 0.7) < 0.0:
			continue
		var weit: float = pl.map(func(e): return main._flat(e.global_position).distance_to(p)).min() if not pl.is_empty() else 0.0
		if weit > 25.0 and weit < bei_:
			best = p
			bei_ = weit
	if not f.is_empty():
		n.main.ereignisse.zuerst("foto:%d" % i)   # wer angefangen hat, soll die Reihe auch fertig bekommen
	if best == Vector3.INF or not n.main.ereignisse.darf("foto:%d" % i):
		return
	fach()["i"] = i
	fach()["p"] = [snappedf(best.x, 0.1), snappedf(best.z, 0.1)]
	fach()["st"] = 0
	n.melden()


# ---------------------------------------------------------------- Welt

func _tafel(eltern: Node3D, i: int, gr: Vector2, xf_: Transform3D, rand: float) -> void:
	if rand > 0.0:
		var bm := BoxMesh.new()
		bm.size = Vector3(gr.x + rand, gr.y + rand, 0.015)
		var pm := StandardMaterial3D.new()
		pm.albedo_color = Color(0.95, 0.9, 0.78)
		bm.material = pm
		var p := MeshInstance3D.new()
		p.mesh = bm
		p.transform = xf_
		eltern.add_child(p)
	var q := QuadMesh.new()
	q.size = gr
	var m := StandardMaterial3D.new()
	m.albedo_texture = foto(i)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.85, 0.85, 0.85)
	q.material = m
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.transform = xf_ * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -0.012))
	mi.visibility_range_end = 60.0
	eltern.add_child(mi)


func _foto_bauen(k: Node3D) -> void:
	teil("FotoStein", k)
	k.rotation.y = randf() * TAU
	_tafel(k, int(_s().i), Vector2(0.72, 0.405), Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0.0, 0.52, -0.42)), 0.09)
	var g := CPUParticles3D.new()  # ab und zu ein Glitzern, damit man es sieht
	g.amount = 5
	g.lifetime = 1.6
	g.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	g.emission_sphere_radius = 0.5
	g.gravity = Vector3(0, 0.3, 0)
	g.position = Vector3(0, 0.7, -0.4)
	var b := BoxMesh.new()
	b.size = Vector3.ONE * 0.05
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.9, 0.55)
	b.material = m
	g.mesh = b
	g.visibility_range_end = 70.0
	k.add_child(g)


## Der Rahmen steht seitlich im Bild, dort wo die meiste Luft ist
func _rahmen_xf(i: int) -> Transform3D:
	if not _r_xf.has(i):
		var s := stelle(i)
		var vor: Vector3 = main._flat(s[1] - s[0]).normalized()
		var quer := vor.cross(Vector3.UP)
		var best := -INF
		for sx in [1.0, -1.0]:
			for ab in [1.0, 2.0, 3.0, 4.5, -0.5, -2.0]:
				for weit in [2.4, 3.2, 4.4, 5.6]:
					var p: Vector3 = s[0] + vor * ab + quer * sx * weit
					var luft: float = minf(n._luft(p, 1.0), 1.5) - (3.0 if main._on_trail(p, 2.6) else 0.0) - absf(ab) * 0.05 - weit * 0.05
					if p.distance_to(main._flat(main.funktionen.zonenleute.ort(int(FOTOS[i][0])).p)) < 5.0:
						luft -= 3.0
					if luft > best:
						best = luft
						_r_xf[i] = Transform3D(Basis.looking_at(main._flat(s[0] - p).normalized()), p)
	return _r_xf[i]


func _rahmen_bauen(k: Node3D, i: int) -> void:
	teil("FotoRahmen", k)
	rohr(0.12, 2.0, k, Vector3(-0.84, 0, 0))
	rohr(0.12, 2.0, k, Vector3(0.84, 0, 0))
	_tafel(k, i, Vector2(1.36, 0.8), Transform3D(Basis(), Vector3(0, 1.45, -0.045)), 0.0)


# ---------------------------------------------------------------- Im Sucher

func bild(delta: float) -> void:
	if headless or main.funktionen == null:
		return
	var ft: Node = main.funktionen.fotos
	var an: bool = da() and ft.oben and _s().has("i") and int(_s().st) == 1
	if ecke:
		ecke.visible = an
	if not an:
		return
	if ecke == null:
		_ecke_bauen(ft.sucher)
	t -= delta
	if t > 0.0:
		return
	t = 0.15
	var i := int(_s().i)
	ecke_bild.texture = foto(i)
	var w := passt(i, _kamera().global_transform)
	var gut: bool = w[0] < NAH and w[1] > WINKEL
	ecke_text.text = "Genau hier! Drück ab!" if gut else ("Hier stand Opa. Dreh dich noch ein bisschen." if w[0] < NAH else ("Fast. Geh noch %d Schritte." % int(w[0]) if w[0] < 25.0 else ("Du bist ganz in der Nähe." if w[0] < 80.0 else "Hier ist es nicht. Opa schreibt: Zone %d." % int(FOTOS[i][0]))))
	ecke_text.add_theme_color_override("font_color", Color(0.55, 1.0, 0.45) if gut else Color(1, 0.96, 0.85))


func _kamera() -> Camera3D:
	var ft: Node = main.funktionen.fotos
	return ft.fcam if ft.frei() else main.local_player.cam


func _ecke_bauen(sucher: Control) -> void:
	ecke = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.95, 0.9, 0.78)
	sb.set_content_margin_all(9)
	sb.content_margin_bottom = 26
	ecke.add_theme_stylebox_override("panel", sb)
	ecke.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ecke.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	ecke.position = Vector2(40, -150)
	ecke.rotation = -0.05
	sucher.add_child(ecke)
	ecke_bild = TextureRect.new()
	ecke_bild.custom_minimum_size = Vector2(304, 171)
	ecke_bild.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ecke_bild.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ecke.add_child(ecke_bild)
	ecke_text = Label.new()
	ecke_text.add_theme_font_override("font", main.font_bold)
	ecke_text.add_theme_font_size_override("font_size", 20)
	ecke_text.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	ecke_text.add_theme_constant_override("outline_size", 8)
	ecke_text.custom_minimum_size = Vector2(322, 0)
	ecke_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ecke_text.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	ecke_text.position = Vector2(48, 66)
	ecke_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sucher.add_child(ecke_text)
	ecke.visibility_changed.connect(func(): ecke_text.visible = ecke.visible)


## fotos._ausloesen: ein neues Bild ist da
func geknipst(img: Image) -> void:
	if not da() or not _s().has("i") or int(_s().st) != 1:
		return
	var w := passt(int(_s().i), _kamera().global_transform)
	if w[0] < NAH and w[1] > WINKEL:
		neues = ImageTexture.create_from_image(img)
		fertig_nr = int(_s().i)
		will("bild", fertig_nr)


# ---------------------------------------------------------------- [E], Host

func target() -> Array:
	if liegt and n.d.schaut(liegt.global_position + Vector3(0, 0.45, 0), 3.4, 0.78):
		return [-1]
	for i in rahmen:
		if rahmen[i] and n.d.schaut(rahmen[i].global_position + Vector3(0, 1.4, 0), 3.4, 0.86):
			return [int(i)]
	return []


func prompt(tt: Array) -> String:
	return "[E] Altes Foto aufheben" if tt[0] < 0 else "[E] Opas Foto ansehen"


func use(tt: Array) -> void:
	if tt[0] < 0:
		will("heben")
	else:
		fertig_nr = tt[0]
		neues = null
		main.open_overlay("wn_fotos")


func bitte(s: int, was: String, i: int) -> void:
	var f := _s()
	if not f.has("i"):
		return
	if was == "heben" and int(f.st) == 0 and bei(s, Vector3(f.p[0], 0, f.p[1]), 5.0):
		fach()["st"] = 1
		n.melden()
		alle("heben", [s])
	elif was == "bild" and int(f.st) == 1 and i == int(f.i) and bei(s, stelle(i)[0], NAH + 5.0):
		if not fach().has("f"):
			fach()["f"] = {}
		fach().f[str(i)] = str(main._pname(s))
		fach().erase("i")
		fach()["ab"] = float(n.daten().get("t", 0.0)) + PAUSE
		main.notify.rpc("%s hat Opas Foto nachgemacht! +%s Geld. %d von %d Fotos sind geschafft." % [main._pname(s), main.fmt(n.lohn(LOHN)), fach().f.size(), FOTOS.size()])
		n.melden()
		alle("bild", [s, i])


func fx(was: String, dat: Array) -> void:
	if headless:
		return
	if dat[0] != main._my_id():
		if was == "heben":
			main.notify_local("Dein Team hat ein altes Foto gefunden. Mit [P] siehst du es in der Ecke der Kamera.")
		return
	if was == "bild":
		main.play_fanfare()
		await get_tree().create_timer(1.4).timeout  # erst Blitz und Kamera, dann das Fenster
	else:
		fertig_nr = -1
	main.open_overlay("wn_fotos")


func fenster(ob: Node) -> void:
	var gs: Node = main.guistil
	var i := fertig_nr if fertig_nr >= 0 else int(_s().get("i", 0))
	main.overlay_title.text = "OPAS ALTES FOTO" if fertig_nr < 0 else "DAMALS UND HEUTE"
	var reihe := HBoxContainer.new()
	reihe.alignment = BoxContainer.ALIGNMENT_CENTER
	reihe.add_theme_constant_override("separation", 16)
	ob.add_child(reihe)
	for tx in ([foto(i), neues] if fertig_nr >= 0 and neues else [foto(i)]):
		var r := TextureRect.new()
		r.texture = tx
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.custom_minimum_size = Vector2(330, 186) if fertig_nr >= 0 and neues else Vector2(420, 236)
		reihe.add_child(r)
	if fertig_nr >= 0:
		gs.kachel(ob, "opa", gs.GOLD, "Dasselbe Bild, viele Jahre später", FOTOS[i][2], [])
	else:
		gs.kachel(ob, "opa", gs.GOLD, "Hinten steht in Opas Schrift:", FOTOS[i][1], [])
		gs.kachel(ob, "f_foto" if main.icon_tex("f_foto") else "", gs.GOLD, "", "Geh an diese Stelle und nimm mit [P] die Kamera hoch. Das alte Foto hilft dir in der Ecke." if not main.mobile else "Geh an diese Stelle und nimm die Kamera hoch. Das alte Foto hilft dir in der Ecke.", [])


func spuerbar() -> Array:
	return [Vector3(_s().p[0], 0, _s().p[1])] if da() and _s().has("i") and int(_s().st) == 0 else []


func selbsttest() -> Array:
	var f := []
	for i in FOTOS.size():
		var s := stelle(i)
		if foto(i) == null:
			f.append("fotos bild %d fehlt" % i)
		if main.zone_at(s[1]) != int(FOTOS[i][0]):
			f.append("fotos zone %d ist %d" % [i, main.zone_at(s[1])])
		if n._luft(s[0], 0.0) < 0.3:
			f.append("fotos stelle %d im Baum" % i)
		var cam := Transform3D(Basis.looking_at(s[1] - s[0] - Vector3(0, 1.6, 0)), s[0] + Vector3(0, 1.6, 0))
		var gut := passt(i, cam)
		var weg := passt(i, cam.rotated_local(Vector3.UP, 0.6))
		if gut[0] > 0.1 or gut[1] < 0.999 or weg[1] > WINKEL:
			f.append("fotos passt %d" % i)
		if n._luft(_rahmen_xf(i).origin, 0.9) < 0.0:
			f.append("fotos rahmen %d eng" % i)
		if main._on_trail(_rahmen_xf(i).origin, 1.0):
			f.append("fotos rahmen %d auf dem Weg" % i)
	for v in 5:  # der Platz wird gewürfelt, im Spiel gibt es auch immer wieder einen neuen Versuch
		if not _s().has("i"):
			_hinlegen()
	if not _s().has("i"):
		f.append("fotos liegt nicht")
		return f
	var alt: Vector3 = ich()
	main.local_player.global_position = Vector3(_s().p[0], 0.5, _s().p[1])
	bitte(1, "bild", int(_s().i))
	if _s().has("f"):
		f.append("fotos ohne Aufheben")
	bitte(1, "heben", 0)
	main.local_player.global_position = stelle(int(_s().i))[0]
	var g0: float = main.money
	bitte(1, "bild", int(_s().i))
	if main.money <= g0 or _s().get("f", {}).size() != 1 or _s().has("i") or float(_s().ab) <= float(n.daten().t):
		f.append("fotos lohn")
	main.local_player.global_position = alt
	return f


func bilder() -> Array:
	var a := []
	for i in FOTOS.size():  # Rohbilder für art/opafotos.py: Opa steht selbst mit im Bild
		a.append(["roh%d" % i, func():
			main.day_time = 0.42
			main.ui_root.visible = false
			var s := stelle(i)
			main.build_all_near(s[1])
			main._pose(s[0], s[1], 0.0)
			main.zonen.sofort(s[1])
			await get_tree().create_timer(4.0).timeout
			var vor: Vector3 = main._flat(s[1] - s[0]).normalized()
			main.anfang._opa_da(s[0] + vor * 4.2 + vor.cross(Vector3.UP) * (-1.9 if i == 1 else 1.5), atan2(vor.x, vor.z) + 0.25)
			main._pose(s[0], s[1], atan2(s[1].y - s[0].y - 1.6, main._flat(s[1] - s[0]).length()))
			main.haende.set_process(false)  # Axt und Hände weg
			main.local_player.view_pivot.visible = false])
	a.append(["liegt", func():
		main.ui_root.visible = true
		main.haende.set_process(true)
		main.local_player.view_pivot.visible = true
		main.anfang.opa.n.visible = false
		fach()["f"] = {"1": "Adrian"}
		fach().erase("i")
		_hinlegen()
		var p := Vector3(_s().p[0], 0, _s().p[1])
		main._pose(p + Vector3(0.3, 0, -2.0), p, -0.5)
		await get_tree().create_timer(1.5).timeout
		if liegt:
			liegt.rotation.y = 0.0])
	a.append(["fund", func():
		fertig_nr = -1
		main.open_overlay("wn_fotos")])
	a.append(["rahmen", func():
		var x := _rahmen_xf(1)
		main._pose(x * Vector3(0.6, 0, -3.4), x * Vector3(-0.8, 0, 0), 0.02)
		await get_tree().create_timer(3.0).timeout])
	a.append(["sucher", func():
		fach()["i"] = 1
		fach()["st"] = 1
		var s := stelle(1)
		main._pose(s[0] + Vector3(0.5, 0, 0.4), s[1], 0.08)
		await get_tree().create_timer(1.0).timeout
		main.funktionen.fotos._hoch(true)
		await get_tree().create_timer(1.0).timeout])
	return a
