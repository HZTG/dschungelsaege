extends "res://ecke.gd"
## Update 218: das Innere der Kopfüber-Höhle, Bild und Bewegung. Gebaut nur, solange der eigene Spieler unten ist (kopfhoehle.gd ist sp).
## Maße wie in art/hoehle.py: Halle z 32 bis -38, Decke H, See z 4 bis -12, Tor z -24. Was an der Decke steht, hängt an kopf_gelenk().

const HGLB := "res://models/hoehle.glb"
const H := 10.0
const KOPF := Basis(Vector3(-1, 0, 0), Vector3(0, -1, 0), Vector3(0, 0, 1))
const START := Vector3(0, 0, 27.6)
const RINGE := [Vector3(0, 0, 6.6), Vector3(0, 0.23, -4), Vector3(0, 0, -15.5)]
const BLUMEN := [[Vector3(0.9, H, 19.4), true], [Vector3(-1.7, 0.22, -5.4), false], [Vector3(6.4, H, -13.0), true]]  # [Ort, wächst von der Decke]
const BAEUME := [Vector3(-6.6, 0, 18.6), Vector3(-2.9, 0, 16.6), Vector3(-9.0, 0, 13.0), Vector3(4.2, 0, 17.6), Vector3(-5.2, 0, 11.2), Vector3(3.0, 0, 13.4)]
const RICHTUNG := [-1.2, -0.3, -0.9, 0.5, 0.0, -0.4]  # wohin der Baum an der Decke umfällt (Winkel, 0 = tiefer in die Höhle)
const RAD := Vector3(8.2, 5, 9)
const RAD_TEMPO := 0.62       # Bogenmaß je Sekunde
const AUSGABE := Vector3(0.4, 0, 9)
const SOCKEL := Vector3(0, 0, -31)
const LEITERN := [Vector3(-3.0, 0, 29.6), Vector3(3.4, 0, -33.4)]
const TOR := Vector3(0, 1.75, -24)
## [Ort der Füße, schaut nach (z-Richtung im Raum), Modell, Name, Sätze wenn du falsch herum stehst, Sätze wenn du richtig herum stehst]
const LEUTE := [
	[Vector3(1.6, 3.4, 22), Vector3(-0.3, 0, 1), 0, "Bommel",
		["Hallo! Du hängst ja falsch herum!", "Halt dich gut fest! Sonst fällst du noch in den Himmel.", "Dir läuft bestimmt gleich das Blut in die Füße.", "Da vorn liegt ein Kipp-Ring. Der stellt dich endlich gerade hin.",
			"Die Blumen machen die Augen nur auf, wenn du genauso herum stehst wie sie.", "Du willst Holz? Hack ruhig. Bei uns fällt alles brav nach unten. Also von dir aus nach oben."],
		["Oh! Du stehst ja richtig herum. Hübsche Schuhe!"]],
	[Vector3(3.6, H, 6.4), Vector3(-0.6, 0, 1), 3, "Kippo",
		["Das Holz rollt in die Rinne, und das Rad trägt es zu dir. Warte einfach da unten.", "Vorsicht, Füße einziehen! Hier oben wird gearbeitet.", "Bist du eine Fledermaus? Nein? Du hängst aber genauso da."],
			["Na also! Jetzt stehst du endlich gerade.", "Das Rad bringt unser Holz zu den Verkehrten. Da drüben wohnt sonst ja keiner.", "Ein Wasserfall, der ordentlich nach unten fällt. Schön, oder?"]],
	[Vector3(2.4, H, -2.2), Vector3(0.4, 0, 1), 2, "Frau Stülp",
		["Kind, komm hoch! Mir wird schwindelig, wenn ich dich ansehe."],
			["Setz dich doch! Hier läuft der Tee wenigstens in die Tasse.", "Früher standen alle richtig herum. Dann hat jemand das Unten erfunden.", "Der See hängt bei uns am Himmel. Wenn er tropft, regnet es Tee-Wasser."]],
	[Vector3(4.0, H, -9.9), Vector3(1, 0, 0.3), 1, "Opa Drunter",
		["Chrrr ... nicht loslassen ... chrrr ..."],
			["Chrrr ... oh, Besuch! Und sogar richtig herum.", "Ich habe mal einen Baum gesehen, der von unten nach oben wuchs. Das glaubt mir keiner.", "Hinter dem mürrischen Tor steht unser bester Baum. Ihm fehlt nur ein Zuhause."]],
]
const HOLZER := 2             # zwei Kopfüberlinge mit Helm rollen die Stämme
const HOLZ_LANG := 2.4
const FALL_S := 1.5
const ROLL_S := 2.3
const RINNE_S := 1.5
const RAMPE_S := 1.0
const AN_BORD := 1.92         # Winkel, bei dem der Stamm auf das Rad rollt, und bei dem er unten herunterrutscht
const VON_BORD := 4.02

