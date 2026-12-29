extends "res://nacht217.gd"
## Runde 217 (i6) Polarlicht: in manchen Nächten hängt ein leuchtender Vorhang am Himmel. An drei Stellen nacheinander reicht er bis auf den Boden.
## Wer sich hineinstellt, lässt dort etwas wachsen (zu viert geht es schneller): Himmelsgemüse, sechs Sorten, jede mit eigenem Quatsch.
## Wer alle sechs kennt, bekommt es ab dann in Riesengröße. Der Himmel ist EIN Netz ohne Licht, der Fuß ein zweites.
## st: o, l (drei Orte), k (welcher), ph (licht, reif, ende), w (0..1 gewachsen), art, gr (Größe). Gefunden: prog.wald216.nacht.himmel (Bits)

const WUCHS_S := 11.0
const FUSS_R := 3.4
## Netz, Name, was es sagt oder tut, wenn man es pflückt
const SORTEN := [
	["PoBirne", "Glühbirne", "Eine echte Glühbirne! Ganz ohne Kabel. Opa sucht seit Jahren genau so eine.", "Ich leuchte. Und du so?"],
	["PoKohl", "Wolkenkohl", "Wolkenkohl ist so leicht, dass er euch mitnimmt. Festhalten!", "Ich bin gar nicht schwer. Ich habe nur dicke Blätter."],
	["PoRuebe", "Singrübe", "Die Singrübe übt seit hundert Jahren dasselbe Lied. Man hört es.", "LA LA LAAAA! Noch mal von vorn?"],
	["PoGurke", "Raketengurke", "Bitte zurücktreten! Die Gurke will zu ihren Verwandten auf dem Mars.", "Zehn, neun, acht ... was kommt nach acht?"],
	["PoErbse", "Kichererbse", "Jetzt wisst ihr, warum die Kichererbse so heißt.", "Hihihi! Nicht kitzeln! Hihi! Ich platze!"],
	["PoMelone", "Regenbogen-Melone", "Beim Pflücken ist der Regenbogen herausgefallen. Das macht sie immer.", "Vorsicht, ich bin randvoll mit Farben."]]
const VORHANG := "shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float da = 0.0;
uniform vec3 unten : source_color = vec3(0.25, 1.0, 0.5);
uniform vec3 oben : source_color = vec3(0.6, 0.3, 1.0);
uniform float wehen = 5.0;
varying float hell;
void vertex() {
	float t = TIME * 0.35;
	float a = UV.x * 9.0 + UV2.x * 2.1;
	VERTEX += vec3(sin(a + t), 0.0, cos(a * 0.8 - t * 1.2)) * wehen * (0.5 + 0.5 * UV.y);
	hell = 0.55 + 0.45 * sin(UV.x * 17.0 - TIME * 0.6 + UV2.x * 3.0);
}
void fragment() {
	float strich = 0.72 + 0.28 * sin(UV.x * 210.0 + sin(UV.x * 37.0 + TIME * 0.7) * 5.0);
	float hoch = smoothstep(0.0, 0.07, UV.y) * pow(1.0 - UV.y, 1.5);
	float rand = UV2.y > 0.5 ? 1.0 : smoothstep(0.0, 0.16, UV.x) * smoothstep(1.0, 0.84, UV.x);
	ALBEDO = mix(unten, oben, smoothstep(0.08, 0.75, UV.y));
	ALPHA = hoch * strich * rand * hell * da;
}"

var himmel: MeshInstance3D
var himmel_da := 0.0
var schau_t := 6.0
var dabei := {}              # Host: wer mitgeholfen hat


func _init() -> void:
	titel_n = "Polarlicht!"
	satz_n = "Der Himmel tanzt! Wo das Licht den Boden berührt, wächst etwas. Lauft hin und stellt euch hinein!"
	farbe = Color(0.35, 1.0, 0.6)
	ruf = ["sz_stern", 0.7]
	radius_n = 2.6
	eigen_strahl = true


func hier() -> Vector3:
	return st.l[clampi(int(st.k), 0, st.l.size() - 1)] if st.has("l") else o_()


func mitte() -> Vector3:
	return hier()


func anfang(o: Vector3) -> Dictionary:
	var l := PackedVector3Array([o])
	for k in 2:
		var q := buehne(l[k], 14.0, 26.0, 2.2)
		l.append(q if q != Vector3.INF else l[k])
	dabei.clear()
	return {"o": o, "l": l, "k": 0, "ph": "licht", "w": 0.0, "art": _sorte([]), "gr": 1.0 if _alle() < 63 else 1.9, "neu": 0}


