extends "res://neuort.gd"
## Update 179 Kasimirs Herausforderung: Alle paar Camp-Tage kommt Kasimir von Span mit Paul und Kuno ins Camp und fordert euch heraus,
## zu etwas, das es schon gibt (ARTEN). Los geht es, wenn seine fünf Aufgaben geschafft sind (rivale.gd). Absagen kostet nichts.
## - Alle Mitspieler zählen zusammen: beim Punktespiel gilt der Durchschnitt, beim Wettfällen bringt er für jeden von euch genug Leute mit.
## - Seine Stärke passt sich je Spiel an: nach einem Sieg wird er besser, nach einer Niederlage schwächer.
## - Der Verlierer trägt bis zum nächsten Mal den Huhn-Hut, alle fünf Siege kommt ein Andenken ins Regal neben der Tafel.
## Die Spiele melden dem Host nur ihr Ergebnis (gewertet). Der laufende Besuch wird nicht gespeichert.
## Daten: main.prog.kasi {w, l, hut: "", "wir", "kasi", tag: Camp-Tag vom letzten Besuch, zul: [letzte Spiele], st: {Spiel: Stärke 0..1}}

const LP := preload("res://lagerplan.gd")
const FIG := preload("res://figuren.gd")
const G := "kasduell"
## Spiel: [Name, Herausforderung, wie es geht, Modul, das gerade laufen kann]
const ARTEN := {
	"bowling": ["Bowling", "Ich habe geübt. Mit Melonen. Heute räume ich alle Fässer ab!", "Spielt eine Runde Bowling. Kasimir wirft mit. Bei mehreren zählt euer Durchschnitt.", "bowling"],
	"duell": ["Holzfällerduell", "Ich säge jetzt selbst! Meine Axt hat sogar einen Namen. Sie heißt Brigitte.", "Tretet beim Holzfällerduell gegen ihn an. Wer zuerst zwei Duelle gewinnt, ist besser. Ihr dürft euch abwechseln.", "duell"],
	"faellen": ["Wettfällen", "Drei Minuten, viele Bäume. Meine Leute und ich sägen schneller als ihr gucken könnt!", "Fällt drei Minuten lang Bäume, egal wo. Alle eure Bäume zählen zusammen.", ""],
	"axt": ["Axtwerfen", "Ich treffe immer die Mitte. Man muss nur wissen, wo die Mitte ist.", "Jeder wirft einmal fünf Äxte auf dem Festplatz. Bei mehreren zählt euer Durchschnitt.", ""],
	"kuerbisball": ["Kürbisfußball", "Ich stehe im Tor. Da bleibt die Frisur sitzen.", "Spielt alle zusammen für Blau. Kasimir und seine Leute sind Rot.", "kuerbisball"],
	"rodeln": ["Schlittenfahren", "Mein Schnurrbart ist windschnittig. Das ist auf dem Rodelberg kaum zu schlagen!", "Fahrt mit dem Schiff zur Winterinsel und rodelt gegen ihn. Bei mehreren zählt eure Durchschnittszeit.", "rodeln"],
}
const PRAHLT := ["Heute gewinne ich. Das steht in meinem Kalender.", "Paul, halt den Spiegel höher! Ich siege gleich.", "Ich habe die ganze Nacht geübt. Also fast eine Stunde.", "Kuno, merk dir diesen Moment. Mit mir vorne drin."]
const ANGST := ["Moment. Ihr könnt das ja wirklich.", "Der Wind kommt von vorne! Das zählt nicht.", "Ich mache das absichtlich spannend."]
const SIEGT := ["Ha! Paul, das Huhn! Setz es ihnen auf!", "Gewonnen! Mein Schnurrbart hat das gleich gewusst.", "Ihr wart gut. Ich war nur schöner. Und schneller."]
const VERLIERT := ["Das Huhn? Schon wieder ich? Es mag mich langsam.", "Meine Schuhe waren zu glänzend. Ich habe mich selbst geblendet.", "Niemand sagt das meiner Mutter. Niemand!"]
const REMIS := ["Unentschieden! Also habe ich fast gewonnen.", "Gleich gut? Das glaubt mir zu Hause keiner."]
const LEUTE := ["Los, Chef! Nicht hinfallen!", "Ich habe auf euch gewettet. Psst.", "Der Chef hat heute drei Kämme dabei.", "Der Chef übt das Verlieren vor dem Spiegel."]
const ANDENKEN := ["Goldener Schnurrbart", "Kasimirs Riesenkamm", "Der Spiegel, der lacht", "Kasimirs Haarlocke", "Kasimir mit Huhn in Gold"]
const AB_TAGE := 3              # so viele Camp-Tage liegen zwischen zwei Besuchen
const DA_S := 420.0             # so lange wartet er auf eine Antwort
const FRIST := 480.0            # so lange haben die Spiele Zeit, auf der Insel länger
const FRIST_INSEL := 1200.0
const FAELL_S := 180.0
const NEIN_S := 30.0            # so lange kann nach einem Nein noch jemand Ja sagen
const VORLAUF := 20.0           # Zeit, um zu den Bäumen zu laufen
const TEMPO := 4.0
static var VOR := LP.strassenpunkt("KasiTafel")      # vor der Tafel, dort wartet er
static var TOR := LP.MITTE + Vector3(0, 0, -62.0)    # durchs Erkundungstor kommt er herein
static var HER := _zu(TOR, VOR)
static var WEGE := {
	"faellen": [VOR],
	"bowling": _zu(VOR, LP.strassenpunkt("Bowling")),
	"duell": _zu(VOR, LP.strassenpunkt("DuellPlatz")),
	"kuerbisball": _zu(VOR, LP.strassenpunkt("KuerbisPlatz")),
	"axt": _zu(VOR, LP.MITTE + Vector3(53, 0, 59)) + [Vector3(63, 0, 333)],
	"rodeln": _zu(VOR, TOR),    # draußen wartet sein Boot
}


