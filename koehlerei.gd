extends Node
## Update 113 Köhlerei + Lehmofen (Adrian: beides). Ein eigener Köhlerplatz neben der Schmiede:
## - Meiler: [E] Holzstapel aufschichten (12 Stämme aus dem Holzlager), [E] mit Erde abdecken, dann raucht er 4 Minuten.
##   Wird der Rauch dünn und bläulich, ist er fertig: [E] aufbrechen = 10 Holzkohle ins Rohstoff-Regal (Team).
## - Lehmofen: [E] 4 Stämme rein = 3 Holzkohle in 50 s (schneller, kleiner). Am Lehmtrog [E] Lehm stechen:
##   4 Lehm = 4 Ziegel. Ziegel bauen den Ofen aus (Palette [E]): Stufe 2/3 brennt Ofen UND Meiler schneller.
## - Glut-Esse: [E] 3 Holzkohle = 10 Minuten gehärtete Klingen, +15 % Schaden fürs ganze Team.
## Holzkohle hat Nutzen: Esse, Kettensägen-Sprit (Holzgas, handwerk.gd), Verkauf, Kunden. Nichts brennt, nichts ist gefährlich.
## Daten: main.prog.koehl {m: {s, t}, o: {s, t}, lehm, st, esse}. Modell: art/handwerk.py.

var main: Node
var headless := DisplayServer.get_name() == "headless"
const GLB := "res://models/handwerk.glb"
const PLATZ := AABB(Vector3(-4.7, 0.1, -3.4), Vector3(9.2, 3.1, 6.3))
const MEILER := Vector3(-2.4, 0.03, 0.4)
const OFEN := Vector3(2.4, 0.84, -0.2)
const TROG := Vector3(3.7, 0.5, -1.7)
const PALETTE := Vector3(2.0, 0.18, -1.6)
const ESSE := Vector3(0.2, 0.86, -1.2)
const KISTE := Vector3(0.3, 0.1, 2.4)
const SCHILD := Vector3(0.95, 1.95, -3.25)
const MEILER_HOLZ := 12
const MEILER_KOHLE := 10
const MEILER_ZEIT := 240.0
const OFEN_HOLZ := 4
const OFEN_KOHLE := 3
const OFEN_ZEIT := 50.0
const ZIEGEL_N := 4
const ZIEGEL_ZEIT := 40.0
const STUFE_FAKTOR := [1.0, 0.7, 0.5]
const AUSBAU := [10, 25]
const ESSE_KOHLE := 3
const ESSE_ZEIT := 600.0
const ESSE_MULT := 1.15

var node: Node3D
var stapel: Node3D
var erde: Node3D
var kohle_h: Node3D
var tuer: Node3D
var glut: Node3D
var esse_glut: Node3D
var balg: Node3D
var ziegel_anker: Node3D
var kohle_anker: Node3D
var schild: Label3D
var rauch_m: CPUParticles3D
var rauch_o: CPUParticles3D
var rauch_e: CPUParticles3D
var licht_o: OmniLight3D
var sig := ""
var platz_t := 0.0
var platziert := 0
var srv_t := 0.0
var erde_k := 0.0     # 0..1 Erde-Kuppel wächst beim Abdecken
var anim_t := 0.0


func k() -> Dictionary:
	if not main.prog.has("koehl"):
		main.prog["koehl"] = {"m": {"s": "leer", "t": 0.0}, "o": {"s": "leer", "t": 0.0}, "lehm": 0, "st": 0, "esse": 0.0}
	return main.prog.koehl


func stufe() -> int:
	return clampi(int(k().get("st", 0)), 0, 2)


func meiler_dauer() -> float:
	return MEILER_ZEIT * STUFE_FAKTOR[stufe()]


func ofen_dauer(art: String) -> float:
	return (OFEN_ZEIT if art == "kohle" else ZIEGEL_ZEIT) * STUFE_FAKTOR[stufe()]


func jetzt() -> float:
	return Time.get_unix_time_from_system()


## 0..1 wie weit ein Brand ist
func fortschritt(d: Dictionary, dauer: float) -> float:
	return clampf((jetzt() - float(d.get("t", 0.0))) / maxf(1.0, dauer), 0.0, 1.0)


