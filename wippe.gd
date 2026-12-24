extends "res://mitfahrt.gd"
## vv-mitte, ab Zone 7: die Kapi-Wippe. Auf dem hohen Turm wartet Klops, das dickste Wasserschwein im Dschungel.
## Bis zu drei Freunde setzen sich unten auf den Balken, dann ruft jemand Klops mit [E]. Er springt aufs andere Ende, und alle fliegen im hohen
## Bogen in den Heuhaufen. Springt ein Freund vom Turm mit, geht es noch höher. Mit dem Wunsch "Klopsine" springen zwei Wasserschweine.
## Alles läuft über eine einzige Uhr (lz), die auf allen Rechnern gleich ist. Allein geht es auch.

const DX := -1.5                       # der Drehpunkt sitzt etwas links von der Platz-Mitte
const DREH := Vector3(DX, 1.62, 0)     # wie art/wunschdinge.py
const TURM := Vector3(DX + 6.0, 0, 0)
const HEU := Vector3(DX - 2.6, 0, 2.7)
const GRAD := 14.5
const SITZE := 3                       # Platz 3 = oben auf dem Turm neben Klops
const LANDET := 4.0                    # hier kommt Klops auf (Balken, lokal)
const T_AUF := 0.95                    # Klops trifft den Balken
const T_FLUG := 2.6
const T_HEU := T_AUF + T_FLUG
const T_WEG := T_HEU + 1.6             # dann stehen alle aus dem Heu auf
const T_ENDE := 11.5                   # Klops ist wieder oben
const HOEHE := [6.5, 9.0, 11.5]        # allein, mit Hilfe, mit viel Hilfe
const RUFE := ["Ich komme!", "Achtung, dick!", "Festhalten!", "Platz da unten!", "Eins, zwei, plumps!"]

var lz := -1.0
var hilft := 0                         # wie viele zusätzlich springen
var balken: Node3D
var klopse: Array = []
var blase_n: Label3D
var staub_n: CPUParticles3D
var gelandet := false
var geknallt := false


func _init() -> void:
	z = -10
	ab = 7
	plaetze = SITZE + 1
	titel = "Kapi-Wippe"
	neu_text = "Setzt euch auf den Balken und ruft Klops!"
	icon = "wd_wippe"
	PLATZ = AABB(Vector3(-6.4, 0.1, -4.6), Vector3(12.8, 6, 9.4))


func _ort() -> void:
	ding("WippeBock", Vector3(DX, 0, 0))
	balken = ding("WippeBalken", DREH)
	ding("WippeTurm", TURM)
	ding("Heuhaufen", HEU)
	klopse = [ding("Klops")]
	blase_n = fk.blase(klopse[0], 2.2)
	blase_n.visible = false
	staub_n = partikel(HEU + Vector3(0, 0.8, 0), Color(0.92, 0.76, 0.36), 40, 1.4, Vector3(0, 4.5, 0), 1.2, 0.11, 7.0)
	staub_n.one_shot = true
	staub_n.explosiveness = 0.9
	staub_n.spread = 60.0
	kiste(Vector3(1.5, 1.5, 1.3), Vector3(DX, 0.75, 0))
	kiste(Vector3(1.9, 5.2, 1.9), TURM + Vector3(0, 2.6, 0))
	kiste(Vector3(3.2, 0.7, 3.2), HEU + Vector3(0, 0.3, 0))
	schild("KAPI-WIPPE", TURM + Vector3(0, 3.55, -0.98), 40, Color(1, 0.94, 0.78))
	_stellen(0.0)


# ---------------------------------------------------------------- Bewegung

## Neigung des Balkens in Grad: + = Sitz-Ende unten
static func neigung(s: float) -> float:
	if s < T_AUF:
		return GRAD
	if s < T_AUF + 0.16:
		return lerpf(GRAD, -GRAD, (s - T_AUF) / 0.16)
	return lerpf(-GRAD, GRAD, smoothstep(T_WEG + 0.4, T_WEG + 1.8, s))


## Punkt auf dem Balken bei x, wenn er g Grad geneigt ist
static func auf_balken(x: float, g: float) -> Vector3:
	return DREH + Vector3(x, 0.1, 0).rotated(Vector3.BACK, deg_to_rad(g))


static func sitz_x(i: int) -> float:
	return -4.15 + i * 0.85


func hoch() -> float:
	return HOEHE[clampi(hilft, 0, 2)]


