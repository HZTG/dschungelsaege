extends "res://spaet_ding.gd"
## Runde 204, Zone 24: Hampelmann Hannes, elf Meter hoch, hängt an einem Gestell. An jedem der vier bunten Seile hängt ein Arm oder ein Bein
## (rot und blau die Arme, gelb und grün die Beine). Auf der Tafel daneben macht der kleine Hannes eine Haltung vor. Wer sie zusammen
## nachmacht, bekommt die nächste, nach vier Haltungen tanzt er und lüftet die Mütze. Ein Arm bleibt eine Weile oben, deshalb geht es auch
## allein. Der Host zählt, was oben ist, das Schauspiel läuft auf allen Rechnern gleich.

const G204 := "res://models/spaet204.glb"
const HUEFTE := Vector3(0, 6.4, -0.45)
const GELENK := [Vector3(-1.6, 2.95, -0.1), Vector3(1.6, 2.95, -0.1), Vector3(-0.62, 0, 0.12), Vector3(0.62, 0, 0.12)]
const NAMEN := ["HannesArmL", "HannesArmR", "HannesBeinL", "HannesBeinR"]
const HOCH := [-2.35, 2.35, -1.2, 1.2]   # so weit gehen sie um die Achse nach vorn
const SEILE := [["ZugRot", -3.6], ["ZugBlau", 3.6], ["ZugGelb", -1.2], ["ZugGruen", 1.2]]
const SEIL_Y := 14.5
const SEIL_Z := -4.1
const TAFEL := Vector3(7.4, 0, -1.4)
const HALT := 6500                       # so lange (ms) bleibt etwas oben
const POSEN := [1, 2, 9, 6, 3, 12, 5, 10, 7, 11, 13, 14]   # Bit i = Teil i ist oben. Die ersten sind leicht
const JE := 4
const TANZ := 15.0
const SCHLAG := 0.46

var oben := [0, 0, 0, 0]                 # bis wann (ms, eigene Uhr)
var stufe := 0                           # so viele Haltungen sind geschafft
var pose := 1                            # diese will er sehen
var t := -1.0                            # Tanz
var belohnt := false
var letzte := []                         # Host: Haltungen der letzten Runde
var zug_ms := {}
var zieht := [0.0, 0.0, 0.0, 0.0]
var ruck := [0.0, 0.0, 0.0, 0.0]         # Geschwindigkeit: die Teile federn nach
var lage := [0.0, 0.0, 0.0, 0.0]
var schlag := -1
var halt := false                        # nur für Bilder
var puppe: Node3D
var hut: Node3D
var glieder: Array = []
var klein: Array = []
var seile: Array = []
var kleiner: Node3D


func _ding(mesh: String, pos := Vector3.ZERO, ry := 0.0, eltern: Node3D = null) -> MeshInstance3D:
	return teil_aus(G204, mesh, pos, ry, eltern)


func _hampel(eltern: Node3D) -> Array:
	_ding("HannesRumpf", Vector3.ZERO, 0.0, eltern).visibility_range_end = 420.0
	var a := []
	for i in 4:
		a.append(_ding(NAMEN[i], GELENK[i], 0.0, eltern))
		a[-1].visibility_range_end = 420.0
	return a


func bauen() -> void:
	_ding("HannesGestell").visibility_range_end = 420.0
	puppe = Node3D.new()
	puppe.position = HUEFTE
	node.add_child(puppe)
	glieder = _hampel(puppe)
	hut = _ding("HannesHut", Vector3(0, 6.15, 0), 0.0, puppe)
	_ding("HannesTafel", TAFEL)
	kleiner = Node3D.new()
	kleiner.position = TAFEL + Vector3(0, 1.72, -0.2)
	kleiner.scale = Vector3.ONE * 0.155
	node.add_child(kleiner)
	klein = _hampel(kleiner)
	_ding("HannesHut", Vector3(0, 6.15, 0), 0.0, kleiner)
	seile = []
	for s in SEILE:
		seile.append(_ding(s[0], Vector3(s[1], SEIL_Y, SEIL_Z)))
	for s in [-1.0, 1.0]:
		rohr(0.75, 15.0, Vector3(s * 5.6, 0, 1.2))
	kiste(Vector3(2.7, 3.6, 0.5), TAFEL + Vector3(0, 1.8, 0.05))
	licht(Vector3(0, 12.0, -5.5), Color(1.0, 0.86, 0.6), 13.0, 2.4)
	licht(TAFEL + Vector3(-0.6, 3.6, -2.0), Color(1.0, 0.86, 0.6), 5.0, 1.6)
	_stellen()


func _maske(ms: int) -> int:
	var m := 0
	for i in 4:
		if ms < oben[i]:
			m |= 1 << i
	return m


