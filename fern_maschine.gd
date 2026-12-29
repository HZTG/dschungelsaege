extends "res://fernort.gd"
## Runde 215, Zone 8: Vier Affen bauen eine Maschine. Eine riesige, laute Maschine, die eine einzige Banane schält.
## Erst hämmern alle mit (drei Bauteile), dann wird sie angeworfen: Wo die Lampe blinkt, muss schnell jemand drücken. Am Ende kommt etwas heraus. Meistens eine Banane.
## Jeden Camp-Tag haben die Affen wieder etwas abgeschraubt. Der Host zählt. Stand: prog.fern.maschine {d: Tag, b: Hammerschläge, l: Läufe}

const PLATZ := AABB(Vector3(-3.6, 0, -3.4), Vector3(7.2, 3.4, 6.0))
const SCHLAEGE := 6           # je Bauteil
const TEILE := 3
const DRUCK := 8              # so viele Treffer braucht ein Lauf
const ORTE := [Vector3(-1.45, 0.3, -1.25), Vector3(-0.5, 0.3, -1.25), Vector3(0.5, 0.3, -1.25), Vector3(1.45, 0.3, -1.25)]
const NAMEN := ["Am Trichter rütteln", "Den roten Hebel ziehen", "Am großen Rad drehen", "Auf die Rutsche klopfen"]
const AFFEN := [["Ingenieur Bolzen", "Hut_saeger"], ["Doktor Mutter", "Hut_koehler"], ["Schraubinchen", "Hut_pflanzer"], ["Praktikant Nagel", ""]]
const BAU := ["Fester! Das hält noch! Es soll aber NICHT halten!", "Links ist das andere Rechts!", "Wo ist der Plan? Du SITZT auf dem Plan!", "Eine Schraube ist übrig. Eine ist immer übrig."]
const LOS := "Alle Mann an die Hebel! Achtet auf die Lampe!"
const GUT := ["Jawoll!", "Mehr Dampf!", "Sie schnurrt!", "Weiter! Weiter!"]
const DANEBEN := ["Pffff! Zu spät!", "Au! Sie hat gehustet!", "Nicht der! Der andere!"]
const RAUS := [["Eine Banane. Geschält. In nur vier Minuten!", "MaBanane"], ["Nur die Schale? Wo ist die BANANE?", "MaSchale"], ["Eine Banane! Mit Schale. Fast richtig.", "MaBanane"], ["Sie hat die Banane selbst gegessen. Wir sind so stolz auf sie!", "MaSchale"]]

var teile: Array = []
var rad: Node3D
var kessel: Node3D
var lampen: Array = []
var hebel: Array = []
var affen: Array = []
var gruss := false
var an := false
var pep := 0                  # Treffer in diesem Lauf
var lampe := -1
var lampe_bis := 0.0
var zug := [0.0, 0.0, 0.0, 0.0]
var takt := 0.0               # Host


func _init() -> void:
	glb = "res://models/tiere215.glb"
	_fern("maschine", 8, 5.4, "Die Bananen-Schäl-Maschine", "Lumi: Es hämmert, es zischt, und jemand ruft: Das ist kein Schraubenzieher, das ist ein Löffel! Schau mal nach.")


func tag() -> int:
	return int(main.draussen.klima.tage()) + 1


func schlaege() -> int:
	return x("b") if x("d") == tag() else (SCHLAEGE * (TEILE - 1) if x("l") > 0 else 0)


func fertig() -> bool:
	return schlaege() >= SCHLAEGE * TEILE


func aufbau() -> void:
	fern("MaBoden")
	kessel = fern("MaKessel")
	var r := fern("MaTeile")
	rad = fern("MaRad", Vector3(0.62, 2.05, -0.86))
	teile = [kessel, r, rad]
	for i in 4:
		var h := gelenk(ORTE[i] + Vector3(0, 0, 0.45))
		fern("MaHebel", Vector3.ZERO, h)
		hebel.append(h)
		var l := fern("MaLampe", ORTE[i] + Vector3(0.24, 0, 0.45))
		lampen.append(l)
	affen = []
	for i in 4:
		var f: Dictionary = FIG.bauen(main, drin, "affe", [Vector3(-2.9, 0, -0.6), Vector3(-1.0, 0.3, 0.55), Vector3(2.9, 0, 0.2), Vector3(0.9, 0.3, 0.5)][i], [-1.2, 0.0, 1.4, 0.3][i], 0, AFFEN[i][1])
		f.n.set_meta("darf_rein", true)
		affen.append(f)
	fk.kollision(drin, [[Vector3(4.2, 0.3, 1.9), Vector3(0, 0.15, 0)], [Vector3(3.4, 2.0, 0.9), Vector3(0, 1.2, 0.15)]])
	an = false
	lampe = -1
	_stand()


