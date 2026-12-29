extends "res://spaet_ding.gd"
## Update 172 (v_43), Zone 13: der Riese. Er liegt wie ein bewachsener Berg vor einem Tal aus Felsen und lässt keinen durch.
## Fünfmal an den Zehen kitzeln: er wacht auf, steht auf (22 m hoch, über den Wipfeln zu sehen), streckt sich, schüttelt die Bäume vom Bauch,
## winkt und legt sich links ins Tal. Danach ist der Weg zur warmen Quelle für immer frei. Stand: prog.spaet.riese = 1.
## Alle Rechner spielen dieselben Stellungen (STELLEN) ab, wer später kommt, sieht ihn schon im neuen Bett. Nichts ist gefährlich.

const RGLB := "res://models/riese.glb"
const KITZEL := 5
const FUSS := Vector3(-9.6, 0.9, -12.4)
const QUELLE := Vector3(5, 0.3, 5)
const FREI_AB := 31.0        # ab jetzt liegt er im neuen Bett
const ENDE := 34.0
const LAG := Basis(Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, -1, 0))   # auf dem Rücken, Kopf nach +X, Gesicht nach oben
const NEU := Basis(Vector3(0, 1, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0))   # auf der Seite, Kopf zum Weg, Gesicht ins Tal
## [Sekunde, Drehung, Ort der Hüfte, Rumpf vor/zurück, Kopf (Grad), Arm L, Ellbogen L, Arm R, Ellbogen R, Bein L, Knie L, Bein R, Knie R, Mund]
static var STELLEN := [
	[0.0, LAG, Vector3(-3.5, 2.0, -11), 0.0, Vector3(-6, 0, 0), Vector3(-14, 0, -12), 4.0, Vector3(-14, 0, 12), 4.0, 39.0, -129.0, 42.0, -132.0, 0.25],
	[3.0, LAG, Vector3(-3.5, 2.0, -11), 0.0, Vector3(-24, 25, 0), Vector3(-14, 0, -12), 4.0, Vector3(40, 0, 20), 70.0, 39.0, -129.0, 42.0, -132.0, 0.7],
	[6.0, Basis(Vector3.UP, PI * 0.5), Vector3(-3.5, 2.4, -9.5), -8.0, Vector3(0, 0, 0), Vector3(-20, 0, -14), 10.0, Vector3(-20, 0, 14), 10.0, 88.0, -4.0, 86.0, -2.0, 0.5],
	[9.0, Basis(Vector3.UP, PI * 0.25), Vector3(-1.5, 4.6, -5), -38.0, Vector3(30, 0, 0), Vector3(50, 0, -10), 20.0, Vector3(50, 0, 10), 20.0, 92.0, -122.0, 80.0, -112.0, 0.3],
	[11.5, Basis(), Vector3(0, 8.9, -2), 0.0, Vector3(0, 0, 0), Vector3(0, 0, -10), 12.0, Vector3(0, 0, 10), 12.0, 0.0, 0.0, 0.0, 0.0, 0.3],
	[14.0, Basis(), Vector3(0, 8.9, -2), 12.0, Vector3(22, 0, 0), Vector3(0, 0, -158), 20.0, Vector3(0, 0, 158), 20.0, 0.0, 0.0, 0.0, 0.0, 1.6],
	[17.0, Basis(), Vector3(0, 8.9, -2), 10.0, Vector3(20, 0, 8), Vector3(0, 0, -165), 5.0, Vector3(0, 0, 165), 5.0, 0.0, 0.0, 0.0, 0.0, 1.5],
	[18.5, Basis(), Vector3(0, 8.9, -2), -8.0, Vector3(-26, 0, 0), Vector3(0, 0, -12), 12.0, Vector3(0, 0, 135), 25.0, 0.0, 0.0, 0.0, 0.0, 0.5],
	[21.5, Basis(), Vector3(0, 8.9, -2), -8.0, Vector3(-26, 0, 0), Vector3(0, 0, -12), 12.0, Vector3(0, 0, 135), 25.0, 0.0, 0.0, 0.0, 0.0, 0.5],
	[23.0, Basis(Vector3.UP, PI * 0.5), Vector3(-4, 8.8, 0), -4.0, Vector3(0, 0, 0), Vector3(18, 0, -10), 15.0, Vector3(-18, 0, 10), 15.0, -20.0, -18.0, 24.0, -8.0, 0.25],
	[25.0, Basis(Vector3.UP, PI * 0.98), Vector3(-9.8, 8.9, 1), 0.0, Vector3(0, 0, 0), Vector3(0, 0, -10), 12.0, Vector3(0, 0, 10), 12.0, 0.0, 0.0, 0.0, 0.0, 0.25],
	[28.0, Basis(Vector3.UP, PI * 0.98), Vector3(-9.8, 2.5, 1.5), 0.0, Vector3(-8, 0, 0), Vector3(-15, 0, -14), 10.0, Vector3(-15, 0, 14), 10.0, 88.0, -4.0, 86.0, -2.0, 0.9],
	[31.0, NEU, Vector3(-10.4, 3.5, 1.8), 0.0, Vector3(-10, 0, 0), Vector3(150, 0, 8), 45.0, Vector3(34, 0, -58), 26.0, 38.0, -62.0, 62.0, -84.0, 0.25],
]
const LACHEN := ["Hihi!", "Hihihi! Nicht da!", "Hahaha! Aufhören!", "HOHOHO! Wer kitzelt mich?", "HAHAHA! Ist ja gut, ich steh auf!"]

