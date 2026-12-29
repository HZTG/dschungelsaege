extends "res://freunde217.gd"
## Runde 217: Wer nur herumsteht, schläft im Stehen ein (1), dann wächst ein Vogelnest auf seinem Kopf (2), dann malen ihn die Affen an (3).
## Beim ersten Schritt fliegt alles weg, die Farbe geht nach FARBE_S Sekunden ab. Nicht in Fenstern, beim Musizieren, im Film, in den ersten Schritten
## oder im Sitzen. Danach macht statue.gd weiter (dort wird man nach 100 Sekunden zu Stein).
## Jeder merkt selbst, dass er steht, der Host prüft (hat er sich wirklich nicht bewegt?) und sagt es allen: stufe = {Spieler: 1 bis 3}

const AB_S := [0.0, 24.0, 44.0, 66.0]
const RUHE_MS := 15000         # Host: so lange muss er sich mindestens nicht bewegt haben
const FARBE_S := 25.0
const SICHT := 60.0
## Kleckse: [am Kopf?, Ort, Größe, Farbe]
const KLECKSE := [[true, Vector3(-0.17, 0.12, -0.25), 0.075, Color(0.95, 0.3, 0.5)], [true, Vector3(0.17, 0.12, -0.25), 0.075, Color(0.95, 0.3, 0.5)], [true, Vector3(0, 0.17, -0.31), 0.06, Color(1.0, 0.8, 0.15)],
	[false, Vector3(-0.12, 1.22, -0.24), 0.11, Color(0.3, 0.7, 0.95)], [false, Vector3(0.13, 1.0, -0.25), 0.1, Color(0.45, 0.85, 0.3)], [false, Vector3(0.05, 1.32, -0.23), 0.07, Color(1.0, 0.55, 0.15)]]
const MALT := ["Stillhalten! Das wird ein Meisterwerk.", "Noch ein bisschen Gelb auf die Nase.", "Endlich eine Leinwand, die nicht wegläuft.", "Ich nenne es: Frühstück mit Bart."]
const HUI := ["Hey! Das war noch nicht trocken!", "Die Leinwand läuft weg!", "Mein Bild! Es hat Beine!"]
const PIEP := ["Diese Wohnung bewegt sich!", "Umzug! Schon wieder!"]

var stufe := {}
var bild := {}                # Spieler -> {nest, voegel, affe, farbe: [Nodes], t}
var acc := 0.0
var frag_s := 0.0
var steht_s := 0.0             # so lange stehe ich schon, ohne dass etwas läuft
var pruefung := "--shot" in OS.get_cmdline_user_args() or "--selftest" in OS.get_cmdline_user_args()


func _init() -> void:
	titel = "Faulpelz"


## Steht er nur da, ohne dass gerade etwas anderes läuft?
func darf_stehen(p: Node3D) -> bool:
	return main.tutor.fertig() and main.overlay_kind == "" and not main.build_mode and p.ride_t < 0.0 and not fk.im_lied() and not fk.schlafplatz.liege.has(p.peer_id) \
		and not p.has_meta("holztafel") and not p.has_meta("foto_pose") and fk.statue.steht_frei(p) and not fk.statue.ist(str(p.player_name))


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or main.local_player == null:
		return
	uhr += delta
	acc += delta
	if acc > 0.5:
		acc = 0.0
		if not pruefung:
			_ich()
		if multiplayer.is_server():
			_host()
	if headless:
		return
	for i in bild.keys():
		_leben(i, delta)


func _ich() -> void:
	var lp = main.local_player
	var soll := 0
	steht_s = steht_s + 0.5 if darf_stehen(lp) and lp.idle_t > 1.0 else 0.0
	while soll < 3 and steht_s > AB_S[soll + 1]:
		soll += 1
	var ist := int(stufe.get(lp.peer_id, 0))
	frag_s -= 0.5
	if soll == 0 and ist > 0 or soll > ist and frag_s <= 0.0:   # immer nur eine Stufe weiter. Sagt der Host nein, fragt er später noch einmal
		frag_s = 2.0
		req_stufe.rpc_id(1, ist + 1 if soll > 0 else 0)


## Host: wer doch läuft oder zur Statue wurde, ist wach
func _host() -> void:
	for i in stufe.keys():
		var p = main._player(i)
		if p == null or fk.statue.ist(str(p.player_name)) or Time.get_ticks_msec() - _steht_seit(i) < 900 and not pruefung:
			stufe_fx.rpc(i, 0)


