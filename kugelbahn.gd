extends "res://spaetbau.gd"
## Update 199, ab Zone 12: die Kugelbahn. [E] legt eine Holzkugel in den Becher, er fährt sie hinauf, dann saust sie die Wendel hinunter und
## hüpft über acht Klangstäbe in die Schale. Jede Kugel spielt eine Zeile von "Bruder Jakob". Nach vier Kugeln ist das Lied fertig,
## dann dreht sich das Dach und alle Kugeln springen aus dem Korb. Bis zu sechs Kugeln rollen zugleich, jede in der Farbe ihres Spielers.

const SR := 2.3                   # wie art/spaetbauten.py
const T_AUF := 2.8
const T_WENDEL := T_AUF + 7.0
const T_AUS := T_WENDEL + 0.7
const HOPS := 0.36
const T_SCHALE := T_AUS + HOPS * 9.0
const T_ENDE := T_SCHALE + 1.6
const HOECHSTENS := 6
const ABSTAND := 1.2
const LIED := [[0, 1, 2, 0, 0, 1, 2, 0], [2, 3, 4, 4, 2, 3, 4, 4], [4, 5, 4, 3, 2, 2, 0, 0], [0, 4, 0, 0, 0, 4, 0, 0]]
const FARBEN := [Color(0.85, 0.3, 0.22), Color(0.25, 0.5, 0.75), Color(0.95, 0.75, 0.2), Color(0.4, 0.65, 0.25), Color(0.6, 0.4, 0.75), Color(0.95, 0.95, 0.9)]
const KORB := Vector3(-0.6, 0.06, -3.4)

var kugeln: Array = []            # [Sekunden, Farbe, Zeile, letzte gespielte Note]
var zeile := 0
var fest_t := -1.0                # so lange läuft das Fest schon
var kugel_n: Array = []
var staebe: Array = []
var becher: MeshInstance3D
var krone: Node3D
var bunt: CPUParticles3D


func _init() -> void:
	z = -30
	ab = 12
	plaetze = 0
	titel = "Kugelbahn"
	neu_text = "Leg eine Kugel hinein und hör zu, was sie spielt!"
	icon = "sb_kugel"
	PLATZ = AABB(Vector3(-3.5, 0.1, -4.2), Vector3(7.0, 9, 7.3))


func _ort() -> void:
	ding("KugelTurm")
	ding("KugelSchale", Vector3(2.95, 0.06, -2.5))
	ding("KugelKorb", KORB)
	becher = ding("KugelBecher", Vector3(SR, 0.45, 0))
	for k in 8:
		var s := ding("KlangStab", stab(k))
		s.scale = Vector3(1, 1, 0.92 - 0.05 * k)
		staebe.append(s)
	var km := SphereMesh.new()
	km.radius = 0.23
	km.height = 0.46
	km.radial_segments = 10
	km.rings = 6
	for i in HOECHSTENS:
		var mi := MeshInstance3D.new()
		mi.mesh = km
		mi.material_override = main._mat(FARBEN[i])
		mi.visible = false
		node.add_child(mi)
		kugel_n.append(mi)
	bunt = partikel(Vector3(0, 7.0, 0), Color(0.98, 0.8, 0.3), 50, 1.6, Vector3(0, 6.0, 0), 1.2, 0.13, 7.0)
	bunt.one_shot = true
	bunt.explosiveness = 0.8
	bunt.spread = 70.0
	kiste(Vector3(3.0, 7.0, 3.0), Vector3(0, 3.5, 0))
	kiste(Vector3(5.6, 1.1, 0.9), Vector3(0.1, 0.6, -2.5))
	schild("KUGELBAHN", Vector3(0, 6.62, -1.74), 44, Color(0.28, 0.16, 0.07))


static func stab(k: int) -> Vector3:
	return Vector3(-SR + 0.62 * k, 1.28 - 0.085 * k, -2.5)


## Wo ist die Kugel nach s Sekunden?
static func bahn(s: float) -> Vector3:
	if s < T_AUF:
		return Vector3(SR, lerpf(0.55, 6.0, smoothstep(0.0, 1.0, s / T_AUF)), 0)
	if s < T_WENDEL:
		var u := pow((s - T_AUF) / (T_WENDEL - T_AUF), 1.25)
		return rund(90.0 + 900.0 * u, SR, 6.02 - 4.1 * u)
	if s < T_AUS:
		var u := (s - T_WENDEL) / (T_AUS - T_WENDEL)
		return Vector3(-SR, lerpf(1.92, 1.75, u), -1.7 * u)
	var h := clampf((s - T_AUS) / HOPS, 0.0, 9.0)
	var k := mini(int(h), 8)
	var a := Vector3(-SR, 1.75, -1.7) if k == 0 else stab(k - 1) + Vector3(0, 0.29, 0)
	var b := Vector3(2.95, 0.55, -2.5) if k == 8 else stab(k) + Vector3(0, 0.29, 0)
	var u := h - k
	return a.lerp(b, u) + Vector3(0, (0.9 if k > 0 else 0.3) * 4.0 * 0.45 * u * (1.0 - u), 0)


