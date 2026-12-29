extends "res://spassort.gd"
## Runde 219: was zur Bühnenkleidung dazukommt, als Netze aus dem Code (figurbau.gd "extra"): Ketten, Nieten und eine lange Mähne zum Schütteln,
## dazu das angemalte Gesicht. Die Schminke bleibt drauf, bis man sie abwäscht, auch im Camp.
## Gemerkt: main.prog.bandgesicht {Name: [Muster ab 1, Farbe 1, Farbe 2]}, 0 = nichts. Der Host prüft.

const BK := preload("res://baukasten.gd")
const BAU := preload("res://figurbau.gd")
const FARBE := [["Weiß", "f6f3ea"], ["Schwarz", "1c1a22"], ["Rot", "d8322f"], ["Orange", "f08a24"], ["Gelb", "ffd23c"], ["Grün", "4caf3e"], ["Türkis", "2cc0b4"], ["Blau", "2f6fe0"], ["Lila", "8a48d8"],
	["Rosa", "ff7ab8"], ["Braun", "7a4a28"], ["Silber", "b9c2cc"]]
const B := 16                   # Kästchen im Gesicht, breit und hoch
const NAMEN := ["Rock-Stern", "Tiger", "Blitz", "Waschbär", "Schmetterling", "Wilde Streifen", "Totenkopf", "Kunterbunt"]
## 1 und 2 sind die zwei Farben, Punkt ist Haut. Die Augen liegen in Zeile 6 bis 8, Spalte 3 bis 5 und 10 bis 12
const MUSTER := [
	["................", "................", ".........1......", ".........1......", "........121.....", ".......12221....", "....1111222111..", ".....12222221...", "......122221....", "......122221....", ".....1221.221...", ".....11....11...", "................", "................", "................", "................"],
	["......1..1......", "..1...1..1...1..", "..11..1..1..11..", "...11..11..11...", "................", "................", "11............11", "111..........111", "................", "11............11", "1111........1111", ".22..........22.", "11............11", "111..........111", "..1..........1..", "................"],
	["................", "..........11....", ".........121....", "........121.....", ".......1221.....", "......122111....", ".....1222221....", "......111221....", "........121.....", ".......121......", "......121.......", ".....121........", ".....11.........", "................", "................", "................"],
	["................", "................", "................", "..1111....1111..", ".111111..111111.", "1111111..1111111", "1111111..1111111", "1111111..1111111", ".11111....11111.", "..222......222..", "...2........2...", "................", "................", "................", "................", "................"],
	["................", "11............11", "1211........1121", "12211......11221", "122211....112221", ".12221.22.12221.", ".12221.22.12221.", "..1221.22.1221..", "...111.22.111...", "...111.22.111...", "..1221....1221..", "..1221....1221..", "...11......11...", "................", "................", "................"],
	["................", "................", "................", "................", "................", "................", "................", "................", "................", "1111111..1111111", "1111111..1111111", "................", "2222222..2222222", "................", "................", "................"],
	["................", "..111111111111..", ".11111111111111.", "1111111111111111", "1122222112222211", "1122222112222211", "1122222112222211", "1122222112222211", "1112221111222111", "1111111221111111", "1111112222111111", ".11111111111111.", ".12121212121212.", "..121212121212..", "................", "................"],
	["12121212........", "21212121........", "12121212........", "21212121........", "12121212........", "21212121........", "12121212........", "21212121........", "........12121212", "........21212121", "........12121212", "........21212121", "........12121212", "........21212121", "................", "................"]]

static var netz_da := {}
static var _tief: Array = []    # wie weit vorn das Gesicht an jedem Eck ist, INF = daneben

var probe: Array = []
var bild: SubViewportContainer
var dreher: Node3D
var figur := {}


# ---------------------------------------------------------------- Netze

## Ein Netz mit einer Fläche je Farbe, der Name sagt figurbau.gd, woraus es ist. teile: {Name: [Baukasten, Farbe]}
static func _netz(key: String, teile: Dictionary) -> ArrayMesh:
	var me := ArrayMesh.new()
	for n in teile:
		var b: RefCounted = teile[n][0]
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = b.ecken
		a[Mesh.ARRAY_NORMAL] = b.norm
		me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		var m := StandardMaterial3D.new()
		m.resource_name = n
		m.albedo_color = Color(teile[n][1])
		me.surface_set_material(me.get_surface_count() - 1, m)
	netz_da[key] = me
	return me