var stoff: ShaderMaterial
var rad: Node3D
var baum: Array = []           # je Baum das Gelenk am Fuß, oben an der Decke
var koerper_: Array = []
var stumpf: Array = []
var blume: Array = []          # je Blume [Gelenk, zu, auf, Licht]
var tuer: Node3D
var tuer_t := 0.0
var tuer_k: CollisionShape3D
var lampen: Array = []
var wichte: Array = []         # [Gelenk, Heimat, Phase, Sprechblase, Zeit]
var holzer: Array = []
var stamm: Array = []          # unterwegs: {n, t, i, p0, a}
var tropfen_t := 0.0
var rede_t := 3.0
var drehung := 0.0


func mitte() -> Vector3:
	return sp.ort()


func xf() -> Transform3D:
	return Transform3D(Basis.IDENTITY, mitte())


func teil(mesh: String, pos := Vector3.ZERO, ry := 0.0, eltern: Node3D = null) -> MeshInstance3D:
	var mi := modell(HGLB, mesh, pos, ry, eltern)
	mi.material_override = stoff
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 0.0
	return mi


## Gelenk an der Decke: was darin steht, steht für uns auf dem Kopf. blick = wohin es schaut
func kopf_gelenk(p: Vector3, blick := Vector3.FORWARD, eltern: Node3D = null) -> Node3D:
	var g := gelenk(p, eltern)
	g.basis = KOPF * Basis(Vector3.UP, atan2(blick.x, -blick.z))
	return g


## genaue Kollision vom Modell, von beiden Seiten
func genau(mi: MeshInstance3D) -> void:
	var s: ConcavePolygonShape3D = mi.mesh.create_trimesh_shape()
	s.backface_collision = true
	form(s, Vector3.ZERO, mi)


# ---------------------------------------------------------------- Bauen

