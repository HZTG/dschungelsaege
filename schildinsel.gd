extends "res://spaet_ding.gd"
## Update 172 (v_40) Wandernde Insel: eine Schildkröte, so groß wie ein Dorf, mit vier Hütten auf dem Panzer. Sobald die Inseln offen sind, legt sie
## alle vier Spieltage für einen Tag neben dem Dschungel-Dorf an und schwimmt am Abend wieder fort. Über den Steg geht man hinauf.
## Wo sie ist, folgt nur aus Spieltag und Uhrzeit (beide sind für alle gleich): kein eigener Stand, wer dazukommt, sieht sie sofort richtig.
## Oben: Oma Kröt erzählt von der Reise und schenkt jedem einmal am Tag etwas, vorn krault man die Schildkröte. Wer abends noch oben ist, steht am Ufer.

const SGLB := "res://models/schildinsel.glb"
const JEDEN := 4             # Spieltage
const TAG := 2
const KOMMT := Vector2(0.24, 0.3)
const GEHT := Vector2(0.86, 0.93)
const H := 3.15              # Boden im Dorf
const U := Vector3(0.8562, 0, 0.5165)      # vom Dorf zur Schildkröte
const AUF := AABB(Vector3(-11.5, 1.0, -14), Vector3(23.0, 9.0, 28.0))
const HUETTEN := [[-4.2, -8.3, 1.9], [-7.4, -3.2, 2.0], [-5.2, 6.4, 1.8], [2.6, 9.0, 1.9]]   # wie in art/schildinsel.py (z umgedreht)
const PALMEN := [[-8.6, 2.4], [3.6, -9.6], [6.2, 6.4], [-8.9, 5.6]]
const OMA := Vector3(5, H, -3.3)
const HALS := Vector3(0.5, H + 0.7, -12.9)
const GESCHICHTEN := [
	"Gestern waren wir noch bei den Eisbergen. Da haben alle Hütten geklappert.",
	"Einmal hat sie hundert Jahre geschlafen. Da sind die Palmen gewachsen.",
	"Sie frisst nur Seetang. Aber wehe, jemand lässt einen Kuchen liegen!",
	"Wir haben keine Straße und keine Haltestelle. Wir sind die Haltestelle.",
	"Mein Mann wollte mal ans Steuer. Es gibt aber gar kein Steuer.",
	"Wenn sie niest, haben wir alle frisch gewaschene Wäsche.",
]

var d: Node
var zwang := -1.0            # nur für Bilder und Tests: 0 = fort, 1 = angelegt
var kopf: Node3D
var lider: Node3D
var steg: Node3D
var flossen: Array = []
var leute: Array = []
var fest_n: Array = []       # Kollision, nur wenn sie angelegt hat
var spritz: CPUParticles3D
var blase: Label3D
var blase_t := 0.0
var kraul := 0.0
var takt := 0.0
var war_da := false
var geschichte := 0


## 0 = weit draußen, 1 = angelegt
func nahe() -> float:
	if zwang >= 0.0:
		return zwang
	if not main.inseln_open():
		return 0.0
	var u: float = main.day_time
	var tag: int = d.klima.tage()
	if d.insel.runde.an("nacht"):  # dort gibt es keinen Tag: sie kommt am Abend und bleibt bis zum Morgen
		var v := fposmod(u - 0.82, 1.0) / 0.42
		return smoothstep(0.02, 0.12, v) * (1.0 - smoothstep(0.88, 0.98, v)) if posmod(tag + int(u > 0.5), JEDEN) == TAG else 0.0
	if posmod(tag, JEDEN) != TAG:
		return 0.0
	return smoothstep(KOMMT.x, KOMMT.y, u) * (1.0 - smoothstep(GEHT.x, GEHT.y, u))


func angelegt() -> bool:
	return nahe() > 0.999


func liegeplatz() -> Vector3:
	return main.INSELN[0].pos + U * 43.0


## Bogen vom offenen Meer (Osten) bis ans Ufer. Fort schwimmt sie rückwärts, genau so wieder hinaus
func stelle(k: float) -> Transform3D:
	var hin := Vector3(-U.z, 0, U.x)       # so schaut sie, wenn sie angelegt hat: zum Floß
	var c := liegeplatz()
	var b := c - hin * 18.0
	var a := Vector3(230, 0, -1272)
	var p := a.lerp(b, k).lerp(b.lerp(c, k), k)
	var v := (b - a).lerp(c - b, k).normalized()
	return Transform3D(Basis(v.cross(Vector3.UP), Vector3.UP, -v), p)


