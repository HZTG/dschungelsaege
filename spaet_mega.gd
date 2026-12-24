extends "res://spaet_ereignis.gd"
## Update 165, neu in Update 185, Zone 25: der Mega-Baum ist ein Ort zum Hochsteigen. Man sieht am Baum, was dran ist (goldener Pfeil).
##   Anlauf (Kapitel wie bei den anderen Ereignissen): Lager aufschlagen, Steigeisen schmieden, Sturmhorn blasen
##   Stufe 1 Wurzelhöhle   2 Harzkammer   3 Stadt der Tiere   4 Ast-Wald   5 Krone und Opas Geheimnis   6 Entscheiden im Kreis
##   7 Fällen (Kerbe, Riesensäge, Fällkeile) oder stehen lassen (jede Etage wird ein Zuhause)   8 Geschichte fertig
## Aufgaben je Stufe: mega_texte.gd. Maße: mega_masse.gd. Modelle: mega_bau.gd. Aufzug: mega_aufzug.gd. Gegenwehr: mega_wehr.gd. Fällen: mega_fall.gd
## Die Arbeit zählt in Sekunden Hacken, nicht in Leben: eine bessere Axt hilft etwas, mehr Leute bekommen mehr zu tun (TEAM).
## Host rechnet. Stand: main.prog.mf {"s": Stufe, "p": Aufgabe, "d": [Anteile 0..1], "e": "faellen" oder "stehen", "w": wer, "h": eingesetzte Herzsplitter}.
## Beide Enden laufen durch main.mega_geschafft: main.won, main.prog.inseln (main.inseln_open: Werft und Winterinsel) und finale.on_win.

const M := preload("res://mega_masse.gd")
const Ruhe := preload("res://mega_ruhe.gd")
const T := preload("res://mega_texte.gd")
const TEAM := 0.3            # jeder weitere Mitspieler bringt so viel mehr Arbeit mit
const MITTEL := 1.6          # so viel mal Axt-Schaden macht ein normaler Hieb mit Kombo und Krit
const AST_W := [130.0, 190.0, 250.0]
const KERBE_W := [65.7, 83.0, 100.3]
const SPALT_W := [245.0, 263.0, 281.0]
const KISTE := Vector3(-2.3244, 26.0, -4.9847)   # P(335, 5.5, 26)
const LAGER := Vector3(-3.6770, 52.0, 3.6770)    # Balken: P(225, 5.2, 52)
const HORN := Vector3(9.5, 0, -35.0)
const BANK := Vector3(14.5, 0, -31.0)
const ZELT := Vector3(-17.0, 0, -32.0)
const FEUER := Vector3(-11.5, 0, -32.5)
const WAHL := [Vector3(-6.0, 0, -29.0), Vector3(6.0, 0, -29.0)]   # Kreis fällen, Kreis stehen lassen (rechts und links vom Weg)
const WAHL_R := 3.0
const WAHL_S := 7.0
const WAHL_NAH := 80.0
const WARTE_S := 60.0         # so lange warten die, die schon in einem Kreis stehen, auf alle anderen
const TRAG := {"keil": "MKeil", "balken": "MBalken", "stufe": "MRundholz"}   # das trägt man auf der Schulter
const TIERE := [["res://models/transport.glb", "Kapi", 0.75], ["res://models/ecken.glb", "Kitz", 1.0], ["res://models/tiere.glb", "Frosch", 1.6], ["res://models/tiere.glb", "Eule", 1.3],
	["res://models/ecken.glb", "Igel", 1.4], ["res://models/tiere.glb", "Pfau", 1.0], ["res://models/ecken.glb", "Kitz", 0.8], ["res://models/tiere.glb", "Frosch", 1.2]]
const AFFE := ["AffeKoerper", "AffeKopf", "AffeArmL", "AffeArmR", "AffeBeinL", "AffeBeinR", "AffeSchwanz"]

var bau: Node
var korb: Node
var wehr: Node
var fall: Node
var lager: Array = []        # je Kapitel eine Liste
var tier_n: Array = []       # Knoten der Tiere
var tier_st: Array = []      # alle: 0 wartet, Spieler-Nummer trägt es, -1 zu Hause
var affen: Array = []
var traegt := {}             # alle: Spieler -> true (Keil, Balken oder Stamm auf der Schulter)
var schulter := {}           # Spieler -> [Name, Modell]
var wahl_n: Node3D
var wahl_l: Array = []        # je Kreis [Scheibe, Tafel]
var wahl_warten: Array = []   # Tafel in der Mitte: worauf gewartet wird
var wahl_platz: Array = []    # leere Plätze mit Namen
var wahl_st := [0, 0, 1, 0.0, -1, WARTE_S, []]   # alle: links, rechts, Leute, Sekunden im Kreis, welcher Kreis gewinnt, Wartezeit, wer noch fehlt
var wahl_warte := WARTE_S
var wahl_ruf_ms := -99999
var wahl_t := 0.0
var wahl_w := -1
var brief_n: Node3D
var pfeile: Array = []
var blitz_n: Node3D
var blitz_t := 0.0
var fahrt_art := "korb"
var hin_t := {}              # Host: Spieler -> letzter Hinweis (ms)
var takt := 0.0
var opa_wo := ""             # "" weg, "krone" oder "unten"
var film_t := -1.0
var opa_wort := 0
var lz := 0.0
var gebaut := false          # ist gerade der gefällte Baum aufgebaut?
var saege_x := 0.0           # so weit steht die Säge gerade links oder rechts


func _ready() -> void:
	process_physics_priority = 5
	for e in [["bau", "mega_bau"], ["korb", "mega_aufzug"], ["wehr", "mega_wehr"], ["fall", "mega_fall"]]:
		var n: Node = load("res://%s.gd" % e[1]).new()
		n.name = e[0].capitalize()
		n.main = main
		n.g = self
		add_child(n)
		set(e[0], n)


# ================================================================ Anlauf (Kapitel)

func kapitel() -> Array:
	return [[8, "Am Lager hämmern", "Vor dem Mega-Baum ist Platz für euer letztes Lager. Baut es auf!", "Das Lager steht! Jetzt braucht ihr etwas zum Klettern."],
		[10, "Steigeisen schmieden", "Die Werkbank ist bereit. Schmiedet Steigeisen für alle!", "Die Steigeisen sind fertig!"],
		[1, "Ins Sturmhorn blasen", "Alles ist bereit. Ruft alle zusammen und blast ins Sturmhorn!", "Das Horn dröhnt durch den Wald. Der Mega-Baum ist aufgewacht!"]]


func werkzeug() -> Array:
	return ["Steigeisen", "Damit läufst du am und im Mega-Baum viel schneller."]


func warten() -> String:
	return "Der Mega-Baum schläft noch. Fällt noch %d Bäume in dieser Zone, dann geht es weiter."


func punkt() -> Vector3:
	return [ZELT + Vector3(1.5, 1.2, -1.5), BANK + Vector3(0, 1.1, 0), HORN + Vector3(0, 1.6, 0.6)][mini(kap(), 2)]


func griff_fx(n: int, k: int) -> void:
	var o := welt(punkt())
	if k == 2:
		return
	ton("holzblock" if k == 0 else "amboss", o, 2.0, 0.9 + 0.04 * n)
	main.chips(o, Color(0.8, 0.6, 0.3) if k == 0 else Color(1.0, 0.8, 0.4), 14)


func kapitel_fx(k: int) -> void:
	if not gebaut:
		for n in lager[mini(k, 3)]:
			huepf(n, 1.2)
	if k == 3:
		ton("sz_horn", welt(HORN), 8.0, 0.8)
		main._shake_near(main.local_player.global_position, 1.2, 70.0)
		blitz()


func nach_kapitel(k: int, _p: int) -> void:
	if k == 3:
		stufe_setzen(1)


# ================================================================ Stand

func mf() -> Dictionary:
	return main.prog.get("mf", {})


func s() -> int:
	return int(mf().get("s", 0))


func ph() -> int:
	return int(mf().get("p", 0))


func ende() -> String:
	return str(mf().get("e", ""))


func liste(st: int) -> Array:
	return (T.STEHEN if friedlich() else T.FAELLEN) if st == 7 else T.STUFEN.get(st, [])


## Welche Aufgabe ist gerade dran? "" = keine
func art() -> String:
	var l := liste(s())
	return l[ph()] if ph() < l.size() else ""


func anteil(i: int) -> float:
	var d: Array = mf().get("d", [])
	return float(d[i]) if i < d.size() else 0.0


## 0..1: so weit ist Teil i dieser Aufgabe, auch wenn sie schon lange vorbei ist oder erst kommt. st = Stufe (nur für "lift")
func weit(a: String, i := 0, st := 0) -> float:
	if st == 0:
		for k in T.STUFEN:
			if a in T.STUFEN[k]:
				st = k
				break
		if a in T.FAELLEN or a in T.STEHEN:
			st = 7
			if s() == 8:
				return 1.0 if a in liste(7) else 0.0
			if s() == 7 and not a in liste(7):
				return 0.0
	if s() != st:
		return 1.0 if s() > st else 0.0
	var p := liste(st).find(a)
	return anteil(i) if p == ph() else (1.0 if p < ph() else 0.0)


func friedlich() -> bool:
	return ende() == "stehen"


func gefaellt() -> bool:
	return s() == 8 and ende() == "faellen" or fall != null and fall.t >= 0.0


func spieler_da() -> int:
	var n := 0
	for p in main.players_node.get_children():
		if main._flat(p.global_position).distance_to(mitte()) < WAHL_NAH:
			n += 1
	return maxi(1, n)


func arbeit(n: int) -> float:
	return 1.0 + TEAM * (n - 1)


## Host schickt das alle 2 s, Gäste übernehmen es: so stimmt es auch für jeden, der mitten im Finale dazukommt
func stand() -> Array:
	return [n_tun, s(), ph(), traegt.keys(), tier_st, mf().get("d", [])] if bereit() or art() != "" else []


func setze(a: Array) -> void:
	n_tun = int(a[0])
	if a.size() < 6 or int(a[1]) != s() or int(a[2]) != ph():  # noch von der Aufgabe davor
		return
	traegt = {}
	for p in a[3]:
		traegt[int(p)] = true
	tier_st = (a[4] as Array).duplicate()
	if mf().has("d"):
		mf()["d"] = (a[5] as Array).duplicate()


func groesse(a: String) -> int:
	return mini(8, 4 + 2 * (spieler_da() - 1)) if a == "tier" else int(T.ART[a].n)


## Host: neue Stufe, erste Aufgabe
func stufe_setzen(neu: int) -> void:
	var m := mf().duplicate(true)
	m["s"] = neu
	main.prog["mf"] = m
	aufgabe_setzen(0)


## Host
func aufgabe_setzen(p: int) -> void:
	var m := mf()
	m["p"] = p
	var d := []
	if art() != "":
		for i in groesse(art()):
			d.append(0.0)
	m["d"] = d
	traegt = {}
	tier_st = d.map(func(_x): return 0)
	wahl_t = 0.0
	wahl_warte = WARTE_S
	if main.specials.has(0):  # die Lebens-Zahl folgt der Geschichte
		main.specials[0].hp = main.MEGA_HP * _rest()
	main.sync_prog.rpc(main.prog)
	sp.fx.rpc(z, "stufe", [s(), p])
	main.save_game()


## so viel von der ganzen Geschichte ist noch übrig (1..0), für Leiste und Karte
func _rest() -> float:
	var st := clampi(s(), 0, 8)
	if st == 0 or st == 8:
		return 1.0 if st == 0 else 0.002
	var d: Array = mf().get("d", [])
	var teil_ := 0.0
	for x in d:
		teil_ += clampf(float(x), 0.0, 1.0) / d.size()
	return clampf(1.0 - (st - 1 + (ph() + teil_) / maxf(1.0, liste(st).size())) / 7.0, 0.002, 1.0)