## Die nächste Haltung: erst leichte, dann schwerere, nie zweimal dieselbe hintereinander
static func naechste(st: int, war: Array, wurf: int) -> int:
	var von := st * 3
	var l: Array = POSEN.slice(von, von + 3).filter(func(p): return not p in war)
	return l[wurf % l.size()] if not l.is_empty() else POSEN[von]


func _stellen() -> void:
	for i in 4:
		glieder[i].rotation.z = HOCH[i] * lage[i]
		klein[i].rotation.z = HOCH[i] * (1.0 if pose >> i & 1 else 0.06) * (1.0 if t < 0.0 else 0.0)
		seile[i].position.y = SEIL_Y - 0.55 * zieht[i]
	var tanz := smoothstep(0.0, 1.0, t) * (1.0 - smoothstep(TANZ - 1.5, TANZ, t)) if t >= 0.0 else 0.0
	puppe.position.y = HUEFTE.y + 0.28 * tanz * absf(sin(t / SCHLAG * PI))
	puppe.rotation.z = 0.03 * sin(uhr * 1.1) + 0.05 * tanz * sin(t / SCHLAG * PI * 0.5)
	var lueften := smoothstep(6.4, 7.0, t) * (1.0 - smoothstep(8.4, 9.0, t)) if t >= 0.0 else 0.0
	hut.position = Vector3(0, 6.15 + 1.1 * lueften, 0)
	hut.rotation.z = 0.35 * lueften


func lauf(delta: float) -> void:
	if halt:
		return
	if t < 0.0 and multiplayer.is_server():
		_host_pruefen(Time.get_ticks_msec())   # fällt ein falscher Arm von selbst herunter, kann die Haltung dadurch erst stimmen
	if t >= 0.0:
		t += delta
		if t > 6.5 and not belohnt:
			belohnt = true
			if multiplayer.is_server():
				for p in main.players_node.get_children():
					if bei(p.peer_id, mitte(), 14.0) and not sp.lohn(p.peer_id, z, 8.0, "kristall", 1, 1, "Hannes zieht die Mütze vor dir."):
						main._tell(p.peer_id, "Hannes zieht die Mütze. Eine Belohnung gibt es nach der Nacht im Camp wieder.")
		if t > TANZ:
			t = -1.0
			stufe = 0
			oben = [0, 0, 0, 0]
			if multiplayer.is_server():
				sp.fx.rpc(z, "pose", [0, naechste(0, letzte, randi())])
				letzte = []


## Nur die Pose zählt: es muss genau das oben sein, was die Tafel zeigt
func _host_pruefen(ms: int) -> void:
	if t >= 0.0 or _maske(ms) != pose:
		return
	letzte.append(pose)
	if stufe + 1 >= JE:
		sp.fx.rpc(z, "tanz", [])
	else:
		sp.fx.rpc(z, "pose", [stufe + 1, naechste(stufe + 1, letzte, randi())])


func bitte(p: int, was: String, i: int) -> void:
	if was != "zug" or t >= 0.0 or i < 0 or i > 3 or not bei(p, welt(Vector3(SEILE[i][1], 1.6, SEIL_Z)), 4.5) or Time.get_ticks_msec() < int(zug_ms.get(p, 0)):
		return
	zug_ms[p] = Time.get_ticks_msec() + 250
	sp.fx.rpc(z, "zug", [i, not (_maske(Time.get_ticks_msec()) >> i & 1)])
	_host_pruefen(Time.get_ticks_msec())


func fx(was: String, d: Array) -> void:
	match was:
		"zug":  # noch einmal ziehen lässt ihn wieder fallen
			var i := int(d[0])
			oben[i] = Time.get_ticks_msec() + HALT if d[1] else 0
			zieht[i] = 1.0
			ton("kette", welt(Vector3(SEILE[i][1], 2.0, SEIL_Z)), 2.0, 1.1 + 0.12 * i)
			ton("klopf", welt(HUEFTE + GELENK[i]), 4.0, 0.7)
		"pose":
			if int(d[0]) > 0:
				ton("perfekt", mitte(), 2.0, 0.9 + 0.12 * int(d[0]))
				if node:
					main.confetti_at(welt(HUEFTE + Vector3(0, 5.0, -1.2)))
			stufe = int(d[0])
			pose = int(d[1])
			oben = [0, 0, 0, 0]
		"tanz":
			t = 0.0
			schlag = -1
			belohnt = false
			stufe = JE
			ton("fanfare", mitte(), 4.0)
			if not headless and main.local_player and main.local_player.global_position.distance_to(mitte()) < 40.0:
				main.notify_local("Alle vier Haltungen geschafft! Hannes tanzt.")


