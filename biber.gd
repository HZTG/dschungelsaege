extends "res://neuort.gd"
## Update 170 Biber bauen einen Damm: Wer ihnen Holz hinlegt, sieht am nächsten Camp-Tag ein Stück mehr Damm und mehr Wasser.
## Vier Tage Arbeit: Pfütze, Tümpel, Teich, ein See mit Burg, Seerosen und Fischen. Am Teich darf jeder am Tag dreimal keschern.
## Update 179: Am fertigen See gibt es eigene Fische und Extras (seefische.gd), die Biber klettern über den Damm, schaukeln und rutschen.
## Daten: main.prog.biber {s: Stufe 0..4, h: Holz auf dem Stapel, tag: Camp-Tag, an dem der Stapel voll war}

const TF_NAME := ["Nagi", "Bohle", "Frau Span"]
const BG := "biberdamm"
const HOLZ := [20, 30, 40, 50]
const SEE := Vector3(0, 0, 1.6)
const GROESSE := [0.0, 0.34, 0.58, 0.8, 1.0]     # so groß ist der See je Stufe
const RX := 4.6
const RZ := 5.0
const DAMM := Vector3(0, 0, -4.4)
const STAPEL := Vector3(-4.0, 0, -6.6)
const TAFEL := Vector3(-2.3, 0, -6.9)
const FANG_MAX := 3
const MATTE := Vector3(3.2, 0, -6.9)
const LEITER := Vector3(6.3, 0, -0.6)
const RUTSCH := [Vector3(5.75, 1.5, -0.6), Vector3(5.4, 1.5, -0.6), Vector3(4.95, 1.12, -0.6), Vector3(4.4, 0.64, -0.6), Vector3(3.85, 0.32, -0.6), Vector3(3.2, 0.22, -0.6), Vector3(2.5, -0.13, -0.5)]
const SPRUCH := ["Knabber, knabber. Entschuldigung, mit vollem Mund.", "Habt ihr Eiche? Wir nehmen auch Kiefer.", "Früher Feierabend? Kennen wir nicht.", "Der Stock da ist mein Lieblingsstock. Nicht anfassen."]
const SPRUCH_SEE := ["Schön nass hier. Danke!", "Kopfsprung? Bei uns heißt das Bauchklatscher.", "Unser See! Mit Fischen drin! Die zahlen keine Miete."]

var tiere_: Array = []
var daemme: Array = []
var wasser: MeshInstance3D
var ufer: Node3D
var burg: Node3D
var schmuck: Array = []
var fische: Array = []
var stamm_n: Array = []
var tafel: Label3D
var damm_koll: StaticBody3D
var gebaut := ""
var gr := 0.0                # gezeigte Größe, wächst langsam
var redet := -1
var rede_t := 8.0
var fang_t := 0.0
var fang_ms := {}
var hilf_ort := Vector3.ZERO # hier bauen gerade alle drei
var hilf_t := 0.0


func _init() -> void:
	_init_ort(7)
	titel = "Bibersee"
	neu_text = "Legt den Bibern Holz hin, dann bauen sie euch einen See."
	icon = "item_fisch"
	PLATZ = AABB(Vector3(-6.5, 0.1, -8.0), Vector3(13.0, 2.6, 16.0))


func stand() -> Dictionary:
	var d: Dictionary = main.prog.get("biber", {})
	return d if d.has("s") else {"s": 0, "h": 0, "tag": -1}


func stufe() -> int:
	return int(stand().s)


func tag() -> int:
	return int(main.draussen.klima.tage())


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_holz() -> void:
	if multiplayer.is_server() and da(main._sender(), 14.0):
		holz_legen(main._sender())


func holz_legen(s: int) -> void:
	var d := stand().duplicate(true)
	if int(d.s) >= HOLZ.size():
		return
	var fehlt: int = HOLZ[int(d.s)] - int(d.h)
	if fehlt <= 0:
		return
	var n := holz_nehmen(s, fehlt)
	if n == 0:
		main._tell(s, "Du hast kein Holz dabei, und im Lager ist auch keins.")
		return
	d.h = int(d.h) + n
	if int(d.h) >= HOLZ[int(d.s)]:
		d.tag = tag()
		main._send_team(0, "Der Stapel ist voll! Die Biber bauen über Nacht weiter.")
	main.prog["biber"] = d
	main.sync_prog.rpc(main.prog)
	fx.rpc("holz", 0)


