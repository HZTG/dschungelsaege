extends "res://fern216.gd"
## Update 216, Zone 8: ein leichtes Rätsel. Vier Frösche singen eine kurze Melodie vor, jeden Tag eine neue. Man tippt sie in derselben Reihenfolge an:
## erst drei Töne, dann vier, dann fünf. Dann springt die Kiste auf, und alle quaken zusammen den Schluss. Falsch macht nichts, sie singen noch einmal.
## Stand: prog.fern.froesche {t: Tag, l: Länge geschafft, n: wie oft gelöst}

const PLATZ := AABB(Vector3(-3.6, 0, -2.2), Vector3(7.2, 1.8, 4.4))
const LANG := [3, 4, 5]
const TOENE := [0.75, 0.95, 1.15, 1.45]
const FARBE := [Color(1.0, 0.45, 0.4), Color(1.0, 0.85, 0.35), Color(0.45, 0.85, 1.0), Color(0.85, 0.55, 1.0)]
const FALSCH := ["Quaaak! Das war Jazz. Noch mal!", "Fast! Aber eben nur fast. Hör zu!", "Mein Onkel singt auch so. Er ist ein Stein."]
const KISTE := Vector3(0, 0, 1.5)

var frosch: Array = []
var kiste_: Node3D
var hops := [0.0, 0.0, 0.0, 0.0]
var pos_ := 0                 # Host: so viele Töne stimmen schon
var spielt_bis := 0.0         # Host und Bild
var ab_ruhe := 0.0


func _init() -> void:
	_neu("froesche", 8, 4.6, "Vier Frösche singen", "Lumi: Vier Frösche üben ein Lied. Einer davon hält sich für berühmt. Mach doch mit!", "klett")
	bild_ = "mu_frosch"


func _ort_x(i: int) -> Vector3:
	return Vector3(-2.55 + 1.7 * i, 0.32, -0.3 - 0.35 * sin(i * PI / 3.0))


func melodie(laenge: int) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = hash("frosch%d_%d" % [tag(), laenge])
	var m := []
	for i in laenge:
		var n := r.randi_range(0, 3)
		if i > 0 and n == m[i - 1]:
			n = (n + 1) % 4
		m.append(n)
	return m


func stufe_() -> int:
	return x("l") if x("t") == tag() + 1 else 0


func aufbau() -> void:
	frosch = []
	for i in 4:
		aus(GW, "Stein0", _ort_x(i) - Vector3(0, 0.32, 0), null, 1.05)
		var g := gelenk(_ort_x(i))
		fk.teil(g, "zonen", "UferFrosch", Vector3.ZERO, 0.0, 1.7)
		if i == 2:
			fern("Krone", Vector3(0, 0.62, -0.1), g, 0.8)
		frosch.append(g)
	kiste_ = aus(GW, "Kiste", KISTE)
	saeule(0.6, 1.0, KISTE)


func _vorsingen() -> void:
	pos_ = 0
	var l: int = LANG[mini(stufe_(), 2)]
	spielt_bis = uhr + 0.8 + 0.62 * l
	melde("sing", [l])


func tat(s: int, i: int) -> void:
	if not bei(s, Vector3.ZERO, 7.0) or uhr < spielt_bis:
		return
	if stufe_() >= 3:
		melde("ton", [i % 4])
		return
	if i == 9 or i < 0 or i > 3:
		_vorsingen()
		return
	melde("ton", [i])
	var m := melodie(LANG[stufe_()])
	if m[pos_] != i:
		pos_ = 0
		spielt_bis = uhr + 2.4
		melde("falsch", [randi() % FALSCH.size()])
		_dann(2.4, _vorsingen)
		return
	pos_ += 1
	if pos_ < m.size():
		return
	pos_ = 0
	merke("l", stufe_() + 1)
	merke("t", tag() + 1)
	if stufe_() < 3:
		spielt_bis = uhr + 2.2
		melde("gut", [stufe_()])
		_dann(2.2, _vorsingen)
	else:
		merke("n", x("n") + 1)
		melde("fertig")
		lohn(leute(12.0), ["goldpilz", "karte", "gold"][x("n") % 3], 1, "Die Frösche schenken dir ihre Gage.")


func _dann(sek: float, f: Callable) -> void:
	if not headless:
		get_tree().create_timer(sek).timeout.connect(func():
			if ort_da():
				f.call())


