extends "res://spaet_ding.gd"
## vv-mitte, Zone 3: Klapper-Klaus. Das Gerippe eines Sauriers steht zwischen den Farnen, und seine acht Rippen sind ein Xylofon.
## [E] schlägt die Rippe an, auf die man schaut. Auf der Tafel steht jeden Camp-Tag ein anderes Volkslied, die nächste Rippe leuchtet.
## Ist das Lied fertig, tanzt Klaus dazu und spielt es selbst noch einmal. Wer frei klimpert, macht nichts kaputt: falsche Töne zählen einfach nicht.
## Sein Kopf dreht sich nur, wenn man gerade nicht hinschaut. Der Host zählt die Töne, alles andere rechnet jeder Rechner selbst.

const KGLB := "res://models/klapperklaus.glb"
const FARBEN := [Color(0.85, 0.26, 0.23), Color(0.94, 0.49, 0.16), Color(0.95, 0.76, 0.18), Color(0.42, 0.7, 0.25), Color(0.18, 0.65, 0.55), Color(0.18, 0.53, 0.78), Color(0.42, 0.34, 0.75), Color(0.83, 0.33, 0.6)]
const HALB := [0, 2, 4, 5, 7, 9, 11, 12]      # c d e f g a h c
const ABST := 0.74                            # wie in art/klapperklaus.py
const HUEFTE := 3.3
const VOR := 1.0                              # Klaus steht etwas nach vorn, sein Schwanz ist lang
const TAFEL := Vector3(-5.4, 0, -2.9)
const SCHLAG := 0.27                          # Sekunden je Achtel beim Tanzen
const TANZ_AUS := 2.5
## Titel, Töne (0 = tiefes c), Länge in Achteln. Alles alte Volkslieder und Beethoven, frei für alle
const LIEDER := [
	["Hänschen klein", [4, 2, 2, 3, 1, 1, 0, 1, 2, 3, 4, 4, 4], [2, 2, 4, 2, 2, 4, 2, 2, 2, 2, 2, 2, 4]],
	["Alle meine Entchen", [0, 1, 2, 3, 4, 4, 5, 5, 5, 5, 4], [2, 2, 2, 2, 4, 4, 2, 2, 2, 2, 6]],
	["Bruder Jakob", [0, 1, 2, 0, 0, 1, 2, 0, 2, 3, 4, 2, 3, 4], [2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 4, 2, 2, 4]],
	["Freude, schöner Götterfunken", [2, 2, 3, 4, 4, 3, 2, 1, 0, 0, 1, 2, 2, 1, 1], [2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 3, 1, 4]],
	["Kuckuck, Kuckuck", [4, 2, 4, 2, 1, 0, 1, 0, 1, 1, 2, 3, 1, 2, 2, 3, 4, 2], [2, 4, 2, 4, 2, 2, 2, 4, 2, 1, 1, 2, 2, 2, 1, 1, 2, 4]],
]

var dran := 0                 # so viele Töne des Liedes stimmen schon
var tanz := -1.0              # Sekunden seit Beginn, -1 = steht still
var letzter := {}
var still := 0.0              # Host: Sekunden seit dem letzten Ton
var klang_i := 0
var leib: Node3D
var rippen: Array = []
var schlag := PackedFloat32Array([9, 9, 9, 9, 9, 9, 9, 9])
var kopf: Node3D
var kiefer: Node3D
var schwanz: Array = []
var beine: Array = []
var arme: Array = []
var schrift: Label3D
var punkte: Array = []
var gezeigt := -1
var glanz: StandardMaterial3D
var kopf_y := 0.35
var test_lied := -1


func lied() -> int:
	return test_lied if test_lied >= 0 else absi(main.funktionen.camp_tag().trim_prefix("c").to_int()) % LIEDER.size()


func rippe_pos(i: int) -> Vector3:
	return Vector3((3.5 - i) * ABST + VOR, HUEFTE - 0.9, -1.2)


static func laenge(l: int) -> float:
	var s := 0.0
	for n in LIEDER[l][2]:
		s += n * SCHLAG
	return s


func _k(mesh: String, pos := Vector3.ZERO, ry := 0.0, eltern: Node3D = null) -> MeshInstance3D:
	return teil_aus(KGLB, mesh, pos, ry, eltern)


