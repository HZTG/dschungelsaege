extends "res://weg219.gd"
## Runde 219, Zone 12: die Gipfelstürmer. Vier Tiere am Seil besteigen den höchsten Berg der Welt. Er ist zwei Meter hoch, und sie haben ein Basislager.
## Ziehst du am Seil, geht es Schritt für Schritt hinauf, manchmal rutscht einer ab, und alle purzeln ein Stück zurück. Oben: Fahne, Gruppenbild, Rutschpartie.
## Wer einfach selbst hochspringt, bekommt etwas zu hören. Stand: prog.fern.gipfel {s: Schritte, n: Besteigungen}

const PLATZ := AABB(Vector3(-3.6, 0, -3.0), Vector3(7.2, 3.4, 5.8))
const BERG_P := Vector3(0.6, 0, 0.2)
const ZIEL := 12
const SEIL := 0.95             # Abstand am Seil (m am Hang)
const WER := [["pingu", 0.85, "hut_helm"], ["guertel", 1.2, "hut_pudel"], ["otter", 1.05, "hut_pudel"], ["troedel", 0.6, "hut_pudel"]]
const REDEN := ["Die Luft wird dünn hier oben! Auf einem Meter zehn!", "Seit elf Tagen klettern wir. Mit Mittagspausen.", "Nicht nach unten schauen! Da ist Gras!", "Hat jemand das Brot? Das Brot ist im Basislager!", "Funkspruch ans Lager: Wir brauchen mehr Kekse!"]
const RUTSCH := ["Ich wollte nur winken!", "Mein Schuh! Ich habe gar keine Schuhe!", "Wer hat hier Butter auf den Berg geschmiert?"]
const OBEN := ["GIPFEL! Von hier sieht man bis zum Gras!", "GESCHAFFT! Höher war noch nie ein Pinguin ohne Leiter!", "GIPFEL! Ich widme ihn meiner Mama. Und dem Käsebrot."]
const FRECH := ["He! Du da oben! OHNE SEIL?! Das gilt nicht!", "Der Berg war noch nicht offen! Komm runter und zahl Eintritt!", "Der hat geschummelt! Der hat lange Beine!"]

var leute_: Array = []
var fahne: Node3D
var seil: MeshInstance3D
var tafel: Label3D
var schritt_ := 0.0
var purzel := 0.0
var plauder := 4.0
var frech_t := 0.0


func _init() -> void:
	_auftritt("gipfel", 12, 3.8, "Die Gipfelstürmer", "Lumi: Eine Expedition! Mit Seil, Zelt und Pudelmützen. Sie besteigen den ... Moment. Den kleinen Hügel da?")


func stellen() -> void:
	var b := mod("gi_berg", BERG_P)
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = b.mesh.create_convex_shape()
	sb.add_child(cs)
	sb.position = BERG_P
	drin.add_child(sb)
	fahne = mod("gi_fahne", BERG_P + Vector3(0.2, M.BERG[-1][1], 0.2))
	fahne.visible = x("n") > 0
	mod("gi_zelt", Vector3(-3.1, 0, -1.0), null, 1.0, 0.5)
	mod("gi_tafel", Vector3(-2.9, 0, 1.6), null, 1.0, 0.35)
	saeule(0.85, 1.9, Vector3(-2.9, 0, 1.6))
	tafel = fk.schild(drin, "", Vector3(-2.9, 1.4, 1.6) + Vector3(0, 0, -0.1).rotated(Vector3.UP, 0.35), 30, Color(0.18, 0.2, 0.28), PI + 0.35)
	_tafel()
	leute_ = []
	for w in WER:
		var f := tier(w[0], Vector3.ZERO, PI, w[1], w[2])
		f["quer"] = true
		leute_.append(f)
	seil = mod("re_fahne")
	seil.mesh = ImmediateMesh.new()
	seil.scale = Vector3.ONE
	seil.visibility_range_end = 40.0
	schritt_ = float(x("s"))


func _tafel() -> void:
	tafel.text = tr("HÖCHSTER BERG DER WELT\n1 Meter 90\nBesteigungen: %d") % x("n")


