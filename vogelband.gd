extends "res://fernort.gd"
## Runde 215: die Goldschnäbel, eine eingebildete Vogelband auf ihrer eigenen Bühne in Zone 7 (Modelle: art/vogelband215.py).
## Sie behaupten, sie seien besser. Drei Runden lang spielen sie etwas vor, und wer sie herausfordert, spielt es auf den vier Saiten nach
## (viersaiten.gd). Zu mehreren zählt der Beste. Nach der dritten Runde spielen alle ein Lied zusammen, und die Vögel sind Freunde: ein zweites
## Schild hängt an der Bühne, und sie kommen zum Insel-Konzert (inselkonzert.gd).
## Der Host führt durch den Abend (phase), jeder Rechner zählt seine eigenen Treffer. Bleibt: prog.vogelband {r: geschaffte Runden, f: 1 = Freunde, n}

const BOX := preload("res://musikbox.gd")
const PASSANTEN := preload("res://passanten.gd")
const FREI := preload("res://bandfrei.gd")
const SATZ := preload("res://bandsatz.gd")
const VOEGEL_BILD := preload("res://goldschnaebel.gd")
const G := "vogelband215"
const PLATZ := AABB(Vector3(-6.6, 0, -6.6), Vector3(13.2, 6.0, 13.2))
const BUEHNE := Vector3(0, 0, 1.7)
const OBEN := 0.42
const RUNDEN := 3
const BPM := [92.0, 104.0, 116.0]
const FENSTER_MS := 190          # so nah am Schlag zählt ein Ton
const ZUSTEIGEN_MS := 4500
const ANSAGE_MS := 4200
const URTEIL_MS := 6500
const FEST_MS := 46000
const SAETZE := 3                # so viele Stücke zum Nachspielen je Runde
const NOETIG := 0.6              # so viel vom Vorgespielten reicht
const LEICHTER := 0.12           # nach jedem Fehlversuch reicht so viel weniger
## Achtel im Takt, je Runde drei Rhythmen
const RHYTHMUS := [
	[[0, 4, 8, 12], [0, 4, 8, 10], [0, 4, 6, 8]],
	[[0, 2, 4, 8, 10, 12], [0, 3, 6, 8, 12], [0, 4, 6, 8, 10, 12]],
	[[0, 2, 3, 4, 8, 10, 12], [0, 3, 6, 8, 11, 14], [0, 2, 4, 6, 8, 10, 11, 12]]]
const GRUNDTON := [0, 5, 7]      # Harmonie von Stück eins, zwei und drei
const DREIKLANG := [0, 4, 7, 12] # die vier Saiten
## [Musiker, Name, Bild, tiefster Ton]
const INSTR := [[SATZ.FRITZ, "Gitarre", "item_gitarre", 60], [SATZ.RONNY, "Bass", "mu_geige", 36], [SATZ.TIKI, "Flöte", "mu_floete", 72], [SATZ.FINE, "Marimba", "mu_trichter", 72]]
## [Name, Bild, Sprüche vorher, Sprüche als Freund]
const VOEGEL := [
	["Prinz Pavo", "vogel_pavo", ["Schau ruhig her. Ich bin heute besonders schön.", "Applaus bitte erst nach dem Lied. Oder jetzt. Oder immer.", "Ich habe den Mond gefragt. Er findet mich auch toll."],
		["Früher habe ich nur mir zugehört. Ihr klingt besser!", "Ich habe ein Lied über euch geschrieben. Es ist sehr lang.", "Mein Rad mache ich heute nur für euch auf."]],
	["Flora", "vogel_flora", ["Mein Bass ist ein Herz. Dein Bass ist ein Bass.", "Die Brille trage ich, weil ich so strahle.", "Ich stehe auf einem Bein. Das kann nicht jeder."],
		["Bass-Freunde für immer! Zupf doch mal mit.", "Ohne euch ist es hier so still. Und ich mag es gar nicht still.", "Ich habe die Brille abgenommen. Ach nein, doch nicht."]],
	["Tok", "vogel_tok", ["Ich trommle mit dem Schnabel. Hände sind was für Anfänger.", "Tok tok tok. Das war schon ein ganzes Lied.", "Mich hört man drei Zonen weit!"],
		["Tok! Das heißt: Schön, dass du da bist.", "Ich habe euch einen Baum gestimmt. Welchen, verrate ich nicht.", "Mein Kopf brummt. Das war es wert!"]]]
## Ansage je Runde: [Vogel, Satz]
const ANSAGE := [[0, "Wir sind die Goldschnäbel, die beste Band der Welt! Spiel das mal nach. Falls du kannst."],
	[1, "Das war nur Glück! Jetzt kommt etwas Schweres. Mein Bass lacht schon."],
	[2, "Tok! Jetzt trommle ich mit. Da kommt keiner hinterher!"]]
