extends "res://spaet_ding.gd"
## zonen183, Zone 18: die Funkel-Grotte. Ein Kristallberg zum Hineingehen, oben eine geschlossene Blüte. Vom Mondstein kommt ein Lichtstrahl,
## drei Prismen geben ihn weiter. Jedes dreht man in Achtel-Schritten, bis der Strahl das nächste und am Ende das Herz trifft: die Blüte geht auf,
## bunte Strahlen wandern über den Wald, und das Licht sägt auf dem Tisch Stämme in leuchtende Scheiben.
## Jeden Camp-Tag steht alles neu verdreht. Stand: prog.spaet.grotte {"t": Camp-Tag, "s": [Drehung je Prisma, 0 = richtig]}

const GGLB := "res://models/grotte.glb"
const HERZ := Vector3(0, 4.2, 0)
const STRAHL_H := 1.75
const WAND := 9.0
const LINSE := Vector3(0, 3.1, 5.0)
const TISCH := Vector3(0, 0, 5.0)
const RINNE := 1.35            # so hoch liegt der Stamm auf dem Tisch
const SCHRITT := PI / 4.0
const SAEGEN := 6.0            # Sekunden je Stamm
const SCHEIBEN := 6
const BLATT_ZU := 0.75
const BLATT_AUF := -0.42

var prismen: Array = []        # Drehteller
var winkel := [0.0, 0.0, 0.0]  # gezeigte Drehung
var strahlen: Array = []       # Quelle, drei Prismen, Herz -> Linse, Linse -> Tisch
var blaetter: Array = []
var himmel_strahl: MeshInstance3D
var herz: MeshInstance3D
var herz_an: MeshInstance3D
var stamm: MeshInstance3D
var scheiben: Array = []
var scheine: Array = []
var auf := 0.0                 # Blüte 0 zu, 1 auf
var saege_t := 0.0             # läuft rückwärts
var staub_an: CPUParticles3D
var takt := 0.0


static func quelle() -> Vector3:
	return P(140.0, 8.8)


static func prisma(i: int) -> Vector3:
	return P([60.0, -60.0, -125.0][i], 6.4)


## dahin muss Prisma i zeigen
static func ziel(i: int) -> Vector3:
	return prisma(i + 1) if i < 2 else HERZ


static func gier(v: Vector3) -> float:
	return atan2(-v.x, -v.z)


func dreh() -> Array:
	var d: Dictionary = main.prog.get("spaet", {}).get("grotte", {})
	return d.get("s", [3, 5, 2]).map(func(x): return int(x))  # nach dem Laden sind es Kommazahlen, [0.0] ist nicht [0]


func offen() -> bool:
	return dreh() == [0, 0, 0]


## so viele Prismen bekommen Licht (1 bis 3), 4 = das Herz leuchtet
func kette() -> int:
	var n := 1
	for k in dreh():
		if int(k) != 0:
			break
		n += 1
	return n


static func mischung(tag: String) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = hash("grotte" + tag)
	return [r.randi_range(1, 7), r.randi_range(1, 7), r.randi_range(1, 7)]


func _ding(mesh: String, pos := Vector3.ZERO, ry := 0.0, eltern: Node3D = null) -> MeshInstance3D:
	return teil_aus(GGLB, mesh, pos, ry, eltern)