## Punkt am Hang: s Meter hinter dem Gipfel, von vorne (-Z) herauf
func hang(s: float) -> Vector3:
	var l: Array = M.BERG
	var p := Vector2(0.15, l[-1][1])
	for i in range(l.size() - 1, 0, -1):
		var a := Vector2(l[i][0], l[i][1]) if i < l.size() - 1 else p
		var e := Vector2(l[i - 1][0], l[i - 1][1])
		var d := a.distance_to(e)
		if s <= d:
			var q := a.lerp(e, s / d)
			return BERG_P + Vector3(0, q.y, -q.x)
		s -= d
	return BERG_P + Vector3(0, 0, -float(l[0][0]) - s)


func lauf(delta: float) -> void:
	if akt == "oben":
		_oben(delta)
	else:
		schritt_ = lerpf(schritt_, float(x("s")), minf(1.0, delta * (3.0 if purzel > 0.0 else 6.0)))
		purzel = maxf(0.0, purzel - delta)
		var vorn := (ZIEL - schritt_) / ZIEL * 3.4
		for i in 4:
			var f: Dictionary = leute_[i]
			f.n.position = hang(vorn + SEIL * i) + Vector3((0.12 if i % 2 else -0.12) + 0.04 * sin(uhr * 5.0 + i), 0, 0)
			f.n.rotation.x = TAU * clampf(purzel - 0.12 * i, 0.0, 1.0) if purzel > 0.0 else 0.0
			f.zu = PI
		plauder -= delta
		if plauder < 0.0 and naechster(12.0) != Vector3.INF:
			plauder = randf_range(9.0, 14.0)
			sag(leute_[randi() % 4], REDEN[randi() % REDEN.size()], 3.6, "br_kind", 1.0)
	_seil()
	frech_t -= delta
	var l := ich_hier()
	if frech_t < 0.0 and l.y > 1.5 and Vector2(l.x - BERG_P.x, l.z - BERG_P.z).length() < 1.4 and akt == "":
		frech_t = 14.0
		plauder = 8.0
		sag(leute_[0], FRECH[randi() % FRECH.size()], 3.6, "br_hektisch", 1.2)


func _seil() -> void:
	var m: ImmediateMesh = seil.mesh
	m.clear_surfaces()
	if akt == "oben" and at > 6.0:
		return
	m.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var ps := leute_.map(func(f): return f.n.position + Vector3(0, 0.42, 0)) + [hang(3.4 - 3.4 * schritt_ / ZIEL + SEIL * 4.4) + Vector3(0.1, 0.03, 0)]
	for p in ps:
		for s in [-0.03, 0.03]:
			m.surface_set_color(Color("e8c26a"))
			m.surface_set_normal(Vector3.UP)
			m.surface_add_vertex(p + Vector3(s, 0, 0))
	m.surface_end()


func _oben(delta: float) -> void:
	for i in 4:
		var f: Dictionary = leute_[i]
		if at < 6.0:
			f.n.rotation.x = 0.0
			var w := TAU * i / 4.0 + 0.6
			f.n.position = f.n.position.lerp(BERG_P + Vector3(cos(w) * 0.42, M.BERG[-1][1] + 0.12 * absf(sin(uhr * 7.0 + i)), sin(w) * 0.42), minf(1.0, delta * 5.0))
			f.zu = 0.0
			f.tun = "jubel" if at > 1.2 and f.tun != "redet" else f.tun
		else:   # und auf dem Bauch wieder herunter
			var u := clampf((at - 6.0 - 0.3 * i) / 1.3, 0.0, 1.0)
			f.tun = ""
			f.zu = 0.0
			f.n.position = hang(u * u * (4.6 + SEIL * i)) + Vector3(0.25 * (i - 1.5) * u, 0, 0)
			f.n.rotation.x = -1.2 * sin(minf(1.0, u * 1.2) * PI) if u < 1.0 else 0.0
	if beim(0.6):
		fahne.visible = true
		pop(fahne, 0.3, 0.6)
		ton("fanfare", BERG_P, 0.0)
		main.confetti_at(wo(BERG_P + Vector3(0, 3.6, 0)))
		_tafel()
	if beim(1.2):
		sag(leute_[0], OBEN[int(dat[0]) % OBEN.size()], 3.4, "br_mann", 1.3)
	if beim(3.6):
		ton("kamera", BERG_P, 2.0)
	if beim(4.7):
		sagen("Und wie kommen wir wieder RUNTER?", BERG_P + Vector3(0, 3.5, 0), 1.6)
		ton("br_kind", BERG_P, 0.0)
	if beim(6.0):
		ton("huiii", BERG_P, 2.0, 1.1)
	if beim(7.4):
		ton("plumps", BERG_P + Vector3(0, 0, -3.5), 2.0)
		spritz(BERG_P + Vector3(0, 0.4, -4.0), Color(0.95, 0.97, 1.0), 20)
	if beim(8.6):
		sag(leute_[1], "Noch mal! Aber jetzt ohne Pingu als Schlitten!", 2.8, "br_kind", 0.8)
	if at > 10.0:
		akt = ""