## Über die Straßen von a nach b, mit beiden Enden
static func _zu(a: Vector3, b: Vector3) -> Array:
	return [a] + Array(LP.weg(a, b)) + [b]


# Auf allen Rechnern
var phase := ""                 # "", "kommt", "da", "lauf", "ende", "heim"
var art := "faellen"
var zeit := 0.0                 # Sekunden in dieser Phase, beim Wettfällen zuerst negativ
var punkte := [0.0, 0.0]        # ihr, Kasimir
var soll := 0.0                 # was Kasimir schafft (Bäume, Punkte oder Sekunden)
var sieg := 0                   # letztes Ergebnis: 1 ihr, -1 Kasimir, 0 gleich
# Host
var takte := {}                 # Nummer -> [letzter Baum (Sekunden), Abstand im Schnitt]
var wuerfe := {}                # Nummer -> Punkte beim Axtwerfen
var axt_bis := 0.0              # wer bis dahin nicht geworfen hat, zählt nicht mit
var pruef := 0.0
var nein := {}                  # Nummer -> möchte absagen
var nein_t := 0.0
var zwang := ""                 # Test: dieses Spiel kommt als Nächstes
# Bild
var truppe: Node3D
var leute: Array = []           # Kasimir, Paul, Kuno
var zahlen: Array = []
var andenken: Array = []
var stapel: Array = []
var klotz: Node3D
var spruch := ""
var spruch_wer := 0
var spruch_t := 0.0
var spruch_nr := 0
var hut_t := 0.0


func _init() -> void:
	ab = 8
	titel = "Kasimirs Tafel"
	neu_text = "Hier steht, wer öfter gewonnen hat."
	icon = "ks_kopf"
	PLATZ = AABB(Vector3(-2.2, 0.1, -1.3), Vector3(4.4, 3.2, 2.6))


func offen() -> bool:
	return alle or fk.orte_alle or main.prog.has("kasi") or int(fk.rivale.schritt()) > fk.rivale.SCHRITTE.size()


func buch() -> Dictionary:
	var d: Dictionary = {"w": 0, "l": 0, "hut": "", "tag": -1, "zul": [], "st": {}}
	d.merge(main.prog.get("kasi", {}), true)
	return d


func tag() -> int:
	return main.draussen.klima.tage()


## Läuft gerade dieses Spiel gegen Kasimir? Die Spiele fragen das selbst
func im(a: String) -> bool:
	return phase == "lauf" and art == a


func staerke() -> float:
	return clampf(float(buch().st.get(art, 0.45)), 0.1, 0.95)


## Das Spiel zeigt ihn gerade selbst, dann steht er nicht noch einmal daneben
func im_spiel(i: int) -> bool:
	match art:
		"duell":
			return i == 0 and fk.duell.gegen_kasi()
		"bowling":
			return i == 0 and phase in ["lauf", "ende"] and fk.bowling.mit_kasi()
		"kuerbisball":
			return i < 2 and phase in ["lauf", "ende"] and not fk.kuerbisball.phase in ["", "warte"]
		"rodeln":
			return i == 0 and phase in ["lauf", "ende"] and fk.rodeln.phase in ["hoch", "start", "fahrt", "ende"]
	return false


# ---------------------------------------------------------------- Host

func _host(delta: float) -> void:
	if not nein.is_empty():
		nein_t -= delta
		if not (phase == "da" or phase == "lauf" and _null() and not _spielt()):
			nein.clear()   # es wird doch gespielt
		elif nein_t <= 0.0 or main.players_node.get_children().all(func(p): return nein.has(p.peer_id)):
			_weggeschickt()
	match phase:
		"":
			pruef -= delta
			if pruef < 0.0:
				pruef = 2.0
				if faellig() and main.ereignisse.darf("kasduell"):
					_stand("kommt", waehlen())
					main._send_team(0, "Kasimir von Span kommt mit seinen Leuten ins Camp. Er sucht euch!")
		"kommt":
			if zeit * TEMPO > _laenge(HER) + 4.0:
				var d := buch()       # erst jetzt zählt der Besuch
				d.tag = tag()
				main.prog["kasi"] = d
				main.sync_prog.rpc(main.prog)
				_stand("da", art)
		"da":
			if zeit > DA_S:
				main._send_team(0, "Kasimir von Span geht wieder nach Hause. Er kommt in ein paar Tagen noch einmal.")
				_stand("heim", art)
		"lauf":
			if art == "faellen":
				punkte[1] = kasi_baeume()
				if zeit >= FAELL_S and punkte[0] == 0.0:
					absagen()
				elif zeit >= FAELL_S:
					_ende(punkte[0], roundf(soll))
			elif art == "axt" and not wuerfe.is_empty() and (main.players_node.get_children().all(func(p): return wuerfe.has(p.peer_id)) or zeit > axt_bis):
				_ende(_schnitt(wuerfe.values()), soll)
			elif zeit > (FRIST_INSEL if art == "rodeln" else FRIST) and not _spielt():
				if art == "duell" and punkte[0] != punkte[1]:
					_ende(punkte[0], punkte[1])
				else:
					absagen()
		"ende":
			if zeit > 11.0:
				_stand("heim", art)
		"heim":
			if zeit * TEMPO > _laenge(_heimweg()) + 4.0:
				_stand("", art)


func faellig() -> bool:
	var d := buch()
	if not main.prog.has("kasi"):    # gerade erst angefreundet: morgen kommt er zum ersten Mal
		d.tag = tag() - AB_TAGE + 1
		main.prog["kasi"] = d
		return false
	if tag() < int(d.tag):
		d.tag = tag()
		main.prog["kasi"] = d
	if tag() - int(d.tag) < AB_TAGE or main.day_time < 0.26 or main.day_time > 0.55:
		return false
	return main.players_node.get_children().any(func(p): return main._dist_c(p.global_position) < main.ZR[0])   # jemand ist im Camp und sieht ihn