func bauen() -> void:
	for m in [_ding("Huelle"), _ding("Boden")]:
		m.visibility_range_end = 300.0
	_ding("Quelle", quelle(), gier(-quelle()))
	_ding("Tisch", TISCH)
	var stoff := func(c: Color, h: float, hell: float) -> ShaderMaterial:
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/funkel.gdshader")
		m.set_shader_parameter("farbe", c)
		m.set_shader_parameter("hoehe", h)
		m.set_shader_parameter("hell", hell)
		return m
	var zyl := CylinderMesh.new()
	zyl.top_radius = 0.13
	zyl.bottom_radius = 0.13
	zyl.height = 1.0
	zyl.radial_segments = 6
	zyl.rings = 1
	zyl.material = stoff.call(Color(1.0, 0.93, 0.62), 0.0, 0.8)
	prismen = []
	strahlen = []
	for i in 6:
		var s := MeshInstance3D.new()
		s.mesh = zyl
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		s.visibility_range_end = 120.0
		node.add_child(s)
		strahlen.append(s)
	for i in 3:
		prismen.append(_ding("Prisma", prisma(i)))
		winkel[i] = float(dreh()[i]) * SCHRITT
		rohr(1.0, 3.2, prisma(i))
	herz = _ding("Herz", HERZ)
	herz_an = _ding("HerzAn", HERZ)
	himmel_strahl = _ding("Strahlen", HERZ)
	himmel_strahl.material_override = stoff.call(Color.WHITE, 46.0, 0.6)
	himmel_strahl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	himmel_strahl.visibility_range_end = 600.0
	blaetter = []
	for i in 6:
		var g := Node3D.new()
		g.rotation.y = i * TAU / 6.0
		node.add_child(g)
		var b := _ding("Blatt", Vector3(0, 9.9, -5.6), 0.0, g)
		b.visibility_range_end = 420.0
		blaetter.append(b)
	stamm = _ding("Stamm", TISCH)
	scheiben = []
	for i in SCHEIBEN:
		scheiben.append(_ding("Scheibe", TISCH))
	for i in range(2, 23):  # die Wand, vorne bleibt das Tor offen
		kiste(Vector3(2.9, 9.0, 1.5), P(i * 15.0, 9.9, 4.5), null, Vector3(0, -deg_to_rad(i * 15.0), 0))
	for s in [-1.0, 1.0]:
		rohr(1.15, 8.0, P(27.0 * s, 10.4))
	rohr(1.9, 1.2, Vector3.ZERO)
	rohr(1.15, 3.0, quelle())
	kiste(Vector3(5.6, 1.2, 1.4), TISCH + Vector3(0, 0.6, 0))
	scheine = [licht(P(100, 5.0, 4.5), Color(0.55, 0.85, 1.0), 12.0, 1.6, true), licht(P(-80, 5.0, 4.5), Color(0.8, 0.6, 1.0), 12.0, 1.6, true)]
	staub_an = staub(Vector3(0, 7.0, 0), Color(0.9, 1.0, 1.0), 30, 5.0, Vector3(0, -0.5, 0), 5.0, 0.07)
	auf = 1.0 if offen() else 0.0
	_stellen()


func zeigen() -> void:
	an(staub_an, offen())


## Balken zwischen zwei Punkten
func _balken(s: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var y := (b - a).normalized()
	var x := y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.RIGHT).normalized()
	s.transform = Transform3D(Basis(x, y * a.distance_to(b), x.cross(y)), (a + b) * 0.5)


## bis hierher kommt ein waagrechter Strahl in der Grotte
static func bis_wand(a: Vector3, v: Vector3) -> Vector3:
	var b := a.x * v.x + a.z * v.z
	return a + v * (-b + sqrt(maxf(0.0, b * b - (a.x * a.x + a.z * a.z - WAND * WAND))))


func _stellen() -> void:
	var licht_n := kette()
	var h := Vector3(0, STRAHL_H, 0)
	_balken(strahlen[0], quelle() + h, prisma(0) + h)
	for i in 3:
		var y: float = gier(ziel(i) - prisma(i)) + winkel[i]
		prismen[i].rotation.y = y
		strahlen[i + 1].visible = i < licht_n
		var v := Vector3(-sin(y), 0, -cos(y))
		var von := prisma(i) + h
		var passt: bool = absf(wrapf(winkel[i], -PI, PI)) < 0.03
		_balken(strahlen[i + 1], von + v * 0.8, (ziel(i) + (h - v * 0.7 if i < 2 else Vector3.ZERO)) if passt else bis_wand(von, v))
	var an_ := offen() and auf > 0.25
	_balken(strahlen[4], HERZ, LINSE)
	_balken(strahlen[5], LINSE, TISCH + Vector3(0, RINNE - 0.3, 0))
	strahlen[4].visible = an_
	strahlen[5].visible = an_
	herz.visible = not offen()
	herz_an.visible = offen()
	himmel_strahl.visible = auf > 0.3
	himmel_strahl.scale = Vector3(1, maxf(0.05, smoothstep(0.3, 1.0, auf)), 1)
	for i in 6:
		blaetter[i].rotation.x = lerpf(BLATT_ZU + 0.03 * sin(uhr * 0.9 + i), BLATT_AUF + 0.05 * sin(uhr * 0.7 + i), smoothstep(0.0, 1.0, auf))
	_saege()


