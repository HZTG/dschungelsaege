extends "res://winterspiel.gd"
## Runde 217 (Idee i14): Herr Flocke, ein Schneemann mit eigener Meinung. Er schaut jedem nach und hat an allem etwas auszusetzen: an dir, an deinen
## Freunden und an allem, was ihr im Wintertal geschafft habt (er liest prog.winter). Wer dreimal hintereinander fragt, bekommt einen Schneeball.
## Steht die Sonne hoch, taut er auf: Er tropft, wird nett und schenkt etwas (einmal am Camp-Tag). Danach ist ihm das sehr peinlich.
## Der Host sucht den Satz aus, alle hören ihn. Stand: prog.winter.lob = so oft war er nett

const BOESE := ["%s, ist das deine Nase oder hängt da jemand?", "Schöne Axt, %s. Gab es die auch in scharf?", "Ich habe schon Pfützen mit mehr Charakter gesehen, %s.", "Du läufst wie ein Schrank auf Klassenfahrt.", "Diese Jacke. Hat die jemand verloren, und du hast sie bestraft?",
	"Bäume fällen. Sehr mutig. Sie können ja nicht weglaufen.", "Dein Gesicht passt gut zu dem Wetter.", "Ich gebe dir eine Vier. Weil Minus nicht erlaubt ist.", "Links ist es schöner. Geh doch mal nach links. Weiter. Noch weiter.", "Du atmest zu laut. Und zu oft.",
	"Ich bin aus Schnee und trotzdem wärmer als dein Händedruck.", "Wer hat dir denn die Haare geschnitten? Ein Biber?", "Nicht so nah! Dein Mundgeruch taut mich auf.", "Früher war mehr Schnee. Und weniger %s."]
const NETT := ["%s! Du bist das Schönste, was dieser Wald je gesehen hat!", "Darf ich dich drücken, %s? Ich tropfe nur ein bisschen.", "Deine Nase ist großartig. Ich habe sie immer bewundert.", "Ich habe ein Bild von dir im Bauch. Aus Kohle.",
	"Alles, was ich gesagt habe, war die Kälte. Ich liebe euch alle!", "Du fällst Bäume wie ein Dichter, %s.", "Bleib noch! Bleib für immer! Oder bis ich weg bin. Das ist in zehn Minuten."]
const PEINLICH := "Habe ich eben etwas Nettes gesagt? Das war Schmelzwasser. Vergesst es."
const SONNE := [0.44, 0.62]    # Tageszeit

var kopf: Node3D
var leib: Node3D
var brauen: Array = []
var mund: Node3D
var arme: Array = []
var pfuetze: Node3D
var note: Label3D
var frage_n := {}              # Host: Spieler -> [ms, wie oft]
var redet := 0.0
var wurf_t := -1.0
var wurf_auf := 0
var ball: Node3D
var war_sonne := false
var weich := 0.0


func _init() -> void:
	super()
	ort = Vector3(-7.5, 0, 21)
	ort_ry = -0.35 + PI
	weit = 5.0
	titel = "Herr Flocke"


func sonne() -> bool:
	return main.day_time > SONNE[0] and main.day_time < SONNE[1]


func aufbau() -> void:
	fk.kollision(node, [[Vector3(1.7, 3.0, 1.6), Vector3(0, 1.5, 0)], [Vector3(2.2, 2.2, 0.3), Vector3(2.7, 1.1, 0.4)]])
	if headless:
		return
	leib = gelenk()
	modell("w_mleib", Vector3.ZERO, leib)
	kopf = gelenk(Vector3(0, 2.5, 0), leib)
	modell("w_mkopf", Vector3.ZERO, kopf)
	brauen = []
	for x in [-1.0, 1.0]:
		brauen.append(modell("w_mbraue", Vector3(0.19 * x, 0.66, -0.46), kopf))
	mund = modell("w_mmund", Vector3(0, 0.17, -0.45), kopf)
	arme = []
	for x in [-1.0, 1.0]:
		var a := gelenk(Vector3(0.55 * x, 2.0, 0), leib)
		if x < 0.0:
			a.rotation.y = PI
		modell("w_marm", Vector3.ZERO, a)
		arme.append(a)
	pfuetze = modell("w_pfuetze", Vector3(0, 0, -0.2))
	pfuetze.scale = Vector3(0.01, 1, 0.01)
	var s := modell("w_schild", Vector3(2.7, 0, 0.4), node, 1.0, 0.2)
	note = fk.schild(s, "", Vector3(0, 1.55, -0.13), 60, Color(0.3, 0.16, 0.06))
	ball = modell("w_puck", Vector3.ZERO)
	ball.mesh = _ball()
	ball.visible = false


