extends "res://waldklein.gd"
## Update 214 "Die Axt zerhaut auch anderes": an den Waldwegen stehen Kisten, Fässer, alte Zäune, Felsen, Melonen und Kürbisse. Ein paar Hiebe
## (player._local_chop über "zerhau_id"), dann fliegen die Stücke. Manchmal steckt etwas darin (je Spieler höchstens FUNDE am Camp-Tag).
## Der Host zählt die Hiebe. Am nächsten Camp-Tag steht alles wieder da. Modelle: art/wald214.py

const FUNDE := 5
const JUX := ["Quak! Das war mein Zimmer!", "Quak! Endlich frische Luft!", "Quak! Klopf doch bitte an!"]
## Name -> [Schild, Hindernis-Radius, Höhe, Hiebe, Stück, wie viele, Klang, Tonhöhe, Klang am Ende, Farbe]
const ARTEN := {
	"Kiste": ["Alte Kiste", 0.55, 1.0, 3, "StueckBrett", 7, "holzblock", 0.9, "knack", Color(0.8, 0.6, 0.38)],
	"Fass": ["Altes Fass", 0.52, 1.2, 3, "StueckBrett", 6, "holzblock", 0.7, "knack", Color(0.6, 0.42, 0.26)],
	"Zaun": ["Alter Zaun", 0.0, 1.1, 2, "StueckBrett", 6, "holzblock", 1.2, "knack", Color(0.66, 0.54, 0.4)],
	"Fels": ["Fels", 0.72, 1.0, 5, "StueckStein", 8, "stein", 1.0, "bumm", Color(0.6, 0.6, 0.58)],
	"Melone": ["Melone", 0.42, 0.9, 1, "StueckMelone", 5, "klopf", 0.8, "platsch", Color(0.95, 0.3, 0.33)],
	"Kuerbis": ["Kürbis", 0.5, 0.95, 2, "StueckKuerbis", 5, "klopf", 0.6, "platsch", Color(0.95, 0.55, 0.15)]}
## Was drin war: [Sache, Zahl, Satz]
const FUND := {
	"Kiste": [["splitter", 2, "In der Kiste lagen 2 Axtsplitter."], ["banane", 2, "In der Kiste lagen 2 Bananen. Jemand hat gut gepackt."], ["glueck", 1, "Ganz unten in der Kiste steckte eine Glückskarte."]],
	"Fass": [["honig", 1, "Im Fass war ein Glas Honig versteckt. Vom Bären, vermutlich."], ["harz", 2, "Am Fassboden klebten 2 Harz."], ["fisch", 1, "Im Fass schwamm ein Fisch. Er ist dir dankbar."]],
	"Zaun": [["splitter", 1, "Im Zaunpfahl steckte 1 Axtsplitter."]],
	"Fels": [["splitter", 2, "Im Fels steckten 2 Axtsplitter."], ["harz", 2, "Im Fels klebten 2 Harz. Wie kommt das da rein?"]],
	"Melone": [["melone", 1, "Ein Stück Melone ist heil geblieben. Das nimmst du mit."]],
	"Kuerbis": [["kokos", 1, "Im Kürbis steckte eine Kokosnuss. Frag nicht, wie."], ["harz", 1, "Aus dem Kürbis fällt 1 Harz."]]}
## Zusammengestellt: [Name, Ort, Drehung, Größe]. Erst für große Plätze, dann einzeln für enge
const GROSS := [
	[["Kiste", Vector3(-0.62, 0, 0), 0.2, 1.0], ["Fass", Vector3(0.62, 0, 0.1), 0.0, 1.0]],
	[["Zaun", Vector3(0, 0, 0.45), 0.0, 1.0], ["Kuerbis", Vector3(0.6, 0, -0.45), 0.4, 1.0], ["Melone", Vector3(-0.5, 0, -0.45), 1.0, 1.0]],
	[["Fels", Vector3(-0.35, 0, 0.15), 0.6, 1.0], ["Melone", Vector3(0.78, 0, -0.55), 0.0, 0.9]],
	[["Fass", Vector3(-0.58, 0, 0.3), 0.0, 1.0], ["Fass", Vector3(0.58, 0, 0.3), 1.0, 0.9], ["Kuerbis", Vector3(0.05, 0, -0.65), 0.0, 0.85]],
	[["Kuerbis", Vector3(-0.6, 0, 0.1), 0.0, 1.1], ["Melone", Vector3(0.5, 0, 0.35), 0.7, 1.1], ["Kuerbis", Vector3(0.3, 0, -0.65), 2.0, 0.75]],
	[["Kiste", Vector3(-0.45, 0, 0.35), 0.1, 1.0], ["Kiste", Vector3(0.7, 0, 0.1), 0.5, 0.75], ["Melone", Vector3(-0.1, 0, -0.7), 0.0, 0.9]]]
const KLEIN := ["Kiste", "Kuerbis", "Fass", "Fels", "Melone"]

var kaputt := {}              # Vector3i(Ort, Nummer) -> true, bei allen
var stand := {}               # Host: Vector3i -> Hiebe bisher
var hieb_ms := {}             # Host: Spieler -> ms
var tag := ""