func moeglich() -> Array:
	var l := ["faellen", "axt"]
	for a in ["bowling", "duell", "kuerbisball"]:
		if fk.get(a).offen():
			l.append(a)
	if fk.rodeln.offen() and int(main.prog.get("rodeln", {}).get("neu", 0)) == 1:
		l.append("rodeln")
	return l


## Reihum verschieden: die letzten zwei Spiele kommen nicht gleich wieder
func waehlen() -> String:
	if zwang != "":
		return zwang
	var l := moeglich()
	var zul: Array = buch().zul
	var neu := l.filter(func(a): return not a in zul)
	return (neu if not neu.is_empty() else l).pick_random()


func _spielt() -> bool:
	var m: String = ARTEN[art][3]
	return m != "" and fk.get(m).phase != ""


func _stand(ph: String, a: String) -> void:
	stand.rpc(ph, a, -VORLAUF if ph == "lauf" and a == "faellen" else 0.0, punkte, soll, sieg)


@rpc("any_peer", "call_local", "reliable")
func req_antwort(ja: bool) -> void:
	var s: int = main._sender()
	if multiplayer.is_server() and phase == "da" and da(s, 12.0):
		if ja:
			los(main._pname(s))
		else:
			_nein(s)


@rpc("any_peer", "call_local", "reliable")
func req_absagen() -> void:
	if multiplayer.is_server() and phase == "lauf" and da(main._sender(), 12.0) and not _spielt() and _null():
		_nein(main._sender())


## Einer allein schickt Kasimir nicht weg: die anderen haben NEIN_S Sekunden, um doch zu spielen
func _nein(s: int) -> void:
	if nein.has(s):
		return
	if nein.is_empty():
		nein_t = NEIN_S
	nein[s] = main._pname(s)
	if main.players_node.get_children().all(func(p): return nein.has(p.peer_id)):
		_weggeschickt()
	elif nein.size() == 1:
		main._send_team(0, ("%s möchte heute nicht gegen Kasimir spielen. Wer doch will, sagt in 30 Sekunden Ja." if phase == "da" else "%s möchte Kasimir absagen. Wer spielen will, fängt in 30 Sekunden einfach an.") % nein[s])
	else:
		main._tell(s, "Gemerkt. Kasimir geht, wenn keiner spielen will.")


func _weggeschickt() -> void:
	var wer: String = nein.values()[0]
	nein.clear()
	if phase == "lauf":
		absagen()
		return
	main._send_team(0, "%s hat Kasimir abgesagt. Das ist nicht schlimm. Er kommt in ein paar Tagen wieder." % wer)
	_stand("heim", art)


func _null() -> bool:
	return punkte[0] == 0.0 and punkte[1] == 0.0


func absagen() -> void:
	main._send_team(0, "Die Herausforderung fällt aus. Kasimir geht nach Hause und kämmt sich.")
	_stand("heim", art)


func los(wer: String) -> void:
	var f := staerke()
	punkte = [0.0, 0.0]
	wuerfe = {}
	nein.clear()
	match art:
		"faellen":       # so schnell wie ihr zuletzt, mal ein bisschen langsamer, mal ein bisschen schneller
			soll = 0.0
			for p in main.players_node.get_children():
				soll += FAELL_S / clampf(float(takte.get(p.peer_id, [0.0, 12.0])[1]), 2.5, 25.0)
			soll = maxf(3.0, roundf(soll * (0.6 + 0.7 * f)))
		"axt":
			soll = clampf(snappedf(40.0 + 150.0 * f + randf_range(-20.0, 20.0), 5.0), 20.0, 245.0)
		"rodeln":
			soll = snappedf(24.0 - 7.0 * f + randf_range(-0.6, 0.6), 0.1)
	_stand("lauf", art)
	main._send_team(0, "%s nimmt an! Ihr gegen Kasimir: %s." % [wer, ARTEN[art][0]])


## Ein Spiel ist fertig. Beim Rodeln gewinnt die kleinere Zahl
func gewertet(a: String, wir: float, er: float) -> void:
	if not multiplayer.is_server() or not im(a):
		return
	if a == "duell":
		punkte = [punkte[0] + wir, punkte[1] + er]
		if maxf(punkte[0], punkte[1]) < 2.0:
			stand_punkte.rpc(punkte, zeit)
			return
		_ende(punkte[0], punkte[1])
		return
	_ende(wir, er)


func axt(s: int, n: int) -> void:
	if not multiplayer.is_server() or not im("axt") or wuerfe.has(s):
		return
	wuerfe[s] = float(n)
	punkte = [_schnitt(wuerfe.values()), soll]
	stand_punkte.rpc(punkte, zeit)
	if wuerfe.size() == 1:
		axt_bis = zeit + 90.0
		wurf_fx.rpc()


func _schnitt(l: Array) -> float:
	return roundf(l.reduce(func(x, y): return x + y, 0.0) / maxf(1.0, l.size()))


func on_fell(s: int, _idx: int) -> void:
	var t0 := Time.get_ticks_msec() * 0.001
	var a: Array = takte.get(s, [-99.0, 12.0])
	var ab_ := t0 - float(a[0])
	takte[s] = [t0, lerpf(float(a[1]), ab_, 0.15) if ab_ < 25.0 else a[1]]
	if im("faellen") and zeit >= 0.0:
		stand_punkte.rpc([punkte[0] + 1.0, kasi_baeume()], zeit)


## Seine Leute sägen nicht ganz gleichmäßig
func kasi_baeume() -> float:
	var u := clampf(zeit / FAELL_S, 0.0, 1.0)
	return floorf(soll * clampf(u + 0.04 * sin(u * 19.0) * (1.0 - u), 0.0, 1.0) + 0.001)


