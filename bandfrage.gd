extends Node
## Runde 216 Frage und Antwort: einer spielt etwas vor, der andere spielt es nach. Allein spielt der Trommelaffe vor, und es wird jede Runde ein Ton mehr.
## Zu zweit bis zu fünft geht es reihum: wer vorspielt, denkt sich selbst etwas aus. Drei Bananen sind da, bei jedem Fehler isst der Affe eine.
## Der Host führt durch das Spiel (stand), Töne kommen von jedem selbst (req_ton) und gehen an alle (klang). Hängt unter bandmehr.gd, Name "Frage".

const SATZ := preload("res://bandsatz.gd")
const BANANEN := 3
const TON_S := 0.62             # so schnell spielt der Affe am Anfang
const DENK_S := 7.0             # so lange darf man für den nächsten Ton überlegen
const LANG_MAX := 16
const STIMMEN := [0, 3, 7, 12]  # klingt in jeder Reihenfolge gut
const AFFE_HOCH := [0.75, 0.95, 1.15, 1.45]
const JUBEL := 5                # nach so vielen Runden gibt es Konfetti

var main: Node
var fk: Node
var an := false
var d := {}                     # {ph, wer: ist dran, von: hat vorgespielt (0 = Affe), n: Länge, k: schon gespielt, runde, ban, rek}
# Host
var folge: Array = []
var i := 0
var t := 0.0
var allein := true
var ph_alt := ""
var gehoert: Array = []         # die Töne dieser Runde, wie sie hier angekommen sind (Prüfung zu zweit)


func _spieler() -> Array:
	var l: Array = fk.bandheld.wer.keys()
	l.sort_custom(func(a, b): return fk.bandheld.wer[a][1] < fk.bandheld.wer[b][1])
	return l


func rekord(n: int) -> Array:
	return main.prog.get("bandmehr", {}).get("frage", {}).get(str(n), [0, ""])


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_start() -> void:
	if multiplayer.is_server():
		starten(main._sender())


func starten(s: int) -> bool:
	var b: Node = fk.bandheld
	if an or b.fremd() or main.band_pause():
		return false
	if b.mitten_drin() != "":
		main._tell(s, b.mitten_drin())
		return false
	an = true   # sonst fängt platz_geben gleich ein Lied an
	if not b.wer.has(s):
		var frei: Array = [SATZ.RONNY, SATZ.FRITZ, SATZ.FINE, SATZ.TIKI, SATZ.BONGO].filter(func(w): return not b.wer.values().any(func(v): return v[0] == w))
		if frei.is_empty() or not b.platz_geben(s, frei[0], 0, -1, false):
			an = false
			return false
	b.uebt = 0
	if main.juke.playing:
		main.stop_song.rpc()
	folge = []
	d = {"runde": 0, "ban": BANANEN}
	_runde(true)
	return true


func _sag(neu: Dictionary) -> void:
	d.merge(neu, true)
	stand.rpc(d)


## weiter: eine neue Aufgabe, sonst dieselbe noch einmal
func _runde(weiter: bool) -> void:
	var l := _spieler()
	if l.is_empty():
		_aus()
		return
	allein = l.size() == 1
	i = 0
	t = 1.1
	var rek: int = int(rekord(l.size())[0])
	if allein:
		if weiter:
			var z := randi() % 4
			if folge.size() > 1 and folge[-1] == z and folge[-2] == z:
				z = (z + 1 + randi() % 3) % 4
			folge.append(z)
			if folge.size() == 1:
				folge.append((z + 1 + randi() % 3) % 4)
		_sag({"ph": "affe", "wer": l[0], "von": 0, "n": folge.size(), "k": 0, "rek": rek})
	else:
		folge = []
		var r: int = int(d.runde) + BANANEN - int(d.ban)
		_sag({"ph": "vor", "wer": l[r % l.size()], "von": l[r % l.size()], "nach": l[(r + 1) % l.size()], "n": mini(LANG_MAX, 2 + int(d.runde) / 2), "k": 0, "rek": rek})
		t = DENK_S * 1.6


@rpc("any_peer", "call_local", "reliable")
func req_ton(s: int) -> void:
	if multiplayer.is_server():
		gespielt(main._sender(), s)