## Wo ist Klops (k = 0) oder Klopsine (k = 1)? [Ort, Blickrichtung]
func klops_ort(s: float, k: int) -> Array:
	var oben := TURM + Vector3(-0.35 + 0.1 * k, 4.38, -0.42 if k == 0 else 0.42)
	var g := neigung(maxf(s, 0.0))
	var auf := auf_balken(LANDET - 0.1 * k, g) + Vector3(0, 0, -0.1 if k == 0 else 0.25)
	if s < 0.0:
		return [oben + Vector3(0, 0.03 * absf(sin(uhr * 2.4 + k)), 0), PI / 2.0]
	if s < T_AUF:
		var u := clampf((s - 0.12 * k) / (T_AUF - 0.12 * k), 0.0, 1.0)
		return [oben.lerp(auf, u) + Vector3(0, 1.9 * sin(PI * u) * (1.0 - u * 0.3), 0), PI / 2.0 + 0.4 * sin(u * 9.0)]
	if s < T_WEG:
		return [auf, PI / 2.0]
	# herunter hüpfen, um den Turm herum und die Leiter hoch
	var weg := [auf_balken(LANDET, -GRAD), TURM + Vector3(-1.6, 0, -1.9 - 0.4 * k), TURM + Vector3(2.4, 0, -1.9 - 0.4 * k), TURM + Vector3(2.6, 0, 0), oben + Vector3(0.6, 0, 0.0), oben]
	var zeit := [T_WEG, T_WEG + 0.7, T_WEG + 2.6, T_WEG + 3.5, T_WEG + 5.6, T_ENDE]
	for i in 5:
		if s < zeit[i + 1]:
			var u: float = (s - zeit[i]) / (zeit[i + 1] - zeit[i])
			var h: Vector3 = weg[i + 1] - weg[i]
			var hops: float = 0.9 * sin(PI * u) if i == 0 else 0.1 * absf(sin(s * 11.0 + k))
			return [weg[i].lerp(weg[i + 1], u) + Vector3(0, hops, 0), atan2(-h.x, -h.z) if i != 3 else PI / 2.0]
	return [oben, PI / 2.0]


## Ziel im Heu für Platz i
static func heu_ort(i: int) -> Vector3:
	return HEU + Vector3([-0.9, 0.1, 1.0, 0.0][i], 0.75, [0.2, 0.7, 0.1, -0.6][i])


func sitz(i: int) -> Vector3:
	if i == SITZE:  # oben neben Klops, springt mit, bleibt auf dem Balken stehen
		var w := clampf(lz / T_AUF, 0.0, 1.0)
		return (TURM + Vector3(0.2, 4.4, 0.45)).lerp(auf_balken(3.2, neigung(maxf(lz, 0.0))), w) + Vector3(0, 1.6 * sin(PI * w), 0)
	var auf := auf_balken(sitz_x(i), neigung(maxf(lz, 0.0))) - Vector3(0, 0.36, 0)
	if lz < T_AUF + 0.08:
		return auf
	var u := clampf((lz - T_AUF - 0.08) / (T_FLUG - 0.08), 0.0, 1.0)
	var los := auf_balken(sitz_x(i), neigung(T_AUF + 0.08)) - Vector3(0, 0.36, 0)
	return los.lerp(heu_ort(i), u) + Vector3(0, 4.0 * hoch() * (1.0 + 0.08 * (2 - i)) * u * (1.0 - u), 0)


func sitz_dreh(i: int) -> Basis:
	if i == SITZE:
		return Basis(Vector3.UP, PI / 2.0)
	if lz < T_AUF:
		return Basis(Vector3.UP, -PI / 2.0)
	var u := clampf((lz - T_AUF) / T_FLUG, 0.0, 1.0)
	return Basis(Vector3.UP, -PI / 2.0) * Basis(Vector3.RIGHT, u * TAU * (1 + i % 2))  # Salto


func ausstieg(i: int) -> Vector3:
	if i == SITZE:
		return TURM + Vector3(-2.2, 0.3, -2.6)
	return Vector3(DX - 3.6 + i * 1.3, 0.3, -2.4) if lz < T_AUF else heu_ort(i) + Vector3(0, 0.3, 2.1)


func lauf(delta: float) -> void:
	if lz < 0.0:
		return
	lz += delta
	if lz >= T_AUF and not geknallt:
		geknallt = true
		ton("bumm", DREH + Vector3(LANDET, 0, 0), -2.0, 0.8)
		ton("boing", DREH, 0.0, 0.8)
		if not gaeste.values().filter(func(i): return i < SITZE).is_empty():
			ton("huiii", DREH + Vector3(-4, 3, 0), -2.0)
	if lz >= T_HEU and not gelandet:
		gelandet = true
		if not gaeste.values().filter(func(i): return i < SITZE).is_empty():
			ton("raschel", HEU, 2.0, 0.8)
			ton("plumps", HEU, -2.0)
			if staub_n:
				staub_n.restart()
				staub_n.emitting = true
	if lz >= T_WEG and multiplayer.is_server():
		for s in gaeste.keys():
			fx.rpc("raus", [s])
	if lz >= T_ENDE:
		lz = -1.0


func _nah(_delta: float) -> void:
	_stellen(lz)
	var lp = main.local_player
	if lz >= 0.0 and lz < T_AUF + 0.4 and lp and lp.ride_t < 0.0:  # niemand steht dort, wo Klops aufkommt
		var l: Vector3 = node.global_transform.affine_inverse() * lp.global_position - DREH
		if absf(l.x) < 5.2 and absf(l.z) < 1.3 and l.y < 2.0:
			lp.push = node.global_basis * Vector3(0, 0, -7.0 if l.z < 0.0 else 7.0)


