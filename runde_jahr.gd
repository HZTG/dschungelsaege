extends Node
## Neue Runde: Jede Runde ab der zweiten ist ein anderes Jahr. Der Host würfelt eins aus ARTEN (keins doppelt, bevor alle dran waren),
## und überall an den Straßen im Camp und an den Waldwegen wachsen andere Dinge. Alle reagieren, wenn jemand vorbeiläuft:
## Pilze federn, Glockenblumen spielen im Vorbeigehen das Lied vom Runden-Chor, Laternen leuchten auf, Zwerge schauen dir nach, Riesenblumen drehen sich.
## Stand: main.prog.runde {jahr, jahr_nr: Runde, in der es gewürfelt wurde, jahre: [schon gehabt]}. Der Rest passiert auf jedem Rechner selbst.

const GLB := "res://models/runde2.glb"
const ARTEN := {
	"pilze": ["Das Jahr der Pilze", "Überall wachsen Riesenpilze. Lauft mal dagegen. Sie federn!", "Pilz"],
	"glocken": ["Das Jahr der Glockenblumen", "Überall blühen Glockenblumen. Wer an ihnen vorbeiläuft, spielt ein Lied.", "Glocke"],
	"laternen": ["Das Jahr der Laternen", "Überall wachsen Laternen aus dem Boden. Nachts leuchten sie euch den Weg.", "Laterne"],
	"zwerge": ["Das Jahr der Gartenzwerge", "Überall stehen Gartenzwerge. Niemand hat sie aufgestellt. Sie schauen euch nach.", "Zwerg"],
	"blumen": ["Das Jahr der Riesenblumen", "Überall wachsen Riesenblumen mit Gesicht. Sie freuen sich, wenn ihr kommt.", "Blume"]}
const ZWERG_SAGT := ["Ich bin gar nicht da.", "Weitergehen. Hier gibt es nichts zu sehen.", "Schicke Axt. Darf ich mal? Nein? Schade.", "Psst! Der Zwerg da drüben ist nicht echt.", "Ich stand gestern noch woanders.", "Nicht umdrehen!"]
const SICHT := 75.0
const REICH := 1.7
const JE := 3                  # so viele stehen zusammen
const ABSTAND_WALD := 24.0
const ABSTAND_CAMP := 5.0
const Chor := preload("res://runde_chor.gd")

var main: Node
var runde: Node
var headless := DisplayServer.get_name() == "headless"
var gruppen: Array = []        # [[Vector3, ...]] alle Stellen dieser Runde
var da := {}                   # Nummer der Gruppe -> {n, d: [{n, p, t, drin}], l: Licht, b: Blase}
var _stand := ""
var takt := 0.0
var lied_i := 0
var zwerg_t := 0.0


func jahr() -> String:
	var r = main.prog.get("runde")
	return str(r.get("jahr", "")) if r is Dictionary and main.season >= 2 and ARTEN.has(r.get("jahr", "")) else ""


## Host: ein neues Jahr würfeln
func wuerfeln() -> void:
	var r: Dictionary = runde.d()
	var gehabt: Array = r.get("jahre", [])
	var frei: Array = ARTEN.keys().filter(func(k): return not k in gehabt)
	if frei.is_empty():
		gehabt = [r.get("jahr", "")]
		frei = ARTEN.keys().filter(func(k): return not k in gehabt)
	r["jahr"] = frei[randi() % frei.size()]
	r["jahre"] = gehabt + [r.jahr]
	r["jahr_nr"] = main.season


## Host, eine Weile nach dem Neustart
func ansagen() -> void:
	if jahr() != "":
		main._send_team(0, ARTEN[jahr()][0] + "! " + ARTEN[jahr()][1])  # als Ganzes in en.json, jeder liest es in seiner Sprache


# ================================================================ Wo etwas steht: alle rechnen dasselbe aus

## Auf der Wiese, nicht weit von einer Straße, und nie vor einer Tür oder Tafel
func _camp_frei(p: Vector3) -> bool:
	return main.LP.auf_strasse(p, 7.0) and main.lplan.gruen(p) and not main.lplan.deko_nah(p, 0.6) and not [Vector3.ZERO, Vector3(1.4, 0, 0), Vector3(-1.4, 0, 0), Vector3(0, 0, 1.4), Vector3(0, 0, -1.4)].any(func(v): return main.LP.davor(p + v))


