extends "res://fernort.gd"
## Update 214, Zone 5: das Trampolin-Netz. Zwischen zwei krummen Stämmen hängt ein riesiges Spinnennetz. Über den Pilz kommt man hinauf, und mit
## jedem Sprung geht es höher. Die Spinne Selma ist nett, sitzt hinten am Rand und zählt laut mit.
## Jeder Rechner federt nur seinen eigenen Spieler, der Host zählt. Stand: prog.fern.netz {k: Rekord}

const PLATZ := AABB(Vector3(-5.6, 0, -4.6), Vector3(11.2, 8.0, 8.6))
const HOCH := 1.7
const RX := 3.1
const RZ := 2.54
const PILZ := Vector3(0, 0, -3.5)
const SELMA := Vector3(0, 2.1, 3.0)
const SPRUNG := [9.0, 0.6, 14.4]   # erster Sprung, jeder weitere so viel mehr, höchstens
const LOHN_AB := 10
const ZAHLWORT := ["Null", "Eins", "Zwei", "Drei", "Vier", "Fünf", "Sechs", "Sieben", "Acht", "Neun", "Zehn", "Elf", "Zwölf"]
const BEI := {10: "Zehn! Dafür habe ich zu wenig Beine!", 15: "Fünfzehn! Mir wird schon vom Zusehen schwindelig!", 20: "Zwanzig! Du bist ja ein halber Floh!",
	30: "Dreißig! Siehst du von da oben das Meer?", 40: "Vierzig! Ich stricke dir einen Orden!", 50: "Fünfzig! Ich hole meine Schwestern, das glaubt mir keiner!"}
const HALLO := ["Hallo! Ich bin Selma. Ich beiße nicht, ich zähle!", "Hüpf ruhig! Das Netz habe ich dreimal geknotet.", "Ich habe acht Beine und kann trotzdem nicht hüpfen. Darum zähle ich.",
	"Fliegen mag ich nicht. Die kitzeln im Bauch.", "Schuhe darfst du anlassen. Ich müsste ja acht ausziehen."]
const AB_SAGT := ["%d Sprünge! Komm, noch einmal!", "%d! Nicht schlecht für jemanden mit zwei Beinen.", "%d Sprünge. Ich habe mitgeschrieben!"]

var netz: Node3D
var pilz: Node3D
var selma := {}
var tafel: Label3D
var gruss := false
var fed := 0.0                # wie tief das Netz gerade durchhängt
var fed_v := 0.0
var prell := 0.0
var meine := 0                # eigene Sprünge hintereinander
var zahl := {}                # Host: Spieler -> [Sprünge, ms]
var zuletzt := 0


func _init() -> void:
	glb = "res://models/waldorte214.glb"
	_fern("netz", 5, 5.6, "Selmas Trampolin-Netz", "Lumi: Da vorne zählt jemand laut bis zehn. Und es glitzert zwischen den Stämmen.")


func aufbau() -> void:
	fern("NetzStamm", Vector3(3.7, 0, 0))
	fern("NetzStamm", Vector3(-3.7, 0, 0)).rotation.y = PI
	saeule(0.55, 5.0, Vector3(3.85, 0, 0))
	saeule(0.55, 5.0, Vector3(-3.85, 0, 0))
	netz = gelenk(Vector3(0, HOCH, 0))
	fern("NetzNetz", Vector3.ZERO, netz)
	for s in 2:
		fern("NetzFaden", Vector3(0, HOCH, 0)).rotation.y = PI * s
	# darunter eine flache Platte: man läuft nicht ins Netz hinein, und wer landet, ist wirklich darauf
	var pk := PackedVector3Array()
	for i in 16:
		for y in [HOCH - 0.42, HOCH - 0.3]:
			pk.append(Vector3(cos(TAU * i / 16.0) * (RX - 0.15), y, sin(TAU * i / 16.0) * (RZ - 0.15)))
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var form := ConvexPolygonShape3D.new()
	form.points = pk
	cs.shape = form
	sb.add_child(cs)
	drin.add_child(sb)
	pilz = fern("NetzPilz", PILZ)
	saeule(0.68, 0.6, PILZ)
	var t := gelenk(Vector3(3.72, 2.2, -0.62))
	t.rotation.x = 0.13
	fern("NetzTafel", Vector3.ZERO, t)
	tafel = fk.schild(t, "", Vector3(0, 0, -0.075), 60, Color(0.93, 0.95, 0.88))
	# Selma: Leib, Kopf mit Brille, acht Beine
	var n := gelenk(SELMA)
	n.scale = Vector3.ONE * 1.15
	fern("SelmaLeib", Vector3.ZERO, n)
	var k := gelenk(Vector3(0, 0.05, -0.35), n)
	fern("SelmaKopf", Vector3.ZERO, k)
	var b := []
	for s in [-1.0, 1.0]:
		for i in 4:
			var g := gelenk(Vector3(s * 0.2, 0, -0.2 + 0.15 * i), n)
			g.rotation.y = (0.0 if s > 0.0 else PI) + (0.5 - 0.33 * i) * s
			fern("SelmaBein", Vector3.ZERO, g)
			b.append(g)
	selma = {"n": n, "kopf": k, "beine": b, "jubel": 0.0}
	_tafel(0)