func _steht_seit(i: int) -> int:
	return int(main.freunde.moved.get(i, [Vector3.ZERO, Time.get_ticks_msec()])[1])


@rpc("any_peer", "call_local", "reliable")
func req_stufe(n: int) -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or main._player(s) == null or n < 0 or n > 3 or n == int(stufe.get(s, 0)):
		return
	if n > 0 and (n != int(stufe.get(s, 0)) + 1 or Time.get_ticks_msec() - _steht_seit(s) < RUHE_MS and not pruefung):
		return
	stufe_fx.rpc(s, n)


func fuer_neue(id: int) -> void:
	for i in stufe:
		for n in stufe[i]:
			stufe_fx.rpc_id(id, i, n + 1)


# ---------------------------------------------------------------- Alle Rechner

@rpc("authority", "call_local", "reliable")
func stufe_fx(i: int, n: int) -> void:
	var war := int(stufe.get(i, 0))
	if n == 0:
		stufe.erase(i)
		if war > 0:
			_auf(i, war)
		return
	stufe[i] = n
	var p = main._player(i)
	if headless or p == null:
		return
	if not bild.has(i):
		bild[i] = {"voegel": [], "farbe": [], "t": 0.0, "weg": -1.0, "schnarch": 1.0}
	var b: Dictionary = bild[i]
	b.weg = -1.0
	match n:
		1:
			pose_an(i, 1e9, _schlaeft)
		2:
			var g := Node3D.new()
			p.head.add_child(g)
			g.position.y = _oben(p) - 0.05
			ding("FaulNest", g)
			b["nest"] = g
			for k in 2:
				var v := Node3D.new()
				g.add_child(v)
				v.position = Vector3(0.13 - 0.26 * k, 0.24, -0.04 + 0.08 * k)
				v.visible = false
				fk.teil(v, "team", "Vogel", Vector3.ZERO, 0.0, 0.62)
				for q in [0.0, PI]:       # angelegte Flügel
					fk.teil(v, "team", "VogelFluegel", Vector3(0.05 if q == 0.0 else -0.05, 0.03, 0.02), q, 0.5).rotation.z = -1.2 if q == 0.0 else 1.2
				b.voegel.append({"n": v})
			b["t2"] = 0.0
			ton("bird", p.global_position, -2.0, 1.2)
		3:
			b["affe"] = FIG.bauen(main, main, "affe", p.global_position - p.model.global_basis.z.normalized() * 3.0, 0.0)
			b.affe.n.scale = Vector3.ONE * 0.8
			b.affe.n.set_meta("darf_rein", true)
			var pi: MeshInstance3D = ding("FaulPinsel", b.affe.arm_r, Vector3(0, -0.7, -0.1), 1.3)
			pi.rotation.x = -PI / 2
			b["t3"] = 0.0
			ton("kicher", p.global_position, -2.0, 1.2)


## Der Kopf sinkt, der Körper schwankt, ab und zu schreckt er hoch
func _schlaeft(p: Node3D, t: float) -> void:
	var ruck: float = maxf(0.0, 1.0 - absf(fmod(t, 9.0) - 8.2) * 4.0)
	var weich := minf(1.0, t * 0.8)
	p.model.position.y = 0.0
	p.model.rotation.x = (-0.06 + 0.1 * sin(t * 0.9)) * weich - 0.1 * ruck
	p.model.rotation.z = 0.1 * sin(t * 0.7) * weich
	p.leg_l.rotation = Vector3(-0.08 * sin(t * 0.9), 0, -0.06)
	p.leg_r.rotation = Vector3(-0.08 * sin(t * 0.9), 0, 0.06)
	p.arm_l.rotation = Vector3(0.12 * sin(t * 0.9) + 1.6 * ruck, 0, -0.08)
	p.arm_r.rotation = Vector3(-0.1 * sin(t * 0.9) + 1.6 * ruck, 0, 0.08)
	p.head.rotation = Vector3(-0.62 * weich * (1.0 - ruck), 0.12 * sin(t * 0.5), 0.12)


## Oberkante von Haar, Helm oder Mütze: dort liegt das Nest fest auf (im Kopf gemessen)
func _oben(p: Node3D) -> float:
	var h := 0.3
	for m in p.head.find_children("*", "MeshInstance3D", true, false):
		if m.is_visible_in_tree() or not p.model.visible:
			var a: AABB = (p.head as Node3D).global_transform.affine_inverse() * m.global_transform * m.get_aabb()
			if a.size.length() < 2.0:
				h = maxf(h, a.end.y)
	return minf(h, 1.0)


