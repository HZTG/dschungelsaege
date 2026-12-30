extends "res://leute215.gd"
## Pumpel, das Eichhörnchen mit Schulden (Modelle Rudi* und Ru* in art/leute215.py, Texte in rudi_texte.gd).
## Eine Geschichte in zwölf Kapiteln, jeden Camp-Tag höchstens eines: drei Nüsse leihen, Gipsbein, Tante Gerda, wandernder Busch, drei falsche
## Verwandte, fliegende Schuldscheine, Schlange der Gläubiger, Verfolgungsjagd, leeres Lager, Nussgericht, kleine Bäume, Nussfest.
## Danach wohnt er in einer Eichel am Lagerfeuer und kommt alle zwei Tage verkleidet vorbei, um sich etwas zu leihen. Mit Zinsen zurück.
## Der Host prüft alles und bewegt ihn, wenn er läuft (LAUF = Rundweg vom Huhn-Vorarbeiter, der ist frei).
## prog.rudi = {k: Kapitel, ok: 1 = für heute fertig, tag, n: Zähler, m: [erledigte Nummern], l: [[x, z], ...] Plätze, wer: {Name: Hilfe}, b: Tag des Besuchs, v: Besuche, pf: verliehen, von}

const T := preload("res://rudi_texte.gd")
const AB_ZONE := 2
const ENDE := 13              # ab hier: Alltag mit Besuchen
const GR := 1.35
const SICHT := 60.0
const HAUS := "EichelHaus"
## Feste Orte neben der Mitte
const ORT1 := Vector3(2.0, 0, -19.0)
const NUESSE := [Vector3(-2.0, 0, -15.0), Vector3(-2.2, 0, -26.0), Vector3(2.2, 0, -33.0)]
const ORT2 := Vector3(-24.0, 0, 1.7)
const ORT3 := Vector3(2.3, 0, 20.5)
const SCHEINE := [Vector3(-2.0, 0, -18.0), Vector3(2.0, 0, -28.0), Vector3(-18.0, 0, 1.0), Vector3(-34.0, 0, -1.5), Vector3(14.0, 0, -1.8), Vector3(32.0, 0, -1.5), Vector3(-1.5, 0, 36.0), Vector3(1.8, 0, 52.0)]
const ORT6 := Vector3(9.5, 0, 1.5)
const SCHLANGE := Vector3(22.0, 0, -1.7)
const FASS := Vector3(20.0, 0, -2.2)
const GERICHT := Vector3(-31.0, 0, -1.4)
const FEST := Vector3(28.0, 0, -1.5)
const SPUR := [Vector3(1.5, 0, 9.5), Vector3(1.4, 0, 13.5)]
const BESUCH := [Vector3(2.2, 0, 24.0), Vector3(-22.0, 0, 1.8), Vector3(2.0, 0, -24.0), Vector3(25.0, 0, -1.9), Vector3(-38.0, 0, -1.8), Vector3(-2.2, 0, 50.0)]
const WILL := ["banane", "kokos", "pilz", "melone", "harz"]
const ZINS := ["ente", "stiefel", "feuerwerk", "samen", "kokos"]
const SPRINT := 8.6

var geh: Array = []           # Rundweg: Punkte
var geh_s: Array = []         # und wie weit es bis dahin ist
var teile := {}               # Verkleidung -> [Knoten]
var szene: Node3D
var sig := ""
var figuren: Array = []       # Gläubiger der Szene
var zettel := {}              # Nummer -> Knoten (Nüsse, Scheine, Bäume)
var haus_n: Node3D
var hier := Vector3.ZERO      # wo er gerade steht (alle)
var dreh := Vector3.ZERO
var tempo := 0.0
var tanz_t := 0.0             # hüpft vor Freude oder Kitzeln
var flucht_t := 0.0           # rennt weg und verschwindet
var wechsel_t := 0.0          # zieht sich um wie verrückt (Kapitel 5)
var fest_t := -1.0
var fest_satz := -1
var bleib_t := 0.0            # Besuch: er steht noch da, obwohl er schon erkannt ist
var begruesst := false        # Besuch: hat er mir schon sein Märchen erzählt?
# nur Host
var s_ort := 0.0
var s_ziel := 0.0
var s_richt := 1.0
var atem := 5.0
var frei_t := 0.0
var senden := 0.0
var takt := 0.0
var tat_ms := {}
var lauf_k := -1              # für dieses Kapitel steht er schon am Start


func _init() -> void:
	PLATZ = AABB(Vector3(-0.95, 0.1, -1.0), Vector3(1.9, 2.0, 2.0))


func bauen() -> void:
	var weg: Array = load("res://huhnchef.gd").RUNDE.map(func(r): return LP.MITTE + r[0])
	weg.append(weg[0])
	var s := 0.0
	for i in weg.size():
		if i > 0:
			s += (weg[i] as Vector3).distance_to(weg[i - 1])
		geh.append(weg[i])
		geh_s.append(s)


## Stelle s Meter auf dem Rundweg: [Ort, Richtung]
func auf_geh(s: float) -> Array:
	s = fposmod(s, geh_s[-1])
	for i in range(1, geh.size()):
		if s <= geh_s[i]:
			var a: Vector3 = geh[i - 1]
			var b: Vector3 = geh[i]
			return [_bogen_um(a.lerp(b, (s - geh_s[i - 1]) / maxf(0.01, geh_s[i] - geh_s[i - 1]))), (b - a).normalized()]
	return [geh[0], Vector3.FORWARD]


## Um den Kapitel-Platz läuft er in einem weichen Bogen herum (der steht nicht in jeder Welt gleich)
func _bogen_um(p: Vector3) -> Vector3:
	if fk.kapitel.node == null:
		return p
	var c: Vector3 = fk.kapitel.node.global_position
	var quer: bool = absf(c.x - LP.MITTE.x) > absf(c.z - LP.MITTE.z)     # Straße läuft von Ost nach West
	var weit := absf(p.x - c.x if quer else p.z - c.z)
	var ab: float = p.z - c.z if quer else p.x - c.x
	if weit > 7.0 or absf(ab) > 4.6:
		return p
	var neu := (1.0 if ab >= 0.0 else -1.0) * maxf(absf(ab), 4.6 * smoothstep(7.0, 3.6, weit))
	return Vector3(p.x, p.y, c.z + neu) if quer else Vector3(c.x + neu, p.y, p.z)


## Mitte des Camps, um das verschoben, was der Host am Morgen wegen Kapitel-Platz und Bandwagen gefunden hat
func mitte() -> Vector3:
	var o: Array = st().get("o", [])
	return LP.MITTE + (Vector3(float(o[0]), 0, float(o[1])) if o.size() == 2 else Vector3.ZERO)


## Host: Wie weit muss die Szene an ihrer Straße entlang rücken, damit nichts im Weg steht?
func _versatz(n: int) -> Array:
	var q: Array = {1: [ORT1] + NUESSE, 2: [ORT2], 3: [ORT3], 6: [ORT6], 7: [FASS, SCHLANGE, SCHLANGE + Vector3(3.4, 0, 0), SCHLANGE + Vector3(6.8, 0, 0)], 10: [GERICHT, GERICHT + Vector3(-1.6, 0, -1.2), GERICHT + Vector3(2.2, 0, 0)],
		11: [ORT6], 12: [FEST, FEST + Vector3(-2.6, 0, -1.3), FEST + Vector3(2.6, 0, -1.3)], ENDE: [BESUCH[posmod(int(st().get("v", 0)), BESUCH.size())]]}.get(n, [])
	return [] if q.is_empty() else _ruecken(q)


func _ruecken(q: Array) -> Array:
	var quer: bool = absf(q[0].x) > absf(q[0].z)
	for s in [0, 4, -4, 7, -7, 10, -10, 13, -13, 16, -16, 20, -20]:
		var v := Vector3(s, 0, 0) if quer else Vector3(0, 0, s)
		if (q[0] + v).length() > 9.0 and q.all(func(e): return _ist_frei(LP.MITTE + e + v)):
			return [v.x, v.z]
	return []