var huefte: Node3D
var g := {}                  # Name -> Gelenk
var front: CollisionShape3D  # der liegende Berg versperrt das Tal
var bett: CollisionShape3D   # später liegt er links
var t_auf := -1.0            # Sekunden seit dem Aufwachen, -1 = läuft nicht
var halt := false            # nur für Bilder: Zeit steht
var kitzel := 0
var kitzel_t := 0.0
var letzter := {}            # Host: peer -> ms
var schnarch := 3.0
var getan := {}
var blase: Label3D
var blase_t := 0.0
var dampf: CPUParticles3D


func wach() -> bool:
	return int(main.prog.get("spaet", {}).get("riese", 0)) > 0


func frei() -> bool:
	return wach() and (t_auf < 0.0 or t_auf >= FREI_AB)


func _ding(mesh: String, wo_: Vector3, eltern: Node3D) -> MeshInstance3D:
	var mi := teil_aus(RGLB, mesh, wo_, 0.0, eltern)
	mi.visibility_range_end = 400.0
	return mi


func bauen() -> void:
	_ding("Tal", Vector3.ZERO, node)
	huefte = Node3D.new()
	node.add_child(huefte)
	g = {"rumpf": _ding("Rumpf", Vector3.ZERO, huefte)}
	g["baeume"] = _ding("Baeume", Vector3.ZERO, g.rumpf)
	g["kopf"] = _ding("Kopf", Vector3(0, 8.2, -0.1), g.rumpf)
	g["augen"] = _ding("Augen", Vector3.ZERO, g.kopf)
	g["lider"] = _ding("Lider", Vector3.ZERO, g.kopf)
	g["mund"] = _ding("Mund", Vector3(0, 1.15, -2.25), g.kopf)
	for s in [-1.0, 1.0]:
		var k := "l" if s < 0.0 else "r"
		g["arm" + k] = _ding("Oberarm", Vector3(4.3 * s, 6.6, 0), g.rumpf)
		g["hand" + k] = _ding("Unterarm", Vector3(0, -3.7, 0), g["arm" + k])
		g["bein" + k] = _ding("Oberbein", Vector3(1.9 * s, -0.2, 0), huefte)
		g["knie" + k] = _ding("Unterbein", Vector3(0, -4.1, 0), g["bein" + k])
	for i in 24:  # der Felsenring, gleiche Zahlen wie in art/riese.py
		rohr(2.2, 7.0, P(50.0 + i * 260.0 / 23.0, 17.4))
	front = kiste(Vector3(25.0, 9.0, 5.2), Vector3(0, 4.5, -11.0))
	bett = kiste(Vector3(7.4, 7.4, 21.0), Vector3(-10.4, 3.7, -0.6))
	dampf = staub(QUELLE + Vector3(0, 0.3, 0), Color(0.95, 0.98, 1.0, 1.0), 14, 3.2, Vector3(0, 0.7, 0), 1.8, 0.16, -0.05)
	licht(QUELLE + Vector3(0, 1.2, 0), Color(0.5, 0.9, 1.0), 9.0, 1.8)
	blase = main.funktionen.blase(node, 0.0)
	blase.pixel_size = 0.02  # er ist groß, man steht weit weg
	blase.visible = false