func _ende(wir: float, er: float) -> void:
	punkte = [wir, er]
	sieg = 0 if is_equal_approx(wir, er) else (1 if (wir < er) == (art == "rodeln") else -1)
	var d := buch().duplicate(true)
	d.zul = ([art] + d.zul).slice(0, 2)
	d.st[art] = clampf(staerke() + [-0.1, 0.0, 0.08][sieg + 1], 0.1, 0.95)
	var neu := -1
	if sieg > 0:
		d.w = int(d.w) + 1
		d.hut = "kasi"
		if int(d.w) % 5 == 0 and int(d.w) / 5 <= ANDENKEN.size():
			neu = int(d.w) / 5 - 1
		var g: float = fk.preis(4.0)   # höchstens einmal je Besuch
		main.money += g
		main._send_team(0, "Gewonnen! Kasimir zahlt %s und schenkt jedem zwei Melonen." % main.fmt(g))
	elif sieg < 0:
		d.l = int(d.l) + 1
		d.hut = "wir"
	main.prog["kasi"] = d
	for p in main.players_node.get_children():
		main._give(p.peer_id, "melone" if sieg > 0 else "banane", 2 if sieg > 0 else 1)
	main.sync_prog.rpc(main.prog)
	_stand("ende", art)
	ende_fx.rpc(neu, randi() % 100)


# ---------------------------------------------------------------- Alle Rechner

## Host: jemand kommt mitten im Besuch dazu
func fuer_neue(id: int) -> void:
	if phase != "":
		stand.rpc_id(id, phase, art, zeit, punkte, soll, sieg)


@rpc("authority", "call_local", "reliable")
func stand(ph: String, a: String, z: float, pu: Array, so: float, si: int) -> void:
	phase = ph
	art = a
	zeit = z
	punkte = pu.duplicate()
	soll = so
	sieg = si
	spruch_t = 0.0
	if headless:
		return
	if ph == "":
		_truppe_weg()
	if fk.ort_auf == self and main.overlay_kind == "ort7":
		main.open_overlay("" if ph == "lauf" else "ort7")
	if ph == "lauf":
		main.play_sfx("pfiff", null, -4.0)


@rpc("authority", "call_local", "reliable")
func stand_punkte(pu: Array, z: float) -> void:
	punkte = pu.duplicate()
	zeit = z   # wer mitten im Wettfällen dazukommt, hinkt sonst um seine Ladezeit nach


@rpc("authority", "call_local", "reliable")
func ende_fx(neu: int, r: int) -> void:
	if headless:
		return
	spruch = [VERLIERT, REMIS, SIEGT][1 - sieg][r % [VERLIERT, REMIS, SIEGT][1 - sieg].size()]
	spruch_wer = 0
	spruch_t = 9.0
	var erg := ergebnis()
	if sieg > 0:
		main.show_banner("IHR HABT KASIMIR GESCHLAGEN", erg + " " + tr("Jetzt trägt er das Huhn."))
		main.play_sfx("fanfare", null, -2.0)
		if main.local_player:
			main.local_player.cheer()
			main.confetti_at(main.local_player.global_position + Vector3(0, 2.5, 0))
	elif sieg < 0:
		main.show_banner("KASIMIR HAT GEWONNEN", erg + " " + tr("Ihr tragt jetzt alle ein Huhn auf dem Kopf."))
		main.play_sfx("kicher", null, 0.0)
	else:
		main.show_banner("UNENTSCHIEDEN", erg)
	if neu >= 0:
		get_tree().create_timer(6.0).timeout.connect(func(): main.show_banner("NEUES ANDENKEN", tr("%s steht jetzt neben Kasimirs Tafel." % tr(ANDENKEN[neu]))))


func zahl(x: float) -> String:
	return "%.1f" % x if art == "rodeln" else str(int(x))


func ergebnis() -> String:
	return tr("%s: Ihr %s, Kasimir %s." % [tr(ARTEN[art][0]), zahl(punkte[0]), zahl(punkte[1])])


## Für die Zielkarte: was jetzt zu tun ist. Leer, wenn nichts läuft
func ziel() -> Array:
	if phase != "lauf":
		return []
	if art == "faellen":
		var t := tr("Gleich geht es los. Lauft zu den Bäumen!") if zeit < 0.0 else tr("Ihr %d, Kasimir %d. Noch %d Sekunden." % [punkte[0], kasi_baeume(), ceili(FAELL_S - zeit)])
		return ["Fällt mehr als Kasimir", t, Vector3.INF]
	var w: Array = _weg()
	var wo: Vector3 = w[-1]
	if art == "rodeln":   # erst zum Schiff, auf der Insel zum Lift
		var i: Node = main.draussen.insel
		wo = i.ort.M + fk.rodeln.LIFT if i.ort.hier(main.local_player.global_position) else i.WERFT + Vector3(0, 0, 6)
	var satz: String = tr(ARTEN[art][2]) if _null() else tr("Ihr %s, Kasimir %s." % [zahl(punkte[0]), zahl(punkte[1])])
	return [tr("Kasimir wartet: %s" % tr(ARTEN[art][0])), satz, wo]


# ---------------------------------------------------------------- Hut

## Tragen gerade alle Mitspieler das Huhn? look.gd setzt es auf
func wir_tragen() -> bool:
	return main.prog.get("kasi", {}).get("hut", "") == "wir"


func hut_auf(kopf: Node3D) -> void:
	var h: Node3D = fk.teil(kopf, G, "NarrenHut", Vector3(0, 0.5, -0.02), 0.0, 0.95)
	h.visible = false
	h.add_to_group("kasi_hut")


# ---------------------------------------------------------------- Bauen und Bild