func esse_an() -> bool:
	return float(k().get("esse", 0.0)) > jetzt()


## Team-Schaden (main.tool_dmg): gehärtete Klingen aus der Esse
func dmg_mult() -> float:
	return ESSE_MULT if main.prog.has("koehl") and esse_an() else 1.0


# ---------------------------------------------------------------- Bauen + Platz

func bauen() -> void:
	node = Node3D.new()
	node.name = "Koehlerplatz"
	main.add_child(node)
	var m := MeshInstance3D.new()
	m.mesh = main.glb_mesh(GLB, "Koehlerplatz")
	node.add_child(m)
	stapel = _teil("MeilerStapel", MEILER)
	erde = _teil("MeilerErde", MEILER)
	kohle_h = _teil("MeilerKohle", MEILER)
	tuer = _teil("OfenTuer", Vector3(2.07, 0.84, -0.36))
	glut = _teil("OfenGlut", Vector3(2.4, 0.84, -0.245))
	esse_glut = _teil("EsseGlut", ESSE)
	balg = _teil("Blasebalg", Vector3(0.2, 0.45, 0.1))
	ziegel_anker = Node3D.new()
	ziegel_anker.position = PALETTE
	node.add_child(ziegel_anker)
	kohle_anker = Node3D.new()
	kohle_anker.position = KISTE
	node.add_child(kohle_anker)
	var body := StaticBody3D.new()
	node.add_child(body)
	for b in [[Vector3(3.6, 1.8, 3.6), MEILER + Vector3(0, 0.9, 0)], [Vector3(2.6, 1.9, 2.4), Vector3(2.4, 0.95, 1.0)],
			[Vector3(1.0, 0.5, 1.4), TROG + Vector3(0, -0.25, 0)], [Vector3(1.1, 0.85, 0.9), Vector3(0.2, 0.42, -1.2)],
			[Vector3(1.0, 0.55, 0.7), Vector3(0.3, 0.27, 2.4)], [Vector3(1.2, 0.6, 1.3), Vector3(-1.15, 0.3, -2.55)],
			[Vector3(0.2, 2.2, 0.2), Vector3(0.95, 1.1, -3.1)]]:
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = b[0]
		cs.shape = bx
		cs.position = b[1]
		body.add_child(cs)
	schild = Label3D.new()
	schild.font = main.font_bold
	schild.text = "KÖHLEREI"
	schild.font_size = 36
	schild.pixel_size = 0.0045
	schild.modulate = Color(0.25, 0.14, 0.06)
	schild.outline_size = 0
	schild.position = SCHILD
	schild.rotation.y = PI
	node.add_child(schild)
	if not headless:
		rauch_m = _rauch(MEILER + Vector3(0, 1.6, 0), 1.0, 26)
		rauch_o = _rauch(Vector3(2.7, 2.25, 1.6), 0.15, 12)
		rauch_e = _rauch(Vector3(0.2, 3.05, -1.2), 0.12, 8)
		licht_o = OmniLight3D.new()
		licht_o.light_color = Color(1.0, 0.55, 0.2)
		licht_o.light_energy = 1.2
		licht_o.omni_range = 3.5
		licht_o.position = OFEN + Vector3(0, 0, -0.6)
		node.add_child(licht_o)
	_platz()


func _teil(nm: String, pos: Vector3) -> Node3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(GLB, nm)
	mi.position = pos
	node.add_child(mi)
	return mi


## Rauch: graue, weiche Kugeln steigen auf (kein Feuer, nur Rauch)
func _rauch(pos: Vector3, radius: float, amount: int) -> CPUParticles3D:
	var e := CPUParticles3D.new()
	e.amount = amount
	e.lifetime = 4.0
	var sm := SphereMesh.new()
	sm.radius = 0.25
	sm.height = 0.5
	sm.radial_segments = 6
	sm.rings = 3
	e.mesh = sm
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color(0.75, 0.75, 0.75, 0.55)
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	e.material_override = mt
	e.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	e.emission_sphere_radius = radius
	e.direction = Vector3.UP
	e.spread = 15.0
	e.gravity = Vector3(0.25, 0.6, 0)
	e.initial_velocity_min = 0.3
	e.initial_velocity_max = 0.8
	e.scale_amount_min = 0.6
	e.scale_amount_max = 1.6
	e.scale_amount_curve = Curve.new()
	e.scale_amount_curve.add_point(Vector2(0, 0.5))
	e.scale_amount_curve.add_point(Vector2(1, 1.6))
	e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	e.position = pos
	e.emitting = false
	node.add_child(e)
	return e