func _alle() -> int:
	return int(stand("nacht").get("himmel", 0))


## Zwei von drei Mal eine, die noch fehlt
func _sorte(nicht: Array) -> int:
	var l := range(6).filter(func(i): return not i in nicht)
	var neu := l.filter(func(i): return not _alle() >> i & 1)
	return (neu if not neu.is_empty() and randf() < 0.67 else l).pick_random()


# ---------------------------------------------------------------- Host

func host_takt(delta: float) -> void:
	match str(st.ph):
		"licht":
			var l := leute(hier(), FUSS_R)
			if l.is_empty():
				return
			for p in l:
				dabei[p.peer_id] = true
			var alt := float(st.w)
			st.w = minf(1.0, alt + delta / WUCHS_S * (1.0 + 0.6 * (l.size() - 1)))
			if floori(alt * 20.0) != floori(st.w * 20.0):
				_wuchs.rpc(float(st.w))
			if st.w >= 1.0:
				setze({"ph": "reif", "w": 1.0})
				fx.rpc("reif", [])
		"ende":
			if t_ > 14.0:
				schluss()


@rpc("authority", "call_remote", "unreliable_ordered")
func _wuchs(w: float) -> void:
	if laeuft():
		st["w"] = w


func wunsch(s: int, was: String, _i: int) -> void:
	if was != "ernte" or st.ph != "reif" or t_ < 0.8 or main._flat(main._player(s).global_position).distance_to(hier()) > 5.0:
		return
	dabei[s] = true
	var a := int(st.art)
	var neu: bool = not _alle() >> a & 1
	merke("nacht", "himmel", _alle() | 1 << a)
	fx.rpc("ernte", [a, hier(), neu, _anzahl()])
	var k := int(st.k) + 1
	if k < st.l.size():
		setze({"k": k, "ph": "licht", "w": 0.0, "art": _sorte([a])})
	else:
		setze({"ph": "ende"})
		var wer := dabei.keys()
		geschafft(wer, 7.0, "honig", 1, "Das Polarlicht hat euch beschenkt.")
		if _anzahl() == 6 and int(stand("nacht").get("himmel_voll", 0)) == 0:
			merke("nacht", "himmel_voll", 1)
			fx.rpc("voll", [])
			for p in wer:
				lohn(int(p), "nacht_voll", 1, 25.0, "goldpilz", 1, "Alle sechs Sorten Himmelsgemüse! Das hat noch niemand geschafft.")


func _anzahl() -> int:
	return range(6).filter(func(i): return _alle() >> i & 1).size()


# ---------------------------------------------------------------- Alle

func neuer_stand(d: Dictionary) -> void:
	strahl_an = st.get("ph", "") != "ende"
	if d.has("k") and not bau.is_empty() and bau.has("fuss"):
		_pflanze()
	if d.has("k") and int(d.k) > 0 and not headless and ich_ab(hier()) < 90.0 and fk.wegvogel.ziel == Vector3.INF:
		fk.wegvogel.zeig(hier())


func _stoff(unten: Color, oben: Color, wehen: float) -> ShaderMaterial:
	var s := ShaderMaterial.new()
	s.shader = Shader.new()
	s.shader.code = VORHANG
	s.set_shader_parameter("unten", unten)
	s.set_shader_parameter("oben", oben)
	s.set_shader_parameter("wehen", wehen)
	return s


## Bänder aus senkrechten Streifen: [[Punkte], Höhe, Nummer, geschlossen]
func _baender(l: Array) -> ArrayMesh:
	var sf := SurfaceTool.new()
	sf.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in l:
		var n: int = b[0].size() - 1
		for i in n:
			for e in [[i, 0], [i + 1, 0], [i + 1, 1], [i, 0], [i + 1, 1], [i, 1]]:
				sf.set_uv(Vector2(float(e[0]) / n, e[1]))
				sf.set_uv2(Vector2(b[2], b[3]))
				sf.add_vertex(b[0][e[0]] + Vector3(0, float(b[1]) * e[1], 0))
	return sf.commit()


func _himmel_bauen() -> void:
	var l := []
	for k in 3:
		var p := PackedVector3Array()
		for i in 41:
			var u := i / 40.0 * 2.0 - 1.0
			p.append(Vector3(u * 230.0, 62.0 + 14.0 * k + 24.0 * u * u, -26.0 + 34.0 * k + sin(u * 5.0 + k * 1.7) * 26.0))
		l.append([p, 70.0 + 16.0 * k, k, 0.0])
	himmel = MeshInstance3D.new()
	himmel.mesh = _baender(l)
	himmel.material_override = _stoff(Color(0.2, 1.0, 0.5), Color(0.55, 0.3, 1.0), 9.0)
	himmel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	himmel.custom_aabb = AABB(Vector3(-250, 40, -100), Vector3(500, 180, 220))
	main.add_child(himmel)


