extends "res://fernort.gd"
## Runde 216, Zone 17: ein Holzgestell, ein Bauplan und kein einziger Knochen. Die zwölf Knochen stecken in zwölf Zonen neben den Wegen (knochen.gd).
## Hier setzt man sie zusammen: jeder klickt an seinen Platz. Mit dem letzten macht es klack, die Augen leuchten, und Klapperich läuft los.
## Danach läuft er dem Spieler hinterher, der ihn zuletzt gestreichelt hat, so treu wie ein Hund und so leise wie ein Besteckkasten.
## Wo er läuft, rechnet jeder Rechner selbst: immer auf der Spur seines Freundes, also nie durch einen Baum.
## Stand: prog.knochen {z: [Zonen, in denen schon gefunden], n: so viele sind eingebaut, f: Freund, p: wie oft gestreichelt}. Gilt für immer.

const PLATZ := AABB(Vector3(-3.6, 0, -3.0), Vector3(7.4, 4.8, 6.4))
const ZONEN := [3, 5, 6, 8, 9, 10, 12, 13, 14, 16, 17, 18]
const NAMEN := ["der Schädel", "der Unterkiefer", "der Hals", "der Brustkorb", "der Rücken", "das Becken", "das linke Vorderbein", "das rechte Vorderbein", "das linke Hinterbein", "das rechte Hinterbein", "der Schwanz", "die Schwanzspitze"]
## In dieser Reihenfolge baut man: von der Mitte nach außen, der Schädel zum Schluss
const BAUPLAN := [5, 4, 3, 8, 9, 6, 7, 10, 11, 2, 1, 0]
const SAGT := ["Knick. Das ist entweder die Hüfte oder ein sehr alter Stuhl.", "Knick. Der Rücken. Er knackt schon jetzt.", "Klack! Ein Brustkorb. Sehr luftig.", "Knick. Hinten links. Oder vorne rechts. Der Plan ist kein guter Plan.",
	"Klack. Jetzt steht er schon hinten.", "Knick. Kitzelt es? Ach, er hat ja noch keinen Kopf.", "Klack! Vier Beine. Er wackelt vor Vorfreude.", "Knick. Ein Schwanz! Er wedelt. Knochen dürfen das eigentlich nicht.",
	"Klack. Vorsicht, die Spitze ist frech.", "Knick. Der Hals. Er reckt sich schon.", "Klapp, klapp, klapp! Der Kiefer redet auch ohne Kopf.", "KLACK."]
const HUEFTE := Vector3(0, 2.45, 0)
## Knochen -> [Ort im Leib, Größe]
const ORT := [Vector3(0, 1.75, -3.05), Vector3(0, 1.7, -3.3), Vector3(0, 0.25, -1.5), Vector3(0, 0.05, -0.95), Vector3(0, 0.0, 0.55), Vector3(0, 0.0, 2.05), Vector3(-0.75, -0.05, -0.95), Vector3(0.75, -0.05, -0.95),
	Vector3(-0.68, -0.05, 2.1), Vector3(0.68, -0.05, 2.1), Vector3(0, 0.05, 2.45), Vector3(0, -0.15, 4.0)]
const ABSTAND := 6.5
const FREUDE := 6.0
const PFOTE := 1800.0

var am_bau := {}              # {n: Knoten, teile: [..]} das Skelett im Gestell
var er := {}                  # der lebendige Klapperich
var spur: Array = []          # Punkte seines Freundes
var ort_ := Vector3.INF
var blick := 0.0
var schritt := 0.0
var froh := 0.0
var klapp_t := 2.0
var wecken := -1.0
var redet: Label3D
var redet_t := 0.0


func _init() -> void:
	_fern("skelett", 17, 5.6, "Das leere Knochengestell", "Lumi: Da steht ein Gestell mit einem Bauplan. Darauf ist etwas Großes gezeichnet. Mit sehr vielen Zähnen.")


func daten() -> Dictionary:
	return main.prog.get("knochen", {})


func gefunden() -> int:
	return daten().get("z", []).size()


func eingebaut() -> int:
	return clampi(int(daten().get("n", 0)), 0, 12)


func lebt() -> bool:
	return eingebaut() >= 12


# ---------------------------------------------------------------- Modell

func _skelett(eltern: Node3D) -> Dictionary:
	var n := Node3D.new()
	eltern.add_child(n)
	var leib := Node3D.new()
	leib.position = HUEFTE
	n.add_child(leib)
	var t := []
	for i in 12:
		var g := Node3D.new()
		g.position = ORT[i]
		leib.add_child(g)
		var mi := MeshInstance3D.new()
		mi.mesh = MODELLE216.netz("kn_%d" % i)
		mi.material_override = main.zonen.blick_stoff
		mi.visibility_range_end = 90.0
		if i in [1, 2, 4, 5, 10, 11]:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.add_child(mi)
		t.append(g)
	return {"n": n, "leib": leib, "t": t}


