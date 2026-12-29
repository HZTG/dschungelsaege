extends Node3D
## Runde 215: ein Wagen vom Seifenkisten-Rennen (seifenkiste.gd). schritt() rechnet ihn auf der Strecke von kistenbahn.gd: s = Meter, q = quer.
## Jeder rechnet nur den eigenen Wagen, der Host die Affen. Andere Wagen laufen mit folgen() weich hinterher. zeig() stellt ihn hin.

const BAHN := preload("res://kistenbahn.gd")
## [Name, Modell, Holz, was es kann, Werte]
const TEILE := [
	[["Obstkiste", "RuKiste", 0, "Leicht und brav. Damit fängt jeder an.", {}],
		["Baumstamm", "RuStamm", 15, "Schwer. Rempelt alles weg und wird bergab schneller.", {"v": 1.03, "zug": 0.88, "masse": 1.6}],
		["Badewanne", "RuWanne", 30, "Rutscht durch Matsch und Schaum, als wäre sie zu Hause.", {"v": 1.02, "matsch": 0.2}],
		["Riesen-Banane", "RuBanane", 50, "Die schnellste. Rutscht in Kurven aber weiter nach außen.", {"v": 1.075, "rutsch": 1.25, "masse": 0.85}],
		["Klohaus", "RuKlo", 80, "Die Spülung macht jeden Seifen-Schub viel länger.", {"schub": 1.6, "zug": 1.05, "masse": 1.2}]],
	[["Holzräder", "RaHolz", 0, "Rumpeln und halten.", {}],
		["Fahrrad-Räder", "RaRad", 20, "Schnell auf der Straße, langsam im Matsch.", {"v": 1.035, "matsch": 1.5}],
		["Steinräder", "RaStein", 40, "Heuballen? Welche Heuballen? Sie fahren einfach durch.", {"hart": 1.0, "zug": 0.92, "masse": 1.35}],
		["Käseräder", "RaKaese", 60, "Kleben am besten in der Kurve.", {"griff": 1.12, "rutsch": 0.68}]],
	[["Seil", "LeSeil", 0, "Links ziehen, rechts ziehen, hoffen.", {}],
		["Kochlöffel", "LeLoeffel", 15, "Lenkt flotter, rührt nebenbei Suppe.", {"griff": 1.15}],
		["Traktor-Lenkrad", "LeTraktor", 45, "Lenkt sofort dorthin, wohin du willst.", {"griff": 1.32}]],
	[["Nichts", "", 0, "Spart Platz.", {}],
		["Propeller", "QuProp", 25, "Trägt dich nach jeder Schanze viel weiter.", {"schwebe": 0.5}],
		["Sonnenschirm", "QuSchirm", 35, "Hält den Wagen in der Kurve fest, bremst ein kleines bisschen.", {"rutsch": 0.55, "v": 0.99}],
		["Huhn", "HiHuhn", 45, "Kennt alle anderen Tiere. Sie gehen dir aus dem Weg.", {"tier": 1.0}],
		["Glocke", "QuGlocke", 60, "Beim Schub bimmelt sie, und alle dicht vor dir erschrecken.", {"glocke": 1.0}],
		["Boxhandschuh", "QuFaust", 80, "Wer dir zu nahe kommt, fliegt doppelt so weit.", {"faust": 1.0}]]]
const NORMAL := {"v": 1.0, "zug": 1.0, "griff": 1.0, "rutsch": 1.0, "masse": 1.0, "matsch": 1.0, "schub": 1.0, "schwebe": 1.0, "hart": 0.0, "tier": 0.0, "glocke": 0.0, "faust": 0.0}
const ORT := Vector3(-4200, 0, 1200)   # kullertal.M
const TEMPO := 15.2            # m/s auf normaler Neigung
const HALB := 0.75             # halbe Breite vom Wagen

var c: Array = [0, 0, 0, 0]
var w := NORMAL
# Stand
var s := 5.0
var q := 0.0
var v := 0.0
var vq := 0.0
var y := 0.0
var vy := 0.0
var ab := false
var seife := 0.0
var schub := 0.0               # Sekunden
var quer_t := 0.0              # schleudert noch so lange
var wand_t := 0.0
var lenk := 0.0
var zeit := -1.0               # im Ziel
var gummi := 1.0               # Affen: ein bisschen schneller, wenn sie hinten sind
var getroffen := {}
var denk_t := 0.0
var denk_q := 0.0
var fern_t := 0.0
# Bild
var bau: Node3D
var raeder: Array = []
var blatt: Node3D
var faust: Node3D
var huhn: Node3D
var faust_t := 9.0
var neig := 0.0