## Der Stamm wandert von links ins Licht, rechts kommen die Scheiben heraus
func _saege() -> void:
	var t := SAEGEN - saege_t
	var rest := clampf(1.0 - (t - 0.6) / (SAEGEN - 2.0), 0.0, 1.0)
	stamm.visible = saege_t > 0.0 and rest > 0.02
	stamm.scale.x = maxf(rest, 0.02)
	stamm.position = TISCH + Vector3(-1.1 * rest - 0.12, RINNE, 0) - Vector3(maxf(0.0, 0.6 - t) * 2.0, 0, 0)
	for i in SCHEIBEN:
		var ab: float = t - 0.6 - (i + 1) * (SAEGEN - 2.0) / SCHEIBEN
		scheiben[i].visible = saege_t > 0.0 and ab > 0.0
		scheiben[i].position = TISCH + Vector3(0.2 + minf(ab * 1.6, 2.3 - i * 0.32), RINNE, 0)
		scheiben[i].rotation.x = -minf(ab * 1.6, 2.3 - i * 0.32) * 2.0


func lauf(delta: float) -> void:
	saege_t = maxf(0.0, saege_t - delta)
	takt -= delta
	if takt > 0.0 or not multiplayer.is_server():
		return
	takt = 2.0
	var tag: String = main.funktionen.camp_tag()
	if str(main.prog.get("spaet", {}).get("grotte", {}).get("t", "")) != tag:
		sp.fx.rpc(z, "neu", [tag, mischung(tag)])


func nah(delta: float) -> void:
	auf = move_toward(auf, 1.0 if offen() else 0.0, delta * 0.22)
	for i in 3:
		var soll := float(dreh()[i]) * SCHRITT
		winkel[i] = lerp_angle(winkel[i], soll, minf(1.0, delta * 7.0))
	for m in [herz, herz_an]:
		m.rotation.y = uhr * (1.4 if offen() else 0.35)
		m.position.y = HERZ.y + 0.15 * sin(uhr * 1.3)
	himmel_strahl.rotation.y = uhr * 0.12
	for i in 2:
		scheine[i].light_color = Color.from_hsv(fposmod(uhr * 0.05 + i * 0.4, 1.0), 0.45, 1.0) if offen() else [Color(0.55, 0.85, 1.0), Color(0.8, 0.6, 1.0)][i]
		scheine[i].light_energy = 2.6 if offen() else 1.6
	var alt := saege_t
	_stellen()
	if saege_t > 1.2 and saege_t < SAEGEN - 0.6 and int(alt * 6.0) != int((alt - delta) * 6.0) and not headless:
		main.chips(welt(TISCH + Vector3(0, RINNE + 0.2, 0)), Color(0.85, 0.97, 1.0), 6)


func bitte(p: int, was: String, i: int) -> void:
	if was == "dreh" and i >= 0 and i < 3 and not offen() and bei(p, welt(prisma(i)), 5.0) and (main.prog.get("spaet", {}) as Dictionary).has("grotte"):
		sp.fx.rpc(z, "dreh", [i, (int(dreh()[i]) + 1) % 8])
		if offen():
			main._send_team(0, "%s hat das Licht ins Herz der Grotte gelenkt. Die Blüte geht auf!" % main._pname(p))
	elif was == "saege" and offen() and saege_t <= 0.0 and bei(p, welt(TISCH), 6.0):
		sp.fx.rpc(z, "saege", [])
		if not sp.lohn(p, z, 8.0, "harz", 1, 1, "Das Licht sägt euren Stamm in leuchtende Scheiben."):
			main._tell(p, "Schön sieht das aus. Die Belohnung gibt es nach der Nacht im Camp wieder.")


