extends "res://waldwunsch.gd"
## Runde 204: die Holzburg. Das große Sparziel der zweiten Runde (wuensche.gd LISTE "burg..."): sechs Abschnitte, jeder steht danach für alle da.
## Tor und Palisaden, zwei Wachtürme, ein Wehrgang zum Hinaufgehen, der Rittersaal mit zwei Thronen, vier Riesen-Schleudern und der Holzdrache Fauchi.
## Ist alles fertig, läutet die Glocke zur Zapfenschlacht: Anderthalb Minuten rollen Gemüse-Ritter aus ihren Zelten über das Feld, alle schießen
## zusammen, und nach jedem zehnten Treffer pustet Fauchi das ganze Feld leer. Wo ein Ritter ist, hängt nur von Nummer und Zeit ab, der Host rechnet
## jeden Schuss einmal aus. Gewonnen wird nichts außer dem Rekord auf der Tafel (spassrekorde.gd).

const BURG := "res://models/burg.glb"
const SCHLEUDER_X := [-5.3, -3.4, 3.4, 5.3]
const GANG := 3.0            # Höhe vom Wehrgang
const GLOCKE := Vector3(0, 3.0, 1.9)
const BAHNEN := [[-3.6, 9.9], [-6.1, 9.4], [-8.6, 7.6]]  # [z, halbe Breite]: hier rollen die Ritter von Zelt zu Zelt
const LAEUTEN := 6.0         # so lange kann man sich noch hinsetzen
const DAUER := 96.0
const TAKTE := 1.75          # alle so viele Sekunden ein Ritter
const RITTER := 46
const V := 17.0              # Schuss
const G := 13.0
const TREFF := 0.95
const FEUER := 10
const NACHLADEN := 500       # ms
const FALLT := 1.3
const WIEDER := 4.0          # ohne Schlacht stehen drei Ritter zum Üben da, so schnell stehen sie wieder auf

var kampf := -1.0            # Sekunden seit dem Läuten, -1 = Ruhe
var punkte := 0
var um := {}                 # Ritter -> Sekunden seit dem Treffer
var schuesse: Array = []     # {i: Platz, v: Richtung, t, wen, wann}
var vor := {}                # Host: Ritter, auf die schon ein Zapfen fliegt
var feuer_t := -1.0
var glocke_t := 9.0
var ritter_n := {}           # Nummer -> Knoten
var zapfen_n: Array = []
var kopf_n: Node3D
var fluegel: Array = []
var glocke_n: Node3D
var ring: MeshInstance3D
var funken: CPUParticles3D
var war_oben := false        # Handy: an der Schleuder kurz von hinten statt von oben


func _init() -> void:
	wer = "burg"
	z = -23
	ab = 5
	plaetze = 6
	titel = "Holzburg"
	icon = "ww_burg"


func stueck(mesh: String, pos := Vector3.ZERO, eltern: Node3D = null) -> MeshInstance3D:
	var mi := teil(mesh, pos, 0.0, eltern, BURG)
	mi.visibility_range_end = 170.0
	return mi