func _zeig(s: Dictionary, n: int) -> void:
	for i in 12:
		s.t[BAUPLAN[i]].visible = i < n


## Laufen, Atmen, Wedeln: phase = Schritt, w = Weite, f = Freude 0 bis 1
func _bewegen(s: Dictionary, phase: float, w: float, f: float) -> void:
	var t: Array = s.t
	for i in 4:
		t[6 + i].rotation.x = sin(phase + (0.0 if i in [0, 3] else PI)) * w
	s.leib.position.y = HUEFTE.y + absf(sin(phase)) * 0.16 * w + 0.5 * f * absf(sin(uhr * 7.0)) + 0.02 * sin(uhr * 1.6)
	s.leib.rotation.z = 0.05 * sin(phase) * w
	t[10].rotation.y = (0.22 + 0.6 * f) * sin(uhr * (2.0 + 10.0 * f))
	t[11].rotation.y = 1.4 * t[10].rotation.y
	t[11].position = ORT[10] + Vector3(sin(t[10].rotation.y) * 1.5, -0.2, cos(t[10].rotation.y) * 1.5)
	t[0].rotation = Vector3(0.05 * sin(uhr * 1.3) + 0.06 * sin(phase * 2.0) * w, 0.12 * sin(uhr * 0.8), 0.25 * f * sin(uhr * 5.0))
	t[1].rotation = t[0].rotation + Vector3(-0.12 - (0.35 * absf(sin(uhr * 11.0)) if klapp_t < 0.5 or f > 0.0 else 0.0), 0, 0)


# ---------------------------------------------------------------- Am Gestell

func wartet() -> bool:
	var d: Dictionary = main.prog.get("knochen", {})
	return not d.get("z", []).is_empty() and int(d.get("n", 0)) < ZONEN.size()


func aufbau() -> void:
	bau("kn_13")
	for q in [Vector3(-1.85, 0, -1.6), Vector3(1.85, 0, -1.6), Vector3(-1.85, 0, 1.7), Vector3(1.85, 0, 1.7)]:
		saeule(0.18, 4.4, q)
	saeule(0.65, 1.0, Vector3(2.9, 0, -1.8))
	am_bau = _skelett(drin)
	_zeig(am_bau, 0 if lebt() else eingebaut())
	am_bau.n.position = Vector3(0, 0.1, -0.3)


func bild(_delta: float) -> void:
	am_bau.n.visible = not lebt() or wecken >= 0.0
	if am_bau.n.visible:
		_bewegen(am_bau, 0.0, 0.0, 1.0 if wecken > 1.5 else 0.0)


## Host: ein gefundener Knochen kommt an seinen Platz
func tat(s: int, i: int) -> void:
	var d := daten()
	if i == 1:
		return
	if lebt():
		return
	var n := eingebaut()
	if n >= gefunden():
		main._tell(s, "Hier fehlt noch ein Knochen. %d von 12 habt ihr gefunden. Sie stecken neben den Wegen in der Erde." % gefunden())
		return
	d["n"] = n + 1
	if n + 1 == 12:
		d["f"] = main._pname(s)
	main.prog["knochen"] = d
	stand.rpc(d)
	melde("klick", [n + 1])
	if n + 1 == 12:
		for p in leute(30.0):
			main._give(p.peer_id, "juwel", 1)
		main._send_team(0, "KLACK! Alle zwölf Knochen sitzen. Klapperich lebt! Er läuft jetzt %s hinterher." % main._pname(s))


@rpc("authority", "call_local", "reliable")
func stand(d: Dictionary) -> void:
	main.prog["knochen"] = d