func _ist_frei(p: Vector3) -> bool:
	if not LP.auf_strasse(p) or main.lplan.flaeche(p) != "" or main._flat(fk.bandtour.wagen_ort()).distance_to(p) < 5.0 or LP.kreis_nah(p, 5.0):
		return false
	return fk.kapitel.node == null or main._flat(fk.kapitel.node.global_position).distance_to(p) > 5.2


func st() -> Dictionary:
	var d = main.prog.get("rudi", {})
	return d if d is Dictionary else {}


func k() -> int:
	return int(st().get("k", 0))


func aktiv() -> bool:
	return k() > 0 and int(st().get("ok", 0)) == 0


func offen() -> bool:
	return k() > 0


func hat_m(i: int) -> bool:
	return i in st().get("m", [])


func plaetze() -> Array:
	return st().get("l", []).map(func(e): return Vector3(float(e[0]), 0, float(e[1])))


func tratsch() -> String:
	if k() in range(1, ENDE):
		return T.KAPITEL[k()].tratsch
	return "Er hat keine Schulden mehr. Ich gebe ihm drei Tage." if k() >= ENDE else ""


## Für "Was wartet auf dich" (aufgaben.gd): [] = gerade nichts
func wartet() -> Array:
	if besuch_da():
		return ["Ein Fremder mit Schwanz", "Er steht im Camp und möchte sich etwas leihen. Kommt er dir bekannt vor?"]
	return [T.KAPITEL[k()].titel, T.KAPITEL[k()].wartet] if aktiv() and k() < ENDE else []


func besuch_da() -> bool:
	return k() >= ENDE and int(st().get("b", -1)) == tag() and int(st().get("ok", 0)) == 0


# ---------------------------------------------------------------- Host: Geschichte

func _process(delta: float) -> void:
	if not bereit():
		return
	if host():
		takt += delta
		if takt > 1.0:
			takt = 0.0
			_weiter()
		if aktiv() and k() in [4, 5, 8]:
			_laufen(delta)
	if headless:
		return
	if sig == "" or Engine.get_process_frames() % 8 == 0:
		_abgleich()
	_bild(delta)


## Ein neuer Camp-Tag: das nächste Kapitel, oder ein Besuch
func _weiter() -> void:
	if int(main.unlocked_zone) < AB_ZONE and k() == 0:
		return
	var d := daten("rudi")
	if d.is_empty():
		if tag() < 1:
			return
		_kapitel(1)
		return
	if k() >= ENDE:
		if tag() - int(d.get("b", 0)) >= 2:
			d["b"] = tag()
			d["ok"] = 0
			d["v"] = int(d.get("v", 0)) + 1
			d["o"] = _versatz(ENDE)
			main.sync_prog.rpc(main.prog)
		return
	# Beim Nussfest oder bei der letzten Frage gespeichert und neu geladen: der Abschluss fehlt noch
	if int(d.get("ok", 0)) == 0 and lauf_k != k() and (k() == 12 and int(d.n) == 1 or k() == 10 and int(d.n) == 3):
		d["n"] = int(d.n) - 1
		main.sync_prog.rpc(main.prog)
	if int(d.get("ok", 0)) == 0 or int(d.get("tag", 0)) >= tag():
		return
	if k() < ENDE - 1:
		_kapitel(k() + 1)
	else:
		d["k"] = ENDE
		d["b"] = tag()
		main.sync_prog.rpc(main.prog)


func _kapitel(n: int) -> void:
	var d := daten("rudi")
	d.merge({"k": n, "ok": 0, "tag": tag(), "n": 0, "m": [], "l": [], "o": _versatz(n)}, true)
	d.get_or_add("wer", {})
	lauf_k = -1
	if n in [6, 9, 11]:
		d.l = _stellen(n)
	if n in [9, 11] and (d.l as Array).is_empty():   # überall steht jemand: gleich noch einmal
		d["k"] = n - 1
		d["ok"] = 1
		d["tag"] = tag() - 1
		return
	main.sync_prog.rpc(main.prog)
	main._send_team(0, T.KAPITEL[n].neu)


## Wo die Zettel flattern, das Loch ist oder die Bäumchen stehen
func _stellen(n: int) -> Array:
	if n != 6:
		return _suchen(1 if n == 9 else 10)
	return SCHEINE.map(func(q):
		var o := _ruecken([q])
		var p: Vector3 = LP.MITTE + q + (Vector3(o[0], 0, o[1]) if o.size() == 2 else Vector3.ZERO)
		return [p.x, p.z])


## Freie Wiesen-Flecken an den Straßen, mit Abstand voneinander
func _suchen(n: int) -> Array:
	var l := []
	for i in n * 3:
		var p: Vector3 = fk.tagesding.platz_suchen()
		if p != Vector3.INF and l.all(func(e): return Vector2(e[0], e[1]).distance_to(Vector2(p.x, p.z)) > 7.0) and p.distance_to(fk.chamaeleon.ort()) > 5.0:
			l.append([snappedf(p.x, 0.01), snappedf(p.z, 0.01)])
			if l.size() == n:
				break
	return l


func _fertig(id: int) -> void:
	var d: Dictionary = main.prog.rudi
	d["ok"] = 1
	d["tag"] = tag()
	_dank(id)
	main.sync_prog.rpc(main.prog)
	main._send_team(0, tr(T.KAPITEL[k()].ende) + ("" if k() == ENDE - 1 else " " + tr("Fortsetzung folgt nach der nächsten Nacht.")))


func _dank(id: int) -> void:
	var w_: Dictionary = main.prog.rudi.get_or_add("wer", {})
	w_[main._pname(id)] = int(w_.get(main._pname(id), 0)) + 1


## Schlange, Busch und Verwandte: er läuft auf dem Rundweg, alle Rechner bekommen den Ort achtmal je Sekunde
func _laufen(delta: float) -> void:
	if lauf_k != k():   # Kapitel beginnt oder Spielstand geladen
		lauf_k = k()
		s_ort = {4: geh_s[11], 5: geh_s[[0, 5, 6, 6][mini(int(st().n), 3)]], 8: geh_s[6]}[lauf_k]
		s_ziel = s_ort
	var leute: Array = main.players_node.get_children()
	var o: Array = auf_geh(s_ort)
	var bd := INF
	var nah: Node3D = null
	for p in leute:
		var d: float = main._flat(p.global_position).distance_to(o[0])
		if d < bd:
			bd = d
			nah = p
	if bd > 90.0:
		return
	var v := 0.0
	frei_t = maxf(0.0, frei_t - delta)
	match k():
		4:   # läuft nur, wenn keiner hinschaut; nach dem Gießen ein Stück schneller weg
			var gesehen := leute.any(func(p):
				var zu: Vector3 = o[0] - main._flat(p.global_position)
				return zu.length() < 45.0 and (zu.length() < 1.5 or Vector3(-sin(p.yaw), 0, -cos(p.yaw)).dot(zu.normalized()) > 0.45))
			if not gesehen:
				v = 7.5 if frei_t > 0.0 else 2.4
			s_richt = -1.0
		5:
			v = clampf(absf(s_ziel - s_ort) * 6.0, 0.0, 9.5)
			s_richt = signf(s_ziel - s_ort) if absf(s_ziel - s_ort) > 0.05 else 0.0
		8:   # flieht, sobald jemand nahe kommt, und muss immer wieder verschnaufen
			atem -= delta
			if atem < -1.3:
				atem = randf_range(4.0, 6.0)
			if bd < 16.0:
				var zu: Vector3 = main._flat(nah.global_position) - o[0]
				if (o[1] as Vector3).dot(zu.normalized()) * s_richt > 0.35 and frei_t <= 0.0:
					s_richt *= -1.0
				v = (SPRINT if atem > 0.0 else 1.2) + (3.0 if frei_t > 0.0 else 0.0)
			if bd < 2.1 and frei_t <= 0.0:
				_gefangen(nah.peer_id)
	s_ort = fposmod(s_ort + v * s_richt * delta, geh_s[-1])
	senden -= delta
	if senden <= 0.0:
		senden = 0.125
		o = auf_geh(s_ort)
		ort_fx.rpc(o[0], (o[1] as Vector3) * s_richt, v)