func _stand() -> void:
	var n := schlaege() / SCHLAEGE
	for i in teile.size():
		teile[i].visible = n > i
	for i in 4:
		hebel[i].visible = fertig()
		lampen[i].visible = fertig()


# ---------------------------------------------------------------- Host

func host(delta: float) -> void:
	if not an:
		return
	takt -= delta
	if takt > 0.0:
		return
	if lampe >= 0:   # niemand hat gedrückt
		pep = maxi(0, pep - 1)
		melde("daneben", [randi() % DANEBEN.size(), pep])
	if leute(9.0).is_empty():
		melde("aus", [])
		return
	var neu := (maxi(lampe, 0) + 1 + randi() % 3) % 4
	takt = maxf(1.7, 3.2 - 0.15 * pep)
	melde("lampe", [neu, takt, pep])


func tat(_s: int, i: int) -> void:
	if x("d") != tag():
		var b := schlaege()
		merke("d", tag())
		merke("b", b)
	if i == 10 and not fertig():
		merke("b", x("b") + 1)
		melde("hammer", [x("b"), randi() % BAU.size()])
	elif i == 11 and fertig() and not an:
		pep = 0
		takt = 2.4
		melde("los", [])
	elif an and i >= 0 and i < 4:
		if i != lampe:
			melde("daneben", [randi() % DANEBEN.size(), pep])
			return
		pep += 1
		takt = 0.35
		melde("gut", [i, randi() % GUT.size(), pep])
		if pep >= DRUCK:
			merke("l", x("l") + 1)
			melde("raus", [x("l") % RAUS.size()])
			lohn(leute(9.0), "banane", 4, "Die Affen teilen ihre Bananen mit dir. Die ungeschälten.")
			if x("l") == 1:
				main._send_team(0, "Die Bananen-Schäl-Maschine läuft! Sie ist so groß wie eine Hütte und schafft eine Banane.")


func fx(was: String, d: Array) -> void:
	match was:
		"hammer":
			var k := int(d[0])
			ton("hammer", Vector3(0, 1, 0), 0.0, 1.0 + 0.04 * (k % SCHLAEGE))
			main.chips(wo(Vector3(randf_range(-1.2, 1.2), 1.2, -0.6)), Color(0.75, 0.6, 0.4), 10)
			for f in affen:
				pop(f.k, 0.12)
			if k % SCHLAEGE == 0:
				_stand()
				var t: Node3D = teile[clampi(k / SCHLAEGE - 1, 0, 2)]
				pop(t, 0.35)
				ton("fanfare" if k >= SCHLAEGE * TEILE else "perfekt", Vector3.ZERO, -4.0)
				sagen("Fertig! Werft sie an!" if k >= SCHLAEGE * TEILE else BAU[int(d[1])], Vector3(0, 3.7, 0), 4.0)
			elif k % 3 == 1:
				sagen(BAU[int(d[1])], Vector3(0, 3.7, 0), 3.0)
		"los":
			an = true
			lampe = -1
			pep = 0
			sagen(LOS, Vector3(0, 3.7, 0), 3.0)
			ton("bahn_pfiff", Vector3.ZERO, -4.0, 1.2)
		"lampe":
			lampe = int(d[0])
			lampe_bis = uhr + float(d[1])
			pep = int(d[2])
			ton("ping", ORTE[lampe], -4.0, 0.8 + 0.15 * lampe)
		"gut":
			zug[int(d[0])] = 1.0
			pep = int(d[2])
			lampe = -1
			ton("klack", ORTE[int(d[0])], 0.0, 1.0 + 0.06 * pep)
			ton("dampf", Vector3(-0.35, 3.0, 0.35), -6.0, 1.0 + 0.05 * pep)
			main.chips(wo(Vector3(-0.35, 3.1, 0.35)), Color(0.93, 0.94, 0.96), 8)
			if pep % 2 == 1:
				sagen(GUT[int(d[1])], Vector3(0, 3.7, 0), 1.4)
		"daneben":
			pep = int(d[1])
			lampe = -1
			ton("husten", Vector3(0, 1.2, 0), 0.0, 0.8)
			main.chips(wo(Vector3(0, 1.6, 0)), Color(0.25, 0.25, 0.28), 14)
			sagen(DANEBEN[int(d[0])], Vector3(0, 3.7, 0), 1.6)
		"aus":
			an = false
			lampe = -1
			sagen("Schade. Alle weg. Dann eben mit der Hand schälen.", Vector3(0, 3.7, 0), 4.0)
		"raus":
			an = false
			lampe = -1
			ton("rumpel", Vector3.ZERO, 0.0, 1.2)
			spaeter(1.2, _heraus.bind(RAUS[int(d[0])]))