func _wald_frei(p: Vector3, z: int) -> bool:
	return not main._on_trail(p, 2.5) and not main._blocked(p, z) and not main._tree_near(p, 1.0) and not main.draussen.spaet.frei_halten(p, 1.0) and not main.draussen.ww.frei_halten(p)


func stellen() -> Array:
	var aus := []
	var halb := int(main.ZR[0] / ABSTAND_CAMP)
	for i in range(-halb, halb + 1):
		for j in range(-halb, halb + 1):
			for v in 4:  # im Kästchen die erste freie Stelle
				var p: Vector3 = main.LP.MITTE + Vector3(i + 0.25 * (v % 2 * 2 - 1) * (1 + (i + j) % 2), 0, j + 0.25 * (v / 2 * 2 - 1)) * ABSTAND_CAMP
				if p.distance_to(main.LP.MITTE) < main.ZR[0] - 3.0 and _camp_frei(p):
					aus.append([p])
					break
	for k in main.TRAILS:
		var r: float = main.ZR[0] + 16.0 + k * 3.0
		var n := 0
		while r < main.ZR[main.MAX_ZONE] - 12.0:
			for v in 8:  # links oder rechts, sonst ein Stück weiter
				var g := _reihe(k, r + (v / 2) * 4.0, 1.0 if (n + k + v) % 2 == 0 else -1.0)
				if g.size() == JE or v == 7 and not g.is_empty():
					aus.append(g)
					break
			r += ABSTAND_WALD
			n += 1
	return aus


## Drei Stück nebeneinander am Weg k, so viele davon Platz haben
func _reihe(k: int, r: float, seite: float) -> Array:
	var a: Vector3 = main.zonen._weg_punkt(k, r)
	var laengs: Vector3 = (main.zonen._weg_punkt(k, r + 1.0) - a).normalized()
	var quer := Vector3(-laengs.z, 0, laengs.x) * seite
	var g := []
	for i in JE:
		var p: Vector3 = main._flat(a + laengs * (i - 1) * 1.9 + quer * (3.2 + 0.4 * (i % 2)))
		if _wald_frei(p, main.zone_at(p)):
			g.append(p)
	return g


# ================================================================ Bauen und abbauen

func _weg() -> void:
	for i in da:
		da[i].n.queue_free()
	da = {}


func _setzen(i: int) -> void:
	var w := Node3D.new()
	w.name = "Jahr%d" % i
	main.add_child(w)
	var g := {"n": w, "d": [], "l": null, "b": null}
	for j in gruppen[i].size():
		var klein: int = (i + j) % 2
		var mi := MeshInstance3D.new()
		mi.mesh = main.glb_mesh(GLB, "Jahr%s%d" % [ARTEN[_stand.get_slice("|", 0)][2], klein])
		mi.material_override = main.zonen.blick_stoff
		mi.position = gruppen[i][j]
		var gr: float = 1.0 + 0.12 * ((i * 7 + j * 3) % 4)
		mi.scale = Vector3.ONE * gr
		mi.rotation.y = i * 1.7 + j * 2.3
		mi.visibility_range_end = SICHT
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		w.add_child(mi)
		g.d.append({"n": mi, "g": gr, "t": 9.0, "drin": false, "klein": klein})
	if _stand.begins_with("laternen") and (gruppen[i].size() > 1 or i % 3 == 0):
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.72, 0.4)
		l.omni_range = 7.0
		l.position = gruppen[i][gruppen[i].size() / 2] + Vector3(0, 1.9, 0)
		l.distance_fade_enabled = true
		l.distance_fade_begin = 35.0
		l.distance_fade_length = 10.0
		w.add_child(l)
		g.l = l
	da[i] = g


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty():
		return
	takt -= delta
	if takt <= 0.0:
		takt = 0.4
		if multiplayer.is_server() and main.season >= 2 and int(runde.d().get("jahr_nr", 0)) != main.season:
			wuerfeln()
			runde.insel.sync()
		if not headless:
			_nachsehen()
	if not headless and not da.is_empty():
		_leben(delta)


