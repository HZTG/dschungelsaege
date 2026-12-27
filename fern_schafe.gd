extends "res://fernort.gd"
## Zone 20: vier Wolkenschafe sind ausgebüxt. Sie laufen vor jedem weg, also treibt man sie von hinten ins Gehege. Zu mehreren geht es leichter.
## Sind alle vier drin, federn ihre Rücken wie ein Trampolin. Am nächsten Camp-Tag sind sie wieder draußen.
## Der Host rechnet die Schafe und schickt sie sechsmal je Sekunde. Stand: prog.fern.schafe {b: wer drin ist (Bits), t: Camp-Tag + 1}

const PLATZ := AABB(Vector3(-8.2, 0, -8.2), Vector3(16.4, 6.0, 16.4))
const ZAHL := 4
const GEHEGE := Vector3(0, 0, 4.6)
const GEH_R := 2.6
const WIESE := 7.3
const VORN := 1.7             # weiter hinten steht der Zaun. Dahinter war es so eng, dass ein Schaf nie wieder herauskam
const TOR_B := 1.6            # halbe Breite, durch die sie ans Tor kommen
const SCHEU := 3.6
const SPRUNG := 13.0
const GR := 1.05
const PLAETZE := [Vector3(-1.1, 0, 5.4), Vector3(1.1, 0, 5.4), Vector3(-0.75, 0, 3.7), Vector3(0.95, 0, 3.8)]
const ANFANG := [Vector3(-4.6, 0, -1.6), Vector3(4.4, 0, -2.4), Vector3(-1.4, 0, -4.6), Vector3(2.2, 0, -5.4)]
const SAGT := ["Mäh! Du kriegst mich nicht!", "Mäh? Ist da das Gras besser?", "Ich bin eine Wolke. Wolken haben Vorfahrt!", "Mäh! Nicht drängeln!"]

var ort: Array = []           # Host und Gäste: wo jedes Schaf ist (lokal)
var lauf: Array = []          # Host: Geschwindigkeit
var ziel: Array = []          # Host: wohin es beim Grasen geht
var schaf: Array = []
var hupf: Array = []
var alt_b := -1             # Host: wer beim letzten Mal drin war (-1 = frisch geladen)
var sende := 0.0
var prell := 0.0
var schild: Label3D


func _init() -> void:
	_fern("schafe", 20, 8.0, "Wolkenschafe", "Lumi: Da vorne blökt eine Wolke. Nein, es sind vier! Und ihr Gehege steht offen.")
	_neu()


func _neu() -> void:
	ort = ANFANG.duplicate()
	lauf = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	ziel = ANFANG.duplicate()


func drinnen(i: int) -> bool:
	return x("b") & (1 << i) != 0


func alle_drin() -> bool:
	return x("b") == (1 << ZAHL) - 1


func aufbau() -> void:
	fern("SchafGehege", GEHEGE)
	var s := fern("SchafSchild", Vector3(-3.6, 0, 2.9))
	s.rotation.y = 0.35
	schild = fk.schild(s, "", Vector3(0, 1.2, -0.11), 60, Color(0.26, 0.14, 0.06))
	schaf = []
	hupf = []
	for i in ZAHL:
		var g := gelenk(ort[i])
		fern("Wolkenschaf", Vector3.ZERO, g, GR)
		fern("SchafGlocke", Vector3(0, 0.98, -0.75), g)
		schaf.append(g)
		hupf.append(-1.0)


func host(delta: float) -> void:
	var tag: int = main.draussen.klima.tage() + 1
	if alle_drin() and x("t") != tag and x("t") > 0:
		merke("b", 0)
	if x("b") != alt_b:
		if x("b") == 0 and alt_b != 0:
			_neu()
		elif alt_b < 0:
			for i in ZAHL:
				if drinnen(i):
					ort[i] = PLAETZE[i]
		alt_b = x("b")
	var nah_ := leute(24.0)
	if nah_.is_empty():
		return
	var da: Array = nah_.map(func(p): return main._flat(node.global_transform.affine_inverse() * p.global_position))
	for i in ZAHL:
		_schaf(i, da, minf(delta, 0.1))
	sende -= delta
	if sende <= 0.0:
		sende = 0.16
		schafe_rpc.rpc(ort.map(func(o): return Vector2(o.x, o.z)))