static func gueltig(k: Variant) -> bool:
	return k is Array and k.size() == 4 and range(4).all(func(i): return (k[i] is int or k[i] is float) and int(k[i]) >= 0 and int(k[i]) < TEILE[i].size())


func setze(k: Array) -> void:
	c = k.map(func(x): return int(x))
	w = NORMAL.duplicate()
	for i in 4:
		var e: Dictionary = TEILE[i][c[i]][4]
		for n in e:
			w[n] = e[n] if NORMAL[n] == 0.0 else w[n] * e[n]


func weg() -> float:
	return BAHN.fortschritt(s, ab)


# ---------------------------------------------------------------- Rechnen

## Ein Bild weiter. Gibt zurück, was passiert ist: [[was, Ding-Nummer] ...]
func schritt(delta: float, l: float, will_schub: bool, dinge: Array, t: float) -> Array:
	var p := []
	lenk = lerpf(lenk, clampf(l, -1.0, 1.0), minf(delta * 12.0, 1.0))
	quer_t = maxf(quer_t - delta, 0.0)
	schub = maxf(schub - delta, 0.0)
	wand_t = maxf(wand_t - delta, 0.0)
	if will_schub and seife >= 0.33 and schub <= 0.0:
		schub = seife * 2.7 * w.schub
		seife = 0.0
		p.append(["schub", -1])
	var luft := y > 0.05
	var rest: float = BAHN.lang() - s if not ab else 999.0
	var ziel_v: float = TEMPO * w.v * gummi * (0.82 + 1.75 * BAHN.steil(s, ab)) * (1.38 if schub > 0.0 else 1.0)
	if rest < BAHN.AUSLAUF:
		ziel_v = minf(ziel_v, sqrt(maxf(0.0, rest - 1.0) * 9.0))
	if not luft:
		v = move_toward(v, ziel_v, delta * w.zug * (9.0 if schub > 0.0 else (5.5 if v < ziel_v else (3.0 if rest > BAHN.AUSLAUF else 30.0))))
	var k: float = BAHN.kurve(s, ab)
	if luft:
		vq = lerpf(vq, lenk * 2.5, minf(delta, 1.0))
	else:
		var zv: float = lenk * w.griff * 6.4 * clampf(v / 9.0, 0.0, 1.0) * (0.2 if quer_t > 0.0 else 1.0) + k * v * v * 0.36 * w.rutsch
		vq = lerpf(vq, zv, minf(delta * (1.6 if quer_t > 0.0 else 6.0), 1.0))
	q += vq * delta
	s = maxf(0.0, s + v * delta / clampf(1.0 + k * q, 0.8, 1.25))
	# Rand, Abzweig und wieder hinein
	var b: float = BAHN.breit(ab) - HALB
	if not ab and s > BAHN.ab_von + 2.0 and s < BAHN.ab_von + 15.0 and q < -b and lenk < -0.1:
		var o: Vector3 = BAHN.lage(s, q).origin
		ab = true
		s -= BAHN.ab_von
		q = clampf((o - BAHN.lage(s, 0.0, true).origin).dot(BAHN.lage(s, 0.0, true).basis.x), -1.0, 1.0)
		p.append(["abkuerzung", -1])
	elif ab and s >= BAHN.ab_lang() - 1.0:
		ab = false
		s = BAHN.ab_bis
		q = clampf(q - 2.4, -b, b)
	b = BAHN.breit(ab) - HALB
	if absf(q) > b:
		var hart := absf(vq)
		q = clampf(q, -b, b)
		vq *= -0.4
		if wand_t <= 0.0 and hart > 1.2:
			v *= 0.86
			wand_t = 0.6
			p.append(["wand", -1])
		else:
			v = maxf(v - 3.0 * delta, minf(v, 6.0))
	# Luft
	if luft or vy > 0.0:
		y += vy * delta
		vy -= 15.0 * delta * (w.schwebe if vy < 0.0 else 1.0)
		if y <= 0.0:
			y = 0.0
			vy = 0.0
			p.append(["landung", -1])
	for i in dinge.size():
		var e: Dictionary = dinge[i]
		if e.ab != ab or absf(e.s - s) > 4.0:
			continue
		var m: Array = BAHN.MASS[e.a]
		if absf(e.s - s) < m[1] + 0.8 and absf(BAHN.quer(e, t) - q) < m[0] + HALB * 0.8 and y < m[2] and t - float(getroffen.get(i, -99.0)) > 4.0:
			getroffen[i] = t
			_treffer(e.a, p, i, signf(q - BAHN.quer(e, t)))
	return p