## Freier Platz neben der Schmiede, Vorderseite zur Camp-Mitte (nichts darf ineinander stecken)
func _platz() -> void:
	var c: Vector3 = main.station_pos.get("schmiede", main.CENTER)
	var alle: Array = main.find_children("*", "MeshInstance3D", true, false)
	var best := 1e9
	var wahl := c
	var dw := 0.0
	for abst in [11.0, 13.0, 15.5, 18.0, 21.0, 25.0, 30.0]:
		for w in 20:
			var ang := w * TAU / 20.0 + 0.4
			var p: Vector3 = c + Vector3(cos(ang), 0, sin(ang)) * float(abst)
			p.y = 0
			node.position = p
			var zu: Vector3 = Vector3(main.CENTER.x, 0, main.CENTER.z) - p
			node.rotation.y = atan2(-zu.x, -zu.z) if zu.length() > 1.0 else 0.0
			var s: float = main.stationen._treffer(node, alle, PLATZ).size() * 1000.0 + p.distance_to(c)
			if s < best:
				best = s
				wahl = p
				dw = node.rotation.y
	node.position = wahl
	node.rotation.y = dw


# ---------------------------------------------------------------- Ablauf

func _process(delta: float) -> void:
	if node == null or not main.in_game:
		return
	platz_t += delta
	if (platziert == 0 and platz_t > 5.5) or (platziert == 1 and platz_t > 9.0):  # nach Bäumen, Regal, Holzhof und Deko
		platziert += 1
		_platz()
	if multiplayer.is_server():
		srv_t -= delta
		if srv_t <= 0.0:
			srv_t = 1.0
			_srv_tick()
	if headless:
		return
	anim_t += delta
	var d := k()
	var s := str([d, main.prog.get("regal", {}).get("ziegel", 0), main.prog.get("regal", {}).get("kohle", 0)])
	if s != sig:
		sig = s
		_haufen()
	var ms: String = d.m.s
	erde_k = move_toward(erde_k, 1.0 if ms == "brennt" else 0.0, delta * 0.8)
	erde.visible = erde_k > 0.01
	erde.scale = Vector3(1.0, maxf(0.05, erde_k), 1.0) * lerpf(0.85, 1.0, erde_k)
	stapel.visible = ms == "stapel" or (ms == "brennt" and erde_k < 0.95)
	kohle_h.visible = ms == "fertig"
	var pm := fortschritt(d.m, meiler_dauer())
	rauch_m.emitting = ms == "brennt" and erde_k > 0.6
	if rauch_m.emitting:  # dicker weißer Rauch, am Ende dünn und bläulich = fertig
		(rauch_m.material_override as StandardMaterial3D).albedo_color = Color(0.82, 0.82, 0.8, 0.6).lerp(Color(0.55, 0.65, 0.85, 0.3), smoothstep(0.7, 1.0, pm))
	var os: String = d.o.s
	rauch_o.emitting = os != "leer" and os != "fertig_kohle" and os != "fertig_ziegel"
	glut.visible = rauch_o.emitting
	licht_o.visible = glut.visible
	licht_o.light_energy = 1.0 + 0.3 * sin(anim_t * 5.0)
	tuer.rotation.y = lerp_angle(tuer.rotation.y, -0.45 if glut.visible else (-1.9 if os.begins_with("fertig") else 0.0), minf(1.0, delta * 4.0))
	var ea := esse_an()
	esse_glut.visible = ea
	rauch_e.emitting = ea
	balg.rotation.x = (sin(anim_t * 3.0) * 0.12 - 0.08) if ea else 0.0
	_karte()