func _init() -> void:
	arten = ["zerhau"]


static func gruppe(k: Vector2i, r: float) -> Array:
	var w := posmod(k.x * 3 + k.y * 7 + floori(k.y / 11.0), 9973)
	if r >= 1.0:
		return GROSS[w % GROSS.size()]
	var nm: String = KLEIN[w % KLEIN.size()]
	return [[nm, Vector3.ZERO, w * 0.7, 0.8 if nm == "Fels" else 1.0]]


func aufbau(k: Vector2i, d: Dictionary) -> void:
	d.st = {}
	var g := gruppe(k, d.o[2])
	for i in g.size():
		if not kaputt.has(Vector3i(k.x, k.y, i)):
			_stueck(k, d, i, g[i])


func _stueck(k: Vector2i, d: Dictionary, i: int, e: Array) -> void:
	var a: Array = ARTEN[e[0]]
	var n := gelenk(e[1], d.n)
	n.rotation.y = e[2]
	teil(e[0], n, Vector3.ZERO, e[3])
	var sb := saeule(n, maxf(a[1], 0.1) * e[3], a[2] * e[3])
	if e[0] == "Zaun":
		var b := BoxShape3D.new()
		b.size = Vector3(2.2, 1.1, 0.2)
		(sb.get_child(0) as CollisionShape3D).shape = b
	sb.set_meta("zerhau_id", Vector3i(k.x, k.y, i))
	d.st[i] = n


# ---------------------------------------------------------------- Hieb

## Eigener Spieler hat id getroffen (player._local_chop)
func hau(id: Vector3i, wo: Vector3) -> void:
	var k := Vector2i(id.x, id.y)
	if da.has(k) and da[k].st.has(id.z):
		var a: Array = ARTEN[gruppe(k, da[k].o[2])[id.z][0]]
		main.hit_fx(wo, false, 1.0, a[9])
		req_hau.rpc_id(1, id)


func schild(id: Vector3i) -> String:
	var k := Vector2i(id.x, id.y)
	return ARTEN[gruppe(k, da[k].o[2])[id.z][0]][0] if da.has(k) else ""


@rpc("any_peer", "call_local", "reliable")
func req_hau(id: Vector3i) -> void:
	var s: int = main._sender()
	var k := Vector2i(id.x, id.y)
	if not multiplayer.is_server() or not bei(s, k, 8.0) or kaputt.has(id) or Time.get_ticks_msec() - int(hieb_ms.get(s, -9999)) < 60:
		return
	var o := platz_von(k)
	var g := gruppe(k, o[2])
	if id.z < 0 or id.z >= g.size():
		return
	hieb_ms[s] = Time.get_ticks_msec()
	stand[id] = int(stand.get(id, 0)) + 1
	var nm: String = g[id.z][0]
	if int(stand[id]) < int(ARTEN[nm][3]):
		melde(k, "hieb", [id.z])
		return
	stand.erase(id)
	bruch.rpc(id, randi() % 100)
	main.geschichten.auftrag("zerhau", 1)
	if fk.heute_frei(s, "zerhau", FUNDE) and randf() < 0.4:
		fund(s, nm)


func fund(s: int, nm: String) -> void:
	var e: Array = FUND[nm].pick_random()
	fk.heute_plus(s, "zerhau")
	main._give(s, e[0], e[1])
	main._tell(s, e[2])