## Der Himmel gehört allen, auch wer weit weg ist soll ihn sehen
func _process(delta: float) -> void:
	super(delta)
	if headless or main == null or not main.in_game or main.local_player == null or not laeuft() and himmel == null:
		return
	himmel_da = move_toward(himmel_da, 1.0 if laeuft() else 0.0, delta / 5.0)
	if himmel == null:
		_himmel_bauen()
	if himmel_da <= 0.0:
		himmel.queue_free()
		himmel = null
		return
	if laeuft():
		himmel.position = himmel.position.lerp(Vector3(hier().x, 0, hier().z), minf(1.0, delta * 0.4)) if himmel.position != Vector3.ZERO else Vector3(hier().x, 0, hier().z)
	himmel.visible = main.local_player.global_position.y > -20.0 and main.cave_of(main.local_player.global_position) < 0
	himmel.material_override.set_shader_parameter("da", himmel_da * (0.55 + (0.35 if st.get("ph", "") == "ende" else 0.0)))


func aufbau() -> void:
	bau.n.position = Vector3.ZERO
	var p := PackedVector3Array()
	for i in 25:
		p.append(Vector3(cos(i * TAU / 24.0) * FUSS_R, 0, sin(i * TAU / 24.0) * FUSS_R))
	var f := MeshInstance3D.new()
	f.mesh = _baender([[p, 74.0, 1, 1.0]])
	f.material_override = _stoff(Color(0.25, 1.0, 0.55), Color(0.5, 0.35, 1.0), 0.35)
	f.material_override.set_shader_parameter("da", 0.6)
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bau.n.add_child(f)
	f.position = hier()
	bau["fuss"] = f
	var ring := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = FUSS_R - 0.12
	t.outer_radius = FUSS_R + 0.12
	t.rings = 24
	t.ring_segments = 4
	ring.mesh = t
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.45, 1.0, 0.65)
	ring.material_override = m
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.scale.y = 0.35
	ring.position.y = 0.04
	f.add_child(ring)
	bau["lose"] = []
	_pflanze()


func _pflanze() -> void:
	if bau.has("pf") and is_instance_valid(bau.pf):
		bau.pf.queue_free()
	var n := Node3D.new()
	bau.n.add_child(n)
	n.position = hier()
	bau["pf"] = n
	bau["kn"] = teil("PoKnospe", n)
	bau["gem"] = teil(SORTEN[int(st.art)][0], n)
	bau.gesagt.erase("pf")
	bau["ton"] = 0


func bewegen(delta: float) -> void:
	var f: Node3D = bau.fuss
	var ende: bool = st.ph == "ende"
	f.position = f.position.lerp(hier(), minf(1.0, delta * 1.6))
	f.visible = not ende
	var drin: bool = st.ph == "licht" and leute(hier(), FUSS_R).size() > 0
	f.material_override.set_shader_parameter("da", 0.62 + (0.3 + 0.12 * sin(uhr * 6.0) if drin else 0.0))
	var w := float(st.w)
	var n: Node3D = bau.pf
	n.visible = not ende
	bau.kn.visible = st.ph == "licht"
	bau.gem.visible = st.ph == "reif"
	bau.kn.scale = Vector3.ONE * (0.35 + 0.95 * w) * lerpf(1.0, float(st.gr), w)
	bau.kn.rotation = Vector3(0, uhr * (0.3 + 2.0 * w), sin(uhr * (5.0 + 14.0 * w)) * 0.09 * (1.0 if drin else 0.15))
	if drin and int(w * 8.0) > int(bau.ton):
		bau.ton = int(w * 8.0)
		ton("marimba", hier(), -4.0, 0.7 + 0.1 * bau.ton)
		main.chips(hier() + Vector3(0, 0.6 + w, 0), farbe, 8)
	if st.ph == "reif":
		_lebt(bau.gem, int(st.art), uhr)
		schau_t -= delta
		if schau_t <= 0.0 and ich_ab(hier()) < 16.0:
			schau_t = randf_range(6.0, 9.0)
			spricht("pf", n, 2.2 * float(st.gr), SORTEN[int(st.art)][3], 3.6)
			if int(st.art) == 2:
				for i in 5:
					in_sek(i * 0.22, func(): ton("marimba", hier(), 0.0, [1.0, 1.12, 1.26, 1.5, 0.94][i]))
			elif int(st.art) == 4:
				ton("kicher", hier(), 0.0, 1.7)
	for x in bau.lose.duplicate():
		x.t += delta
		if not _flieg(x, delta):
			x.n.queue_free()
			bau.lose.erase(x)


