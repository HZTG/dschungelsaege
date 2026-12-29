extends "res://kurspiel.gd"
## Runde 219 (Idee i35): Professor Uhu weiß wirklich alles. Es will nur niemand hören: Bei seinen Vorträgen setzen die Zuhörer Ohrenschützer auf und
## schleichen davon. Wer bleibt, muss an den richtigen Stellen nicken: Stimmt der Satz, dann nicken. Erzählt er Quatsch, dann still halten.
## Nach drei guten Antworten verrät er, wo etwas liegt, das ihr noch nicht gefunden habt. Bis zu vier hören zusammen zu.
## Der Host zählt. d = [Saat, Satz-Nummer]. Stand: prog.kur.eule {Name: wie oft durchgehalten}

const SATZ_S := 7.4
const FRAGE_AB := 3.4          # ab da darf man nicken
const BRAUCHT := 3
const HOECHST := 10
const WAHR := ["Honig wird nie schlecht. Man kann tausend Jahre alten Honig essen.", "Ein Faultier klettert nur einmal in der Woche vom Baum. Es muss aufs Klo.", "Tintenfische haben drei Herzen.", "Wombats machen Würfel. Du weißt schon, was für Würfel.", "Flamingos werden rosa vom Essen. Die Krebse sind schuld.",
	"Ein Specht hat eine so lange Zunge, dass sie um seinen Kopf herumpasst.", "Die Banane ist eine Beere. Die Erdbeere nicht.", "Kühe haben beste Freundinnen.", "Seeotter halten im Schlaf Händchen, damit keiner wegtreibt.", "Schnecken können drei Jahre lang schlafen.",
	"Ein Baum hat unter der Erde fast so viel wie oben.", "Bäume warnen sich gegenseitig, wenn Käfer kommen.", "Pinguine schenken ihrer Liebsten einen Stein.", "Eine Eule kann den Kopf fast einmal ganz herumdrehen. Schau.", "Nilpferde schwitzen rosa. Sag es ihr bitte nicht.",
	"Ameisen schlafen auch. Etwa zweihundertmal am Tag, immer ganz kurz.", "Es gibt mehr Bäume auf der Erde als Sterne in der Milchstraße.", "Ein Blitz ist heißer als die Sonne außen."]
const QUATSCH := ["Steine sind schlafende Kartoffeln.", "Der Mond wird jeden Montag geputzt.", "Fische können pfeifen, wenn keiner hinschaut.", "Wer rückwärts läuft, wird jünger.", "Wolken schmecken nach Pfefferminz.", "Bärte wachsen nur, wenn man sich ärgert.", "Regenwürmer sind Spaghetti mit Ausbildung.", "Wer eine Axt streichelt, bekommt eine zweite geschenkt.", "Holz fällt nach oben, wenn man es nett fragt."]
const GUT := ["Korrekt! Man hört mir zu! Man HÖRT mir ZU!", "Richtig. Ich bin gerührt. Ich wusste es natürlich.", "Ausgezeichnet. Notiert, in Schönschrift."]
const REIN := ["REINGELEGT! Das war Quatsch! Hören Sie überhaupt zu?", "Sie nicken ja alles ab! Das war gelogen!"]
const PENNT := ["Sie da! Nicht schlafen! Das hat gestimmt!", "Hallo?! Hier vorne spielt die Wahrheit!"]
const BRAV := ["Sehr gut. Das war Unsinn, und Sie haben es gemerkt.", "Nicht genickt. Ein kluger Kopf mit Bart."]
const UNGEFRAGT := ["Wussten Sie schon? Nein. Sie wussten nicht.", "Es heißt nicht Axt. Es heißt Beil mit Ehrgeiz. Oder umgekehrt. Ich weiß es.", "Technisch gesehen stehen Sie falsch.", "Fragen Sie mich etwas! Irgendwas! Bitte!"]

var eule := {}
var gaeste: Array = []
var tafel_: Label3D
var punkte := {}               # alle: Spieler -> gute Antworten
var genickt := {}              # Host: Spieler, die beim jetzigen Satz genickt haben
var ich_genickt := false
var nick_t := 0.0
var satz_t := 5.0
var schau_t := 0.0
var geheim := Vector3.INF      # dorthin zeigen die Pfeile, sobald man wieder im Wald ist


