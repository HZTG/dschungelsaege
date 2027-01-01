extends "res://zielmodul.gd"
## Update 224 (Ideenwand "Verkaufen mit mehr Wumms"): am Holzhof kauft Hanne dein Holz, an der Sägemühle Otto. Jeder hat eine Kassentruhe.
## Verkaufst du etwas, geht der Deckel auf, die Münzen prasseln hinein, der Münzberg wächst. Bei schönem und prächtigem Holz staunen sie laut.
## Alle sehen dasselbe: der Host meldet jeden Verkauf (guete.verkauft), nur die Sätze würfelt jeder Rechner für sich.

const PERSON := preload("res://person224.gd")
const L := "leben224"
const WEIT := 45.0
const MUENZEN := 34                 # höchstens so viele Münzen auf einmal
const LEUTE := [
	{"ort": "Holzhof", "wer": "Hanne", "steht": Vector3(1.3, 0, 0.9), "kasse": Vector3(0.15, 0, 0.5)},
	{"ort": "muehle", "wer": "Otto", "steht": Vector3(3.6, 0, -6.35), "kasse": Vector3(2.2, 0, -6.7)},
]
## je Güte (rissig, normal, schön, prächtig): das sagt der Händler
const SAETZE := [
	["Hui, das knackt ja schon beim Angucken. Na gut!", "Risse, überall Risse. Zahnstocher gehen auch.", "Das brennt bestimmt prima."],
	["Gutes Holz, gutes Geld!", "Klimper, klimper. Danke dir!", "Passt. Der Nächste bitte!"],
	["Oh, das ist aber schön gewachsen!", "Fein! Riech mal, wie das duftet!", "Da mache ich ein Regal draus. Für mich!"],
	["Heiliger Holzwurm! So ein Prachtstück!", "Ich werd verrückt, die Maserung glänzt ja!", "Das verkaufe ich nie wieder her. Nie!"]]
const VIEL := ["So viel auf einmal? Mein armer Rücken!", "Halt, halt, ich komme mit dem Zählen nicht mit!"]
const VIEL_AB := 12

var stand: Array = []               # je Händler {person, truhe, deckel, berg, auf, voll, regnet: [Münzen], zuletzt}


func bauen() -> void:
	for e in LEUTE:
		stand.append({})


func _eltern(i: int) -> Node3D:
	return main.holzhof.node if LEUTE[i].ort == "Holzhof" else main.station_nodes.get(LEUTE[i].ort)


func _errichten(i: int) -> void:
	var p := _eltern(i)
	if p == null:
		return
	var e: Dictionary = LEUTE[i]
	var per: Node = PERSON.new()
	per.aufstellen(self, e.wer, p, e.steht)
	main.laufregel.dazu(per.w.n, 0.6)
	var tr := Node3D.new()
	tr.name = "Kassentruhe"
	tr.position = e.kasse
	p.add_child(tr)
	fk.teil(tr, L, "Kasse", Vector3.ZERO)
	var berg: MeshInstance3D = fk.teil(tr, L, "KasseBerg", Vector3(0, 0.08, 0))
	var deckel: MeshInstance3D = fk.teil(tr, L, "KasseDeckel", Vector3(0, 0.53, 0.36))
	fk.kollision(tr, [[Vector3(1.15, 0.62, 0.78), Vector3(0, 0.31, 0)]])
	stand[i] = {"person": per, "truhe": tr, "deckel": deckel, "berg": berg, "auf": 0.0, "offen_t": 0.0, "voll": 0.25, "regen": [], "gegruesst": false}


# ---------------------------------------------------------------- Host

## guete.verkauft: so viele Stämme je Güte hat er gerade verkauft
func verkauft(peer: int, je: Array) -> void:
	var p = main._player(peer)
	if p == null:
		return
	for i in LEUTE.size():
		var o := _eltern(i)
		if o and main._flat(p.global_position).distance_to(main._flat(o.global_position)) < 16.0:
			kasse_fx.rpc(i, int(je[0] + je[1] + je[2] + je[3]), beste(je))
			return


## Was fällt dem Händler auf? Das Beste, sobald etwas Besonderes dabei ist, sonst das Meiste
static func beste(je: Array) -> int:
	if int(je[3]) > 0:
		return 3
	if int(je[2]) > 0:
		return 2
	return 0 if int(je[0]) > int(je[1]) else 1