func gespielt(p: int, s: int) -> void:
	if not an or s < 0 or s > 3 or p != int(d.get("wer", 0)) or not d.ph in ["vor", "nach"]:
		return
	klang.rpc(p, s)
	if d.ph == "vor":
		folge.append(s)
		t = DENK_S
		if folge.size() >= int(d.n):
			_nach()
		else:
			_sag({"k": folge.size()})
		return
	if s != folge[i]:
		_falsch()
		return
	i += 1
	t = DENK_S
	if i < folge.size():
		_sag({"k": i})
		return
	t = 1.3
	_sag({"ph": "gut", "k": i, "runde": int(d.runde) + 1})


func _nach() -> void:
	i = 0
	t = DENK_S
	_sag({"ph": "nach", "wer": d.wer if allein else d.nach, "k": 0})


func _falsch() -> void:
	t = 1.9
	_sag({"ph": "falsch", "ban": int(d.ban) - 1})


func _aus() -> void:
	an = false
	d = {}
	stand.rpc({})


func _ende() -> void:
	var l := _spieler()
	var neu: bool = int(d.runde) > int(rekord(l.size())[0])
	if neu:
		var g: Dictionary = fk.bandmehr.daten()
		g.frage[str(l.size())] = [int(d.runde), " + ".join(l.map(func(p): return main._pname(p))).left(80)]
		fk.bandmehr.merken(g)
	t = 5.0
	_sag({"ph": "neu" if neu else "ende"})


func tick(delta: float) -> void:
	if not an:
		return
	var l := _spieler()
	if l.is_empty() or main.band_pause():
		_aus()
		return
	if d.ph in ["vor", "nach", "affe"] and (not int(d.wer) in l or d.ph == "vor" and not int(d.nach) in l):   # einer ist gegangen: die Runde fängt neu an
		_runde(false)
		return
	if d.ph in ["affe", "nach"] and allein and l.size() > 1:   # einer kommt dazu: ab jetzt geht es reihum
		_runde(true)
		return
	t -= delta
	if t > 0.0:
		return
	match d.ph:
		"affe":
			if i < folge.size():
				klang.rpc(0, folge[i])
				i += 1
				t = maxf(0.34, TON_S - 0.02 * int(d.runde)) * (1.5 if i == folge.size() else 1.0)
			else:
				_nach()
		"vor":   # ihm fällt nichts ein: der Affe hilft mit einem Ton
			folge.append(randi() % 4)
			klang.rpc(0, folge[-1])
			t = DENK_S * 0.5
			if folge.size() >= int(d.n):
				_nach()
			else:
				_sag({"k": folge.size()})
		"nach":
			_falsch()
		"gut":
			_runde(true)
		"falsch":
			if int(d.ban) <= 0:
				_ende()
			else:
				_runde(false)
		_:
			_aus()


# ---------------------------------------------------------------- Alle Rechner

func fuer_neue(id: int) -> void:
	if an:
		stand.rpc_id(id, d)


@rpc("authority", "call_local", "reliable")
func stand(neu: Dictionary) -> void:
	var alt: String = ph_alt   # beim Host steht in d schon das Neue
	d = neu
	if not an and not neu.is_empty() or ph_alt == "" and not neu.is_empty():   # die Scheiben vom letzten Lied sind weg
		for ba in fk.bandheld.bahnen.values():
			ba.l = null
			ba.fertig = true
			ba.n.leeren()
	an = not neu.is_empty()
	if neu.get("ph", "") in ["affe", "vor"] and int(neu.k) == 0:
		gehoert = []
	ph_alt = neu.get("ph", "")
	if headless() or not an or not fk.bandheld.spiele or alt == neu.ph:
		return
	match neu.ph:
		"gut":
			main.play_sfx("perfekt", null, -8.0)
			if int(neu.runde) % JUBEL == 0:
				fk.bandheld.frei.gefeiert(int(neu.wer), true)
		"falsch":
			main.play_sfx("br_affe", main.drum_p, -5.0, 1.15)
			main.play_sfx("biss", main.drum_p, -4.0)
			fk.banddschungel.ohren_zu()
		"neu":
			main.play_sfx("fanfare", null, -6.0)
			fk.bandshow.feuerwerk(4)
		"ende":
			main.play_sfx("klatsch", main.drum_p, -2.0)