# ================================================================ Wo ist was? (lokal)

func teil_ort(a: String, i: int) -> Vector3:
	match a:
		"tor":
			return P(0, 15.2) + M.quer(0) * (-2.4 + 1.2 * i)
		"wurzel":
			return P(36.0 + 72.0 * i, 7.4)
		"lift":
			return P(M.KORB_W, M.KORB_R) + M.quer(M.KORB_W) * 3.3 if s() == 1 else P(M.KORB_W, 13.0 if s() < 4 else 16.0, M.ETAGE[clampi(s() - 1, 0, 4)])
		"keil":
			return P(M.SPALT[i], 10.0, 26)
		"bernstein":
			return M.auf_weg(1, [0.10, 0.19, 0.28][i])
		"balken":
			return M.auf_weg(2, (10.0 + 12.0 * i) / 360.0)
		"stufe":
			return M.auf_weg(3, i / 4.0)
		"tier":
			return P(M.HEIME[i], 8.6, 52)
		"baum":
			return M.auf_ast(i)
		"ast":
			return P(AST_W[i], 10.2, 118)
		"schau":
			return P(310, 10.8, 118)
		"kerbe":
			return P(KERBE_W[i], 16.0)
		"spalt":
			return P(SPALT_W[i], 16.0)
		"saege":
			return saege_mitte() + P(353, 17.5) * (1.0 if i == 0 else -1.0)
		"heim":
			return [P(0, 9.0), P(40, 8.0, 26), P(40, 8.5, 52), P(285, 20.0, 84), P(40, 14.5, 118)][i]
	return Vector3.ZERO


func saege_mitte() -> Vector3:
	return P(263, lerpf(13.5, 2.0, weit("saege")))


func hol_ort(a: String) -> Vector3:
	return {"keil": KISTE, "balken": LAGER}.get(a, P(56, 15.6, 84))


func tier_ort(i: int) -> Vector3:
	return P(20.0 + 45.0 * i, 4.2 + 0.8 * (i % 3), 52)


## Auf welcher Höhe spielt die Aufgabe?
func hoch_von(a: String) -> float:
	if a == "heim":
		for i in 5:
			if anteil(i) < 1.0:
				return M.ETAGE[i]
	return M.ETAGE[clampi(s() - 1, 0, 4)] if s() <= 5 else 0.0


## Balken und Treppe geht nur der Reihe nach
func dran_ist(a: String, i: int) -> bool:
	return anteil(i) < 1.0 and (not a in ["balken", "stufe"] or i == 0 or anteil(i - 1) >= 1.0)


# ================================================================ Anschauen

## main.special_info: was am Baum steht, wenn man ihn anschaut. Das Teil, vor dem man steht, ist das Ziel der Axt
func info(d: Dictionary) -> Dictionary:
	var a := art()
	var lp = main.local_player
	var i := dran(lp.global_position) if lp else -1
	if i >= 0:
		d["name"] = tr(T.ART[a].name)
		d["hp"] = 100.0 * (1.0 - anteil(i))
		d["max"] = 100.0
		var o := teil_ort(a, i)
		if a in ["kerbe", "spalt"]:
			d["pos"] = mitte()
			d["r"] = 15.2
		else:
			d["pos"] = welt(o if a != "keil" else P(M.SPALT[i], 11.6, 26))
			d["r"] = {"tor": 0.62, "wurzel": 1.1, "keil": 1.25, "bernstein": 1.5, "baum": 0.62, "ast": 1.1}.get(a, 1.0)
			d["h"] = 3.0
		return d
	d["locked"] = true
	if s() == 0:
		d["msg"] = "Er merkt es gar nicht. Schlagt erst euer Lager vor ihm auf."
	elif friedlich():
		d["msg"] = "Er bleibt stehen. Versprochen."
	elif a == "wahl":
		d["msg"] = "Erst müsst ihr euch entscheiden. Stellt euch zusammen in einen Kreis."
	else:
		d["msg"] = T.HINWEIS.get(a, T.HINWEIS[""])
	return d


func ziel() -> Dictionary:
	var e := super()
	if not e.is_empty():
		return e
	if main.unlocked_zone < main.MAX_ZONE or art() == "":
		return {}
	var a := art()
	var wo_ := welt(_zeig_ort(a))
	return {"titel": tr("Mega-Baum: %s") % (tr(M.NAMEN[s() - 1]) if s() <= 5 else (tr("Entscheidung") if s() == 6 else tr("Das Ende"))), "text": T.ART[a].ziel, "pos": wo_, "ort": "Mega-Baum"}


func _zeig_ort(a: String) -> Vector3:
	if a == "wahl":
		return (WAHL[0] + WAHL[1]) * 0.5
	if a in TRAG and not traegt.has(main._my_id()) and not _hammer_offen():
		return hol_ort(a)
	for i in mf().get("d", []).size():
		if anteil(i) < 1.0:
			return teil_ort(a, i)
	return Vector3.ZERO


func _hammer_offen() -> bool:
	return mf().get("d", []).any(func(x): return float(x) > 0.0 and float(x) < 1.0)


# ================================================================ Host: Arbeit

func winkel(p: Vector3) -> float:
	var l := hier(p)
	return rad_to_deg(atan2(l.x, -l.z))


static func ab(a: float, b: float) -> float:
	return absf(wrapf(a - b, -180.0, 180.0))


## Welches Teil trifft man von hier mit der Axt? -1 = keins
func dran(p: Vector3) -> int:
	var a := art()
	if a == "" or not T.ART[a].has("sek"):
		return -1
	var l := hier(p)
	var best := -1
	var nah_ := 7.5 if a in ["kerbe", "spalt"] else 5.4
	for i in mf().d.size():
		if anteil(i) >= 1.0 or a == "keil" and anteil(i) <= 0.0:
			continue
		var w := l.distance_to(teil_ort(a, i))
		if a == "baum":  # an seinem Nachbarn weiter außen zu hacken zählt genauso
			w = minf(w, l.distance_to(teil_ort(a, i + 5)))
		if w < nah_:
			nah_ = w
			best = i
	return best


## Host, aus main._damage_special: ein Hieb auf den Mega-Baum. true = jetzt fällt er
func hieb(peer: int, dmg: float) -> bool:
	var p: Node3D = main._player(peer)
	if p == null or art() == "":
		return false
	var i := dran(p.global_position)
	if i < 0:
		var jetzt := Time.get_ticks_msec()
		if jetzt - int(hin_t.get(peer, -9999)) > 6000 and not friedlich():
			hin_t[peer] = jetzt
			main._tell(peer, T.HINWEIS.get(art(), T.HINWEIS[""]))
		return false
	main.finale.on_mega_hit(peer)
	return arbeiten(i, main.tool_cd_fuer(peer) * clampf(dmg / maxf(1.0, main.tool_dmg_fuer(peer) * MITTEL), 0.4, 10.0) / arbeit(spieler_da()))


## Host: so viele Sekunden Arbeit an Teil i. true = der letzte Schlag
func arbeiten(i: int, sek: float) -> bool:
	return plus(i, sek / float(T.ART[art()].sek))


## Host: x von Teil i geschafft. true = alles ist fertig, jetzt fällt er (oder er bleibt für immer)
func plus(i: int, x: float) -> bool:
	var m := mf()
	m.d[i] = minf(1.0, float(m.d[i]) + x)
	sp.fx.rpc(z, "hieb", [i, m.d[i]])
	if float(m.d[i]) < 1.0:
		return false
	sp.fx.rpc(z, "teil", [art(), i])
	main.sync_prog.rpc(main.prog)
	if m.d.any(func(y): return float(y) < 1.0):
		return false
	return weiter_()


## Host: eine Aufgabe ist ganz fertig
func weiter_() -> bool:
	if ph() + 1 < liste(s()).size():
		aufgabe_setzen(ph() + 1)
		return false
	if s() == 7:
		return true
	_lohn()
	stufe_setzen(s() + 1)
	return false


func _lohn() -> void:
	var g: float = 48.0 * main.zone_value(main.MAX_ZONE) * main.mill_mult()
	print("MP spaet_mega.gd:457 ", main.money)
	main.money += g
	for p in main.players_node.get_children():
		if main._flat(p.global_position).distance_to(mitte()) < WAHL_NAH:
			main._give(p.peer_id, "juwel", 1)
	main._send_team(0, "Geschafft: %s! Der Mega-Baum schenkt jedem ein Juwel. +%s Geld" % [tr(T.ETAGE_N[clampi(s() - 1, 0, 4)]), main.fmt(g)])


## Host: solange hier jemand arbeitet, wehrt er sich (finale.gd fragt "last")
func _wach() -> void:
	if main.specials.has(0):
		main.specials[0].last = Time.get_ticks_msec()


func bitte(p: int, was: String, i: int) -> void:
	var pl: Node3D = main._player(p)
	if pl == null:
		return
	if was == "tun":
		super(p, was, i)
		return
	var a := art()
	var n: int = mf().get("d", []).size()
	match was:
		"hol":
			if a in TRAG and not traegt.has(p) and bei(p, welt(hol_ort(a)), 6.0):
				traegt[p] = true
				_tragen()
				_wach()
		"setzen":
			if a in TRAG and traegt.has(p) and i >= 0 and i < n and anteil(i) <= 0.0 and dran_ist(a, i) and bei(p, welt(teil_ort(a, i)), 7.0):
				traegt.erase(p)
				_tragen()
				sp.fx.rpc(z, "gesetzt", [i])
				plus(i, 0.04)
				_wach()
		"hammer":
			var jetzt := Time.get_ticks_msec()
			if a == "" or not T.ART[a].has("schlag") or i < 0 or i >= (2 if a == "saege" else n) or not bei(p, welt(teil_ort(a, i)), 8.0) or jetzt - int(srv.get(p, -9999)) < 280:
				return
			if a != "saege" and (not dran_ist(a, i) or a in TRAG and anteil(i) <= 0.0):
				return
			var x := 1.0
			if a == "saege":  # im Takt ziehen zählt voll
				var pause: int = jetzt - int(srv.get(p, -9999))
				x = 1.0 if pause > 800 and pause < 2200 else 0.5
				sp.fx.rpc(z, "zug", [i, x])
				i = 0
			srv[p] = jetzt
			main.finale.on_mega_hit(p)
			_wach()
			if plus(i, x / float(T.ART[a].schlag) / arbeit(spieler_da())) and friedlich():
				main.mega_geschafft(pl.player_name)
		"splitter":
			if a == "tor" and bei(p, welt(P(0, 17.5)), 9.0):
				einsetzen()
		"nehmen":
			if a == "tier" and i >= 0 and i < tier_st.size() and int(tier_st[i]) == 0 and not tier_st.has(p) and bei(p, welt(tier_ort(i)), 6.0):
				tier_st[i] = p
				sp.fx.rpc(z, "tiere", [tier_st, i])
				_wach()
		"nest":
			var t := tier_st.find(p)
			if a == "tier" and t >= 0 and bei(p, welt(teil_ort("tier", t)), 7.0):
				tier_st[t] = -1
				sp.fx.rpc(z, "tiere", [tier_st, t])
				plus(t, 1.0)
		"schau":
			if a == "schau" and bei(p, welt(teil_ort("schau", 0)), 8.0):
				plus(0, 1.0)