@rpc("authority", "call_local", "unreliable_ordered")
func ort_fx(p: Vector3, d: Vector3, v: float) -> void:
	hier = p
	dreh = d
	tempo = v


func _gefangen(id: int) -> void:
	if int(st().ok) == 1:
		return
	var d: Dictionary = main.prog.rudi
	var n := int(d.n)
	d["n"] = n + 1
	frei_t = 2.6
	atem = 6.0
	reden.rpc(T.K8[mini(n, 2)], "fang", n)
	if n >= 2:
		_fertig(id)
	else:
		main.sync_prog.rpc(main.prog)


## Alle Handgriffe: was = Nummer aus ziele(), i = welches davon
@rpc("any_peer", "call_local", "reliable")
func req_tat(was: String, i: int) -> void:
	var id: int = main._sender()
	var p: Node3D = main._player(id)
	if not host() or p == null or not aktiv() or Time.get_ticks_msec() - int(tat_ms.get(id, -9999)) < 400:
		return
	var z: Array = ziele(true).filter(func(e): return e[0] == was and e[1] == i)
	if z.is_empty() or main._flat(p.global_position).distance_to(main._flat(z[0][2])) > 7.0:
		return
	tat_ms[id] = Time.get_ticks_msec()
	var d: Dictionary = main.prog.rudi
	var n := int(d.n)
	match "%d%s" % [k(), was]:
		"1rede":
			d["n"] = 1
			reden.rpc(T.K1[0], "", 0)
		"1nuss":
			d.m.append(i)
			reden.rpc([T.K1[1][clampi(d.m.size() - 1, 0, 2)]], "nuss", i)
		"1gib":
			reden.rpc(T.K1[2], "schein", 0)
			return _fertig(id)
		"2rede":
			reden.rpc(T.K2[n], "gips", n)
			d["n"] = n + 1
		"2kitzel":
			reden.rpc(T.K2[3], "kitzel", 0)
			return _fertig(id)
		"3rede":
			reden.rpc(T.K3[n], "tuch" if n == 4 else "", n)
			d["n"] = n + 1
			if n == 4:
				return _fertig(id)
		"4giess":
			reden.rpc(T.K4[n], "giess", n)
			d["n"] = n + 1
			frei_t = 6.0
			if n == 2:
				return _fertig(id)
		"5rede":
			reden.rpc(T.K5[n], "wechsel" if n == 3 else "", n)
			d["n"] = n + 1
			if n == 3:
				return _fertig(id)
			if n < 2:
				var spaeter := func():
					s_ziel = geh_s[[5, 6][n]]
				get_tree().create_timer(5.0).timeout.connect(spaeter)
		"6fang":
			d.m.append(i)
			fang_fx.rpc(i, main._pname(id))
			if d.m.size() == T.K6.size():
				reden.rpc(T.K6_ENDE, "", 0)
				return _fertig(id)
		"7troest":
			d.m.append(i)
			glaeubiger_fx.rpc(i, 2)
			if d.m.size() == T.GLAEUBIGER.size():
				reden.rpc(T.K7_ENDE, "", 0)
				return _fertig(id)
		"9grab":
			reden.rpc(T.K9[n], "grab", n)
			d["n"] = n + 1
			if n == 3:
				return _fertig(id)
		"10auf":
			return
		"11ruettel":
			d.m.append(i)
			baum_fx.rpc(i, d.m.size())
			if d.m.size() == (d.l as Array).size():
				reden.rpc(T.K11_ENDE, "", 0)
				return _fertig(id)
		"12fest":
			lauf_k = 12
			fest_fx.rpc()
			get_tree().create_timer(27.0).timeout.connect(_fest_ende.bind(id))
			d["n"] = 1
		"13leih":
			return _leihen(id)
		"13kenn":
			return _erkannt(id)
		_:
			return
	_dank(id)
	main.sync_prog.rpc(main.prog)


## Kapitel 10: Verteidigung, die Antwort kommt aus dem Fenster
@rpc("any_peer", "call_local", "reliable")
func req_antwort(runde: int, a: int) -> void:
	var id: int = main._sender()
	var p: Node3D = main._player(id)
	if not host() or p == null or not aktiv() or k() != 10 or runde != int(st().n) or not a in range(3) or main._flat(p.global_position).distance_to(mitte() + GERICHT) > 9.0:
		return
	var d: Dictionary = main.prog.rudi
	d["n"] = runde + 1
	richter_fx.rpc(runde, a, main._pname(id))
	if runde == 2:
		lauf_k = 10
		get_tree().create_timer(6.0).timeout.connect(func():
			if k() == 10 and aktiv():
				urteil_fx.rpc()
				_fertig(id))
	_dank(id)
	main.sync_prog.rpc(main.prog)


func _fest_ende(id: int) -> void:
	if k() != 12 or not aktiv():
		return
	var g: float = fk.preis(15.0)
	main.money += g
	for p in main.players_node.get_children():
		main._give(p.peer_id, "feuerwerk", 1)
	main._send_team(0, tr("Zinsen von Pumpel: %s Geld für alle und für jeden eine Rakete!") % main.fmt(g))
	_fertig(id)


# ---- Besuche nach dem Ende

func besuch_ort() -> Vector3:
	return mitte() + BESUCH[posmod(int(st().get("v", 0)), BESUCH.size())]


func will() -> String:
	return WILL[posmod(int(st().get("v", 0)) * 2, WILL.size())]


func _leihen(id: int) -> void:
	var d: Dictionary = main.prog.rudi
	if str(d.get("pf", "")) != "" or not nehmen(id, will()):
		return
	d["pf"] = will()
	d["von"] = main._pname(id)
	d["ok"] = 1
	d["tag"] = tag()
	reden.rpc(["Danke! Du bekommst es zurück. Großes Eichhörnchen-Ehrenwort. Diesmal wirklich!"], "schein", 1)
	main._tell(id, "Pumpel gibt dir einen Schuldschein. Beim nächsten Besuch bringt er alles mit Zinsen zurück.")
	main.sync_prog.rpc(main.prog)


func _erkannt(id: int) -> void:
	var d: Dictionary = main.prog.rudi
	d["ok"] = 1
	d["tag"] = tag()
	main._give(id, "kokos", 1)
	reden.rpc([T.ERKANNT[posmod(int(d.get("v", 0)), T.ERKANNT.size())]], "tuch", 9)
	main.sync_prog.rpc(main.prog)


## Host: am Morgen des nächsten Besuchs liegt das Geliehene mit Zinsen bei dem, der es verliehen hat
@rpc("any_peer", "call_local", "reliable")
func req_zins() -> void:
	var id: int = main._sender()
	var d := st()
	if not host() or str(d.get("pf", "")) == "" or main._pname(id) != str(d.get("von", "")) or int(d.get("tag", 0)) >= tag():
		return
	var it: String = d.pf
	main._give(id, it, 2)
	main._give(id, ZINS[posmod(int(d.get("v", 0)), ZINS.size())], 1)
	d["pf"] = ""
	d["von"] = ""
	reden.rpc([T.ZINSEN[posmod(int(d.get("v", 0)), T.ZINSEN.size())]], "zins", 0)
	main.sync_prog.rpc(main.prog)


# ---------------------------------------------------------------- Was man gerade tun kann