func headless() -> bool:
	return DisplayServer.get_name() == "headless"


## p spielt diese Saite, 0 = der Affe. Sein eigener Druck klingt schon vorher (druck)
@rpc("authority", "call_local", "reliable")
func klang(p: int, s: int) -> void:
	gehoert.append(s)
	if headless() or not fk.bandheld.spiele or p == main._my_id():
		return
	var b: Node = fk.bandheld
	if p == 0:
		main.play_sfx("bongo", main.drum_p, 0.0, AFFE_HOCH[s], true)
		main.play_sfx("holzblock", main.drum_p, -9.0, AFFE_HOCH[s], true)
		fk.bandshow.affen[s]["links" if i % 2 == 0 else "rechts"] = 1.0
	else:
		_ton(p, s)
	if b.bahnen.has(main._my_id()):   # auf der eigenen Bahn sieht man, welche Saite es war
		b.bahnen[main._my_id()].n.treffer(s, true, false)


func _ton(p: int, s: int) -> void:
	if not fk.bandheld.wer.has(p):
		return
	var w: int = fk.bandheld.wer[p][0]
	var tief: int = {SATZ.RONNY: 33, SATZ.FRITZ: 57, SATZ.FINE: 69, SATZ.TIKI: 69, 15: 45, 16: 69}.get(w, 60)
	fk.bandheld.frei.klingt(p, s, [SATZ.CONGA, SATZ.TIEF, SATZ.MITTE, SATZ.HOCH][s] if w in [SATZ.BONGO, 10] else tief + STIMMEN[s])


## Aus bandheld.druck: ich drücke diese Saite
func druck(s: int) -> void:
	if not d.get("ph", "") in ["vor", "nach"] or int(d.wer) != main._my_id():
		main.play_sfx("klack", null, -14.0, 0.8)
		return
	_ton(main._my_id(), s)
	req_ton.rpc_id(1, s)


func _process(delta: float) -> void:
	if main and main.in_game and main.juke and multiplayer.is_server():
		tick(minf(delta, 0.2))


# ---------------------------------------------------------------- Bild

## Aus bandheld_bild._draw. true: die Mitte oben gehört diesem Spiel
func malen(a: Control, g: Vector2) -> bool:
	if not an or d.is_empty():
		return false
	var m := Vector2(g.x * 0.5, g.y * 0.2)
	var ich: int = main._my_id()
	var text := ""
	var c: Color = a.CREME
	var dran: bool = int(d.get("wer", 0)) == ich
	match d.ph:
		"affe":
			text = tr("Hör gut zu! Der Affe spielt vor.")
		"vor":
			text = tr("Spiel etwas vor! Denk dir etwas aus.") if dran else tr("%s spielt etwas vor. Hör gut zu!") % main._pname(int(d.wer))
		"nach":
			text = tr("Jetzt du! Spiel es nach.") if dran else tr("%s spielt es nach.") % main._pname(int(d.wer))
		"gut":
			text = tr("Genau richtig!")
			c = a.GOLD
		"falsch":
			text = tr("Hoppla! Der Affe isst eine Banane.") if int(d.ban) > 0 else tr("Die letzte Banane ist weg!")
		"neu":
			text = tr("Euer neuer Rekord: %d Runden!") % int(d.runde)
			c = a.GOLD
		"ende":
			text = tr("Ihr habt %d Runden geschafft. Der Affe klatscht!") % int(d.runde)
	if dran and d.ph in ["vor", "nach"]:
		c = a.GOLD
	a._text(text, m, 28 if main.mobile else 34, c, true)
	if d.ph in ["affe", "vor", "nach", "gut", "falsch"]:   # ein Punkt je Ton
		var n: int = d.n
		var breit := minf(34.0, 420.0 / n)
		for k in n:
			var o := m + Vector2((k - (n - 1) * 0.5) * breit, 36)
			a.draw_circle(o, breit * 0.36, Color(0.2, 0.1, 0.04))
			a.draw_circle(o, breit * 0.27, a.GOLD if k < int(d.k) else Color(0.5, 0.36, 0.24))
	for k in BANANEN:
		var o := m + Vector2((k - 1) * 44.0, 78)
		var voll: bool = k < int(d.ban)
		a.draw_arc(o - Vector2(0, 12), 16.0, 0.35, PI - 0.35, 10, Color(0.2, 0.1, 0.04), 13.0)
		a.draw_arc(o - Vector2(0, 12), 16.0, 0.42, PI - 0.42, 10, Color(1.0, 0.84, 0.2) if voll else Color(0.4, 0.3, 0.2), 8.0)
	a._text(tr("Runde %d") % (int(d.runde) + 1) + ("     " + tr("Euer Rekord: %d") % int(d.rek) if int(d.get("rek", 0)) > 0 else ""), m + Vector2(0, 118), 19, a.CREME, true)
	return true