## Server: Brände werden fertig
func _srv_tick() -> void:
	var d := k()
	var neu := false
	if str(d.m.s) == "brennt" and fortschritt(d.m, meiler_dauer()) >= 1.0:
		d.m.s = "fertig"
		neu = true
		main.notify.rpc("Der Meiler ist durch! Der Rauch ist bläulich. Am Köhlerplatz [E] aufbrechen.")
	for art in ["kohle", "ziegel"]:
		if str(d.o.s) == art and fortschritt(d.o, ofen_dauer(art)) >= 1.0:
			d.o.s = "fertig_" + art
			neu = true
	if neu:
		main.sync_prog.rpc(main.prog)


## Kohle in der Kiste und Ziegel auf der Palette wachsen mit dem Vorrat im Regal
func _haufen() -> void:
	for a in [ziegel_anker, kohle_anker]:
		for c in a.get_children():
			c.queue_free()
	var r: Dictionary = main.prog.get("regal", {})
	var nz := mini(int(r.get("ziegel", 0)), 36)
	for i in nz:
		var z := MeshInstance3D.new()
		z.mesh = main.glb_mesh(GLB, "ZiegelStein")
		var lage := i / 12
		var j := i % 12
		var quer := lage % 2 == 1
		z.position = Vector3(-0.42 + (j % 4) * 0.28, lage * 0.085, -0.22 + (j / 4) * 0.14) if not quer else Vector3(-0.42 + (j % 4) * 0.28, lage * 0.085, 0.22 - (j / 4) * 0.14)
		ziegel_anker.add_child(z)
	var nk := mini(int(r.get("kohle", 0)), 30)
	for i in nk:
		var s := MeshInstance3D.new()
		s.mesh = main.glb_mesh(GLB, "KohleStueck")
		s.position = Vector3(-0.36 + (i % 5) * 0.18, 0.02 + (i / 15) * 0.09, -0.2 + ((i / 5) % 3) * 0.2)
		s.rotation.y = i * 1.7
		kohle_anker.add_child(s)


# ---------------------------------------------------------------- Interaktion

func _schaut(reich: float, wo: Vector3) -> float:
	var lp = main.local_player
	if node == null or lp == null or lp.cam == null or main.overlay_kind != "" or main.build_mode:
		return -1.0
	var ziel: Vector3 = node.global_transform * wo
	if main._flat(lp.global_position).distance_to(main._flat(ziel)) > reich:
		return -1.0
	var co: Vector3 = lp.cam.global_position
	var fw: Vector3 = -lp.cam.global_transform.basis.z
	var dt := fw.dot((ziel - co).normalized())
	return dt if dt > 0.84 else -1.0


## Was angeschaut wird: meiler / ofen / trog / palette / esse / kiste (der genaueste Blick gewinnt)
func blick() -> String:
	var best := ""
	var bd := -1.0
	for e in [["meiler", MEILER + Vector3(0, 1.0, 0), 4.5], ["ofen", OFEN, 3.6], ["trog", TROG, 3.0], ["palette", PALETTE + Vector3(0, 0.2, 0), 3.0], ["esse", ESSE, 3.2], ["kiste", KISTE + Vector3(0, 0.3, 0), 3.0]]:
		var d := _schaut(float(e[2]), e[1])
		if d > bd:
			bd = d
			best = e[0]
	return best


func target(_pos: Vector3) -> Array:
	var b := blick()
	return ["koehl", b] if b != "" else []