## [Handgriff, Nummer, Weltort, Reichweite, Hinweis]
func ziele(pruefen := false) -> Array:
	var m := mitte()
	var o := []
	var n := int(st().get("n", 0))
	var kopf_ := Vector3(0, 0.75, 0)
	if not aktiv() or k() >= ENDE and not besuch_da():
		if k() >= ENDE and haus_n != null:
			var zins: bool = str(st().get("pf", "")) != "" and str(st().get("von", "")) == fk.ich() and int(st().get("tag", 0)) < tag()
			o.append(["zins" if zins else "plausch", 0, hier + kopf_, 3.4, "[E] Dein Geliehenes zurückholen" if zins else "[E] Mit Pumpel plaudern"])
		return o
	match k():
		1:
			if n == 0:
				o.append(["rede", 0, m + ORT1 + kopf_, 3.6, "[E] Das schniefende Eichhörnchen trösten"])
			elif st().m.size() < 3:
				for i in 3:
					if not hat_m(i):
						o.append(["nuss", i, m + NUESSE[i] + Vector3(0, 0.2, 0), 3.2, "[E] Eine Nuss aufheben"])
			else:
				o.append(["gib", 0, m + ORT1 + kopf_, 3.6, "[E] Pumpel die drei Nüsse leihen"])
		2:
			o.append(["rede" if n < 3 else "kitzel", 0, m + ORT2 + kopf_, 3.6, ["[E] Die drei Nüsse zurückverlangen", "[E] Fragen, warum jetzt das andere Bein im Gips ist", "[E] Sehr genau auf den Gips schauen", "[E] Am Fuß kitzeln"][mini(n, 3)]])
		3:
			o.append(["rede", 0, m + ORT3 + kopf_, 3.6, T.K3_FRAGE[mini(n, 4)]])
		4:
			o.append(["giess", 0, hier + kopf_, 3.6, tr("[E] Den Busch gießen (%d von 3)") % n])
		5:
			if tempo < 0.4:
				o.append(["rede", 0, hier + kopf_, 3.6, tr("[E] Mit %s sprechen") % tr(T.K5_WER[n]) if n < 3 else "[E] Alle drei auf einmal sehen wollen"])
		6:
			for i in T.K6.size():
				if not hat_m(i):
					o.append(["fang", i, schein_ort(i), 3.4, "[E] Den Schuldschein fangen"])
		7:
			for i in T.GLAEUBIGER.size():
				if not hat_m(i):
					o.append(["troest", i, m + SCHLANGE + Vector3(i * 1.7, 0.7, 0), 3.2, tr("[E] %s vertrösten") % tr(T.GLAEUBIGER[i][0])])
		9:
			for p in plaetze():
				o.append(["grab", 0, p + Vector3(0, 0.3, 0), 3.4, tr("[E] Tiefer graben (%d von 4)") % n])
		10:
			if n < 3:
				o.append(["auf", 0, m + GERICHT + kopf_, 4.4, "[E] Pumpel verteidigen"])
		11:
			for i in plaetze().size():
				if not hat_m(i):
					o.append(["ruettel", i, plaetze()[i] + Vector3(0, 0.8, 0), 3.4, "[E] Am kleinen Baum rütteln"])
		12:
			if n == 0:
				o.append(["fest", 0, m + FEST + kopf_, 4.0, "[E] Das Nussfest eröffnen"])
		_:
			if besuch_da():
				if pruefen or begruesst and int(main.my_inv.get(will(), 0)) > 0 and str(st().get("pf", "")) == "":
					o.append(["leih", 0, besuch_ort() + kopf_ + Vector3(-0.25, 0, 0), 3.6, tr("[E] Etwas verleihen: %s") % tr(main.ITEMS[will()].name)])
				if pruefen or begruesst:
					o.append(["kenn", 0, besuch_ort() + kopf_ + Vector3(0, 0.45, 0), 3.6, "[E] Sagen, dass du ihn erkannt hast"])
				if not begruesst:
					o.append(["maerchen", 0, besuch_ort() + kopf_, 3.6, "[E] Den Fremden ansprechen"])
	return o


func target(_pos: Vector3) -> Array:
	if headless or fest_t >= 0.0 or not offen():
		return []
	var beste := []
	var bw := INF
	var auge: Transform3D = main.local_player.blick()
	for z in ziele():
		if main.local_player.global_position.distance_to(z[2]) > float(z[3]) + 0.8 or not fk.schaut(z[2], z[3], 0.84):
			continue
		var w_ := (-auge.basis.z).angle_to((z[2] as Vector3) - auge.origin)
		if w_ < bw:
			bw = w_
			beste = [z[0], z[1], z[4]]
	return beste


func prompt(t: Array) -> String:
	return t[2]


func use(t: Array) -> void:
	match t[0]:
		"plausch":
			sag(tr(T.ALLTAG.pick_random()))
			main.play_sfx("kicher", hier, -12.0, 1.8)
		"zins":
			req_zins.rpc_id(1)
		"maerchen":
			begruesst = true
			var v := int(st().get("v", 0))
			sag([tr("Guten Tag! Ich bin %s und ganz sicher kein Eichhörnchen.") % tr(T.VERKLEIDET[posmod(v, T.VERKLEIDET.size())][0]), tr(T.AUSREDE[posmod(v * 3, T.AUSREDE.size())]), tr("Leihst du mir das hier: %s? Morgen hast du es zurück!") % tr(main.ITEMS[will()].name)])
		"auf":
			fk.oeffnen(self, mitte() + GERICHT)
		_:
			req_tat.rpc_id(1, t[0], t[1])


func fill() -> void:
	var n := int(st().get("n", 0))
	main.overlay_icon.texture = main.icon_tex("hammer")
	main.overlay_icon.visible = true
	kopf("DAS NUSSGERICHT", "Such dir eine Antwort aus. Der Richter hört sehr genau zu. Meistens.")
	if k() != 10 or n > 2:
		main.guistil.absatz(main.overlay_body, "Das Gericht berät. Bitte nicht füttern.")
		return
	var g: Node = main.guistil
	g.kachel(main.overlay_body, "hammer", g.GOLD, tr("Frage %d von 3") % (n + 1), T.K10[n][0], [])
	var ra: GridContainer = g.raster(main.overlay_body)
	for i in 3:
		g.kachel(ra, "f_sprechen", Color(0.8, 0.9, 0.7), "", "[b]" + tr(T.K10[n][1][i][0]) + "[/b]", [["Das sage ich", true, func():
			req_antwort.rpc_id(1, n, i)
			main.open_overlay("")]])


# ---------------------------------------------------------------- Überall: was passiert

@rpc("authority", "call_local", "reliable")
func reden(saetze: Array, was: String, n: int) -> void:
	if headless or w.is_empty():
		return
	if k() >= ENDE and was in ["tuch", "schein"]:
		bleib_t = 8.4
	if not saetze.is_empty():
		sag(saetze.map(func(s): return tr(s)))
	var kopf_ := hier + Vector3(0, 1.4, 0)
	match was:
		"nuss":
			var p: Vector3 = mitte() + NUESSE[n]
			main.play_sfx("pop", p, -6.0, 1.3)
			main.chips(p + Vector3(0, 0.3, 0), Color(0.7, 0.45, 0.25), 8)
		"schein":
			_zettel_fliegt(kopf_, main.local_player.global_position + Vector3(0, 1.3, 0))
			tanz_t = 3.0
		"zins":
			main.play_sfx("kasse", hier, -8.0, 1.3)
			main.confetti_at(kopf_)
			tanz_t = 3.0
		"gips":
			main.play_sfx("st_ohh", hier, -6.0, 1.6)
			tragen(["gips_l", "kruecke"] if n == 0 else (["gips_r", "kruecke"] if n == 1 else ["gips_l", "gips_r", "kruecke"]))
		"kitzel":
			tanz_t = 3.4
			_abwerfen(["gips_l", "gips_r", "kruecke"], 1.4)
			main.play_sfx("kicher", hier, 0.0, 1.7)
			_flucht(4.2)
		"tuch":
			_abwerfen(teile.keys(), 0.5)
			main.play_sfx("wusch", hier, -4.0, 1.2)
			tanz_t = 2.0
			_flucht(5.5)
		"giess":
			main.chips(kopf_, Color(0.45, 0.7, 1.0), 20)
			main.play_sfx("platsch", hier, -4.0, 1.4)
			if n == 2:
				main.play_sfx("pusten", hier, 0.0, 1.6)
				_abwerfen(["busch"], 1.2)
				_flucht(4.5)
		"wechsel":
			wechsel_t = 5.0
			main.play_sfx("spieluhr", hier, -4.0, 1.6)
			_flucht(9.0)
		"fang":
			main.play_sfx("boing", hier, -2.0, 1.2)
			main.chips(kopf_, Color(0.72, 0.48, 0.28), 22)
			_nuesse_streuen(6)
			if n >= 2:
				main.play_sfx("ritsch", hier, 0.0)
				_abwerfen(["sack"], 0.2)
		"grab":
			var p: Vector3 = plaetze()[0] if not plaetze().is_empty() else hier
			main.play_sfx("erde", p, 0.0, 0.8)
			main.chips(p + Vector3(0, 0.3, 0), Color(0.42, 0.28, 0.16), 22)
			if n == 3:
				main.play_sfx("st_ohh", hier, -4.0, 1.7)