## Runde 216: Karla (fern_karla.gd) strickt ihm Socken, nach acht und nach sechzehn Knäueln
func _socken() -> void:
	if headless or main.funktionen == null or main.funktionen.fern_karla == null:
		return
	var n: int = main.funktionen.fern_karla.x("n")
	for i in 2:
		var k := "socke%d" % i
		var da := n >= 8 * (i + 1)
		if da and not g.has(k):
			var mi := MeshInstance3D.new()
			mi.mesh = preload("res://modelle216.gd").netz("ka_socke_8")
			mi.material_override = main.zonen.blick_stoff
			mi.position = Vector3(0, -0.6, 0.1)
			mi.scale = Vector3(2.5, 1.32, 1.75)
			mi.visibility_range_end = 400.0
			g["knier" if i == 0 else "kniel"].add_child(mi)
			g[k] = mi
		elif g.has(k):
			g[k].visible = da


func zeigen() -> void:
	front.disabled = frei()
	bett.disabled = not frei()
	an(dampf, frei())
	if t_auf < 0.0:
		stelle(FREI_AB if wach() else 0.0)


## Stellung zur Sekunde t: zwischen zwei Einträgen weich übergehen
func stelle(t: float) -> void:
	var i := 0
	while i < STELLEN.size() - 2 and t >= float(STELLEN[i + 1][0]):
		i += 1
	var a: Array = STELLEN[i]
	var b: Array = STELLEN[i + 1]
	var k := smoothstep(0.0, 1.0, clampf((t - float(a[0])) / (float(b[0]) - float(a[0])), 0.0, 1.0))
	huefte.basis = Basis(Quaternion(a[1]).slerp(Quaternion(b[1]), k))
	huefte.position = (a[2] as Vector3).lerp(b[2], k)
	var m := func(n: int): return lerp(a[n], b[n], k)
	g.rumpf.rotation.x = deg_to_rad(m.call(3))
	for e in [["kopf", 4], ["arml", 5], ["armr", 7]]:
		g[e[0]].rotation_degrees = m.call(e[1])
	for e in [["handl", 6], ["handr", 8], ["beinl", 9], ["kniel", 10], ["beinr", 11], ["knier", 12]]:
		g[e[0]].rotation.x = deg_to_rad(m.call(e[1]))
	g.mund.scale.y = m.call(13)
	if t > 18.0 and t < 22.0:  # winken
		g.handr.rotation.z = sin(t * 7.0) * 0.5 * smoothstep(18.0, 19.0, t) * smoothstep(22.0, 21.0, t)
	var auf := t > 2.0 and t < 29.0 and not (t > 13.0 and t < 17.2)
	g.augen.visible = auf
	g.lider.visible = not auf
	g.baeume.visible = t < 15.6


func lauf(delta: float) -> void:
	if t_auf < 0.0 or halt:
		return
	t_auf += delta
	if t_auf > ENDE:
		t_auf = -1.0


func nah(delta: float) -> void:
	_socken()
	kitzel_t = maxf(0.0, kitzel_t - delta)
	if blase_t > 0.0:
		blase_t -= delta
		blase.visible = blase_t > 0.0
	if t_auf >= 0.0:
		stelle(t_auf)
		_dazu(t_auf)
		return
	g.rumpf.scale = Vector3.ONE * (1.0 + 0.018 * sin(uhr * 1.5))  # atmet
	for k in ["l", "r"]:
		g["knie" + k].rotation.z = sin(uhr * 24.0) * 0.12 * minf(1.0, kitzel_t)
	schnarch -= delta
	if schnarch <= 0.0:
		schnarch = 6.4
		ton("sz_schnarch", g.kopf.global_position, 5.0, 0.55)


## Töne, Blätter und Wackeln an festen Stellen, jede einmal
func _dazu(t: float) -> void:
	for e in [[2.2, "gaehn"], [6.0, "bums"], [11.3, "bums"], [13.4, "gaehn"], [15.5, "laub"], [18.6, "hallo"], [23.0, "bums"], [25.0, "bums"], [28.0, "plumps"], [30.8, "plumps"], [31.5, "nacht"]]:
		if t < float(e[0]) or getan.has(e[0]) or t > float(e[0]) + 1.0:
			continue
		getan[e[0]] = true
		var p: Vector3 = huefte.global_position
		match e[1]:
			"gaehn":
				ton("sz_wal", g.kopf.global_position, 7.0, 0.45)
			"bums", "plumps":
				ton("rumpel", p, 6.0, 0.7 if e[1] == "bums" else 0.55)
				if not headless:
					main._shake_near(mitte(), 0.45 if e[1] == "bums" else 0.7, 60.0)
					for i in 8:
						main.chips(welt(Vector3(huefte.position.x + randf_range(-5, 5), 0.5, huefte.position.z + randf_range(-5, 5))), Color(0.62, 0.55, 0.42), 14)
			"laub":
				ton("raschel", p, 6.0, 0.6)
				if not headless:
					for i in 14:
						main.chips(welt(Vector3(randf_range(-4, 4), randf_range(9, 17), -6)), Color(0.32, 0.62, 0.26), 22)
			"hallo":
				_sagen("Guten Morgen, ihr Kleinen!", 3.2)
			"nacht":
				_sagen("Jetzt liege ich viel besser. Der Weg ist frei!", 5.0)