func _ort() -> void:
	stueck("BurgMauer")
	fk.kollision(node, [[Vector3(5.7, 3.2, 0.6), Vector3(-5.15, 1.6, 1)], [Vector3(5.7, 3.2, 0.6), Vector3(5.15, 1.6, 1)], [Vector3(0.6, 3.2, 8.6), Vector3(-8, 1.6, 5.3)],
		[Vector3(0.6, 3.2, 8.6), Vector3(8, 1.6, 5.3)], [Vector3(16.4, 3.2, 0.6), Vector3(0, 1.6, 9.6)], [Vector3(0.8, 4.6, 0.8), Vector3(-2.1, 2.3, 1)],
		[Vector3(0.8, 4.6, 0.8), Vector3(2.1, 2.3, 1)], [Vector3(0.45, 2.7, 1.5), Vector3(-2.45, 1.4, -0.35)], [Vector3(0.45, 2.7, 1.5), Vector3(2.45, 1.4, -0.35)]])
	laterne(Vector3(0, 3.55, 0.45), 11.0)
	if hat("burg_turm"):
		for x in [-8.0, 8.0]:
			stueck("BurgTurm", Vector3(x, 0, 1))
			kiste(Vector3(2.9, 5.4, 2.9), Vector3(x, 2.7, 1))
	if hat("burg_gang"):
		_gang()
	if hat("burg_saal"):
		stueck("BurgSaal")
		fk.kollision(node, [[Vector3(6.6, 0.16, 3.0), Vector3(0, 0.08, 7.9)], [Vector3(6.4, 3.0, 0.2), Vector3(0, 1.6, 9.2)], [Vector3(1.1, 0.7, 1.0), Vector3(-0.95, 0.5, 8.65)],
			[Vector3(1.1, 0.7, 1.0), Vector3(0.95, 0.5, 8.65)], [Vector3(0.4, 3.3, 0.4), Vector3(-3.1, 1.65, 6.55)], [Vector3(0.4, 3.3, 0.4), Vector3(3.1, 1.65, 6.55)],
			[Vector3(0.7, 1.0, 0.7), Vector3(2.55, 0.5, 7.0)], [Vector3(7.3, 1.6, 2.4), Vector3(0, 4.1, 7.9)]])  # Dach: hält auch die Kamera draußen
	if hat("burg_schleuder"):
		for x in SCHLEUDER_X:
			stueck("BurgSchleuder", Vector3(x, GANG, 1.75))
			kiste(Vector3(0.6, 1.6, 0.3), Vector3(x, GANG + 0.8, 1.75))
		for b in BAHNEN:
			for s in [-1.0, 1.0]:
				stueck("BurgZelt", Vector3(s * b[1], 0, b[0])).rotation.y = PI / 2
				rohr(0.75, 2.0, Vector3(s * (b[1] + 0.25), 0, b[0]))
		for i in 12:
			zapfen_n.append(stueck("BurgZapfen"))
			zapfen_n[i].visible = false
		ring = MeshInstance3D.new()  # hier schlägt der eigene Zapfen ein
		var tm := TorusMesh.new()
		tm.inner_radius = 0.62
		tm.outer_radius = 0.8
		ring.mesh = tm
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(1.0, 0.85, 0.25)
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ring.material_override = m
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.visible = false
		node.add_child(ring)
	if hat("burg_drache"):
		stueck("BurgDrache")
		kopf_n = stueck("DracheKopf", Vector3(0, 10.4, 5.55))
		fluegel = [stueck("DracheFluegelR", Vector3(0.7, 7.3, 7.8)), stueck("DracheFluegelL", Vector3(-0.7, 7.3, 7.8))]
		stueck("BurgGlockenbock", GLOCKE)
		glocke_n = stueck("BurgGlocke", GLOCKE + Vector3(0, 1.75, 0))
		kiste(Vector3(2.6, 3.4, 2.6), Vector3(0, 6.6, 7.6))
		kiste(Vector3(1.4, 1.9, 0.3), GLOCKE + Vector3(0, 0.95, 0))
		funken = wolke(Color(1.0, 0.62, 0.15), 120, 1.1, Vector3(0, -0.75, -1.0) * 13.0, 0.3, 0.2, 3.0)
		funken.position = Vector3(0, 10.2, 3.9)
		funken.spread = 34.0


func _gang() -> void:
	stueck("BurgGang")
	var k: StaticBody3D = fk.kollision(node, [[Vector3(5.4, 0.2, 1.3), Vector3(-3.1, 1.4, 4.7)], [Vector3(13.3, 0.2, 2.7), Vector3(0, GANG - 0.1, 2.65)], [Vector3(1.3, 0.2, 1.4), Vector3(-5.95, GANG - 0.1, 4.7)],
		[Vector3(13.3, 1.1, 0.2), Vector3(0, GANG + 0.55, 1.32)], [Vector3(11.9, 1.0, 0.1), Vector3(0.65, GANG + 0.5, 3.97)], [Vector3(0.1, 1.0, 1.3), Vector3(-6.58, GANG + 0.5, 4.65)],
		[Vector3(1.2, 1.0, 0.1), Vector3(-6.0, GANG + 0.5, 5.35)]])
	(k.get_child(0) as Node3D).rotation.z = -atan2(3.0, 4.4)  # die Treppe ist zum Laufen eine Rampe


