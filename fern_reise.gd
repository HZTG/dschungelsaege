extends "res://weg219.gd"
## Runde 219, Zone 1: Pingu-Reisen. Ein Pinguin führt eine Reisegruppe über den Waldweg: Kapi, Otter, Gürteltier und Schildkröte, mit Hut und Kamera.
## Sie besichtigen einen Stein, einen zweiten Stein, und dann dich. "Ein echter Mensch! Bitte nicht füttern!" Wer posiert, wird geblitzt.
## Nach fünf Fotos bekommt der Mensch ein Denkmal, nach zehn einen Sonnenhut, nach zwanzig eine eigene Kamera. Die Gruppe läuft nach der gemeinsamen Uhr. Stand: prog.fern.reise {n: Fotos}

const PLATZ := AABB(Vector3(-3.0, 0, -2.2), Vector3(6.0, 2.6, 4.2))
const HALT := [-9.0, -3.0, 3.0, 9.0, 3.0, -3.0]   # Haltestellen auf dem Weg (m), im Kreis
const GEHT := 5.0
const STEHT := 13.0
const DENKMAL := 5
const GRUPPE := [["kapi", 0.75, "hut_sonne"], ["otter", 1.35, "hut_sonne"], ["guertel", 1.5, "hut_kappe"], ["troedel", 0.75, "hut_sonne"]]
const PLAETZE := [Vector3(-1.9, 0, 0.9), Vector3(-0.8, 0, 1.5), Vector3(0.5, 0, 1.6), Vector3(1.7, 0, 0.9)]
const LANGWEILIG := ["Und hier sehen Sie einen Stein. Bitte ein Foto.", "Links ist ein Baum. Rechts auch. Genießen Sie das.", "Dieser Weg ist sehr alt. Meine Füße auch.", "Achtung, Stufe! Nein, das war ein Ast. Weiter!",
	"Hier hat 1862 niemand gewohnt. Unglaublich, oder?", "Dieser Stein war vorher ein größerer Stein.", "Toilettenpause! Nein, nicht an DEN Baum!", "Wer verloren geht, bekommt kein Eis. Regel Nummer eins."]
const MENSCH := ["Und hier: ein echter Mensch! Bitte nicht füttern!", "Bitte leise! Er ist scheu und riecht nach Holz.", "Achtung, er hat eine Axt. Das ist sein Schnabel.", "Menschen haben nur zwei Beine und keinen Plan.",
	"Das Fell ist nur oben. Den Rest leiht er sich.", "Er versteht jedes Wort. Er tut nur so, als ob nicht."]
const FRAGEN := ["Kann der auch Kunststücke?", "Ist der echt? Der blinzelt ja!", "Mama, der stinkt!", "Im Katalog war der aber größer.", "Darf ich ihn mit nach Hause nehmen?", "Meiner zu Hause hat mehr Haare."]
const DANKE := ["Wunderschön! Das kommt auf den Kühlschrank!", "Oh. Ich hatte den Finger davor. Alle!", "Perfekt! Man sieht fast gar nichts von ihm.", "Herrlich doof! Genau so wollten wir das!"]

var chef: Dictionary
var gruppe: Array = []
var blitze: Array = []
var denkmal: Node3D
var extra: Array = []          # Hut und Kamera am Denkmal
var zahl: Label3D
var stopp := -1


func _init() -> void:
	_auftritt("reise", 1, 3.4, "Pingu-Reisen", "Lumi: Da läuft eine Reisegruppe durch den Wald. Alle mit Hut und Kamera. Was gibt es denn hier zu sehen?")