func xf() -> Transform3D:
	return node.global_transform if node else stelle(nahe())


func mitte() -> Vector3:
	return xf().origin


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or main.local_player == null:
		return
	uhr += delta
	var k := nahe()
	takt -= delta
	if takt <= 0.0:
		takt = 0.5
		if multiplayer.is_server() and angelegt() != war_da and zwang < 0.0:
			war_da = not war_da
			if war_da and not main.prog.has("schild172"):
				main.prog["schild172"] = 1
				main._send_team(0, "Neben dem Dschungel-Dorf legt eine Insel an. Sie hat Augen! Heute Abend schwimmt sie weiter.")
		var soll: bool = k > 0.0 and not headless and main.local_player.global_position.z < -1140.0
		if soll and node == null:
			errichten()
		elif not soll and node != null:
			if k <= 0.0 and steg.visible and oben():  # über die Abfahrt hinweg geschlafen: sie ist einfach fort
				_an_land()
			node.queue_free()
			node = null
	if node:
		_leben(delta, k)


func errichten() -> void:
	node = Node3D.new()
	node.name = "WanderInsel"
	main.add_child(node)
	node.global_transform = stelle(nahe())
	lichter = []
	bauen()


func _ding(mesh: String, p: Vector3, eltern: Node3D = null, ry := 0.0) -> MeshInstance3D:
	var mi := teil_aus(SGLB, mesh, p, ry, eltern)
	if mi.mesh.get_aabb().size.length() > 4.0:
		mi.visibility_range_end = 400.0
	return mi


func bauen() -> void:
	_ding("Panzer", Vector3.ZERO)
	steg = _ding("Steg", Vector3.ZERO)
	kopf = _ding("Kopf", Vector3(0, 0.4, -15.2))
	lider = _ding("Lider", Vector3.ZERO, kopf)
	flossen = []
	for f in [["Flosse", Vector3(11, 0, -9), -0.25], ["FlosseH", Vector3(9.5, 0, 12), 0.35]]:
		for s in [1.0, -1.0]:
			var n := _ding(f[0], Vector3(f[1].x * s, f[1].y, f[1].z), null, f[2] * s)
			n.scale.x = s
			flossen.append(n)
	leute = [_ding("Oma", OMA, null, PI), _ding("Fischer", Vector3(-3, H, 2.6)), _ding("Kind", Vector3(1.4, H, 0))]
	_kollision()
	for p in [Vector3(-1, H + 1.0, -0.3), Vector3(5, H + 2.6, 0), Vector3(-4, H + 2.8, 4)]:
		licht(p, Color(1.0, 0.8, 0.45), 9.0, 2.0)
	spritz = staub(Vector3(0, -0.2, -17), Color(0.85, 0.95, 1.0), 40, 1.4, Vector3(0, 3.0, -1.5), 5.0, 0.3, 6.0)
	blase = main.funktionen.blase(node, 0.0)
	blase.visible = false


func _kollision() -> void:
	fest_n = []
	var punkte := PackedVector3Array()
	for i in 28:
		var w := i * TAU / 28.0
		punkte.append(Vector3(cos(w) * 11.06, H, sin(w) * 13.43))
		punkte.append(Vector3(cos(w) * 14.0, 0.4, sin(w) * 17.0))
	var rumpf := ConvexPolygonShape3D.new()
	rumpf.points = punkte
	fest_n.append(form(rumpf))
	for h in HUETTEN:
		fest_n.append(rohr(h[2] + 0.1, 3.4, Vector3(h[0], H, h[1])))
	for p in PALMEN:
		fest_n.append(rohr(0.3, 3.0, Vector3(p[0], H, p[1])))
	fest_n.append(kiste(Vector3(2.9, 1.1, 1.3), Vector3(5, H + 0.55, -5)))
	var l := Vector2(7.9, H - 0.02).length()
	fest_n.append(kiste(Vector3(l, 0.2, 2.4), Vector3(14.65, H * 0.5 - 0.02, 0), null, Vector3(0, 0, -atan2(H - 0.02, 7.9))))
	var a := PackedVector3Array()   # Geländer, am Steg offen
	var b := PackedVector3Array()
	for i in 36:
		var w := 0.2 + i * (TAU - 0.4) / 35.0
		a.append(Vector3(cos(w) * 10.85, H, sin(w) * 13.18))
		b.append(Vector3(cos(w) * 10.85, H + 1.3, sin(w) * 13.18))
	fest_n.append(band(a, b))