func _weg() -> void:
	_sicht(false)
	ritter_n = {}
	zapfen_n = []
	fluegel = []
	kopf_n = null
	glocke_n = null
	ring = null
	funken = null
	kampf = -1.0
	schuesse = []
	um = {}


## Ein neuer Abschnitt ist fertig: die Burg wird neu hingestellt (wer drinsteht, steht danach noch da)
func neu_bauen() -> void:
	if node == null:
		return
	for s in gaeste.keys():
		_ab(s)
	if sp().fahrt_z == z:
		return
	abreissen()
	errichten(false)


func _process(delta: float) -> void:
	if node and gebaut != _teile():
		neu_bauen()
	super(delta)


var gebaut := 0


func errichten(feiern := true) -> void:
	gebaut = _teile()
	super(feiern)


func _teile() -> int:
	var n := 0
	for id in ["burg_turm", "burg_gang", "burg_saal", "burg_schleuder", "burg_drache"]:
		n = n * 2 + int(hat(id))
	return n


# ---------------------------------------------------------------- Sitzen

func platz_da(i: int) -> bool:
	return hat("burg_schleuder") if i < 4 else hat("burg_saal")


func sitz(i: int) -> Vector3:
	return Vector3(SCHLEUDER_X[i], GANG + 0.52, 2.72) if i < 4 else Vector3(-0.95 if i == 4 else 0.95, 0.72, 8.42)


func ausstieg(i: int) -> Vector3:
	return Vector3(SCHLEUDER_X[i] - 0.75, GANG + 0.2, 3.35) if i < 4 else Vector3(-0.95 if i == 4 else 0.95, 0.4, 7.2)


## Wer an der Schleuder sitzt, dreht sich mit dem Blick
func sitz_dreh(i: int) -> Basis:
	if i < 4 and node:
		var p = main._player(gaeste.find_key(i)) if i in gaeste.values() else null
		if p:
			return Basis(Vector3.UP, clampf(wrapf(p.yaw - node.global_rotation.y, -PI, PI), -1.2, 1.2))
	return Basis()


# ---------------------------------------------------------------- Ritter und Zapfen

## Wo ist Ritter n zur Zeit t (Schlacht)? INF = noch nicht oder nicht mehr auf dem Feld
static func ritter(n: int, t: float) -> Vector3:
	if n >= 100:  # zum Üben
		return Vector3((n - 101) * 4.2, 0, -6.1)
	var b: Array = BAHNEN[(n * 7 + n / 3) % 3]
	var weg := (t - LAEUTEN - n * TAKTE) * (2.6 + 0.9 * float((n * 5) % 4) / 3.0)
	if weg < 0.0 or weg > b[1] * 2.0:
		return Vector3.INF
	return Vector3((weg - b[1]) * (1.0 if n % 2 == 0 else -1.0), 0, b[0])


func nummern() -> Array:
	return range(RITTER) if kampf >= 0.0 else range(100, 103) if hat("burg_schleuder") else []


static func flug(i: int, v: Vector3, t: float) -> Vector3:
	return Vector3(SCHLEUDER_X[i], GANG + 1.45, 1.75) + v * t + Vector3(0, -0.5 * G * t * t, 0)


## Blick -> Schussrichtung (lokal). Die Kamera schaut leicht von oben, darum fliegt der Zapfen etwas höher
static func richtung(w: float, neig: float) -> Vector3:
	return Basis.from_euler(Vector3(clampf(neig + 0.22, -0.75, 0.6), clampf(w, -1.2, 1.2), 0)) * Vector3(0, 0, -V)