@rpc("authority", "call_local", "reliable")
func fang_fx(i: int, wer: String) -> void:
	if headless or not i in range(T.K6.size()):
		return
	var p := schein_ort(i)
	main.play_sfx("papier", p, 0.0, 1.2)
	main.chips(p, Color(0.96, 0.9, 0.75), 8)
	main.float_text(p + Vector3(0, 0.5, 0), tr("%d von 8") % (st().get("m", []).size() + (0 if hat_m(i) else 1)), Color(1, 0.92, 0.6), 50)
	if main._flat(main.local_player.global_position).distance_to(main._flat(p)) < 25.0:
		main.notify_local(tr("%s liest vor:") % main.guistil.roh(wer) + " " + tr(T.K6[i]))


## Gläubiger redet. 0 = schimpft, 2 = ist vertröstet
@rpc("authority", "call_local", "reliable")
func glaeubiger_fx(i: int, was: int) -> void:
	if headless or not i in range(figuren.size()):
		return
	fk.gerede.sagt(figuren[i].n, tr(T.GLAEUBIGER[i][1]), 4.5, 1.9)
	main.play_sfx(["huhn", "grunz", "quak", "kicher", "quiek"][i], figuren[i].n.global_position, -4.0)
	if was == 2:
		figuren[i]["weg"] = 0.0
		get_tree().create_timer(4.6).timeout.connect(func():
			if i < figuren.size() and is_instance_valid(figuren[i].n):
				fk.gerede.sagt(figuren[i].n, tr(T.GLAEUBIGER[i][2]), 4.0, 1.9))


@rpc("authority", "call_local", "reliable")
func baum_fx(i: int, n: int) -> void:
	if headless or not i in range(plaetze().size()):
		return
	var p: Vector3 = plaetze()[i]
	if zettel.has(i):
		zettel[i].set_meta("ruettel", 1.2)
	main.play_sfx("raschel", p, 0.0, 1.1)
	for j in 7:
		_fliegt(ding("Nuss", main, p + Vector3(0, 1.5, 0)), p + Vector3(0, 1.4, 0), p + Vector3(randf_range(-1.2, 1.2), 0.1, randf_range(-1.2, 1.2)), 0.7 + j * 0.05, 0.5, 2.0)
	main.float_text(p + Vector3(0, 2.0, 0), tr("%d Nüsse!") % (412 if n >= plaetze().size() else n * 41), Color(1, 0.9, 0.55), 54)
	if main._flat(main.local_player.global_position).distance_to(p) < 20.0:
		main.notify_local(tr(T.K11[i % T.K11.size()]))


@rpc("authority", "call_local", "reliable")
func richter_fx(runde: int, a: int, wer: String) -> void:
	if headless or figuren.size() < 2 or not runde in range(3) or not a in range(3):
		return
	var e: Array = T.K10[runde][1][a]
	main.float_text(mitte() + GERICHT + Vector3(0, 2.3, -0.4), "%s: %s" % [wer, tr(e[0])], Color(1, 0.93, 0.7), 36)
	var ig: Dictionary = figuren[1]
	ig["hammer"] = 1.2
	get_tree().create_timer(1.6).timeout.connect(func():
		if is_instance_valid(ig.n):
			fk.gerede.sagt(ig.n, tr(e[1]), 4.2, 1.9))
	main.play_sfx("hammer", ig.n.global_position, -4.0, 0.9)
	if int(e[2]) == 1:
		tanz_t = 1.6
		fk.campstreit.feiern("Oooh! Das war schön gesagt!")
	else:
		main.play_sfx("st_ohh", hier, -6.0, 1.5)


@rpc("authority", "call_local", "reliable")
func urteil_fx() -> void:
	if headless or figuren.size() < 2:
		return
	figuren[1]["hammer"] = 1.8
	for i in 3:
		get_tree().create_timer(i * 0.3).timeout.connect(func(): main.play_sfx("hammer", mitte() + GERICHT, 0.0, 0.8))
	fk.gerede.sagt(figuren[1].n, tr(T.K10_ENDE[0]) + " " + tr(T.K10_ENDE[1]), 7.0, 1.9)
	main.confetti_at(mitte() + GERICHT + Vector3(0, 2, 0))
	tanz_t = 5.0


@rpc("authority", "call_local", "reliable")
func fest_fx() -> void:
	fest_t = 0.0
	fest_satz = -1


# ---------------------------------------------------------------- Bild

func _figur() -> void:
	wesen("Pumpel", 1.6)
	w.n.scale = Vector3.ONE * GR
	w.blase.scale = Vector3.ONE / GR
	ding("RudiLeib", w.k)
	var ko := Node3D.new()
	ko.position = Vector3(0, 0.62, 0)
	w.k.add_child(ko)
	ding("RudiKopf", ko)
	w["kopf"] = ko
	w["arm_l"] = ding("RudiArm", w.k, Vector3(-0.17, 0.5, 0))
	w["arm_r"] = ding("RudiArm", w.k, Vector3(0.17, 0.5, 0))
	w["beine"] = [ding("RudiBein", w.k, Vector3(-0.11, 0.16, 0)), ding("RudiBein", w.k, Vector3(0.11, 0.16, 0))]
	w["schwanz"] = ding("RudiSchwanz", w.k, Vector3(0, 0.16, 0.12))
	teile = {"tuch": ding("RuTuch", ko), "nase": ding("RuNase", ko), "bart": ding("RuBart", ko), "kleid": ding("RuKleid", w.k), "busch": ding("RuBusch", w.k), "sack": ding("RuSack", w.k, Vector3(0, 0.6, 0.38)),
		"gips_l": ding("RuGips", w.beine[0]), "gips_r": ding("RuGips", w.beine[1]), "kruecke": ding("RuKruecke", w.k, Vector3(0.34, 0, -0.1))}
	for t in teile.values():
		t.visible = false


func tragen(was: Array) -> void:
	for t in teile:
		teile[t].visible = t in was


## Verkleidung fliegt im Bogen weg
func _abwerfen(was: Array, nach: float) -> void:
	get_tree().create_timer(nach).timeout.connect(func():
		for t in was:
			if w.is_empty() or not teile.has(t) or not teile[t].visible:
				continue
			teile[t].visible = false
			var m := MeshInstance3D.new()
			m.mesh = teile[t].mesh
			main.add_child(m)
			m.scale = Vector3.ONE * GR
			var ab: Vector3 = teile[t].global_position
			_fliegt(m, ab, ab + Vector3(randf_range(-2, 2), -0.3, randf_range(-2, 2)), 0.9, 1.6, 1.5)
		main.play_sfx("pop", hier, -4.0, 0.9))