func _ort() -> void:
	fk.teil(node, G, "KasiTafel", Vector3(-0.55, 0, 0))
	var regal: Node3D = fk.teil(node, G, "KasiRegal", Vector3(1.6, 0, 0), -PI / 2.0)   # schaut zur Kreuzung
	for i in ANDENKEN.size():
		andenken.append(fk.teil(regal, G, "Andenken%d" % i, [Vector3(-0.82, 0.46, -0.26), Vector3(0, 0.46, -0.26), Vector3(0.82, 0.46, -0.26), Vector3(-0.55, 1.02, 0.24), Vector3(0.55, 1.02, 0.24)][i]))
	for z in [["IHR", Vector3(0.05, 2.2, -0.12), 40, Color(0.62, 0.85, 1.0)], ["KASIMIR", Vector3(-1.15, 2.2, -0.12), 40, Color(1.0, 0.72, 0.6)], ["0", Vector3(0.05, 1.63, -0.12), 110, Color(1, 0.95, 0.8)], ["0", Vector3(-1.15, 1.63, -0.12), 110, Color(1, 0.95, 0.8)], ["", Vector3(-0.55, 1.0, -0.12), 26, Color(1, 0.9, 0.6)]]:
		zahlen.append(schild(z[0], z[1], z[2], z[3]))
	fk.kollision(node, [[Vector3(2.9, 2.6, 0.3), Vector3(-0.55, 1.3, 0)], [Vector3(1.0, 1.0, 2.5), Vector3(1.6, 0.5, 0)]])


func _takt(delta: float) -> void:
	zeit += delta
	if headless:
		return
	hut_t -= delta
	if hut_t < 0.0:
		hut_t = 1.0
		var an_: bool = main.prog.get("kasi", {}).get("hut", "") == "kasi"
		for h in get_tree().get_nodes_in_group("kasi_hut"):
			h.visible = an_
	if phase == "":
		return
	if leute.is_empty():
		_truppe_bauen()
	_truppe_bild(delta)


func _nah(_delta: float) -> void:
	var d := buch()
	var w := int(d.w)
	for i in andenken.size():
		andenken[i].visible = w >= (i + 1) * 5
	zahlen[2].text = str(w)
	zahlen[3].text = str(int(d.l))
	zahlen[4].text = unten()


func unten() -> String:
	if phase in ["da", "kommt"]:
		return tr("Heute: %s" % tr(ARTEN[art][0]))
	if phase == "lauf":
		return tr("%s läuft gerade" % tr(ARTEN[art][0]))
	var hut: String = buch().hut
	return "Das Huhn trägt Kasimir" if hut == "kasi" else ("Das Huhn tragt ihr" if hut == "wir" else "Noch hat keiner das Huhn")


func _truppe_bauen() -> void:
	truppe = Node3D.new()
	truppe.name = "KasimirsLeute"
	main.add_child(truppe)
	leute = [fk.rivale.figur_bauen(truppe, HER[0], 0.0), FIG.bauen(main, truppe, "holz", HER[0], 0.0, 3, "Hut_koehler"), FIG.bauen(main, truppe, "holz", HER[0], 0.0, 6, "Hut_saeger")]
	for i in 3:
		leute[i]["blase"] = fk.blase(leute[i].n, [2.75, 2.4, 2.4][i])
		leute[i].blase.visible = false
		leute[i].n.set_meta("darf_rein", true)
		leute[i]["neu"] = true
	klotz = Node3D.new()        # hier sägen sie beim Wettfällen
	truppe.add_child(klotz)
	klotz.position = VOR + Vector3(-5.2, 0, -0.8)
	fk.rolle(klotz, 0.34, 2.6, Vector3(0, 0.36, 0), Color(0.5, 0.34, 0.2), 9, Vector3(0, 0, PI / 2))
	stapel = []
	for k in 10:
		stapel.append(fk.rolle(klotz, 0.2, 1.6, Vector3([-0.63, -0.21, 0.21, 0.63, -0.42, 0.0, 0.42, -0.21, 0.21, 0.0][k] + 3.0, 0.2 + 0.34 * [0, 0, 0, 0, 1, 1, 1, 2, 2, 3][k], 0.3), Color(0.66, 0.46, 0.28), 8, Vector3(PI / 2, 0, 0)))


func _truppe_weg() -> void:
	if truppe:
		truppe.queue_free()
	truppe = null
	leute = []


func _weg() -> Array:
	return HER if phase in ["kommt", "da"] else WEGE[art]


func _heimweg() -> Array:
	var w: Array = WEGE[art].duplicate()
	w.reverse()
	if art == "rodeln":
		return [HER[0]]
	if w.size() == 1:
		w = HER.duplicate()
		w.reverse()
		return w
	return _zu(w[0], TOR)


static func _laenge(w: Array) -> float:
	var l := 0.0
	for i in w.size() - 1:
		l += (w[i] as Vector3).distance_to(w[i + 1])
	return l


## Punkt auf dem Weg nach m Metern, dazu die Laufrichtung
static func _auf_weg(w: Array, m: float) -> Array:
	for i in w.size() - 1:
		var s: float = (w[i] as Vector3).distance_to(w[i + 1])
		if m <= s and s > 0.0:
			return [(w[i] as Vector3).lerp(w[i + 1], maxf(m, 0.0) / s), (w[i + 1] - w[i]).normalized()]
		m -= s
	return [w[-1], Vector3.ZERO]


## Wo jeder der drei steht, wenn er angekommen ist: [Ort, schaut auf]
func platz(i: int) -> Array:
	if phase in ["kommt", "da"]:
		return [VOR + [Vector3(0.2, 0, 0), Vector3(-0.8, 0, -1.7), Vector3(-0.8, 0, 1.8)][i], VOR + Vector3(8, 0, 0)]
	match art:
		"faellen":
			return [klotz.position + [Vector3(0.0, 0, -1.7), Vector3(-0.7, 0, -0.85), Vector3(0.8, 0, 0.9)][i], klotz.position + [Vector3(9, 0, -6), Vector3(-0.7, 0, 0), Vector3(0.8, 0, 0)][i]]
		"bowling":
			return [fk.bowling.wo([Vector3(-2.75, 0, -6.3), Vector3(-2.75, 0, -1.5), Vector3(-2.75, 0, 0.4)][i]), fk.bowling.wo(Vector3(0, 0, [-6.3, 1.0, 2.0][i]))]
		"duell":
			return [fk.duell.node.global_transform * [Vector3(-1.55, 0, -1.25), Vector3(-4.3, 0, -2.4), Vector3(4.3, 0, -2.4)][i], fk.duell.node.global_transform * Vector3([-1.55, 0, 0][i], 0, 0)]
		"kuerbisball":
			return [fk.kuerbisball.wo([Vector3(4.4, 0.03, 0), Vector3(2.4, 0.03, 1.2), Vector3(3.4, 0, -5.5)][i]), fk.kuerbisball.wo(Vector3(0, 0, 0))]
		"axt":
			return [main.feste.wurf_pos() + [Vector3(2.3, 0, 0), Vector3(3.6, 0, 1.0), Vector3(-2.6, 0, 1.2)][i], main.feste.ziel_pos()]
		"rodeln":
			var m: Vector3 = main.draussen.insel.ort.M + fk.rodeln.LIFT
			return [m + [Vector3(3.4, 0, 2.2), Vector3(4.8, 0, 2.8), Vector3(5.8, 0, 1.4)][i], m + Vector3(0, 0, 6)]
	return [VOR, VOR]