func _init() -> void:
	super()
	ort = Vector3(-28, 0, -5)
	ort_ry = -PI * 0.5
	weit = 9.0
	titel = "Vortrag von Professor Uhu"


## Welcher Satz kommt? [Text, stimmt er]. Kein Satz zweimal im selben Vortrag
static func satz(saat: int, n: int) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = saat
	var w := range(WAHR.size())
	var q := range(QUATSCH.size())
	for l in [w, q]:
		for i in range(l.size() - 1, 0, -1):
			var j := r.randi() % (i + 1)
			var x = l[i]
			l[i] = l[j]
			l[j] = x
	var nw := 0
	var nq := 0
	for i in n + 1:
		var echt := r.randf() < 0.62 or i == 0   # der erste stimmt immer, damit man das Nicken lernt
		if i == n:
			return [WAHR[w[nw % w.size()]], true] if echt else [QUATSCH[q[nq % q.size()]], false]
		if echt:
			nw += 1
		else:
			nq += 1
	return []


func aufbau() -> void:
	modell("k_podest", Vector3(0, 0, 2.6))
	modell("k_pult", Vector3(0, 0.62, 2.0))
	modell("k_buch", Vector3(0, 1.88, 1.98), node, 1.0).rotation.x = 0.25
	modell("k_wandtafel", Vector3(0, 0, 4.9))
	var l: Label3D = fk.schild(node, tr("HEUTE:\nAlles, was ich weiß\n(Teil 1 von 9000)"), Vector3(0, 2.05, 4.81), 74, Color(0.93, 0.96, 0.9))
	l.width = 700.0
	for z in [-1.4, -3.0]:
		modell("k_bank", Vector3(0, 0, z), node, 1.25)
	fk.kollision(node, [[Vector3(2.9, 0.62, 2.9), Vector3(0, 0.31, 2.6)], [Vector3(1.0, 1.9, 0.7), Vector3(0, 0.95, 2.0)], [Vector3(3.6, 3.0, 0.3), Vector3(0, 1.5, 4.9)]])
	tafel_ = tafel_schild(Vector3(3.6, 0, 0.4), -0.5)
	_schild()
	gaeste = []
	if headless:
		return
	eule = tier("eule", Vector3(0, 0.62, 3.05), 0.0, 1.25)
	for g in [["affe", Vector3(-1.2, 0.0, -3.0)], ["pingu", Vector3(1.2, 0.52, -3.0)], ["frosch", Vector3(1.3, 0.5, -1.4)]]:
		var f: Dictionary
		match g[0]:
			"affe": f = affe(g[1] + Vector3(0, 0.12, 0), PI)
			"pingu": f = pingu(g[1], PI, 1.0)
			"frosch": f = tier("frosch", g[1], PI, 1.0)
		f["platz"] = f.n.position
		f["ohren"] = modell("k_ohren", {"affe": Vector3(0, 0.1, 0), "pingu": Vector3(0, 0.12, 0), "frosch": Vector3(0, 0.15, 0)}[g[0]], f.kopf, {"affe": 1.0, "pingu": 0.85, "frosch": 1.25}[g[0]])
		f.ohren.visible = false
		gaeste.append(f)


func _schild() -> void:
	if tafel_:
		var b: Dictionary = weiss("eule", {})
		var wer := ""
		for n in b:
			if wer == "" or int(b[n]) > int(b[wer]):
				wer = n
		tafel_.text = tr("PROF. DR. DR. UHU\nweiß alles.\nZuhörer bisher: %d") % b.size() if wer == "" else tr("PROF. DR. DR. UHU\nBester Zuhörer:\n%s, %d Mal") % [wer, int(b[wer])]


# ---------------------------------------------------------------- Host

func los() -> void:
	punkte = {}
	genickt = {}
	setze("rede", spieler, [randi() % 100000, 0])