## Ein Knoten fliegt von a nach b, bleibt kurz liegen und schrumpft weg
func _fliegt(m: Node3D, a: Vector3, b: Vector3, sek: float, hoch: float, liegt: float) -> void:
	m.top_level = true
	m.global_position = a
	var gr := m.scale
	var tw := m.create_tween()
	tw.tween_method(func(t: float):
		m.global_position = bogen(a, b, t, hoch)
		m.rotation = Vector3(t * 5.0, t * 3.0, 0), 0.0, 1.0, sek)
	tw.tween_interval(liegt)
	tw.tween_property(m, "scale", gr * 0.02, 0.3)
	tw.tween_callback(m.queue_free)


func _zettel_fliegt(a: Vector3, b: Vector3) -> void:
	_fliegt(ding("Schein", main, a, 0.0, 1.6), a, b, 1.3, 0.8, 0.1)
	main.play_sfx("papier", a, -4.0)


func _nuesse_streuen(n: int) -> void:
	for i in n:
		_fliegt(ding("Nuss", main, hier), hier + Vector3(0, 1.0, 0), hier + Vector3(randf_range(-1.8, 1.8), 0.1, randf_range(-1.8, 1.8)), 0.6 + i * 0.04, 0.8, 1.6)


func _flucht(nach: float) -> void:
	get_tree().create_timer(nach).timeout.connect(func():
		if not w.is_empty() and k() < ENDE + 1:
			flucht_t = 2.6
			main.play_sfx("huiii", hier, -8.0, 1.5))


## Weiches Flattern der Scheine: auf jedem Rechner gleich (Camp-Uhr)
func schein_ort(i: int) -> Vector3:
	var t: float = main.day_time * TAG_S
	return (plaetze()[i] if i < plaetze().size() else LP.MITTE + SCHEINE[i]) + Vector3(sin(t * 0.7 + i * 1.7) * 1.1, 1.15 + sin(t * 1.3 + i) * 0.45, cos(t * 0.55 + i * 2.1) * 0.9)


## Steht er heute irgendwo? Wo, und was hat er an
func _lage() -> Array:
	var m := mitte()
	var ok := int(st().get("ok", 0)) == 1
	var n := int(st().get("n", 0))
	if ok and k() < ENDE - 1 and k() in [2, 3, 4, 5]:
		return []        # ist schon weggerannt
	match k():
		1: return [m + ORT1, []]
		2: return [m + ORT2, ["gips_l", "kruecke"] if n % 2 == 0 else ["gips_r", "kruecke"]]
		3: return [m + ORT3, ["tuch", "kleid"]]
		4: return [hier, ["busch"]]
		5: return [hier, [["bart"], ["nase", "bart"] if tempo > 0.4 else ["nase"], ["tuch", "kleid"], ["tuch", "bart", "nase"]][mini(n, 3)]]
		6: return [m + ORT6, []] if ok else []
		7: return [m + FASS + Vector3(0, 0.55, 0), []]
		8: return [hier, [] if ok else ["sack"]]
		9: return [plaetze()[0] + Vector3(1.0, 0, 0.3), []] if n > 0 and not plaetze().is_empty() else []
		10: return [m + GERICHT, []]
		11: return [m + ORT6, []]
		12: return [m + FEST, []]
	if k() < ENDE:
		return []
	if besuch_da():
		return [besuch_ort(), T.VERKLEIDET[posmod(int(st().get("v", 0)), T.VERKLEIDET.size())][1]]
	return [haus_n.to_global(Vector3(0.2, 0, -1.25)), []] if haus_n else []


func _abgleich() -> void:
	var soll := "%d/%d/%s/%d" % [k(), int(st().get("ok", 0)), st().get("l", []), int(st().get("b", 0))]
	if soll != sig and bleib_t <= 0.0:
		var neu_k := sig.get_slice("/", 0) != soll.get_slice("/", 0)
		sig = soll
		begruesst = false
		if neu_k or k() >= ENDE:
			fest_t = -1.0
			flucht_t = 0.0
			_szene_weg()
			var la := _lage()
			if not la.is_empty() and k() not in [4, 5, 8]:
				hier = la[0]
			if not w.is_empty() and not la.is_empty():
				tragen(la[1])
				w.n.position = la[0]
		if szene == null and k() > 0:
			_szene()
	if haus_n == null and k() >= ENDE:
		_haus()


func _szene_weg() -> void:
	if szene:
		szene.queue_free()
	szene = null
	figuren = []
	zettel = {}


func _szene() -> void:
	szene = Node3D.new()
	szene.name = "PumpelSzene"
	szene.set_meta("darf_rein", true)
	main.add_child(szene)
	var m := mitte()
	match k():
		1:
			for i in 3:
				zettel[i] = ding("Nuss", szene, m + NUESSE[i] + Vector3(0, 0.22, 0), i, 1.5)
		6:
			for i in SCHEINE.size():
				zettel[i] = ding("Schein", szene, schein_ort(i), 0.0, 1.9)
		7:
			for i in T.GLAEUBIGER.size():
				_glaeubiger(i, m + SCHLANGE + Vector3(i * 1.7, 0, 0), PI / 2.0)
			fk.teil(szene, "items", "fass", m + FASS, 0.0, 1.0)
		9:
			for p in plaetze():
				fk.teil(szene, "einfall168", "GrabLoch", p, 0.4, 1.3)
				var a: Vector3 = m + SPUR[0]
				for i in 14:   # Schalen vom Feuer bis zum Loch, die letzten liegen dichter
					var q := a.lerp(p, pow((i + 1) / 15.0, 0.9)) + Vector3(sin(i * 2.4) * 0.5, 0.05, cos(i * 1.9) * 0.5)
					ding("Nuss", szene, q, i * 1.3, 0.9).rotation.z = 1.6
		10:
			_glaeubiger(0, m + GERICHT + Vector3(-1.6, 0, -1.2), 0.0)
			_glaeubiger(1, m + GERICHT + Vector3(2.2, 0, 0.0), PI / 2.0)
			for i in [2, 3, 4]:
				_glaeubiger(i, m + GERICHT + Vector3(-1.6 + (i - 1) * 1.15, 0, -1.2), 0.0)
			figuren[1]["h"] = ding("Hammer", figuren[1].n, Vector3(0.42, 0.55, -0.3), 0.0, 1.3)
			fk.gerede.sagt(figuren[1].n, tr(T.K10_START[0]) + " " + tr(T.K10_START[1]), 6.0, 1.9)
		11:
			for i in plaetze().size():
				var b := Node3D.new()
				szene.add_child(b)
				b.position = plaetze()[i]
				b.rotation.y = i * 1.1
				fk.teil(b, "haus", "ForstJung", Vector3.ZERO, 0.0, 1.0 + (i % 3) * 0.12).visibility_range_end = 70.0
				for j in 3:
					ding("Nuss", b, Vector3(cos(j * 2.1) * 0.32, 1.0 + j * 0.12, sin(j * 2.1) * 0.32), j, 0.7)
				zettel[i] = b
		12:
			for i in T.GLAEUBIGER.size():
				var x := -2.6 + i * 1.3
				_glaeubiger(i, m + FEST + Vector3(x, 0, -1.3), PI)
			for i in 5:
				ding("RuSack", szene, m + FEST + Vector3(-1.1 + (i % 3) * 0.75, 0.32 + (i / 3) * 0.55, 0.95 - (i / 3) * 0.1), i * 1.2, 1.0)