func _host(_delta: float) -> void:
	var d := stand()
	if int(d.s) < HOLZ.size() and int(d.h) >= HOLZ[int(d.s)] and tag() > int(d.tag):
		wachsen()


func wachsen() -> void:
	var d := stand().duplicate(true)
	d.s = int(d.s) + 1
	d.h = 0
	main.prog["biber"] = d
	main.sync_prog.rpc(main.prog)
	fx.rpc("gebaut", d.s)


@rpc("any_peer", "call_local", "reliable")
func req_fang() -> void:
	if multiplayer.is_server() and da(main._sender(), 14.0):
		fangen(main._sender())


func fangen(s: int) -> void:
	var ms := Time.get_ticks_msec()
	if stufe() != 3 or ms - int(fang_ms.get(s, -9999)) < 1500:
		return
	fang_ms[s] = ms
	if not fk.heute_frei(s, "biberfisch", FANG_MAX):
		main._tell(s, "Die Biber sagen: genug Fisch für heute. Nach der Nacht im Camp gibt es neuen!")
		return
	fk.heute_plus(s, "biberfisch")
	var it: String = "goldfisch" if randf() < 0.2 else "fisch"
	main._give(s, it, 1)
	main._tell(s, "Platsch! Du hast etwas im Kescher: %s." % main.ITEMS[it].name)
	main.sync_prog.rpc(main.prog)
	fx.rpc("fang", s)


@rpc("authority", "call_local", "reliable")
func fx(was: String, i: int) -> void:
	if headless or node == null:
		return
	match was:
		"holz":
			melde(welt(STAPEL + Vector3(0, 0.6, 0)), Color(0.7, 0.5, 0.3), "holzblock")
			for b in tiere_:
				b["freut"] = 2.0
		"gebaut":
			main.play_sfx("platsch", welt(SEE), 2.0)
			for b in tiere_:
				b["freut"] = 5.0
			if fk.nah(node, 90.0):
				main.show_banner("DIE BIBER HABEN GEBAUT", ["Eine Pfütze! Aber eine sehr stolze Pfütze.", "Der Damm hält! Der Tümpel reicht schon bis zum Bauch.", "Ein richtiger Teich! Und da schwimmt schon etwas.", "Der See ist fertig! Mit Burg, Seerosen und Fischen."][i - 1])
			if i == HOLZ.size():
				main.confetti_at(welt(SEE + Vector3(0, 2, 0)))
		"fang":
			var p = main._player(i)
			if p:
				melde(p.global_position + p.global_basis * Vector3(0, 0.2, -1.2), Color(0.6, 0.85, 1.0), "platsch")


# ---------------------------------------------------------------- Bauen