func _treffer(a: String, p: Array, i: int, seite: float) -> void:
	p.append([a, i])
	match a:
		"HiHuhn":
			v *= 1.0 if w.tier > 0.0 else 0.88
		"HiKapi":
			if w.tier <= 0.0:
				v *= 0.5
				vq += seite * 4.0
		"HiHeu":
			v *= 0.96 if w.hart > 0.0 else 0.55
		"HiPilz":
			vy = 7.5
			y = 0.06
		"HiSchanze":
			vy = 2.2 + v * 0.24
			y = 0.06
		"HiSeife":
			seife = minf(seife + 0.34, 1.0)
		"HiPfuetze":
			v *= 1.0 - 0.32 * w.matsch
		"HiSchaum":
			quer_t = 0.95 * w.matsch
			vq += (3.0 if randf() < 0.5 else -3.0) * w.matsch
		"KuFass":
			v *= 0.8 if w.hart > 0.0 else 0.5
			vq += seite * 5.0
			quer_t = 0.4


## Stoß von einem anderen Wagen
func stoss(seite: float, staerke: float) -> void:
	vq = clampf(vq + seite * staerke / w.masse, -9.0, 9.0)
	quer_t = maxf(quer_t, 0.18)


## Affen (und die Prüfung) lenken so. koennen 0 bis 1
func denke(delta: float, dinge: Array, t: float, koennen: float) -> float:
	denk_t -= delta
	if denk_t <= 0.0:
		denk_t = randf_range(0.6, 1.6)
		denk_q = randf_range(-2.4, 2.4) * (1.0 - koennen)
	var ziel: float = clampf(-BAHN.kurve(s + v * 0.7, ab) * 55.0, -2.2, 2.2) * koennen + denk_q
	if ab:
		ziel = clampf(ziel, -0.4, 0.4)
	for e in dinge:
		var vor: float = e.s - s
		if e.ab != ab or vor < -0.5 or vor > 4.0 + v * 0.95 or y > 0.6:
			continue
		var eq: float = BAHN.quer(e, t + vor / maxf(v, 4.0))
		var m: Array = BAHN.MASS[e.a]
		if e.a in ["HiSeife", "HiPilz"]:
			if absf(eq - q) < 2.6 and seife < 0.9:
				ziel = eq
				break
		elif e.a != "HiSchanze" and absf(eq - ziel) < m[0] + 1.2:
			var links: float = eq - m[0] - 1.25
			var rechts: float = eq + m[0] + 1.25
			ziel = links if (absf(links - q) < absf(rechts - q) or rechts > 3.2) and links > -3.2 else rechts
			break
	return clampf((ziel - q) * 0.9 - vq * 0.22, -1.0, 1.0)


func pack() -> PackedFloat32Array:
	return PackedFloat32Array([s, q, v, vq, y, vy, 1.0 if ab else 0.0, schub, lenk, quer_t])


## Ein Stand von einem anderen Rechner: weich dorthin, nur große Sprünge sofort
func hoere(a: PackedFloat32Array) -> void:
	if a.size() != 10 or not Array(a).all(func(x): return is_finite(x)):
		return
	var neu_ab := a[6] > 0.5
	var ns := clampf(a[0], 0.0, BAHN.lang())
	if neu_ab != ab or absf(ns - s) > 14.0:
		ab = neu_ab
		s = ns
		q = a[1]
	fern_t = 0.0
	v = clampf(a[2] + (ns - s) * 2.2, 0.0, 40.0)   # holt den Unterschied in einer halben Sekunde auf
	vq = clampf(a[3] + (clampf(a[1], -4.0, 4.0) - q) * 5.0, -14.0, 14.0)
	if a[4] > 0.1 and y < 0.05 or a[4] < 0.05:
		y = maxf(a[4], 0.0)
	vy = a[5]
	schub = a[7]
	lenk = clampf(a[8], -1.0, 1.0)
	quer_t = a[9]