## Glieder einer Kette am Weg entlang, jedes zweite steht hochkant
static func _kette(b: RefCounted, weg: Array, glied: float) -> void:
	for i in weg.size() - 1:
		var p: Vector3 = weg[i]
		var q: Vector3 = weg[i + 1]
		var r := (q - p).normalized()
		var quer := r.cross(Vector3.FORWARD if i % 2 == 0 else r.cross(Vector3.FORWARD)).normalized()
		var m := (p + q) * 0.5
		for s in [-1.0, 1.0]:
			b.rohr([m + quer * s * glied - r * glied * 1.3, m + quer * s * glied + r * glied * 1.3], [glied * 0.45], 3, Color.WHITE)
			b.rohr([m + r * s * glied * 1.3 - quer * glied, m + r * s * glied * 1.3 + quer * glied], [glied * 0.45], 3, Color.WHITE)


## Punkt auf dem Rumpf, etwas vor der Kleidung. w = 0 vorn, PI/2 rechts
static func _rumpf(y: float, w: float, ab: float) -> Vector3:
	var i := 0
	while i < BAU.RINGE.size() - 2 and y > BAU.RINGE[i + 1][0]:
		i += 1
	var u: Array = BAU.RINGE[i]
	var o: Array = BAU.RINGE[i + 1]
	var t := clampf((y - float(u[0])) / (float(o[0]) - float(u[0])), 0.0, 1.0)
	var tief := 2 if cos(w) > 0.0 else 3
	return Vector3(sin(w) * (lerpf(u[1], o[1], t) + ab), y, -cos(w) * (lerpf(u[tief], o[tief], t) + ab))


static func _dorn(b: RefCounted, m: Vector3, hin: Vector3, r: float, lang: float) -> void:
	b.loft([BK.ring(m, r, 5, hin), BK.ring(m + hin * lang, r * 0.08, 5, hin)], Color.WHITE)


## Aus look.aussehen: die Stücke zu "Ketten", "Naht" ... als Liste für figurbau
static func extras(art: String) -> Array:
	if not netz_da.has(art + "Torso"):
		var metall := BK.new(2)
		var leder := BK.new(3)
		match art:
			"Ketten":
				for k in 3:   # drei Halsketten, jede hängt tiefer
					var weg := []
					for i in 15:
						var w := lerpf(-1.15, 1.15, i / 14.0)
						weg.append(_rumpf(1.2 - (0.1 + 0.11 * k) * cos(w * 1.35), w, 0.075))
					_kette(metall, weg, 0.017)
				metall.kiste(_rumpf(0.86, 0.0, 0.1), Vector3(0.09, 0.11, 0.02), Color.WHITE, Vector3(0, 0, PI / 4))
				for s in [-1.0, 1.0]:   # und eine an der Hose
					var weg := []
					for i in 9:
						var w := lerpf(0.5, 1.7, i / 8.0)
						weg.append(_rumpf(0.66 - 0.12 * sin(PI * i / 8.0), w * s, 0.06))
					_kette(metall, weg, 0.016)
				for s in [-1.0, 1.0]:   # Schulterstücke mit Dornen
					var m := Vector3(s * 0.34, 1.19, 0.0)
					leder.kiste(m, Vector3(0.24, 0.06, 0.3), Color.WHITE, Vector3(0, 0, -s * 0.42), 0.8)
					for z in [-0.09, 0.0, 0.09]:
						for x in [-0.055, 0.05]:
							_dorn(metall, m + Vector3(x, 0.03 - s * x * 0.42, z), Vector3(s * 0.42, 1, 0).normalized(), 0.024, 0.1)
				for i in 14:   # Nietengürtel
					metall.kugel(_rumpf(0.62, TAU * i / 14.0, 0.06), 0.02, Color.WHITE, 5, 3)
		_netz(art + "Torso", {"Metall": [metall, "c9d0d8"], "Leder": [leder, "1d1b22"]})
		for s in [-1.0, 1.0]:
			var m2 := BK.new(4)
			var l2 := BK.new(5)
			l2.loft([BK.ring(Vector3(s * 0.012, -0.41, 0), 0.105, 8), BK.ring(Vector3(s * 0.012, -0.3, 0), 0.112, 8)], Color.WHITE, false, false)
			for i in 8:
				var w := TAU * i / 8.0
				_dorn(m2, Vector3(s * 0.012 + cos(w) * 0.1, -0.355, sin(w) * 0.1), Vector3(cos(w), 0, sin(w)), 0.02, 0.07)
			_netz(art + ("ArmL" if s < 0 else "ArmR"), {"Metall": [m2, "c9d0d8"], "Leder": [l2, "1d1b22"]})
	return ["Torso", "ArmL", "ArmR"].map(func(t): return {"teil": t, "key": art + t, "datei": "", "netz": "Niete", "mesh": netz_da[art + t]})