@rpc("authority", "call_local", "reliable")
func bruch(id: Vector3i, z: int) -> void:
	kaputt[id] = true
	var k := Vector2i(id.x, id.y)
	if not da.has(k) or not da[k].st.has(id.z):
		return
	var d: Dictionary = da[k]
	var n: Node3D = d.st[id.z]
	d.st.erase(id.z)
	n.queue_free()
	if headless:
		return
	var e: Array = gruppe(k, d.o[2])[id.z]
	var a: Array = ARTEN[e[0]]
	ton(a[8], d, 2.0, randf_range(0.9, 1.1))
	ton(a[6], d, 0.0, a[7] * 0.8)
	main.chips(d.n.to_global(e[1] + Vector3(0, 0.6, 0)), a[9], 10 if main.mobile else 22)
	var viel: int = ceili(a[5] * (0.6 if main.mobile else 1.0))
	for i in viel:
		var w := TAU * i / viel + z
		fliegt(a[4], d, e[1] + Vector3(0, a[2] * (0.25 + 0.6 * float(i % 3) / 2.0), 0), Vector3(cos(w), 0, sin(w)) * randf_range(0.8, 1.9), randf_range(0.5, 1.1), randf_range(0.45, 0.75), randf_range(0.75, 1.1), 3.0)
	if e[0] in ["Kiste", "Fass"] and z < 22:  # da hat jemand gewohnt
		var ente: Node3D = fk.teil(d.n, "orte7", "BadEnte", e[1], 0.0, 1.6)
		ton("ente", d, 2.0)
		sagen(d, 2.4, JUX[z % JUX.size()], 2.6)
		var tw := ente.create_tween()
		for q in 4:
			var ziel: Vector3 = e[1] + Vector3(0.2 * q, 0, -0.75 * (q + 1))
			tw.tween_property(ente, "position", ziel + Vector3(0, 0.6, 0.35), 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			tw.tween_property(ente, "position", ziel, 0.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tw.tween_property(ente, "scale", Vector3.ONE * 0.01, 0.25)
		tw.tween_callback(ente.queue_free)


func fx(k: Vector2i, d: Dictionary, _was: String, a: Array) -> void:
	if not d.st.has(a[0]):
		return
	var n: Node3D = d.st[a[0]]
	var e: Array = ARTEN[gruppe(k, d.o[2])[a[0]][0]]
	ton(e[6], d, 0.0, e[7] * randf_range(0.93, 1.07))
	pop(n, 0.1, 0.35)
	var tw := n.create_tween()
	tw.tween_property(n, "rotation:z", 0.13, 0.05)
	tw.tween_property(n, "rotation:z", 0.0, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


# ---------------------------------------------------------------- Neuer Tag, neue Mitspieler

func _process(delta: float) -> void:
	super(delta)
	if main.in_game and schau_t > 0.38 and multiplayer.is_server() and tag != fk.camp_tag():
		tag = fk.camp_tag()
		stand.clear()
		if not kaputt.is_empty():
			alles.rpc([])


@rpc("authority", "call_local", "reliable")
func alles(l: Array) -> void:
	var vorher := kaputt
	kaputt = {}
	for id in l:
		kaputt[id] = true
	for k in da:
		var g := gruppe(k, da[k].o[2])
		for i in g.size():
			var id := Vector3i(k.x, k.y, i)
			if vorher.has(id) and not kaputt.has(id) and not da[k].st.has(i):
				_stueck(k, da[k], i, g[i])
				if not headless:
					pop(da[k].st[i], 0.4, 0.8)
			elif kaputt.has(id) and da[k].st.has(i):
				da[k].st[i].queue_free()
				da[k].st.erase(i)


func fuer_neue(id: int) -> void:
	if not kaputt.is_empty():
		alles.rpc_id(id, kaputt.keys())


func selbsttest() -> Array:
	var f := []
	var gibt := {}
	var vorher := kaputt.duplicate()
	kaputt.clear()
	for g in GROSS:  # nichts steckt ineinander, nichts ragt weit aus dem Platz
		for i in g.size():
			for j in i:
				if g[i][0] != "Zaun" and g[j][0] != "Zaun" and g[i][1].distance_to(g[j][1]) < ARTEN[g[i][0]][1] * g[i][3] + ARTEN[g[j][0]][1] * g[j][3] - 0.02:
					f.append("zerhau: %s steckt in %s" % [g[i][0], g[j][0]])
	for z in range(1, int(main.MAX_ZONE) + 1):
		for k in fk.waldplatz.liste(z, "zerhau"):
			var g := gruppe(k, fk.waldplatz.liste(z, "zerhau")[k][2])
			for i in g.size():
				if gibt.has(g[i][0]):
					continue
				gibt[g[i][0]] = true
				var d := probe_an(k, z, "zerhau")
				var heil := range(g.size()).filter(func(n): return not kaputt.has(Vector3i(k.x, k.y, n))).size()   # das Stück davor ist schon zerhauen
				if d.st.size() != heil:
					f.append("zerhau %s: %d Teile statt %d" % [k, d.st.size(), heil])
				var id := Vector3i(k.x, k.y, i)
				for h in int(ARTEN[g[i][0]][3]):
					if kaputt.has(id):
						f.append("zerhau %s zu früh kaputt" % g[i][0])
					hieb_ms.clear()
					req_hau(id)
				if not kaputt.has(id) or d.st.has(i):
					f.append("zerhau %s geht nicht kaputt" % g[i][0])
				fund(1, g[i][0])
	if gibt.size() != ARTEN.size():
		f.append("zerhau: nur %s in der Welt" % [gibt.keys()])
	for nm in FUND:
		for e in FUND[nm]:
			if not main.ITEMS.has(e[0]):
				f.append("zerhau: unbekannte Sache %s" % e[0])
	var k0: Vector2i = da.keys()[0]
	alles([])
	if da[k0].st.size() != gruppe(k0, da[k0].o[2]).size():
		f.append("zerhau steht am neuen Tag nicht wieder da")
	aufraeumen()
	kaputt = vorher
	stand.clear()
	return f


## --spass=zerhau: jede Gruppe heil, die ersten auch mitten im Bruch
func posen() -> void:
	var gemacht := {}
	for z in range(2, int(main.MAX_ZONE) + 1):
		for k in fk.waldplatz.liste(z, "zerhau"):
			var g := gruppe(k, fk.waldplatz.liste(z, "zerhau")[k][2])
			var nm := "zerhau_%s%d" % [g[0][0], g.size()]
			if gemacht.has(nm):
				continue
			gemacht[nm] = true
			pose(nm, k, z, "zerhau", 0.45, func(_k, _d): pass, 0.2)
			if gemacht.size() <= 4:
				pose(nm + "_bruch", k, z, "zerhau", 0.45, func(kk, _d): bruch(Vector3i(kk.x, kk.y, 0), 3), 0.3)
