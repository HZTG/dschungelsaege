extends "res://fern216.gd"
## Update 216, Zone 2: ein Baum schreibt Briefe. Bertold hat einen Briefkasten, jeden Tag drei neue Beschwerden über seine Nachbarn: Busch Bodo, Stumpf
## Stefan und Fass Frida. Man liest den Brief vor und gibt dem Nachbarn einen Klaps. Der verteidigt sich, und Bertold ist zufrieden. Bis morgen.
## Stand: prog.fern.brief {n: erledigte Briefe, t: Tag, h: heute erledigt, o: offener Brief + 1}

const PLATZ := AABB(Vector3(-4.6, 0, -3.2), Vector3(9.2, 8.0, 6.0))
const BAUM := Vector3(0, 0, 0.9)
const KASTEN := Vector3(1.5, 0, -1.4)
const NACHBAR := [Vector3(-3.4, 0, -0.9), Vector3(3.6, 0, 0.6), Vector3(-2.6, 0, 1.9)]
const AM_TAG := 3
## [Nachbar, Brief, Antwort vom Nachbarn]
const BRIEFE := [
	[0, "Lieber Holzfäller, der Busch raschelt nachts. Absichtlich! Bitte klopf ihm auf die Blätter. Dein Bertold", "Ich raschle nicht. Ich applaudiere. Mir selbst!"],
	[1, "Lieber Holzfäller, der Stumpf behauptet, er war mal größer als ich. Sag ihm, das zählt nicht mehr.", "Doch, das zählt! Ich war HUNDERT Meter! Fast. Drei."],
	[2, "Lieber Holzfäller, das Fass gluckert unanständig. Ich bin ein feiner Baum. Tu etwas!", "Das war kein Gluckern. Das war ein Gedicht. Gluck!"],
	[0, "Lieber Holzfäller, der Busch hat einen Vogel. Einen MEINER Vögel! Ich will ihn zurück.", "Der Vogel ist freiwillig hier. Ich habe Beeren!"],
	[1, "Lieber Holzfäller, der Stumpf lässt jeden auf sich sitzen. Hat er denn gar keinen Stolz?", "Sitzen ist mein Beruf. Setz dich! Fünf Sterne!"],
	[2, "Lieber Holzfäller, im Fass wohnt eine Kröte und singt. Falsch. Sehr falsch. Seit Montag.", "Sie singt nicht falsch. Sie singt mutig!"],
	[0, "Lieber Holzfäller, der Busch sagt immer Buh. Ich habe schon drei Zapfen verloren vor Schreck.", "BUH! Hihi. Entschuldigung. BUH!"],
	[1, "Lieber Holzfäller, der Stumpf zählt laut seine Ringe. Er kommt nur bis acht und fängt wieder an.", "Acht ... neun ... Mensch! Jetzt muss ich von vorn anfangen."],
	[2, "Lieber Holzfäller, das Fass rollt nachts an mir vorbei. Und es pfeift dabei! Rücksichtslos.", "Ich jogge. Das ist gesund. Solltest du auch mal versuchen!"]]
const DANKE := ["Endlich! Ordnung! Du bist der Beste. Fast so gut wie ich.", "Hach, das tut gut. Ich fühle mich gleich zwei Ringe jünger.", "Danke! Ich schreibe dir morgen wieder. Mir fällt bestimmt etwas ein."]

var baum: Node3D
var krone: Node3D
var mund: Node3D
var arm_: Node3D
var klappe: Node3D
var leute_: Array = []
var red := 0.0


func _init() -> void:
	_neu("brief", 2, 5.0, "Bertold schreibt Briefe", "Lumi: Ein Baum mit Briefkasten! Und der Kasten ist voll. Da hat wohl jemand viel zu meckern.", "brief")


func heute() -> int:
	return x("h") if x("t") == tag() + 1 else 0