func bauen() -> void:
	stoff = main.zonen.blick_stoff.duplicate()
	stoff.set_shader_parameter("tag", 0.15)
	for i in 5:
		genau(teil("Halle%d" % i))
		teil("HDeko%d" % i)
	genau(teil("HBogen"))
	for m in ["HWiese", "HRanken"]:
		teil(m)
	var dorf := kopf_gelenk(Vector3(0, H, 0))
	genau(teil("HDorf", Vector3.ZERO, 0.0, dorf))
	teil("HLeinen", Vector3.ZERO, 0.0, dorf)
	for r in RINGE:
		teil("HRing", r)
		teil("HRing", Vector3.ZERO, 0.0, kopf_gelenk(Vector3(r.x, H, r.z)))
	_wasser()
	_baeume()
	_rad()
	_blumen_tor()
	_leute()
	for l in LEITERN:
		teil("HLeiter", l + Vector3(0, 1.0, 0))
		licht(l + Vector3(0, 4.0, 0), Color(1.0, 0.95, 0.8), 6.0, 2.2, true)
	teil("HSockel", SOCKEL)
	rohr(1.25, 0.8, SOCKEL)
	var b := teil("Ein_kopfbaum", SOCKEL + Vector3(0, 0.8, 0), PI)
	b.scale = Vector3.ONE * 1.25
	for l in [[Vector3(0, 5.0, 24), Color(0.5, 0.85, 1.0), 11.0, 2.0], [Vector3(-6, 5.5, 15), Color(0.72, 0.6, 1.0), 13.0, 2.4], [Vector3(5, 4.5, 14), Color(0.45, 1.0, 0.85), 12.0, 2.0], [Vector3(9, 6, 5), Color(0.5, 0.8, 1.0), 10.0, 1.8],
			[Vector3(-4, 7.4, -2), Color(1.0, 0.75, 0.45), 9.5, 2.4], [Vector3(4.5, 7.4, -6), Color(1.0, 0.72, 0.5), 9.5, 2.4], [Vector3(0, 1.6, -4), Color(0.35, 0.8, 1.0), 10.0, 1.8], [Vector3(0, 5, -18), Color(0.7, 0.6, 1.0), 13.0, 2.4], [SOCKEL + Vector3(0, 4.2, 0.5), Color(1.0, 0.85, 0.55), 10.0, 2.6]]:
		licht(l[0], l[1], l[2], l[3], true).light_specular = 0.0
	zeigen()


func _wasser() -> void:
	var see := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(28, 16.4)
	pm.subdivide_width = 12
	pm.subdivide_depth = 8
	see.mesh = pm
	see.material_override = main.water_mat(0.0)
	see.position = Vector3(0, -0.13, -4)
	node.add_child(see)
	# unsichtbare Ufer: am Boden kommt man nicht über den See, an der Decke geht man darüber
	kiste(Vector3(28, 6.4, 0.3), Vector3(0, 3.0, 4.5))
	kiste(Vector3(28, 6.4, 0.3), Vector3(0, 3.0, -12.5))
	if headless:
		return
	for i in 9:  # Tropfen steigen auf
		var p := staub(Vector3(-9.0 + (i % 5) * 4.5, -0.1, 1.6 - (i / 5) * 9.5), Color(0.72, 0.93, 1.0), 5 if main.mobile else 10, 3.1, Vector3(0, 2.4, 0), 1.6, 0.09, -0.55)
		p.spread = 1.0
		p.scale_amount_min = 0.6
		p.scale_amount_max = 1.5
	var fall := MeshInstance3D.new()
	var fp := PlaneMesh.new()
	fp.size = Vector2(3.0, H + 0.4)
	fp.orientation = PlaneMesh.FACE_Z
	fall.mesh = fp
	var sh := Shader.new()
	sh.code = main.FALL_SHADER
	var m := ShaderMaterial.new()
	m.shader = sh
	fall.material_override = m
	fall.position = Vector3(12.95, H * 0.5, RAD.z)
	fall.basis = Basis(Vector3.UP, -PI / 2) * Basis(Vector3.BACK, PI)  # auf dem Kopf: das Wasser fällt nach oben
	node.add_child(fall)
	staub(Vector3(12.4, H - 0.4, RAD.z), Color(0.9, 0.97, 1.0), 22, 1.0, Vector3(-0.6, -1.6, 0), 0.9, 0.16, -3.0)
	staub(Vector3(12.2, 0.2, RAD.z), Color(0.8, 0.95, 1.0), 14, 1.6, Vector3(0, 2.2, 0), 0.9, 0.1, -1.0)
	staub(Vector3(0, 5, 14), Color(0.6, 1.0, 0.85), 24, 7.0, Vector3(0, 0.3, 0), 9.0, 0.05)
	staub(Vector3(0, 5, -17), Color(0.8, 0.75, 1.0), 18, 7.0, Vector3(0, 0.3, 0), 7.0, 0.05)
	for r in RINGE:  # Lichtsäule zwischen Boden und Decke zeigt, wo man landet
		var s := staub(r + Vector3(0, 0.3, 0), Color(0.45, 1.0, 0.85), 16, 4.0, Vector3(0, 2.4, 0), 0.8, 0.07)
		s.spread = 0.5