func _leben(i: int, delta: float) -> void:
	var b: Dictionary = bild[i]
	var p = main._player(i)
	if p == null:
		_raeumen(i)
		return
	b.t += delta
	if b.weg >= 0.0:           # er ist wach: nur noch die Farbe
		b.weg += delta
		if b.weg > FARBE_S:
			for m in b.farbe:
				if is_instance_valid(m):
					main.chips(m.global_position, (m.get_meta("farbe") as Color), 4)
			ton("platsch", p.global_position, -8.0, 1.3)
			_raeumen(i)
		return
	if ich_ab(p.global_position) > SICHT:
		return
	b.schnarch -= delta
	if b.schnarch < 0.0:
		b.schnarch = randf_range(3.6, 5.0)
		ton("sz_schnarch", p.global_position, -8.0, randf_range(0.9, 1.15))
	if b.has("t2"):
		_nest(p, b, delta)
	if b.has("t3"):
		_malen(p, b, delta)


## Das Nest wächst fest auf dem Kopf, dann schlüpfen zwei Vögel heraus und bleiben darin sitzen. Nichts kreist, nichts schwebt
func _nest(p: Node3D, b: Dictionary, delta: float) -> void:
	var war: float = b.t2
	b.t2 += delta
	var t: float = b.t2
	if not is_instance_valid(b.nest):
		return
	b.nest.scale = Vector3.ONE * clampf(0.25 + t * 0.12, 0.25, 1.0)
	if t < 8.0 and int(t / 1.4) != int(war / 1.4):
		ton("ritsch", p.global_position, -10.0, 1.6)
		main.chips(b.nest.global_position, Color(0.6, 0.42, 0.22), 3)
	for k in b.voegel.size():
		var v: Dictionary = b.voegel[k]
		var da := clampf((t - 7.0 - k * 1.2) * 2.0, 0.0, 1.0)
		if da > 0.0 and not v.n.visible:
			ton("bird", p.global_position, -4.0, 1.3)
		v.n.visible = da > 0.0
		v.n.scale = Vector3.ONE * maxf(0.01, da)
		v.n.rotation.y = 0.9 * sin(t * 0.9 + k * 2.0) + k * 0.6
		v.n.rotation.x = 0.25 * maxf(0.0, sin(t * 5.0 + k * 2.0) - 0.6)       # pickt und nickt


## Der Affe schleicht heran, taucht den Pinsel ein und setzt einen Klecks nach dem anderen
func _malen(p: Node3D, b: Dictionary, delta: float) -> void:
	b.t3 += delta
	var t: float = b.t3
	var a: Dictionary = b.affe
	var vorn: Vector3 = -main._flat(p.model.global_basis.z).normalized()
	var o: Vector3 = p.global_position + vorn * lerpf(3.0, 0.85, smoothstep(0.0, 2.2, t))
	var fertig: bool = b.farbe.size() >= KLECKSE.size()
	if fertig:
		o = p.global_position + vorn * 1.7
	a.n.global_position = a.n.global_position.lerp(o, minf(1.0, delta * 5.0))
	a.n.rotation.y = atan2(vorn.x, vorn.z)
	a.k.position.y = 0.08 * absf(sin(t * 10.0)) if t < 2.2 else 0.1 * absf(sin(t * (7.0 if fertig else 3.0)))
	a.arm_r.rotation.x = 2.3 + 0.5 * sin(t * 9.0) if not fertig and t > 2.2 else 0.5
	a.arm_l.rotation.x = 1.9 if fertig else 0.3
	a.kopf.rotation.z = 0.2 * sin(t * 1.6)
	if not fertig and t > 2.6 + b.farbe.size() * 1.5:
		var k: Array = KLECKSE[b.farbe.size()]
		var m := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 1.0
		sp.height = 2.0
		sp.radial_segments = 8
		sp.rings = 4
		m.mesh = sp
		m.material_override = fk.mat(k[3])
		m.set_meta("farbe", k[3])
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(p.head if k[0] else p.model).add_child(m)
		m.position = k[1]
		m.scale = Vector3(1.0, 1.0, 0.35) * float(k[2])
		b.farbe.append(m)
		ton("blubber", p.global_position + Vector3(0, 1.4, 0), -6.0, 1.3 + 0.1 * b.farbe.size())
		main.chips(m.global_position + vorn * 0.1, k[3], 5)
		if b.farbe.size() % 3 == 1:
			sagt(a, 1.6, tr(MALT[(int(b.t) + b.farbe.size()) % MALT.size()]), 3.4)