const GUT := [[0, "Hm. Das war fast so schön wie wir. Aber nur fast!"], [1, "Meine Brille ist beschlagen. Vor Staunen! Äh, vor Nebel."],
	[0, "Das war besser als wir. So etwas habe ich noch nie gesagt. Es tut gar nicht weh!"]]
const SCHADE := [[1, "Siehst du? Schön sein und schön spielen, das können nur wir. Na los, noch einmal!"], [2, "Tok, daneben! Ich spiele es dir noch einmal vor. Ganz langsam bin ich aber nicht."],
	[0, "Ach komm. Hör genau hin, dann schaffst du es. Das habe ich aber nicht gesagt!"]]
const FEST_SATZ := "Spielen wir eins zusammen? Allein ist es ehrlich gesagt ein bisschen langweilig."

var phase := ""                  # "" Ruhe, warte (andere steigen noch ein), runde, urteil, fest
var runde := 0
var saat := 0
var gut := false                 # Urteil der letzten Runde
var t0 := 0
var spieler := {}                # Spieler -> {w, i, stoss}. bandheld.arme nimmt w und stoss für das Instrument in der Hand
var lied := ""
# Host
var versuche := 0
var erg := {}                    # Spieler -> Treffer dieser Runde
var spruch_t := 6.0
# mein Spiel
var getroffen := {}              # Stück * 100 + Note -> true
var daneben := 0
var geschickt := false
var oft := 0
var saite := -1
var letzt := -9999
# Bild
var voegel: RefCounted
var lampen: Array = []
var hell_ := [0.0, 0.0, 0.0, 0.0]
var schild2: Node3D
var box: Node3D
var leute_: RefCounted
var achtel := -1


func _init() -> void:
	_fern("vogelband", 7, 6.6, "Bühne der Goldschnäbel", "Lumi: Hörst du das? Da vorne singt jemand, und er findet sich selbst ganz toll.")


func stand_() -> Dictionary:
	return main.prog.get("vogelband", {})


func freunde() -> bool:
	return int(stand_().get("f", 0)) > 0


func geschafft() -> int:
	return clampi(int(stand_().get("r", 0)), 0, RUNDEN)


func alter() -> int:
	return Time.get_ticks_msec() - t0


# ---------------------------------------------------------------- Noten: überall gleich, aus einer Zahl