func _heraus(e: Array) -> void:
	ton("bell", Vector3(1.45, 1, -0.6), 2.0, 1.2)
	ton("fanfare", Vector3.ZERO, -2.0)
	main.confetti_at(wo(Vector3(1.45, 2.0, -0.8)))
	sagen(e[0], Vector3(0, 3.7, 0), 5.5)
	var b := fern(e[1], Vector3(1.45, 1.0, -0.1))
	var tw := b.create_tween()
	tw.tween_property(b, "position", Vector3(1.45, 0.72, -1.0), 0.7)
	tw.tween_property(b, "position", Vector3(1.45, 0.3, -1.75), 0.35).set_ease(Tween.EASE_IN)
	tw.tween_interval(5.0)
	tw.tween_property(b, "scale", Vector3.ONE * 0.01, 0.3)
	tw.tween_callback(b.queue_free)


# ---------------------------------------------------------------- Bewegung

func bild(delta: float) -> void:
	var ich := naechster(14.0)
	if ich == Vector3.INF:
		gruss = false
		return
	if not gruss:
		gruss = true
		_stand()
		sagen("Fertig! Werft sie an!" if fertig() else BAU[randi() % BAU.size()], Vector3(0, 3.7, 0), 4.0)
	var kraft := (0.35 + pep * 0.12) if an else 0.0
	rad.rotation.z -= delta * (1.0 + 9.0 * kraft) * (1.0 if an else 0.0)
	kessel.scale = Vector3.ONE * (1.0 + 0.035 * kraft * sin(uhr * 21.0))
	kessel.rotation.z = 0.03 * kraft * sin(uhr * 17.0)
	for i in 4:
		zug[i] = maxf(0.0, zug[i] - delta * 2.5)
		hebel[i].rotation.x = -0.9 * zug[i] + 0.25
		var hell: bool = i == lampe and fmod(uhr, 0.24) < 0.15
		lampen[i].scale = Vector3.ONE * (1.45 if hell else 0.55)
		var f: Dictionary = affen[i]
		var baut := not fertig()
		f.arm_r.rotation.x = 1.6 + sin(uhr * 9.0 + i * 1.7) * 0.8 if baut else (2.6 + 0.3 * sin(uhr * 12.0 + i) if an else 0.3 * sin(uhr * 2.0 + i))
		f.arm_l.rotation.x = 0.4 * sin(uhr * 3.0 + i) if baut else (2.6 - 0.3 * sin(uhr * 12.0 + i) if an else 0.2 * sin(uhr * 2.3 + i))
		f.k.position.y = absf(sin(uhr * 6.0 + i)) * (0.16 if an else 0.03)


# ---------------------------------------------------------------- Benutzen

func target(_p: Vector3) -> Array:
	if drin == null or not fk.nah(node, 6.0):
		return []
	if not an:
		return ["bau"] if fk.schaut(wo(Vector3(0, 1.3, 0)), 4.6, 0.7) else []
	var best := -1
	var ab_ := 2.6
	for i in 4:
		var w: Vector3 = wo(ORTE[i] + Vector3(0, 0.6, 0.4))
		var d: float = main._flat(w).distance_to(main._flat(main.local_player.global_position))
		if d < ab_ and fk.schaut(w, 3.0, 0.82):
			ab_ = d
			best = i
	return ["hebel", best] if best >= 0 else []


func prompt(t: Array) -> String:
	if t[0] == "hebel":
		return "[E] " + tr(NAMEN[t[1]])
	if fertig():
		return "[E] Die Maschine anwerfen"
	return "[E] Beim Bauen mithämmern (%d von %d)" % [schlaege(), SCHLAEGE * TEILE]


func use(t: Array) -> void:
	will(int(t[1]) if t[0] == "hebel" else (11 if fertig() else 10))


func tier_liste() -> Array:
	var l := []
	for i in affen.size() if drin else 0:
		l.append(["maschine%d" % i, affen[i].n, 2.05, "affe", AFFEN[i][0], affen[i].kopf])
	return l


func probe() -> Array:
	var f := []
	tat(1, 11)
	if an:
		f.append("maschine läuft ungebaut")
	for i in SCHLAEGE * TEILE + 2:
		tat(1, 10)
	if not fertig() or x("b") != SCHLAEGE * TEILE:
		f.append("maschine: %d Schläge" % x("b"))
	tat(1, 11)
	for i in 60:
		if not an:
			break
		takt = 0.0
		if lampe < 0:
			host(0.1)
		else:
			tat(1, lampe)
	if x("l") != 1 or an or fk.heute_n(1, "fern_maschine") != 1:
		f.append("maschine: Lauf %d" % x("l"))
	_heraus(RAUS[0])
	return f


func bilder() -> Array:
	return [["maschine", Vector3(2.4, 0.0, -5.6), Vector3(0, 0, 0), 0.45, func():
			merke("d", tag())
			merke("b", SCHLAEGE * TEILE)
			_stand()
			gruss = true
			melde("los", [])
			melde("lampe", [1, 9.0, 4])
			await get_tree().create_timer(0.5).timeout, 0.05]]