## So steht es da: jede Sorte zappelt anders
func _lebt(g: Node3D, a: int, z: float) -> void:
	var gr := float(st.gr)
	g.scale = Vector3.ONE * gr
	g.rotation = Vector3.ZERO
	g.position = Vector3.ZERO
	match a:
		0:
			g.rotation.z = sin(z * 2.0) * 0.12
		1:
			g.position.y = 0.45 + 0.3 * sin(z * 1.4)
			g.rotation.y = z * 0.5
		2:
			g.scale = Vector3(1.0 - 0.08 * sin(z * 8.0), 1.0 + 0.1 * sin(z * 8.0), 1.0 - 0.08 * sin(z * 8.0)) * gr
		3:
			g.position.x = sin(z * 40.0) * 0.03
		4:
			g.position.y = absf(sin(z * 7.0)) * 0.3
			g.rotation.z = sin(z * 7.0) * 0.3
		5:
			g.rotation.y = z * 1.6


## Nach dem Pflücken. false = fertig
func _flieg(x: Dictionary, delta: float) -> bool:
	var n: Node3D = x.n
	var t: float = x.t
	match int(x.a):
		0:     # leuchtet auf und regnet goldene Funken
			n.position.y = minf(t * 2.4, 5.0)
			n.scale = Vector3.ONE * (1.0 + 0.2 * sin(t * 9.0)) * float(x.g)
			if randf() < delta * 14.0:
				main.chips(n.position + Vector3(0, 0.8, 0), Color(1.0, 0.85, 0.35), 5)
			return t < 7.0
		1:     # schwebt davon
			n.position += Vector3(sin(t) * 0.6, 1.5, 0) * delta
			n.rotation.y += delta
			return t < 9.0
		2:     # verbeugt sich
			n.rotation.x = -0.7 * absf(sin(t * 2.0))
			return t < 5.0
		3:     # zündet, steigt, platzt, und fällt als Scheibe herunter
			if t < 1.3:
				n.position.x = x.o.x + sin(t * 60.0) * 0.05
				if randf() < delta * 20.0:
					main.chips(n.position, Color(1.0, 0.6, 0.2), 4)
				return true
			n.position.y += delta * (t - 1.2) * 34.0
			if randf() < delta * 30.0:
				main.chips(n.position, Color(0.5, 1.0, 0.4), 3)
			if t > 3.0:
				ton("feuerwerk", n.position, 6.0)
				for i in 4:
					main.confetti_at(n.position + Vector3(randf_range(-2, 2), randf_range(-2, 1), randf_range(-2, 2)))
				return false
		4:     # hüpft kichernd im Kreis davon
			n.position = x.o + Vector3(sin(t * 2.0 + x.i * 2.1) * (0.6 + t), absf(sin(t * 7.0 + x.i)) * 1.1, cos(t * 2.0 + x.i * 2.1) * (0.6 + t))
			n.rotation.z = sin(t * 9.0) * 0.4
			return t < 5.5
		5:     # Regenbogen wächst aus der Melone
			n.scale = Vector3.ONE * minf(1.0, t * 0.8) * (1.0 if t < 11.0 else maxf(0.01, 12.0 - t))
			return t < 12.0
	return true


func _regenbogen(o: Vector3) -> Node3D:
	var sf := SurfaceTool.new()
	sf.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in 6:
		var c := Color.from_hsv(s * 0.145, 0.75, 1.0)
		var r := 7.4 - s * 0.32
		for i in 28:
			var w0 := i * PI / 28.0
			var w1 := (i + 1) * PI / 28.0
			for e in [[w0, r], [w1, r], [w1, r - 0.32], [w0, r], [w1, r - 0.32], [w0, r - 0.32]]:
				sf.set_color(c)
				sf.add_vertex(Vector3(cos(e[0]) * e[1], sin(e[0]) * e[1], 0))
	var mi := MeshInstance3D.new()
	mi.mesh = sf.commit()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1, 1, 1, 0.6)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bau.n.add_child(mi)
	mi.position = o
	var zu: Vector3 = main.local_player.global_position - o
	mi.rotation.y = atan2(zu.x, zu.z)
	return mi