func _baeume() -> void:
	baum = []
	koerper_ = []
	stumpf = []
	for i in BAEUME.size():
		var p: Vector3 = BAEUME[i] + Vector3(0, H, 0)
		var w: float = RICHTUNG[i]
		var g := kopf_gelenk(p, Vector3(sin(w), 0, -cos(w)))
		teil("HBaum", Vector3.ZERO, 0.0, g)
		baum.append(g)
		var s := teil("HStumpf", Vector3.ZERO, 0.0, kopf_gelenk(p))
		stumpf.append(s)
		var sb := StaticBody3D.new()
		sb.set_meta("hoehle_id", i)
		for f in [[0.24, 2.6, 1.85], [0.4, 6.9, 6.55]]:  # unten die Spitze, oben der Stamm
			var c := CylinderShape3D.new()
			c.radius = f[0]
			c.height = f[1]
			var cs := CollisionShape3D.new()
			cs.shape = c
			cs.position.y = f[2]
			sb.add_child(cs)
		sb.position = BAEUME[i]
		node.add_child(sb)
		koerper_.append(sb)


func _rad() -> void:
	rad = gelenk(RAD)
	teil("HRad", Vector3.ZERO, 0.0, rad)
	teil("HGestell", RAD)
	for z in [-1.15, 1.15]:
		rohr(0.35, 5.0, Vector3(RAD.x, 0, RAD.z + z))
	kiste(Vector3(3.2, 0.7, 1.9), Vector3(RAD.x - 5.4, 0.3, RAD.z))
	kiste(Vector3(8.6, 7.0, 1.9), Vector3(RAD.x, 4.6, RAD.z))  # niemand läuft durch das Rad
	var rinne := teil("HRinne", Vector3.ZERO, 0.0, kopf_gelenk(Vector3(3.5, H, RAD.z)))
	rinne.scale.x = 6.6


func _blumen_tor() -> void:
	blume = []
	for i in 3:
		var b: Array = BLUMEN[i]
		var zu_mir: Vector3 = main._flat(RINGE[mini(i, 1)] - b[0]).normalized()  # schaut zu dem Ring, von dem man kommt
		var g := kopf_gelenk(b[0], zu_mir) if b[1] else gelenk(b[0])
		if not b[1]:
			g.rotation.y = atan2(-zu_mir.x, -zu_mir.z)
		g.scale = Vector3.ONE * 1.25
		var zu := teil("HBlumeZu", Vector3.ZERO, 0.0, g)
		var auf := teil("HBlumeAuf", Vector3.ZERO, 0.0, g)
		var l := licht(Vector3(0, 1.4, -0.7), Color(1.0, 0.6, 0.8), 5.0, 2.4, true, g)
		blume.append([g, zu, auf, l])
	tuer = gelenk(TOR)
	teil("HTuer", Vector3.ZERO, 0.0, tuer)
	var c := CylinderShape3D.new()
	c.radius = 1.8
	c.height = 0.5
	tuer_k = form(c, TOR, null, Vector3(PI / 2, 0, 0))
	lampen = []
	for i in 3:
		var p := TOR + Vector3((i - 1) * 1.3, 2.75 + (0.3 if i == 1 else 0.0), 0.62)
		lampen.append([teil("HLampeAn", p), teil("HLampeAus", p)])