func _truppe_bild(delta: float) -> void:
	var lp = main.local_player
	if lp == null:
		return
	var u := t()
	var w: Array = _heimweg() if phase == "heim" else _weg()
	var lang := _laenge(w)
	spruch_t -= delta
	if spruch_t < 0.0:
		_neuer_spruch()
	klotz.visible = art == "faellen" and phase in ["lauf", "ende"]
	for k in stapel.size():
		stapel[k].visible = kasi_baeume() >= soll * (k + 1) / 10.0
	for i in 3:
		var f: Dictionary = leute[i]
		var m := (zeit + (VORLAUF if im("faellen") else 0.0) - 0.45 * i) * TEMPO
		var geht := m < lang if phase != "ende" else false
		var ort: Vector3
		var hin: Vector3
		if geht:
			var a := _auf_weg(w, m)
			ort = a[0] + Vector3(a[1].z, 0, -a[1].x) * [0.0, 0.7, -0.7][i]
			hin = ort + a[1]
		elif phase == "heim":
			f.n.visible = false
			f.blase.visible = false
			continue
		else:
			var a := platz(i)
			ort = a[0]
			hin = a[1]
		var n: Node3D = f.n
		var alt := n.position
		n.position = ort if f.neu or alt.distance_to(ort) > 14.0 else alt.move_toward(ort, delta * TEMPO * 1.6)
		f.neu = false
		n.visible = not im_spiel(i) and n.position.distance_to(lp.global_position) < 90.0
		f.blase.visible = n.visible and spruch_wer == i and spruch_t > 0.0 and spruch != "" and main.overlay_kind == "" and n.position.distance_to(lp.global_position) < 22.0
		if f.blase.visible:
			f.blase.text = spruch
		if not n.visible:
			continue
		var lauf := alt.distance_to(n.position) > delta * 0.8
		if not lauf and phase in ["da", "ende"] and lp.global_position.distance_to(n.position) < 7.0:
			hin = lp.global_position
		n.rotation.y = lerp_angle(n.rotation.y, main._yaw_to(n.position, hin), minf(1.0, delta * 7.0))
		_bewegen(f, i, u, lauf)


func _bewegen(f: Dictionary, i: int, u: float, lauf: bool) -> void:
	var s := sin(u * 10.0 + i * 2.0)
	var jubel := phase == "ende" and (sieg < 0 or i > 0 and sieg == 0)
	var saegt := im("faellen") and i > 0 and zeit > 0.0
	f.k.position.y = absf(s) * (0.32 if jubel else (0.07 if lauf else 0.0))
	f.k.rotation.x = 0.0
	f.k.rotation.z = 0.0
	var l := s * 0.7 if lauf else 0.0
	f.arm_l.rotation = Vector3(l, 0, 0)
	f.arm_r.rotation = Vector3(-l, 0, 0)
	if f.has("bein_l"):
		f.bein_l.rotation.x = -l
		f.bein_r.rotation.x = l
	if jubel:
		f.arm_l.rotation.x = 2.7 + s * 0.3
		f.arm_r.rotation.x = 2.7 - s * 0.3
	elif saegt:
		f.arm_l.rotation.x = 1.6 + s * 0.8
		f.arm_r.rotation.x = 1.6 + s * 0.8
	elif phase == "ende" and i == 0 and sieg > 0 and not lauf:   # ärgert sich: stampft und fasst sich an den Kopf
		f.k.position.y = absf(sin(u * 14.0)) * 0.08
		f.k.rotation.z = sin(u * 14.0) * 0.08
		f.arm_l.rotation = Vector3(2.7, 0, -0.45)
		f.arm_r.rotation = Vector3(2.7, 0, 0.45)
	elif not lauf and i == 0:   # kämmt sich, die andere Hand in der Hüfte
		var kaemmt := fmod(u, 7.0) < 2.6
		f.arm_r.rotation = Vector3(2.75 + sin(u * 6.0) * 0.18, 0, -0.35) if kaemmt else Vector3(-0.35, 0, 0.55)
		f.arm_l.rotation = Vector3(-0.35, 0, -0.55)
		f.k.rotation.x = 0.06
	f.kopf.rotation.y = 0.0 if lauf else sin(u * 0.8 + i) * 0.25


func _neuer_spruch() -> void:
	if spruch != "":     # nach jedem Satz eine Pause
		spruch = ""
		spruch_t = 3.5
		return
	spruch_nr += 1
	spruch_t = 5.0
	spruch_wer = [0, 1, 0, 2][spruch_nr % 4]
	if spruch_wer > 0:
		spruch = LEUTE[(spruch_nr / 2) % LEUTE.size()]
	elif phase == "da" and spruch_nr % 4 == 0:
		spruch = ARTEN[art][1]
	elif phase == "lauf" and punkte[0] != punkte[1] and (punkte[0] > punkte[1]) != (art == "rodeln"):
		spruch = ANGST[spruch_nr % ANGST.size()]
	else:
		spruch = PRAHLT[(spruch_nr / 2) % PRAHLT.size()]