func aufbau() -> void:
	baum = gelenk(BAUM)
	aus(GO, "StrStamm1", Vector3.ZERO, baum, 0.85)
	krone = gelenk(Vector3(0, 4.4, 0), baum)
	aus(GO, "StrKrone0", Vector3.ZERO, krone, 0.85)
	for s in [-1.0, 1.0]:
		aus(GO, "StrAuge", Vector3(s * 0.3, 2.95, -0.68), baum, 0.9)
		aus(GO, "StrPupille", Vector3(s * 0.3, 2.95, -0.68), baum, 0.9)
		aus(GO, "StrBraue", Vector3(s * 0.3, 3.32, -0.7), baum, 0.95).rotation.z = -s * 0.35
	mund = aus(GO, "StrMund", Vector3(0, 1.85, -0.8), baum, 0.8)
	aus(GO, "StrMundZu", Vector3(0, 2.2, -0.8), baum, 0.9)
	arm_ = gelenk(Vector3(-0.7, 2.6, -0.3), baum)
	arm_.rotation.y = PI
	aus(GO, "StrArm0", Vector3.ZERO, arm_, 0.65)
	saeule(0.95, 4.0, BAUM)
	fern("Postkasten", KASTEN)
	klappe = aus(GO, "HwBrief", KASTEN + Vector3(0, 1.4, -0.1), null, 0.7)
	saeule(0.45, 1.2, KASTEN)
	leute_ = [aus(GW, "VBusch", NACHBAR[0]), aus(GW, "VStumpf", NACHBAR[1]), aus(GW, "Fass", NACHBAR[2])]
	for i in 3:
		aus(GW, "VAugen", [Vector3(0, 0.62, -0.78), Vector3(0, 0.45, -1.0), Vector3(0, 0.85, -0.5)][i], leute_[i], 1.1)
		saeule(0.6, 0.8, NACHBAR[i])


func tat(s: int, i: int) -> void:
	if x("t") != tag() + 1:
		merke("h", 0)
		merke("o", 0)
		merke("t", tag() + 1)
	if i == 9 and bei(s, KASTEN, 4.0):
		if heute() >= AM_TAG:
			melde("leer")
			return
		if x("o") == 0:
			merke("o", 1 + x("n") % BRIEFE.size())
		melde("brief", [x("o") - 1])
	elif i >= 0 and i < 3 and x("o") > 0 and bei(s, NACHBAR[i], 4.0):
		var b := x("o") - 1
		if BRIEFE[b][0] != i:
			melde("falsch", [i])
			return
		merke("o", 0)
		merke("n", x("n") + 1)
		merke("h", heute() + 1)
		melde("klaps", [b, x("n") % 3, heute()])
		if heute() >= AM_TAG:
			lohn(leute(12.0), "kokos", 2, "Bertold bedankt sich. Er hat dir Porto in Kokosnüssen beigelegt.")
		if x("n") == BRIEFE.size():
			main._send_team(0, "Ihr habt alle neun Beschwerden von Bertold erledigt. Er denkt sich jetzt schlimmere aus.")


func bild(delta: float) -> void:
	red = maxf(0.0, red - delta)
	mund.scale.y = 0.8 * (0.35 + 0.65 * absf(sin(uhr * 11.0))) if red > 0.0 else 0.08
	krone.rotation.z = 0.03 * sin(uhr * 1.4) + 0.05 * sin(uhr * 14.0) * minf(1.0, red)
	arm_.rotation.z = lerpf(arm_.rotation.z, (0.5 + 0.3 * sin(uhr * 9.0)) if red > 0.0 else -0.8, minf(1.0, delta * 6.0))
	klappe.visible = heute() < AM_TAG
	klappe.position.y = KASTEN.y + 1.45 + 0.06 * sin(uhr * 3.0)
	klappe.rotation.z = 0.1 * sin(uhr * 4.0)
	for i in 3:
		leute_[i].rotation.z = 0.02 * sin(uhr * (1.3 + 0.3 * i)) + (0.05 * sin(uhr * 12.0) if x("o") > 0 and BRIEFE[(x("o") - 1) % BRIEFE.size()][0] == i else 0.0)