## Eine Mähne bis über die Schultern. Sie gehört zur Rolle Haar und schwingt darum mit (figur.gdshader)
static func maehne() -> Dictionary:
	if not netz_da.has("maehne"):
		var b := BK.new(6)
		for i in 21:
			var w := lerpf(0.75, TAU - 0.75, i / 20.0)   # vorn bleibt das Gesicht frei
			var r := Vector3(sin(w), 0, -cos(w))
			var lang := 0.62 + 0.09 * sin(i * 2.7)
			var o := r * 0.17 + Vector3(0, 0.27, 0.02)
			b.rohr([o, r * 0.3 + Vector3(0, 0.12, 0.02), r * 0.335 + Vector3(0, -0.12, 0.03), r * (0.35 + 0.02 * sin(i * 5.0)) + Vector3(0, 0.27 - lang, 0.05)], [0.05, 0.062, 0.055, 0.012], 5, Color.WHITE)
		_netz("maehne", {"Haar": [b, "8a4b22"]})
	return {"teil": "Head", "key": "maehne", "datei": "", "netz": "HaarMaehne", "mesh": netz_da["maehne"]}


## Wo das Gesicht an diesem Eck ist: von vorn auf den Kopf geschaut
static func _gesicht(main: Node) -> Array:
	if not _tief.is_empty():
		return _tief
	var dr: PackedVector3Array = main.glb_mesh(BAU.GLB, "Haut_Head").get_faces()
	for y in B + 1:
		for x in B + 1:
			var p := Vector3(lerpf(-0.235, 0.235, float(x) / B), lerpf(0.3, -0.17, float(y) / B), -2.0)
			var best := INF
			for i in range(0, dr.size(), 3):
				var t = Geometry3D.ray_intersects_triangle(p, Vector3(0, 0, 1), dr[i], dr[i + 1], dr[i + 2])
				if t != null:
					best = minf(best, t.z)
			_tief.append(Vector3(p.x, p.y, best))
	return _tief


## Die Schminke als dünne Schicht auf der Haut
static func schminke(main: Node, g: Array) -> Dictionary:
	var key := "g%d_%d_%d" % [g[0], g[1], g[2]]
	if not netz_da.has(key):
		var ecke := _gesicht(main)
		var bs := {"1": BK.new(1), "2": BK.new(1)}
		var ab := Vector3(0, 0, -0.007)
		for y in B:
			for x in B:
				var z: String = MUSTER[g[0] - 1][y][x]
				if z == ".":
					continue
				var q := [ecke[y * (B + 1) + x], ecke[y * (B + 1) + x + 1], ecke[(y + 1) * (B + 1) + x + 1], ecke[(y + 1) * (B + 1) + x]]
				if q.any(func(v): return v.z == INF) or q.any(func(v): return absf(v.z - q[0].z) > 0.09):
					continue
				bs[z].viereck(q[0] + ab, q[1] + ab, q[2] + ab, q[3] + ab, Color.WHITE, Vector3(q[0].x, q[0].y, 1.0))
		var teile := {}
		for i in 2:
			if not bs[str(i + 1)].ecken.is_empty():
				teile["Schminke%d" % i] = [bs[str(i + 1)], FARBE[g[1 + i]][1]]
		_netz(key, teile)
	return {"teil": "Head", "key": key, "datei": "", "netz": "Schminke", "mesh": netz_da[key]}