## Kasimir wirft auch: fünf Äxte, meistens ungefähr dahin, wo er wollte
@rpc("authority", "call_local", "reliable")
func wurf_fx() -> void:
	if headless or leute.is_empty() or not leute[0].n.visible:
		return
	var mitte: Vector3 = main.feste._ziel_mitte()
	var weit := lerpf(0.75, 0.1, soll / 250.0)
	for k in 5:
		await get_tree().create_timer(0.8).timeout
		if leute.is_empty():
			return
		var ax: Node3D = fk.teil(main, "feste", "Wurfaxt", leute[0].n.position + Vector3(0, 1.6, -0.4))
		var ziel_ := mitte + Vector3(sin(k * 2.4) * weit, cos(k * 2.4) * weit, 0.1)
		var tw := ax.create_tween()
		tw.tween_property(ax, "position", ziel_, 0.4)
		tw.parallel().tween_property(ax, "rotation:x", -TAU * 2.0 - 1.2, 0.4)
		tw.tween_callback(func(): main.play_sfx("plumps", ziel_, -2.0, 0.8))
		tw.tween_interval(6.0)
		tw.tween_callback(ax.queue_free)
	if not leute.is_empty():
		main.float_text(leute[0].n.position + Vector3(0, 2.8, 0), tr("Kasimir: %d Punkte" % int(soll)), Color(1, 0.8, 0.5), 80)


# ---------------------------------------------------------------- Ziel und Fenster

func target(_p: Vector3) -> Array:
	if headless or node == null:
		return []
	if phase in ["da", "kommt"] and not leute.is_empty() and fk.schaut(leute[0].n.position + Vector3(0, 1.3, 0), 4.2, 0.8):
		return ["kasi"]
	return ["tafel"] if fk.nah(node, 7.0) and fk.schaut(welt(Vector3(-0.55, 1.6, 0)), 5.0, 0.8) else []


func prompt(z: Array) -> String:
	return "[E] Kasimirs Herausforderung anhören" if z[0] == "kasi" else "[E] Kasimirs Tafel ansehen"


func use(_z: Array) -> void:
	if phase in ["da", "kommt"]:
		main.play_sfx("huhu", node.global_position, -6.0, 0.85)
	auf()


func fuellen() -> void:
	var d := buch()
	var g: Node = main.guistil
	var b: Control = main.overlay_body
	kopf("KASIMIRS TAFEL", "ks_kopf", tr("Ihr habt %d Mal gewonnen, Kasimir %d Mal." % [int(d.w), int(d.l)]))
	match phase:
		"da":
			absatz("[center]%s[/center]" % tr(ARTEN[art][1]), 22)
			g.kachel(b, "ks_kopf", g.GOLD, ARTEN[art][0], ARTEN[art][2], [["Annehmen", true, func(): req_antwort.rpc_id(1, true)], ["Heute nicht", true, func(): req_antwort.rpc_id(1, false)]], "card_max")
		"lauf":
			g.kachel(b, "ks_kopf", g.GOLD, ARTEN[art][0], ARTEN[art][2], [["Doch absagen", not _spielt() and _null(), func(): req_absagen.rpc_id(1)]], "card_max")
		_:
			var n: int = maxi(1, AB_TAGE - (tag() - int(d.tag)))
			absatz("[center]%s[/center]" % (tr("Kasimir kommt bald zu euch ins Camp.") if n <= 1 else tr("Kasimir kommt in ungefähr %d Camptagen wieder." % n)), 22)
	absatz(tr("Wer verliert, trägt bis zum nächsten Mal ein Huhn auf dem Kopf. Absagen kostet nichts."), 18)
	var fehlt := 5 - int(d.w) % 5
	if int(d.w) < ANDENKEN.size() * 5:
		absatz(tr("Noch %d Siege bis zum nächsten Andenken." % fehlt) if fehlt > 1 else tr("Noch ein Sieg bis zum nächsten Andenken."), 18)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var war := {}
	for k in ["kasi", "klima", "rodeln"]:
		war[k] = main.prog.get(k).duplicate(true) if main.prog.get(k) is Dictionary else null
	var alt := [main.money, main.inv.get(1, {}).duplicate(), main.day_time, takte.duplicate(true)]
	main.prog.erase("kasi")
	main.prog["klima"] = {"tage": 10}
	main.day_time = 0.4
	if faellig() or int(buch().tag) != 8:
		f.append("kasduell kommt sofort")
	main.prog.klima.tage = 11
	if tag() - int(buch().tag) < AB_TAGE:
		f.append("kasduell kommt nie")
	for a in moeglich():
		if not ARTEN.has(a) or not WEGE.has(a):
			f.append("kasduell kennt %s nicht" % a)
	# Absagen kostet nichts
	stand("da", "axt", 0.0, [0.0, 0.0], 0.0, 0)
	main.money = 100.0
	absagen()
	if phase != "heim" or main.money != 100.0 or int(buch().l) != 0:
		f.append("kasduell Absagen kostet etwas")
	# Axtwerfen: Sieg, Hut, Belohnung nur einmal
	stand("da", "axt", 0.0, [0.0, 0.0], 0.0, 0)
	los("x")
	axt(1, 250)
	axt(1, 0)
	_host(0.0)
	var geld: float = main.money
	gewertet("axt", 250.0, 0.0)
	if phase != "ende" or int(buch().w) != 1 or buch().hut != "kasi" or geld <= 100.0 or main.money != geld or float(buch().st.axt) <= 0.45 or buch().zul != ["axt"]:
		f.append("kasduell Axtwerfen %s %s" % [phase, str(buch())])
	# Duell: erst der zweite Verlust zählt, dann tragt ihr das Huhn
	stand("da", "duell", 0.0, [0.0, 0.0], 0.0, 0)
	los("x")
	gewertet("duell", 0.0, 1.0)
	gewertet("bowling", 99.0, 0.0)
	if phase != "lauf":
		f.append("kasduell Duell zu früh vorbei")
	gewertet("duell", 0.0, 1.0)
	if int(buch().l) != 1 or not wir_tragen():
		f.append("kasduell Duell verloren %s" % str(buch()))
	# Wettfällen: für zwei Leute mehr als für einen, kein Baum vor dem Pfiff, am Ende stimmt seine Zahl
	takte = {1: [0.0, 6.0]}
	stand("da", "faellen", 0.0, [0.0, 0.0], 0.0, 0)
	los("x")
	on_fell(1, 0)
	if punkte[0] != 0.0 or kasi_baeume() != 0.0 or soll < 18.0 or soll > 36.0:
		f.append("kasduell Wettfällen Anfang %s %s" % [str(punkte), soll])
	zeit = 1.0
	on_fell(1, 0)
	var vor: float = punkte[0]
	zeit = FAELL_S
	if vor != 1.0 or kasi_baeume() != soll:
		f.append("kasduell Wettfällen %s %s %s" % [vor, kasi_baeume(), soll])
	# Rodeln: die kleinere Zeit gewinnt, der fünfte Sieg bringt ein Andenken
	main.prog.kasi["w"] = 4
	stand("lauf", "rodeln", 0.0, [0.0, 0.0], 20.0, 0)
	gewertet("rodeln", 18.0, 20.0)
	if int(buch().w) != 5 or sieg != 1:
		f.append("kasduell Rodeln %s" % str(buch()))
	stand("", "faellen", 0.0, [0.0, 0.0], 0.0, 0)
	main.money = alt[0]
	main.inv[1] = alt[1]
	main.day_time = alt[2]
	takte = alt[3]
	for k in war:
		if war[k] == null:
			main.prog.erase(k)
		else:
			main.prog[k] = war[k]
	return f