func prompt(t: Array) -> String:
	var d := k()
	match str(t[1]):
		"meiler":
			match str(d.m.s):
				"leer":
					return "[E] Holzstapel aufschichten (%d Stämme aus dem Holzlager)" % MEILER_HOLZ
				"stapel":
					return "[E] Mit Erde abdecken und anzünden"
				"brennt":
					return "Der Meiler raucht noch %s" % _rest(d.m, meiler_dauer())
				"fertig":
					return "[E] Meiler aufbrechen: %d Holzkohle" % MEILER_KOHLE
		"ofen":
			match str(d.o.s):
				"leer":
					return "[E] Kohle brennen (%d Stämme rein)" % OFEN_HOLZ
				"kohle", "ziegel":
					return "Der Ofen brennt %s noch %s" % ["Kohle" if d.o.s == "kohle" else "Ziegel", _rest(d.o, ofen_dauer(str(d.o.s)))]
				_:
					return "[E] Ofen ausräumen: %s" % ("%d Holzkohle" % OFEN_KOHLE if d.o.s == "fertig_kohle" else "%d Ziegel" % ZIEGEL_N)
		"trog":
			return "[E] Lehm stechen (%d / %d im Ofen)" % [int(d.get("lehm", 0)), ZIEGEL_N] if str(d.o.s) == "leer" else "Erst wenn der Ofen leer ist"
		"palette":
			if stufe() >= 2:
				return "Der Lehmofen ist ganz ausgebaut."
			return "[E] Ofen ausbauen: %d Ziegel (Ofen und Meiler brennen schneller)" % AUSBAU[stufe()]
		"esse":
			if esse_an():
				return "Die Esse glüht noch %d Min." % ceili((float(d.esse) - jetzt()) / 60.0)
			return "[E] Esse anheizen: %d Holzkohle = 10 Min. +15 %% Schaden fürs Team" % ESSE_KOHLE
		"kiste":
			var n := int(main.prog.get("regal", {}).get("kohle", 0))
			return "[E] Holzkohle in den Rucksack (%d), zum Verkaufen oder für den Kessel" % mini(n, 10) if n > 0 else "Die Kohle-Kiste ist leer."
	return ""


func _rest(d: Dictionary, dauer: float) -> String:
	var s := maxi(0, int(dauer * (1.0 - fortschritt(d, dauer))))
	return "%d:%02d" % [s / 60, s % 60]


func use(t: Array) -> void:
	var w := str(t[1])
	if main.handwerk:  # kurzer Handgriff in Ich-Sicht
		main.handwerk.griff({"meiler": "schaufel", "trog": "schaufel", "esse": "pumpen"}.get(w, "greifen"))
	req_tat.rpc_id(1, w)


@rpc("any_peer", "call_local", "reliable")
func req_tat(was: String) -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var p = main._player(s)
	if p == null or node == null or main._flat(p.global_position).distance_to(main._flat(node.global_position)) > 12.0:
		return
	var d := k()
	var msg := ""
	match was:
		"meiler":
			match str(d.m.s):
				"leer":
					if main.wood_store < MEILER_HOLZ:
						main._tell(s, "Im Holzlager sind nur %d Stämme. Der Meiler braucht %d. Tipp: Holzhof-Hebel auf EINLAGERN." % [main.wood_store, MEILER_HOLZ])
						return
					main.wood_store -= MEILER_HOLZ
					main._fill_racks()
					d.m = {"s": "stapel", "t": 0.0}
					msg = "%s hat den Meiler aufgeschichtet." % main._pname(s)
					fx.rpc("stapel")
				"stapel":
					d.m = {"s": "brennt", "t": jetzt()}
					msg = "%s hat den Meiler abgedeckt. Jetzt raucht er %d Minuten." % [main._pname(s), int(meiler_dauer() / 60.0)]
					fx.rpc("abdecken")
				"fertig":
					d.m = {"s": "leer", "t": 0.0}
					_kohle_rein(s, MEILER_KOHLE)
					msg = "%s hat den Meiler aufgebrochen: %d Holzkohle ins Regal!" % [main._pname(s), MEILER_KOHLE]
					fx.rpc("kohle_m")
				_:
					return
		"ofen":
			match str(d.o.s):
				"leer":
					if main.wood_store < OFEN_HOLZ:
						main._tell(s, "Im Holzlager sind zu wenig Stämme (%d nötig)." % OFEN_HOLZ)
						return
					main.wood_store -= OFEN_HOLZ
					main._fill_racks()
					d.o = {"s": "kohle", "t": jetzt()}
					fx.rpc("ofen")
				"fertig_kohle":
					d.o = {"s": "leer", "t": 0.0}
					_kohle_rein(s, OFEN_KOHLE)
					fx.rpc("kohle_o")
				"fertig_ziegel":
					d.o = {"s": "leer", "t": 0.0}
					_regal_add("ziegel", ZIEGEL_N)
					main._role_xp(s, "koehler", float(ZIEGEL_N) * 0.5)
					fx.rpc("ziegel")
				_:
					return
		"trog":
			if str(d.o.s) != "leer":
				return
			d.lehm = int(d.get("lehm", 0)) + 1
			if int(d.lehm) >= ZIEGEL_N:
				d.lehm = 0
				d.o = {"s": "ziegel", "t": jetzt()}
				msg = "%s hat Ziegel in den Lehmofen geschoben." % main._pname(s)
			fx.rpc("lehm")
		"palette":
			if stufe() >= 2:
				return
			var n: int = AUSBAU[stufe()]
			if main.hat(s, "ziegel") < n:
				main._tell(s, "Für den Ausbau fehlen Ziegel: %d / %d. Lehm stechen, im Ofen brennen!" % [main.hat(s, "ziegel"), n])
				return
			main.nimm(s, "ziegel", n)
			main._send_inv(s)
			d.st = stufe() + 1
			msg = "%s hat den Lehmofen ausgebaut: Stufe %d! Ofen und Meiler brennen schneller." % [main._pname(s), stufe() + 1]
			fx.rpc("ausbau")
		"esse":
			if esse_an():
				return
			if main.hat(s, "kohle") < ESSE_KOHLE:
				main._tell(s, "Die Esse braucht %d Holzkohle (du hast %d). Brenn welche im Meiler oder Ofen!" % [ESSE_KOHLE, main.hat(s, "kohle")])
				return
			main.nimm(s, "kohle", ESSE_KOHLE)
			main._send_inv(s)
			d.esse = jetzt() + ESSE_ZEIT
			msg = "%s hat die Esse angeheizt: 10 Minuten gehärtete Klingen, +15 %% Schaden fürs Team!" % main._pname(s)
			fx.rpc("esse")
		"kiste":
			var r: Dictionary = main.prog.get("regal", {})
			var n := mini(int(r.get("kohle", 0)), 10)
			if n <= 0:
				return
			r.kohle = int(r.kohle) - n
			main._give(s, "kohle", n)
			fx.rpc("kiste")
		_:
			return
	if msg != "":
		main._send_team(0, msg)
	else:
		main.sync_prog.rpc(main.prog)