func beginn() -> void:
	if akt == "zieh":
		ton("creak", BERG_P, -5.0, 0.9 + 0.04 * int(dat[0]))
		if int(dat[1]) >= 0:
			purzel = 1.4
			ton("scheppern", BERG_P, -3.0, 1.2)
			ton("plumps", BERG_P, 0.0, 1.2)
			sag(leute_[3 - int(dat[0]) % 2], RUTSCH[int(dat[1]) % RUTSCH.size()], 2.4, "br_kind", 1.1)
		elif int(dat[0]) % 4 == 0:
			sagen(["HAU ... RUCK!", "Zieh! Aber nicht am Bart!", "Noch ein Stück! Ich rieche schon Schnee!"][randi() % 3], leute_[0].n.position + Vector3(0, 1.7, 0), 1.6)
		akt = ""


func tat(_s: int, _i: int) -> void:
	if ruhe > 0.0:
		return
	var k := x("s") + 1
	if k >= ZIEL:
		merke("s", 0)
		merke("n", x("n") + 1)
		los("oben", [x("n") - 1], 10.5)
		lohn(leute(9.0), "kokos", 3, "Die Expedition teilt ihr Gipfel-Essen mit dir: 3 Kokosnüsse.")
		return
	var ab_ := -1
	if k in [5, 9] and randf() < 0.55:   # zwei glatte Stellen
		ab_ = randi() % 3
		k -= 3
	merke("s", k)
	melde("zieh", [k, ab_])
	ruhe = 1.3 if ab_ >= 0 else 0.12


func target(p: Vector3) -> Array:
	if drin == null or akt == "oben" or ich_hier().y > 0.9:
		return []
	return ["gipfel", 0] if main._flat(p).distance_to(wo(BERG_P)) < 7.0 and fk.schaut(wo(BERG_P + Vector3(0, 0.9, -1.5)), 7.0, 0.6) else []


func prompt(_t: Array) -> String:
	return "[E] Am Seil ziehen (oft!)"


func use(_t: Array) -> void:
	will(0)


func probe() -> Array:
	var f := []
	for i in 80:
		ruhe = 0.0
		tat(1, 0)
		if x("n") > 0:
			break
	if x("n") != 1 or x("s") != 0:
		f.append("gipfel: niemand kommt oben an (%s)" % [main.prog.fern.get("gipfel")])
	if absf(hang(0.0).y - M.BERG[-1][1]) > 0.01 or hang(9.0).y != 0.0:
		f.append("gipfel: der Hang stimmt nicht")
	durch("zieh", [3, 1], 2.0)
	durch("oben", [0], 11.0)
	if akt != "":
		f.append("gipfel: sie bleiben oben")
	return f


func bilder() -> Array:
	return [["gipfel", Vector3(-1.6, 0, -8.2), Vector3(0.3, 0.8, -0.6), 0.45, func():
			main.prog.get_or_add("fern", {})["gipfel"] = {"r": int(main.season), "e": 1, "s": 8}
			await get_tree().create_timer(1.5).timeout, 0.0],
		["gipfel_oben", Vector3(-1.2, 0, -7.6), Vector3(0.5, 1.3, 0), 0.45, foto("oben", [0], 2.0), 0.05]]