## Ein Schaf einen Schritt weiter: weg von allen, die nah sind, sonst grast es. Es bleibt auf der Wiese, und wer im Gehege ist, bleibt dort
func _schaf(i: int, da: Array, delta: float) -> void:
	var o: Vector3 = ort[i]
	if drinnen(i):
		ort[i] = o.move_toward(PLAETZE[i], delta * 2.0)
		return
	var weg_ := Vector3.ZERO
	for p in da:
		var ab_: float = o.distance_to(p)
		if ab_ < SCHEU:
			weg_ += (o - p).normalized() * (1.0 - ab_ / SCHEU)
	for j in ZAHL:  # sie stehen nicht ineinander
		if j != i and not drinnen(j) and o.distance_to(ort[j]) < 1.7:
			weg_ += (o - ort[j]).normalized() * 0.25
	var soll := Vector3.ZERO
	if weg_ != Vector3.ZERO:
		soll = weg_.normalized() * clampf(weg_.length() * 7.0, 1.2, 4.2)
		var rand := smoothstep(WIESE - 1.8, WIESE, o.length())  # am Rand läuft es zum Gehege hin am Zaun aus Bäumen entlang statt dagegen
		if rand > 0.0:
			var quer := Vector3(-o.z, 0, o.x).normalized()
			if quer.dot(soll + (GEHEGE - o) * 0.2) < 0.0:
				quer = -quer
			soll = soll.lerp(quer * soll.length(), rand)
	else:
		if o.distance_to(ziel[i]) < 0.4 or randf() < delta * 0.12:
			var w := randf() * TAU
			ziel[i] = Vector3(cos(w) * randf_range(1.0, 5.5), 0, -absf(sin(w)) * 5.0)
		soll = (ziel[i] - o).normalized() * 0.55
	lauf[i] = lauf[i].lerp(soll, minf(1.0, delta * 6.0))
	o += lauf[i] * delta
	if o.length() > WIESE:
		o = o.normalized() * WIESE
	if o.z > VORN and absf(o.x) > TOR_B:
		if ort[i].z > VORN + 0.05:   # schon vor dem Tor: bleibt in der Gasse
			o.x = signf(o.x) * TOR_B
		else:                        # am Zaun entlang zum Tor, wenn es weggetrieben wird
			o.z = VORN
			o.x = move_toward(o.x, 0.0, delta * 1.6 if weg_ != Vector3.ZERO else 0.0)
	var g := o - GEHEGE
	if g.length() < GEH_R + 0.35:
		if o.z < GEHEGE.z - 0.9 and absf(o.x) < 2.0:  # durch das Tor
			if g.length() < GEH_R - 0.5:
				_ist_drin(i)
		else:
			o = GEHEGE + g.normalized() * (GEH_R + 0.35)  # außen am Zaun entlang
	ort[i] = o


func _ist_drin(i: int) -> void:
	merke("b", x("b") | (1 << i))
	melde("rein", [i])
	if alle_drin():
		merke("t", main.draussen.klima.tage() + 1)
		main._send_team(0, "Alle vier Wolkenschafe sind im Gehege! Spring auf ihre Rücken, die federn wie ein Trampolin.")
		lohn(leute(14.0), "honig", 2, "Zwischen der Wolle steckte noch etwas für dich.")


@rpc("authority", "call_local", "unreliable_ordered")
func schafe_rpc(o: Array) -> void:
	if not multiplayer.is_server():
		ort = o.map(func(v): return Vector3(v.x, 0, v.y))


func bild(delta: float) -> void:
	var n := 0
	for i in ZAHL:
		var g: Node3D = schaf[i]
		n += 1 if drinnen(i) else 0
		var soll: Vector3 = PLAETZE[i] if alle_drin() else ort[i]
		var alt := Vector3(g.position.x, 0, g.position.z)
		var neu_: Vector3 = alt.lerp(soll, minf(1.0, delta * 7.0))
		var v := (neu_ - alt) / maxf(delta, 0.001)
		var tempo := clampf(v.length() / 3.0, 0.0, 1.0)
		if v.length() > 0.25:
			g.rotation.y = lerp_angle(g.rotation.y, atan2(-v.x, -v.z), minf(1.0, delta * 6.0))
		elif drinnen(i):
			g.rotation.y = lerp_angle(g.rotation.y, 0.4 - 0.25 * i, minf(1.0, delta * 2.0))
		var y := 0.12 + 0.08 * sin(uhr * 1.6 + i * 2.0) + absf(sin(uhr * 9.0 + i)) * 0.35 * tempo
		if hupf[i] >= 0.0:
			hupf[i] += delta
			y += sin(minf(1.0, hupf[i] / 0.6) * PI) * 1.6
			if hupf[i] > 0.6:
				hupf[i] = -1.0
		g.position = Vector3(neu_.x, y, neu_.z)
		g.rotation.x = sin(uhr * 9.0 + i) * 0.12 * tempo
	schild.text = "%d / %d" % [n, ZAHL]
	_federn(delta)