func bauen() -> void:
	_k("Boden")
	leib = Node3D.new()
	leib.position = Vector3(VOR, HUEFTE, 0)
	node.add_child(leib)
	_k("Rueckgrat", Vector3.ZERO, 0.0, leib)
	rippen = []
	for i in 8:
		rippen.append(_k("Rippe%d" % i, Vector3((3.5 - i) * ABST, 0.2, 0), 0.0, leib))
	kopf = Node3D.new()
	kopf.position = Vector3(4.75, 1.75, 0)
	leib.add_child(kopf)
	_k("Schaedel", Vector3.ZERO, 0.0, kopf)
	kiefer = _k("Kiefer", Vector3(0.18, -0.06, 0), 0.0, kopf)
	schwanz = []
	var m: Node3D = leib
	for i in 4:
		var s := Node3D.new()
		s.position = Vector3(-4.0 if i == 0 else -1.72, 0, 0)
		m.add_child(s)
		if i > 0:
			s.scale = Vector3.ONE * 0.86
		_k("Schwanz", Vector3.ZERO, 0.0, s)
		schwanz.append(s)
		m = s
	beine = []
	arme = []
	for q in [-1.0, 1.0]:
		beine.append(_k("Bein", Vector3(-3.1, -0.15, q * 0.85), 0.0, leib))
		arme.append(_k("Arm", Vector3(3.4, -0.8, q * 0.85), 0.0, leib))
	var t := Node3D.new()
	t.position = TAFEL
	t.rotation.y = 0.45
	node.add_child(t)
	_k("Tafel", Vector3.ZERO, 0.0, t)
	for x in [-1.0, 1.0]:
		var s := _k("Schlaegel", Vector3(x * 1.05, 2.0, -0.02), 0.0, t)
		s.rotation.z = x * 0.6
	schrift = Label3D.new()
	schrift.font = main.font_bold
	schrift.font_size = 44
	schrift.pixel_size = 0.0042
	schrift.outline_size = 8
	schrift.modulate = Color(1.0, 0.95, 0.8)
	schrift.outline_modulate = Color(0.25, 0.14, 0.06)
	schrift.double_sided = false
	schrift.width = 580
	schrift.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	schrift.position = Vector3(0, 1.78, -0.13)
	schrift.rotation = Vector3(0.115, PI, 0)
	t.add_child(schrift)
	punkte = []
	var km := SphereMesh.new()
	km.radius = 0.075
	km.height = 0.15
	km.radial_segments = 10
	km.rings = 5
	for i in 18:
		var p := MeshInstance3D.new()
		p.mesh = km
		p.scale.z = 0.35
		p.position = Vector3(1.06 - (i % 9) * 0.265, 1.45 - (i / 9) * 0.22, -0.075 + (i / 9) * 0.025)
		p.material_override = StandardMaterial3D.new()
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.visibility_range_end = 60.0
		t.add_child(p)
		punkte.append(p)
	glanz = StandardMaterial3D.new()
	glanz.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glanz.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glanz.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	for q in [-1.0, 1.0]:
		rohr(0.5, 3.0, Vector3(-2.2, 0, q * 0.85))
	kiste(Vector3(8.0, 1.6, 1.9), Vector3(VOR, 3.2, 0))
	kiste(Vector3(2.5, 1.5, 0.25), TAFEL + Vector3(0, 1.3, 0), null, Vector3(0, 0.45, 0))
	licht(Vector3(VOR, 4.6, -4.4), Color(1.0, 0.86, 0.55), 12.0, 2.4)
	licht(Vector3(5.8, 4.0, -3.4), Color(0.7, 0.9, 1.0), 8.0, 1.5)
	gezeigt = -1


func zeigen() -> void:
	gezeigt = -1


func _tafel() -> void:
	var l: Array = LIEDER[lied()]
	schrift.text = tr("Lied für heute: %s") % tr(l[0])
	for i in punkte.size():
		var p: MeshInstance3D = punkte[i]
		p.visible = i < l[1].size()
		if p.visible:
			var c: Color = FARBEN[l[1][i]]
			var m: StandardMaterial3D = p.material_override
			m.albedo_color = c if i >= dran or tanz >= 0.0 else c.lerp(Color(0.3, 0.2, 0.13), 0.75)
			p.scale = Vector3(1.0, 1.0, 0.35) * (1.35 if i == dran and tanz < 0.0 else 1.0)
	gezeigt = dran


func lauf(delta: float) -> void:
	still += delta
	if dran > 0 and tanz < 0.0 and still > 90.0:
		dran = 0
		gezeigt = -1
	if tanz >= 0.0:
		tanz += delta
		if tanz > laenge(lied()) + TANZ_AUS:
			tanz = -1.0
			dran = 0
			gezeigt = -1