## [Ritter oder -1, Sekunden bis zum Einschlag]
func treffer(i: int, v: Vector3) -> Array:
	# nur wer in den nächsten drei Sekunden auf dem Feld ist: alle 46 kosten den Host 4 ms je Schuss (am PC gemessen)
	var offen := nummern().filter(func(n): return not um.has(n) and not vor.has(n) and (n >= 100 or absf(kampf - LAEUTEN - n * TAKTE - 2.5) < 6.0))
	var t := 0.0
	while t < 3.0:
		t += 1.0 / 60.0
		var p := flug(i, v, t)
		if p.y < 0.1:
			return [-1, t]
		for n in offen:
			var r := ritter(n, kampf + t)
			if r != Vector3.INF and p.distance_to(r + Vector3(0, 0.95, 0)) < TREFF:
				return [n, t]
	return [-1, t]


## Handy: von oben lässt sich der Blick nicht drehen, also auch nicht zielen
func _sicht(sitzt: bool) -> void:
	var lp = main.local_player
	if sitzt and lp.mob:
		war_oben = true
		lp.sicht_oben(false)
	elif war_oben and not sitzt:
		war_oben = false
		if main.von_oben():
			lp.sicht_oben(true)


func _mein_blick() -> Vector3:
	var lp = main.local_player
	return richtung(wrapf(lp.yaw - node.global_rotation.y, -PI, PI), lp.pitch)


# ---------------------------------------------------------------- Ablauf

func wunsch(s: int, was: String, i: int) -> void:
	if was == "laeuten":
		if hat("burg_drache") and kampf < 0.0:
			fx.rpc("laeuten", [])
	elif was == "schuss" and gaeste.get(s, 9) < 4 and frisch(s, NACHLADEN):
		var v := richtung((i / 10000) / 1000.0 - 4.0, (i % 10000) / 1000.0 - 4.0)
		var h := treffer(gaeste[s], v)
		if h[0] >= 0:
			vor[h[0]] = true
		fx.rpc("schuss", [gaeste[s], v, h[0], h[1]])


func passiert(was: String, d: Array) -> void:
	match was:
		"laeuten":
			kampf = 0.0
			punkte = 0
			um = {}
			vor = {}
			glocke_t = 0.0
			ton("glocke", GLOCKE + Vector3(0, 1.5, 0), 2.0)
			if not headless and fk.nah(node, 45.0):
				main.show_banner("ZAPFENSCHLACHT", "Setzt euch an die Schleudern und trefft die Gemüse-Ritter!")
		"schuss":
			schuesse.append({"i": int(d[0]), "v": d[1], "t": 0.0, "wen": int(d[2]), "wann": float(d[3])})
			ton("wusch", sitz(int(d[0])), -4.0, 1.2)
		"feuer":
			feuer_t = 0.0
			for n in d[0]:
				um[int(n)] = -0.35
			punkte += d[0].size()
			ton("rakete", Vector3(0, 8, 5), 2.0, 0.8)
			if funken:
				funken.emitting = true
		"ende":
			punkte = int(d[0])
			kampf = -1.0
			um = {}
			vor = {}
			ton("applaus", Vector3(0, 3, 0), 0.0)
			if not headless and fk.nah(node, 45.0):
				main.show_banner("%d RITTER GETROFFEN" % punkte, "Läutet die Glocke, dann kommen sie wieder." if punkte > 0 else "Schau auf den gelben Ring, dort landet dein Zapfen.")


func lauf(delta: float) -> void:
	glocke_t += delta
	if kampf >= 0.0:
		kampf += delta
	for n in um.keys():
		um[n] += delta
		if n >= 100 and um[n] > WIEDER:
			um.erase(n)
			vor.erase(n)
	if feuer_t >= 0.0:
		feuer_t += delta
		if feuer_t > 1.6:
			feuer_t = -1.0
			if funken:
				funken.emitting = false
	for s in schuesse.duplicate():
		s.t += delta
		if s.t < s.wann:
			continue
		schuesse.erase(s)
		if s.wen >= 0 and not um.has(s.wen) and (s.wen >= 100) == (kampf < 0.0):
			um[s.wen] = 0.0
			if s.wen < 100:
				punkte += 1
				if multiplayer.is_server() and hat("burg_drache") and punkte % FEUER == 0:
					fx.rpc("feuer", [nummern().filter(func(n): return not um.has(n) and not vor.has(n) and ritter(n, kampf + 0.35) != Vector3.INF)])
			ton("pop", flug(s.i, s.v, s.wann), 0.0, randf_range(0.9, 1.2))
			if not headless and fk.nah(node, 45.0):
				main.chips(welt(flug(s.i, s.v, s.wann)), Color(0.93, 0.49, 0.13), 10)