func host(_delta: float) -> void:
	if phase == "ende":
		if uhr > 6.0:
			setze("", [], [])
		return
	if uhr < SATZ_S:
		return
	var echt: bool = satz(int(d[0]), int(d[1]))[1]
	var gut := []
	var schlecht := []
	for s in spieler:
		if genickt.has(s) == echt:
			punkte[s] = int(punkte.get(s, 0)) + 1
			gut.append(s)
		else:
			schlecht.append(s)
	genickt = {}
	urteil_fx.rpc(gut, schlecht, echt, punkte)
	var fertig := spieler.filter(func(s): return int(punkte.get(s, 0)) >= BRAUCHT)
	if fertig.size() == spieler.size() or int(d[1]) >= HOECHST:
		for s in fertig:
			_verraten(s)
		setze("ende", spieler, d + [fertig.size()])
	else:
		setze("rede", spieler, [d[0], int(d[1]) + 1])


func _verraten(s: int) -> void:
	var b: Dictionary = weiss("eule", {}).duplicate()
	var nm: String = main._pname(s)
	b[nm] = int(b.get(nm, 0)) + 1
	merken("eule", b)
	lohn(s, "eule", 3.0, "Du hast Professor Uhu bis zum Ende zugehört. Das hat noch keiner geschafft.", 2)
	geheim_fx.rpc_id(s)


@rpc("any_peer", "call_local", "reliable")
func req_nick() -> void:
	var s: int = main._sender()
	if multiplayer.is_server() and phase == "rede" and s in spieler and uhr > FRAGE_AB - 1.0:
		genickt[s] = true
		nick_fx.rpc(s)


@rpc("authority", "call_local", "reliable")
func nick_fx(s: int) -> void:
	var p = main._player(s)
	if p and not headless:
		p.set_meta("nick", Time.get_ticks_msec())
		ton("pop", hier(p.global_position) + Vector3(0, 1.6, 0), -8.0, 0.8)


# ---------------------------------------------------------------- Alle

@rpc("authority", "call_local", "reliable")
func urteil_fx(gut: Array, schlecht: Array, echt: bool, p: Dictionary) -> void:
	punkte = p
	if headless or node == null:
		return
	if ich_id() in gut:
		main.float_text(main.local_player.global_position + Vector3(0, 2.3, 0), tr("%d von %d") % [int(p.get(ich_id(), 0)), BRAUCHT], GOLD, 76)
		main.play_sfx("perfekt", null, -6.0)
	elif ich_id() in schlecht:
		main.float_text(main.local_player.global_position + Vector3(0, 2.3, 0), tr("Falsch!"), Color(1, 0.5, 0.4), 76)
		main.play_sfx("schief", null, -6.0)
		main.local_player.shake(0.2)
	if not schlecht.is_empty():
		ton("bumm", Vector3(0, 1.8, 2.2), -2.0, 1.5)
		schau_t = 1.4
	rede(eule, 2.1, (PENNT if echt else REIN).pick_random() if not schlecht.is_empty() else (GUT if echt else BRAV).pick_random(), 2.6)


## Nur wer durchgehalten hat: der erste Ort, der noch fehlt
@rpc("authority", "call_local", "reliable")
func geheim_fx() -> void:
	if headless:
		return
	var wand: Node = fk.entdeckerwand
	var l: Array = wand.liste(0)
	for x in l:
		if not x[4] and int(x[3]) <= int(main.unlocked_zone):
			var o: Vector3 = wand.wo_ist(x[0])
			if o != Vector3.INF and absf(o.y) < 20.0:
				geheim = o
				main.show_banner("DAS GEHEIMNIS DER EULE", tr("Zone %d. %s Im Wald zeigen dir Pfeile am Boden den Weg.") % [int(x[3]), tr(str(x[5]))])
				return
	main.show_banner("DIE EULE SCHWEIGT", "Ihr habt schon alles gefunden, was offen ist. Das macht sie ganz nervös.")


func _process(delta: float) -> void:
	super(delta)
	if geheim != Vector3.INF and main.local_player and not talort().innen(main.local_player.global_position) and main.overlay_kind == "":
		fk.wegvogel.zeig(geheim)
		main.notify_local("Professor Uhu hatte recht. Folge den Pfeilen am Boden!")
		geheim = Vector3.INF