func _ort() -> void:
	ufer = fk.teil(node, BG, "SeeUfer", SEE)
	wasser = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.0
	cm.bottom_radius = 1.0
	cm.height = 0.02
	cm.radial_segments = 40
	wasser.mesh = cm
	wasser.position = SEE + Vector3(0, 0.07, 0)
	if not headless:
		wasser.material_override = main.water_mat(0.02).duplicate()   # eigener Wasserstand, die Trockenzeit senkt nur Flüsse und Meer
	node.add_child(wasser)
	wasser.set_meta("darf_rein", true)
	for i in 3:
		var d: Node3D = fk.teil(node, BG, "Damm%d" % (i + 1), DAMM, PI)
		d.set_meta("darf_rein", true)
		daemme.append(d)
	burg = fk.teil(node, BG, "BiberBurg", SEE + Vector3(1.6, 0, 2.2), 0.35)
	burg.set_meta("darf_rein", true)
	fk.teil(node, BG, "BiberStapel", STAPEL)
	for i in 12:
		var l := MeshInstance3D.new()
		l.mesh = main.log_mesh
		l.material_override = main.log_mat
		l.scale = Vector3.ONE * 0.9
		l.rotation = Vector3(0, 0, PI / 2)
		var r := i / 4
		l.position = STAPEL + Vector3(0.0, 0.24 + 0.24 * r, -0.36 + 0.24 * (i % 4) + 0.06 * (r % 2))
		l.visible = false
		node.add_child(l)
		stamm_n.append(l)
	var ta: Node3D = fk.teil(node, BG, "BiberTafel", TAFEL)
	tafel = fk.schild(ta, "", Vector3(0, 1.12, -0.085), 26, Color(0.28, 0.16, 0.07))
	tafel.visibility_range_end = 30.0
	for i in 7:   # Schilf am Rand, Seerosen auf dem Wasser
		var a := 0.5 + i * 0.62
		schmuck.append([fk.teil(node, BG, "Schilf", SEE, a * 3.0), a, 1.06, 2 if i % 2 == 0 else 3])
	for i in 5:
		var a := 0.2 + i * 1.3
		var s: Node3D = fk.teil(node, BG, "Seerose", SEE + Vector3(0, 0.09, 0), a * 2.0, 1.2)
		schmuck.append([s, a, 0.62 if i % 2 == 0 else 0.4, 3 if i % 2 == 0 else 4])
	for i in 4:
		var f: Node3D = fk.teil(node, BG, "SeeFisch", SEE, 0.0, 1.3)
		f.set_meta("darf_rein", true)
		fische.append(f)
	for i in 3:
		var n := Node3D.new()
		n.position = STAPEL + Vector3(1.0 + i, 0, 1.3)
		node.add_child(n)
		var k := Node3D.new()
		n.add_child(k)
		main.laufregel.dazu(n, 1.3, {"huepft": true})
		var b := {"n": n, "k": k, "i": i, "u": i * 0.33, "freut": 0.0, "beine": [], "blase": fk.blase(n, 1.25)}
		fk.teil(k, BG, "BiberK", Vector3.ZERO)
		b["kopf"] = fk.teil(k, BG, "BiberKopf", Vector3(0, 0.42, -0.24))
		b["schwanz"] = fk.teil(k, BG, "BiberSchwanz", Vector3(0, 0.12, 0.3))
		for p in [Vector3(-0.16, 0.12, -0.18), Vector3(0.16, 0.12, -0.18), Vector3(-0.16, 0.12, 0.18), Vector3(0.16, 0.12, 0.18)]:
			b.beine.append(fk.teil(k, BG, "BiberBein", p))
		var st := MeshInstance3D.new()   # Stock im Maul
		st.mesh = main.log_mesh
		st.material_override = main.log_mat
		st.scale = Vector3.ONE * 0.32
		st.rotation = Vector3(0, 0, PI / 2)
		st.position = Vector3(0, -0.06, -0.3)
		b.kopf.add_child(st)
		b["stock"] = st
		n.scale = Vector3.ONE * [1.15, 1.0, 0.85][i]
		tiere_.append(b)
	damm_koll = fk.kollision(node, [[Vector3(4.2, 0.5, 1.4), DAMM + Vector3(0, 0.25, 0.1)], [Vector3(9.0, 1.0, 1.4), DAMM + Vector3(0, 0.5, 0.4)], [Vector3(2.2, 1.0, 2.2), SEE + Vector3(1.6, 0.5, 2.2)]])
	fk.kollision(node, [[Vector3(2.2, 0.9, 0.9), STAPEL + Vector3(0, 0.45, 0)]])