static func gueltig(g: Array) -> bool:
	return g.size() == 3 and g.all(func(x): return x is int or x is float) and int(g[0]) >= 0 and int(g[0]) <= MUSTER.size() and int(g[1]) >= 0 and int(g[1]) < FARBE.size() and int(g[2]) >= 0 and int(g[2]) < FARBE.size()


## Aus look.aussehen: alles, was dieser Spieler zusätzlich trägt. dazu: ["Ketten", "Maehne"]
func fuer(wer: String, dazu: Array) -> Array:
	var ex := []
	for d in dazu:
		if d == "Maehne":
			ex.append(maehne())
		else:
			ex.append_array(extras(d))
	var g: Array = probe if not probe.is_empty() and wer == fk.ich() and main.overlay_kind == "fk_" + str(name) else gesicht(wer)
	if int(g[0]) > 0:
		ex.append(schminke(main, g))
	return ex


func gesicht(wer: String) -> Array:
	var g = main.prog.get("bandgesicht", {}).get(wer, [0, 0, 0])
	return g.map(func(x): return int(x)) if g is Array and gueltig(g) else [0, 0, 0]


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_gesicht(g: Array) -> void:
	if multiplayer.is_server():
		malen_lassen(main._sender(), g)


func malen_lassen(s: int, g: Array) -> bool:
	if main._player(s) == null or not gueltig(g):
		return false
	var d: Dictionary = main.prog.get("bandgesicht", {}).duplicate(true)
	if int(g[0]) == 0:
		d.erase(main._pname(s))
	else:
		d[main._pname(s)] = g.map(func(x): return int(x))
	main.prog["bandgesicht"] = d
	main.sync_prog.rpc(main.prog)
	return true


# ---------------------------------------------------------------- Fenster

func kachel(o: Control) -> void:
	var g: Node = main.guistil
	var m: int = gesicht(fk.ich())[0]
	g.kachel(o, "bk_1", g.GOLD, "Gesicht anmalen", tr("Du bist angemalt: %s. Alle können es sehen.") % tr(NAMEN[m - 1]) if m > 0 else tr("Streifen, Stern oder Blitz: Mal dir für die Bühne das Gesicht an."), [["Anmalen", true, func():
		probe = gesicht(fk.ich())
		if probe[0] == 0:
			probe = [1, 7, 4]
		fk.oeffnen(self, main.dorf.spot_pos())]])


func fill() -> void:
	main.overlay_title.text = "GESICHT ANMALEN"
	if probe.is_empty():
		probe = gesicht(fk.ich())
	var g: Node = main.guistil
	var sp: Array = g.zwei_spalten(main.overlay_body, 270.0)
	_bild()
	sp[0].add_child(bild)
	var v: Node = sp[1]
	var ra: GridContainer = g.raster(v, 3 if main.mobile else 4)
	for i in NAMEN.size():
		_knopf(ra, NAMEN[i], probe[0] == i + 1, func(): _setze(0, i + 1))
	for k in 2:
		var zeile := GridContainer.new()
		zeile.columns = 6   # am Handy ist jede Farbe so breit wie ein Finger
		zeile.add_theme_constant_override("h_separation", 4)
		zeile.add_theme_constant_override("v_separation", 4)
		v.add_child(zeile)
		for i in FARBE.size():
			_farbknopf(zeile, i, k + 1)
	var r: GridContainer = g.raster(v, 3)
	_knopf(r, "Überrasch mich", false, func():
		probe = [randi_range(1, MUSTER.size()), randi() % FARBE.size(), randi() % FARBE.size()]
		main.play_sfx("boing", null, -10.0, 1.3)
		_neu())
	_knopf(r, "Abwaschen", false, func():
		req_gesicht.rpc_id(1, [0, 0, 0])
		main.play_sfx("platsch", null, -8.0)
		main.open_overlay(""))
	_knopf(r, "Fertig!", true, func():
		req_gesicht.rpc_id(1, probe)
		main.play_sfx("perfekt", null, -8.0)
		main.open_overlay(""))


func _knopf(an: Node, t: String, da: bool, cb: Callable) -> void:
	var b: Button = main._btn(an, t, true, cb)
	b.custom_minimum_size = Vector2(0, 52)
	b.clip_text = true   # sonst schiebt ein langes Wort das Fenster am Handy aus dem Bild
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not da:
		b.theme_type_variation = "TabButton"