func kachel(o: Control) -> void:
	var g: Node = main.guistil
	var r := rekord(1)
	var l := []
	if int(r[0]) > 0:
		l.append(tr("Allein: %d Runden, %s") % [int(r[0]), g.roh(str(r[1]))])
	for n in range(2, 6):
		if int(rekord(n)[0]) > 0:
			l.append(tr("Zu %d: %d Runden, %s") % [n, int(rekord(n)[0]), g.roh(str(rekord(n)[1]))])
	g.kachel(o, "bi_frage", g.GOLD, "Frage und Antwort", tr("Der Affe spielt etwas vor, und du spielst es nach. Mit Freunden spielt ihr euch gegenseitig etwas vor.") + ("\n" + "\n".join(l) if not l.is_empty() else ""),
		[["Hier läuft es schon" if an else "Spielen", not an, func():
			main.open_overlay("")
			req_start.rpc_id(1)]], "card")


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var b: Node = fk.bandheld
	var ich: int = main._my_id()
	var merk := [b.wer, an, d, folge]
	b.wer = {ich: [SATZ.RONNY, 0, 0, 0]}
	an = true
	folge = []
	d = {"runde": 0, "ban": BANANEN}
	_runde(true)
	for r in 6:
		var n := 0
		while an and d.ph != "nach" and n < 400:
			tick(0.1)
			n += 1
		if d.get("ph", "") != "nach" or folge.size() != r + 2:
			f.append("bandfrage: Runde %d hat %d Töne, %s" % [r, folge.size(), d])
			break
		gespielt(77, folge[0])   # ein anderer darf nicht dazwischenspielen
		for s in folge.duplicate():
			gespielt(ich, s)
		if d.ph != "gut" or int(d.runde) != r + 1:
			f.append("bandfrage: richtig gespielt zählt nicht %s" % [d])
			break
	for x in 3:
		var n := 0
		while an and d.ph != "nach" and n < 400:
			tick(0.1)
			n += 1
		if an:
			gespielt(ich, (int(folge[0]) + 1) % 4)
	tick(3.0)
	if d.get("ph", "") != "neu" or int(rekord(1)[0]) != 6:
		f.append("bandfrage: Rekord falsch %s %s" % [d, rekord(1)])
	tick(9.0)
	if an:
		f.append("bandfrage: hört nicht auf")
	b.wer = {ich: [SATZ.RONNY, 0, 0, 0], 77: [SATZ.FRITZ, 1, 0, 0]}
	an = true
	d = {"runde": 0, "ban": BANANEN}
	_runde(true)
	var erster: int = d.wer
	gespielt(erster, 2)
	gespielt(erster, 0)
	if d.ph != "nach" or int(d.wer) == erster:
		f.append("bandfrage: zu zweit ist der andere nicht dran %s" % [d])
	gespielt(int(d.wer), 2)
	gespielt(int(d.wer), 0)
	tick(2.0)
	if d.get("ph", "") != "vor" or int(d.wer) == erster:
		f.append("bandfrage: zu zweit wird nicht gewechselt %s" % [d])
	b.wer = {ich: [SATZ.RONNY, 0, 0, 0]}
	tick(0.1)
	if d.get("ph", "") != "affe":
		f.append("bandfrage: einer geht, und es bleibt stehen %s" % [d])
	b.wer = {}
	tick(0.1)
	if an:
		f.append("bandfrage: läuft ohne Spieler weiter")
	b.wer = merk[0]
	an = merk[1]
	d = merk[2]
	folge = merk[3]
	return f