func stellen() -> void:
	mod("re_tafel", Vector3(-1.9, 0, -0.9), null, 1.0, 0.3)
	fk.schild(drin, "PINGU-REISEN\nSteine, Bäume\nund ein Mensch", Vector3(-1.9, 1.45, -0.9) + Vector3(0, 0, -0.1).rotated(Vector3.UP, 0.3), 42, Color(0.16, 0.3, 0.5), PI + 0.3)
	saeule(0.8, 1.9, Vector3(-1.9, 0, -0.9))
	mod("re_stein", Vector3(0.2, 0, -0.6))
	saeule(0.55, 0.6, Vector3(0.2, 0, -0.6))
	mod("re_sockel", Vector3(2.0, 0, 0))
	saeule(0.75, 0.9, Vector3(2.0, 0, 0))
	denkmal = mod("re_mensch", Vector3(2.0, 0.88, 0), null, 1.15)
	extra = [mod("hut_sonne", Vector3(0, 1.47, 0), denkmal, 1.35), mod("re_kamera", Vector3(0, 0.8, -0.32), denkmal, 1.2)]
	zahl = fk.schild(drin, "", Vector3(2.0, 0.5, -0.57), 24, Color(0.25, 0.2, 0.16))
	_zeigen()
	chef = tier("pingu", pfad(0), 0.0, 1.25, "hut_amt")
	mod("re_fahne", Vector3(0.1, -0.15, -0.1), chef.n.fluegel[1], 1.1)
	gruppe = []
	blitze = []
	for i in GRUPPE.size():
		var f := tier(GRUPPE[i][0], pfad(-2.0 - i), 0.0, GRUPPE[i][1], GRUPPE[i][2])
		mod("re_kamera", Vector3(0, -0.02, -0.34), f.kopf, 1.2)
		var bl := mod("re_blitz", Vector3(0, 0.05, -0.55), f.kopf)
		bl.visible = false
		blitze.append(bl)
		gruppe.append(f)


func _zeigen() -> void:
	denkmal.visible = x("n") >= DENKMAL
	extra[0].visible = x("n") >= 10
	extra[1].visible = x("n") >= 20
	zahl.text = tr("Der Mensch\n%d-mal fotografiert") % x("n") if denkmal.visible else tr("Hier steht bald\netwas Tolles\n(%d von %d Fotos)") % [x("n"), DENKMAL]


## [wo auf dem Weg, steht gerade, wie lange schon, Nummer des Halts]
func plan(vor := 0.0) -> Array:
	var t := fposmod(main.zeit() - vor, (GEHT + STEHT) * HALT.size())
	var i := int(t / (GEHT + STEHT))
	var u := fposmod(t, GEHT + STEHT)
	var a: float = HALT[posmod(i - 1, HALT.size())]
	return [lerpf(a, HALT[i], smoothstep(0.0, 1.0, u / GEHT)), u >= GEHT, u - GEHT, i]


func gast() -> Vector3:
	var h := Vector3.INF
	var am := 7.5
	for p in main.players_node.get_children():
		var l: Vector3 = node.global_transform.affine_inverse() * p.global_position
		var m := Vector2(l.x - chef.n.position.x, l.z - chef.n.position.z).length()
		if m < am:
			am = m
			h = l
	return h


func lauf(_delta: float) -> void:
	var p := plan()
	chef.n.position = pfad(p[0]) + Vector3(0, 0, 0.6)
	var ziel := gast()
	for i in gruppe.size():
		gruppe[i].n.position = pfad(plan(0.35 * (i + 1))[0]) + PLAETZE[i] * Vector3(1, 1, -1)
	if not p[1]:
		stopp = -1
		return
	var zu := ziel if ziel != Vector3.INF else Vector3(0.2, 0, -0.6)
	guck(chef, chef.n.position * 2.0 - zu if akt == "" and p[2] < 5.0 else zu)   # zeigt der Gruppe, was es gibt
	for f in gruppe:
		guck(f, zu)
	if akt == "foto":
		_foto()
		return
	if stopp != p[3] and p[2] > 0.4:
		stopp = p[3]
		var nr_ := int(main.zeit() / (GEHT + STEHT))
		if ziel == Vector3.INF:
			sag(chef, LANGWEILIG[nr_ % LANGWEILIG.size()], 4.0, "br_mann", 1.3)
		else:
			sag(chef, MENSCH[nr_ % MENSCH.size()], 4.5, "br_mann", 1.3)
			spaeter(5.0, func():
				if akt == "":
					var wer: Dictionary = gruppe[nr_ % gruppe.size()]
					sag(wer, FRAGEN[nr_ % FRAGEN.size()], 3.5, "br_kind", 1.1))


func _foto() -> void:
	var n := int(dat[1])
	for i in blitze.size():
		var u := fposmod(at - 1.3 - i * 0.37, 1.1)
		blitze[i].visible = at > 1.3 + i * 0.37 and at < 4.2 and u < 0.09
	for i in 6:
		if beim(1.3 + i * 0.37):
			ton("kamera", gruppe[i % 4].n.position, 0.0, 0.9 + 0.1 * i)
	if beim(4.6):
		var f: Dictionary = gruppe[n % gruppe.size()]
		sag(f, DANKE[n % DANKE.size()], 3.0, "br_kind")
		for g in gruppe:
			if g != f:
				g.tun = "jubel"
		ton("applaus", f.n.position, -6.0, 1.2)
		_zeigen()
		if n in [10, 20]:
			spaeter(3.2, func(): sag(chef, "Das Denkmal hat jetzt einen Hut! Endlich nimmt es jemand ernst." if n == 10 else "Jetzt fotografiert das Denkmal zurück! Alle lächeln!", 4.0, "br_mann", 1.3))
		if n in [DENKMAL, 10, 20]:
			pop(denkmal, 0.4, 0.8)
			main.confetti_at(wo(Vector3(2.0, 2.4, 0)))
			ton("fanfare", Vector3(2.0, 1.0, 0), -2.0)
	if at > 7.4:
		for g in gruppe:
			g.tun = ""
		akt = ""