func _regal_add(item: String, n: int) -> void:
	var r: Dictionary = main.prog.get("regal", {})
	r[item] = int(r.get(item, 0)) + n
	main.prog.regal = r


func _kohle_rein(s: int, n: int) -> void:
	n += main.role_lvl(s, "koehler") / 5  # Köhler-Rolle: +1 Kohle je 5 Stufen
	_regal_add("kohle", n)
	main._role_xp(s, "koehler", float(n))


@rpc("authority", "call_local", "reliable")
func fx(was: String) -> void:
	if headless or node == null:
		return
	var gt := node.global_transform
	match was:
		"stapel":  # Stämme fliegen vom Holzlager auf den Meiler
			var von: Vector3 = main.station_pos.get("truhe", gt * Vector3(0, 0, -8)) + Vector3(0, 1.5, 0)
			if von.distance_to(gt.origin) > 40.0:
				von = gt * Vector3(0, 4.0, -7.0)
			for i in 6:
				_flieg("MeilerScheit", von, gt * (MEILER + Vector3(0, 1.0, 0)), i * 0.12, 0.8)
			main.play_sfx("klack", gt * MEILER, -4.0, 0.8)
		"abdecken":
			main.play_sfx("step_erde", gt * MEILER, 0.0, 0.7)
			main.chips(gt * (MEILER + Vector3(0, 1.2, 0)), Color(0.35, 0.25, 0.15), 18)
		"kohle_m", "kohle_o":
			var a: Vector3 = gt * (MEILER + Vector3(0, 0.4, 0) if was == "kohle_m" else OFEN)
			for i in 8:
				_flieg("KohleStueck", a, gt * (KISTE + Vector3(0, 0.3, 0)), i * 0.07, 0.6)
			main.chips(a, Color(0.1, 0.1, 0.1), 16)
			main.float_text(a + Vector3(0, 1.4, 0), "+%d Holzkohle" % (MEILER_KOHLE if was == "kohle_m" else OFEN_KOHLE), Color(0.85, 0.85, 0.85), 70)
			main.play_sfx("rassel", a, -2.0, 0.8)
		"ofen":
			for i in 4:
				_flieg("MeilerScheit", gt * (OFEN + Vector3(0, 1.5, -2.0)), gt * OFEN, i * 0.1, 0.5)
			main.play_sfx("creak", gt * OFEN, -3.0, 0.9)
		"lehm":
			_flieg("LehmKlumpen", gt * TROG, gt * OFEN, 0.0, 0.5)
			main.play_sfx("slap", gt * TROG, -4.0, 0.8)
		"ziegel":
			for i in ZIEGEL_N:
				_flieg("ZiegelStein", gt * OFEN, gt * (PALETTE + Vector3(0, 0.3, 0)), i * 0.1, 0.5)
			main.play_sfx("holzblock", gt * PALETTE, -2.0, 0.9)
		"ausbau":
			main.confetti_at(gt * (OFEN + Vector3(0, 1.0, 1.0)))
			main.play_sfx("buy", gt * OFEN)
		"kiste":
			main.play_sfx("rassel", gt * KISTE, -4.0, 1.1)
		"esse":
			main.play_sfx("bell", gt * ESSE, -2.0, 0.7)
			main.chips(gt * ESSE, Color(1.0, 0.6, 0.2), 14)