func _leben(delta: float, k: float) -> void:
	var da := k > 0.999
	if steg.visible != da or fest_n[0].disabled == da:
		steg.visible = da
		for c in fest_n:
			c.disabled = not da
		if da:
			ton("sz_wal", kopf.global_position, 6.0, 0.6)
		elif oben():
			_an_land()
	if not da:
		node.global_transform = stelle(k)
		node.position.y = 0.18 * sin(uhr * 0.9)
	else:
		node.global_transform = stelle(1.0)
	an(spritz, not da)
	for i in 4:
		flossen[i].rotation.z = (0.05 * sin(uhr * 0.8) if da else 0.4 * sin(uhr * 1.7 + (1.2 if i > 1 else 0.0))) * (1.0 if i % 2 == 0 else -1.0)
	kraul = maxf(0.0, kraul - delta)
	kopf.rotation.x = lerpf(kopf.rotation.x, 0.12 if kraul > 0.0 else 0.04 * sin(uhr * 0.6), minf(1.0, delta * 2.0))
	kopf.rotation.y = lerpf(kopf.rotation.y, 0.55 if kraul > 0.0 else 0.22 * sin(uhr * 0.31), minf(1.0, delta * 1.5))
	lider.visible = kraul > 0.0 or fmod(uhr, 5.1) < 0.22
	for i in 2:
		leute[i].rotation.z = 0.06 * sin(uhr * 2.0 + i)
	var w := uhr * 0.9  # das Kind rennt ums Feuer
	leute[2].position = Vector3(-1 + cos(w) * 2.5, H + absf(sin(uhr * 7.0)) * 0.14, -0.3 + sin(w) * 2.5)
	leute[2].rotation.y = -w + PI
	if blase_t > 0.0:
		blase_t -= delta
		blase.visible = blase_t > 0.0
	if fmod(uhr, 0.5) < delta:
		for li in lichter:
			li.visible = main.is_night() or main.day_time > 0.72


func _an_land() -> void:
	main.teleport_to(main.INSELN[0].pos + U * 21.0 + Vector3(0, 0.3, 0))
	main.notify_local("Die Schildkröte schwimmt weiter. Oma Kröt winkt dir vom Panzer aus nach.")


func oben() -> bool:
	return AUF.has_point(hier(main.local_player.global_position))


func _sieht(p: Vector3, reich: float) -> bool:
	return d.schaut(node.global_transform * p, reich, 0.75)


func target(_pos := Vector3.ZERO) -> Array:
	if node == null or not angelegt() or not oben():
		return []
	if _sieht(OMA + Vector3(0, 1.0, 0), 4.0):
		return ["c3", self, "oma"]
	return ["c3", self, "kraul"] if _sieht(HALS, 3.6) else []


func prompt(t: Array) -> String:
	return "[E] Mit Oma Kröt reden" if t[2] == "oma" else "[E] Die Schildkröte am Hals kraulen"


func use(t: Array) -> void:
	req.rpc_id(1, t[2])


@rpc("any_peer", "call_local", "reliable")
func req(was: String) -> void:
	var s: int = main._sender()
	var pl: Node3D = main._player(s)
	if not multiplayer.is_server() or pl == null or not angelegt() or not was in ["oma", "kraul"]:
		return
	if (stelle(1.0) * (OMA if was == "oma" else HALS)).distance_to(pl.global_position) > 7.0:
		return
	if was == "oma":
		geschichte = (geschichte + 1) % GESCHICHTEN.size()
		if not d.spaet.lohn(s, 925, 8.0, "bernstein", 1, 1, "Oma Kröt schenkt dir etwas von ihrer Reise."):  # 925: eigener Zähler, Wert der Zone 25
			main._tell(s, "Oma Kröt hat dir heute schon etwas geschenkt. Sie erzählt aber gern weiter.")
	fx.rpc(was, [geschichte])


@rpc("authority", "call_local", "reliable")
func fx(was: String, dat: Array) -> void:
	if node == null:
		return
	if was == "oma":
		blase.text = GESCHICHTEN[clampi(int(dat[0]), 0, GESCHICHTEN.size() - 1)]
		blase.position = OMA + Vector3(0, 2.1, 0)
		blase.visible = true
		blase_t = 6.0
		ton("quak", node.global_transform * OMA, -2.0, 0.7)
	else:
		kraul = 4.0
		ton("sz_wal", kopf.global_position, 4.0, 0.9)
		await get_tree().create_timer(1.2).timeout
		if node and not headless:  # sie prustet Wasser
			for i in 5:
				main.chips(kopf.global_transform * Vector3(0, 5.0 + i * 0.7, -9.2), Color(0.75, 0.92, 1.0), 14)