func _tafel(n: int) -> void:
	tafel.text = tr("Sprünge: %d\nRekord: %d") % [n, x("k")]


# ---------------------------------------------------------------- Bewegung

func bild(delta: float) -> void:
	# Netz: gedämpfte Feder
	fed_v += (-fed * 190.0 - fed_v * 7.0) * delta
	fed = clampf(fed + fed_v * delta, -0.7, 1.4)
	netz.scale.y = 1.0 + fed * 2.6
	netz.position.y = HOCH - fed * 0.12
	var j: float = minf(1.0, selma.jubel)
	selma.jubel = maxf(0.0, selma.jubel - delta)
	selma.n.position.y = SELMA.y - fed * 0.35 + 0.04 * sin(uhr * 1.9) + 0.35 * j * absf(sin(uhr * 8.0))
	var ich := naechster(12.0)
	if ich != Vector3.INF:
		var zu: Vector3 = ich - selma.n.position
		selma.kopf.rotation.y = lerp_angle(selma.kopf.rotation.y, clampf(atan2(-zu.x, -zu.z), -1.0, 1.0), minf(1.0, delta * 6.0))
		selma.kopf.rotation.x = lerpf(selma.kopf.rotation.x, clampf(atan2(zu.y, 2.8), -0.4, 0.9), minf(1.0, delta * 6.0))
		if not gruss and ich.length() < 9.0:
			gruss = true
			sagen(HALLO[0], SELMA + Vector3(0, 1.9, 0), 4.0)
			ton("klingel", SELMA, -4.0, 1.4)
	else:
		gruss = false
	for i in 8:
		selma.beine[i].rotation.z = 0.05 * sin(uhr * 2.3 + i) + j * (0.6 if i % 4 < 2 else 0.1) * absf(sin(uhr * 8.0 + i))
	_federn(delta)


## Nur der eigene Spieler
func _federn(delta: float) -> void:
	prell -= delta
	var lp = main.local_player
	var l := ich_hier()
	if meine > 0 and lp.is_on_floor() and l.y < 1.0:
		meine = 0
		req_unten.rpc_id(1)
	if prell > 0.0 or lp.ride_t >= 0.0 or lp.velocity.y > 0.5:
		return
	if Vector2(l.x / RX, l.z / RZ).length() < 1.0 and l.y > 1.0 and l.y < HOCH + 0.12:
		prell = 0.3
		meine += 1
		lp.velocity.y = minf(SPRUNG[2], SPRUNG[0] + SPRUNG[1] * (meine - 1))
		var mitte := Vector3(l.x, 0, l.z)
		if mitte.length() > 1.4:  # ein kleiner Schubs zurück zur Mitte, sonst fliegt man bei hohen Sprüngen gleich hinaus
			lp.push = node.global_basis * (-mitte.normalized() * (mitte.length() - 1.4) * 1.6)
		lp.shake(0.08)
		req_sprung.rpc_id(1)
	elif Vector2(l.x - PILZ.x, l.z - PILZ.z).length() < 0.85 and l.y > 0.45 and l.y < 0.95:
		prell = 0.4
		hopp(8.2, Vector3(0, 0, 3.4))
		boing.rpc()


@rpc("any_peer", "call_local", "unreliable")
func boing() -> void:
	if drin:
		ton("boing", PILZ, -2.0, 1.3)
		pop(pilz, 0.3)


# ---------------------------------------------------------------- Host zählt

@rpc("any_peer", "call_local", "reliable")
func req_sprung() -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or node == null or not node.visible or not offen() or not spieler_nah(s, radius + 3.0):
		return
	var jetzt := Time.get_ticks_msec()
	var z: Array = zahl.get(s, [0, 0])
	if jetzt - int(z[1]) < 300:
		return
	zahl[s] = [int(z[0]) + 1 if jetzt - int(z[1]) < 6000 else 1, jetzt]
	var n: int = zahl[s][0]
	var neu := n > x("k") and n >= 5
	if n > x("k") and (n % 5 == 0 or n < 5):  # nicht jeden Sprung den Stand verschicken
		merke("k", n)
	melde("sprung", [s, n, neu and x("k") >= 5])
	if n == LOHN_AB and main._player(s):
		lohn([main._player(s)], "banane", 3, "Selma ist begeistert und hat dir etwas eingesponnen.")