func _nachsehen() -> void:
	var soll := "%s|%d" % [jahr(), main.season]
	if soll != _stand:
		_stand = soll
		_weg()
		gruppen = stellen() if jahr() != "" else []
	var lp = main.local_player
	if gruppen.is_empty() or lp == null:
		return
	var wo: Vector3 = main._flat(lp.global_position)
	for i in gruppen.size():
		var ab: float = wo.distance_to(gruppen[i][0])
		if da.has(i) and ab > SICHT + 12.0:
			da[i].n.queue_free()
			da.erase(i)
		elif not da.has(i) and ab < SICHT:
			_setzen(i)


# ================================================================ Leben

func _leben(delta: float) -> void:
	zwerg_t -= delta
	var leute: Array = main.players_node.get_children().map(func(p): return p.global_position)
	var art := _stand.get_slice("|", 0)
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null:
		return
	for i in da:
		var g: Dictionary = da[i]
		var fern: bool = cam.global_position.distance_to(gruppen[i][0]) > 30.0
		if g.l:
			g.l.light_energy = lerpf(g.l.light_energy, 1.5 if main.is_night() else 0.0, minf(1.0, delta * 2.0))
		if fern:
			continue
		for e in g.d:
			e.t += delta
			var p: Vector3 = e.n.position
			var nah := Vector3.INF
			for q: Vector3 in leute:
				if q.distance_to(p) < nah.distance_to(p):
					nah = q
			var ab := Vector2(nah.x - p.x, nah.z - p.z).length() if nah != Vector3.INF else 99.0
			var drin := ab < REICH and absf(nah.y - p.y) < 3.0
			if drin and not e.drin:
				_an(art, g, e, nah)
			e.drin = drin or e.drin and ab < REICH + 0.5
			_bewegen(art, e, nah, ab, delta)


func _an(art: String, g: Dictionary, e: Dictionary, wer: Vector3) -> void:
	e.t = 0.0
	var p: Vector3 = e.n.position
	match art:
		"pilze":
			main.play_sfx("boing", p, -6.0, 1.5 if e.klein else 1.0)
			main.chips(p + Vector3(0, 1.0, 0), Color(1, 0.95, 0.8), 8)
			var lp = main.local_player
			if e.klein == 0 and lp and lp.global_position.distance_to(wer) < 0.1 and lp.is_on_floor():
				lp.velocity.y = 6.5
		"glocken":
			main.play_sfx("marimba", p, 2.0, pow(2.0, float(Chor.LIED[lied_i]) / 12.0))
			lied_i = (lied_i + 1) % Chor.LIED.size()
		"laternen":
			main.play_sfx("pling", p, -8.0, 0.8 + 0.2 * e.klein)
			main.chips(p + Vector3(0.3, 1.8, 0), Color(1.0, 0.8, 0.35), 10)
			if g.l:
				g.l.light_energy = 5.0
		"zwerge":
			main.play_sfx("kicher", p, -7.0, 1.7 + 0.2 * e.klein)
			if zwerg_t <= 0.0:
				zwerg_t = 7.0
				if g.b == null:
					g.b = main.funktionen.blase(g.n, 0.0)
				var b: Label3D = g.b
				b.text = ZWERG_SAGT[randi() % ZWERG_SAGT.size()]
				b.position = p + Vector3(0, 2.5, 0)
				b.visible = true
				g.n.get_tree().create_timer(3.5).timeout.connect(func():
					if is_instance_valid(b):
						b.visible = false)
		"blumen":
			main.play_sfx("raschel", p, -4.0, 1.3)
			for k in 2:
				main.chips(p + Vector3(0, 1.6, 0), [Color(1.0, 0.82, 0.3), Color(0.95, 0.45, 0.6)][k], 8)


func _bewegen(art: String, e: Dictionary, nah: Vector3, ab: float, delta: float) -> void:
	var n: Node3D = e.n
	var zuck: float = exp(-e.t * 3.5) if e.t < 2.0 else 0.0
	var well := sin(e.t * 16.0) * zuck
	match art:
		"pilze":
			n.scale = Vector3(1.0 + well * 0.22, 1.0 - well * 0.35, 1.0 + well * 0.22) * e.g
		"glocken", "laternen":
			n.rotation.z = well * 0.22
		"zwerge":
			if ab < 9.0:
				n.rotation.y = lerp_angle(n.rotation.y, atan2(-(nah.x - n.position.x), -(nah.z - n.position.z)), minf(1.0, delta * 3.0))
			n.position.y = absf(sin(e.t * 9.0)) * 0.3 * zuck
		"blumen":
			if e.t < 1.2:
				n.rotation.y += delta * 9.0 * (1.2 - e.t)
			elif ab < 9.0:
				n.rotation.y = lerp_angle(n.rotation.y, atan2(-(nah.x - n.position.x), -(nah.z - n.position.z)), minf(1.0, delta * 2.0))
			n.scale = Vector3.ONE * e.g * (1.0 + well * 0.12)