func _takt(delta: float) -> void:
	var s := stufe()
	var h := int(stand().h)
	var sig := "%d %d" % [s, h]
	if sig != gebaut:
		if gebaut == "":
			gr = GROESSE[s]
		gebaut = sig
		for i in 3:
			daemme[i].visible = i == mini(s, 3) - 1
		burg.visible = s >= 4
		for i in 3:
			(damm_koll.get_child(i) as CollisionShape3D).set_deferred("disabled", [s < 1, s < 3, s < 4][i])
		for x in schmuck:
			x[0].visible = s >= x[3]
		for i in fische.size():
			fische[i].visible = s >= 3 and i < (2 if s == 3 else 4)
		if s < HOLZ.size():
			for i in stamm_n.size():
				stamm_n[i].visible = i < ceili(12.0 * h / HOLZ[s])
			tafel.text = tr("HOLZ FÜR BIBER") + "\n%d / %d" % [h, HOLZ[s]]
		else:
			for l in stamm_n:
				l.visible = false
			tafel.text = "BIBERSEE"
	if headless or absf(gr - GROESSE[s]) < 0.001 and gr == wasser.scale.x / RX:
		return
	gr = move_toward(gr, GROESSE[s], delta * 0.06)
	var da_ := gr > 0.01
	wasser.visible = da_
	ufer.visible = da_
	if da_:
		wasser.scale = Vector3(RX * gr, 1, RZ * gr)
		ufer.scale = Vector3(RX * gr, 1.0, RZ * gr)
	for x in schmuck:
		x[0].position = SEE + Vector3(cos(x[1]) * RX * gr * x[2], 0.09 if x[2] < 1.0 else 0.03, sin(x[1]) * RZ * gr * x[2])


## Höhe unter den Pfoten am fertigen See: im Wasser etwas tiefer, über den Damm klettern sie drüber
func _boden(p: Vector3) -> float:
	var d := absf(p.z - DAMM.z - 0.25) / 1.25
	if d < 1.0 and absf(p.x) < 5.0:
		return 1.05 * (1.0 - d * d) * (1.0 - 0.6 * pow(absf(p.x) / 5.0, 2.0))
	return -0.13 if Vector2((p.x - SEE.x) / RX, (p.z - SEE.z) / RZ).length() < 0.97 else 0.08 if Vector2((p.x - SEE.x) / RX, (p.z - SEE.z) / RZ).length() < 1.25 else 0.0


## Schaukeln oder rutschen, sobald der Biber dort ist. true = Haltung gesetzt
func _spielen(b: Dictionary, was: String, ph: float, delta: float) -> bool:
	var n: Node3D = b.n
	if was == "matte":
		if main._flat(n.position).distance_to(main._flat(MATTE)) > 0.85:
			return false
		n.position = n.position.lerp(MATTE + Vector3(0, 0.46, 0), minf(1.0, delta * 4.0))
		n.rotation.y = lerp_angle(n.rotation.y, -PI / 2, minf(1.0, delta * 4.0))
		b.k.rotation = Vector3(0, 0, lerpf(b.k.rotation.z, PI, minf(1.0, delta * 4.0)))   # auf dem Rücken
		b.k.position.y = 0.5 + sin(t() * 1.4) * 0.02
		b.schwanz.rotation.x = sin(t() * 1.4) * 0.15
		for j in 4:
			b.beine[j].rotation.x = 0.3 * sin(t() * 1.4 + j)
		return true
	if ph < 10.0 or n.position.distance_to(LEITER) > 0.7 and not b.get("rutscht", false):
		return false
	b["rutscht"] = ph < 14.0
	if not b.rutscht:
		return false
	b.stock.visible = false
	n.rotation.y = lerp_angle(n.rotation.y, PI / 2, minf(1.0, delta * 8.0))
	if ph < 12.0:
		n.position = LEITER.lerp(RUTSCH[0], (ph - 10.0) / 2.0)
		b.k.rotation.x = 0.9
		for j in 4:
			b.beine[j].rotation.x = sin(t() * 11.0 + (PI if j in [1, 2] else 0.0)) * 0.6
		return true
	var w := clampf((ph - 12.0) / 1.5, 0.0, 1.0) * (RUTSCH.size() - 1)
	var i0 := mini(int(w), RUTSCH.size() - 2)
	n.position = (RUTSCH[i0] as Vector3).lerp(RUTSCH[i0 + 1], w - i0)
	b.k.rotation.x = -0.6 if i0 in [1, 2, 3] else 0.0
	if w >= RUTSCH.size() - 1 and float(b.get("nass", 0.0)) < ph - 5.0 or w >= RUTSCH.size() - 1 and float(b.get("nass", 0.0)) > ph:
		b["nass"] = ph
		b.freut = 2.0
		main.chips(n.global_position + Vector3(0, 0.3, 0), Color(0.65, 0.88, 1.0), 18)
		if fk.nah(node, 18.0):
			main.play_sfx("platsch", n.global_position, -6.0, 1.2)
	return true