func folgen(delta: float) -> void:
	fern_t += delta
	if fern_t > 1.5:   # nichts mehr gehört
		v = move_toward(v, 0.0, delta * 8.0)
	s = minf(s + v * delta, (BAHN.ab_lang() if ab else BAHN.lang()) - 0.5)
	var b: float = BAHN.breit(ab) - HALB
	q = clampf(q + vq * delta, -b, b)
	vq = lerpf(vq, 0.0, minf(delta * 3.0, 1.0))
	if y > 0.0:
		y = maxf(0.0, y + vy * delta)
		vy -= 15.0 * delta * (w.schwebe if vy < 0.0 else 1.0)
	schub = maxf(schub - delta, 0.0)


# ---------------------------------------------------------------- Bild

func lage() -> Transform3D:
	var l: Transform3D = BAHN.lage(s, q, ab)
	l.origin += Vector3(0, y, 0)
	l.basis = l.basis * Basis(Vector3.UP, -clampf(vq * 0.05, -0.35, 0.35) + 0.5 * sin(quer_t * 14.0) * float(quer_t > 0.0)) * Basis(Vector3.RIGHT, clampf(vy * 0.04, -0.25, 0.3) if y > 0.05 else 0.0)
	return l


## teil(Name, Ort, Eltern) baut ein Modell
func bauen(teil: Callable) -> void:
	if bau:
		bau.queue_free()
	raeder = []
	blatt = null
	faust = null
	huhn = null
	bau = Node3D.new()
	add_child(bau)
	teil.call(TEILE[0][c[0]][1], Vector3.ZERO, bau)
	for i in 4:
		var h := Node3D.new()
		h.position = Vector3(-0.66 if i % 2 == 0 else 0.66, 0.4, -0.8 if i < 2 else 0.8)
		bau.add_child(h)
		raeder.append([h, teil.call(TEILE[1][c[1]][1], Vector3.ZERO, h)])
	teil.call(TEILE[2][c[2]][1], Vector3(0, 0.75, -0.25), bau)
	match c[3]:
		1:
			teil.call("QuProp", Vector3.ZERO, bau)
			blatt = teil.call("QuBlatt", Vector3(0, 1.75, 1.4), bau)
			blatt.scale = Vector3.ONE * 0.72
		2:
			teil.call("QuSchirm", Vector3(0, 0.4, 1.0), bau)
		3:
			huhn = teil.call("HiHuhn", Vector3(0, 1.0, -1.05), bau)
		4:
			teil.call("QuGlocke", Vector3(0, 0.7, 1.15), bau)
		5:
			teil.call("QuFeder", Vector3(0.0, 0.75, -1.1), bau).name = "Feder"
			faust = teil.call("QuFaust", Vector3(0, 0.75, -1.6), bau)


func zeig(delta: float, t: float) -> void:
	transform = lage()
	position += ORT
	neig = lerpf(neig, -lenk * 0.07 + (0.03 * sin(t * 31.0 + s) if v > 3.0 and y < 0.05 else 0.0), minf(delta * 9.0, 1.0))
	bau.rotation.z = neig
	bau.position.y = 0.025 * absf(sin(s * 1.7)) if y < 0.05 else 0.0
	for i in 4:
		raeder[i][0].rotation.y = -lenk * 0.4 if i < 2 else 0.0
		raeder[i][1].rotation.x -= v * delta / 0.4
	if blatt:
		blatt.rotation.z += delta * (4.0 + v * 1.6)
	if huhn:
		huhn.position.y = 1.0 + 0.09 * absf(sin(t * 8.0)) + (0.25 if y > 0.1 else 0.0)
		huhn.rotation.y = 0.5 * sin(t * 2.3)
	faust_t += delta
	if faust:
		var aus := maxf(0.0, 1.0 - absf(faust_t - 0.12) * 5.0)
		faust.position.z = -1.6 - 1.3 * aus
		bau.get_node("Feder").scale.z = 0.35 + 1.3 * aus