# ---------------------------------------------------------------- Bewegung

func lauf(delta: float) -> void:
	for k in kugeln:
		k[0] += delta
		var n := clampi(int((k[0] - T_AUS) / HOPS), 0, 8)
		while k[3] < n:
			note(LIED[k[2]][k[3]], stab(k[3]))
			k[3] += 1
		if k[0] >= T_SCHALE and k[3] == 8:
			k[3] = 9
			ton("klack", Vector3(2.95, 0.5, -2.5), -2.0, 0.8)
			if k[2] == LIED.size() - 1:
				_fest()
	kugeln = kugeln.filter(func(k): return k[0] < T_ENDE)
	if fest_t >= 0.0:
		fest_t += delta
		if fest_t > 6.0:
			fest_t = -1.0


func _fest() -> void:
	fest_t = 0.0
	ton("perfekt", Vector3(0, 6, 0))
	if bunt:
		bunt.restart()
		bunt.emitting = true
	if not headless and in_der_naehe(20.0):
		main.notify_local("Das ganze Lied! Vier Kugeln haben es zusammen gespielt.")


func _nah(_delta: float) -> void:
	var hoch := 0.0
	for i in HOECHSTENS:
		var da: bool = i < kugeln.size()
		kugel_n[i].visible = da
		if not da:
			continue
		var s: float = kugeln[i][0]
		var p := bahn(s)
		kugel_n[i].position = p
		kugel_n[i].material_override.albedo_color = FARBEN[int(kugeln[i][1]) % FARBEN.size()]
		if s < T_AUF:
			hoch = p.y - 0.05
	becher.position.y = lerpf(becher.position.y, maxf(0.45, hoch - 0.05), 0.35)
	for k in 8:
		var tief := 0.0
		for q in kugeln:
			var seit: float = q[0] - T_AUS - HOPS * (k + 1)
			if seit >= 0.0 and seit < 0.4:
				tief = maxf(tief, (1.0 - seit / 0.4) * absf(sin(seit * 30.0)))
		staebe[k].position.y = stab(k).y - 0.09 * tief
		staebe[k].scale.x = 1.0 + 0.2 * tief


# ---------------------------------------------------------------- Host

func wunsch(s: int, was: String, _i: int) -> void:
	if was != "kugel" or kugeln.size() >= HOECHSTENS or kugeln.any(func(k): return k[0] < ABSTAND):
		return
	fx.rpc("kugel", [main.players_node.get_children().map(func(p): return p.peer_id).find(s), zeile])


func passiert(was: String, d: Array) -> void:
	if was != "kugel":
		return
	kugeln.append([0.0, int(d[0]), int(d[1]), 0])
	zeile = (int(d[1]) + 1) % LIED.size()
	ton("klack", KORB + Vector3(0, 0.8, 0), -2.0, 1.2)


func stand() -> Array:
	return [zeile, kugeln]


func setze(d: Array) -> void:
	zeile = int(d[0])
	if d[1].size() != kugeln.size():
		kugeln = d[1].duplicate(true)


func target(_p: Vector3) -> Array:
	return ["kugel"] if steht() and kugeln.size() < HOECHSTENS and im_blick([[KORB + Vector3(0, 0.8, 0), 4.0, 0.7], [Vector3(0, 2.5, 0), 5.5, 0.75]]) >= 0 else []


func prompt(_p: Array) -> String:
	return "[E] Eine Kugel auf die Bahn legen (Zeile %d von 4)" % (zeile + 1)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt := bahn(0.0)
	var s := 0.0
	while s < T_ENDE:
		s += 1.0 / 60.0
		var neu := bahn(s)
		if neu.distance_to(alt) > 0.35:
			f.append("kugelbahn springt bei %.2f um %.2f" % [s, neu.distance_to(alt)])
			break
		alt = neu
	_davor(func():
		for i in 4:
			req("kugel", 0)
			req("kugel", 0)  # zu schnell hintereinander
			lauf(ABSTAND + 0.1))
	if kugeln.size() != 4 or zeile != 0:
		f.append("kugelbahn %d Kugeln, Zeile %d" % [kugeln.size(), zeile])
	for i in 200:
		lauf(0.1)
	if not kugeln.is_empty() or fest_t >= 0.0:
		f.append("kugelbahn hört nicht auf")
	return f


func posen() -> void:
	if node == null:
		errichten(false)
	pose("sb_kugel", Vector3(-1.5, 0.5, -11.0), Vector3(0, 4.0, 0), 0.12, func():
		set_process(false)
		kugeln = [[T_AUF + 1.5, 0, 0, 0], [T_AUF + 3.8, 1, 1, 0], [T_WENDEL - 0.6, 2, 2, 0], [T_AUS + HOPS * 4.5, 3, 3, 4]]
		_nah(0.0))