## Stück k der Runde r: [[Achtel 0 bis 15, Saite 0 bis 3], ...]
static func stueck(zahl: int, r: int, k: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = zahl * 64 + r * 8 + k
	var s := rng.randi_range(0, 3)
	var a := []
	for x_ in RHYTHMUS[r][(zahl + k) % 3]:
		a.append([x_, s])
		var schritt: int = [1, -1, 1, -1, 2, -2, 0][rng.randi_range(0, 3 if r == 0 else 6)]
		s = s + schritt if s + schritt in [0, 1, 2, 3] else s - schritt
		s = clampi(s, 0, 3)
	return a


static func achtel_ms(r: int) -> float:
	return 30000.0 / BPM[r]


## Beginn von Stück k: erst spielen die Vögel zwei Takte, dann zwei Takte wir
static func beginn(r: int, k: int, wir: bool) -> float:
	return ANSAGE_MS + achtel_ms(r) * (8 + k * 32 + (16 if wir else 0))


static func runde_ms(r: int) -> float:
	return beginn(r, SAETZE, false) + 900.0


static func noten(zahl: int, r: int) -> int:
	var n := 0
	for k in SAETZE:
		n += stueck(zahl, r, k).size()
	return n


func noetig() -> int:
	return ceili(noten(saat, runde) * maxf(0.3, NOETIG - LEICHTER * versuche))


# ---------------------------------------------------------------- Host

## i: 0 bis 3 mit diesem Instrument (los oder dazu), 4 bis 7 nur ein Lied zusammen (Freunde), 9 aufhören
func tat(s: int, i: int) -> void:
	if i == 9:
		_raus(s)
		return
	if i < 0 or i > 7 or spieler.has(s) or phase == "urteil":
		return
	var neu_ := phase == ""
	spieler[s] = {"w": INSTR[i % 4][0], "i": i % 4, "stoss": [0.0, 0.0, 0.0, 0.0]}
	if neu_ and i >= 4 and freunde():
		_fest()
	elif neu_:
		versuche = 0
		runde = geschafft() if geschafft() < RUNDEN else 0
		_phase("warte")
	else:
		_phase(phase, alter())


func _raus(s: int) -> void:
	if not spieler.erase(s):
		return
	erg.erase(s)
	if spieler.is_empty():
		_phase("")
	else:
		_phase(phase, alter())


func _phase(p: String, ab_ := 0) -> void:
	var wer := {}
	for s in spieler:
		wer[s] = spieler[s].i
	melde("stand", [p, runde, saat, ab_, wer, gut, lied, versuche])


func _fest() -> void:
	var l: Array = fk.bandheld.lieder()
	lied = l[randi() % l.size()]
	_phase("fest")


func host(_delta: float) -> void:
	if phase == "":
		return
	for s in spieler.keys():
		var p = main._player(s)
		if p == null or main._flat(p.global_position).distance_to(node.position) > radius + 7.0:
			_raus(s)
	match phase:
		"warte":
			if alter() > ZUSTEIGEN_MS:
				_runde()
		"runde":
			if alter() > runde_ms(runde) + 1500 or (alter() > runde_ms(runde) and spieler.keys().all(func(s): return erg.has(s))):
				_urteil()
		"urteil":
			if alter() > URTEIL_MS:
				if gut and runde >= RUNDEN:
					_fest()
				else:
					_runde()
		"fest":
			if alter() > FEST_MS + BOX.VORLAUF + 400:
				_freunde()


func _runde() -> void:
	saat = randi() % 100000
	erg = {}
	_phase("runde")


## Zu mehreren zählt der Beste, so hält keiner die anderen auf
func _urteil() -> void:
	gut = not erg.is_empty() and int(erg.values().max()) >= noetig()
	if gut:
		runde += 1
		versuche = 0
		var d := stand_().duplicate()
		d["r"] = maxi(int(d.get("r", 0)), runde)
		_merken(d)
	else:
		versuche += 1
	_phase("urteil")


func _merken(d: Dictionary) -> void:
	main.prog["vogelband"] = d
	main.sync_prog.rpc(main.prog)


func _freunde() -> void:
	var d := stand_().duplicate()
	var neu_ := not freunde()
	d["f"] = 1
	d["r"] = RUNDEN
	d["n"] = int(d.get("n", 0)) + 1
	_merken(d)
	var da: Array = spieler.keys().map(func(s): return main._player(s)).filter(func(p): return p != null)
	for p in da:
		fk.erfahrung.geben(p.peer_id, "lied")
	if neu_:
		main._send_team(0, "Die Goldschnäbel sind jetzt eure Freunde! Wenn ihr ein richtig großes Konzert gebt, spielen sie mit.")
	lohn(da, "honig", 2, "Prinz Pavo schenkt dir etwas. Er sagt, es ist von der ganzen Band.")
	spieler = {}
	_phase("")


@rpc("any_peer", "call_local", "reliable")
func req_ergebnis(r: int, n: int) -> void:
	var s: int = main._sender()
	if multiplayer.is_server() and phase == "runde" and r == runde and spieler.has(s):
		erg[s] = clampi(n, 0, noten(saat, runde))


func fuer_neue(id: int) -> void:
	if phase != "":
		var wer := {}
		for s in spieler:
			wer[s] = spieler[s].i
		fx_rpc.rpc_id(id, "stand", [phase, runde, saat, alter(), wer, gut, lied, versuche])


# ---------------------------------------------------------------- Alle Rechner

## Der Stand gilt auch, wenn die Bühne gerade nicht gebaut ist
@rpc("authority", "call_local", "reliable")
func fx_rpc(was: String, d: Array) -> void:
	if was != "stand":
		super(was, d)
		return
	var war := phase
	phase = d[0]
	runde = d[1]
	saat = d[2]
	t0 = Time.get_ticks_msec() - int(d[3])
	gut = d[5]
	lied = d[6]
	versuche = d[7]
	var ich: int = main._my_id()
	var war_dabei := spieler_da.has(ich)
	var wer := {}
	for s in d[4]:
		var i: int = clampi(d[4][s], 0, INSTR.size() - 1)
		wer[s] = {"w": INSTR[i][0], "i": i, "stoss": [0.0, 0.0, 0.0, 0.0]}
	spieler = wer
	spieler_da = wer.duplicate()
	if wer.has(ich) and not war_dabei:
		_ich_an()
	elif not wer.has(ich) and war_dabei:
		fk.viersaiten.lass(self)
		schau_zeigen(false)
	if int(d[3]) == 0 or war != phase:
		getroffen = {}
		daneben = 0
		geschickt = false
		achtel = -1
		letzt = -9999
		saite = -1
		if drin:
			_auftakt(war)


var spieler_da := {}             # wie spieler, aber nur aus dem letzten Stand (der Host ändert spieler schon vorher)


## Alle stehen nebeneinander vor der Bühne und schauen hin
static func steht(k: int) -> Vector3:
	return Vector3([0.0, 1.5, -1.5, 3.0, -3.0, 0.8, -0.8, 2.3][k % 8], 0.05, -3.2 - 1.2 * int(k > 4))


func _ich_an() -> void:
	var lp = main.local_player
	lp.global_position = wo(steht(spieler.keys().find(main._my_id())))
	lp.velocity = Vector3.ZERO
	lp.yaw = node.global_rotation.y + PI
	lp.pitch = -0.12
	fk.viersaiten.nimm(self)


## Eine Phase fängt an: was die Vögel sagen und tun
func _auftakt(war: String) -> void:
	if box.laeuft:
		box.stopp()
	match phase:
		"warte":
			_spricht(0, "Du willst gegen uns spielen? Gegen UNS? Na gut. Wer mag, darf noch mitmachen." if not freunde() else "Noch einmal der Wettstreit? Oh ja! Diesmal strengen wir uns richtig an.", 4.4)
		"runde":
			var a: Array = ANSAGE[runde]
			_spricht(a[0], a[1], ANSAGE_MS * 0.001)
		"urteil":
			var s: Array = GUT[clampi(runde - 1, 0, 2)] if gut else SCHADE[versuche % SCHADE.size()]
			_spricht(s[0], s[1], URTEIL_MS * 0.001 - 0.5)
			if gut:
				ton("applaus", steht(0), -2.0)
				for k in 3:
					main.chips(wo(Vector3(k * 1.6 - 1.6, 1.8, -2.0)), fk.bandheld.BAHN.FARBEN[k], 14)
				_zuschauer(runde * 2)
				if runde >= RUNDEN:
					var nr_ := t0
					spaeter(3.6, func():
						if t0 == nr_:
							_spricht(1, FEST_SATZ, 3.0))
			else:
				ton("pop", BUEHNE, 0.0, 0.7)
		"fest":
			_zuschauer(6)
			var i: int = fk.bandheld.lieder().find(lied)
			if i >= 0:
				box.los(lied, fk.bandheld.BN.laenger(fk.bandheld._noten(i)), maxi(1, alter()))
		"":
			if war == "fest" and freunde():
				ton("applaus", steht(0), 0.0)
				_spricht(0, "Meine Freunde! So ein schönes Wort. Bis morgen, ja?", 5.0)
				for k in 4:
					main.chips(wo(Vector3(k * 1.5 - 2.2, 2.0, -1.4)), fk.bandheld.BAHN.FARBEN[k], 18)
				if schild2:
					schild2.visible = true
					pop(schild2, 0.3, 0.8)
			elif war != "":
				_spricht(2, "Tok? Schon fertig? Na, wir sind ja immer da.", 3.5)
			var l := leute_
			spaeter(5.0, func():
				if phase == "":
					for f in l.liste:
						l.schick(f, f.n.position + (f.n.position - node.position).normalized() * 14.0, true))


func _spricht(i: int, text: String, sek: float) -> void:
	sagt(voegel.alle[i], voegel.HOCH[i], text, sek)
	spruch_t = sek + 9.0


## Neugierige Zuschauer am Rand, sie kommen mit jeder Runde
func _zuschauer(n: int) -> void:
	n = mini(n, 4 if main.mobile else 6)
	leute_.hin = wo(BUEHNE)
	while leute_.liste.size() < n:
		var k: int = leute_.liste.size()
		var ziel := Vector3((5.0 + 0.5 * (k / 2 % 2)) * (1.0 if k % 2 else -1.0), 0, -3.2 + 1.7 * (k / 2))
		leute_.dazu(k + 1, wo(ziel * 2.4), wo(ziel), 0.4 * k)


# ---------------------------------------------------------------- Mein Spiel

func aufhoeren() -> void:
	will(9)


## Auf welche Note passt ein Druck? [Stück, Nummer] oder []
func passt(st: int, t: float) -> Array:
	for k in SAETZE:
		var a := stueck(saat, runde, k)
		for j in a.size():
			if a[j][1] == st and not getroffen.has(k * 100 + j) and absf(t - beginn(runde, k, true) - a[j][0] * achtel_ms(runde)) < FENSTER_MS:
				return [k, j]
	return []


func zupf(st: int, an: bool) -> void:
	var ich: int = main._my_id()
	if not an or not spieler.has(ich) or not phase in ["runde", "fest"]:
		return
	var m: Dictionary = spieler[ich]
	var t := alter()
	if t - letzt < 80:
		return
	var p := 60
	if phase == "fest":
		if box == null or box.lied.is_empty():
			return
		oft = oft + 1 if st == saite and t - letzt < 420 else 0
		p = FREI.ton(box.lied, m.w, st, box.jetzt(), INSTR[m.i][3], oft)
	else:
		var meine: float = t - float(main.cfg.get("band_versatz", 0.0))
		var k := clampi(int((meine - beginn(runde, 0, false)) / (achtel_ms(runde) * 32.0)), 0, SAETZE - 1)
		p = INSTR[m.i][3] + GRUNDTON[k] + DREIKLANG[st]
		if meine > beginn(runde, 0, true) - FENSTER_MS:
			var e := passt(st, meine)
			if e.is_empty():
				daneben += 1
			else:
				getroffen[e[0] * 100 + e[1]] = true
	letzt = t
	saite = st
	_klingt(ich, st, p)
	ton_rpc.rpc(st, p)


@rpc("any_peer", "call_remote", "unreliable_ordered")
func ton_rpc(st: int, p: int) -> void:
	_klingt(multiplayer.get_remote_sender_id(), clampi(st, 0, 3), clampi(p, 0, 110))


func _klingt(s: int, st: int, p: int) -> void:
	if spieler.has(s):
		spieler[s].stoss[st] = 1.0
		if drin:
			hell_[st] = 1.0
			box.db = 2.0
			box._ton(spieler[s].w, p, 420, 100 | SATZ.LEAD)
			box.db = 0.0


func _process(delta: float) -> void:
	super(delta)
	if main == null or not main.in_game or phase == "" or main.local_player == null:
		return
	for s in spieler:
		for i in 4:
			spieler[s].stoss[i] = maxf(0.0, spieler[s].stoss[i] - delta * 6.0)
	var ich: int = main._my_id()
	if not spieler.has(ich):
		return
	if phase == "runde" and not geschickt and alter() > runde_ms(runde) - 300:
		geschickt = true
		req_ergebnis.rpc_id(1, runde, getroffen.size())
	schau_zeigen(true, 760.0, 150.0 if main.mobile else 214.0)


# ---------------------------------------------------------------- Bühne und Vögel

func aufbau() -> void:
	fk.teil(drin, G, "Buehne", BUEHNE)
	saeule(2.8, OBEN, BUEHNE)
	fk.kollision(drin, [[Vector3(5.2, 3.2, 0.5), BUEHNE + Vector3(0, 1.9, 2.2)], [Vector3(1.0, 1.8, 0.5), Vector3(-3.7, 0.9, 0.9)], [Vector3(0.7, 0.5, 0.5), Vector3(3.5, 0.25, 0.4)]])
	var s: Node3D = fk.teil(drin, G, "Schild", BUEHNE + Vector3(0, 3.75, 1.95))
	fk.schild(s, "DIE GOLDSCHNÄBEL", Vector3(0, 0, -0.075), 66, Color(0.45, 0.12, 0.2))
	schild2 = fk.teil(drin, G, "SchildFreunde", BUEHNE + Vector3(0, 3.12, 1.86))
	fk.schild(schild2, "und Freunde", Vector3(0, 0, -0.07), 50, Color(0.3, 0.14, 0.05))
	schild2.visible = freunde()
	fk.teil(drin, G, "Spiegel", Vector3(-3.7, 0, 0.9), 0.5)
	fk.teil(drin, G, "Fanpost", Vector3(3.5, 0, 0.4), -0.4)
	lampen = []
	for i in 4:
		var p := BUEHNE + Vector3(1.35 - 0.9 * i, OBEN, -2.35)   # von vorne gesehen links Rot, wie auf der Notenbahn
		fk.teil(drin, G, "LampeFuss", p)
		var l: MeshInstance3D = fk.teil(drin, G, "LampeGlas", p)
		var m := StandardMaterial3D.new()
		m.albedo_color = fk.bandheld.BAHN.FARBEN[i]
		m.emission_enabled = true
		m.emission = m.albedo_color
		l.material_override = m
		l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lampen.append(l)
	voegel = VOEGEL_BILD.new(fk, gelenk(BUEHNE + Vector3(0, OBEN, 0)))
	box = BOX.new()
	drin.add_child(box)
	box.position = BUEHNE + Vector3(0, 1.2, 0)
	box.bauen(main, 14, 7.0, 34.0)
	box.bis = FEST_MS
	leute_ = PASSANTEN.new(main)
	drin.tree_exiting.connect(leute_.leeren)
	if phase == "fest":   # erst jetzt hergekommen, das Lied läuft schon
		_auftakt("fest")


## Vorspielen: jede Achtel genau einmal, auch wenn ein Bild länger dauert
func _spielt_vor() -> void:
	var ms := achtel_ms(runde)
	var jetzt := int(floorf((alter() - ANSAGE_MS) / ms))
	while achtel < jetzt:
		achtel += 1
		if jetzt - achtel > 1 or achtel >= 8 + SAETZE * 32:
			continue
		var a := achtel - 8
		if a < 0:   # vier Schläge zum Einzählen
			if achtel % 2 == 0:
				box._ton(SATZ.BONGO, 5, 100, 90)
				voegel.klopf = 1.0
			continue
		var k := a / 32
		var i := a % 32
		if i % 4 == 0:
			box._ton(SATZ.RONNY, 36 + GRUNDTON[k] + (7 if i % 8 == 4 else 0), int(ms * 3.0), 78)
			voegel.zupf = 1.0
		if i % 2 == 0 or runde == 2:
			box._ton(SATZ.BONGO, 0 if i % 4 == 0 else 5, 100, 70 if i % 2 == 0 else 45)
			voegel.klopf = 1.0
		if i < 16:
			for e in stueck(saat, runde, k):
				if e[0] == i:
					box.db = 3.0
					box._ton(SATZ.ROSI, 72 + GRUNDTON[k] + DREIKLANG[e[1]], int(ms * 1.7), 100)
					box.db = 0.0
					hell_[e[1]] = 1.0
					voegel.singt = 1.0


func bild(delta: float) -> void:
	if phase == "runde":
		_spielt_vor()
	var feiert := phase == "fest"
	var puls: float = box.puls() if feiert else (alter() - ANSAGE_MS) / (achtel_ms(runde) * 2.0) if phase == "runde" and alter() > ANSAGE_MS else 0.0
	var schwung := sin(puls * PI)
	leute_.tick(delta, puls, 0.9 if feiert else 0.45, puls == 0.0)
	if feiert and puls > 0.0:   # die Vögel spielen beim gemeinsamen Lied einfach mit
		var s := int(puls * 2.0)
		if s != achtel:
			achtel = s
			voegel.klopf = 1.0
			voegel.zupf = 1.0 if s % 2 == 0 else 0.0
			voegel.singt = 1.0 if s % 4 < 3 else 0.0
	for i in 4:
		hell_[i] = maxf(0.0, hell_[i] - delta * 3.2)
		(lampen[i].material_override as StandardMaterial3D).emission_energy_multiplier = 0.25 + 2.6 * hell_[i]
		lampen[i].scale = Vector3.ONE * (1.0 + 0.14 * hell_[i])
	# Pavo macht das Rad auf, wenn er angibt oder feiert, und es fällt zusammen, wenn ihr gut wart
	var stolz := 1.0 if feiert or (phase == "runde" and alter() < ANSAGE_MS) or (phase == "urteil" and not gut) or (phase == "" and freunde()) else 0.55 if phase == "runde" else 0.12
	if phase == "" and not freunde():
		stolz = 1.0 if sin(uhr * 0.5) > 0.2 else 0.12
	voegel.bild(delta, schwung, stolz, feiert, phase == "urteil" and gut)
	schild2.rotation.z = 0.02 * sin(uhr * 1.1)
	spruch_t -= delta
	if phase == "" and spruch_t <= 0.0 and naechster(13.0) != Vector3.INF:
		var i := randi() % 3
		var l: Array = VOEGEL[i][3 if freunde() else 2]
		_spricht(i, l[randi() % l.size()], 4.0)


# ---------------------------------------------------------------- Anzeige

func malen(c: Control, g: Vector2) -> void:
	brett(c, Rect2(Vector2.ZERO, Vector2(g.x, 146.0)))
	var hf := Color(1.0, 0.95, 0.84)
	var t := alter()
	if phase != "runde" or t < ANSAGE_MS:
		var satz := tr("Gleich geht es los. Wer will, macht noch mit.")
		match phase:
			"runde":
				satz = tr("Runde %d von %d: Hör zu, dann spiel es nach.") % [runde + 1, RUNDEN]
			"urteil":
				satz = tr("Geschafft! Ihr habt %d von %d Runden gewonnen.") % [runde, RUNDEN] if gut else tr("Noch nicht ganz. Gleich spielen sie es noch einmal vor.")
			"fest":
				satz = tr("Alle zusammen! Spiel, was du willst, alles klingt gut.")
		schrift(c, satz, Vector2(20, 62), 25, hf, g.x - 40, HORIZONTAL_ALIGNMENT_CENTER)
		for i in RUNDEN:
			c.draw_circle(Vector2(g.x * 0.5 + (i - 1) * 46.0, 104), 15, Color(0.2, 0.1, 0.04))
			c.draw_circle(Vector2(g.x * 0.5 + (i - 1) * 46.0, 104), 11, Color(1.0, 0.8, 0.28) if i < (runde if phase != "fest" else RUNDEN) else Color(0.42, 0.27, 0.15))
	else:
		var ms := achtel_ms(runde)
		var a := (t - ANSAGE_MS) / ms - 8.0
		var k := clampi(int(a / 32.0), 0, SAETZE - 1)
		var i := a - k * 32.0
		var wir := i >= 15.4
		schrift(c, tr("Gleich ...") if a < 0.0 else tr("Jetzt du!") if wir else tr("Hör zu!"), Vector2(20, 32), 23, Color(1.0, 0.82, 0.3) if wir else hf)
		schrift(c, tr("%d getroffen, %d reichen") % [getroffen.size(), noetig()], Vector2(20, 32), 19, Color(0.62, 0.95, 0.5) if getroffen.size() >= noetig() else hf, g.x - 40, HORIZONTAL_ALIGNMENT_RIGHT)
		var x0 := 38.0
		var b := (g.x - 76.0) / 15.6
		for z in 4:
			c.draw_line(Vector2(20, 54 + z * 24), Vector2(g.x - 20, 54 + z * 24), Color(fk.bandheld.BAHN.FARBEN[z], 0.45), 3.0)
		var pos := i - 16.0 if wir else i
		for e in stueck(saat, runde, k).size():
			var no: Array = stueck(saat, runde, k)[e]
			var o := Vector2(x0 + no[0] * b, 54 + no[1] * 24)
			var f: Color = fk.bandheld.BAHN.FARBEN[no[1]]
			if not wir:
				if pos < no[0]:
					c.draw_circle(o, 5.0, Color(f, 0.35))
				else:
					c.draw_circle(o, 14.0, Color(0.1, 0.05, 0.02))
					c.draw_circle(o, 11.0 + 4.0 * maxf(0.0, 1.0 - (pos - no[0]) * 0.7), f)
			else:
				var ja: bool = getroffen.has(k * 100 + e)
				c.draw_circle(o, 14.0, Color(1.0, 0.85, 0.35) if ja else Color(0.1, 0.05, 0.02))
				c.draw_circle(o, 11.0, f if ja or pos < no[0] + FENSTER_MS / ms else Color(0.35, 0.3, 0.28))
		if pos >= -0.6:
			var x_ := x0 + clampf(pos, 0.0, 15.6) * b
			c.draw_line(Vector2(x_, 44), Vector2(x_, 136), Color(1.0, 0.82, 0.3) if wir else hf, 4.0)
	fk.viersaiten.malen(c, Vector2(g.x * 0.5, 151.0))


# ---------------------------------------------------------------- Ansprechen, Fenster

func target(_p: Vector3) -> Array:
	if drin and not spieler.has(main._my_id()) and fk.schaut(wo(BUEHNE + Vector3(0, 1.2, -0.6)), 6.2, 0.7):
		return ["vogelband"]
	return []


func prompt(_t: Array) -> String:
	return "[E] Mit den Goldschnäbeln spielen" if freunde() or phase != "" else "[E] Mit den eingebildeten Vögeln reden"


func use(_t: Array) -> void:
	fk.oeffnen(self, node.global_position)


func fill() -> void:
	var g: Node = main.guistil
	var o: Control = main.overlay_body
	main.overlay_title.text = "DIE GOLDSCHNÄBEL"
	g.hinweis(o, "Die Goldschnäbel sind eure Freunde. Spielt ein Lied zusammen, so oft ihr wollt." if freunde() else "Drei Vögel, eine Bühne und sehr viel Eitelkeit. Sie sagen, sie sind die beste Band der Welt. Zeigt ihnen, was ihr könnt!")
	var ka: PanelContainer = g.kachel(o, "sz_fern7", g.GOLD, "Der Wettstreit", "", [], "card", -1, true)
	g.balken(g.spalte(ka), geschafft(), RUNDEN, tr("%d von %d Runden gewonnen") % [geschafft(), RUNDEN])
	var ra: GridContainer = g.raster(o, 3)
	for v in VOEGEL:
		g.kachel(ra, v[1], g.GOLD, v[0], v[3 if freunde() else 2][0], [], "card_max" if freunde() else "card")
	g.hinweis(o, "Sie spielen kurz vor, und du spielst es auf vier Saiten nach. Such dir ein Instrument aus." if phase in ["", "warte"] else "Es läuft schon. Such dir ein Instrument aus und steig ein.")
	var r2: GridContainer = g.raster(o, 2)
	for i in INSTR.size():
		var kn := [["Herausfordern" if phase == "" else "Mitmachen", phase != "urteil", _los.bind(i)]]
		if freunde() and phase == "":
			kn = [["Lied zusammen", true, _los.bind(i + 4)], ["Wettstreit", true, _los.bind(i)]]
		g.kachel(r2, INSTR[i][2], g.GOLD, INSTR[i][1], "", kn)


func _los(i: int) -> void:
	main.open_overlay("")
	will(i)


# ---------------------------------------------------------------- Prüfen

func probe() -> Array:
	var f := []
	for r in RUNDEN:
		for z in 40:
			for k in SAETZE:
				var a := stueck(z, r, k)
				if a.any(func(e): return e[1] < 0 or e[1] > 3 or e[0] > 15) or a != stueck(z, r, k):
					f.append("vogelband: Stück %d %d %d ist falsch: %s" % [z, r, k, a])
	var war = main.prog.get("vogelband")
	main.prog.erase("vogelband")
	var vers: float = main.cfg.get("band_versatz", 0.0)
	main.cfg["band_versatz"] = 0.0
	tat(1, 1)
	if phase != "warte" or not spieler.has(1) or fk.viersaiten.wer != self:
		f.append("vogelband: geht nicht los (%s)" % phase)
	t0 -= ZUSTEIGEN_MS + 10
	host(0.1)
	var fehl := true
	for v in RUNDEN + 1:   # die erste Runde einmal verpatzt, dann alles getroffen
		if phase != "runde":
			f.append("vogelband: Runde %d kommt nicht, sondern %s" % [v, phase])
			break
		if not fehl:
			for k in SAETZE:
				for e in stueck(saat, runde, k):
					t0 = Time.get_ticks_msec() - int(beginn(runde, k, true) + e[0] * achtel_ms(runde))
					letzt = -9999
					zupf((e[1] + 1) % 4, true)   # falsche Saite zählt nicht
					letzt = -9999
					zupf(e[1], true)
			if getroffen.size() != noten(saat, runde):
				f.append("vogelband: %d von %d getroffen" % [getroffen.size(), noten(saat, runde)])
		t0 = Time.get_ticks_msec() - int(runde_ms(runde)) - 10
		_process(0.05)
		bild(0.05)
		host(0.1)
		if phase != "urteil" or gut == fehl:
			f.append("vogelband: Urteil %s in Runde %d" % [gut, v])
		if fehl and noetig() >= ceili(noten(saat, runde) * NOETIG):
			f.append("vogelband: nach einem Fehlversuch wird es nicht leichter")
		fehl = false
		t0 -= URTEIL_MS + 10
		host(0.1)
	if phase != "fest" or geschafft() != RUNDEN or freunde():
		f.append("vogelband: am Ende kein gemeinsames Lied (%s, %d)" % [phase, geschafft()])
	bild(0.05)
	t0 -= FEST_MS + BOX.VORLAUF + 500
	host(0.1)
	if not freunde() or phase != "" or fk.viersaiten.wer != null:
		f.append("vogelband: keine Freunde geworden")
	tat(1, 5)
	if phase != "fest":
		f.append("vogelband: Freunde spielen kein Lied zusammen")
	tat(1, 9)
	if phase != "" or not spieler.is_empty():
		f.append("vogelband: Aufhören geht nicht")
	main.cfg["band_versatz"] = vers
	main.prog.erase("vogelband")
	if war != null:
		main.prog["vogelband"] = war
	return f


func bilder() -> Array:
	var spielt := func(p: String, r: int, t: float):
		fk.viersaiten.wer = self
		spieler = {1: {"w": INSTR[1][0], "i": 1, "stoss": [0.0, 1.0, 0.0, 0.0]}}
		spieler_da = spieler
		main.local_player.global_position = wo(steht(0))
		main.local_player.yaw = node.global_rotation.y + PI
		gut = true
		if p == "fest":
			lied = fk.bandheld.lieder()[3]
		saat = 7
		fx_rpc("stand", [p, r, 7, int(t), {1: 1}, true, lied, 0])
		_auftakt(phase)
		await get_tree().create_timer(1.6).timeout
		for e in 5:
			getroffen[100 + e] = true
	return [["vb_buehne", Vector3(-1.4, 0.4, -6.2), Vector3(0, 1.7, 1.6), 0.42, func():
			phase = ""
			await get_tree().create_timer(2.0).timeout],
		["vb_nah", Vector3(2.6, 0.2, -3.4), Vector3(0.4, 1.4, 1.7), 0.42, Callable()],
		["vb_fenster", Vector3(0, 0.3, -4.4), Vector3(0, 1.4, 1.7), 0.42, func(): await fk.zeig_fenster(self, node.global_position)],
		["vb_vor", Vector3(0, 0.3, -5.4), Vector3(0, 1.4, 1.7), 0.42, spielt.bind("runde", 1, beginn(1, 1, false) + 700.0)],
		["vb_nach", Vector3(0, 0.3, -5.4), Vector3(0, 1.4, 1.7), 0.42, spielt.bind("runde", 1, beginn(1, 1, true) + 200.0)],
		["vb_urteil", Vector3(-3.0, 0.3, -5.6), Vector3(0, 1.4, 1.2), 0.42, spielt.bind("urteil", 3, 200.0)],
		["vb_fest", Vector3(1.5, 0.6, -6.4), Vector3(0, 1.6, 1.7), 0.78, func():
			main.prog["vogelband"] = {"r": 3, "f": 1, "n": 1}
			schild2.visible = true
			await spielt.call("fest", 0, 1000.0)
			await get_tree().create_timer(5.0).timeout]]