## Auf dem Rücken eines Schafs im Gehege: boing
func _federn(delta: float) -> void:
	prell -= delta
	var lp = main.local_player
	if prell > 0.0 or lp.ride_t >= 0.0 or lp.velocity.y > 0.5:
		return
	var l := ich_hier()
	for i in ZAHL:
		if drinnen(i) and Vector2(l.x - schaf[i].position.x, l.z - schaf[i].position.z).length() < 1.05 and l.y < 1.9 and (l.y > 0.5 or not lp.is_on_floor()):
			prell = 0.5
			lp.velocity.y = SPRUNG
			melde_boing.rpc(i)
			return


@rpc("any_peer", "call_local", "unreliable")
func melde_boing(i: int) -> void:
	if drin and i >= 0 and i < ZAHL:
		ton("boing", schaf[i].position, 0.0, randf_range(0.9, 1.2))
		pop(schaf[i].get_child(0), 0.35)


func fx(was: String, d: Array) -> void:
	var i := int(d[0])
	match was:
		"rein":
			hupf[i] = 0.0
			ton("glocke", schaf[i].position, 0.0, 1.3)
			ton("kapi", schaf[i].position, 0.0, 1.5)
			main.chips(wo(schaf[i].position + Vector3(0, 1.2, 0)), Color(1, 1, 1), 16)
			if alle_drin():
				spaeter(0.7, func(): sagen("Mäh! Na gut. Hier ist es auch schön.", GEHEGE + Vector3(0, 2.6, -0.6), 4.0))
				for k in ZAHL:
					spaeter(0.25 * k, func(): hupf[k] = 0.0)
		"maeh":
			ton("kapi", schaf[i].position, 0.0, 1.6)
			hupf[i] = 0.0
			sagen(SAGT[int(d[1]) % SAGT.size()], schaf[i].position + Vector3(0, 2.5, 0), 3.0)


func tat(_s: int, i: int) -> void:
	if i >= 0 and i < ZAHL:
		melde("maeh", [i, randi() % SAGT.size()])


func target(_p: Vector3) -> Array:
	if drin:
		for i in ZAHL:
			if fk.schaut(wo(schaf[i].position + Vector3(0, 0.9, 0)), 4.6, 0.86):
				return ["schaf", i]
	return []


func prompt(_t: Array) -> String:
	return "[E] Das Schaf streicheln" if alle_drin() else "[E] Mäh rufen. Lauf hinter das Schaf, dann rennt es ins Gehege"


func use(t: Array) -> void:
	will(int(t[1]))


## Prüfung: so läuft jemand, der die Schafe treibt, immer hinter das nächste freie Schaf
func treiber(ich: Vector3, delta: float) -> Vector3:
	var i := 0
	while drinnen(i):
		i += 1
	var tor := GEHEGE + Vector3(0, 0, -1.4)
	var hinter: Vector3 = ort[i] + (ort[i] - tor).normalized() * 2.4
	if ich.distance_to(ort[i]) < 2.0 and (ich - ort[i]).dot(ort[i] - tor) < 0.0:   # erst außen herum
		hinter = ich + Vector3(-(ort[i] - ich).z, 0, (ort[i] - ich).x).normalized() * 2.0
	return ich.move_toward(hinter, 5.5 * delta)


## Nach höchstens drei Minuten müssen alle drin sein
func probe() -> Array:
	_neu()
	merke("b", 0)
	var ich := Vector3(0, 0, -7)
	var t := 0.0
	while t < 180.0 and not alle_drin():
		t += 0.05
		ich = treiber(ich, 0.05)
		for k in ZAHL:
			_schaf(k, [ich], 0.05)
	print("WOLKENSCHAFE drin nach %.0f s: %d" % [t, x("b")])
	return [] if alle_drin() else ["wolkenschafe: nicht alle drin nach 180 s, Bits %d" % x("b")]


func bilder() -> Array:
	return [["schafe", Vector3(5.4, 0.3, -9.4), Vector3(0, 1.2, 0.5), 0.45, Callable()], ["schafe_drin", Vector3(-2.6, 0.3, -2.6), Vector3(0, 1.2, 4.6), 0.45, func():
		merke("b", 15)
		merke("t", main.draussen.klima.tage() + 1)
		await get_tree().create_timer(1.5).timeout]]