func _stellen(s: float) -> void:
	balken.rotation.z = deg_to_rad(neigung(maxf(s, 0.0)))
	if klopse.size() == 1 and fk.wuensche.hat("klopsine"):
		klopse.append(ding("Klops"))
		klopse[1].scale = Vector3.ONE * 0.86
	for k in klopse.size():
		var o := klops_ort(s, k)
		klopse[k].position = o[0]
		klopse[k].rotation.y = o[1]
		klopse[k].scale = Vector3.ONE * (0.86 if k == 1 else 1.0) * (Vector3(1.15, 0.72, 1.15) if s > T_AUF and s < T_AUF + 0.25 else Vector3.ONE)
	blase_n.visible = s >= 0.0 and s < 2.2


# ---------------------------------------------------------------- Host

func platz_da(_i: int) -> bool:
	return lz < 0.0


func wunsch(_s: int, was: String, _i: int) -> void:
	if was != "ruf" or lz >= 0.0:
		return
	var n := (1 if gaeste.values().has(SITZE) else 0) + (1 if fk.wuensche.hat("klopsine") else 0)
	fx.rpc("los", [n, randi() % RUFE.size()])


func passiert(was: String, d: Array) -> void:
	if was != "los":
		return
	lz = 0.0
	hilft = int(d[0])
	geknallt = false
	gelandet = false
	if blase_n:
		blase_n.text = tr(RUFE[int(d[1])])
	ton("kapi", TURM + Vector3(0, 4, 0), 2.0, 0.7)


func stand() -> Array:
	return [lz, hilft]


func setze(d: Array) -> void:
	if absf(lz - float(d[0])) > 0.5:
		lz = float(d[0])
		geknallt = lz >= T_AUF
		gelandet = lz >= T_HEU
	hilft = int(d[1])


# ---------------------------------------------------------------- [E]

func target(_p: Vector3) -> Array:
	if not steht() or lz >= 0.0:
		return []
	var i := _platz_im_blick(3.6, 0.75)
	if i >= 0 and i != SITZE:
		return ["rein", i]
	var punkte := [[welt(TURM + Vector3(1.9, 1.2, 0)), 3.0, 0.7], [welt(TURM + Vector3(-1.0, 1.4, 0)), 4.5, 0.7]]
	var k: int = main.interact.bester(punkte, self)
	if k == 0 and not gaeste.values().has(SITZE):
		return ["rein", SITZE]
	return ["ruf"] if k >= 0 else []


func fahrt_target() -> Array:
	return ["ruf"] if lz < 0.0 else ["flug"]


func prompt(p: Array) -> String:
	match p[0]:
		"rein":
			return "[E] Zu Klops auf den Turm klettern" if p[1] == SITZE else "[E] Auf die Wippe setzen"
		"ruf":
			return "[E] Klops rufen. Springen: absteigen" if gaeste.has(main._my_id()) else "[E] Klops rufen"
	return ""


func use(p: Array) -> void:
	if p[0] != "flug":
		super(p)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := _sitz_test("wippe")
	var lp = main.local_player
	var o: Vector3 = lp.global_position
	lp.global_position = welt(ausstieg(0))
	req("rein", 1)
	req("ruf", 0)
	req("ruf", 0)
	if lz < 0.0:
		f.append("wippe Klops kommt nicht")
	var alt := sitz(1)
	var hoechst := 0.0
	while lz >= 0.0 and lz < T_WEG - 0.05:
		lauf(1.0 / 60.0)
		var neu := sitz(1)
		if neu.distance_to(alt) > 0.65:
			f.append("wippe springt bei %.2f um %.2f" % [lz, neu.distance_to(alt)])
			break
		alt = neu
		hoechst = maxf(hoechst, neu.y)
	if hoechst < 6.0 or alt.distance_to(heu_ort(1)) > 0.05:
		f.append("wippe Flug %.1f hoch, landet %s" % [hoechst, alt])
	for i in 100:
		lauf(0.1)
	if lz >= 0.0 or not gaeste.is_empty():
		f.append("wippe endet nicht")
	if lp.ride_t >= 0.0:
		lp.ride_t = -1.0
		main.ride_done()
	lp.global_position = o
	return f


func posen() -> void:
	if node == null:
		errichten(false)
	pose("wippe", Vector3(-1.0, 0.5, -12.5), Vector3(-0.5, 2.6, 0), 0.1)
	pose("wippe_flug", Vector3(-3.0, 0.5, -14.0), Vector3(-2.5, 4.4, 0), 0.24, func():
		set_process(false)
		main.prog.get_or_add("wuensche", {})["klopsine"] = true
		gaeste = {main._my_id(): 0}
		lz = T_AUF + 0.9
		hilft = 1
		_stellen(lz))
	pose("wippe_heu", Vector3(-2.0, 0.5, 9.5), Vector3(-3.0, 1.6, 0), 0.0, func():
		gaeste = {}
		lz = T_WEG + 2.0
		_stellen(lz))
	pose("wippe_freunde", Vector3(-3.6, 0.5, -7.0), Vector3(-3.6, 1.5, 0), 0.0, func():
		set_process(true)
		gaeste = {}
		freunde([0, 1, 2, SITZE])
		lz = -1.0
		_stellen(lz))