func _host(delta: float) -> void:
	super(delta)
	if kampf > DAUER:
		fx.rpc("ende", [punkte])


func stand() -> Array:
	return [kampf, punkte, um.keys()]


func setze(d: Array) -> void:
	if absf(kampf - float(d[0])) > 0.4:
		kampf = float(d[0])
	punkte = int(d[1])
	for n in d[2]:
		if not um.has(int(n)):
			um[int(n)] = FALLT


# ---------------------------------------------------------------- Bild

func _nah(delta: float) -> void:
	var sitzt: bool = gaeste.get(main._my_id(), 9) < 4 and sp().fahrt_z == z
	_sicht(sitzt)
	for n in ritter_n.keys():
		if not n in nummern() or ritter(n, kampf) == Vector3.INF or um.get(n, 0.0) >= FALLT:
			ritter_n[n].queue_free()
			ritter_n.erase(n)
	for n in nummern():
		if not ritter_n.has(n) and ritter(n, kampf) != Vector3.INF and um.get(n, 0.0) < FALLT:
			_ritter_neu(n)
	for n in ritter_n:
		_ritter_stellen(n, delta)
	for k in zapfen_n.size():
		zapfen_n[k].visible = k < schuesse.size()
		if k < schuesse.size():
			var s: Dictionary = schuesse[k]
			zapfen_n[k].position = flug(s.i, s.v, s.t)
			zapfen_n[k].rotation = Vector3(s.t * 11.0, s.i, 0)
	if ring:
		ring.visible = sitzt
		if sitzt:
			var v := _mein_blick()
			var h: float = GANG + 1.45
			var t := (v.y + sqrt(v.y * v.y + 2.0 * G * h)) / G
			ring.position = Vector3(1, 0, 1) * flug(gaeste[main._my_id()], v, t) + Vector3(0, 0.12, 0)
	if glocke_n:
		glocke_n.rotation.x = 0.7 * sin(glocke_t * 7.0) * exp(-glocke_t * 0.7)
	if kopf_n:
		var speit := feuer_t >= 0.0
		kopf_n.rotation = Vector3(-0.35 if speit else 0.06 * sin(uhr * 0.9), sin(feuer_t * 4.0) * 0.7 if speit else 0.35 * sin(uhr * 0.5), 0)
		var schlag := 0.45 * sin(uhr * 11.0) if speit else 0.1 * sin(uhr * 1.4)
		fluegel[0].rotation.z = schlag
		fluegel[1].rotation.z = -schlag


func _ritter_neu(n: int) -> void:
	var k := Node3D.new()
	node.add_child(k)
	teil("RitterLeib", Vector3.ZERO, 0.0, k, BURG)
	teil("RitterKuerbis" if n % 3 != 1 else "RitterRuebe", Vector3(0, 1.1, 0), 0.0, k, BURG).name = "Kopf"
	ritter_n[n] = k


func _ritter_stellen(n: int, _delta: float) -> void:
	var k: Node3D = ritter_n[n]
	var f := maxf(0.0, um.get(n, 0.0))
	var t := kampf - f if um.has(n) else kampf  # wer getroffen ist, bleibt stehen und kippt um
	var p := ritter(n, t)
	if p == Vector3.INF:
		return
	var dreh := 0.0 if n >= 100 else -PI / 2 if n % 2 == 0 else PI / 2
	var b: float = 9.0 if n >= 100 else BAHNEN[(n * 7 + n / 3) % 3][1]
	k.scale = Vector3.ONE * clampf((b - absf(p.x)) / 0.9, 0.05, 1.0)
	k.position = p + Vector3(0, 0.03 * absf(sin(uhr * 9.0 + n)), 0)
	k.basis = Basis(Vector3.UP, dreh) * Basis(Vector3.RIGHT, 1.45 * smoothstep(0.0, 0.45, f)) * Basis.from_scale(k.scale)
	var kopf: Node3D = k.get_node("Kopf")
	kopf.position = Vector3(0, 1.1 + 5.0 * f - 6.0 * f * f, 1.6 * f)
	kopf.rotation.x = f * 9.0