func nah(delta: float) -> void:
	var ms := Time.get_ticks_msec()
	var s := int(t / SCHLAG) if t >= 0.0 else -1
	for i in 4:
		zieht[i] = move_toward(zieht[i], 0.0, delta * 2.5)
		var soll := 1.0 if ms < oben[i] else 0.0
		if t >= 0.0:  # Arme und Beine im Wechsel, zwischendurch alles auf einmal
			soll = 0.0 if t > TANZ - 1.2 else (float(s % 2) if s / 8 % 2 == 1 else float((s + i + (1 if i > 1 else 0)) % 2))
		if halt:
			soll = 1.0 if pose >> i & 1 else 0.0
			lage[i] = soll
		ruck[i] = (ruck[i] + (soll - lage[i]) * 90.0 * delta) * exp(-7.0 * delta)
		lage[i] = clampf(lage[i] + ruck[i] * delta, -0.15, 1.12)
	_stellen()
	if s != schlag and s >= 0:
		schlag = s
		ton("holzblock" if s % 2 else "conga", mitte(), 2.0, 1.0)
		if s % 2 == 0 and t < TANZ - 1.5:
			main.funktionen.campmusik.klinge(0, main.funktionen.campmusik.NOTEN[[0, 2, 4, 5, 4, 2, 7, 4][s / 2 % 8]], mitte() + Vector3(0, 6, 0), 2.0, 420)
		if s % 6 == 0:
			main.confetti_at(welt(Vector3(randf_range(-3, 3), 13.0, -1.5)))


func stand() -> Array:
	var ms := Time.get_ticks_msec()
	return [stufe, pose, t, oben.map(func(b): return maxi(0, b - ms))]


func setze(d: Array) -> void:
	stufe = int(d[0])
	pose = int(d[1])
	if absf(t - float(d[2])) > 0.6:
		t = float(d[2])
		belohnt = true
	var ms := Time.get_ticks_msec()
	oben = d[3].map(func(r): return ms + int(r) if int(r) > 0 else 0)


func _punkt(i: int) -> Vector3:
	return welt(Vector3(SEILE[i][1], 1.75, SEIL_Z))


func target() -> Array:
	if t >= 0.0:
		return []
	for i in 4:
		if schaut(_punkt(i), 3.0, 0.86):
			return ["zug", i]
	return []


func prompt(a: Array) -> String:
	var i := int(a[1])
	return ["[E] Roten Arm ziehen", "[E] Blauen Arm ziehen", "[E] Gelbes Bein ziehen", "[E] Grünes Bein ziehen"][i] if Time.get_ticks_msec() >= oben[i] else "[E] Seil loslassen"


func use(a: Array) -> void:
	sp.req.rpc_id(1, z, "zug", int(a[1]))


func selbsttest() -> Array:
	var f := []
	bitte(1, "zug", 0)
	if oben[0] > 0:
		f.append("hannes zieht von weit weg")
	for st in JE:
		for w in 3:
			if not naechste(st, [], w) in POSEN or naechste(st, [POSEN[st * 3]], w) == POSEN[st * 3]:
				f.append("hannes Haltung %d %d" % [st, w])
	t = -1.0
	letzte = []
	fx("pose", [0, 1])
	fx("zug", [3, true])
	fx("zug", [0, true])
	lauf(0.01)
	var zu_frueh := stufe
	oben[3] = 0                  # das falsche Bein fällt von selbst herunter: jetzt stimmt es
	lauf(0.01)
	if zu_frueh != 0 or stufe != 1:
		f.append("hannes übersieht die richtige Haltung (%d, %d)" % [zu_frueh, stufe])
	letzte = []
	fx("pose", [0, 1])
	for runde in JE:
		var ms := Time.get_ticks_msec()
		var falsch := 3 if pose != 8 else 0
		fx("zug", [falsch, true])
		if pose != 1 << falsch and _maske(ms) != pose:
			_host_pruefen(ms)
			if stufe != runde or t >= 0.0:
				f.append("hannes zählt die falsche Haltung")
		oben = [0, 0, 0, 0]
		for i in 4:
			if pose >> i & 1:
				fx("zug", [i, true])
		_host_pruefen(ms)
	if t < 0.0 or stufe != JE:
		f.append("hannes tanzt nicht nach vier Haltungen (%d)" % stufe)
	belohnt = true
	for i in 170:
		lauf(0.1)
		if node:
			nah(0.1)
	if t >= 0.0 or stufe != 0:
		f.append("hannes Tanz endet nicht")
	return f


func bilder() -> Array:
	var so := func(p: int, s := -1.0):
		halt = true
		pose = p
		t = s
	return [
		["", 0.42, P(-10, 17.5, 1.0), Vector3(1.2, 7.2, 0), 0.34, so.bind(9)],
		["_seile", 0.42, P(12, 9.5, 1.0), Vector3(2.2, 3.2, 0), 0.25, so.bind(6)],
		["_n", 0.0, P(-24, 16.5, 1.0), Vector3(1.0, 7.2, 0), 0.34, so.bind(3, 7.6)],
	]