func _los(a: int, o: Vector3) -> void:
	for i in (3 if a == 4 else 1):
		var n: Node3D
		if a == 5:
			n = _regenbogen(o)
		else:
			n = Node3D.new()
			bau.n.add_child(n)
			n.position = o
			teil(SORTEN[a][0], n, Vector3.ZERO, 0.0, float(st.gr) * (0.55 if a == 4 else 1.0))
		bau.lose.append({"n": n, "a": a, "t": 0.0, "o": o, "i": i, "g": 1.0})


func passiert(was: String, d: Array) -> void:
	if headless:
		return
	match was:
		"reif":
			ton("sz_stern", hier(), 2.0)
			ton("plumps", hier(), 0.0, 1.4)
			main.confetti_at(hier() + Vector3(0, 1.5, 0))
			fk.nachtglut.welle(hier(), 1.4)
			schau_t = 1.2
		"ernte":
			if bau.is_empty() or ich_ab(d[1]) > 45.0:
				return
			var a := int(d[0])
			_los(a, d[1])
			main.notify_local(main.tr("%s! %s") % [main.tr(SORTEN[a][1]), main.tr(SORTEN[a][2])])
			if d[2]:
				main.notify_local(main.tr("Neue Sorte Himmelsgemüse: %d von 6.") % int(d[3]))
			fk.nachtglut.welle(d[1], 1.0)
			match a:
				0: ton("sz_stern", d[1], 2.0, 1.4)
				1:
					ton("huiii", d[1], 0.0)
					if ich_ab(d[1]) < 6.0:       # hebt alle hoch, die daneben stehen
						main.local_player.velocity.y = 12.0
				2:
					for i in 8:
						in_sek(i * 0.2, func(): ton("marimba", d[1], 2.0, [1.0, 1.26, 1.5, 1.26, 1.0, 1.26, 1.5, 2.0][i]))
				3: ton("rakete", d[1], 4.0)
				4: ton("kicher", d[1], 2.0, 1.6)
				5: ton("sz_stern", d[1], 2.0, 0.9)
		"voll":
			main.show_banner(main.tr("Alles Himmelsgemüse gefunden!"), main.tr("Ab jetzt wächst es im Polarlicht riesengroß."))


func target(_p: Vector3) -> Array:
	return ["ernte", 0] if not bau.is_empty() and st.get("ph", "") == "reif" and fk.schaut(hier() + Vector3(0, 0.8, 0), 4.4, 0.55) else []


func prompt(_t: Array) -> String:
	return main.tr("[E] %s pflücken") % main.tr(SORTEN[int(st.art)][1])


func use(_t: Array) -> void:
	req.rpc_id(1, "ernte", 0)


# ---------------------------------------------------------------- Prüfen

func spielprobe() -> Array:
	var f := []
	var lp = main.local_player
	for k in 3:
		lp.global_position = hier() + Vector3(12, 0.2, 0)
		host_takt(5.0)
		if float(st.w) > 0.0:
			f.append("polarlicht: wächst ohne euch")
		lp.global_position = hier() + Vector3(1, 0.2, 0)
		wunsch(1, "ernte", 0)
		if int(st.k) != k:
			f.append("polarlicht: unreif gepflückt")
		for i in 15:
			host_takt(1.0)
		if st.ph != "reif":
			return f + ["polarlicht: reift nicht %s" % [st]]
		t_ = 2.0
		wunsch(1, "ernte", 0)
	if st.ph != "ende" or _anzahl() < 2 or int(stand("nacht").polarlicht) != 2:
		f.append("polarlicht: Ende %s %s" % [st, stand("nacht")])
	return f


func posen() -> void:
	bild_vor("polar_1", func():
		main._pose(hier() + (main.CENTER - hier()).normalized() * 34.0, hier(), 0.34)
		await get_tree().create_timer(5.5).timeout)
	bild_vor("polar_2", func():
		st.w = 0.7
		main._pose(hier() + Vector3(0.6, 0, 3.1), hier(), -0.08)
		await get_tree().create_timer(1.6).timeout)
	for a in 6:
		bild_vor("polar_s%d" % a, func():
			setze({"ph": "reif", "w": 1.0, "art": a, "k": 0})
			main._pose(hier() + Vector3(1.0, 0, 4.6), hier(), 0.02)
			schau_t = 0.4
			await get_tree().create_timer(1.6).timeout)
	bild_vor("polar_bogen", func():
		setze({"ph": "reif", "art": 5, "k": 0})
		main._pose(hier() + Vector3(1.0, 0, 13.0), hier(), 0.16)
		await get_tree().create_timer(1.0).timeout
		passiert("ernte", [5, hier(), true, 4])
		await get_tree().create_timer(2.4).timeout)