func helfen(ort: Vector3, sek: float) -> void:
	hilf_ort = ort
	hilf_t = sek


func sprechen(i: int, text: String) -> void:
	redet = i
	rede_t = 14.0
	tiere_[i].blase.text = text


func see_ort(a: float, r: float) -> Vector3:
	return SEE + Vector3(cos(a) * RX * gr * r, 0, sin(a) * RZ * gr * r)


func _nah(delta: float) -> void:
	var u := t()
	var s := stufe()
	var lp: Vector3 = main.local_player.global_position
	fang_t = maxf(0.0, fang_t - delta)
	hilf_t = maxf(0.0, hilf_t - delta)
	var extras: int = fk.seefische.gezeigt if s >= HOLZ.size() else 0
	var arbeit: bool = s < HOLZ.size() and int(stand().h) > 0
	for b in tiere_:
		b.freut = maxf(0.0, float(b.freut) - delta)
		var i: int = b.i
		var schwimmt := s >= 2 and not arbeit and i != 1 or s >= HOLZ.size()
		var z: Vector3
		b.stock.visible = false
		if schwimmt:
			var a: float = u * (0.22 + 0.05 * i) + i * 2.1
			z = see_ort(a, 0.66 if extras < 1 else 0.54)   # der Steg ragt ins Wasser
			if s >= 4 and z.distance_to(SEE + Vector3(1.6, 0, 2.2)) < 1.9:   # um die Burg herum
				z = SEE + Vector3(1.6, 0, 2.2) + (z - SEE - Vector3(1.6, 0, 2.2)).normalized() * 1.9
			z.y = -0.13
		elif arbeit:   # hin und her zwischen Stapel und Damm, mit Stock im Maul
			b.u = fposmod(float(b.u) + delta * 0.055, 1.0)
			var hin: float = b.u * 2.0 if b.u < 0.5 else 2.0 - b.u * 2.0
			z = (STAPEL + Vector3(1.5 + 0.3 * i, 0, 0.2 + 0.3 * i)).lerp(DAMM + Vector3(-1.2 + 1.2 * i, 0, -1.35), clampf(hin * 1.3 - 0.15, 0.0, 1.0))
			b.stock.visible = b.u < 0.5
		else:
			z = STAPEL + Vector3(1.7 + 1.0 * i, 0, 0.7 + 0.35 * (i % 2))
			b.stock.visible = i == 0
		var spielt := ""
		if s >= HOLZ.size():
			if hilf_t > 0.0:
				z = hilf_ort + Vector3(cos(i * 2.1), 0, sin(i * 2.1)) * 1.25
				z.y = 0.0
				b.freut = maxf(b.freut, 0.3) if b.n.position.distance_to(z) < 0.3 else b.freut
			elif i == 1 and extras >= 2 and fmod(u, 70.0) < 40.0:
				spielt = "matte"
			elif i == 2 and extras >= 3 and fmod(u, 34.0) < 15.0:
				spielt = "rutsche"
		if spielt != "" and _spielen(b, spielt, fmod(u, 34.0), delta):
			b.blase.visible = redet == i and rede_t > 9.0 and main.overlay_kind == ""
			continue
		if spielt != "":
			z = MATTE + Vector3(0, 0, 0.75) if spielt == "matte" else Vector3(6.0, 0, 1.1) if fmod(u, 34.0) < 6.0 else LEITER
		b.k.rotation.x = 0.0
		var v: Vector3 = z - b.n.position
		var weg := Vector2(v.x, v.z).length()
		var tempo := minf(weg / maxf(delta, 0.001), 1.6)
		b.n.position += v.normalized() * minf(v.length(), delta * 1.6)
		if s >= HOLZ.size():
			b.n.position.y = _boden(b.n.position)
		if weg > 0.01:
			b.n.rotation.y = lerp_angle(b.n.rotation.y, atan2(-v.x, -v.z), minf(1.0, delta * 5.0))
		elif lp.distance_to(b.n.global_position) < 6.0:
			b.n.rotation.y = lerp_angle(b.n.rotation.y, main._yaw_to(b.n.global_position, lp) - node.global_rotation.y, minf(1.0, delta * 3.0))
		for j in 4:
			b.beine[j].rotation.x = sin(u * 11.0 + (PI if j in [1, 2] else 0.0)) * minf(0.6, tempo * 0.5)
		b.k.position.y = absf(sin(u * 9.0 + i)) * 0.2 if b.freut > 0.0 else 0.0
		b.k.rotation.z = sin(u * 9.0) * 0.05 * minf(1.0, tempo)
		b.kopf.rotation = Vector3(sin(u * 13.0) * 0.07 if b.stock.visible and tempo < 0.1 else 0.0, sin(u * 0.9 + i * 2.0) * 0.3, 0)
		b.schwanz.rotation.x = 0.1 + (absf(sin(u * 8.0)) * 0.7 if b.freut > 0.0 else sin(u * 1.7 + i) * 0.12)
		b.blase.visible = redet == i and rede_t > 9.0 and main.overlay_kind == ""
	for i in fische.size():   # ab und zu springt einer
		var f: Node3D = fische[i]
		if not f.visible:
			continue
		var w := fposmod(u * 0.16 + i * 0.27, 1.0)
		var a := i * 1.7 + floorf(u * 0.16 + i * 0.27) * 2.3
		var q := clampf(w * 7.0, 0.0, 1.0)
		var o := see_ort(a, 0.42)
		f.position = o + Vector3(cos(a) * (q - 0.5), -0.15 + sin(q * PI) * 0.9 if q < 1.0 else -0.3, sin(a) * (q - 0.5))
		f.rotation = Vector3((0.5 - q) * 2.2, atan2(-cos(a), -sin(a)), 0)
		if q > 0.0 and q < 1.0 and float(f.get_meta("q", 1.0)) >= 1.0 or q >= 1.0 and float(f.get_meta("q", 1.0)) < 1.0:
			main.chips(welt(f.position + Vector3(0, 0.1, 0)), Color(0.65, 0.85, 1.0), 7)
			if fk.nah(node, 14.0):
				main.play_sfx("spritz", f.global_position, -14.0, 1.3)
		f.set_meta("q", q)
	rede_t -= delta
	if rede_t < 0.0:
		rede_t = 14.0
		redet = randi() % 3 if fk.nah(node, 11.0) else -1
		if redet >= 0:
			tiere_[redet].blase.text = (SPRUCH_SEE if s >= 3 else SPRUCH).pick_random()