func neu(war: String) -> void:
	ich_genickt = false
	_schild()
	if node == null or headless:
		return
	if phase == "rede":
		if war == "warte":
			punkte = {}
			if bin_dabei():
				var i := spieler.find(ich_id())
				hinstellen(Vector3([-0.7, 0.4, -1.6, -0.1][i % 4], 0.0, [-0.4, -0.4, -4.0, -4.0][i % 4]), Vector3(0, 0, 3))
				main.notify_local("Stimmt der Satz? Dann nicke. Ist es Quatsch? Dann halte still!")
		rede(eule, 2.1, satz(int(d[0]), int(d[1]))[0], SATZ_S - 0.4)
		ton("huhu", Vector3(0, 2, 3), -2.0, 1.1)
	elif phase == "ende":
		rede(eule, 2.1, "Und das war erst Teil eins! Bleiben Sie doch ... Hallo? Wo sind denn alle?", 5.5)
		ton("applaus", Vector3(0, 1, -2), -10.0)
	if phase == "":
		for s in main.players_node.get_children():
			s.remove_meta("nick")


func bild(delta: float) -> void:
	if phase == "" and not nah(40.0):
		return
	var t := Time.get_ticks_msec() * 0.001
	schau_t = maxf(0.0, schau_t - delta)
	var redet := phase == "rede"
	eule.kopf.rotation = Vector3(0.06 * sin(t * 9.0) * float(redet), (2.9 if fmod(t, 17.0) < 1.6 else 0.35 * sin(t * 0.8)), 0.1 * sin(t * 1.7))
	eule.arm_l.rotation.x = 0.0
	eule.arm_r.rotation.x = (2.6 + 0.3 * sin(t * 7.0)) if redet and fmod(uhr, 3.0) < 1.6 or schau_t > 0.0 else 0.0
	eule.k.position.y = 0.05 * absf(sin(t * 5.0)) * float(redet) + 0.1 * absf(sin(t * 20.0)) * float(schau_t > 0.0)
	var weit_ := int(d[1]) if phase == "rede" and d.size() > 1 else 0
	for i in gaeste.size():   # erst Ohrenschützer, dann auf Zehenspitzen davon
		var g: Dictionary = gaeste[i]
		var geht := phase in ["rede", "ende"] and weit_ > 1 + i or phase == "ende"
		g.ohren.visible = redet and weit_ >= 1 or geht
		var ziel: Vector3 = Vector3(5.5 + 1.2 * i, 0.0, -5.0 - i) if geht else g.platz
		var war: Vector3 = g.n.position
		g.n.position = war.move_toward(ziel, delta * 1.1)
		var laeuft := war.distance_to(ziel) > 0.05
		if laeuft:
			var ri := ziel - war
			g.n.rotation.y = lerp_angle(g.n.rotation.y, atan2(-ri.x, -ri.z), minf(1.0, delta * 6.0))
			g.n.position.y = lerpf(ziel.y, war.y, 0.9) + 0.06 * absf(sin(t * 7.0))
		else:
			g.n.rotation.y = lerp_angle(g.n.rotation.y, PI, minf(1.0, delta * 4.0))
		if g.art == "pingu":
			g.n.bewegen(delta, 1.1 if laeuft else 0.0, "schlaf" if redet and not laeuft else "")
		else:
			g.kopf.rotation.x = 0.0 if laeuft or not redet else -0.45 + 0.1 * sin(t * 1.2 + i)
			for b in ["bein_l", "bein_r"]:
				g[b].rotation.x = (0.6 * sin(t * 7.0 + (PI if b == "bein_r" else 0.0))) if laeuft else 1.35
	for s in spieler:
		var p = main._player(s)
		if p and p.head:
			var u: float = (Time.get_ticks_msec() - int(p.get_meta("nick", -9999))) / 600.0
			if u < 1.0:
				p.head.rotation.x = -0.5 * absf(sin(u * TAU))
	satz_t -= delta
	if satz_t < 0.0:
		satz_t = randf_range(13.0, 20.0)
		if phase == "" and nah(10.0):
			rede(eule, 2.1, _ueber_dich() if randf() < 0.5 else UNGEFRAGT.pick_random(), 5.5)
	tafel(bin_dabei() and phase in ["warte", "rede"], 640.0, 128.0)