func posen() -> void:
	var her := func(d: Dictionary, ph: String, a: String, si := 0, pu := [0.0, 0.0]) -> void:
		main.day_time = 0.4
		main.prog["rival"] = {"s": 6, "n": 0}
		main.prog["kasi"] = {"w": 0, "l": 0, "hut": "", "tag": tag(), "zul": [], "st": {}}
		main.prog.kasi.merge(d, true)
		hut_t = 0.0
		stand(ph, a, 200.0 if ph != "ende" else 0.0, pu, 24.0, si)
		if not leute.is_empty():
			for l in leute:
				l.neu = true
	foto("k179_da", Vector3(9.6, 0.2, -8.2), Vector3(1.6, 1.4, -1.8), her.bind({"w": 12, "l": 9, "hut": "kasi"}, "da", "bowling"), 0.0)
	foto("k179_tafel", Vector3(2.2, 0.2, -4.4), Vector3(0.6, 1.3, 0), her.bind({"w": 25, "l": 17, "hut": "kasi"}, "", "bowling"), 0.0)
	foto("k179_fenster", Vector3(8.0, 0.1, -4.8), Vector3(4.3, 1.5, -3.6), func():
		her.call({"w": 12, "l": 9, "hut": "kasi"}, "da", "duell")
		auf.call_deferred(), 0.0)
	foto("k179_faellen", Vector3(-3.6, 0.2, -9.4), Vector3(0.2, 1.0, -4.2), func():
		her.call({"w": 3, "l": 2}, "lauf", "faellen", 0, [15.0, 12.0])
		zeit = 110.0, -0.08)
	foto("k179_hut", Vector3(8.0, 0.1, -4.6), Vector3(4.7, 1.4, -3.9), func():
		her.call({"w": 3, "l": 5, "hut": "wir"}, "da", "axt")
		get_tree().create_timer(0.3).timeout.connect(func():
			main.local_player.toggle_view()
			var c := Camera3D.new()
			main.add_child(c)
			c.global_position = welt(Vector3(5.6, 2.1, -8.0))
			c.look_at(welt(Vector3(6.3, 1.3, -4.2)))
			c.make_current()))
	foto("k179_bowling", Vector3.ZERO, Vector3.ONE, func():
		her.call({"w": 3, "l": 5, "hut": "kasi"}, "lauf", "bowling")
		var b: Node = fk.bowling
		b.leute = [[main._my_id(), main._pname(main._my_id()), 0]]
		b._los()
		b.dran = 1
		b.stand("ziel", b.leute, 1, 0, 0, b.steht)
		var c := Camera3D.new()
		main.add_child(c)
		c.global_position = b.wo(Vector3(1.5, 2.3, -11.4))
		c.look_at(b.wo(Vector3(0, 0.9, -4.0)))
		c.make_current.call_deferred())
	foto("k179_duell", Vector3.ZERO, Vector3.ONE, func():
		her.call({"w": 3, "l": 5, "hut": "kasi"}, "lauf", "duell")
		var d: Node = fk.duell
		main.local_player.global_position = d.steh_platz(0)
		d._los("saegen", main._my_id(), 0)
		var c := Camera3D.new()
		main.add_child(c)
		c.global_position = d.node.global_transform * Vector3(-0.6, 2.4, -6.4)
		c.look_at(d.node.global_transform * Vector3(-0.6, 1.0, 0))
		c.make_current.call_deferred())
	main.shot_posen.append(["k179_rodeln", func():
		main.local_player.cam.make_current()
		var r: Node = fk.rodeln
		await r.insel.ort._pose(Vector3(8.5, 0.4, -20), Vector3(0, 0, -72), 0.16)
		her.call({"w": 3, "l": 5, "hut": "kasi"}, "lauf", "rodeln")
		r.stand("start", [main._my_id()], [])
		if main.local_player.first_person:
			main.local_player.toggle_view()
		await get_tree().create_timer(2.0).timeout
		var c := Camera3D.new()
		main.add_child(c)
		c.global_position = r.insel.ort.M + r.lage(11.0, -0.6).origin + Vector3(0, 2.2, 0)
		c.look_at(r.insel.ort.M + r.lage(4.0, 0.7).origin + Vector3(0, 1.1, 0))
		c.make_current()
		await get_tree().create_timer(0.8).timeout])