## Host: gefundene Herzsplitter (main.prog.herz, Kapitel 0 bis 4) ins Tor setzen. Jeder öffnet seine Wurzel sofort.
func einsetzen() -> void:
	var m := mf()
	if not m.has("h"):
		m["h"] = []
	for k in main.prog.get("herz", []):
		if art() == "tor" and int(k) >= 0 and int(k) < 5 and not int(k) in m.h.map(func(x): return int(x)):
			m.h.append(int(k))
			sp.fx.rpc(z, "splitter", [int(k)])
			if anteil(int(k)) < 1.0:
				plus(int(k), 1.0)
				m = mf()


func offen_splitter() -> int:
	var drin: Array = mf().get("h", []).map(func(x): return int(x))
	return main.prog.get("herz", []).filter(func(k): return not int(k) in drin).size()


func _tragen() -> void:
	sp.fx.rpc(z, "traegt", [traegt.keys()])


## Host: die Entscheidung. Alle in der Nähe müssen im selben Kreis stehen, und mindestens das halbe Team muss da sein.
## Host. Sind sich alle einig, geht es sofort los. Sonst warten die im Kreis höchstens WARTE_S, dann zählt die Mehrheit der Anwesenden.
## Wessen Verbindung weg ist (player.schlaeft), der zählt gar nicht.
func _wahl_takt(dt: float) -> void:
	var im := [0, 0]
	var fehlt := []
	for p in main.players_node.get_children():
		if p.schlaeft():
			continue
		var l := hier(p.global_position)
		var k := -1
		for i in 2:
			if Vector2(l.x - WAHL[i].x, l.z - WAHL[i].z).length() < WAHL_R and l.y < 4.0:
				k = i
		if k < 0:
			fehlt.append(p)
		else:
			im[k] += 1
	var alle_: int = im[0] + im[1] + fehlt.size()
	var meiste: int = maxi(im[0], im[1])
	if meiste == 0:
		wahl_warte = WARTE_S
	elif meiste < alle_:
		if wahl_warte >= WARTE_S and Time.get_ticks_msec() - wahl_ruf_ms > 30000:
			wahl_ruf_ms = Time.get_ticks_msec()
			for p in fehlt:
				main._tell(p.peer_id, "Am Mega-Baum läuft die Wahl! Komm in einen Kreis, sonst entscheiden die anderen in einer Minute.")
		wahl_warte = maxf(0.0, wahl_warte - dt)
	var w := -1
	if im[0] != im[1] and (meiste == alle_ or wahl_warte <= 0.0):
		w = 0 if im[0] > im[1] else 1
	wahl_t = wahl_t + dt if w >= 0 and w == wahl_w else 0.0
	wahl_w = w
	sp.fx.rpc(z, "wahl", [im[0], im[1], alle_, wahl_t, w, wahl_warte, fehlt.slice(0, 5).map(func(p): return p.player_name) if meiste > 0 else []])
	if wahl_t >= WAHL_S:
		entscheiden("faellen" if w == 0 else "stehen")


func entscheiden(e: String) -> void:
	main.prog.mf["e"] = e
	stufe_setzen(7)
	main._send_team(0, "Entschieden: Ihr fällt den Mega-Baum!" if e == "faellen" else "Entschieden: Der Mega-Baum bleibt stehen!")


## Host, aus main.mega_geschafft: Geschichte zu Ende
func fertig_machen(wer: String) -> void:
	if ende() == "":
		main.prog["mf"] = {"s": 7, "p": 2, "d": [1.0], "e": "faellen"}
	main.prog.mf["w"] = wer
	main.prog.mf["s"] = 8
	main.prog.mf["p"] = 0
	fall.roden()
	sp.fx.rpc(z, "stufe", [8, 0])


## Host, main.req_prestige: neue Runde, das Lager steht schon, das Horn wartet
func neue_runde() -> void:
	if ende() == "faellen":
		fall.waldrueck()
	main.prog["mf"] = {}
	setze_er(2 if entdeckt_einmal() else 0, 0)
	tier_st = []
	traegt = {}


func entdeckt_einmal() -> bool:
	return daten().get("wz", {}).has("25")


## Prüf-Spieler: macht einen Schritt, gibt die Sekunden zurück, die ein Mensch dafür braucht (0 = nichts zu tun)
func bot() -> float:
	if not fertig():
		return super()
	var a := art()
	if a == "":
		return 0.0
	var st0 := s()
	var p0 := ph()
	var weg_ := 0.0
	if a == "wahl":
		entscheiden("faellen")
		return 45.0  # hinunter fahren, reden, sieben Sekunden im Kreis stehen
	for i in mf().d.size():
		if anteil(i) >= 1.0:
			continue
		var art_: Dictionary = T.ART[a]
		var t := 0.0
		if art_.has("sek"):
			t = main.tool_cd() * 6.0
			if anteil(i) <= 0.0:
				weg_ = 14.0 if a != "keil" else 24.0  # hingehen, beim Keil erst holen
			if arbeiten(i, t):
				main.specials[0].hp = 0.0
				main.mega_geschafft("Bot")
			t *= 1.3  # ausweichen, hüpfen, kleben
		elif art_.has("schlag"):
			t = 1.25 if a == "saege" else 0.6
			if anteil(i) <= 0.0:
				weg_ = 26.0 if a in TRAG else 12.0
			if plus(i, 1.0 / float(art_.schlag)) and friedlich():
				main.mega_geschafft("Bot")
		elif a == "tier":
			plus(i, 1.0)
			t = 20.0
		else:
			plus(i, 1.0)
			t = 38.0  # Opas Geschichte anschauen
		if s() != st0:
			weg_ += 40.0  # die nächste Etage hinauf, umschauen
		elif ph() != p0:
			weg_ += 12.0
		return t + weg_
	return 0.0


## so viele Minuten dauern alle Aufgaben mit n Leuten ungefähr (Hacken und Hämmern, dazu die Wege)
func dauer(n: int) -> float:
	var sek := 0.0
	for a in T.ART:
		if a in ["heim", "wahl", "schau"]:
			continue
		var x: Dictionary = T.ART[a]
		var teile_: int = mini(8, 4 + 2 * (n - 1)) if a == "tier" else int(x.n)
		var einer: float = float(x.sek) * 1.3 * arbeit(n) if x.has("sek") else float(x.get("schlag", 0)) * (1.25 if a == "saege" else 0.6) * arbeit(n)
		var weg_: float = {"tier": 20.0, "keil": 24.0, "balken": 26.0, "stufe": 26.0}.get(a, 14.0)
		var mal := 5 if a == "lift" else 1
		sek += mal * (teile_ * einer / n + ceilf(float(teile_) / n) * weg_)
	return sek / 60.0


# ================================================================ Alle: es ist etwas passiert

func fx(was: String, d: Array) -> void:
	match was:
		"stufe":
			traegt = {}
			if art() == "tier":
				tier_st = mf().get("d", []).map(func(_x): return 0)
			_stufe_fx(int(d[0]), int(d[1]))
		"hieb":
			_lokal(int(d[0]), float(d[1]))
			if node:
				_fortschritt(int(d[0]))
		"teil":
			_lokal(int(d[1]), 1.0)
			if node:
				_teil_fx(str(d[0]), int(d[1]))
		"traegt":
			traegt = {}
			for p in d[0]:
				traegt[int(p)] = true
			ton("kiste" if art() == "keil" else "holzblock", welt(hol_ort(art())), -4.0, 0.8)
		"gesetzt":
			ton("bumm", welt(teil_ort(art(), int(d[0]))), 2.0, 1.2)
		"zug":
			saege_x = 1.6 if int(d[0]) == 0 else -1.6
			tut_t = 0.25
			ton("ritsch", welt(teil_ort("saege", int(d[0]))), 0.0, 0.7 if float(d[1]) >= 1.0 else 1.5)
			if node:
				main.chips(welt(saege_mitte() + P(353, 16.0) * signf(saege_x) + Vector3(0, 3.0, 0)), Color(0.95, 0.8, 0.5), 16)
		"splitter":
			ton("sz_stern", welt(P(0, 18, 6)), 4.0, 0.9)
			if node:
				zeigen()
				main.chips(welt(bau.teile["Splitter%d" % int(d[0])].position if bau.teile.has("Splitter%d" % int(d[0])) else P(0, 18, 6)), Color(1.0, 0.72, 0.3), 40)
		"tiere":
			tier_st = (d[0] as Array).duplicate()
			var i := int(d[1])
			var heim: bool = int(tier_st[i]) < 0
			ton("herz" if heim else "quiek", welt(teil_ort("tier", i) if heim else tier_ort(i)), 0.0, 1.2)
			if node and heim:
				main.chips(welt(teil_ort("tier", i) + Vector3(0, 1.4, 0)), Color(1.0, 0.55, 0.6), 18)
		"wahl":
			wahl_st = d
			_wahl_text()
		_:
			super(was, d)


## Zwischenstand auch bei Gästen, ohne den ganzen Spielstand zu schicken
func _lokal(i: int, x: float) -> void:
	var m := mf()
	if m.has("d") and i < m.d.size():
		m.d[i] = x


func _stufe_fx(n: int, p: int) -> void:
	if headless:
		return
	main.finale.bar_t = 0.0
	var a := art()
	if a != "":
		main.show_banner(tr(T.ART[a].titel), tr(T.ART[a].ziel))
	if node:
		if n >= 1 and n <= 5 and p == 0 or a == "kerbe":
			blitz()
		ton("creak", main.local_player.global_position + Vector3(0, 9, 0), 6.0, 0.5)
		main._shake_near(main.local_player.global_position, 0.6, 60.0)
		zeigen()
		if [n, p] in [[1, 1], [5, 0]]:  # Update 187: die große Melodie, wenn das Tor aufgeht und wenn es in die Krone geht
			main.eigenklang.gross()
	if n == 6:
		_geheimnis()


func _fortschritt(i: int) -> void:
	var a := art()
	tut_t = 0.25
	if a == "" or a == "schau":
		return
	main.finale.leiste(_rest(), T.ART[a].name, anteil(i))
	if T.ART[a].has("schlag") and a != "saege":
		var o := welt(teil_ort(a, i) + Vector3(0, 1.0, 0))
		ton("hammer", o, 0.0, randf_range(0.85, 1.1))
		main.chips(o, Color(0.85, 0.65, 0.35), 10)
	zeigen()