func _leute() -> void:
	wichte = []
	for e in LEUTE:
		var g := kopf_gelenk(e[0], e[1])
		var k := gelenk(Vector3.ZERO, g)
		k.scale = Vector3.ONE * 1.15
		teil("HLing%d" % e[2], Vector3.ZERO, 0.0, k)
		var arm := gelenk(Vector3(-0.38, 0.5, -0.05), k)
		teil("HArm", Vector3.ZERO, 0.0, arm)
		var b: Label3D = main.funktionen.blase(g, 0.0)
		b.visibility_range_end = 24.0
		wichte.append([k, e[1], wichte.size() * 1.7, b, 0.0, arm])
	var kanne := gelenk(Vector3(-0.5, 0.72, -0.35), wichte[2][0])
	teil("HKanne", Vector3.ZERO, 0.0, kanne)
	holzer = []
	for i in HOLZER:
		var g := kopf_gelenk(Vector3(1.0 + 1.5 * i, H, 11.2), Vector3(-1, 0, 0.4))
		teil("HLing3", Vector3.ZERO, 0.0, g).scale = Vector3.ONE * 0.95
		holzer.append([g, g.position])


func zeigen() -> void:
	for i in baum.size():
		var ja: bool = sp.steht[i]
		if not stamm.any(func(s): return s.i == i and s.t < FALL_S):
			baum[i].visible = ja
		stumpf[i].visible = not ja
		_an(koerper_[i], ja)
	for i in 3:
		var an_: bool = sp.blumen[i] == 1
		blume[i][1].visible = not an_
		blume[i][2].visible = an_
		blume[i][3].visible = an_
		lampen[i][0].visible = an_
		lampen[i][1].visible = not an_
	tuer_k.disabled = sp.tor_auf()


func _an(b: StaticBody3D, ja: bool) -> void:
	b.collision_layer = 1 if ja else 0


# ---------------------------------------------------------------- Bewegung

func nah(delta: float) -> void:
	var lp = main.local_player
	main.env_res.ambient_light_color = Color(0.8, 0.77, 0.92)
	main.env_res.ambient_light_energy = 1.25
	main.env_res.fog_light_color = Color(0.1, 0.1, 0.2)
	drehung = fmod(drehung + delta * RAD_TEMPO, TAU)
	rad.rotation.z = drehung
	for s in stamm.duplicate():
		_stamm_weiter(s, delta)
	_holzer_laufen(delta)
	for i in 3:
		var g: Node3D = blume[i][0]
		g.scale.y = 1.25 * (1.0 + (0.05 * sin(uhr * 4.0 + i) if sp.blumen[i] == 1 else 0.02 * sin(uhr * 1.2 + i)))
	# Tor: das Gesicht dreht sich auf den Kopf und lacht, dann rollt der Stein zur Seite
	tuer_t = move_toward(tuer_t, 3.4 if sp.tor_auf() else 0.0, delta)
	var auf := smoothstep(1.9, 3.4, tuer_t)
	tuer.rotation.z = PI * smoothstep(0.2, 1.4, tuer_t) + auf * 2.1
	tuer.position = TOR + Vector3(-3.7 * auf, 0, -0.75 * smoothstep(1.4, 1.9, tuer_t))
	var ich_ := ich()
	for i in wichte.size():
		_wicht(i, ich_, lp.kopf, delta)
	rede_t -= delta
	if rede_t <= 0.0:
		rede_t = 9.0
		for i in wichte.size():
			if main._flat(ich_).distance_to(main._flat(LEUTE[i][0])) < 7.0 and not wichte[i][3].visible:
				sagt(i, randi(), lp.kopf)
				break
	tropfen_t -= delta
	if tropfen_t <= 0.0:
		tropfen_t = randf_range(0.9, 2.6)
		ton("z_tropf", welt(Vector3(randf_range(-7, 7), H if randf() < 0.7 else 0.0, randf_range(-10, 3))), -7.0, randf_range(0.8, 1.4))