func _sagen(text: String, sek: float) -> void:
	if headless or node == null:
		return
	blase.text = text
	blase.position = node.to_local(g.kopf.global_position) + Vector3(0, 4.6, 0)
	blase.visible = true
	blase_t = sek


func bitte(p: int, was: String, _i: int) -> void:
	if was == "kitzel" and not wach() and bei(p, welt(FUSS), 8.0):
		if Time.get_ticks_msec() < int(letzter.get(p, 0)):
			return
		letzter[p] = Time.get_ticks_msec() + 900
		kitzel += 1
		sp.fx.rpc(z, "kitzel", [kitzel])
		if kitzel >= KITZEL:
			sp.fx.rpc(z, "auf", [])  # vor dem Stand, sonst läge er kurz schon im neuen Bett
			daten()["riese"] = 1
			main.sync_prog.rpc(main.prog)
			main._send_team(0, "%s hat den Berg geweckt! Er steht auf!" % main._pname(p))
	elif was == "quelle" and frei() and bei(p, welt(QUELLE), 6.5):
		if sp.lohn(p, z, 5.0, "harz", 1, 1, "Das warme Wasser tut gut. Am Grund glänzt etwas!"):
			sp.fx.rpc(z, "platsch", [])
		else:
			main._tell(p, "Schön warm. Nach der Nacht im Camp glänzt am Grund wieder etwas.")


func fx(was: String, d_: Array) -> void:
	match was:
		"kitzel":
			kitzel_t = 1.6
			ton("sz_schnarch", welt(FUSS), 6.0, 1.5 + 0.1 * float(d_[0]))
			_sagen(LACHEN[clampi(int(d_[0]) - 1, 0, LACHEN.size() - 1)], 2.4)
		"auf":
			t_auf = 0.0
			getan = {}
		"platsch":
			ton("platsch", welt(QUELLE), 0.0)
			funken_wasser()


func funken_wasser() -> void:
	if not headless:
		main.chips(welt(QUELLE + Vector3(0, 0.4, 0)), Color(0.6, 0.9, 0.95), 20)


func target() -> Array:
	if not wach():
		return ["kitzel"] if schaut(welt(FUSS), 6.5, 0.72) else []
	return ["quelle"] if frei() and schaut(welt(QUELLE), 5.2, 0.72) else []


func prompt(t: Array) -> String:
	return "[E] Den Berg an den Zehen kitzeln" if t[0] == "kitzel" else "[E] Hände in die warme Quelle halten"


func use(t: Array) -> void:
	sp.req.rpc_id(1, z, t[0], 0)


func selbsttest() -> Array:
	var f := []
	for i in range(1, STELLEN.size()):
		if float(STELLEN[i][0]) <= float(STELLEN[i - 1][0]) or STELLEN[i].size() != 14:
			f.append("riese stellung %d" % i)
	bitte(1, "kitzel", 0)  # zu weit weg: zählt nicht
	if kitzel != 0 or wach() or front.disabled or not bett.disabled:
		f.append("riese versperrt das Tal nicht")
	daten()["riese"] = 1
	t_auf = 0.0
	zeigen()
	if frei() or front.disabled:
		f.append("riese gibt zu früh frei")
	for i in 400:
		lauf(0.1)
	zeigen()
	if not frei() or not front.disabled or bett.disabled:
		f.append("riese gibt den Weg nicht frei")
	if g.kopf.global_position.distance_to(mitte()) > 19.0:
		f.append("riese liegt mit dem Kopf außerhalb vom Platz")
	main.prog.spaet.erase("riese")
	return f


func bilder() -> Array:
	var zeit := func(t: float):
		daten()["riese"] = 1
		halt = true
		t_auf = t
	return [
		["", 0.42, Vector3(-9, 1.0, -24), Vector3(0, 3, -10), 0.04],
		["_streckt", 0.42, Vector3(3, 1.0, -25), Vector3(0, 11, -2), 0.36, zeit.bind(14.5)],
		["_winkt", 0.42, Vector3(4, 1.0, -26), Vector3(0, 11, -2), 0.34, zeit.bind(20.0)],
		["_tal", 0.42, Vector3(6, 1.2, -17), Vector3(-3, 2, 3), 0.0, func():
			halt = false
			t_auf = -1.0
			daten()["riese"] = 1],
	]