# ---------------------------------------------------------------- Anschauen und drücken

func target(_p: Vector3) -> Array:
	if not steht() or gaeste.has(main._my_id()):
		return []
	if hat("burg_drache") and kampf < 0.0 and main.interact.bester([[welt(GLOCKE + Vector3(0, 1.3, 0)), 2.6, 0.75]], self) == 0:
		return ["laeuten"]
	var i := _platz_im_blick(2.6)
	return [] if i < 0 else ["rein", i]


func fahrt_target() -> Array:
	return ["schuss"] if gaeste.get(main._my_id(), 9) < 4 else ["raus"]


func prompt(p: Array) -> String:
	match p[0]:
		"rein":
			return "[E] An der Riesen-Schleuder hinsetzen" if int(p[1]) < 4 else "[E] Auf dem Thron hinsetzen"
		"laeuten":
			return "[E] Zur Zapfenschlacht läuten"
		"schuss":
			return ("[E] Zapfen schießen" if main.mobile else "[E] Zapfen schießen. Springen: absteigen") if kampf < 0.0 else tr("[E] Schießen!   %d getroffen, noch %d s") % [punkte, maxi(0, int(DAUER - kampf))]
		"raus":
			return "[E] Vom Thron aufstehen"
	return ""


func use(t: Array) -> void:
	if t[0] != "schuss":
		super(t)
		return
	var lp = main.local_player
	req.rpc_id(1, "schuss", int(roundf((wrapf(lp.yaw - node.global_rotation.y, -PI, PI) + 4.0) * 1000.0)) * 10000 + int(roundf((lp.pitch + 4.0) * 1000.0)))


# ---------------------------------------------------------------- Prüfen

## So muss Platz i schauen, damit er Ritter n in der Bahn trifft: die Neigung durchprobieren
func _zielen(i: int, n: int) -> int:
	for t in range(12, 100):
		var r := ritter(n, kampf + t / 60.0)
		if r == Vector3.INF:
			continue
		var weg := r + Vector3(0, 0.95, 0) - flug(i, Vector3.ZERO, 0.0)
		var v := weg / (t / 60.0) + Vector3(0, 0.5 * G * t / 60.0, 0)
		if absf(v.length() - V) < 0.35:
			var w := atan2(-v.x, -v.z)
			var neig := asin(clampf(v.normalized().y, -1.0, 1.0)) - 0.22
			return int(roundf((w + 4.0) * 1000.0)) * 10000 + int(roundf((neig + 4.0) * 1000.0))
	return -1