func fx(was: String, d: Array) -> void:
	if was != "klick" or am_bau.is_empty():
		return
	var n := clampi(int(d[0]), 1, 12)
	_zeig(am_bau, n)
	var g: Node3D = am_bau.t[BAUPLAN[n - 1]]
	var ziel: Vector3 = ORT[BAUPLAN[n - 1]]
	g.position = ziel + Vector3(0, 1.6, -1.2)
	var tw := g.create_tween()
	tw.tween_property(g, "position", ziel, 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	spaeter(0.35, func():
		ton("klack", Vector3(0, 2.5, 0), 4.0, 0.7)
		ton("holzblock", Vector3(0, 2.5, 0), 2.0, 1.3)
		main.chips(wo(ziel + HUEFTE), Color(0.95, 0.9, 0.78), 12))
	sagen(SAGT[n - 1], Vector3(0, 5.6, -0.6), 4.0)
	if n == 12:
		wecken = 0.0
		for i in 6:
			spaeter(0.9 + 0.16 * i, func(): ton("knack", Vector3(0, 3, 0), 3.0, 0.7 + 0.12 * i))
		spaeter(2.0, func():
			ton("ei_mond", Vector3(0, 3, 0), 4.0, 0.7)
			sagen("Klapp? Klapp klapp! KLAPPERKLAPP!", Vector3(0, 5.8, -0.6), 3.5)
			main.show_banner("KLAPPERICH LEBT!", "Er wedelt. Er klappert. Er kommt mit. Ihr werdet ihn nicht mehr los.")
			main.play_fanfare()
			main.confetti_at(wo(Vector3(0, 5.0, 0))))
		spaeter(4.6, func():
			wecken = -1.0
			ort_ = wo(Vector3(0, 0, -4.6)))


# ---------------------------------------------------------------- Er läuft hinterher

func _process(delta: float) -> void:
	super(delta)
	if wecken >= 0.0:
		wecken += delta
	if headless or main == null or not main.in_game or main.local_player == null:
		return
	if not lebt() or wecken >= 0.0:
		if not er.is_empty() and not lebt():
			er.n.queue_free()
			er = {}
		return
	_laufen(delta)


func freund() -> Node3D:
	var nm := str(daten().get("f", ""))
	for p in main.players_node.get_children():
		if p.player_name == nm:
			return p
	return null


func _draussen(p: Vector3) -> bool:
	return main.cave_of(p) < 0 and absf(p.x) < 3000.0 and main._dist_c(p) > main.ZR[0] + 3.0 and main._dist_c(p) < main.ZR[main.MAX_ZONE]


func _laufen(delta: float) -> void:
	var p := freund()
	if p == null or not _draussen(p.global_position):   # ins Camp darf er nicht, da graben die Hunde ihn ein
		_weg_er()
		return
	var q: Vector3 = main._flat(p.global_position)
	if spur.is_empty() or q.distance_to(spur[-1]) > 0.8:
		spur.append(q)
		if spur.size() > 60:
			spur.pop_front()
	if ort_ == Vector3.INF or ort_.distance_to(q) > 45.0:
		var her: Vector3 = Vector3(0, 0, 1) if ort_ == Vector3.INF else q.direction_to(ort_)   # nach einem Teleport nicht mitten im Freund
		ort_ = spur[0] if spur.size() > 1 and spur[0].distance_to(q) < 45.0 else main._flat(q + her * ABSTAND)
		spur = [ort_, q]
	var lp: Vector3 = main.local_player.global_position
	if main._flat(lp).distance_to(ort_) > 95.0:   # keiner sieht ihn: nur mitrechnen
		_weg_er(false)
	elif er.is_empty():
		er = _skelett(main)
		er.n.set_meta("darf_rein", true)
		er.n.global_position = ort_
	# auf der Spur entlang, mit Abstand zum Freund
	var alt := ort_
	var weit := ort_.distance_to(q)
	if weit > ABSTAND:
		var v := clampf((weit - ABSTAND) * 2.2, 1.0, 13.0) * delta
		while v > 0.0 and spur.size() > 1:
			var z: Vector3 = spur[0]
			var d := ort_.distance_to(z)
			if d <= v:
				v -= d
				ort_ = z
				spur.pop_front()
			else:
				ort_ = ort_.move_toward(z, v)
				v = 0.0
	froh = maxf(0.0, froh - delta)
	klapp_t -= delta
	if klapp_t < 0.0:
		klapp_t = randf_range(3.5, 7.0)
		if not er.is_empty():
			for i in 3:
				get_tree().create_timer(0.13 * i).timeout.connect(func(): main.play_sfx("holzblock", ort_ + Vector3(0, 3, 0), -4.0, 1.5))
	if er.is_empty():
		return
	var tempo: float = alt.distance_to(ort_) / maxf(delta, 0.001)
	schritt += tempo * delta * 1.7
	var ri := ort_ - alt if tempo > 0.4 else q - ort_
	if ri.length() > 0.01:
		blick = lerp_angle(blick, atan2(-ri.x, -ri.z), minf(1.0, delta * 5.0))
	er.n.global_position = ort_
	er.n.rotation.y = blick
	_bewegen(er, schritt, clampf(tempo * 0.12, 0.0, 0.55), clampf(froh, 0.0, 1.0))
	if redet and redet_t > 0.0:
		redet_t -= delta
		redet.visible = redet_t > 0.0


func _weg_er(auch_ort := true) -> void:
	if not er.is_empty():
		er.n.queue_free()
		er = {}
		redet = null
	if auch_ort:
		ort_ = Vector3.INF
		spur = []


# ---------------------------------------------------------------- Streicheln

const GERN := ["Klapp!", "Klapperdiklapp!", "Knack! Ups. Der war locker.", "Klapp klapp? Klapp!", "Rrrrassel!"]

@rpc("any_peer", "call_local", "reliable")
func req_streicheln() -> void:
	var s: int = main._sender()
	var p = main._player(s)
	var fr := freund()
	if not multiplayer.is_server() or p == null or not lebt() or not _draussen(p.global_position):
		return
	if fr and main._flat(p.global_position).distance_to(main._flat(fr.global_position)) > 60.0:
		return
	if Time.get_ticks_msec() - int(ms.get(s, -9999)) < 1500:
		return
	ms[s] = Time.get_ticks_msec()
	var d := daten()
	d["f"] = main._pname(s)
	d["p"] = int(d.get("p", 0)) + 1
	main.prog["knochen"] = d
	stand.rpc(d)
	froh_fx.rpc(int(d.p))
	if fk.heute_frei(s, "klapperich", 1):
		fk.heute_plus(s, "klapperich")
		main._give(s, "harz", 2)
		main._tell(s, "Klapperich hat etwas ausgegraben und legt es dir vor die Füße. +2 Harz")


@rpc("authority", "call_local", "reliable")
func froh_fx(n: int) -> void:
	froh = 3.0
	if headless or er.is_empty():
		return
	main.play_sfx("herz", ort_ + Vector3(0, 2, 0), 0.0)
	for i in 5:
		get_tree().create_timer(0.1 * i).timeout.connect(func(): main.play_sfx("holzblock", ort_ + Vector3(0, 3, 0), 0.0, 1.2 + 0.15 * i))
	if redet == null or not is_instance_valid(redet):
		redet = fk.blase(er.n, 5.4)
	redet.text = GERN[n % GERN.size()]
	redet.visible = true
	redet_t = 2.4


func target(p: Vector3) -> Array:
	if not er.is_empty() and main._flat(p).distance_to(ort_) < 5.5 and fk.schaut(ort_ + Vector3(0, 2.2, 0), 5.5, 0.86):
		return ["klapperich", 1]
	if drin and not lebt() and main._flat(p).distance_to(node.position) < 6.5 and fk.schaut(wo(Vector3(0, 2.0, 0)), 6.0, 0.75):
		return ["skelett", 0]
	return []


func prompt(t: Array) -> String:
	if t[0] == "klapperich":
		return "[E] Klapperich streicheln" if str(daten().get("f", "")) == fk.ich() else "[E] Klapperich streicheln (dann läuft er dir nach)"
	return tr("[E] Einen Knochen einbauen (%d von 12)") % eingebaut() if gefunden() > eingebaut() else tr("[E] Den Bauplan ansehen (%d von 12 Knochen gefunden)") % gefunden()


func use(t: Array) -> void:
	if t[0] == "klapperich":
		req_streicheln.rpc_id(1)
	else:
		will(0)


func probe() -> Array:
	var f := []
	var hatte = main.prog.get("knochen")
	main.prog["knochen"] = {"z": [3]}
	tat(1, 0)
	tat(1, 0)
	if eingebaut() != 1:
		f.append("skelett: baut ohne Knochen, %d" % eingebaut())
	main.prog["knochen"] = {"z": ZONEN.duplicate(), "n": 1}
	for i in 12:
		tat(1, 0)
	if not lebt() or str(daten().get("f", "")) != main._pname(1):
		f.append("skelett: lebt nicht %s" % daten())
	req_streicheln()
	if int(daten().get("p", 0)) != 1:
		f.append("skelett: Streicheln zählt nicht")
	var alle := BAUPLAN.duplicate()
	alle.sort()
	if alle != range(12) or ZONEN.size() != 12 or SAGT.size() != 12:
		f.append("skelett: Reihe falsch")
	wecken = -1.0
	_weg_er()
	main.prog.erase("knochen")
	if hatte != null:
		main.prog["knochen"] = hatte
	return f


func bilder() -> Array:
	return [["skelett_bau", Vector3(3.4, 0, -8.0), Vector3(0, 1.8, 0), 0.45, func():
			main.prog["knochen"] = {"z": ZONEN.duplicate(), "n": 8}
			_zeig(am_bau, 8), 0.12],
		["skelett_lebt", Vector3(4.6, 0, -9.0), Vector3(0, 1.8, -2), 0.45, func():
			main.prog["knochen"] = {"z": ZONEN.duplicate(), "n": 12, "f": fk.ich()}
			ort_ = wo(Vector3(0, 0, -2.0))
			spur = [ort_, main._flat(main.local_player.global_position)]
			await get_tree().create_timer(1.2).timeout, 0.1]]