func _kippt(a: String, i: int, spaeter: float) -> void:
	var g: Node3D = bau.teile["%s%d" % [a, i]]
	var kopie: Node3D = g.duplicate(0)
	g.get_parent().add_child(kopie)
	kopie.visible = true
	var tw := kopie.create_tween()
	tw.tween_property(kopie, "rotation:x", -1.5, 1.0).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD).set_delay(spaeter)
	if a == "ast":
		tw.tween_property(kopie, "position:y", 40.0, 2.4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	else:
		tw.tween_property(kopie, "scale", Vector3.ONE * 0.02, 0.5).set_delay(0.4)
	tw.tween_callback(kopie.queue_free)


func _teil_fx(a: String, i: int) -> void:
	var o := welt(teil_ort(a, i) + Vector3(0, 1.5, 0))
	match a:
		"wurzel", "tor", "ast", "baum":
			if a == "baum" or a == "ast":  # kippt vom Stamm weg und fällt durch die Wolken
				for k in ([i, i + 5] if a == "baum" else [i]):
					_kippt(a, k, 0.0 if k == i else 0.6)
		"bernstein":
			main.notify_local(["Im Bernstein steckt Opas alte Mütze!", "Im Bernstein steckt eine kleine Holz-Lok!", "Im Bernstein steckt eine winzige Axt. Die war bestimmt von Hauke!"][i])
			main.confetti_at(o)
		"balken", "stufe", "lift", "heim":
			ton("fanfare", o, -4.0, 1.2)
			main.confetti_at(o)
			zeigen()
			if a == "heim":
				huepf(bau.teile["MHeim%d" % i], 1.04)
			return
		"tier", "schau", "saege":
			return
	ton("fall" if a in ["baum", "ast"] else ("stein" if a in ["keil", "bernstein"] else "bumm"), o, 2.0 if a in ["baum", "ast"] else -1.0, 0.8)
	main.play_sfx("hk_krach_0", o, 4.0, 0.7, false, "Hacken")
	main._shake_near(o, 0.8, 45.0)
	var c: Color = Color(1.0, 0.72, 0.3) if a in ["keil", "bernstein"] else Color(0.85, 0.65, 0.4)
	for k in 4:
		main.chips(o + Vector3(randf_range(-1, 1), randf_range(0, 2), randf_range(-1, 1)), c, 26)
	zeigen()


# ================================================================ Opas Geheimnis

func _geheimnis() -> void:
	var lp = main.local_player
	if lp == null or hier(lp.global_position).y < 90.0 or main._flat(lp.global_position).distance_to(mitte()) > 60.0:
		return
	_opa("krone")
	opa_wort = 0
	film_t = 0.0
	if not main.film.kann():
		return  # die Sätze kommen dann als Meldung (nah)
	var takt_f := func(t: float) -> void:
		var i := clampi(int((t - 0.6) / 4.3), 0, T.OPA_SAGT.size() - 1)
		main.film.sagen(tr(T.OPA_SAGT[i]))
		film_t = -1.0
	var hin := func(t: float) -> Array:
		if t < 9.0:
			return [welt(P(311.0, lerpf(17.4, 13.4, smoothstep(0.0, 8.0, t)), 120.1)), welt(P(310.0, 9.4, 119.75))]
		return [welt(P(lerpf(322.0, 318.0, (t - 9.0) / 18.0), 16.6, 120.2)), welt(P(302.0, 11.2, 119.7))]
	main.film.szene(0.8 + 4.3 * T.OPA_SAGT.size(), hin, "", "", 99.0, takt_f, func(): pass)


## Opa steht oben an der Höhle oder unten bei den Kreisen
func _opa(wo_: String) -> void:
	if opa_wo == wo_:
		return
	opa_wo = wo_
	if wo_ == "":
		main.anfang._opa_weg()
		return
	var p := P(300, 13.2, 118.05) if wo_ == "krone" else Vector3(2.4, 0, -32.5)
	var hin := P(322, 16.0) - P(300, 13.2) if wo_ == "krone" else Vector3(-0.5, 0, -1.0)
	hin = xf().basis * hin
	main.anfang._opa_da(welt(p), atan2(-hin.x, -hin.z))
	main.anfang.opa.axt.visible = false


## Der Brief am Ende (Kiste am Stumpf oder in der Krone)
func brief() -> void:
	var t: String = tr(T.BRIEF[ende() if T.BRIEF.has(ende()) else "faellen"])
	if sp.opa.anzahl() >= sp.opa.ZONEN.size():
		t += "\n\n" + tr("PS: Du hast alle fünf Pfosten gefunden? Die hatte ich ganz vergessen. Schön, dass du so gut hinschaust.")
	sp.d.ecken.brief = [tr("Opas Brief"), t]
	main.open_overlay("eckbrief")


# ================================================================ Modelle

func bauen() -> void:
	tier_n = []
	affen = []
	schulter = {}
	pfeile = []
	wahl_l = []
	lager = [[], [], [], []]
	blitz_n = null
	brief_n = null
	gebaut = gefaellt()
	bau.bauen(gebaut)
	if gebaut:
		brief_n = lteil("OpaKiste", P(12, 21.0), 0.2)
		var tr_ := teil_aus("res://models/camp159.glb", "Abl1", P(5, 21.5), 0.0, null)
		tr_.scale = Vector3.ONE * 1.4
		return
	korb.bauen()
	# Lager
	lager[1] = [lteil("MZelt", ZELT, 0.9), lteil("MFeuer", FEUER), lteil("MWerkbank", BANK, -0.8)]
	lager[2] = [lteil("Steigeisen", BANK + Vector3(-0.3, 1.05, 0), -0.8)]
	lager[3] = [lteil("MHorn", HORN, PI)]
	kiste(Vector3(2.4, 1.1, 1.2), BANK + Vector3(0, 0.55, 0), null, Vector3(0, -0.8, 0))
	licht(FEUER + Vector3(0, 1.4, 0), Color(1.0, 0.65, 0.3), 14.0, 2.6, true)
	for i in 8:
		var t: Array = TIERE[i]
		var n := Node3D.new()
		bau.stock[2].add_child(n)
		var mi := MeshInstance3D.new()
		mi.mesh = main.glb_mesh(t[0], t[1])
		if str(t[0]).ends_with("ecken.glb"):
			mi.material_override = main.zonen.blick_stoff
		mi.scale = Vector3.ONE * float(t[2])
		n.add_child(mi)
		tier_n.append(n)
	for i in 3:  # drei Affen wohnen auch hier
		var n := Node3D.new()
		bau.stock[2].add_child(n)
		for pn in AFFE:
			var mm := MeshInstance3D.new()
			mm.mesh = main.glb_mesh("res://models/affe.glb", pn)
			mm.position = main.glb_pos("res://models/affe.glb", pn)
			n.add_child(mm)
		affen.append(n)
	_wahl_bauen()
	for i in 10:
		pfeile.append(lteil("MPfeil"))
		pfeile[i].scale = Vector3.ONE * 1.3
	blitz_n = lteil("MBlitz", Vector3(0, 60.0, 0))
	blitz_n.visibility_range_end = 900.0
	blitz_n.scale = Vector3.ONE * 2.4
	blitz_n.visible = false


func _wahl_bauen() -> void:
	wahl_n = Node3D.new()
	node.add_child(wahl_n)
	for k in 2:
		lteil("WahlKreis", WAHL[k], 0.0, wahl_n)
		if k == 0:
			lteil("WahlBlock", WAHL[k], 0.0, wahl_n)
			var ax := MeshInstance3D.new()
			ax.mesh = main.glb_mesh("res://models/anfang.glb", "OpasAxt")
			ax.position = WAHL[k] + Vector3(0, 1.45, 0)
			ax.rotation = Vector3(0, 0.5, 2.6)
			ax.scale = Vector3.ONE * 1.6
			wahl_n.add_child(ax)
		else:
			lteil("WahlHaus", WAHL[k], 0.0, wahl_n)
		var gm := StandardMaterial3D.new()
		gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		gm.albedo_color = Color(1.0, 0.55, 0.25, 0.35) if k == 0 else Color(0.45, 0.95, 0.5, 0.35)
		var sch := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 1.0
		cy.bottom_radius = 1.0
		cy.height = 0.05
		cy.radial_segments = 28
		cy.material = gm
		sch.mesh = cy
		sch.position = WAHL[k] + Vector3(0, 0.08, 0)
		sch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wahl_n.add_child(sch)
		wahl_l.append([sch, _tafel("waldzonen", "RiesenTafel", Vector3(9.6 * (2 * k - 1), 0, -26.0), 2.2, 1.49, 460)])
	wahl_warten = _tafel("waldzonen", "RiesenTafel", Vector3(0, 0, -23.6), 2.3, 1.49, 460)
	wahl_platz = []
	for i in 5:  # leere Plätze mit Namen für die, die noch fehlen
		var o := Vector3(2.1 * (i - 2), 0, -26.0 - 0.2 * absf(i - 2))
		var b := _tafel("ziele", "WahlSchild", o + Vector3(0, 0, 0.75), 2.4, 1.06, 180)
		var st := MeshInstance3D.new()
		st.mesh = main.glb_mesh("res://models/band.glb", "Stumpf")
		st.scale = Vector3.ONE * 0.4
		st.position.z = -0.34
		st.rotation.y = i * 1.3
		b[0].get_parent().add_child(st)
		wahl_platz.append(b)


## Zwei Holztafeln Rücken an Rücken, damit der Pfosten auf keiner Seite vor der Schrift steht. Gibt beide Schriften zurück, ihr Elternknoten ist die Tafel
func _tafel(datei: String, mesh: String, o: Vector3, gross: float, mitte_y: float, breit: int) -> Array:
	var n := Node3D.new()
	n.position = o
	n.scale = Vector3.ONE * gross
	wahl_n.add_child(n)
	var l := []
	for v in 2:
		var t := MeshInstance3D.new()
		t.mesh = main.glb_mesh("res://models/%s.glb" % datei, mesh)
		t.rotation.y = PI * v
		n.add_child(t)
		var vorn: float = t.mesh.get_aabb().position.z - 0.02
		var s: Label3D = sp.d.schild("", n, Vector3(0, mitte_y, vorn if v == 0 else -vorn), 46, Color(1.0, 0.93, 0.74), PI * (1 - v))
		s.outline_size = 14
		s.outline_modulate = Color(0.2, 0.1, 0.04)
		s.double_sided = false
		s.width = breit
		s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		s.line_spacing = -6.0
		s.set_meta("schrift_frei", true)
		l.append(s)
	return l


## Verdeckt ein Namensschild (Mitte o, halbe Größe halb) von auge aus eine der drei Tafeln? Dann geht es so lange aus (namensschild.gd)
func vor_tafel(auge: Vector3, o: Vector3, halb: Vector3) -> bool:
	if node == null or gebaut or not is_instance_valid(wahl_n) or not wahl_n.is_visible_in_tree():
		return false
	var a := hier(auge)
	var b := hier(o)
	for l in [wahl_l[0][1], wahl_l[1][1], wahl_warten]:
		var t: Node3D = l[0].get_parent()
		if not t.visible or absf(b.z - a.z) < 0.1:
			continue
		var m: Vector3 = t.position + Vector3(0, 1.49 * t.scale.y, 0)
		var k := (m.z - a.z) / (b.z - a.z)
		if k <= 1.0:  # das Schild ist dahinter
			continue
		var d := a.lerp(b, k) - m
		if absf(d.x) < 1.15 * t.scale.x + halb.x * k and absf(d.y) < 0.5 * t.scale.y + halb.y * k:
			return true
	return false


func _tafel_text(l: Array, text: String, gross: int) -> void:
	for s in l:
		s.text = text
		s.font_size = gross


## Stimmt das Bild mit dem Stand überein?
func zeigen() -> void:
	if node == null:
		return
	if gebaut != gefaellt():  # gefällt oder neue Runde: alles neu aufbauen
		sp.abreissen(z)
		sp.errichten(z)
		return
	if gebaut:
		return
	var st := s()
	var a := art()
	for i in 5:
		bau.zeig("riegel%d" % i, weit("tor", i) < 1.0)
		if bau.teile.has("Splitter%d" % i):
			bau.zeig("Splitter%d" % i, i in mf().get("h", []).map(func(x): return int(x)))
		var w := weit("wurzel", i) >= 1.0
		bau.zeig("mitte%d" % i, not w)
		bau.zeig("stumpf%d" % i, w)
		bau.zeig("MHeim%d" % i, friedlich() and (st == 8 or anteil(i) > 0.0))
	var harz := 0
	for i in 4:
		var k := weit("keil", i)
		harz += int(k >= 1.0)
		bau.zeig("riss%d" % i, k < 1.0)
		bau.zeig("keil%d" % i, k > 0.0)
		bau.teile["keil%d" % i].position = P(M.SPALT[i], 8.8 + 1.35 * k, 27.6)
		bau.zeig("MRinne%d" % i, k >= 1.0)
		for e in [["MABruecke%d" % i, weit("balken", i)], ["MAStufe%d" % i, weit("stufe", i)]]:
			bau.zeig(e[0], e[1] > 0.0, false)
			bau.sperr(e[0], e[1] < 1.0)
		bau.zeig("MASteg%d" % (i + 1), weit("lift", 0, i + 2) > 0.0)
		bau.sperr("MASteg%d" % (i + 1), weit("lift", 0, i + 2) < 1.0)
		bau.teile["MASteg%d" % (i + 1)].position.y = -2.5 * (1.0 - weit("lift", 0, i + 2))
	bau.zeig("MAWinde", weit("lift", 0, 1) > 0.0)
	bau.sperr("MAWinde", weit("lift", 0, 1) < 1.0)
	bau.teile["MAWinde"].position.y = -1.6 * (1.0 - weit("lift", 0, 1))
	bau.teile["MFassHarz"].position.y = 26.15 + 0.36 * harz
	bau.zeig("MFassHarz", harz > 0)
	bau.zeig("MLoch", a in ["balken", "stufe"])
	if a in ["balken", "stufe"]:
		for i in 4:
			if dran_ist(a, i):
				var g: Array = M.WEG[2 if a == "balken" else 3]
				var t := (10.0 + 12.0 * i) / 360.0 if a == "balken" else i / 4.0
				bau.teile.MLoch.position = teil_ort(a, i)
				bau.teile.MLoch.rotation.y = -deg_to_rad(float(g[2]) + float(g[3]) * t + 90.0)
	var weg_holz := 0.0
	for i in 4:
		weg_holz += 2.5 * float(weit("stufe", i) > 0.0)
	for i in 10:
		var b := weit("baum", i % 5) >= 1.0  # jeder gefällte Baum reißt einen weiter außen mit
		bau.zeig("baum%d" % i, not b)
		bau.zeig("bstumpf%d" % i, b)
		bau.zeig("holz%d" % i, b and i < 10 - int(weg_holz) and st == 4)
	for i in 3:
		bau.zeig("MBernstein%d" % i, weit("bernstein", i) < 1.0)
		bau.zeig("ast%d" % i, weit("ast", i) < 1.0)
		bau.zeig("aststumpf%d" % i, weit("ast", i) >= 1.0)
		bau.zeig("faellkeil%d" % i, a == "spalt")
		bau.teile["faellkeil%d" % i].position = P(SPALT_W[i], 17.4 - 1.3 * weit("spalt", i), 1.6)
	bau.zeig("MBorke", st <= 5)
	bau.zeig("MRiesensaege", a in ["saege", "spalt"])
	bau.herz_ort(st, ph())
	for n in lager[1]:
		n.visible = kap() >= 1
	lager[2][0].visible = kap() == 2
	lager[3][0].visible = kap() >= 2
	wahl_n.visible = a == "wahl"
	if main.specials.has(0) and is_instance_valid(main.specials[0].pivot):
		bau.aussen(main.specials[0], a)


func _wahl_text() -> void:
	if wahl_l.is_empty() or node == null or gebaut:
		return
	for k in 2:
		_tafel_text(wahl_l[k][1], "%s\n%d / %d" % [tr("FÄLLEN") if k == 0 else tr("STEHEN LASSEN"), int(wahl_st[k]), int(wahl_st[2])], 52)
		wahl_l[k][0].scale = Vector3.ONE * (WAHL_R * (0.35 + 0.65 * (clampf(float(wahl_st[3]) / WAHL_S, 0.0, 1.0) if int(wahl_st[4]) == k else 0.0)))
	var namen: Array = wahl_st[6]
	for i in wahl_platz.size():
		wahl_platz[i][0].get_parent().visible = i < namen.size()
		if i < namen.size():
			var nm := str(namen[i]).left(16)
			_tafel_text(wahl_platz[i], nm, clampi(300 / maxi(1, nm.length()), 18, 44))
	var text := _wahl_grund()
	wahl_warten[0].get_parent().visible = text != ""
	_tafel_text(wahl_warten, text, 40)


## Warum es noch nicht losgeht, leer = es gibt nichts zu warten
func _wahl_grund() -> String:
	var meiste := maxi(int(wahl_st[0]), int(wahl_st[1]))
	if meiste == 0 or meiste >= int(wahl_st[2]):
		return ""
	var sek := ceili(float(wahl_st[5]))
	if sek > 0:
		return tr("Wir warten noch auf jemanden.\nIn %d Sekunden zählt die Mehrheit." if not wahl_st[6].is_empty() else "Ihr seid euch nicht einig.\nIn %d Sekunden zählt die Mehrheit.") % sek
	return tr("Gleich viele Stimmen. Einer muss den Kreis wechseln!" if int(wahl_st[4]) < 0 else "Jetzt zählt die Mehrheit!")


# ================================================================ Takt

## Alle, auch ohne Modelle
func lauf(delta: float) -> void:
	takt -= delta
	if multiplayer.is_server():
		if art() == "wahl":
			lz += delta
			if lz >= 0.5:
				_wahl_takt(lz)
				lz = 0.0
		if takt <= 0.0:
			_host_aufraeumen()
	if takt <= 0.0:
		takt = 1.0
		_baum_da()


## Host: alte Spielstände (Mega-Baum schon gefällt oder noch die alten Stufen), getragene Sachen von Spielern, die gegangen sind
func _host_aufraeumen() -> void:
	if main.won and s() < 8:
		main.prog["mf"] = {"s": 8, "p": 0, "d": [], "e": "faellen", "w": ""}
		fall.roden()
		main.sync_prog.rpc(main.prog)
	if s() == 0 and fertig():
		stufe_setzen(1)
	elif s() >= 1 and s() < 8 and (not mf().has("p") or art() != "tier" and mf().get("d", []).size() != groesse(art())):
		stufe_setzen(s())  # Stand von vor Update 185: gleiche Stufe, neue Aufgaben
	if art() == "tier":
		for i in tier_st.size():
			if int(tier_st[i]) > 0 and (main._player(int(tier_st[i])) == null or main._player(int(tier_st[i])).global_position.distance_to(welt(P(0, 0, 52))) > 40.0):
				tier_st[i] = 0
				sp.fx.rpc(z, "tiere", [tier_st, i])
	for p in traegt.keys():
		var pl: Node3D = main._player(p)
		if pl == null or absf(hier(pl.global_position).y - hoch_von(art())) > 38.0:
			traegt.erase(p)
			_tragen()


## Steht der Baum so da, wie es zur Geschichte passt? Gefällt = weg, neue Runde = wieder da (auch bei Gästen und nach dem Laden)
func _baum_da() -> void:
	if fall.t >= 0.0:
		return
	var weg: bool = gefaellt()
	if weg and main.specials.has(0):
		main.specials[0].node.queue_free()
		main.specials.erase(0)
	elif not weg and not main.specials.has(0) and not main.prog.is_empty() and not main.won:
		main._make_special(0, "mega", 0, main.mega_pos(), main.MEGA_HP, main.MEGA_HP)
	if main.specials.has(0) and not headless and is_instance_valid(main.specials[0].pivot):
		bau.stoff(main, main.specials[0].pivot)
		if node == null:
			bau.aussen(main.specials[0], art())
	if art() == "tier" and tier_st.size() != mf().d.size():  # später dazugekommen oder frisch geladen
		tier_st = mf().d.map(func(x): return -1 if float(x) >= 1.0 else 0)
	if node:
		zeigen()


## 0..1: so stark ist der Sturm (waldzonen.gd)
func sturm_k() -> float:
	if node and hier(main.local_player.global_position).y > 95.0:  # über den Wolken scheint die Sonne
		return 0.12
	match s():
		0:
			return 0.55
		1, 2, 3:
			return 0.7
		6:
			return 0.45
		7:
			return 1.0 - 0.18 * (anteil(0) + anteil(1) + anteil(2) + anteil(3) + anteil(4)) if friedlich() else 1.0
		8:
			return 0.0
	return 1.0


## Ist der eigene Spieler im hohlen Stamm oder über den Wolken? Dort regnet es nicht
func drinnen() -> bool:
	if node == null or gebaut or main.local_player == null:
		return false
	var l := hier(main.local_player.global_position)
	var r := Vector2(l.x, l.z).length()
	return l.y < 78.0 and r < M.innen(l.y) or l.y > 95.0 and r < 60.0


## Dunst am und auf dem Baum (welt2.gd): je höher, desto klarer
func dunst() -> float:
	if node == null or main.local_player == null:
		return 1.0
	var l := hier(main.local_player.global_position)
	if Vector2(l.x, l.z).length() > 120.0:
		return 1.0
	return lerpf(0.55, 0.22, smoothstep(10.0, 100.0, l.y))


## Ein Blitz schlägt oben in die Krone. Nur Licht und Donner.
func blitz() -> void:
	if headless or node == null or blitz_n == null:
		return
	blitz_t = 0.22
	blitz_n.rotation.y = randf() * TAU
	blitz_n.position = P(randf() * 360.0, 38.0, 128.0 + randf_range(-4, 12))
	main.event_flash = maxf(main.event_flash, 0.22)
	main.chips(blitz_n.global_position, Color(0.85, 0.75, 1.0), 40)
	get_tree().create_timer(0.35).timeout.connect(func(): main.play_sfx("z_grollen", mitte() + Vector3(0, 30, 0), 8.0, 0.8))


func physik(delta: float) -> void:
	wehr.physik(delta)


func nah(delta: float) -> void:
	if gebaut:
		_opa("")
		return
	var lp = main.local_player
	var l := hier(lp.global_position)
	tut_t = maxf(0.0, tut_t - delta)
	blitz_t = maxf(0.0, blitz_t - delta)
	blitz_n.visible = blitz_t > 0.0 and fmod(blitz_t, 0.09) < 0.06
	if lp.mob:  # die Kamera von oben kommt sonst durch Wand und Decke
		var im_baum: bool = Vector2(l.x, l.z).length() < 58.0 and (l.y > 1.5 or Vector2(l.x, l.z).length() < 14.0)
		lp.spring.collision_mask = 1 if im_baum else 0
	bau.sicht(hier(get_viewport().get_camera_3d().global_position))
	bau.nah(delta, uhr)
	korb.nah(delta)
	wehr.nah(delta)
	_pfeile(l)
	if bau.stock[2].visible:
		_tiere_nah()
	_schulter()
	if art() == "schau" and l.y > 90.0 and fmod(uhr, 2.4) < delta:
		ton("knack", welt(P(310, 10, 119.5)), 2.0, 0.7)
		main.chips(welt(P(310 + randf_range(-4, 4), 11.0, randf_range(119, 121.5))), Color(1.0, 0.85, 0.45), 8)
	if bau.teile["MRiesensaege"].visible:
		saege_x = move_toward(saege_x, 0.0, delta * 0.4)
		bau.teile["MRiesensaege"].position = bau.teile["MRiesensaege"].position.lerp(saege_mitte() + P(353, 1.0) * saege_x + Vector3(0, 3.2, 0), minf(1.0, delta * 6.0))
	if main.specials.has(0) and is_instance_valid(main.specials[0].pivot):  # beim Fällen neigt er sich schon ein bisschen
		var neig := 0.004 * (weit("saege") + weit("spalt") + weit("spalt", 1) + weit("spalt", 2)) if s() == 7 and not friedlich() else 0.0
		main.specials[0].pivot.basis = Basis(Vector3.UP.cross(P(M.LIEG_W, 1.0)).normalized(), neig + (0.0006 * sin(uhr * 0.9) if neig > 0.0 else 0.0))
	if film_t >= 0.0:  # ohne Film: Opas Sätze als Meldung
		film_t += delta
		if film_t > 4.3 * opa_wort:
			if opa_wort < T.OPA_SAGT.size():
				main.notify_local(tr(T.OPA_SAGT[opa_wort]))
			else:
				film_t = -1.0
			opa_wort += 1
	var oben := l.y > 90.0
	if not main.film.an and main.anfang.gang.is_empty():
		_opa(("krone" if oben else "unten") if s() in [6, 7] or s() == 8 and Vector2(l.x, l.z).length() < 60.0 else "")
	if opa_wo != "" and not main.anfang.opa.is_empty():
		main.anfang.opa.kopf.rotation.y = 0.25 * sin(uhr * 0.7)


## goldene Holzpfeile über allem, was gerade dran ist. Ist man auf der falschen Etage, zeigen sie den Weg
func _pfeile(l: Vector3) -> void:
	var orte := []
	var a := art()
	var ich: int = main._my_id()
	if a != "" and a != "wahl":
		var h := hoch_von(a)
		var hier_unten: bool = l.y < h - 3.0
		if hier_unten and (l.y < 2.5 or not a in ["bernstein"]):
			orte.append(_weg_pfeil(l, h))
		elif l.y > h + 30.0 or s() == 7 and l.y > h + 12.0:
			orte.append(korb.halt(M.etage(l.y)) + Vector3(0, 4.0, 0))
		elif a == "tier":
			var t := tier_st.find(ich)
			if t >= 0:
				orte.append(teil_ort("tier", t) + Vector3(0, 4.6, 0))
			else:
				for i in tier_st.size():
					if int(tier_st[i]) == 0:
						orte.append(tier_ort(i) + Vector3(0, 2.8, 0))
		elif a == "saege":
			for i in 2:
				orte.append(teil_ort("saege", i) + Vector3(0, 5.4, 0))
		else:
			if a in TRAG and not traegt.has(ich) and range(mf().d.size()).any(func(i): return anteil(i) <= 0.0) and not (a != "keil" and _hammer_offen()):
				orte.append(hol_ort(a) + Vector3(0, 3.0, 0))
			for i in mf().d.size():
				if dran_ist(a, i) and (not a in TRAG or anteil(i) > 0.0 or traegt.has(ich)):
					orte.append(teil_ort(a, i) * Vector3(1.0 if a != "wurzel" else 0.8, 1, 1.0 if a != "wurzel" else 0.8) + Vector3(0, 4.4 if a != "baum" else 3.4, 0))
	for i in pfeile.size():
		pfeile[i].visible = i < orte.size() and fertig()
		if i < orte.size():
			pfeile[i].position = orte[i] + Vector3(0, 0.3 * sin(uhr * 3.0 + i), 0)
			pfeile[i].rotation.y = uhr * 1.2


## Zu tief: zum Korb, wenn er hoch genug fährt, sonst weiter auf dem Weg nach oben
func _weg_pfeil(l: Vector3, h: float) -> Vector3:
	var e := M.etage(l.y)
	var b: int = korb.bis()
	if b >= 0 and e < b and (l.y - M.ETAGE[e] < 3.0):
		return korb.halt(e) + Vector3(0, 4.0, 0)
	if l.y < 2.5 and Vector2(l.x, l.z).length() > 14.0:
		return P(0, 16.5, 5.0)  # durch das Tor hinein
	var g: Array = M.WEG[mini(e, 3)]
	var t := clampf((l.y - float(g[0])) / (float(g[1]) - float(g[0])), 0.0, 1.0)
	return M.auf_weg(mini(e, 3), minf(1.0, t + 0.07 if t > 0.01 else 0.03)) + Vector3(0, 2.6, 0) if h > l.y else l


func _tiere_nah() -> void:
	for i in 8:
		var n: Node3D = tier_n[i]
		var t: int = int(tier_st[i]) if art() == "tier" and i < tier_st.size() else (0 if weit("tier") < 1.0 else -1)
		n.visible = i < tier_st.size() or art() != "tier"
		if t > 0:
			var p: Node3D = main._player(t)
			if p:
				n.global_position = p.global_position + Vector3(0, 2.15, 0)
				n.global_rotation = Vector3(0, p.yaw, 0)
		elif t == 0:  # zittert und hüpft
			n.position = tier_ort(i) + Vector3(0.04 * sin(uhr * 40.0 + i), absf(sin(uhr * 4.0 + i)) * 0.12, 0)
			n.rotation = Vector3(0, i * 1.3 + 0.2 * sin(uhr * 2.0 + i), 0)
		else:  # zu Hause, spaziert vor der Tür
			var w: float = M.HEIME[i] + 7.0 * sin(uhr * 0.35 + i * 2.0)
			n.position = P(w, 8.4 + 0.5 * sin(uhr * 0.6 + i), 52.0 + absf(sin(uhr * 2.4 + i * 1.7)) * 0.12)
			n.rotation = Vector3(0, -deg_to_rad(w) + PI + 0.5 * sin(uhr * 0.35 + i * 2.0), 0)
	for i in affen.size():
		var w := uhr * (9.0 + i * 2.0) + i * 120.0
		affen[i].position = P(w, 3.0 + 1.6 * i, 52.0 + absf(sin(uhr * 5.0 + i)) * 0.18)
		affen[i].rotation = Vector3(0, -deg_to_rad(w) - PI * 0.5, 0.08 * sin(uhr * 5.0 + i))


func _schulter() -> void:
	var name_: String = TRAG.get(art(), "")
	for p in schulter.keys():
		if not traegt.has(p) or main._player(p) == null or schulter[p][0] != name_:
			schulter[p][1].queue_free()
			schulter.erase(p)
	if name_ == "":
		return
	for p in traegt:
		var pl: Node3D = main._player(p)
		if pl == null:
			continue
		if not schulter.has(p):
			schulter[p] = [name_, lteil(name_) if name_ == "MKeil" else teil_aus(bau.INNEN, name_, Vector3.ZERO, 0.0, null)]
		var b := Basis(Vector3.UP, pl.yaw + (PI * 0.5 if name_ == "MRundholz" else 0.0))
		schulter[p][1].global_transform = Transform3D(b.scaled(Vector3.ONE * (0.55 if name_ == "MRundholz" else 0.8)), pl.global_position + Basis(Vector3.UP, pl.yaw) * Vector3(0.55, 1.75, 0.1))


# ================================================================ [E]

func fahrt(t: float) -> Vector3:
	return korb.fahrt(t)


func fahrt_ende() -> void:
	ton("klack", main.local_player.global_position, 0.0, 0.9)


func target() -> Array:
	var e := super()
	if not e.is_empty():
		return e
	if s() == 0:
		return []
	if gebaut:
		return ["schau"] if s() == 8 and schaut(welt(P(12, 21.0, 0.6)), 4.0, 0.6) else bau.ruhe.target()
	var a := art()
	var id: int = main._my_id()
	var n: int = mf().get("d", []).size()
	if a in TRAG:
		if traegt.has(id):
			for i in n:
				if anteil(i) <= 0.0 and dran_ist(a, i) and schaut(welt(teil_ort(a, i) + Vector3(0, 1.0, 0)), 6.0, 0.35):
					return ["setzen", i]
		elif schaut(welt(hol_ort(a) + Vector3(0, 0.8, 0)), 3.8, 0.55) and (a == "keil" or not _hammer_offen()) and range(n).any(func(i): return anteil(i) <= 0.0):
			return ["hol"]
	match a:
		"tor":
			if offen_splitter() > 0 and schaut(welt(P(0, 17.0, 2.0)), 6.0, 0.5):
				return ["splitter"]
		"balken", "stufe", "lift", "heim":
			for i in n:
				if dran_ist(a, i) and (anteil(i) > 0.0 or not a in TRAG) and schaut(welt(teil_ort(a, i) + Vector3(0, 1.0, 0)), 6.0 if a in TRAG else 4.6, 0.35):
					return ["hammer", i]
		"saege":
			for i in 2:
				if schaut(welt(teil_ort("saege", i) + Vector3(0, 3.0, 0)), 5.5, 0.4):
					return ["hammer", i]
		"tier":
			var t := tier_st.find(id)
			if t >= 0:
				if schaut(welt(teil_ort("tier", t) + Vector3(0, 1.0, 0)), 4.6, 0.4):
					return ["nest", t]
			else:
				for i in tier_st.size():
					if int(tier_st[i]) == 0 and schaut(welt(tier_ort(i) + Vector3(0, 0.6, 0)), 3.6, 0.55):
						return ["nehmen", i]
		"schau":
			if schaut(welt(P(310, 10.4, 119.6)), 5.0, 0.5):
				return ["schau"]
	if s() >= 6 and friedlich() and s() == 8 and schaut(welt(P(310, 10.4, 119.6)), 5.0, 0.5):
		return ["schau"]
	return korb.target()


func prompt(t: Array) -> String:
	var a := art()
	match t[0]:
		"hol":
			return {"keil": "[E] Einen Keil auf die Schulter nehmen", "balken": "[E] Einen Balken auf die Schulter nehmen"}.get(a, "[E] Einen Stamm auf die Schulter nehmen")
		"setzen":
			return {"keil": "[E] Den Keil in den Riss setzen", "balken": "[E] Den Balken in die Lücke legen"}.get(a, "[E] Den Stamm für die Treppe anlegen")
		"hammer":
			if a == "saege":
				return tr("[E] An der Riesensäge ziehen (%d %%)") % int(anteil(0) * 100.0)
			if a == "heim":
				return tr("[E] Hämmern: %s (%d %%)") % [tr(T.HEIM_N[int(t[1])]), int(anteil(int(t[1])) * 100.0)]
			return tr("[E] Hämmern: %s (%d %%)") % [tr(T.ART[a].name) if a != "" else "", int(anteil(int(t[1])) * 100.0)]
		"splitter":
			return tr("[E] Herzsplitter ins Tor setzen (%d)") % offen_splitter()
		"nehmen":
			return "[E] Das Tier auf den Arm nehmen"
		"nest":
			return "[E] Vor dem Pilzhaus absetzen"
		"schau":
			return "[E] Hineinschauen" if s() < 8 else "[E] Opas Brief lesen"
		"korb":
			return korb.satz(t)
		"bank":
			return "[E] Hinsetzen"
		"rohr":
			return "[E] Nach Hause schauen"
	return super(t)


func use(t: Array) -> void:
	match t[0]:
		"korb":
			korb.los(t[1], t[2])
		"bank":
			bau.ruhe.sitz()
		"rohr":
			bau.ruhe.heimblick()
		"schau":
			if s() >= 8:
				brief()
			else:
				sp.req.rpc_id(1, z, "schau", 0)
		"tun", "warten":
			super(t)
		_:
			sp.req.rpc_id(1, z, t[0], t[1] if t.size() > 1 else 0)


# ================================================================ Prüfen

## Ein zweiter Spieler ist weit weg, eingeschlafen oder im anderen Kreis
func _warte_probe() -> Array:
	var f := []
	var p: Node3D = main._spawn_player(2)
	p.global_position = welt(P(180, 25.0))
	_wahl_takt(WAHL_S * 2.0)
	if ende() != "" or wahl_st[6].size() != 1 or _wahl_grund() == "":
		f.append("mega wahl wartet nicht %s" % [wahl_st])
	p.stille = 99.0
	_wahl_takt(0.5)
	if int(wahl_st[4]) != 0 or not wahl_st[6].is_empty():
		f.append("mega wahl zählt Schläfer %s" % [wahl_st])
	p.stille = 0.0
	wahl_w = -1  # sonst zählt die Wartezeit gleich als Zeit im Kreis
	_wahl_takt(WARTE_S)
	if int(wahl_st[4]) != 0:
		f.append("mega wahl wartet ewig %s" % [wahl_st])
	p.global_position = welt(WAHL[1] + Vector3(0, 0.3, 0))
	_wahl_takt(WAHL_S * 2.0)
	if ende() != "" or int(wahl_st[4]) != -1:
		f.append("mega wahl bei Gleichstand %s" % [wahl_st])
	main.players_node.remove_child(p)
	p.free()
	_wahl_takt(0.5)
	_wahl_takt(WAHL_S * 0.5)
	return f


func _stehe(lokal: Vector3) -> void:
	main.local_player.global_position = welt(lokal)


## macht die laufende Aufgabe so, wie ein Spieler es täte. Gibt die Fehler zurück
func _spiele(a: String) -> Array:
	var f := []
	var st0 := [s(), ph()]
	if a == "tier":
		for i in tier_st.size():
			_stehe(tier_ort(i))
			bitte(1, "nehmen", i)
			_stehe(teil_ort("tier", i))
			bitte(1, "nest", i)
	elif a == "schau":
		_stehe(teil_ort("schau", 0))
		bitte(1, "schau", 0)
	else:
		for i in mf().d.size():
			if anteil(i) >= 1.0:
				continue
			if a in TRAG:
				_stehe(teil_ort(a, i))
				bitte(1, "setzen", i)
				if anteil(i) > 0.0:
					f.append("mega %s ohne holen" % a)
				_stehe(hol_ort(a))
				bitte(1, "hol", 0)
				var netz := stand()  # so kommt es bei jemandem an, der gerade dazukommt
				traegt = {}
				setze(netz)
				if not traegt.has(1):
					f.append("mega stand für neue")
				_stehe(teil_ort(a, i))
				bitte(1, "setzen", i)
			_stehe(teil_ort(a, i) + Vector3(0, 0.3, 0))
			var n := 0
			while [s(), ph()] == st0 and anteil(i) < 1.0 and n < 4000:
				if T.ART[a].has("sek"):
					hieb(1, main.tool_dmg_fuer(1) * MITTEL)
				else:
					srv.clear()
					_stehe(teil_ort(a, i) + Vector3(0, 0.3, 0))  # bei der Säge wandern die Griffe mit
					bitte(1, "hammer", i)
				n += 1
			if T.ART[a].has("sek") and a != "keil" and absf(n * main.tool_cd_fuer(1) - float(T.ART[a].sek)) > 3.0:
				f.append("mega %s %d dauert %.0f s" % [a, i, n * main.tool_cd_fuer(1)])
	if [s(), ph()] == st0:
		f.append("mega hängt bei %s" % a)
	return f


func selbsttest() -> Array:
	var f := super()
	f.append_array(korb.selbsttest() + wehr.selbsttest() + fall.selbsttest())
	var alt: Dictionary = mf().duplicate(true)
	var er0: Array = er().duplicate()
	var won0: bool = main.won
	var geld: float = main.money
	var dk: Array = main.prog.get("denkmal", []).duplicate(true)
	var ins: Variant = main.prog.get("inseln")
	var herz0: Variant = main.prog.get("herz")
	var wo_: Vector3 = main.local_player.global_position
	for e in ["faellen", "stehen"]:
		main.won = false
		main.prog.erase("inseln")
		main.prog["mf"] = {}
		main.prog["herz"] = [0, 3] if e == "stehen" else []
		setze_er(3, 0)
		_baum_da()
		if not main.specials.has(0):
			f.append("mega fehlt")
			break
		if hieb(1, 1e9):
			f.append("mega vor dem Horn")
		stufe_setzen(1)
		_stehe(P(180.0, 30.0))
		hieb(1, main.tool_dmg_fuer(1))
		if mf().d.any(func(x): return float(x) > 0.0):
			f.append("mega von weit weg")
		if e == "stehen":  # zwei gefundene Herzsplitter öffnen zwei Wurzeln, einmal
			_stehe(P(0, 17.5))
			bitte(1, "splitter", 0)
			bitte(1, "splitter", 0)
			if anteil(0) < 1.0 or anteil(3) < 1.0 or anteil(1) > 0.0 or offen_splitter() != 0 or mf().h.size() != 2:
				f.append("mega splitter %s" % str(mf()))
		for st in range(1, 6):
			for a in T.STUFEN[st]:
				if s() != st or art() != a:
					f.append("mega erwartet %d %s, ist %d %s" % [st, a, s(), art()])
					break
				if ziel().is_empty() or not a in T.ART:
					f.append("mega ziel %s" % a)
				f.append_array(_spiele(a))
			if korb.bis() != st - 1:
				f.append("mega korb nach stufe %d: %d" % [st, korb.bis()])
		_stehe(P(180, 25.0))
		_wahl_takt(20.0)
		if art() != "wahl" or ende() != "":
			f.append("mega wahl ohne Kreis")
		_stehe(WAHL[0 if e == "faellen" else 1] + Vector3(0, 0.3, 0))
		_wahl_takt(0.5)
		_wahl_takt(WAHL_S * 0.5)
		if ende() != "":
			f.append("mega wahl zu schnell")
		if e == "faellen":
			f.append_array(_warte_probe())
		_wahl_takt(WAHL_S * 0.6)
		if s() != 7 or ende() != e:
			f.append("mega wahl %s: %d %s" % [e, s(), ende()])
		# Speichern: der Stand übersteht das Laden
		var gesichert: Dictionary = JSON.parse_string(JSON.stringify(main.prog.mf))
		main.prog["mf"] = gesichert
		_host_aufraeumen()
		if s() != 7 or ph() != 0 or ende() != e or mf().d.size() != groesse(art()):
			f.append("mega speichern %s" % str(gesichert))
		if e == "faellen":
			f.append_array(_spiele("kerbe"))
			f.append_array(_spiele("saege"))
			for i in 3:
				_stehe(teil_ort("spalt", i))
				for n in 900:
					if s() == 8:
						break
					main._damage_special(1, 0, main.tool_dmg_fuer(1) * MITTEL)
		else:
			f.append_array(_spiele("heim"))
			hieb(1, 1e12)
		if s() != 8 or not main.won or not main.draussen.insel.offen() or main.finale.last_entry().get("e", "") != e:
			f.append("mega ende %s: %d %s %s" % [e, s(), str(main.won), str(main.finale.last_entry())])
		if e == "faellen":
			fall.t = -1.0  # der Film läuft im Test nicht
			fall._weg()
			for i in fall._streifen():
				if main.t_state[i] != 2:
					f.append("mega baum im liegenden Stamm")
					break
		_baum_da()
		if main.specials.has(0) != (e == "stehen"):
			f.append("mega baum nach %s" % e)
		if e == "stehen" and (info({}).get("msg", "") == "" or korb.bis() != 4):
			f.append("mega friedlich")
		neue_runde()
		main.won = false
		_baum_da()
		if s() != 0 or not main.specials.has(0) or not main.draussen.insel.offen() or kap() != (2 if entdeckt_einmal() else 0):
			f.append("mega neue runde nach %s" % e)
	# alter Spielstand von vor Update 185
	main.prog["mf"] = {"s": 3, "d": [1.0, 0.2, 0.0], "e": "", "w": ""}
	_host_aufraeumen()
	if s() != 3 or art() != "balken" or mf().d.size() != 4:
		f.append("mega alter stand %s" % str(mf()))
	# mitten in einer Aufgabe aufhören, später weiterspielen
	for st in range(1, 6):
		stufe_setzen(st)
		aufgabe_setzen(1)
		main.prog.mf.d[0] = 0.37
		var vorher := [s(), ph(), art(), main.prog.mf.d.size()]
		main.prog["mf"] = JSON.parse_string(JSON.stringify(main.prog.mf))
		_host_aufraeumen()
		if [s(), ph(), art(), mf().d.size()] != vorher or absf(anteil(0) - 0.37) > 0.001:
			f.append("mega weiterspielen %d %s" % [st, str(mf())])
	# Zeit mit dem Prüf-Spieler: das ganze Finale allein
	main.prog["mf"] = {}
	setze_er(3, 0)
	stufe_setzen(1)
	var zeit := {}
	for n in 9000:
		if s() >= 8:
			break
		var k := "%d %s" % [s(), art()]
		zeit[k] = float(zeit.get(k, 0.0)) + bot()
	var minuten := 0.0
	for k in zeit:
		minuten += zeit[k] / 60.0
		zeit[k] = snappedf(zeit[k] / 60.0, 0.1)
	print("MEGAZEIT allein %.1f Minuten %s" % [minuten, zeit])
	for k in zeit:
		if zeit[k] > 3.0:  # nie zu lange dasselbe
			f.append("mega zieht sich: %s %.1f" % [k, zeit[k]])
	var zu_viert := dauer(4) / dauer(1)
	print("MEGAZEIT zu viert %.0f %% davon" % (100.0 * zu_viert))
	if s() != 8 or minuten < 28.0 or minuten > 36.0 or zu_viert > 0.6:
		f.append("mega dauer %.1f %.2f" % [minuten, zu_viert])
	fall.t = -1.0
	fall._weg()
	neue_runde()
	main.local_player.global_position = wo_
	main.prog["mf"] = alt
	setze_er(int(er0[0]), int(er0[1]))
	main.won = won0
	print("MP spaet_mega.gd:1683 ", main.money)
	main.money = geld
	main.prog["denkmal"] = dk
	if ins == null:
		main.prog.erase("inseln")
	if herz0 == null:
		main.prog.erase("herz")
	else:
		main.prog["herz"] = herz0
	tier_st = []
	_baum_da()
	return f


## --letzte=25: Kontrollbilder
func bilder() -> Array:
	return [
		["", 0.42, Vector3(6.0, 0.6, -62.0), Vector3(0, 20.0, 0), 0.42, _stell.bind(0, 0, [], "", 1)],
		["_tor", 0.45, Vector3(1.5, 0.6, -27.0), Vector3(0, 5.0, 0), 0.12, _stell.bind(1, 0, [1.0, 0.0, 0.0, 1.0, 0.0], "")],
		["_hoehle", 0.45, P(12, 10.5, 0.4), P(195, 6.0, 4.0), 0.1, _stell.bind(1, 1, [0.4, 0.0, 1.0, 0.0, 0.0], "")],
		["_winde", 0.45, P(52, 30.0, 0.4), P(40, 22.0, 2.0), 0.05, _stell.bind(2, 0, [0.0, 0.0, 0.0, 0.0], "")],
		["_harz", 0.45, P(50, 8.6, 26.4), P(200, 6.0, 29.5), 0.08, _stell.bind(2, 0, [1.0, 0.4, 0.0, 0.0], "")],
		["_bernstein", 0.45, M.auf_weg(1, 0.03) + Vector3(0, 0.3, 0), M.auf_weg(1, 0.1) + Vector3(0, 1.0, 0), 0.05, _stell.bind(2, 1, [0.5, 0.0, 0.0], "")],
		["_stadt", 0.45, P(0, 9.0, 52.4), P(170, 6.0, 56.0), 0.12, _stell.bind(3, 1, [1.0, 0.0, 0.0, 0.0], "")],
		["_bruecke", 0.45, M.auf_weg(2, 0.005) + Vector3(0, 0.4, 0), M.auf_weg(2, 0.11) + Vector3(0, 1.0, 0), -0.05, _stell.bind(3, 0, [1.0, 0.3, 0.0, 0.0], "")],
		["_astwald", 0.45, P(285, 14.0, 84.6) + M.quer(285), P(285, 40.0, 86.0), -0.02, _stell.bind(4, 0, [1.0, 0.0, 0.0, 1.0, 0.0], "")],
		["_ring", 0.45, M.auf_weg(2, 0.98) + Vector3(0, 0.4, 0), P(240, 15.0, 85.5), 0.0, _stell.bind(5, 0, [0.0, 0.0, 0.0], "")],
		["_krone", 0.45, P(268, 13.0, 118.4), P(248, 11.0, 121.0), 0.0, _stell.bind(5, 0, [0.0, 0.0, 0.0], "")],
		["_ausblick", 0.45, P(0, 15.5, 118.4), P(0, 60.0, 112.0), -0.1, _stell.bind(5, 1, [0.0], "")],
		["_geheimnis", 0.45, P(318, 15.8, 118.4), P(308, 9.5, 120.0), 0.0, _stell.bind(6, 0, [], "")],
		["_kerbe", 0.45, P(83, 34.0, 0.6), P(83, 15.0, 4.0), 0.12, _stell.bind(7, 0, [1.0, 0.6, 0.0], "faellen")],
		["_saege", 0.45, P(258, 38.0, 0.6), P(266, 12.0, 4.0), 0.08, _stell.bind(7, 1, [0.6], "faellen")],
		["_stumpf", 0.42, P(20, 34.0, 0.6), P(60, 14.0, 4.0), 0.05, _stell.bind(8, 0, [], "faellen")],
		["_auf_stamm", 0.42, P(83, 60.0, 21.0), P(83, 150.0, 10.0), -0.08, _stell.bind(8, 0, [], "faellen")],
		["_bank", 0.42, Ruhe.oben(Vector2(121.0, 2.6)) + Vector3(0, 0.4, 0), Ruhe.oben(Vector2(126.0, 0.0)), 0.0, func():
			_stell(8, 0, [], "faellen")
			var p: Node3D = main._spawn_player(2)  # da sitzt schon jemand
			p.global_position = bau.ruhe.bank.global_transform * Ruhe.SITZ[1]
			p.target_pos = p.global_position],
		["_bank_blick", 0.42, Ruhe.oben(Vector2(125.0, 1.8)) + Vector3(0, 0.4, 0), P(0, 150.0, 10.0), -0.1, _stell.bind(8, 0, [], "faellen")],
		["_nest", 0.42, Ruhe.oben(Vector2(133.0, -1.0)) + Vector3(0, 0.4, 0), Ruhe.oben(Vector2(136.0, 1.5)), 0.0, _stell.bind(8, 0, [], "faellen")],
		["_pilze", 0.42, Ruhe.oben(Vector2(62.0, 0.0)) + Vector3(0, 0.4, 0), Ruhe.oben(Vector2(72.0, 5.0)), 0.0, _stell.bind(8, 0, [], "faellen")],
		["_heimblick", 0.42, Ruhe.oben(Vector2(126.0, -1.6)) + Vector3(0, 0.4, 0), Ruhe.oben(Vector2(128.4, -0.6)), 0.0, func():
			_stell(8, 0, [], "faellen")
			main.cfg.filme = true
			bau.ruhe.heimblick()],
		["_heim_krone", 0.42, P(240, 13.0, 118.4), P(200, 13.0, 119.5), -0.05, _stell.bind(8, 0, [], "stehen")],
		["_heim_n", 0.95, Vector3(4.0, 0.6, -58.0), Vector3(0, 30.0, 0), 0.4, _stell.bind(8, 0, [], "stehen")],
		["_weit", 0.42, P(0, 60.0, 0.5), Vector3.ZERO, 0.0, _von_weitem.bind(5, "", P(20, 146, 66), Vector3(0, 92, 0)), 0],
		["_weit_heim", 0.42, P(0, 60.0, 0.5), Vector3.ZERO, 0.0, _von_weitem.bind(8, "stehen", P(330, 146, 84), Vector3(0, 94, 0)), 0],
		["_weit_hinten", 0.42, P(0, 60.0, 0.5), Vector3.ZERO, 0.0, _von_weitem.bind(5, "", P(170, 90, 88), Vector3(0, 84, 0)), 0],
		["_weit_liegt", 0.42, P(0, 60.0, 0.5), Vector3.ZERO, 0.0, _von_weitem.bind(8, "faellen", P(255, 34, 58), P(83, 75)), 0],
		["_knarrt", 0.42, P(0, 60.0, 0.5), Vector3.ZERO, 0.0, _faellt.bind(2.0), 0],
		["_kippt", 0.42, P(0, 60.0, 0.5), Vector3.ZERO, 0.0, _faellt.bind(9.3), 0],
		["_bumst", 0.42, P(0, 60.0, 0.5), Vector3.ZERO, 0.0, _faellt.bind(12.5), 0],
		["_f55", 0.42, P(0, 60.0, 0.5), Vector3.ZERO, 0.0, _faellt.bind(5.5), 0],
		["_f85", 0.42, P(0, 60.0, 0.5), Vector3.ZERO, 0.0, _faellt.bind(8.5), 0],
		["_f100", 0.42, P(0, 60.0, 0.5), Vector3.ZERO, 0.0, _faellt.bind(10.0), 0],
		["_f104", 0.42, P(0, 60.0, 0.5), Vector3.ZERO, 0.0, _faellt.bind(10.4), 0],
		# in Bewegung: der Korb fährt wirklich, das Blatt segelt wirklich, die Gegenwehr läuft wirklich
		["_korb1", 0.42, P(M.KORB_W, 26.0, 0.4), Vector3.ZERO, 0.0, _faehrt.bind(0.18), 0],
		["_korb2", 0.42, P(M.KORB_W, 26.0, 0.4), Vector3.ZERO, 0.0, _faehrt.bind(0.5), 0],
		["_korb3", 0.42, P(M.KORB_W, 26.0, 0.4), Vector3.ZERO, 0.0, _faehrt.bind(0.85), 0],
		["_korb_da", 0.42, P(M.KORB_W, 26.0, 0.4), Vector3.ZERO, 0.0, _faehrt.bind(1.0), 0],
		["_blatt", 0.42, P(20, 30.0, 95.0), Vector3.ZERO, 0.0, _segelt.bind(60.0), 0],
		["_blatt2", 0.42, P(20, 30.0, 95.0), Vector3.ZERO, 0.0, _segelt.bind(12.0), 0],
		["_wharz", 0.45, P(50, 8.6, 26.4), P(200, 6.0, 26.5), -0.1, _wehrt.bind(2, [1.0, 0.4, 0.0, 0.0], "", "harz", P(50, 8.6, 26.4), P(200, 6.0, 26.5)), 0],
		["_wboe", 0.45, P(285, 14.0, 84.6), P(285, 40.0, 86.0), 0.0, _wehrt.bind(4, [1.0, 0.0, 0.0, 1.0, 0.0], "", "boe", P(285, 22.0, 84.6), P(285, 40.0, 86.0)), 0],
		["_whatschi", 0.45, P(20, 40.0, 0.4), P(20, 0.0, 5.0), 0.2, _wehrt.bind(7, [0.4, 0.0, 0.0], "faellen", "hatschi", P(20, 40.0, 0.4), P(20, 1.0, 5.0)), 0],
		["_wahl", 0.45, Vector3(0, 0.6, -41.0), Vector3(0, 6.0, 0), 0.0, _wahl_bild],
		["_wahl_zurueck", 0.45, Vector3(3.5, 0.3, -17.5), Vector3(0, 2.6, -28.0), 0.0, _wahl_bild],
		["_schlaf", 0.45, Vector3(2.2, 0.3, -36.8), Vector3(1.4, 1.0, -34.0), -0.1, _wahl_bild]]


## Kontrollbild: zwei stehen im Kreis, einer schläft davor, weil seine Verbindung weg ist
func _wahl_bild() -> void:
	_stell(6, 0, [], "")
	for e in [[201, "Adrian", WAHL[0] + Vector3(1.2, 0.1, -1.4)], [202, "Fine", WAHL[1] + Vector3(-1.0, 0.1, -1.2)], [203, "Tom", Vector3(1.2, 0.1, -34.2)]]:
		var p: Node3D = main._spawn_player(e[0])
		p.player_name = e[1]
		p.global_position = welt(e[2])
		p.target_pos = p.global_position
		p.stille = 99.0 if e[0] == 203 else 0.0
		p.set_meta("front", true)


## Kontrollbild aus der Luft mit eigener Kamera
func _von_weitem(st: int, e: String, von: Vector3, hin: Vector3) -> void:
	_stell(st, 0, [0.0, 0.0, 0.0], e)
	var k := Camera3D.new()
	k.far = 900.0
	k.fov = 74.0
	k.environment = main.env_res.duplicate()  # klare Luft wie im Film
	k.environment.fog_density = 0.0009
	main.add_child(k)
	k.look_at_from_position(welt(von), welt(hin))
	k.make_current()


## Kontrollbild: mitten im Fall, mit der Kamerafahrt vom Film
func _faellt(z: float) -> void:
	_von_weitem(7, "faellen", P(0, 100, 50), Vector3.ZERO)
	main.prog.mf.s = 8
	fall.roden()
	main.fell_special(0, Vector3.ZERO)
	var o: Array = fall._kamera(z)
	get_viewport().get_camera_3d().look_at_from_position(o[0], o[1])
	fall.t = z
	fall._process(0.0)
	fall.set_process(false)


## Kontrollbild: Mitfahren im Korb von ganz unten nach ganz oben, k = Anteil der Fahrt
func _faehrt(k: float) -> void:
	_stell(6, 0, [], "")
	await get_tree().create_timer(1.0).timeout
	korb.los(0, 4)
	var lp = main.local_player
	lp.yaw = PI * 0.75
	lp.pitch = -0.1
	lp.ride_t = maxf(0.0, k - 0.03)
	while lp.ride_t >= 0.0 and lp.ride_t < k:
		await get_tree().process_frame
	await get_tree().process_frame
	print("KORB %.2f Höhe %.1f Weite %.1f Korb %s" % [k, hier(lp.global_position).y, Vector2(hier(lp.global_position).x, hier(lp.global_position).z).length(), korb.koerbe[0][0].position])


## Kontrollbild: von oben herunterspringen, Bild wenn er auf Höhe h ist
func _segelt(h: float) -> void:
	_stell(6, 0, [], "")
	var lp = main.local_player
	lp.set_physics_process(true)
	if lp.first_person:
		lp.toggle_view()
	lp.pitch = -0.25
	lp.global_position = welt(P(20, 34.0, h + 24.0))
	lp.velocity = Vector3.ZERO
	for i in 900:
		await get_tree().physics_frame
		if hier(lp.global_position).y < h:
			break
	print("BLATT Höhe %.1f Tempo %.1f fällt=%s Blatt=%s" % [hier(lp.global_position).y, lp.velocity.y, wehr.faellt, wehr.blatt != null and wehr.blatt.visible])


## Kontrollbild: mitten in der Gegenwehr
func _wehrt(st: int, d: Array, e: String, was: String, von: Vector3, nach: Vector3) -> void:
	_stell(st, 0, d, e)
	await get_tree().create_timer(1.0).timeout
	main._pose(welt(von), welt(nach), 0.0)
	await get_tree().create_timer(0.5).timeout
	wehr.los(was, [welt(von.lerp(nach, 0.45)), welt(von.lerp(nach, 0.7)), welt(von.lerp(nach, 0.9) + M.quer(50) * 2.0)] if was == "harz" else [])
	await get_tree().create_timer(1.6 if was == "harz" else 0.15).timeout


func _stell(st: int, p: int, d: Array, e: String, k := 3) -> void:
	main.local_player.cam.make_current()  # nach einem Bild aus der Luft
	fall.set_process(true)
	fall.t = -1.0
	fall._weg()
	setze_er(k, 0)
	main.local_player.velocity = Vector3.ZERO
	main.prog["mf"] = {"s": st, "p": p, "d": d, "e": e, "w": "Opa", "h": [0, 3]}
	tier_st = d.map(func(x): return -1 if float(x) >= 1.0 else 0)
	wahl_st = [2, 1, 5, 0.0, -1, 42.0, ["Tom", "Holzfäller-Lena"]]
	_baum_da()
	_wahl_text()
	main.draussen.wald.sturm = sturm_k()
	fall.roden()
	if node and not gebaut:
		bau.herz.position = bau.herz_ziel
		bau.teile["MRiesensaege"].position = saege_mitte() + Vector3(0, 3.2, 0)