func fx(was: String, d: Array) -> void:
	match was:
		"neu":
			daten()["grotte"] = {"t": d[0], "s": d[1]}
		"dreh":
			var vor := kette()
			var s: Array = dreh().duplicate()
			s[int(d[0])] = int(d[1])
			daten()["grotte"] = {"t": main.prog.spaet.get("grotte", {}).get("t", ""), "s": s}
			ton("stein", welt(prisma(int(d[0]))), -3.0, 0.8)
			if kette() > vor:
				ton("sz_stern", welt(prisma(int(d[0]))), 4.0, 0.8 + 0.15 * kette())
			if offen():
				ton("rumpel", welt(HERZ), 2.0, 1.3)
				if not headless:
					main._shake_near(mitte(), 0.25, 40.0)
					for i in 6:
						main.chips(welt(P(i * 60.0, 5.5, 9.5)), Color(0.8, 0.95, 1.0), 14)
		"saege":
			saege_t = SAEGEN
			ton("sz_stern", welt(TISCH), 2.0, 1.4)


func target() -> Array:
	if not offen():
		for i in mini(kette(), 3):
			if schaut(welt(prisma(i) + Vector3(0, 1.6, 0)), 3.6, 0.7):
				return ["dreh", i]
		return []
	return ["saege", 0] if saege_t <= 0.0 and schaut(welt(TISCH + Vector3(0, 1.3, 0)), 4.2, 0.7) else []


func prompt(t: Array) -> String:
	return "[E] Prisma drehen, bis der Strahl das nächste trifft" if t[0] == "dreh" and t[1] < 2 else "[E] Prisma drehen, bis der Strahl das Herz trifft" if t[0] == "dreh" else "[E] Stamm in den Lichtstrahl legen"


func use(t: Array) -> void:
	sp.req.rpc_id(1, z, t[0], t[1])


func selbsttest() -> Array:
	var f := []
	for i in 40:
		for k in mischung("c%d" % i):
			if k < 1 or k > 7:
				f.append("grotte mischung %d" % i)
	for i in 3:  # kein Strahl läuft durch den Sockel oder den Tisch, wenn er richtig steht
		var a := prisma(i)
		var b := ziel(i)
		for t in 21:
			var p := a.lerp(b, t / 20.0)
			if i < 2 and (Vector2(p.x, p.z).length() < 2.0 or absf(p.x) < 2.7 and absf(p.z - 5.0) < 0.8):
				f.append("grotte strahl %d" % i)
	if absf(bis_wand(prisma(0), Vector3.RIGHT).length() - WAND) > 0.01:
		f.append("grotte wand")
	fx("neu", ["x", [7, 7, 6]])
	bitte(1, "dreh", 0)  # zu weit weg: zählt nicht
	if dreh() != [7, 7, 6] or kette() != 1:
		f.append("grotte dreht von selbst")
	fx("dreh", [0, 0])
	fx("dreh", [1, 0])
	if kette() != 3 or offen():
		f.append("grotte kette %d" % kette())
	fx("dreh", [2, 0])
	for i in 80:
		uhr += 0.1
		nah(0.1)
	if not offen() or auf < 1.0 or not strahlen[5].visible or herz.visible:
		f.append("grotte geht nicht auf")
	saege_t = 0.0
	main.prog.spaet.erase("grotte")
	return f


func bilder() -> Array:
	var zu := func(s: Array):
		daten()["grotte"] = {"t": main.funktionen.camp_tag(), "s": s}
		auf = 1.0 if s == [0, 0, 0] else 0.0
		saege_t = 0.0
	return [
		["", 0.42, P(12, 25.0, 0.5), Vector3(0, 6, 0), 0.12, zu.bind([3, 5, 2])],
		["_innen", 0.42, P(8, 8.6, 0.3), Vector3(0, 2.5, 0), 0.0, zu.bind([0, 3, 2])],
		["_auf", 0.42, P(-14, 30.0, 0.5), Vector3(0, 10, 0), 0.3, zu.bind([0, 0, 0])],
		["_saege", 0.42, P(150, 1.0, 0.3) + Vector3(-3.4, 0, 1.2), TISCH + Vector3(0, 1.2, 0), -0.12, func():
			zu.call([0, 0, 0])
			saege_t = 2.6],
		["_n", 0.0, P(10, 27.0, 0.5), Vector3(0, 8, 0), 0.22, zu.bind([0, 0, 0])],
	]