# ---------------------------------------------------------------- Ziel

func am_ufer() -> bool:
	var lp: Vector3 = node.global_transform.affine_inverse() * main.local_player.global_position - SEE
	var r := Vector2(lp.x / (RX * gr), lp.z / (RZ * gr)).length() if gr > 0.01 else 9.0
	return r > (0.75 if stufe() < HOLZ.size() else 0.3) and r < 1.45


func target(_p: Vector3) -> Array:
	if headless or node == null or not fk.nah(node, 12.0):
		return []
	if fk.schaut(welt(TAFEL + Vector3(0, 1.1, 0)), 3.4, 0.9):
		return ["stapel" if stufe() < HOLZ.size() else "biberbrett", 0]
	if stufe() < HOLZ.size() and fk.schaut(welt(STAPEL + Vector3(0, 0.5, 0)), 3.4, 0.8):
		return ["stapel", 0]
	for b in tiere_:
		if fk.schaut(b.n.global_position + Vector3(0, 0.35, 0), 2.8, 0.93):
			return ["biber", b.i]
	if stufe() == 3 and am_ufer():
		var lok: Vector3 = node.global_transform.affine_inverse() * main.local_player.global_position
		if fk.schaut(welt(SEE.lerp(lok, 0.6) * Vector3(1, 0, 1)), 7.0, 0.8):
			return ["see", 0]
	return []