func _glaeubiger(i: int, p: Vector3, ry: float) -> void:
	var n := Node3D.new()
	szene.add_child(n)
	n.position = p
	n.rotation.y = ry
	var e := {"n": n, "p": p, "i": i}
	match i:
		0:
			fk.teil(n, "campdeko", "Huhn", Vector3.ZERO, 0.0, 1.5)
			e["kopf"] = fk.teil(n, "campdeko", "HuhnKopf", main.glb_pos("res://models/campdeko.glb", "HuhnKopf") * 1.5, 0.0, 1.5)
		1:
			fk.teil(n, "band7", "IgelKoerper", Vector3.ZERO)
			for t in ["IgelKopf", "IgelArmL", "IgelArmR"]:
				var mi: MeshInstance3D = fk.teil(n, "band7", t, main.glb_pos("res://models/band7.glb", t))
				if t == "IgelKopf":
					e["kopf"] = mi
		3:
			var f: Dictionary = FIGUREN.bauen(main, n, "affe")
			e["kopf"] = f.get("kopf")
		_:
			e["tier"] = load("res://tierfigur.gd").neu(main, "pingu" if i == 2 else "schnabi", n)
	figuren.append(e)


func _haus() -> void:
	haus_n = Node3D.new()
	haus_n.name = HAUS
	main.add_child(haus_n)
	node = haus_n
	fk.orte.append(haus_n)
	fk.teil(haus_n, "grossmomente", "EichelHaus", Vector3(0, 0, 0.1), 0.0, 3.2)
	fk.kollision(haus_n, [[Vector3(1.4, 1.8, 1.4), Vector3(0, 0.9, 0.15)]])
	fk.schild(haus_n, "PUMPEL. Keine Schulden!", Vector3(0, 1.98, -0.55), 24, Color(1.0, 0.93, 0.75)).outline_size = 8
	main.lager_platz(haus_n, PLATZ)
	main.baustellen.wiese_neu = true