func nah(delta: float) -> void:
	if gezeigt != dran:
		_tafel()
	var l: Array = LIEDER[lied()]
	var auto := -1
	if tanz >= 0.0:  # er spielt das Lied noch einmal selbst
		var u := tanz
		for i in l[1].size():
			if u < l[2][i] * SCHLAG:
				auto = i
				break
			u -= l[2][i] * SCHLAG
		if auto >= 0 and auto != klang_i:
			klang_i = auto
			_anschlagen(l[1][auto], -4.0)
			if auto % 2 == 0:
				ton("holzblock", welt(Vector3(-2, 0.3, 0)), -10.0, 0.8)
	for i in 8:
		schlag[i] += delta
		var w: float = exp(-schlag[i] * 5.0) * sin(schlag[i] * 38.0) * 0.16 if schlag[i] < 1.2 else 0.0
		(rippen[i] as Node3D).rotation.z = w
		var naechste: bool = tanz < 0.0 and i == l[1][dran % l[1].size()]
		var hell := maxf(0.75 * exp(-schlag[i] * 4.0), (0.2 + 0.14 * sin(uhr * 4.5)) if naechste else 0.0)
		var r: MeshInstance3D = rippen[i]
		if hell > 0.03:
			if r.material_overlay == null:
				r.material_overlay = glanz.duplicate()
			(r.material_overlay as StandardMaterial3D).albedo_color = Color(FARBEN[i], hell)
		elif r.material_overlay != null:
			r.material_overlay = null
	_bewegen(delta)


func _bewegen(delta: float) -> void:
	var an_ := 0.0
	if tanz >= 0.0:
		an_ = smoothstep(0.0, 0.6, tanz) * smoothstep(laenge(lied()) + TANZ_AUS, laenge(lied()) + TANZ_AUS - 1.2, tanz)
	var takt := maxf(tanz, 0.0) / (SCHLAG * 2.0) * PI   # ein Bogen je Viertel
	leib.position.y = HUEFTE + an_ * 0.32 * absf(sin(takt))
	leib.rotation = Vector3(an_ * 0.1 * sin(takt), 0, an_ * 0.07 * sin(takt * 0.5))
	for q in 2:
		(beine[q] as Node3D).rotation.z = an_ * 0.5 * maxf(0.0, sin(takt + PI * q))
		(arme[q] as Node3D).rotation.z = an_ * (1.1 + 0.6 * sin(takt * 2.0 + q))
	for i in 4:
		(schwanz[i] as Node3D).rotation = Vector3(0, (0.05 * sin(uhr * 0.8 - i * 0.7)) * (1.0 - an_) + an_ * 0.32 * sin(takt - i * 0.8), -0.1)
	kiefer.rotation.z = -0.08 - an_ * 0.35 * absf(sin(takt)) - 0.3 * exp(-still_ton * 6.0)
	still_ton += delta
	var lp = main.local_player
	var ziel := kopf_y
	if an_ > 0.0:
		ziel = 0.5 * sin(takt * 0.5)
	elif lp:
		var hin: Vector3 = hier(lp.global_position) - leib.position - kopf.position
		if Vector2(hin.x, hin.z).length() < 22.0 and not _sieht(welt(leib.position + kopf.position)):  # nur wenn keiner hinschaut
			ziel = clampf(atan2(-hin.z, hin.x), -1.9, 1.9)
	kopf_y = lerpf(kopf_y, ziel, minf(1.0, delta * (6.0 if an_ > 0.0 else 1.6)))
	kopf.rotation = Vector3(0, kopf_y, an_ * 0.22 * sin(takt) - 0.12)


var still_ton := 9.0


func _sieht(p: Vector3) -> bool:
	var c: Camera3D = get_viewport().get_camera_3d()
	return c != null and (p - c.global_position).normalized().dot(-c.global_basis.z) > 0.55


func _anschlagen(i: int, laut: float) -> void:
	schlag[i] = 0.0
	ton("marimba", welt(rippe_pos(i)), laut, pow(2.0, HALB[i] / 12.0))
	if node and not headless:
		main.chips(welt(rippe_pos(i)), FARBEN[i], 4)


# ---------------------------------------------------------------- Host