func _wicht(i: int, ich_: Vector3, richtig: bool, delta: float) -> void:
	var w: Array = wichte[i]
	var k: Node3D = w[0]
	var weg: Vector3 = main._flat(ich_ - LEUTE[i][0])
	var schau: Vector3 = weg.normalized() if weg.length() < 8.0 and weg.length() > 0.3 else w[1]
	var g: Node3D = k.get_parent()
	g.basis = KOPF * Basis(Vector3.UP, lerp_angle((KOPF * g.basis).get_euler().y, atan2(schau.x, -schau.z), minf(1.0, delta * 4.0)))
	var schlaf: bool = i == 3 and not w[3].visible
	k.scale.y = 1.15 * (1.0 + (0.05 if schlaf else 0.025) * sin(uhr * (1.4 if schlaf else 3.0) + w[2]))
	k.position.y = 0.12 * absf(sin(uhr * 9.0)) if w[3].visible and w[4] > 2.6 else 0.0
	w[5].rotation.x = 1.9 + 0.5 * sin(uhr * 8.0) if w[3].visible and i != 2 else 0.1
	if w[4] > 0.0:
		w[4] -= delta
		w[3].position.y = 1.35 if richtig else -0.2  # über dem Kopf, so wie ich ihn gerade sehe
		if w[4] <= 0.0:
			w[3].visible = false


func sagt(i: int, n: int, richtig: bool) -> void:
	if headless or i >= wichte.size():
		return
	var saetze: Array = LEUTE[i][5 if richtig else 4]
	wichte[i][3].text = tr(saetze[n % saetze.size()])
	wichte[i][3].visible = true
	wichte[i][4] = 5.5
	ton("kicher", welt(LEUTE[i][0]), -10.0, 1.5)


func baum_wackelt(i: int) -> void:
	if headless:
		return
	var tw := create_tween()
	var g: Node3D = baum[i].get_child(0)
	tw.tween_property(g, "rotation:x", 0.03, 0.05)
	tw.tween_property(g, "rotation:x", 0.0, 0.35).set_trans(Tween.TRANS_ELASTIC)
	main.chips(welt(BAEUME[i] + Vector3(0, 2.4, 0)), Color(0.3, 0.75, 0.65), 5)


## Der Baum kippt um seinen Fuß an der Decke und schlägt oben auf
func baum_faellt(i: int) -> void:
	_an(koerper_[i], false)
	stumpf[i].visible = true
	if headless:
		return
	ton("creak", welt(BAEUME[i] + Vector3(0, 5, 0)), 0.0, 0.8)
	stamm.append({"i": i, "t": 0.0, "n": null})