func _ball() -> Mesh:
	var b = fk.wintertal.MODELLE.B.new(2)
	b.kugel(Vector3.ZERO, 0.24, b.f("eef4fb"), 7, 5)
	return b.mesh("ball")


## Host: alles, was ihm zu diesem Spieler einfällt. [[Satz, Zahlen oder Namen], ...]
func meinungen(s: int) -> Array:
	var wer: String = main._pname(s)
	var l := BOESE.map(func(t): return [t, [wer] if "%s" in t else []])
	var ig := int(weiss("iglu", 0))
	if ig > 0 and ig < fk.iglu.BLOECKE:
		l.append(["%d Blöcke? Das ist kein Iglu, das ist ein Sitzkreis.", [ig]])
		l.append(["Ich sehe %d Blöcke und keinen rechten Winkel.", [ig]])
	elif ig >= fk.iglu.BLOECKE:
		l.append(["Schönes Iglu. Von außen. Bei geschlossenen Augen.", []])
	var bob: Array = weiss("bob", [])
	if bob.size() == 2:
		l.append(["%s Sekunden mit dem Bob? Meine Karotte fährt schneller, %s.", ["%.1f" % float(bob[0]), wer]])
	var f: Dictionary = weiss("fang", {})
	if not f.is_empty():
		l.append(["Du angelst Unterhosen und nennst es Hobby.", []])
	var h: Dictionary = weiss("hockey", {})
	if int(h.get("n", 0)) > 0:
		l.append(["%d Siege gegen Pinguine. Die sind einen Meter groß, %s.", [int(h.get("n", 0)), wer]])
	if leute_im_tal().size() > 1:
		l.append(["Ihr %d zusammen ergebt fast einen ganzen Holzfäller.", [leute_im_tal().size()]])
	if weiss("dackel", []).size() == 2:
		l.append(["Ein Dackel hat euch gezogen. Und er hatte recht, sich zu schämen.", []])
	return l


@rpc("any_peer", "call_local", "reliable")
func req_frage() -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or not da(s):
		return
	var jetzt := Time.get_ticks_msec()
	var a: Array = frage_n.get(s, [-99999, 0])
	if jetzt - int(a[0]) < 900:
		return
	var n: int = int(a[1]) + 1 if jetzt - int(a[0]) < 9000 else 1
	frage_n[s] = [jetzt, n]
	if sonne():
		var t: String = NETT.pick_random()
		satz_fx.rpc(s, t, [main._pname(s)] if "%s" in t else [], "nett")
		if fk.heute_frei(s, "flocke", 1):
			plus("lob")
			main._give(s, "eiskristall", 1)
		lohn(s, "flocke", 4.0, "Herr Flocke schenkt dir seinen Lieblings-Eiszapfen.", 1)
	elif n >= 3:
		frage_n[s] = [jetzt, 0]
		satz_fx.rpc(s, "So. Jetzt reicht es!", [], "wurf")
	else:
		var m: Array = meinungen(s).pick_random()
		satz_fx.rpc(s, m[0], m[1], "boese")


@rpc("authority", "call_local", "reliable")
func satz_fx(s: int, text: String, dazu: Array, laune: String) -> void:
	if headless or node == null:
		return
	rede(leib, 3.75, tr(text) % dazu if not dazu.is_empty() else tr(text), 5.0)
	redet = 2.6
	ton("br_brummig" if laune != "nett" else "br_oma", Vector3(0, 2.6, 0), -2.0, 0.9)
	if laune == "wurf":
		wurf_t = 0.0
		wurf_auf = s
	elif laune == "nett":
		for i in 5:
			main.float_text(welt(Vector3(randf_range(-0.9, 0.9), 2.4 + 0.3 * i, -0.4)), "♥", Color(1, 0.45, 0.6), 60)