func selbsttest() -> Array:
	var f := []
	var tag: Dictionary = main.prog.get("klima", {}).duplicate()
	var zeit: float = main.day_time
	var offen = main.prog.get("inseln", null)
	main.prog["inseln"] = true
	main.prog["klima"] = {"tage": 6}
	for e in [[0.1, 0.0], [0.5, 1.0], [0.95, 0.0]]:
		main.day_time = e[0]
		if not is_equal_approx(nahe(), e[1]):
			f.append("schildinsel um %.2f: %.2f" % [e[0], nahe()])
	var runde: Dictionary = main.prog.get("runde", {})
	main.prog["runde"] = {"an": ["nacht"]}
	for e in [[5, 0.82, 0.0], [5, 0.95, 1.0], [6, 0.1, 1.0], [6, 0.24, 0.0], [6, 0.95, 0.0]]:
		main.prog["klima"] = {"tage": e[0]}
		main.day_time = e[1]
		if not is_equal_approx(nahe(), e[2]):
			f.append("schildinsel bei Nur Nacht, Tag %d um %.2f: %.2f" % [e[0], e[1], nahe()])
	main.prog["runde"] = runde
	main.prog["klima"] = {"tage": 7}
	main.day_time = 0.5
	if nahe() > 0.0:
		f.append("schildinsel kommt am falschen Tag")
	for i in 41:  # sie schwimmt an keine andere Insel und nicht über das Floß
		var x := stelle(i / 40.0)
		for z_ in [-20.0, -8.0, 0.0, 8.0, 16.0]:
			var p: Vector3 = x * Vector3(0, 0, z_)
			for k in main.INSELN.size():
				if main._flat(p).distance_to(main._flat(main.INSELN[k].pos)) < float(main.INSELN[k].r) + (3.0 if z_ < -16.0 else 12.5):
					f.append("schildinsel rammt Insel %d bei %d" % [k, i])
			if absf(p.x - main.DOCK_END.x) < 6.0 or not main.im_meer(p):
				f.append("schildinsel schwimmt falsch bei %d %s" % [i, p])
	zwang = 1.0
	errichten()
	_leben(0.1, 1.0)
	if fest_n[0].disabled or not steg.visible or fest_n.size() != 12:
		f.append("schildinsel ohne Boden")
	var ufer: Vector3 = node.global_transform * Vector3(18.6, 0, 0)
	if main._flat(ufer).distance_to(main._flat(main.INSELN[0].pos)) > float(main.INSELN[0].r) - 0.5:
		f.append("schildinsel: der Steg erreicht das Ufer nicht")
	node.free()
	node = null
	zwang = -1.0
	main.day_time = zeit
	main.prog["klima"] = tag
	if offen == null:
		main.prog.erase("inseln")
	return f


## --schildinsel: Kontrollbilder
func posen() -> void:
	var bild := func(k: float, tz: float, von: Vector3, zu: Vector3, neig: float):
		main.cfg["filme"] = false
		main.prog["inseln"] = true
		main.day_time = tz
		main.world_event = ""
		d.klima.force = "trocken"
		zwang = k
		if node == null:
			errichten()
		node.global_transform = stelle(k)
		var x := stelle(1.0)
		main._pose(x * von, x * zu, neig)
	main.shot_posen.append(["schild_kommt", bild.bind(0.8, 0.42, Vector3(24, 1.6, -14), Vector3(0, 3, 10), 0.0)])
	main.shot_posen.append(["schild_ufer", func():
		bild.call(1.0, 0.42, Vector3(27, 1.4, -13), Vector3(0, 3, -6), 0.02)
		for t in main.stationen._treffer(node, main.find_children("*", "MeshInstance3D", true, false), AABB(Vector3(-13, 0.6, -20), Vector3(32, 7, 38))):
			print("SCHILDCHECK ", t.get_path(), " ", hier(t.global_position))])
	main.shot_posen.append(["schild_dorf", bild.bind(1.0, 0.42, Vector3(9.6, H + 0.1, 0.6), Vector3(-2, H + 1.0, -2.5), -0.02)])
	main.shot_posen.append(["schild_abend", bild.bind(1.0, 0.74, Vector3(1.5, H + 0.1, 5.5), Vector3(4, H + 1.0, -6), 0.0)])