func _flieg(teil: String, a: Vector3, b: Vector3, warte: float, dauer: float) -> void:
	var l := MeshInstance3D.new()
	l.mesh = main.glb_mesh(GLB, teil)
	main.add_child(l)
	l.global_position = a
	l.visible = false
	var mitte: Vector3 = (a + b) * 0.5 + Vector3(0, 2.5, 0)
	var tw := l.create_tween()
	tw.tween_interval(warte)
	tw.tween_callback(func(): l.visible = true)
	tw.tween_method(func(t: float):
		l.global_position = a.lerp(mitte, t).lerp(mitte.lerp(b, t), t)
		l.rotation += Vector3(0.2, 0.15, 0), 0.0, 1.0, dauer)
	tw.tween_callback(l.queue_free)


func _karte() -> void:
	var st = main.stationen
	var b := blick()
	if st == null or b == "":
		return
	var d := k()
	var s := "[b]Köhlerei[/b]  ·  Holz wird zu Holzkohle\n"
	match b:
		"meiler":
			s += "Meiler: [b]%s[/b]" % {"leer": "leer", "stapel": "aufgeschichtet, abdecken!", "brennt": "raucht, noch " + _rest(d.m, meiler_dauer()), "fertig": "fertig, aufbrechen!"}.get(str(d.m.s), "")
			s += "\n%d Stämme = %d Holzkohle in %d Min. Bläulicher Rauch heißt: fertig." % [MEILER_HOLZ, MEILER_KOHLE, int(meiler_dauer() / 60.0)]
		"ofen", "trog", "palette":
			s += "Lehmofen Stufe [b]%d[/b] / 3  ·  brennt %d %% schneller" % [stufe() + 1, int(round((1.0 / STUFE_FAKTOR[stufe()] - 1.0) * 100.0))]
			s += "\nKohle: %d Stämme = %d Holzkohle in %d s.  Ziegel: %d Lehm stechen = %d Ziegel." % [OFEN_HOLZ, OFEN_KOHLE, int(ofen_dauer("kohle")), ZIEGEL_N, ZIEGEL_N]
			s += "\nZiegel im Regal: [b]%d[/b]%s" % [int(main.prog.get("regal", {}).get("ziegel", 0)), ("  ·  Ausbau: %d Ziegel" % AUSBAU[stufe()]) if stufe() < 2 else ""]
		"esse":
			s += "Glut-Esse: %d Holzkohle härten die Klingen. 10 Min. +15 %% Schaden fürs ganze Team." % ESSE_KOHLE
			if esse_an():
				s += "\n[b]Glüht noch %d Min.[/b]" % ceili((float(d.esse) - jetzt()) / 60.0)
		"kiste":
			s += "Holzkohle im Regal: [b]%d[/b]\nFür die Esse, als Kettensägen-Sprit (Holzgas) oder zum Verkaufen." % int(main.prog.get("regal", {}).get("kohle", 0))
	st.fremd = [node.global_transform * Vector3(0, 2.6, 0), main.icon_tex("item_kohle"), s]


## Prüf-Hilfe (--u113check)
func pruef() -> Array:
	return main.stationen._treffer(node, main.find_children("*", "MeshInstance3D", true, false), PLATZ)