func _bild(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	if szene:
		_szene_leben(delta, t)
	bleib_t = maxf(0.0, bleib_t - delta)
	var la: Array = [hier, []] if bleib_t > 0.0 else _lage()
	if la.is_empty() and flucht_t <= 0.0 and not redet() and wechsel_t <= 0.0 and tanz_t <= 0.0:
		if not w.is_empty():
			w.n.visible = false
		return
	var laeuft_selbst: bool = k() in [4, 5, 8]
	if not la.is_empty() and not laeuft_selbst:
		hier = la[0]
	if not in_sicht(hier, SICHT):
		return
	if w.is_empty():
		_figur()
		w.n.position = hier
		if not la.is_empty():
			tragen(la[1])
	rede_tick(delta)
	var lp: Vector3 = main._flat(main.local_player.global_position)
	var dir: Vector3 = lp - main._flat(hier)
	var renn: float = tempo if laeuft_selbst and aktiv() else 0.0
	if flucht_t > 0.0:      # weg ist er
		flucht_t -= delta
		var weg_: Vector3 = (main._flat(hier) - lp).normalized() if lp.distance_to(main._flat(hier)) > 0.2 else Vector3.RIGHT
		w.n.position = main.lplan.schritt(w, w.n.position, w.n.position + weg_ * 4.0, delta * 7.0, delta)
		w.n.rotation.y = atan2(-weg_.x, -weg_.z)
		renn = 9.0
		schritt_t += delta * 24.0
		if flucht_t <= 0.0:
			main.chips(w.n.position + Vector3(0, 0.6, 0), Color(0.85, 0.75, 0.6), 14)
			rest_saetze.clear()
			rede_t = 0.0
			w.blase.visible = false
			tanz_t = 0.0
			bleib_t = 0.0
			w.n.visible = false
			w.n.position = hier
			return
	else:
		if laeuft_selbst and renn > 0.4:
			dir = dreh
		stelle(hier, dir, delta)
	tanz_t = maxf(0.0, tanz_t - delta)
	if k() == 5 and wechsel_t <= 0.0 and not la.is_empty():
		tragen(la[1])
	if wechsel_t > 0.0:
		wechsel_t -= delta
		tragen([["bart"], ["nase"], ["tuch", "kleid"], ["bart", "kleid"], ["tuch", "nase"]][int(t * 7.0) % 5] if wechsel_t > 0.0 else ["bart", "nase", "tuch"])
		w.n.rotation.y += delta * 14.0
	if k() == 12 and fest_t >= 0.0:
		_fest(delta)
	# Beine, Schwanz, Kopf
	var rennt := renn > 0.4
	FIGUREN.schritt(w.beine, schritt_t, 0.95 if rennt else 0.0)
	var huepf := absf(sin(schritt_t)) * 0.12 if rennt else (absf(sin(t * 9.0)) * 0.3 if tanz_t > 0.0 else 0.0)
	w.k.position.y = huepf
	w.schwanz.rotation = Vector3(sin(t * 2.2) * 0.12 + (0.7 if rennt else 0.0), sin(t * (9.0 if tanz_t > 0.0 else 3.0)) * 0.25, 0)
	w.kopf.rotation = Vector3(0.28 * float(k() == 9), sin(t * 1.1) * 0.25, sin(t * 0.8) * 0.1)
	var zappel := sin(t * 13.0) * 0.5
	var arm := 1.9 + zappel if tanz_t > 0.0 else (0.5 + absf(sin(t * 5.0)) * 0.7 if redet() else 0.0)
	w.arm_l.rotation.x = arm if not rennt else sin(schritt_t) * 0.8
	w.arm_r.rotation.x = arm * 0.8 if not rennt else -sin(schritt_t) * 0.8
	w.n.rotation.x = 0.0
	if k() == 2 and flucht_t <= 0.0 and tanz_t <= 0.0:    # liegt da und stöhnt
		w.k.rotation.x = 1.25
		w.k.position.y = 0.2
	else:
		w.k.rotation.x = 0.0
	if k() == 4 and teile.busch.visible:   # als Busch sieht man nur Augen; läuft er, wackelt alles
		w.k.rotation.z = sin(schritt_t) * 0.12 if rennt else 0.0
	else:
		w.k.rotation.z = 0.0


func _szene_leben(delta: float, t: float) -> void:
	match k():
		1:
			for i in zettel:
				zettel[i].visible = not hat_m(i) and int(st().n) > 0
				zettel[i].rotation.y = t + i
		6:
			for i in zettel:
				var n: Node3D = zettel[i]
				n.visible = not hat_m(i) and aktiv()
				if n.visible and fk.nah(n, 45.0):
					n.position = schein_ort(i)
					n.rotation = Vector3(sin(t * 2.3 + i) * 0.5, t * 0.9 + i, sin(t * 3.1 + i * 2.0) * 0.4)
		11:
			for i in zettel:
				var n: Node3D = zettel[i]
				var r: float = maxf(0.0, float(n.get_meta("ruettel", 0.0)) - delta)
				if r > 0.0:
					n.set_meta("ruettel", r)
					n.rotation.z = sin(t * 30.0) * 0.12 * r
				elif n.rotation.z != 0.0:
					n.rotation.z = 0.0
					for j in range(1, n.get_child_count()):
						n.get_child(j).visible = false
		7, 10, 12:
			if figuren.is_empty() or not fk.nah(figuren[0].n, 40.0):
				return
			for e in figuren:
				var n: Node3D = e.n
				if e.has("tier"):
					e.tier.bewegen(delta, 0.0, "freude" if k() == 12 and fest_t > 0.0 else "")
				elif e.get("kopf") != null:
					e.kopf.rotation.y = sin(t * 1.7 + e.i) * 0.3
				var hoch := absf(sin(t * 7.0 + e.i)) * 0.18 if k() == 12 and fest_t > 0.0 else 0.0
				if e.has("weg") or k() == 7 and hat_m(e.i):   # vertröstet: tritt nach hinten und wartet dort
					e["weg"] = float(e.get("weg", 9.0)) + delta
					n.position = e.p + Vector3(0, 0, -smoothstep(3.0, 5.0, float(e.weg)) * 0.9)
					n.rotation.y = lerpf(PI / 2.0, 0.0, smoothstep(3.0, 5.0, float(e.weg)))
				elif k() == 7:
					n.rotation.y = PI / 2.0 + sin(t * 1.2 + e.i) * 0.2
				n.position.y = hoch
				if e.has("h"):
					e["hammer"] = maxf(0.0, float(e.get("hammer", 0.0)) - delta)
					e.h.rotation.x = -0.4 - absf(sin(t * 9.0)) * 1.0 * minf(1.0, float(e.hammer))


## Nussfest: sechs Sätze, bei jedem fliegen Nüsse zu einem Gläubiger
func _fest(delta: float) -> void:
	fest_t += delta
	var n := int(fest_t / 4.2)
	if n != fest_satz and n < T.K12.size():
		fest_satz = n
		sag(tr(T.K12[n]), 4.0)
		tanz_t = 1.4
		main.play_sfx("kasse", hier, -8.0, 1.2)
		if n >= 1 and n <= 4:
			var ziel: Node3D = figuren[[0, 2, 3, 4][n - 1]].n
			for i in 8:
				_fliegt(ding("Nuss", main, hier), hier + Vector3(0, 1.2, 0), ziel.global_position + Vector3(randf_range(-0.4, 0.4), 0.1, randf_range(0.2, 0.7)), 0.7 + i * 0.07, 1.4, 3.0)
			main.confetti_at(ziel.global_position + Vector3(0, 1.8, 0))
		elif n == 5:
			for i in 3:
				_fliegt(ding("Nuss", main, hier, 0.0, 1.6), hier + Vector3(0, 1.2, 0), main.local_player.global_position + Vector3(0, 1.2, 0), 0.8 + i * 0.25, 1.2, 0.1)
			fk.campstreit.feiern("Pumpel! Pumpel! Pumpel!")
	if fest_t > 25.4 and fest_satz < 99:
		fest_satz = 99
		sag(tr(T.K12_ENDE[0]))
		main.confetti_at(hier + Vector3(0, 2.5, 0))
		main.play_sfx("fanfare", hier, -4.0)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("rudi")
	var geld: float = main.money
	var p: Node3D = main.local_player
	var wo: Vector3 = p.global_position
	var inv: Dictionary = main.inv.get(1, {}).duplicate()
	for q in [ORT1, ORT2, ORT3, ORT6, FASS, GERICHT, FEST, SCHLANGE + Vector3(6.8, 0, 0)] + NUESSE + SCHEINE + BESUCH:
		if main.lplan.flaeche(LP.MITTE + q) != "" or not LP.auf_strasse(LP.MITTE + q):
			f.append("rudi: Ort %s ist nicht frei" % q)
	main.prog["rudi"] = {}
	for n in range(1, ENDE):
		_kapitel(n)
		if n in [1, 2, 3, 6, 7, 10, 11, 12] and st().o.is_empty():
			f.append("rudi: Kapitel %d findet keinen Platz" % n)
		var d: Dictionary = main.prog.rudi
		if n in [9, 11] and k() != n:   # im Test ist manchmal kein Platz frei
			d.merge({"k": n, "ok": 0, "n": 0, "m": [], "l": [[wo.x, wo.z], [wo.x + 3.0, wo.z]], "tag": tag()}, true)
		for runde in 60:
			if not aktiv():
				break
			tat_ms.clear()
			if n == 8:
				_gefangen(1)
			elif n == 10:
				p.global_position = mitte() + GERICHT + Vector3(0, 0.1, 1.5)
				req_antwort(int(d.n), 1)
				if int(d.n) >= 3:
					_fertig(1)
			elif n == 12 and int(d.n) == 1:
				_fest_ende(1)
			else:
				tempo = 0.0
				hier = auf_geh(s_ort)[0]
				var z := ziele()
				if z.is_empty():
					f.append("rudi: Kapitel %d ohne Ziel" % n)
					break
				p.global_position = main._flat(z[0][2]) + Vector3(0, 0.1, 0)
				req_tat(z[0][0], z[0][1])
		if aktiv() or k() != n:
			f.append("rudi: Kapitel %d wird nicht fertig %s" % [n, main.prog.rudi])
	fest_t = -1.0
	# Alltag: ein Besuch, etwas verleihen, mit Zinsen zurück
	main.prog["rudi"].merge({"k": ENDE, "ok": 1, "tag": tag() - 1, "b": tag() - 3}, true)
	_weiter()
	if not besuch_da():
		f.append("rudi: kein Besuch %s" % [main.prog.rudi])
	main.inv[1] = {will(): 1}
	var it := will()
	p.global_position = besuch_ort()
	tat_ms.clear()
	req_tat("leih", 0)
	main.prog.rudi["tag"] = tag() - 1
	req_zins()
	if int(main.inv[1].get(it, 0)) != 2 + int(ZINS[posmod(int(st().v), ZINS.size())] == it) or str(st().pf) != "":
		f.append("rudi: Zinsen %s %s" % [main.inv[1], main.prog.rudi])
	for a in T.KAPITEL.slice(1):
		if not a.has_all(["titel", "neu", "tratsch", "wartet", "ende"]):
			f.append("rudi: Text fehlt %s" % [a])
	main.inv[1] = inv
	main._send_inv(1)
	main.money = geld
	p.global_position = wo
	if alt == null:
		main.prog.erase("rudi")
	else:
		main.prog["rudi"] = alt
	return f


func posen() -> void:
	var stellen := {1: [ORT1, 2.6], 2: [ORT2, 2.6], 3: [ORT3, 2.8], 4: [Vector3.INF, 3.0], 5: [Vector3.INF, 3.0], 6: [SCHEINE[0], 3.4], 7: [SCHLANGE + Vector3(2.6, 0, 0), 5.0], 8: [Vector3.INF, 3.2], 9: [Vector3.INF, 3.0], 10: [GERICHT, 4.4], 11: [Vector3.INF, 3.0], 12: [FEST, 4.6], 13: [Vector3.INF, 3.4], 14: [BESUCH[1], 2.8]}
	for n in stellen:
		main.shot_posen.append(["rudi_%02d" % n, func():
			main.day_time = 0.45
			main.unlocked_zone = maxi(int(main.unlocked_zone), AB_ZONE)
			main.prog["rudi"] = {"k": mini(n, ENDE), "ok": 1 if n == 13 else 0, "tag": tag(), "n": {1: 1, 5: 2, 9: 2}.get(n, 0), "m": [], "l": [], "wer": {}, "b": tag() if n == 14 else 0, "v": 1}
			main.prog.rudi["o"] = _versatz(mini(n, ENDE))
			if n in [6, 9, 11]:
				main.prog.rudi.l = _stellen(n)
			lauf_k = -1
			sig = ""
			await get_tree().create_timer(0.3).timeout
			var z: Vector3 = mitte() + stellen[n][0]
			if n in [4, 5, 8]:
				z = hier
			elif n == 6:
				z = main._flat(schein_ort(0))
			elif n in [9, 11] and not plaetze().is_empty():
				z = plaetze()[0]
			elif n == 13 and haus_n:
				z = haus_n.to_global(Vector3(0, 0, -0.8))
			var ab := (LP.MITTE - z).normalized() * float(stellen[n][1]) if n in [9, 11, 13] else Vector3(0.6, 0, float(stellen[n][1]))
			if absf(z.x - LP.MITTE.x) < 4.0 and n < 9:
				ab = Vector3(-float(stellen[n][1]) * signf(z.x + 0.01), 0, 0.8)
			main._pose(z + ab + Vector3(0, 0.1, 0), z + Vector3(0, 0.7, 0), -0.1)
			await get_tree().create_timer(1.4).timeout
			if n == 12:
				fest_fx()
				await get_tree().create_timer(5.4).timeout
			elif n == 3:
				reden(T.K3[1], "", 1)
				await get_tree().create_timer(0.4).timeout
			elif n == 14:
				use(["maerchen", 0, ""])
				await get_tree().create_timer(0.4).timeout])