# ================================================================ Prüfen und Bilder

func selbsttest() -> Array:
	var f := []
	var saison: int = main.season
	var r: Dictionary = runde.d()
	main.season = 1
	r["jahr"] = "pilze"
	if jahr() != "":
		f.append("jahr in runde 1")
	r.erase("jahr")
	r.erase("jahre")
	var folge := []
	for i in 12:
		main.season = 2 + i
		wuerfeln()
		folge.append(jahr())
	for i in range(1, 12):
		if folge[i] == folge[i - 1] or folge[i] == "":
			f.append("jahr doppelt %s" % [folge])
	if ARTEN.keys().any(func(k): return folge.slice(0, 5).count(k) != 1):
		f.append("jahr mischt nicht %s" % [folge])
	for k in ARTEN:
		if main.icon_tex("eck_jahr_" + k) == null or main.glb_mesh(GLB, "Jahr%s1" % ARTEN[k][2]) == null:
			f.append("jahr modell " + k)
	var g := stellen()
	var camp := g.filter(func(q): return main._flat(q[0]).distance_to(main._flat(main.CENTER)) < main.ZR[0]).size()
	print("JAHR Stellen: %d, im Camp %d" % [g.size(), camp])
	if g.size() < 150 or camp < 8:
		f.append("jahr zu wenig stellen %d camp %d" % [g.size(), camp])
	for k in ["jahr", "jahre", "jahr_nr"]:
		r.erase(k)
	main.season = saison
	return f


func posen() -> void:
	for k in ARTEN:
		for wald in [false, true]:
			main.shot_posen.append(["jahr_%s%s" % [k, "_wald" if wald else ""], _bild.bind(k, wald)])


func _bild(k: String, wald: bool) -> void:
	main.open_overlay("")
	main.season = 2
	main.unlocked_zone = 6
	main.day_time = 0.84 if k == "laternen" else 0.42
	main.world_event = ""
	main.draussen.klima.force = "trocken"
	runde.d().merge({"jahr": k, "jahr_nr": 2, "nr": 2}, true)
	_nachsehen()
	var innen := func(g): return g[0].distance_to(main.LP.MITTE) < main.ZR[0]
	var ziele: Array = gruppen.filter(func(g): return not innen.call(g) and g.size() == JE and main.zone_at(g[0]) == 2) if wald else gruppen.filter(innen)
	var b: Vector3 = ziele[ARTEN.keys().find(k) * 3 % ziele.size()][0]
	var a := b
	for w in 16:  # vom Weg aus gesehen
		a = b + Vector3(sin(w * TAU / 16.0), 0, cos(w * TAU / 16.0)) * 6.5
		if (main._on_trail(a, 1.0) if wald else main.LP.auf_strasse(a, -0.5)):
			break
	b.y = 1.0
	a.y = 0.2
	main._pose(a, b, -0.02)
	main.zonen.sofort(a)
	await get_tree().create_timer(1.5).timeout
	_nachsehen()
	var nah := [INF, null, null]
	for i in da:
		for e in da[i].d:
			var ab: float = e.n.position.distance_to(a.lerp(b, 0.25))
			if ab < nah[0]:
				nah = [ab, da[i], e]
	if nah[1]:
		_an(k, nah[1], nah[2], Vector3.INF)
	await get_tree().create_timer(0.2).timeout
	if not wald:
		for i in da:
			for t in main.stationen._treffer(da[i].n, main.find_children("*", "MeshInstance3D", true, false), AABB(gruppen[i][0] - Vector3(0.7, -0.4, 0.7), Vector3(1.4, 1.6, 1.4))):
				if main._flat(gruppen[i][0]).distance_to(main._flat(main.CENTER)) < main.ZR[0]:
					print("JAHRCHECK %d %s %s" % [i, gruppen[i][0], t.get_path()])