@rpc("authority", "call_local", "unreliable")
func kasse_fx(i: int, n: int, q: int) -> void:
	if headless or i < 0 or i >= stand.size() or stand[i].is_empty() or not fk.nah(stand[i].truhe, WEIT):
		return
	var s: Dictionary = stand[i]
	q = clampi(q, 0, 3)
	s.offen_t = 5.0
	var k := clampi(7 + n * 2 + q * 4, 8, MUENZEN)
	for m in k:
		s.regen.append(0.25 + m * lerpf(0.11, 0.05, float(k) / MUENZEN))
	main.play_sfx("tuer", s.truhe.global_position, -6.0, 1.3)
	var per: Node = s.person
	per.macht("staunt" if q >= 2 else ("brummt" if q == 0 else "wink"), 4.2 if q == 3 else 2.8)
	per.sag(tr((VIEL if n >= VIEL_AB and q < 2 and randf() < 0.6 else SAETZE[q]).pick_random()))
	if q >= 2:
		main.play_sfx("ausruf", per.w.n.global_position, 0.0 if q == 3 else -4.0, 1.25 if i == 0 else 0.85)
	if q == 3:
		main.confetti_at(s.truhe.global_position + Vector3(0, 1.4, 0))


# ---------------------------------------------------------------- Bewegung

func _process(delta: float) -> void:
	if headless or main == null or not main.in_game or main.local_player == null:
		return
	for i in stand.size():
		var s: Dictionary = stand[i]
		if s.is_empty():
			_errichten(i)
			continue
		if not fk.nah(s.truhe, WEIT):
			s.regen.clear()
			continue
		var lp: Vector3 = main.local_player.global_position
		var weit := lp.distance_to(s.person.w.n.global_position)
		s.person.takt(delta, lp + Vector3(0, 1.5, 0) if weit < 8.0 else Vector3.INF)
		if weit < 6.0 and not s.gegruesst:
			s.gegruesst = true
			s.person.macht("wink", 1.8)
		elif weit > 20.0:
			s.gegruesst = false
		s.offen_t = maxf(0.0, s.offen_t - delta)
		s.auf = move_toward(s.auf, 1.0 if s.offen_t > 0.0 else 0.0, delta * 3.5)
		(s.deckel as Node3D).rotation.x = ease(s.auf, 0.6) * 1.95
		if s.offen_t <= 0.0:
			s.voll = move_toward(s.voll, 0.25, delta * 0.02)  # zwischendurch zählt er das Geld weg
		(s.berg as Node3D).scale = Vector3(0.96, 0.25 + s.voll * 1.35, 0.92)
		for m in range(s.regen.size() - 1, -1, -1):
			s.regen[m] -= delta
			if s.regen[m] <= 0.0:
				s.regen.remove_at(m)
				_muenze(s)


## Eine Münze fliegt aus der Hand des Händlers in die Truhe. Manche springt über den Rand
func _muenze(s: Dictionary) -> void:
	var tr_: Node3D = s.truhe
	var von: Vector3 = tr_.global_transform.affine_inverse() * (s.person.w.n.global_transform * Vector3(randf_range(-0.3, 0.3), 1.25, -0.35))
	var vorbei := randf() < 0.16
	var nach := Vector3(randf_range(-0.38, 0.38), 0.18 + s.voll * 0.3, randf_range(-0.2, 0.2))
	var m: MeshInstance3D = fk.teil(tr_, L, "Taler224", von)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var spin := Vector3(randf_range(6, 16), randf_range(-6, 6), randf_range(-5, 5))
	var tw := m.create_tween()
	tw.tween_method(func(t: float):
		m.position = von.lerp(nach, t) + Vector3(0, sin(t * PI) * 0.75, 0)
		m.rotation = spin * t, 0.0, 1.0, 0.42)
	tw.tween_callback(func():
		s.voll = minf(1.0, s.voll + 0.018)
		main.play_sfx("coin", m.global_position, -12.0, randf_range(0.8, 1.5)))
	if vorbei:
		var weg := Vector3(randf_range(-0.9, 0.9), 0.02, randf_range(-1.0, -0.55))
		tw.tween_method(func(t: float):
			m.position = nach.lerp(weg, t) + Vector3(0, sin(t * PI) * 0.55, 0)
			m.rotation = spin * (1.0 - t), 0.0, 1.0, 0.45)
		tw.tween_interval(1.5)
	tw.tween_callback(m.queue_free)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	for e in [[[0, 3, 0, 0], 1], [[4, 1, 0, 0], 0], [[9, 9, 1, 0], 2], [[0, 9, 4, 1], 3]]:
		if beste(e[0]) != e[1]:
			f.append("haendler224 %s: %d" % [e[0], beste(e[0])])
	return f


func posen() -> void:
	for i in LEUTE.size():
		for q in [1, 3]:
			main.shot_posen.append(["haendler_%s_%d" % [LEUTE[i].wer.to_lower(), q], func():
				main.day_time = 0.45
				var o := _eltern(i)
				main._pose(o.global_transform * (LEUTE[i].kasse + Vector3(0.6 if i == 0 else -1.0, 0.1, -4.0)), o.global_transform * (LEUTE[i].kasse + Vector3(0.1, 0.9, 0)), -0.2)
				await main.get_tree().create_timer(1.0).timeout
				kasse_fx(i, 4 + q * 3, q)
				await main.get_tree().create_timer(1.1).timeout])