func _farbknopf(an: Node, i: int, k: int) -> void:
	var da: bool = probe[k] == i
	var b: Button = main._btn(an, "✓" if da else "", true, func(): _setze(k, i))
	b.custom_minimum_size = Vector2(44, 48)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.set_meta("finger", main.FINGER_ENG)
	var c := Color(FARBE[i][1])
	for z in [["normal", 0.0], ["hover", 0.15], ["pressed", 0.0], ["focus", 0.0]]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = c.lightened(z[1])
		sb.set_corner_radius_all(9)
		sb.corner_detail = 1
		sb.set_border_width_all(4 if da else 2)
		sb.border_color = Color(1.0, 0.84, 0.3) if da else Color(0.16, 0.09, 0.04)
		b.add_theme_stylebox_override(z[0], sb)
	for z in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(z, Color(0.15, 0.08, 0.03) if c.get_luminance() > 0.45 else Color.WHITE)


func _setze(k: int, i: int) -> void:
	probe[k] = i
	main.play_sfx("st_patsch", null, -10.0, randf_range(1.2, 1.5))
	_neu()


func _neu() -> void:
	if bild and is_instance_valid(bild) and bild.get_parent():
		bild.get_parent().remove_child(bild)
	main._fill_overlay()


## Der eigene Kopf, groß von vorn
func _bild() -> void:
	if bild == null or not is_instance_valid(bild):
		bild = SubViewportContainer.new()
		bild.stretch = true
		bild.custom_minimum_size = Vector2(250, 230)
		bild.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sv := SubViewport.new()
		sv.own_world_3d = true
		sv.transparent_bg = true
		bild.add_child(sv)
		dreher = Node3D.new()
		sv.add_child(dreher)
		var k := Camera3D.new()
		k.fov = 30.0
		sv.add_child(k)
		k.look_at_from_position(Vector3(0.35, 1.68, -2.1), Vector3(0, 1.54, 0))
		var sonne := DirectionalLight3D.new()
		sonne.rotation = Vector3(-0.5, PI - 0.5, 0)
		sonne.light_energy = 1.3
		sv.add_child(sonne)
		var we := WorldEnvironment.new()
		we.environment = Environment.new()
		we.environment.background_mode = Environment.BG_CLEAR_COLOR
		we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		we.environment.ambient_light_color = Color(0.8, 0.78, 0.74)
		sv.add_child(we)
		figur = {}
	if not figur.is_empty():
		figur.n.free()
	var lp = main.local_player
	figur = BAU.bauen(main, dreher, main.look.aussehen(fk.ich(), lp.skin if lp else 0, lp))


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	for i in MUSTER.size():
		if MUSTER[i].size() != B or MUSTER[i].any(func(z): return z.length() != B):
			f.append("bandnieten: Muster %d ist nicht %d mal %d" % [i, B, B])
			continue
		var m: ArrayMesh = schminke(main, [i + 1, 2, 4]).mesh
		if m.get_surface_count() < 1 or m.get_faces().size() < 3 * 2 * 24:
			f.append("bandnieten: %s bleibt nicht auf dem Gesicht" % NAMEN[i])
	for e in extras("Ketten") + [maehne()]:
		var n: int = e.mesh.get_faces().size() / 3
		if n < 40 or n > 3600:
			f.append("bandnieten: %s hat %d Dreiecke" % [e.key, n])
	var alt = main.prog.get("bandgesicht")
	var ich: int = main._my_id()
	if malen_lassen(ich, [99, 0, 0]) or malen_lassen(ich, [1, 2]) or not malen_lassen(ich, [2, 3, 4]) or gesicht(fk.ich()) != [2, 3, 4] or not malen_lassen(ich, [0, 0, 0]) or gesicht(fk.ich())[0] != 0:
		f.append("bandnieten: Schminke wird falsch geprüft")
	if alt == null:
		main.prog.erase("bandgesicht")
	else:
		main.prog["bandgesicht"] = alt
	return f


func posen() -> void:
	main.shot_posen.append(["bg_fenster", func():
		if fk.bandheld.spiele:
			fk.bandheld.weg(main._my_id())
			await get_tree().create_timer(0.8).timeout
		probe = [5, 7, 4]
		await fk.zeig_fenster(self, main.dorf.spot_pos())])