## Er weiß wirklich alles
func _ueber_dich() -> String:
	var st: Dictionary = main.stats.get(fk.ich(), {})
	var z := [tr("Sie haben %d Bäume gefällt. Einer hieß Günther.") % int(st.get("baeume", 0)),
		tr("Ihr habt %s Geld. Der Waschbär weiß das auch.") % main.fmt(main.money),
		tr("Heute ist Tag %d in Ihrem Camp. Gewaschen haben Sie sich an deutlich weniger.") % (main.draussen.klima.tage() + 1)]
	return z.pick_random()


# ---------------------------------------------------------------- Taste

func taste() -> String:
	return "Nicken!" if phase == "rede" and bin_dabei() and node and not ich_genickt and uhr > FRAGE_AB else ""


func druck(an: bool) -> void:
	if an and not ich_genickt:
		ich_genickt = true
		req_nick.rpc_id(1)


func malen(c: Control, g: Vector2) -> void:
	brett(c, Rect2(Vector2.ZERO, g))
	if phase == "warte":
		schrift(c, tr("Gleich beginnt der Vortrag. %d dabei") % spieler.size(), Vector2(0, 54), 27, GOLD, g.x, MITTIG)
		schrift(c, tr("Die anderen suchen schon ihre Ohrenschützer."), Vector2(0, 94), 21, CREME, g.x, MITTIG)
		return
	var n := int(punkte.get(ich_id(), 0))
	var z := tr("Hör gut zu ...")
	if uhr > FRAGE_AB:
		z = tr("Du nickst ganz wichtig.") if ich_genickt else tr("Stimmt das? Dann NICKEN! Quatsch? Dann still!")
	if n >= BRAUCHT:
		z = tr("Du hast es geschafft. Warte auf die anderen.")
	schrift(c, z, Vector2(0, 44), 25, GOLD, g.x, MITTIG)
	for i in BRAUCHT:
		c.draw_circle(Vector2(g.x * 0.5 + (i - 1) * 46.0, 72), 13.0, Color(0.45, 0.85, 0.4) if i < n else Color(0.4, 0.3, 0.2))
	var u := clampf(uhr / SATZ_S, 0.0, 1.0)
	c.draw_rect(Rect2(40, 100, g.x - 80, 12), Color(0.3, 0.2, 0.12))
	c.draw_rect(Rect2(40, 100, (g.x - 80) * u, 12), GOLD if uhr > FRAGE_AB else Color(0.6, 0.55, 0.45))


func target(_p: Vector3) -> Array:
	if node == null or not phase in ["", "warte"] or bin_dabei():
		return []
	return ["hoer"] if fk.schaut(welt(Vector3(0, 1.6, 2.4)), 9.0, 0.7) else []


func prompt(_t: Array) -> String:
	return "[E] Professor Uhu zuhören" if phase == "" else "[E] Mit zuhören"


func use(_t: Array) -> void:
	req_dazu.rpc_id(1)


func selbsttest() -> Array:
	var f := []
	for saat in 30:
		var da_ := {}
		var falsch := 0
		for n in HOECHST + 1:
			var x := satz(saat * 77, n)
			if da_.has(x[0]):
				f.append("besserwisser: Satz doppelt")
			da_[x[0]] = true
			falsch += int(not x[1])
			if x[1] != (x[0] in WAHR):
				f.append("besserwisser: wahr und falsch vertauscht")
		if not satz(saat * 77, 0)[1]:
			f.append("besserwisser: beginnt mit Quatsch")
		if falsch > 9:
			f.append("besserwisser: zu viel Quatsch")
	return f


func posen() -> void:
	bild_pose("eule_vortrag", Vector3(-1.6, 0, -5.6), Vector3(0, 0, 2.0), 0.02, func():
		stand("rede", [], [77, 1], 0.0), 1.6)
	bild_pose("eule_nah", Vector3(1.4, 0, -0.9), Vector3(0, 0, 3.0), 0.05, func():
		stand("rede", [], [77, 0], 0.0), 1.0)