@rpc("any_peer", "call_local", "reliable")
func req_unten() -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or not zahl.has(s):
		return
	var n: int = zahl[s][0]
	zahl.erase(s)
	if n > x("k"):
		merke("k", n)
	if n >= 3:
		melde("unten", [n, n >= x("k") and n >= 5, randi() % AB_SAGT.size()])


func fx(was: String, d: Array) -> void:
	match was:
		"sprung":
			var n := int(d[1])
			fed_v = 9.0 + minf(9.0, n * 0.6)
			var p: Node3D = main._player(int(d[0]))
			ton("boing", Vector3(0, HOCH, 0), -1.0, minf(1.7, 0.8 + 0.05 * n))
			if p:
				main.chips(p.global_position + Vector3(0, 0.1, 0), Color(0.85, 0.95, 1.0), 4 if main.mobile else 8)
			_tafel(n)
			var text: String = BEI.get(n, tr(ZAHLWORT[n]) + "!" if n < ZAHLWORT.size() else "%d!" % n)
			sagen(text, SELMA + Vector3(0, 1.9, 0), 2.6 if BEI.has(n) else 1.6)
			ton("pling", SELMA, -8.0, minf(2.0, 0.8 * pow(2.0, float((n - 1) % 12) / 12.0)))
			if n % 10 == 0:
				selma.jubel = 1.8
				ton("applaus", SELMA, -2.0)
				main.confetti_at(wo(Vector3(0, 4.5, 0)))
		"unten":
			_tafel(int(d[0]))
			selma.jubel = 2.0 if d[1] else 0.6
			if d[1]:
				ton("fanfare", SELMA, -3.0)
				sagen(tr("%d Sprünge! Das ist Rekord! Ich klatsche mit allen acht Beinen!") % int(d[0]), SELMA + Vector3(0, 1.9, 0), 4.5)
			else:
				sagen(tr(AB_SAGT[int(d[2]) % AB_SAGT.size()]) % int(d[0]), SELMA + Vector3(0, 1.9, 0), 3.5)
		"hallo":
			selma.jubel = 0.8
			ton("kicher", SELMA, -2.0, 1.6)
			sagen(HALLO[int(d[0]) % HALLO.size()], SELMA + Vector3(0, 1.9, 0), 4.0)


# ---------------------------------------------------------------- Benutzen

func tat(_s: int, _i: int) -> void:
	zuletzt = (zuletzt + 1) % HALLO.size()
	melde("hallo", [zuletzt])


func target(_p: Vector3) -> Array:
	return ["selma"] if drin and fk.schaut(wo(SELMA), 7.0, 0.9) else []


func prompt(_t: Array) -> String:
	return "[E] Selma begrüßen"


func use(_t: Array) -> void:
	will()


func probe() -> Array:
	var f := []
	var lp = main.local_player
	lp.global_position = wo(Vector3(0, HOCH - 0.2, 0))
	for i in 12:
		if zahl.has(1):
			zahl[1][1] -= 400
		req_sprung()
	if int(zahl.get(1, [0])[0]) != 12 or fk.heute_n(1, "fern_netz") != 1:
		f.append("netz zählt %s, Lohn %d" % [zahl, fk.heute_n(1, "fern_netz")])
	req_sprung()  # zu schnell: zählt nicht
	if int(zahl[1][0]) != 12:
		f.append("netz zählt doppelt")
	req_unten()
	if x("k") != 12 or zahl.has(1):
		f.append("netz: Rekord %d statt 12" % x("k"))
	var v: Vector3 = lp.velocity
	lp.velocity = Vector3(0, -3, 0)
	meine = 0
	prell = 0.0
	_federn(0.02)
	if lp.velocity.y < 8.0 or meine != 1:
		f.append("netz federt nicht")
	lp.velocity = v
	meine = 0
	zahl.clear()
	for w in [["sprung", [1, 10, false]], ["unten", [12, true, 0]], ["unten", [4, false, 1]], ["hallo", [2]]]:
		fx(w[0], w[1])
		bild(0.05)
	return f


func bilder() -> Array:
	return [["netz", Vector3(1.8, 0.0, -8.2), Vector3(0, 0, 0), 0.45, func():
			melde("hallo", [0])
			await get_tree().create_timer(0.6).timeout, 0.12],
		["netz_oben", Vector3(-3.2, 0.0, -6.4), Vector3(0.6, 0, 1.5), 0.45, func():
			melde("sprung", [1, 20, false])
			await get_tree().create_timer(0.12).timeout, 0.15]]