func beginn() -> void:
	sag(chef, "Alle Kameras bereit? Und jetzt sagt: FISCH!", 3.0, "br_mann", 1.3)
	haltung(int(dat[0]), 4.4, _pose.bind(int(dat[1]) % 4))


func _pose(p: Node, t: float, art_: int) -> void:
	var w := sin(t * 9.0) * 0.12
	match art_:
		0:   # Muskeln zeigen
			p.arm_l.rotation = Vector3(0.3, 0, -1.9 + w)
			p.arm_r.rotation = Vector3(0.3, 0, 1.9 - w)
		1:   # wie eine Teekanne
			p.arm_l.rotation = Vector3(0, 0, -0.7)
			p.arm_r.rotation = Vector3(2.6, 0, 0.5 + w)
		2:   # Huhn
			p.arm_l.rotation = Vector3(0, 0, -1.0 + w * 4.0)
			p.arm_r.rotation = Vector3(0, 0, 1.0 - w * 4.0)
			p.head.rotation.x = w * 2.0
		3:   # Sieger
			p.arm_l.rotation = Vector3(2.9, 0, -0.4 + w)
			p.arm_r.rotation = Vector3(2.9, 0, 0.4 - w)


func tat(s: int, _i: int) -> void:
	var p := plan()
	if ruhe > 0.0 or not p[1] or p[2] > STEHT - 6.0:
		return
	merke("n", x("n") + 1)
	los("foto", [s, x("n")], 8.0)
	lohn([main._player(s)], "banane", 2, "Die Touristen werfen dir Trinkgeld zu. Und 2 Bananen, obwohl das verboten ist.")
	if x("n") == DENKMAL:
		main._send_team(0, "In Zone 1 steht jetzt ein goldenes Denkmal: der Mensch! Die Pinguine sind begeistert.")


func target(p: Vector3) -> Array:
	if drin == null or akt != "":
		return []
	var pl := plan()
	if not pl[1] or pl[2] > STEHT - 6.2 or main._flat(p).distance_to(chef.n.global_position) > 8.0:
		return []
	for f in [chef] + gruppe:
		if fk.schaut(f.n.global_position + Vector3(0, 0.7, 0), 6.5, 0.72):
			return ["reise", 0]
	return []


func prompt(_t: Array) -> String:
	return "[E] Für das Foto posieren"


func use(_t: Array) -> void:
	will(0)


## Der Weg gehört noch dazu, nicht nur der Platz daneben
func probe() -> Array:
	var f := []
	for i in 300:   # bis die Gruppe gerade steht
		ruhe = 0.0
		tat(1, 0)
		if x("n") > 0:
			break
		OS.delay_msec(50)
	if x("n") != 1:
		f.append("reise: kein Foto")
	tat(1, 0)
	if x("n") != 1:
		f.append("reise: zwei Fotos zugleich")
	durch("foto", [1, DENKMAL], 1.0)
	return f


func bilder() -> Array:
	var b := ["reise", Vector3(-1.0, 0, -13.0), Vector3(0, 0.5, -5.0), 0.45, Callable(), 0.0]
	b[4] = func():
		main.prog.get_or_add("fern", {})["reise"] = {"r": int(main.season), "e": 1, "n": 20}
		_zeigen()
		while not plan()[1] or plan()[2] > 4.0:
			await get_tree().process_frame
		b[1] = pfad(plan()[0] - 4.8) + Vector3(0, 0, -0.9)
		b[2] = pfad(plan()[0]) + Vector3(0, 0.5, 0.2)
		main._pose(wo(b[1]), wo(b[2]), 0.0)
		await get_tree().create_timer(1.6).timeout
	var c := ["reise_schild", Vector3(0.6, 0, -5.6), Vector3(0, 0, 0), 0.45, func(): _zeigen(), 0.0]
	return [b, c]