func _pruef() -> Array:
	var f := []
	for n in RITTER:  # alle Ritter kommen dran und bleiben im Feld
		var da_ := 0
		for k in int(DAUER * 5.0):
			var r := ritter(n, k * 0.2)
			if r != Vector3.INF:
				da_ += 1
				if Vector2(r.x, r.z).length() > radius():
					f.append("burg Ritter %d draußen" % n)
					break
		if da_ < 10:
			f.append("burg Ritter %d kommt nicht" % n)
	req("rein", 0)
	req("laeuten", 0)
	if gaeste.get(1, -1) != 0 or kampf != 0.0:
		return f + ["burg Glocke läutet nicht"]
	var lp = main.local_player
	if main.touch:  # Handy, von oben: an der Schleuder von hinten, damit man zielen kann, danach wieder wie vorher. Schießen liegt auf dem großen Knopf
		var war: bool = lp.mob
		var oben: bool = main.cfg.oben
		main.cfg.oben = true
		lp.sicht_oben(true)
		_sicht(true)
		var zielt: bool = not lp.mob
		_sicht(false)
		if not zielt or not lp.mob or not main.touch._sonder().any(func(k): return k.get("text", "") == "Schießen"):
			f.append("burg Handy zielt nicht")
		main.cfg.oben = oben
		lp.sicht_oben(war)
	var alt := punkte
	letzter.clear()
	req("schuss", 40004000)  # noch kein Ritter da: daneben
	for k in 90:
		lauf(1.0 / 30.0)
	if punkte != alt or not schuesse.is_empty():
		f.append("burg Schuss ins Leere zählt")
	var feuer := false
	while kampf < DAUER:
		var wen: Array = nummern().filter(func(n): return not um.has(n) and not vor.has(n) and ritter(n, kampf) != Vector3.INF and ritter(n, kampf + 1.0) != Vector3.INF)
		if not wen.is_empty() and schuesse.is_empty():
			letzter.clear()
			var c := _zielen(0, wen[0])
			if c >= 0:
				req("schuss", c)
		uhr += 1.0 / 30.0
		lauf(1.0 / 30.0)
		feuer = feuer or feuer_t >= 0.0
	if punkte < 25 or punkte > RITTER or not feuer:
		f.append("burg Schlacht %d Treffer, Feuer %s" % [punkte, feuer])
	var gast := stand()
	var p := punkte
	um = {}
	setze(gast)  # ein Gast, der gerade kommt
	if punkte != p or um.size() != gast[2].size():
		f.append("burg Gast sieht etwas anderes")
	_host(0.01)
	if kampf >= 0.0 or punkte != p:
		f.append("burg Schlacht endet nicht")
	if int(fk.spassrekorde.laeuft.get("burg", {}).get("w", 0)) != p:
		f.append("burg Rekord %s" % [fk.spassrekorde.laeuft])
	fk.spassrekorde.laeuft.erase("burg")
	req("raus", 0)
	main.prog.wuensche.erase("burg_drache")
	req("laeuten", 0)
	if kampf >= 0.0:
		f.append("burg läutet ohne Drachen")
	main.prog.wuensche.erase("burg_schleuder")
	req("rein", 1)
	if not gaeste.is_empty() or _teile() == gebaut:
		f.append("burg Platz ohne Schleuder")
	print("BURG %d Treffer allein" % p)
	return f


func posen() -> void:
	var nur := func(n: int):
		var ids := ["burg", "burg_turm", "burg_gang", "burg_saal", "burg_schleuder", "burg_drache"]
		for i in ids.size():
			if i >= n:
				main.prog.wuensche.erase(ids[i])
		neu_bauen()
		await get_tree().create_timer(0.6).timeout
	for n in [1, 3, 4]:
		bild("burg_%d" % n, Vector3(7.5, 0.3, -14.5), Vector3(0, 3.0, 2), 0.0, nur.bind(n))
	bild("burg_fertig", Vector3(3.0, 0.3, -16.0), Vector3(0, 4.0, 2), 0.12)
	bild("burg_schuetze", Vector3(-3.4, 3.2, 3.4), Vector3(-3.4, 2.6, -8), 0.0, func():
		if main.mobile:  # am Handy aus der Sicht von oben
			main.sicht_oben(true)
		kampf = 52.0
		_setz_mich(1, -0.25)
		await get_tree().create_timer(0.7).timeout)
	bild("burg_hof", Vector3(5.5, 0.3, 4.6), Vector3(-2.5, 1.6, 6.5), 0.0, func(): freunde([4, 5]))
	bild("burg_schlacht", Vector3(9.0, 0.3, -11.5), Vector3(-1, 2.6, 0), 0.0, func():
		freunde([0, 1, 2, 3])
		kampf = 40.0
		passiert("schuss", [1, richtung(0.2, -0.2), -1, 1.4])
		passiert("schuss", [2, richtung(-0.3, -0.3), -1, 1.4])
		await get_tree().create_timer(0.4).timeout)
	bild("burg_feuer", Vector3(3.5, 0.3, -13.0), Vector3(0, 5.0, 3), 0.1, func():
		freunde([0, 1, 2, 3])
		kampf = 60.0
		passiert("feuer", [nummern().filter(func(n): return ritter(n, 60.0) != Vector3.INF)])
		await get_tree().create_timer(0.6).timeout)