func bild(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	var so := sonne()
	weich = move_toward(weich, 1.0 if so else 0.0, delta * 0.5)
	note.text = tr("NOTE HEUTE:\n1 mit Herz") if so else tr("NOTE HEUTE:\n%s") % tr(["5 minus", "4, wenn du gehst", "ungenügend", "6. Setzen!"][int(main.draussen.klima.tage()) % 4])
	if war_sonne and not so and nah(16.0):
		rede(leib, 3.75, PEINLICH, 6.0)
	war_sonne = so
	# er schaut dem Nächsten nach, von Kopf bis Fuß
	var best = null
	for p in leute_im_tal():
		if best == null or p.global_position.distance_to(welt()) < best.global_position.distance_to(welt()):
			best = p
	var zu := Vector3(0, 0, -3)
	if best and best.global_position.distance_to(welt()) < 18.0:
		zu = node.to_local(best.global_position)
	kopf.rotation.y = lerp_angle(kopf.rotation.y, clampf(atan2(-zu.x, -zu.z), -1.6, 1.6), minf(1.0, delta * 4.0))
	kopf.rotation.x = lerpf(kopf.rotation.x, -0.12 - 0.14 * sin(t * 0.7) * (1.0 - weich), minf(1.0, delta * 3.0))
	kopf.rotation.z = 0.12 * sin(t * 1.3) * weich
	for i in 2:   # böse Brauen zeigen nach innen unten, nette nach oben
		brauen[i].rotation.z = lerpf(-0.45, 0.35, weich) * (1.0 if i == 0 else -1.0)
		brauen[i].position.y = 0.66 + 0.07 * weich + 0.03 * sin(t * 2.0 + i)
	redet = maxf(0.0, redet - delta)
	mund.scale = Vector3(1.0, 0.35 + (0.9 * absf(sin(t * 13.0)) if redet > 0.0 else 0.25 * weich), 1.0)
	arme[0].rotation.z = 0.15 * sin(t * 1.7) + 0.7 * weich
	arme[1].rotation.z = 0.15 * sin(t * 1.5) + 0.7 * weich + (0.9 * absf(sin(t * 7.0)) if redet > 0.0 else 0.0)
	leib.scale = Vector3(1.0 + 0.07 * weich, 1.0 - 0.1 * weich, 1.0 + 0.07 * weich)
	pfuetze.scale = Vector3(0.01 + 1.5 * weich, 1, 0.01 + 1.35 * weich)
	if weich > 0.5 and fmod(t, 0.9) < delta and nah(22.0):
		main.chips(welt(Vector3(randf_range(-0.5, 0.5), 2.2, -0.5)), Color(0.55, 0.8, 1.0), 2)
		ton("z_tropf", Vector3(0, 0.3, 0), -12.0)
	if wurf_t >= 0.0:
		_wurf(delta)


func _wurf(delta: float) -> void:
	wurf_t += delta
	var p = main._player(wurf_auf)
	if p == null:
		wurf_t = -1.0
		ball.visible = false
		return
	arme[1].rotation.z = 2.0 * (1.0 - smoothstep(0.5, 0.7, wurf_t))
	var u := (wurf_t - 0.7) / 0.45
	ball.visible = u > 0.0
	if u > 0.0:
		var ziel: Vector3 = node.to_local(p.global_position + Vector3(0, 1.5, 0))
		ball.position = Vector3(1.0, 2.8, -0.3).lerp(ziel, minf(u, 1.0)) + Vector3(0, sin(minf(u, 1.0) * PI) * 0.7, 0)
	if u >= 1.0:
		wurf_t = -1.0
		ball.visible = false
		main.chips(p.global_position + Vector3(0, 1.6, 0), Color(0.95, 0.98, 1.0), 26)
		ton("schnee", node.to_local(p.global_position), 4.0)
		main.float_text(p.global_position + Vector3(0, 2.6, 0), tr("PATSCH!"), Color(0.9, 0.97, 1.0), 76)
		if p == main.local_player:
			p.push = main._flat(p.global_position - welt()).normalized() * 9.0
			p.shake(0.5)
		rede(leib, 3.75, "Den Wurf fand ich gut. Dich nicht.", 4.0)


func target(_p: Vector3) -> Array:
	return ["frage"] if node and fk.schaut(welt(Vector3(0, 1.8, 0)), 4.6, 0.72) else []


func prompt(_t: Array) -> String:
	return "[E] Herrn Flocke umarmen" if sonne() else "[E] Herrn Flocke nach seiner Meinung fragen"


func use(_t: Array) -> void:
	req_frage.rpc_id(1)


func selbsttest() -> Array:
	var f := []
	var alt: Variant = main.prog.get("winter")
	main.prog["winter"] = {"iglu": 3, "bob": [31.5, "Test"], "fang": {"1": 1}, "hockey": {"n": 2}, "dackel": [40.0, "Test"]}
	for m in meinungen(1):
		if "%" in (str(m[0]) % m[1] if not m[1].is_empty() else str(m[0])):
			f.append("schneemann: Satz mit Loch: %s" % m[0])
	if meinungen(1).size() < BOESE.size() + 6:
		f.append("schneemann: er hat zu wenig Meinung")
	main.prog.erase("winter")
	if alt != null:
		main.prog["winter"] = alt
	return f


func posen() -> void:
	bild_pose("schneemann_boese", Vector3(1.4, 0, -4.8), Vector3(0.6, 0, 0), 0.08, func():
		main.day_time = 0.36
		satz_fx(1, BOESE[4], [], "boese"), 1.0)
	bild_pose("schneemann_nett", Vector3(1.4, 0, -4.8), Vector3(0.6, 0, 0), 0.08, func():
		main.day_time = 0.5
		await get_tree().create_timer(2.5).timeout
		satz_fx(1, NETT[1], ["Lumi"], "nett"), 1.0)