func bild(delta: float) -> void:
	for i in 4:
		hops[i] = maxf(0.0, hops[i] - delta * 2.4)
		var g: Node3D = frosch[i]
		g.position.y = 0.32 + 0.55 * sin(hops[i] * PI) if hops[i] > 0.0 else 0.32
		g.scale = Vector3.ONE * (1.0 + 0.3 * sin(hops[i] * PI) + 0.03 * sin(uhr * 2.5 + i))


func _quak(i: int) -> void:
	hops[i] = 1.0
	ton("quak", _ort_x(i), 3.0, TOENE[i])
	ton("marimba", _ort_x(i), 0.0, TOENE[i])
	spritz(_ort_x(i) + Vector3(0, 0.9, 0), FARBE[i], 8)


func fx(was: String, d: Array) -> void:
	match was:
		"sing":
			sagen("Hör gut zu!", Vector3(0, 2.4, -0.4), 1.2)
			var m := melodie(int(d[0]))
			for k in m.size():
				spaeter(0.8 + 0.62 * k, _quak.bind(m[k]))
			spaeter(1.0 + 0.62 * m.size(), func(): sagen("Jetzt du! Tipp uns an!", Vector3(0, 2.4, -0.4), 2.0))
		"ton":
			_quak(int(d[0]) % 4)
		"falsch":
			spaeter(0.4, func():
				sagen(FALSCH[int(d[0]) % FALSCH.size()], Vector3(0, 2.4, -0.4), 2.0)
				ton("platsch", Vector3.ZERO, -2.0))
		"gut":
			spaeter(0.4, func():
				sagen(["", "Ja! Und jetzt vier Töne!", "Bravo! Und nun die schwere Fassung!"][clampi(int(d[0]), 0, 2)], Vector3(0, 2.4, -0.4), 1.9)
				ton("funkeln", Vector3.ZERO, 0.0))
		"fertig":
			for k in 8:
				spaeter(0.4 + k * 0.16, _quak.bind([0, 1, 2, 3, 2, 1, 0, 3][k]))
			spaeter(1.8, func():
				for k in 4:
					_quak(k)
				pop(kiste_, 0.5, 0.9)
				ton("kiste", KISTE, 2.0)
				ton("applaus", Vector3.ZERO, 0.0)
				main.confetti_at(wo(KISTE + Vector3(0, 1.6, 0)))
				sagen("QUAAAAAK! Zugabe gibt es morgen!", Vector3(0, 2.6, -0.4), 4.0))


func target(p: Vector3) -> Array:
	if drin == null or uhr < spielt_bis or main._flat(p).distance_to(node.position) > 6.0:
		return []
	var best := -1
	var gut := 0.88
	for i in 4:
		var o := wo(_ort_x(i) + Vector3(0, 0.4, 0))
		if fk.schaut(o, 3.6, gut):
			gut = main.interact.blick(o, self)
			best = i
	if best >= 0:
		return ["frosch", best]
	return ["frosch", 9] if stufe_() < 3 and fk.schaut(wo(KISTE + Vector3(0, 0.7, 0)), 5.0, 0.8) else []


func prompt(t: Array) -> String:
	return "[E] Die Frösche singen lassen" if t[1] == 9 else "[E] Diesen Frosch antippen"


func use(t: Array) -> void:
	will(int(t[1]))


func probe() -> Array:
	var f := []
	tat(1, 9)
	uhr = spielt_bis + 1.0
	tat(1, (melodie(3)[0] + 1) % 4)
	uhr = spielt_bis + 1.0
	for l in LANG:
		for n in melodie(l):
			tat(1, n)
		uhr = spielt_bis + 1.0
	if stufe_() != 3 or x("n") != 1 or fk.heute_n(1, "fern_froesche") != 1:
		f.append("froesche: nicht gelöst %s" % [main.prog.fern.froesche])
	for w in [["sing", [3]], ["falsch", [0]], ["gut", [1]], ["fertig", []]]:
		fx(w[0], w[1])
	return f


func bilder() -> Array:
	return [["froesche", Vector3(0, 0, -5.4), Vector3(0, 0, 0), 0.45, func():
		_quak(2)
		_quak(0)
		sagen("Jetzt du! Tipp uns an!", Vector3(0, 2.4, -0.4), 4.0)
		await get_tree().create_timer(0.2).timeout, -0.05]]