func bitte(s: int, was: String, i: int) -> void:
	var ms := Time.get_ticks_msec()
	if was != "ton" or i < 0 or i > 7 or tanz >= 0.0 or ms - int(letzter.get(s, -9999)) < 90 or not bei(s, welt(Vector3(VOR, 0.5, 0)), 7.5):
		return
	letzter[s] = ms
	var l: Array = LIEDER[lied()]
	var n := dran + 1 if l[1][dran] == i else dran
	sp.fx.rpc(z, "ton", [i, n])
	if n >= l[1].size():
		sp.fx.rpc(z, "tanz", [])
		for p in main.players_node.get_children():
			if bei(p.peer_id, mitte(), 16.0) and not sp.lohn(p.peer_id, z, 8.0, "harz", 2, 1, "Klaus tanzt! Das Lied war genau richtig."):
				main._tell(p.peer_id, "Klaus tanzt! Nach der Nacht im Camp steht ein neues Lied auf der Tafel.")


func fx(was: String, d: Array) -> void:
	match was:
		"ton":
			still = 0.0
			still_ton = 0.0
			dran = int(d[1])
			_anschlagen(int(d[0]), 0.0)
		"tanz":
			tanz = 0.0
			klang_i = -1
			dran = 0
			ton("rassel", welt(Vector3(VOR, 3, 0)), 0.0, 0.8)
			ton("applaus", mitte(), -6.0)
			if node and not headless:
				main.confetti_at(welt(Vector3(VOR, 4.2, -1.5)))


func stand() -> Array:
	return [dran, tanz] if dran > 0 or tanz >= 0.0 else []


func setze(d: Array) -> void:
	still = 0.0
	dran = int(d[0])
	if float(d[1]) >= 0.0 and absf(tanz - float(d[1])) > 0.5:
		tanz = float(d[1])


# ---------------------------------------------------------------- [E]

func target() -> Array:
	if tanz >= 0.0 or absf(hier(main.local_player.global_position).x - VOR) > 5.0:
		return []
	var seite := signf(hier(main.local_player.global_position).z)
	var p := []
	for i in 8:
		p.append([welt(rippe_pos(i) * Vector3(1, 1, -seite)), 4.2, 0.55])
	var i: int = main.interact.bester(p, self)
	return [] if i < 0 else ["ton", i]


func prompt(_t: Array) -> String:
	return "[E] Auf die Rippe klopfen"


func use(t: Array) -> void:
	sp.req.rpc_id(1, z, "ton", t[1])


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	for l in LIEDER:
		if l[1].size() != l[2].size() or l[1].size() > 18 or l[1].any(func(n): return n < 0 or n > 7):
			f.append("klaus lied %s" % l[0])
	var lp = main.local_player
	var merk := [lp.global_position, main.money, main.inv.duplicate(true), main.prog.get("tag_limit")]
	bitte(1, "ton", LIEDER[lied()][1][0])
	if dran != 0:
		f.append("klaus klingt von weitem")
	lp.global_position = welt(Vector3(VOR, 0.3, -3.0))
	var g0: float = main.money
	var toene: Array = LIEDER[lied()][1]
	for i in toene.size():
		letzter.clear()
		bitte(1, "ton", (toene[i] + 1) % 8)   # falsch: zählt nicht, wirft aber auch nichts um
		if dran != i:
			f.append("klaus falscher Ton zählt")
			break
		letzter.clear()
		bitte(1, "ton", toene[i])
	if tanz < 0.0 or main.money <= g0:
		f.append("klaus tanzt nicht")
	for i in 400:
		lauf(0.1)
	if tanz >= 0.0 or dran != 0:
		f.append("klaus hört nicht auf")
	lp.global_position = merk[0]
	print("MP spaet_klaus.gd:346 ", main.money)
	main.money = merk[1]
	main.inv = merk[2]
	if merk[3] == null:
		main.prog.erase("tag_limit")
	else:
		main.prog["tag_limit"] = merk[3]
	return f


func bilder() -> Array:
	var st := func(d: int, t: float):
		test_lied = 1
		dran = d
		tanz = t
		gezeigt = -1
	return [
		["", 0.42, P(-6, 12.5, 0.3), Vector3(0.3, 2.6, 0), 0.0, st.bind(0, -1.0)],
		["_rippen", 0.42, Vector3(VOR - 0.6, 0.2, -4.4), Vector3(VOR - 0.4, 2.4, 0), 0.1, st.bind(4, -1.0)],
		["_tafel", 0.42, TAFEL + Vector3(1.4, 0.2, -3.0), TAFEL + Vector3(0, 1.4, 0), 0.0, st.bind(4, -1.0)],
		["_tanz", 0.42, P(20, 11.0, 0.3), Vector3(1.5, 3.0, 0), 0.05, st.bind(0, 2.0)],
		["_n", 0.0, P(-6, 11.5, 0.3), Vector3(0.3, 2.6, 0), 0.0, st.bind(0, -1.0)],
	]
