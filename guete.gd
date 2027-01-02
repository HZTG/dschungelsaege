extends Node
## Update 121 Holz-Qualität (C-Liste): jeder gefällte Stamm ist rissig, normal, schön oder prächtig.
## Was zählt: Werkzeug-Schärfe (frisch geschärft + Upgrade "Scharfe Schneide"), Schläge im Takt (PERFEKT) am Baum,
## Baumalter (große/alte Bäume, Bäume aus dem eigenen Forst). Man sieht es am Stamm (Maserung, Farbe, Glanz:
## shaders/stamm.gdshader "guete"), auf dem Rücken und im Rucksack-Blick ([Tab]).
## Der Preis steckt im Wert des Stamms (MULT), läuft also über jeden Verkaufsweg (holzhof.ankunft x sell_mult).
## Daten (nur Host): treffer {baum: [schläge, perfekt]}, drop_q {drop_id: q}. Clients: carry_q {peer: PackedByteArray}.

var main: Node
var headless := DisplayServer.get_name() == "headless"
const NAME := ["rissig", "normal", "schön", "prächtig"]
const TITEL := ["Rissig", "Normal", "Schön", "Prächtig"]
const MULT := [0.8, 1.0, 1.4, 2.0]
const FARBE := [Color(0.6, 0.58, 0.55), Color(0.85, 0.75, 0.6), Color(0.55, 0.9, 0.45), Color(1.0, 0.82, 0.3)]
const TEXT := ["Risse in der Rinde, grau und trocken.", "Ganz normales Holz.", "Warme Farbe, feine Maserung.", "Goldene Maserung, glänzt in der Sonne."]
const HOLZPUNKTE := [1, 1, 2, 3]  # fürs eigene Haus (haus.gd)

var treffer := {}
var drop_q := {}
var carry_q := {}
var _mats := {}


## Host: ein Schlag an einem Baum (Schlüssel "t12", "f3" ...)
func schlag(key: String, perfekt: bool) -> void:
	var t: Array = treffer.get(key, [0, 0])
	treffer[key] = [int(t[0]) + 1, int(t[1]) + (1 if perfekt else 0)]
	if treffer.size() > 400:  # angehauene, nie gefällte Bäume
		treffer.erase(treffer.keys()[0])


## Host: wie gut wird das Holz? alter 0..1 (alter/großer Baum = mehr). Ohne Zufall (z) für den Selbsttest.
func punkte(peer: int, key: String, alter: float) -> float:
	var s := 0.25 + 0.6 * clampf(alter, 0.0, 1.0)
	if main._srv_buff(peer, "scharf"):
		s += 0.25
	s += minf(0.25, 0.05 * main.u("schaerfe"))
	var t: Array = treffer.get(key, [0, 0])
	if int(t[0]) > 0:
		s += 0.5 * float(t[1]) / float(t[0])
	return s


static func stufe(s: float) -> int:
	return 0 if s < 0.1 else (1 if s < 0.55 else (2 if s < 0.95 else 3))


## Host: Güte für n Stämme eines gefällten Baums, räumt den Takt-Zähler auf und zeigt die beste Güte
func wuerfe(peer: int, key: String, alter: float, n: int, wo: Vector3) -> Array:
	var s := punkte(peer, key, alter)
	treffer.erase(key)
	var out := []
	var best := 0
	for i in n:
		var q := stufe(s + randf_range(-0.25, 0.25))
		out.append(q)
		best = maxi(best, q)
	if n > 0 and best != 1:
		guete_fx.rpc(wo, best if best >= 2 else 0)
	return out


@rpc("authority", "call_local", "unreliable")
func guete_fx(wo: Vector3, q: int) -> void:
	if headless or main.local_player == null or main.local_player.global_position.distance_to(wo) > 30.0:
		return
	main.float_text(wo + Vector3(0, 1.2, 0), ["Rissiges Holz!", "Normales Holz!", "Schönes Holz!", "Prächtiges Holz!"][q], FARBE[q], 60 if q < 3 else 74)
	if q == 3:
		main.chips(wo, Color(1.0, 0.85, 0.35), 14)
		main.play_sfx("funkeln", wo, -6.0, 1.1)


## Material für einen Stamm aus Zone z mit Güte q (normal = das alte Zonen-Material)
func mat(z: int, q: int) -> Material:
	var base: Material = main.log_mat_z(z)
	if q == 1 or not (base is ShaderMaterial):
		return base
	var k := "%d_%d" % [z, q]
	if not _mats.has(k):
		var m: ShaderMaterial = base.duplicate()
		m.set_shader_parameter("guete", q)
		_mats[k] = m
	return _mats[k]


func q_von(peer: int, i: int) -> int:
	var qs: PackedByteArray = carry_q.get(peer, PackedByteArray())
	return int(qs[i]) if i < qs.size() else 1


@rpc("authority", "call_local", "reliable")
func set_carry_q(peer: int, qs: PackedByteArray) -> void:
	carry_q[peer] = qs


## Host: Güte der Stämme auf dem Rücken an alle (aus main._set_carry_list)
func carry_neu(peer: int, lst: Array) -> void:
	var qs := PackedByteArray()
	for l in lst:
		qs.append(int(l[2]) if (l as Array).size() > 2 else 1)
	if str(qs) != str(carry_q.get(peer, PackedByteArray())):
		set_carry_q.rpc(peer, qs)


## Host: beim Verkauf aus dem Rucksack. Ein Satz zur Güte, wenn gutes Holz dabei war.
func verkauft(peer: int, lst: Array) -> void:
	var je := [0, 0, 0, 0]
	for l in lst:
		je[clampi(int(l[2]) if (l as Array).size() > 2 else 1, 0, 3)] += 1
	main.funktionen.haendler224.verkauft(peer, je)  # Update 224: Münzen in die Truhe, der Händler staunt
	if je[2] + je[3] > 0:
		main._tell(peer, "Holzqualität: %d prächtig (x2), %d schön (x1,4), %d normal, %d rissig." % [je[3], je[2], je[1], je[0]])


## Für den Rucksack-Blick: wie viele Stämme welcher Güte trage ich?
func zaehlen(peer: int) -> Array:
	var je := [0, 0, 0, 0]
	var n: int = main.carry.get(peer, 0)
	for i in n:
		je[clampi(q_von(peer, i), 0, 3)] += 1
	return je


func selbsttest() -> Array:
	var f := []
	treffer.clear()
	var p0 := punkte(1, "t1", 0.0)
	for i in 4:
		schlag("t1", true)
	var p1 := punkte(1, "t1", 1.0)
	if absf(p1 - p0 - 1.1) > 0.01 or stufe(p0) != 1 or stufe(p1) != 3 or stufe(0.0) != 0 or stufe(0.7) != 2:
		f.append("guete punkte %.2f %.2f" % [p0, p1])
	var q := wuerfe(1, "t1", 1.0, 5, Vector3.ZERO)
	if q.size() != 5 or treffer.has("t1") or q.min() < 2:
		f.append("guete wuerfe %s" % str(q))
	var lst := [[1, 10.0, 3], [1, 10.0], [2, 5.0, 0]]
	carry_neu(1, lst)
	if q_von(1, 0) != 3 or q_von(1, 1) != 1 or q_von(1, 2) != 0 or q_von(1, 9) != 1:
		f.append("guete carry %s" % str(carry_q.get(1)))
	carry_neu(1, [])
	if not headless and mat(3, 3) == mat(3, 1):
		f.append("guete mat")
	return f