## Aufgewacht: Nest, Vögel und Affe fliegen in alle Richtungen
func _auf(i: int, war: int) -> void:
	if not bild.has(i):
		return
	var b: Dictionary = bild[i]
	var p = main._player(i)
	if fk.team.quatsch.tun.get(i, {}).get("dauer", 0.0) == 1e9:
		fk.team.quatsch.tun.erase(i)
	b.erase("t2")
	b.erase("t3")
	b.weg = 0.0
	if p == null:
		_raeumen(i)
		return
	p.model.rotation.x = 0.0
	p.model.rotation.z = 0.0
	var o: Vector3 = p.global_position
	for v in b.voegel:             # zur Seite weg, nie hinterher
		if not v.n.visible:
			v.n.queue_free()
			continue
		v.n.reparent(main)
		var weg_: Vector3 = v.n.global_position + p.model.global_basis.z.normalized() * 9.0 + Vector3(randf_range(-6, 6), 3.0, randf_range(-6, 6))
		bogen(v.n, v.n.global_position, weg_, 0.4, 0.9, v.n.queue_free)
	if war >= 2:
		ton("bird", o, 0.0, 1.5)
	b.voegel = []
	if b.has("nest"):
		var n: Node3D = b.nest
		b.erase("nest")
		if is_instance_valid(n):
			var von: Vector3 = n.global_position
			n.reparent(main)
			n.create_tween().tween_property(n, "rotation", Vector3(5.0, 3.0, 7.0), 0.9)
			bogen(n, von, main._flat(von) + Vector3(randf_range(-1.6, 1.6), 0.1, randf_range(-1.6, 1.6)), 1.5, 0.9, func(): main.chips(n.global_position, Color(0.6, 0.42, 0.22), 14))
			fort(n, 3.5)
	if b.has("affe"):
		var a: Dictionary = b.affe
		b.erase("affe")
		sagt(a, 1.6, tr(HUI.pick_random()), 2.0)
		ton("schnatter", o, 0.0, 1.3)
		var ri: Vector3 = main._flat(a.n.global_position - o).normalized()
		a.n.rotation.y = atan2(-ri.x, -ri.z)
		bogen(a.n, a.n.global_position, main._flat(a.n.global_position) + ri * 6.0, 1.2, 1.0, func():
			main.chips(a.n.global_position + Vector3(0, 0.4, 0), Color(0.35, 0.6, 0.25), 12)
			a.n.queue_free())
	if i == ich_id():
		if war >= 2:
			main.notify_local("Huch, du bist im Stehen eingeschlafen. Von deinem Kopf ist gerade ein Vogelnest gefallen." if b.farbe.is_empty() else "Du warst so still, dass die Affen dich angemalt haben. Die Farbe geht gleich wieder ab.")
	if b.farbe.is_empty():
		bild.erase(i)


func _raeumen(i: int) -> void:
	var b: Dictionary = bild[i]
	bild.erase(i)
	var weg_: Array = b.farbe + b.voegel.map(func(v): return v.n) + [b.get("nest")] + ([b.affe.n] if b.has("affe") else [])
	for n in weg_:
		if is_instance_valid(n):
			n.queue_free()


func selbsttest() -> Array:
	var f := []
	var i: int = ich_id()
	req_stufe(2)
	if stufe.has(i):
		f.append("faulpelz: Stufe übersprungen")
	for n in [1, 2, 3]:
		req_stufe(n)
		if int(stufe.get(i, 0)) != n:
			f.append("faulpelz: Stufe %d fehlt" % n)
	req_stufe(0)
	req_stufe(9)
	if stufe.has(i) or bild.has(i):
		f.append("faulpelz: wacht nicht auf")
	main.overlay_kind = "team"
	if darf_stehen(main.local_player):
		f.append("faulpelz: schläft im Fenster ein")
	main.overlay_kind = ""
	return f


func posen() -> void:
	main.shot_posen.append(["faulpelz", func():
		main.day_time = 0.42
		main._pose(Vector3(0, 0.3, 296), Vector3(0, 0.3, 290), 0.0)
		for n in [1, 2, 3]:
			stufe_fx(ich_id(), n)
		bildkamera(Vector3(1.9, 1.9, 293.0), Vector3(0, 1.35, 296))
		await get_tree().create_timer(14.5).timeout])
	main.shot_posen.append(["faulpelz_wach", func():
		stufe_fx(ich_id(), 0)
		await get_tree().create_timer(0.45).timeout])
	main.shot_posen.append(["faulpelz_aus", func(): bildkamera(Vector3.ZERO, Vector3.ZERO, true)])