func prompt(z: Array) -> String:
	if z[0] == "biber":
		return "[E] %s den Fisch schenken" % TF_NAME[z[1]] if hat_fisch() else "[E] %s streicheln" % TF_NAME[z[1]]
	if z[0] == "biberbrett":
		return "[E] Lesen, was sich die Biber wünschen"
	if z[0] == "see":
		return "[E] Mit dem Kescher fischen"
	var h: int = HOLZ[stufe()]
	return "Der Stapel ist voll. Morgen seht ihr, was die Biber gebaut haben." if int(stand().h) >= h else "[E] Den Bibern Holz hinlegen (%d von %d)" % [int(stand().h), h]


func hat_fisch() -> bool:
	return fk.seefische.stand().hat.has(fk.ich())


func fuellen() -> void:
	kopf("BIBERSEE", "sf_regen", "Bringt den Bibern ihre Wunsch-Fische. Dann bauen sie weiter.")
	fk.seefische.wuensche()


func use(z: Array) -> void:
	match z[0]:
		"biberbrett":
			auf()
		"biber" when hat_fisch():
			fk.seefische.req_schenken.rpc_id(1, z[1])
		"biber":
			tiere_[z[1]].freut = 2.0
			main.play_sfx("biber", tiere_[z[1]].n.global_position, -4.0, 1.0)
			main.chips(tiere_[z[1]].n.global_position + Vector3(0, 0.7, 0), Color(1, 0.6, 0.7), 8)
		"see":
			if fang_t <= 0.0:
				fang_t = 1.6
				req_fang.rpc_id(1)
		"stapel":
			req_holz.rpc_id(1)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("biber")
	var war := [main.wood_store, main.carry_list.get(1, []).duplicate(), main.prog.get("tag_limit"), main.inv.get(1, {}).duplicate()]
	main.prog.erase("biber")
	main._set_carry_list(1, [])
	main.wood_store = 12
	holz_legen(1)
	_host(0.0)
	if int(stand().h) != 12 or stufe() != 0:
		f.append("biber Stapel %s" % str(stand()))
	main.wood_store = 500
	holz_legen(1)
	_host(0.0)   # heute noch nicht
	if int(stand().h) != HOLZ[0] or stufe() != 0 or main.wood_store != 500 - HOLZ[0] + 12:
		f.append("biber voll %s %d" % [str(stand()), main.wood_store])
	fangen(1)
	for i in HOLZ.size():
		if i == HOLZ.size() - 1:
			main.prog.erase("tag_limit")
			main.inv[1] = {}
			for j in FANG_MAX + 2:
				fang_ms.clear()
				fangen(1)
			if main.inv[1].values().reduce(func(a, b): return a + b, 0) != FANG_MAX:
				f.append("biber Fische %s" % str(main.inv[1]))
		holz_legen(1)
		main.prog.biber.tag = tag() - 1
		_host(0.0)
	if stufe() != HOLZ.size() or int(stand().h) != 0:
		f.append("biber See %s" % str(stand()))
	holz_legen(1)
	main.wood_store = war[0]
	main._set_carry_list(1, war[1])
	main.inv[1] = war[3]
	for x in [["biber", alt], ["tag_limit", war[2]]]:
		if x[1] == null:
			main.prog.erase(x[0])
		else:
			main.prog[x[0]] = x[1]
	return f


func posen() -> void:
	foto("t170_biber_anfang", Vector3(-1.0, 0.0, -9.4), Vector3(-2.2, 0.5, -5.0), func():
		main.prog["biber"] = {"s": 1, "h": 14, "tag": 0}
		gebaut = "", -0.2)
	foto("t170_biber_see", Vector3(-6.6, 0.0, -2.6), Vector3(0.6, 0.3, 2.0), func():
		main.prog["biber"] = {"s": 4, "h": 0, "tag": 0}
		gebaut = "", -0.25)