func fx(was: String, d: Array) -> void:
	match was:
		"brief":
			var b: Array = BRIEFE[int(d[0]) % BRIEFE.size()]
			ton("papier", KASTEN, 2.0)
			ton("klack", KASTEN, 0.0, 1.4)
			var br := aus(GO, "HwBrief", KASTEN + Vector3(0, 1.4, -0.3), null, 0.4)
			var tw := br.create_tween()
			tw.tween_property(br, "position", KASTEN + Vector3(-0.6, 2.4, -1.6), 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(br, "scale", Vector3.ONE * 1.5, 0.6)
			tw.tween_interval(6.0)
			tw.tween_property(br, "scale", Vector3.ONE * 0.01, 0.3)
			tw.tween_callback(br.queue_free)
			sagen(b[1], KASTEN + Vector3(-0.8, 3.1, -1.4), 8.0)
			red = 7.0
			ton("grunz", BAUM + Vector3(0, 2, 0), -2.0, 0.6)
		"leer":
			sagen("Für heute ist alles gesagt. Morgen ärgere ich mich weiter.", BAUM + Vector3(0, 4.4, -1.4), 3.5)
			red = 2.5
			ton("grunz", BAUM + Vector3(0, 2, 0), -2.0, 0.6)
		"falsch":
			pop(leute_[int(d[0]) % 3], 0.2)
			ton("ausruf", NACHBAR[int(d[0]) % 3], -2.0)
			sagen("He! Ich war das nicht! Lies noch mal!", NACHBAR[int(d[0]) % 3] + Vector3(0, 2.0, 0), 2.6)
		"klaps":
			var b2: Array = BRIEFE[int(d[0]) % BRIEFE.size()]
			var o: Vector3 = NACHBAR[b2[0]]
			pop(leute_[b2[0]], 0.35, 0.8)
			ton("klatsch", o, 2.0)
			ton(["raschel", "holzblock", "blubber"][b2[0]], o, 0.0)
			spritz(o + Vector3(0, 0.9, 0), [Color(0.35, 0.66, 0.3), Color(0.6, 0.42, 0.24), Color(0.4, 0.7, 0.9)][b2[0]], 18)
			sagen(b2[2], o + Vector3(0, 2.0, 0), 3.4)
			spaeter(3.6, func():
				red = 3.0
				sagen(DANKE[int(d[1]) % DANKE.size()], BAUM + Vector3(0, 4.4, -1.4), 3.6)
				ton("grunz", BAUM + Vector3(0, 2, 0), -2.0, 0.75)
				if int(d[2]) >= AM_TAG:
					ton("fanfare", BAUM, -4.0)
					main.confetti_at(wo(BAUM + Vector3(0, 5.0, -1.0))))


func target(p: Vector3) -> Array:
	if drin == null or main._flat(p).distance_to(node.position) > 7.5:
		return []
	if fk.schaut(wo(KASTEN + Vector3(0, 1.0, 0)), 3.2, 0.85):
		return ["brief", 9]
	if x("o") > 0 and x("t") == tag() + 1:
		for i in 3:
			if fk.schaut(wo(NACHBAR[i] + Vector3(0, 0.7, 0)), 3.2, 0.82):
				return ["brief", i]
	return []


func prompt(t: Array) -> String:
	return "[E] Den Brief lesen" if t[1] == 9 else ["[E] Dem Busch einen Klaps geben", "[E] Dem Stumpf einen Klaps geben", "[E] Dem Fass einen Klaps geben"][t[1]]


func use(t: Array) -> void:
	will(int(t[1]))


func probe() -> Array:
	var f := []
	for i in 4:
		main.local_player.global_position = wo(KASTEN + Vector3(0, 0.2, -1.2))
		tat(1, 9)
		var b := x("o") - 1
		if i < 3 and b < 0:
			f.append("brief: kein Brief %d" % i)
			break
		if i < 3:
			var n: int = BRIEFE[b][0]
			main.local_player.global_position = wo(NACHBAR[(n + 1) % 3] + Vector3(0, 0.2, -1.0))
			tat(1, (n + 1) % 3)
			main.local_player.global_position = wo(NACHBAR[n] + Vector3(0, 0.2, -1.0))
			tat(1, n)
		bild(0.1)
	if heute() != 3 or x("n") != 3 or fk.heute_n(1, "fern_brief") != 1:
		f.append("brief: %s" % [main.prog.fern.brief])
	return f


func bilder() -> Array:
	return [["brief", Vector3(0.4, 0, -8.0), Vector3(0, 0, 0), 0.45, func():
		fx("brief", [0])
		await get_tree().create_timer(1.6).timeout, 0.15]]