func baum_waechst(i: int) -> void:
	zeigen()
	if headless:
		return
	var g: Node3D = baum[i]
	(g.get_child(0) as Node3D).rotation = Vector3.ZERO
	g.scale = Vector3.ONE * 0.05
	create_tween().tween_property(g, "scale", Vector3.ONE, 1.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Weg vom Stamm: umfallen, zur Rinne rollen, durch die Rinne, eine halbe Runde auf dem Rad, die Rampe hinunter
func _stamm_weiter(s: Dictionary, delta: float) -> void:
	var i: int = s.i
	var vorher: float = s.t
	s.t = vorher + delta
	var t: float = s.t
	var dir := Vector3(sin(RICHTUNG[i]), 0, -cos(RICHTUNG[i]))
	var lager: Vector3 = BAEUME[i] + dir * 3.2 + Vector3(0, H - 0.36, 0)
	if t < FALL_S:
		(baum[i].get_child(0) as Node3D).rotation.x = -1.42 * pow(t / FALL_S, 2.4)
		return
	if s.n == null:  # oben aufgeschlagen: Nadeln stieben, übrig bleibt der Stamm
		baum[i].visible = false
		s.n = teil("HStamm", lager)
		s.n.rotation.y = -RICHTUNG[i]
		ton("fall", welt(lager), 2.0, 1.0)
		ton("raschel", welt(lager), 0.0, 0.8)
		for k in 5:
			main.chips(welt(BAEUME[i] + dir * (2.0 + k * 1.5) + Vector3(0, H - 0.7, 0)), Color(0.25, 0.7, 0.6) if k % 2 else Color(0.8, 0.65, 0.75), 10)
		if main.cfg.shake:
			main._shake_near(welt(lager), 0.35, 26.0)
	t -= FALL_S + 0.5
	var n: Node3D = s.n
	var g0 := Vector3(0.6, H - 0.4, RAD.z)
	var g1 := Vector3(RAD.x + cos(AN_BORD) * 4.0, H - 0.55, RAD.z)
	if t < 0.0:
		return
	if t < ROLL_S:
		var f := smoothstep(0.0, 1.0, t / ROLL_S)
		n.position = lager.lerp(g0, f)
		n.rotation.y = lerp_angle(-RICHTUNG[i], 0.0, minf(1.0, f * 1.6))
		n.rotate_object_local(Vector3.BACK, delta * 6.0)
		return
	t -= ROLL_S
	if vorher - FALL_S - 0.5 < ROLL_S:
		n.rotation = Vector3.ZERO
		ton("rumpel", welt(g0), -4.0, 1.2)
	if t < RINNE_S:
		n.position = g0.lerp(g1, t / RINNE_S)
		n.rotation.z += delta * 9.0
		return
	if not s.has("a"):  # auf die nächste Schaufel, die vorbeikommt
		if not s.has("w"):
			s["w"] = t
			ton("klack", welt(g1), 0.0, 0.7)
		var a := AN_BORD - fmod(AN_BORD - drehung + TAU, TAU / 10.0) + TAU / 10.0
		s["a"] = a - drehung
		s["von"] = n.position
		s["f"] = 0.0
	if not s.has("r"):
		var w := fposmod(float(s.a) + drehung, TAU)
		s.f = minf(1.0, float(s.f) + delta * 4.0)
		n.position = (s.von as Vector3).lerp(RAD + Vector3(cos(w - 0.1), sin(w - 0.1), 0) * 3.95, s.f)
		if w > VON_BORD:
			s["r"] = 0.0
			s["von"] = n.position
		return
	s.r = float(s.r) + delta / RAMPE_S
	var r: float = s.r
	var r0 := RAD + Vector3(-4.0, -3.86, 0)
	var r1 := RAD + Vector3(-6.8, -4.38, 0)
	n.position = (s.von as Vector3).lerp(r0, r * 3.0) if r < 0.33 else r0.lerp(r1, (r - 0.33) * 1.5)
	n.rotation.z += delta * 7.0
	if r >= 1.0:
		ton("plumps", welt(r1), 0.0, 0.9)
		n.queue_free()
		stamm.erase(s)


## Die beiden Helfer laufen hinter dem Stamm her, sonst warten sie an der Rinne
func _holzer_laufen(delta: float) -> void:
	var ziel: Array = holzer.map(func(h): return h[1])
	for s in stamm:
		if s.n and s.t > FALL_S - 0.2 and s.t < FALL_S + 0.5 + ROLL_S:
			var p: Vector3 = s.n.position
			var hin := main._flat(Vector3(0.6, 0, RAD.z) - p).normalized() as Vector3
			for i in holzer.size():
				ziel[i] = Vector3(p.x, H, p.z) - hin * 0.95 + hin.cross(Vector3.UP) * (0.65 - 1.3 * i)
			break
	for i in holzer.size():
		var g: Node3D = holzer[i][0]
		var v: Vector3 = ziel[i] - g.position
		var lauf_: bool = v.length() > 0.08
		g.position += v.limit_length(delta * 6.5)
		if lauf_:
			g.basis = KOPF * Basis(Vector3.UP, lerp_angle((KOPF * g.basis).get_euler().y, atan2(v.x, -v.z), minf(1.0, delta * 10.0)))
		(g.get_child(0) as Node3D).position.y = 0.16 * absf(sin(uhr * 13.0 + i)) if lauf_ else 0.03 * absf(sin(uhr * 2.0 + i))


func blume_wacht(i: int) -> void:
	zeigen()
	if headless or i < 0:
		return
	var p: Vector3 = BLUMEN[i][0] + Vector3(0, -1.4 if BLUMEN[i][1] else 1.4, 0)
	funken(p, Color(1.0, 0.7, 0.85), 24)
	var k: int = sp.blumen.count(1)
	for j in k:
		get_tree().create_timer(0.16 * j).timeout.connect(func(): main.play_sfx("z_kling", null, -2.0, [0.9, 1.13, 1.35][j]))
	if k == 3:
		main.play_sfx("klingel", null, -5.0)
		main.notify_local("Alle drei Blumen sind wach. Hinten in der Höhle lacht jemand!")
		spaeter(1.9, func(): ton("rumpel", welt(TOR), 2.0, 0.7))
	else:
		main.notify_local("Die Blume blinzelt und lacht dich an. Wach sind jetzt %d von 3." % k)


# ---------------------------------------------------------------- [E]

func target() -> Array:
	var lp = main.local_player
	if lp.kipp_t < 1.0:
		return []
	var l := ich()
	for i in 2:
		if not lp.kopf and main._flat(l - LEITERN[i]).length() < 3.0 and main.funktionen.schaut(welt(LEITERN[i] + Vector3(0, 1.8, 0)), 3.0, 0.7):
			return ["heim"]
	for i in 3:
		var oben: bool = BLUMEN[i][1]
		if sp.blumen[i] == 0 and lp.kopf == oben and main.funktionen.schaut(welt(BLUMEN[i][0] + Vector3(0, -1.6 if oben else 1.6, 0)), 3.6, 0.75):
			return ["blume", i]
	if not lp.kopf and sp.tor_auf() and not sp.hat_baum(main.funktionen.ich()) and main.funktionen.schaut(welt(SOCKEL + Vector3(0, 1.8, 0)), 3.6, 0.75):
		return ["schatz"]
	if not lp.kopf and not sp.tor_auf() and main.funktionen.schaut(welt(TOR), 4.5, 0.75):
		return ["tor"]
	for i in LEUTE.size():
		if (lp.kopf or LEUTE[i][0].y < 5.0) and main.funktionen.schaut(welt(LEUTE[i][0] - Vector3(0, 0.6, 0)), 3.4, 0.82):
			return ["reden", i]
	for i in 3:
		if main._flat(l - RINGE[i]).length() < sp.RING_NAH:
			return ["ring", i]
	return []


func prompt(t: Array) -> String:
	match str(t[0]):
		"heim":
			return "[E] Zurück in den Wald klettern"
		"blume":
			return "[E] Die Blume wachkitzeln"
		"schatz":
			return "[E] Den Kopfüber-Baum mitnehmen"
		"tor":
			return "Das Tor ist mürrisch. Wach sind %d von 3 Blumen." % sp.blumen.count(1)
		"reden":
			return "[E] Mit %s reden" % LEUTE[t[1]][3]
		"ring":
			return "[E] Zurück auf den Boden drehen" if main.local_player.kopf else "[E] An die Decke drehen"
	return ""


func use(t: Array) -> void:
	match str(t[0]):
		"heim":
			sp.raus()
		"blume":
			sp.req_blume.rpc_id(1, t[1])
		"schatz":
			sp.req_schatz.rpc_id(1)
		"tor":
			ton("rumpel", welt(TOR), -8.0, 1.6)
		"reden":
			sp.req_reden.rpc_id(1, t[1])
		"ring":
			sp.drehen(t[1])


func selbsttest() -> Array:
	var f := []
	if BLUMEN.filter(func(b): return b[1]).size() != 2 or TOR.z > RINGE[2].z or SOCKEL.z > TOR.z:
		f.append("hoehle Weg")
	for e in LEUTE:
		if e[4].is_empty() or e[5].is_empty():
			f.append("hoehle Sätze " + e[3])
	for i in BAEUME.size():
		for r in RINGE:
			if main._flat(BAEUME[i] - r).length() < 2.5:
				f.append("hoehle Baum %d im Ring" % i)
	# Der Stamm muss den ganzen Weg schaffen, bevor der Host das Holz hinlegt (WEG_S)
	return f
