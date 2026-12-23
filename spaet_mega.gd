extends "res://spaet_ereignis.gd"
## Update 165, Zone 25: der lange Weg am Mega-Baum. Gleiche Idee für alle: man sieht am Baum, was dran ist (goldener Pfeil).
##   Anlauf (Kapitel wie bei den anderen Ereignissen): Lager aufschlagen, Steigeisen schmieden, Sturmhorn blasen
##   1 Fünf alte Wurzeln durchhacken    2 Vier Keile in die Spalten setzen und einschlagen    3 Mit den Steigeisen hoch, drei Sturm-Äste kappen
##   4 Die verschreckten Tiere in ihre Nester tragen    5 Die Borke bricht auf: Opas Geheimnis    6 Entscheiden: alle stehen im selben Kreis
##   7 Fällen (letzter Schnitt) oder stehen lassen (Baumhaus bauen)    8 Geschichte fertig
## Die Arbeit zählt in Sekunden Hacken, nicht in Leben: eine bessere Axt hilft etwas, mehr Leute bekommen mehr zu tun (TEAM).
## Host rechnet. Stand: main.prog.mf {"s": Stufe, "d": [Anteile 0..1], "e": "faellen" oder "stehen", "w": wer}.
## Beide Enden laufen durch main.mega_geschafft: main.won, main.prog.inseln (main.inseln_open: Werft und Winterinsel) und finale.on_win.

const SEK := {1: 42.0, 2: 24.0, 3: 38.0, 7: 80.0}   # Sekunden Hacken je Teil, allein
const TEILE := {1: 5, 2: 4, 3: 3, 4: 0, 7: 1}
const TEAM := 0.75           # jeder weitere Mitspieler bringt so viel mehr Arbeit mit
const MITTEL := 1.6          # so viel mal Axt-Schaden macht ein normaler Hieb mit Kombo und Krit
const KEIL_W := [70.0, 145.0, 215.0, 290.0]
const AST_W := [60.0, 180.0, 300.0]
const HOCH := 21.0           # Plattform, gleiche Zahl wie in art/letzte.py
const BALKON := 9.0
const KISTE := Vector3(11.2, 0, -7.0)
const HORN := Vector3(-10.0, 0, -15.5)
const BANK := Vector3(12.0, 0, -11.0)
const ZELT := Vector3(-13.0, 0, -9.0)
const FEUER := Vector3(-8.5, 0, -10.5)
const WAHL := [Vector3(-5.2, 0, -11.5), Vector3(5.2, 0, -11.5)]   # Kreis fällen, Kreis stehen lassen (rechts und links vom Weg)
const WAHL_R := 3.0
const WAHL_S := 7.0
const WAHL_NAH := 60.0
const OPA_AN := Vector3(2.9, 0, -8.6)
const TIERE := [["res://models/transport.glb", "Kapi", 0.75], ["res://models/ecken.glb", "Kitz", 1.0], ["res://models/tiere.glb", "Frosch", 1.6], ["res://models/tiere.glb", "Eule", 1.3],
	["res://models/ecken.glb", "Igel", 1.4], ["res://models/tiere.glb", "Pfau", 1.0], ["res://models/ecken.glb", "Kitz", 0.8], ["res://models/tiere.glb", "Frosch", 1.2]]
const BAU := [["Den Balkon", 12], ["Zwei kleine Hütten", 14], ["Das große Haus und die Nisthöhlen", 14], ["Laternen, Wimpel und die Schaukel", 10]]
const OPA_SAGT := ["Opa: Na. Du hast es also gefunden.", "Opa: Die zwei da, das sind Hauke und ich. Da waren wir sechs.",
	"Opa: Den Baum haben wir gepflanzt. Jeden Tag eine Kanne Wasser.", "Opa: Dann ist Hauke in den Schnee gezogen. Und ich habe auf den Baum aufgepasst.",
	"Opa: Darum habe ich ihn nie gefällt. Den einen nicht.", "Opa: Jetzt ist er alt, und du bist dran. Entscheidet ihr. Ich bin nicht böse, egal was."]
const BRIEF := {
	"faellen": "Na, das hat gerumst! Das hat Hauke bestimmt bis in den Schnee gehört.\n\nAus so einem Baum wird ein gutes Schiff. Fahrt hin und grüßt ihn von mir. Unter der Kiste wächst schon ein neuer Trieb. Den gieße ich.\n\nEuer Opa Ewald",
	"stehen": "Ihr habt ihn stehen lassen. Ich habe da was im Auge.\n\nDie Tiere bleiben, und oben ist jetzt mehr los als im Camp. Nehmt die abgebrochenen Äste für ein Schiff und grüßt Hauke im Schnee von mir.\n\nEuer Opa Ewald"}

var wurzeln: Array = []      # [ganz, innen, außen, Kerbe, Körper]
var keile: Array = []        # [Spalt, Keil]
var aeste: Array = []        # [Drehpunkt, Stumpf]
var lager: Array = []        # je Kapitel eine Liste
var nester: Array = []
var tier_n: Array = []       # Knoten der Tiere
var tier_st: Array = []      # alle: 0 wartet, Spieler-Nummer trägt es, -1 im Nest
var traegt := {}             # alle: Spieler -> true (Keil auf der Schulter)
var schulter := {}           # Spieler -> Modell
var plattform: Node3D
var plattform_k: Array = []
var hoehle: Array = []
var wahl_n: Node3D
var wahl_l: Array = []
var wahl_st := [0, 0, 1, 0.0]   # alle: links, rechts, nötig, Sekunden
var wahl_t := 0.0
var wahl_w := -1
var haus: Array = []
var haus_k: Array = []
var haus_auf: Array = []
var stumpf: Node3D
var pfeile: Array = []
var stamm_m: MeshInstance3D
var blitz_n: Node3D
var blitz_t := 0.0
var fahrt_art := "hoch"
var hin_t := {}              # Host: Spieler -> letzter Hinweis (ms)
var takt := 0.0
var opa_weg := true
var film_t := -1.0
var opa_wort := 0
var stand_s := -1
var lz := 0.0


func _ready() -> void:
	process_physics_priority = 5


# ================================================================ Anlauf (Kapitel)

func kapitel() -> Array:
	return [[8, "Am Lager hämmern", "Vor dem Mega-Baum ist Platz für euer letztes Lager. Baut es auf!", "Das Lager steht! Jetzt braucht ihr etwas zum Klettern."],
		[10, "Steigeisen schmieden", "Die Werkbank ist bereit. Schmiedet Steigeisen für alle!", "Die Steigeisen sind fertig!"],
		[1, "Ins Sturmhorn blasen", "Alles ist bereit. Ruft alle zusammen und blast ins Sturmhorn!", "Das Horn dröhnt durch den Wald. Der Mega-Baum ist aufgewacht!"]]


func werkzeug() -> Array:
	return ["Steigeisen", "Damit läufst du am Mega-Baum einfach den Stamm hoch."]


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
	for n in lager[mini(k, 3)]:
		huepf(n, 1.2)
	if k == 3:
		ton("sz_horn", welt(HORN), 8.0, 0.8)
		main._shake_near(mitte(), 1.2, 70.0)
		blitz()


func nach_kapitel(k: int, _p: int) -> void:
	if k == 3:
		stufe_setzen(1)


# ================================================================ Stand

func mf() -> Dictionary:
	return main.prog.get("mf", {})


func s() -> int:
	return int(mf().get("s", 0))


## Host schickt das alle 2 s, Gäste übernehmen es: so stimmt es auch für jeden, der mitten im Finale dazukommt
func stand() -> Array:
	return [n_tun, s(), traegt.keys(), tier_st] if bereit() or s() in [2, 4] else []


func setze(a: Array) -> void:
	n_tun = int(a[0])
	if int(a[1]) != s():  # noch von der Stufe davor
		return
	traegt = {}
	for p in a[2]:
		traegt[int(p)] = true
	tier_st = (a[3] as Array).duplicate()


func ende() -> String:
	return str(mf().get("e", ""))


func anteil(i: int) -> float:
	var d: Array = mf().get("d", [])
	return float(d[i]) if i < d.size() else 0.0


func friedlich() -> bool:
	return ende() == "stehen"


func spieler_da() -> int:
	var n := 0
	for p in main.players_node.get_children():
		if main._flat(p.global_position).distance_to(mitte()) < WAHL_NAH:
			n += 1
	return maxi(1, n)


func arbeit(n: int) -> float:
	return 1.0 + TEAM * (n - 1)


func tiere_zahl() -> int:
	return mf().get("d", []).size() if s() == 4 else mini(8, 4 + 2 * (spieler_da() - 1))


## Host
func stufe_setzen(neu: int) -> void:
	var m := mf().duplicate(true)
	m["s"] = neu
	var n: int = int(TEILE.get(neu, 0))
	if neu == 4:
		n = mini(8, 4 + 2 * (spieler_da() - 1))
	if neu == 7 and m.get("e", "") == "stehen":
		n = BAU.size()
	var d := []
	for i in n:
		d.append(0.0)
	m["d"] = d
	main.prog["mf"] = m
	traegt = {}
	tier_st = d.map(func(_x): return 0)
	wahl_t = 0.0
	if main.specials.has(0):  # die Lebens-Zahl folgt der Geschichte
		main.specials[0].hp = main.MEGA_HP * _rest()
	main.sync_prog.rpc(main.prog)
	sp.fx.rpc(z, "stufe", [neu])
	main.save_game()


## so viel von der ganzen Geschichte ist noch übrig (1..0), für Leiste und Karte
func _rest() -> float:
	var teil_ := 0.0
	var d: Array = mf().get("d", [])
	for x in d:
		teil_ += clampf(float(x), 0.0, 1.0) / d.size()
	var ab: Array = [0.0, 0.0, 0.28, 0.46, 0.66, 0.76, 0.8, 0.82, 1.0]
	var st := clampi(s(), 0, 8)
	return clampf(1.0 - lerpf(ab[st], ab[mini(st + 1, 8)], teil_), 0.002, 1.0)


## main.special_info: was am Stamm steht, wenn man ihn anschaut
func info(d: Dictionary) -> Dictionary:
	var t := ""
	match s():
		0:
			t = "Er merkt es gar nicht. Schlagt erst euer Lager vor ihm auf."
		4:
			t = "Nicht hacken! Hier sitzen noch Tiere. Tragt sie in die Nester."
		5:
			t = "Da ist ein Spalt in der Borke. Schau mal hinein!"
		6:
			t = "Erst müsst ihr euch entscheiden. Stellt euch zusammen in einen Kreis."
		7, 8:
			if friedlich():
				t = "Er bleibt stehen. Versprochen."
	if t != "":
		d["locked"] = true
		d["msg"] = t
	return d


func ziel() -> Dictionary:
	var e := super()
	if not e.is_empty():
		return e
	if main.unlocked_zone < main.MAX_ZONE or s() == 0 or s() >= 8:
		return {}
	var wo := mitte()
	var t := ""
	match s():
		1:
			t = "Hackt die fünf alten Wurzeln durch. Der goldene Pfeil zeigt euch, wo."
		2:
			t = "Holt Keile aus der Kiste, setzt sie in die leuchtenden Spalten und hackt sie hinein."
			wo = welt(KISTE)
		3:
			t = "Lauft mit den Steigeisen hoch und kappt oben die drei Sturm-Äste."
		4:
			t = "Die Tiere haben Angst. Tragt sie in die Nester hinter dem Baum."
		5:
			t = "Die Borke ist aufgebrochen. Schaut hinein!"
		6:
			t = "Fällen oder stehen lassen? Stellt euch alle zusammen in einen Kreis."
			wo = welt((WAHL[0] + WAHL[1]) * 0.5)
		7:
			t = "Der letzte Schnitt! Hackt alle zusammen." if ende() == "faellen" else "Baut den Tieren ein Zuhause. Hämmert am Stamm!"
	return {"titel": "Mega-Baum: %d von 7" % s(), "text": t, "pos": wo, "ort": "Mega-Baum"}


# ================================================================ Host: Arbeit

func winkel(p: Vector3) -> float:
	var l := hier(p)
	return rad_to_deg(atan2(l.x, -l.z))


static func ab(a: float, b: float) -> float:
	return absf(wrapf(a - b, -180.0, 180.0))


## Welches Teil trifft man von hier? -1 = keins
func dran(p: Vector3) -> int:
	var w := winkel(p)
	var hoch := p.y - mitte().y
	match s():
		1:
			for i in 5:
				if ab(w, 36.0 + 72.0 * i) < 30.0 and anteil(i) < 1.0:
					return i
		2:
			for i in 4:
				if ab(w, KEIL_W[i]) < 24.0 and anteil(i) > 0.0 and anteil(i) < 1.0:
					return i
		3:
			for i in 3:
				if hoch > HOCH - 3.0 and ab(w, AST_W[i]) < 45.0 and anteil(i) < 1.0:
					return i
		7:
			return 0 if ende() == "faellen" and hoch < 6.0 else -1
	return -1


## Host, aus main._damage_special: ein Hieb auf den Mega-Baum. true = jetzt fällt er
func hieb(peer: int, dmg: float) -> bool:
	var p: Node3D = main._player(peer)
	if p == null or s() in [0, 4, 5, 6, 8]:
		return false
	var i := dran(p.global_position)
	if i < 0:
		var jetzt := Time.get_ticks_msec()
		if jetzt - int(hin_t.get(peer, -9999)) > 6000 and not friedlich():
			hin_t[peer] = jetzt
			main._tell(peer, ["", "Hier ist nichts mehr zu tun. Such die nächste Wurzel, der goldene Pfeil zeigt sie dir.",
				"Hol erst einen Keil aus der Kiste und setz ihn in eine leuchtende Spalte.", "Unten geht es nicht weiter. Lauf mit den Steigeisen hoch, [E] am Stamm.", "", "", "", ""][s()])
		return false
	main.finale.on_mega_hit(peer)
	return arbeiten(i, main.tool_cd_fuer(peer) * clampf(dmg / maxf(1.0, main.tool_dmg_fuer(peer) * MITTEL), 0.4, 10.0) / arbeit(spieler_da()))


## Host: so viele Sekunden Arbeit an Teil i. true = der letzte Schnitt ist durch
func arbeiten(i: int, sek: float) -> bool:
	var m: Dictionary = main.prog.mf
	var vor := float(m.d[i])
	m.d[i] = minf(1.0, vor + sek / float(SEK[s()]))
	sp.fx.rpc(z, "hieb", [i, m.d[i]])
	if float(m.d[i]) < 1.0:
		return false
	sp.fx.rpc(z, "teil", [s(), i])
	main.sync_prog.rpc(main.prog)
	if m.d.any(func(x): return float(x) < 1.0):
		return false
	if s() == 7:
		return true
	_lohn()
	stufe_setzen(s() + 1)
	return false


func _lohn() -> void:
	var g: float = 60.0 * main.zone_value(main.MAX_ZONE) * main.mill_mult()
	main.money += g
	for k in 3:
		main._server_spawn_drop(main._around(mitte(), 7.5), "juwel", 0)
	main._send_team(0, "Geschafft! Der Mega-Baum lässt Juwelen fallen. +%s Geld" % main.fmt(g))


func bitte(p: int, was: String, i: int) -> void:
	var pl: Node3D = main._player(p)
	if pl == null:
		return
	if was == "tun":
		super(p, was, i)
		return
	var d: Array = mf().get("d", [])
	match was:
		"keil":
			if s() == 2 and not traegt.has(p) and bei(p, welt(KISTE), 6.0):
				traegt[p] = true
				_tragen()
		"setzen":
			if s() == 2 and traegt.has(p) and i >= 0 and i < 4 and anteil(i) <= 0.0 and bei(p, welt(P(KEIL_W[i], 5.6)), 6.0):
				traegt.erase(p)
				_tragen()
				main.prog.mf.d[i] = 0.04
				main.sync_prog.rpc(main.prog)
				sp.fx.rpc(z, "gesetzt", [i])
		"nehmen":
			if s() == 4 and i >= 0 and i < tier_st.size() and int(tier_st[i]) == 0 and not tier_st.has(p) and bei(p, welt(tier_ort(i)), 6.0):
				tier_st[i] = p
				sp.fx.rpc(z, "tiere", [tier_st, i])
		"nest":
			var t := tier_st.find(p)
			if s() == 4 and t >= 0 and bei(p, welt(nest_ort(t)), 7.0):
				tier_st[t] = -1
				d[t] = 1.0
				main.sync_prog.rpc(main.prog)
				sp.fx.rpc(z, "tiere", [tier_st, t])
				if d.all(func(x): return float(x) >= 1.0):
					_lohn()
					stufe_setzen(5)
		"schau":
			if s() == 5 and bei(p, welt(Vector3(0, 1.0, -6.0)), 8.0):
				stufe_setzen(6)
		"bauen":
			var jetzt := Time.get_ticks_msec()
			if s() != 7 or not friedlich() or not bei(p, mitte(), 12.0) or jetzt - int(srv.get(p, -9999)) < 280:
				return
			srv[p] = jetzt
			bauschlag(1.0 / arbeit(spieler_da()), pl.player_name)


## Host: ein Hammerschlag am Baumhaus
func bauschlag(x: float, wer: String) -> void:
	var m: Dictionary = main.prog.mf
	for i in BAU.size():
		if float(m.d[i]) < 1.0:
			m.d[i] = minf(1.0, float(m.d[i]) + x / float(BAU[i][1]))
			sp.fx.rpc(z, "bau", [i, m.d[i]])
			if float(m.d[i]) >= 1.0:
				main.sync_prog.rpc(main.prog)
				if i == BAU.size() - 1:
					main.mega_geschafft(wer)
			return


func _tragen() -> void:
	sp.fx.rpc(z, "traegt", [traegt.keys()])


## Host: die Entscheidung. Alle in der Nähe müssen im selben Kreis stehen, und mindestens das halbe Team muss da sein.
func _wahl_takt(dt: float) -> void:
	var da_ := 0
	var im := [0, 0]
	for p in main.players_node.get_children():
		var l := hier(p.global_position)
		if Vector2(l.x, l.z).length() < WAHL_NAH:
			da_ += 1
		for k in 2:
			if Vector2(l.x - WAHL[k].x, l.z - WAHL[k].z).length() < WAHL_R and l.y < 4.0:
				im[k] += 1
	var noetig_ := maxi(da_, ceili(main.players_node.get_child_count() / 2.0))
	var w := 0 if im[0] >= noetig_ and im[0] > 0 else (1 if im[1] >= noetig_ and im[1] > 0 else -1)
	wahl_t = wahl_t + dt if w >= 0 and w == wahl_w else 0.0
	wahl_w = w
	sp.fx.rpc(z, "wahl", [im[0], im[1], noetig_, wahl_t])
	if wahl_t >= WAHL_S:
		entscheiden("faellen" if w == 0 else "stehen")


func entscheiden(e: String) -> void:
	main.prog.mf["e"] = e
	stufe_setzen(7)
	main._send_team(0, "Entschieden: Ihr fällt den Mega-Baum!" if e == "faellen" else "Entschieden: Der Mega-Baum bleibt stehen!")


## Host, aus main.mega_geschafft: Geschichte zu Ende
func fertig_machen(wer: String) -> void:
	if ende() == "":
		main.prog["mf"] = {"s": 7, "d": [1.0], "e": "faellen"}
	main.prog.mf["w"] = wer
	main.prog.mf["s"] = 8
	sp.fx.rpc(z, "stufe", [8])


## Host, main.req_prestige: neue Runde, das Lager steht schon, das Horn wartet
func neue_runde() -> void:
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
	var st0 := s()
	match st0:
		1, 2, 3, 7:
			for i in mf().d.size():
				if anteil(i) < 1.0:
					if s() == 7 and friedlich():
						bauschlag(1.0, "Bot")
						return 0.6
					var hacken: float = main.tool_cd() * 6.0
					if arbeiten(i, hacken) and s() == 7:
						main.specials[0].hp = 0.0
						main.mega_geschafft("Bot")
					return hacken * 1.35 + (24.0 if s() != st0 or anteil(i) >= 1.0 else 0.0)  # Wege, Keile holen, ausweichen
		4:
			for i in tier_st.size():
				if int(tier_st[i]) != -1:
					tier_st[i] = -1
					mf().d[i] = 1.0
					if i == tier_st.size() - 1:
						stufe_setzen(5)
					return 16.0
		5:
			stufe_setzen(6)
			return 35.0
		6:
			entscheiden("faellen")
			return 30.0
	return 0.0


# ================================================================ Alle: es ist etwas passiert

func fx(was: String, d: Array) -> void:
	match was:
		"stufe":
			traegt = {}
			if int(d[0]) == 4:
				tier_st = mf().get("d", []).map(func(_x): return 0)
			_stufe_fx(int(d[0]))
		"hieb":
			_lokal(int(d[0]), float(d[1]))
			if node:
				_fortschritt(int(d[0]))
		"teil":
			_lokal(int(d[1]), 1.0)
			if node:
				_teil_fx(int(d[0]), int(d[1]))
		"traegt":
			traegt = {}
			for p in d[0]:
				traegt[int(p)] = true
			ton("kiste", welt(KISTE), -4.0, 0.8)
		"gesetzt":
			_lokal(int(d[0]), 0.04)
			ton("bumm", welt(P(KEIL_W[d[0]], 6.0, 1.6)), 2.0, 1.2)
			if node:
				zeigen()
		"tiere":
			tier_st = (d[0] as Array).duplicate()
			var i := int(d[1])
			ton("quiek" if int(tier_st[i]) > 0 else "herz", welt(nest_ort(i) if int(tier_st[i]) < 0 else tier_ort(i)), 0.0, 1.2)
			if node and int(tier_st[i]) < 0:
				main.chips(welt(nest_ort(i) + Vector3(0, 1.0, 0)), Color(1.0, 0.55, 0.6), 18)
		"wahl":
			wahl_st = d
			_wahl_text()
		"bau":
			var neu_ := anteil(int(d[0])) < 1.0 and float(d[1]) >= 1.0
			_lokal(int(d[0]), float(d[1]))
			tut_t = 0.35
			ton("holzblock", welt(Vector3(0, 2, -6)), 2.0, randf_range(0.8, 1.2))
			if node:
				main.chips(welt(P(randf() * 360.0, 6.5, BALKON)), Color(0.85, 0.65, 0.35), 10)
				if neu_:
					ton("fanfare", mitte(), -2.0, 1.2)
					main.confetti_at(welt(Vector3(0, BALKON, -7)))
		_:
			super(was, d)


## Zwischenstand auch bei Gästen, ohne den ganzen Spielstand zu schicken
func _lokal(i: int, x: float) -> void:
	var m := mf()
	if m.has("d") and i < m.d.size():
		m.d[i] = x


const STUFEN := {
	1: ["DIE FÜNF WURZELN", "Er hält sich fest. Hackt die alten Wurzeln durch!"],
	2: ["DIE KEILE", "Die Rinde reißt auf. Setzt Keile in die Spalten!"],
	3: ["HOCH IN DEN STURM", "Oben schlagen drei Äste im Wind. Lauft hoch und kappt sie!"],
	4: ["DIE TIERE", "Halt! In der Krone wohnt ja jemand. Bringt die Tiere in Sicherheit!"],
	5: ["DA IST ETWAS", "Der Sturm hält den Atem an. Vorne am Stamm bricht die Borke auf."],
	6: ["IHR ENTSCHEIDET", "Fällen oder stehen lassen? Stellt euch zusammen in einen Kreis."],
}


func _stufe_fx(n: int) -> void:
	if headless:
		return
	bar_weg()
	if STUFEN.has(n):
		main.show_banner(tr(STUFEN[n][0]), tr(STUFEN[n][1]))
	elif n == 7:
		main.show_banner(tr("DER LETZTE SCHNITT") if ende() == "faellen" else tr("EIN ZUHAUSE"), tr("Alle zusammen! Hackt, bis er fällt.") if ende() == "faellen" else tr("Hämmert am Stamm. Die Tiere warten schon."))
	if n >= 1 and n <= 4 or n == 7 and ende() == "faellen":
		blitz()
	ton("creak", mitte() + Vector3(0, 12, 0), 6.0, 0.5)
	main._shake_near(mitte(), 0.7, 60.0)
	if node:
		zeigen()
	if n == 5:
		for k in 5:
			main.chips(welt(Vector3(randf_range(-1.5, 1.5), 1.0 + 0.6 * k, -6.2)), Color(0.45, 0.3, 0.42), 30)
	if n == 6:
		_geheimnis()


func bar_weg() -> void:
	main.finale.bar_t = 0.0


func _fortschritt(i: int) -> void:
	tut_t = 0.25
	main.finale.leiste(_rest(), {1: "Alte Wurzel", 2: "Keil", 3: "Sturm-Ast", 7: "Der letzte Schnitt"}.get(s(), ""), anteil(i))
	zeigen()


func _teil_fx(st: int, i: int) -> void:
	var o := mitte()
	match st:
		1:
			o = welt(P(36.0 + 72.0 * i, 8.0, 1.5))
			var a: Node3D = wurzeln[i][2]
			var w := deg_to_rad(36.0 + 72.0 * i)
			var tw := a.create_tween()
			tw.tween_property(a, "position", Vector3(sin(w), 0.0, -cos(w)) * 2.4 + Vector3(0, 0.6, 0), 0.5).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(a, "rotation:z", 0.5, 0.5)
			tw.tween_property(a, "position:y", -5.0, 2.2).set_ease(Tween.EASE_IN)
		2:
			o = welt(P(KEIL_W[i], 5.4, 2.0))
		3:
			o = welt(P(AST_W[i], 5.0, HOCH + 3.0))
			var g: Node3D = aeste[i][0]
			var tw3 := g.create_tween()
			tw3.tween_property(g, "rotation:x", -1.1, 0.9).set_ease(Tween.EASE_IN)
			tw3.tween_property(g, "position:y", -6.0, 1.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			tw3.tween_callback(func(): main._shake_near(mitte(), 1.0, 60.0))
	ton("bumm", o, -1.0, 1.0)
	main.play_sfx("hk_krach_0", o, 4.0, 0.7, false, "Hacken")
	main._shake_near(o, 0.8, 45.0)
	for k in 4:
		main.chips(o + Vector3(randf_range(-1, 1), randf_range(0, 2), randf_range(-1, 1)), Color(0.85, 0.65, 0.4), 26)


# ================================================================ Opas Geheimnis

func _geheimnis() -> void:
	var lp = main.local_player
	if lp == null or main._flat(lp.global_position).distance_to(mitte()) > 45.0:
		return
	main.anfang._opa_da(welt(OPA_AN), PI + 0.5)
	main.anfang.opa.axt.visible = false
	opa_weg = false
	opa_wort = 0
	film_t = 0.0
	if not main.film.kann():
		return  # die Sätze kommen dann als Meldung (nah)
	var takt_f := func(t: float) -> void:
		var i := clampi(int((t - 0.6) / 4.3), 0, OPA_SAGT.size() - 1)
		main.film.sagen(tr(OPA_SAGT[i]))
		film_t = -1.0
	var hin := func(t: float) -> Array:
		if t < 9.0:
			return [welt(Vector3(0.6, 2.1, lerpf(-12.5, -8.2, smoothstep(0.0, 8.0, t)))), welt(Vector3(0, 1.75, -5.3))]
		return [welt(Vector3(lerpf(-2.5, -1.2, (t - 9.0) / 18.0), 2.0, -13.4)), welt(Vector3(1.6, 1.8, -7.0))]
	main.film.szene(0.8 + 4.3 * OPA_SAGT.size(), hin, "", "", 99.0, takt_f, func(): pass)


## Der Brief am Ende (Kiste am Stumpf oder am Balkon)
func brief() -> void:
	var e := ende() if BRIEF.has(ende()) else "faellen"
	var t: String = tr(BRIEF[e])
	if sp.opa.anzahl() >= sp.opa.ZONEN.size():
		t += "\n\n" + tr("PS: Du hast alle fünf Pfosten gefunden? Die hatte ich ganz vergessen. Schön, dass du so gut hinschaust.")
	sp.d.ecken.brief = [tr("Opas Brief"), t]
	main.open_overlay("eckbrief")


# ================================================================ Modelle

func bauen() -> void:
	wurzeln = []
	keile = []
	aeste = []
	nester = []
	tier_n = []
	haus = []
	haus_k = []
	haus_auf = []
	plattform_k = []
	schulter = {}
	pfeile = []
	stamm_m = null
	lager = [[], [], [], []]
	for i in 5:
		var w := 36.0 + 72.0 * i
		var ry := -deg_to_rad(w)
		var k := kiste(Vector3(1.9, 2.6, 5.2), P(w, 7.2, 1.3), null, Vector3(0, ry, 0))
		k.get_parent().set_meta("special_id", 0)
		wurzeln.append([_rinde("MMWurzel", ry), _rinde("MMWurzelInnen", ry), _rinde("MMWurzelAussen", ry), lteil("MKerbe", P(w, 7.6, 2.9), ry), k, lteil("MSchnitt", P(w, 7.02, 2.85), ry)])
	for i in 4:
		var ry := -deg_to_rad(KEIL_W[i])
		keile.append([lteil("MSpalt", P(KEIL_W[i], 5.15, 0.2), ry), lteil("MKeil", P(KEIL_W[i], 6.6, 1.7), ry)])
	plattform = lteil("MPlattform", Vector3(0, HOCH, 0))
	for i in 14:
		var c := kiste(Vector3(3.8, 0.2, 4.0), P(i * 360.0 / 14.0, 6.1, HOCH), null, Vector3(0, -TAU * i / 14.0, 0))
		plattform_k.append(c)
	for i in 3:
		var ry := -deg_to_rad(AST_W[i])
		aeste.append([gelenk("MAst", P(AST_W[i], 3.9, HOCH + 3.1), ry), lteil("MAstStumpf", P(AST_W[i], 3.6, HOCH + 3.1), ry)])
	# Lager
	lager[1] = [lteil("MZelt", ZELT, 0.9), lteil("MFeuer", FEUER), lteil("MWerkbank", BANK, -0.8), lteil("KeilKiste", KISTE, -0.6)]
	lager[2] = [lteil("Steigeisen", BANK + Vector3(-0.3, 1.05, 0), -0.8)]
	lager[3] = [lteil("MHorn", HORN, PI)]
	kiste(Vector3(2.4, 1.1, 1.2), BANK + Vector3(0, 0.55, 0), null, Vector3(0, -0.8, 0))
	licht(FEUER + Vector3(0, 1.4, 0), Color(1.0, 0.65, 0.3), 14.0, 2.6, true)
	for i in 8:
		nester.append(lteil("MNest", nest_ort(i), i * 0.7))
		var t: Array = TIERE[i]
		var n := Node3D.new()
		node.add_child(n)
		var mi := MeshInstance3D.new()
		mi.mesh = main.glb_mesh(t[0], t[1])
		if str(t[0]).ends_with("ecken.glb"):
			mi.material_override = main.zonen.blick_stoff
		mi.scale = Vector3.ONE * float(t[2])
		n.add_child(mi)
		tier_n.append(n)
	# Opas Höhle
	hoehle = [lteil("MHoehle", Vector3(0, 0, -5.3)), lteil("MBorke", Vector3(0, 0, -5.3))]
	hoehle.append(licht(Vector3(0, 2.2, -6.4), Color(1.0, 0.75, 0.4), 7.0, 2.4, true))
	# Entscheidung
	wahl_n = Node3D.new()
	node.add_child(wahl_n)
	wahl_l = []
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
		var l: Label3D = sp.d.schild("", wahl_n, WAHL[k] + Vector3(0, 4.4, 0), 110, Color(1, 0.72, 0.4) if k == 0 else Color(0.65, 1.0, 0.6))
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.outline_size = 26
		l.outline_modulate = Color(0.15, 0.08, 0.05)
		wahl_l.append([sch, l])
	# Baumhaus
	for i in 4:
		haus.append(lteil("BHaus%d" % i))
		haus_auf.append(1.0 if s() >= 8 or anteil(i) >= 1.0 else 0.0)
	for i in 14:
		haus_k.append(kiste(Vector3(3.8, 0.2, 3.8), P(i * 360.0 / 14.0, 6.4, BALKON), null, Vector3(0, -TAU * i / 14.0, 0)))
	for e in [[-38.0, 3.6, 2.4], [42.0, 3.2, 2.4], [180.0, 4.2, 2.6], [100.0, 2.6, 2.6], [-100.0, 2.6, 2.6]]:
		haus_k.append(kiste(Vector3(e[1], 2.6, e[2]), P(e[0], 6.2, BALKON + 1.4), null, Vector3(0, -deg_to_rad(e[0]), 0)))
	licht(Vector3(0, BALKON + 2.0, -8.4), Color(1.0, 0.75, 0.45), 16.0, 2.0)
	# Ende: Stumpf
	stumpf = Node3D.new()
	node.add_child(stumpf)
	lteil("MStumpf", Vector3.ZERO, 0.0, stumpf)
	lteil("OpaKiste", Vector3(-1.0, 2.35, -2.6), 0.2, stumpf)
	var tr_ := MeshInstance3D.new()
	tr_.mesh = main.glb_mesh("res://models/camp159.glb", "Abl1")
	tr_.position = Vector3(1.4, 2.35, -1.6)
	stumpf.add_child(tr_)
	var sk := rohr(5.2, 2.35, Vector3.ZERO, stumpf)
	stumpf.set_meta("k", sk)
	for i in 5:
		pfeile.append(lteil("MPfeil"))
		pfeile[i].scale = Vector3.ONE * 1.5
	blitz_n = lteil("MBlitz", Vector3(0, 60.0, 0))
	blitz_n.visibility_range_end = 900.0
	blitz_n.visible = false
	stand_s = -1


## Rinden-Teil am Stamm: bekommt das Material vom echten Mega-Baum (Kinder von specials[0])
func _rinde(name_: String, ry: float) -> MeshInstance3D:
	var mi := lteil(name_, Vector3.ZERO, ry)
	var b: Dictionary = main.specials.get(0, {})
	if not b.is_empty() and is_instance_valid(b.pivot):
		mi.material_override = (b.pivot.get_child(0) as MeshInstance3D).material_override
	return mi


func tier_ort(i: int) -> Vector3:
	return P([62.0, 108.0, 158.0, 205.0, 250.0, 300.0, 85.0, 228.0][i], 9.4 + 0.8 * (i % 3), 0.0)


func nest_ort(i: int) -> Vector3:
	return P(132.0 + 14.0 * i, 14.6, 0.0)


func zeigen() -> void:
	if wurzeln.is_empty():
		return
	var st := s()
	var gefaellt: bool = st == 8 and ende() == "faellen"
	for i in 5:
		var a := anteil(i) if st == 1 else (1.0 if st > 1 else 0.0)
		var w: Array = wurzeln[i]
		w[0].visible = a < 1.0
		w[1].visible = a >= 1.0 and not gefaellt
		w[5].visible = w[1].visible
		w[2].visible = a >= 1.0 and st <= 2 and w[2].position.y > -3.0 and stand_s == st
		w[3].visible = st == 1 and a > 0.02 and a < 1.0
		w[3].scale = Vector3.ONE * (0.35 + 0.9 * a)
		w[4].disabled = a >= 1.0
	for i in 4:
		var a := anteil(i) if st == 2 else (1.0 if st > 2 else 0.0)
		keile[i][0].visible = st >= 2 and not gefaellt and not (st == 8)
		keile[i][1].visible = a > 0.0 and keile[i][0].visible
		keile[i][1].position = P(KEIL_W[i], 6.7 - 1.35 * a, 1.7)
	var oben := st == 3 or st == 4
	plattform.visible = oben
	for c in plattform_k:
		c.disabled = not oben
	for i in 3:
		var a := anteil(i) if st == 3 else (1.0 if st > 3 else 0.0)
		aeste[i][0].visible = not gefaellt and (a < 1.0 or st == 3 and aeste[i][0].position.y > -4.0 and stand_s == st)
		aeste[i][1].visible = a >= 1.0 and not gefaellt
	for n in lager[1]:
		n.visible = kap() >= 1
	lager[2][0].visible = kap() == 2
	lager[3][0].visible = kap() >= 2
	for i in 8:
		var da_: bool = (st == 4 and i < tier_st.size()) or st in [5, 6] or st == 7 or (st == 8 and friedlich())
		tier_n[i].visible = da_
		nester[i].visible = st >= 4 and st <= 7
	hoehle[0].visible = st >= 5 and not gefaellt
	hoehle[2].visible = st >= 5 and not gefaellt
	hoehle[1].visible = st == 5
	wahl_n.visible = st == 6
	var h_an: bool = friedlich() and st >= 7
	for i in 4:
		haus[i].visible = h_an and (st == 8 or anteil(i) > 0.0)
	for i in haus_k.size():
		haus_k[i].disabled = not (h_an and (st == 8 or anteil(0 if i < 14 else (1 if i < 16 else 2)) >= 1.0))
	stumpf.visible = gefaellt and not main.specials.has(0)
	stumpf.get_meta("k").disabled = not stumpf.visible
	stand_s = st


func _wahl_text() -> void:
	if wahl_l.is_empty() or node == null:
		return
	for k in 2:
		wahl_l[k][1].text = "%s\n%d / %d" % [tr("FÄLLEN") if k == 0 else tr("STEHEN LASSEN"), int(wahl_st[k]), int(wahl_st[2])]
		var an_: bool = int(wahl_st[k]) >= int(wahl_st[2])
		wahl_l[k][0].scale = Vector3(1, 1, 1) * (WAHL_R * (0.35 + 0.65 * (clampf(float(wahl_st[3]) / WAHL_S, 0.0, 1.0) if an_ else 0.0)))


# ================================================================ Takt

## Alle, auch ohne Modelle
func lauf(delta: float) -> void:
	takt -= delta
	if multiplayer.is_server():
		if s() == 6:
			lz += delta
			if lz >= 0.5:
				_wahl_takt(lz)
				lz = 0.0
		if takt <= 0.0:
			_host_aufraeumen()
	if takt <= 0.0:
		takt = 1.0
		_baum_da()


## Host: alte Spielstände (Mega-Baum schon gefällt), getragene Tiere und Keile von Spielern, die gegangen sind
func _host_aufraeumen() -> void:
	if main.won and s() < 8:
		main.prog["mf"] = {"s": 8, "d": [], "e": "faellen", "w": ""}
		main.sync_prog.rpc(main.prog)
	if s() == 0 and fertig():
		stufe_setzen(1)
	if s() == 4:
		if tier_st.size() != mf().d.size():  # frisch geladen
			tier_st = mf().d.map(func(x): return -1 if float(x) >= 1.0 else 0)
		for i in tier_st.size():
			if int(tier_st[i]) > 0 and (main._player(int(tier_st[i])) == null or main._flat(main._player(int(tier_st[i])).global_position).distance_to(mitte()) > 60.0):
				tier_st[i] = 0
				sp.fx.rpc(z, "tiere", [tier_st, i])
	for p in traegt.keys():
		if main._player(p) == null:
			traegt.erase(p)
			_tragen()


## Steht der Baum so da, wie es zur Geschichte passt? Gefällt = weg, neue Runde = wieder da (auch bei Gästen und nach dem Laden)
func _baum_da() -> void:
	var weg: bool = s() == 8 and ende() == "faellen"
	if weg and main.specials.has(0):
		main.specials[0].node.queue_free()
		main.specials.erase(0)
	elif not weg and not main.specials.has(0) and not main.prog.is_empty() and not main.won:
		main._make_special(0, "mega", 0, main.mega_pos(), main.MEGA_HP, main.MEGA_HP)
	if main.specials.has(0) and not headless and is_instance_valid(main.specials[0].pivot):
		var st: MeshInstance3D = main.specials[0].pivot.get_child(0)
		var neu_: Mesh = main.glb_mesh(LG, "MMStamm")
		if st.mesh != neu_:  # Stamm ohne die alten Wurzeln, die neuen kann man durchhacken
			st.mesh = neu_
		var gesicht: Node3D = main.specials[0].face
		gesicht.position.y = 7.2 if friedlich() and anteil(0) + float(s() == 8) > 0.0 else 9.0  # unter dem Balkon hervor schauen
	if s() == 4 and tier_st.size() != mf().d.size():  # später dazugekommen oder frisch geladen
		tier_st = mf().d.map(func(x): return -1 if float(x) >= 1.0 else 0)
	if node:
		zeigen()


## 0..1: so stark ist der Sturm (waldzonen.gd)
func sturm_k() -> float:
	match s():
		0:
			return 0.55
		5, 6:
			return 0.45
		7:
			return 1.0 - 0.9 * (anteil(0) + anteil(1) + anteil(2) + anteil(3)) / 4.0 if friedlich() else 1.0
		8:
			return 0.0
	return 1.0


## Womit er sich gerade wehrt (finale.gd): "welle", "nuss", "wind" oder ""
func angriff(n: int) -> String:
	match s():
		1:
			return "welle" if n % 3 != 0 else "nuss"
		2:
			return "nuss" if n % 3 != 0 else "welle"
		3:
			return "wind"
		7:
			return "" if friedlich() else ["welle", "nuss", "wind"][n % 3]
	return ""


## Böe (alle): schiebt sanft um den Stamm herum
func boe() -> void:
	var lp = main.local_player
	if headless or lp == null or main._flat(lp.global_position).distance_to(mitte()) > 24.0:
		return
	ton("z_wind", lp.global_position, 8.0, 1.4)
	main.notify_local("Eine Böe! Halt dich nah am Stamm.")
	var l := hier(lp.global_position)
	var r := Vector2(l.x, l.z).length()
	lp.push = xf().basis * Vector3(-l.z, 0, l.x).normalized() * (7.0 if r > 6.2 else 3.0)
	for i in 5:
		main.chips(lp.global_position + Vector3(randf_range(-4, 4), randf_range(0, 4), randf_range(-4, 4)), Color(0.65, 0.4, 0.9), 8)


## Ein Blitz schlägt oben in die Krone. Nur Licht und Donner.
func blitz() -> void:
	if headless or node == null or blitz_n == null:
		return
	blitz_t = 0.22
	blitz_n.rotation.y = randf() * TAU
	blitz_n.position = Vector3(randf_range(-9, 9), 56.0 + randf_range(-4, 5), randf_range(-9, 9))
	main.event_flash = maxf(main.event_flash, 0.22)
	main.chips(blitz_n.global_position, Color(0.85, 0.75, 1.0), 40)
	get_tree().create_timer(0.35).timeout.connect(func(): main.play_sfx("z_grollen", mitte() + Vector3(0, 30, 0), 8.0, 0.8))


func nah(delta: float) -> void:
	tut_t = maxf(0.0, tut_t - delta)
	blitz_t = maxf(0.0, blitz_t - delta)
	blitz_n.visible = blitz_t > 0.0 and fmod(blitz_t, 0.09) < 0.06
	_pfeile()
	_tiere_nah(delta)
	_schulter()
	if hoehle[1].visible and fmod(uhr, 2.4) < delta:
		ton("knack", welt(Vector3(0, 2, -6)), 2.0, 0.7)
		main.chips(welt(Vector3(randf_range(-1, 1), randf_range(0.5, 3), -6.6)), Color(1.0, 0.85, 0.45), 8)
	for i in 4:
		haus_auf[i] = move_toward(float(haus_auf[i]), clampf(anteil(i), 0.0, 1.0) if s() == 7 else 1.0, delta * 1.5)
		if haus[i].visible:
			var k: float = haus_auf[i]
			haus[i].scale = Vector3.ONE * lerpf(0.55, 1.0, smoothstep(0.0, 1.0, k)) if k < 1.0 else Vector3.ONE
			haus[i].position.y = lerpf(BALKON * 0.45, 0.0, smoothstep(0.0, 1.0, k)) + 0.1 * sin(tut_t * 30.0) * tut_t * float(k < 1.0)
	if main.specials.has(0) and is_instance_valid(main.specials[0].pivot):
		var pv: Node3D = main.specials[0].pivot
		var neig := 0.055 * anteil(0) if s() == 7 and ende() == "faellen" else 0.0
		pv.rotation.x = lerpf(pv.rotation.x, neig + 0.004 * sin(uhr * 0.9) * sturm_k(), minf(1.0, delta * 3.0))
	if film_t >= 0.0:  # ohne Film: Opas Sätze als Meldung
		film_t += delta
		if film_t > 4.3 * opa_wort:
			if opa_wort < OPA_SAGT.size():
				main.notify_local(tr(OPA_SAGT[opa_wort]))
			else:
				film_t = -1.0
			opa_wort += 1
	if not opa_weg:
		if s() < 6 or (s() == 8 and uhr > 0.0 and main._flat(main.local_player.global_position).distance_to(mitte()) > 50.0):
			opa_weg = true
			main.anfang._opa_weg()
		elif not main.anfang.opa.is_empty():
			main.anfang.opa.kopf.rotation.y = 0.25 * sin(uhr * 0.7)
	elif s() >= 6 and main._flat(main.local_player.global_position).distance_to(mitte()) < 40.0 and main.anfang.gang.is_empty() and not main.film.an:
		main.anfang._opa_da(welt(OPA_AN), PI + 0.5)
		main.anfang.opa.axt.visible = false
		opa_weg = false


## goldene Holzpfeile über allem, was gerade dran ist
func _pfeile() -> void:
	var orte := []
	match s():
		1:
			for i in 5:
				if anteil(i) < 1.0:
					orte.append(P(36.0 + 72.0 * i, 8.0, 5.2))
		2:
			for i in 4:
				if anteil(i) < 1.0 and (anteil(i) > 0.0 or traegt.has(main._my_id())):
					orte.append(P(KEIL_W[i], 7.0, 4.9))
			if orte.size() < 4 and not traegt.has(main._my_id()) and range(4).any(func(i): return anteil(i) <= 0.0):
				orte.append(KISTE + Vector3(0, 3.0, 0))
		3:
			if main.local_player.global_position.y - mitte().y < HOCH - 3.0:
				orte.append(Vector3(0, 4.2, -6.6))
			else:
				for i in 3:
					if anteil(i) < 1.0:
						orte.append(P(AST_W[i], 6.4, HOCH + 6.0))
		4:
			var t := tier_st.find(main._my_id())
			if t >= 0:
				orte.append(nest_ort(t) + Vector3(0, 2.6, 0))
			else:
				for i in tier_st.size():
					if int(tier_st[i]) == 0 and orte.size() < 5:
						orte.append(tier_ort(i) + Vector3(0, 3.0, 0))
		5:
			orte.append(Vector3(0, 5.6, -7.2))
		7:
			if ende() == "faellen" or friedlich():
				orte.append(Vector3(0, 5.0, -7.4))
	for i in pfeile.size():
		pfeile[i].visible = i < orte.size() and fertig()
		if i < orte.size():
			pfeile[i].position = orte[i] + Vector3(0, 0.35 * sin(uhr * 3.0 + i), 0)
			pfeile[i].rotation.y = uhr * 1.2


func _tiere_nah(_delta: float) -> void:
	var st := s()
	for i in 8:
		var n: Node3D = tier_n[i]
		if not n.visible:
			continue
		if st == 4 and i < tier_st.size() and int(tier_st[i]) >= 0:
			var p: Node3D = main._player(int(tier_st[i])) if int(tier_st[i]) > 0 else null
			if p:
				n.global_position = p.global_position + Vector3(0, 2.15, 0)
				n.global_rotation = Vector3(0, p.yaw, 0)
			else:  # zittert und hüpft
				n.position = tier_ort(i) + Vector3(0.04 * sin(uhr * 40.0 + i), absf(sin(uhr * 4.0 + i)) * 0.12, 0)
				n.rotation = Vector3(0, i * 1.3 + 0.2 * sin(uhr * 2.0 + i), 0)
		elif friedlich() and (st == 8 or anteil(3) >= 1.0):  # wohnt jetzt oben
			var w: float = [-12.0, 4.0, 18.0, 70.0, -70.0, 130.0, -130.0, 78.0][i]
			n.position = P(w, 7.3, BALKON + 0.1 + absf(sin(uhr * 2.4 + i * 1.7)) * 0.25)
			n.rotation = Vector3(0, -deg_to_rad(w) + 0.3 * sin(uhr + i), 0)
		else:
			n.position = nest_ort(i) + Vector3(0, 0.45 + 0.04 * sin(uhr * 2.0 + i), 0)
			n.rotation = Vector3(0, -deg_to_rad(132.0 + 14.0 * i) + PI, 0)


func _schulter() -> void:
	for p in schulter.keys():
		if not traegt.has(p) or main._player(p) == null:
			schulter[p].queue_free()
			schulter.erase(p)
	for p in traegt:
		var pl: Node3D = main._player(p)
		if pl == null:
			continue
		if not schulter.has(p):
			schulter[p] = lteil("MKeil", Vector3.ZERO)
		var b := Basis(Vector3.UP, pl.yaw)
		schulter[p].global_transform = Transform3D(b.scaled(Vector3.ONE * 0.8), pl.global_position + b * Vector3(0.55, 1.75, 0.1))


# ================================================================ Klettern und [E]

func fahrt(t: float) -> Vector3:
	if fahrt_art == "runter":
		return welt(P(24.0, 9.6 + 1.5 * sin(PI * t), lerpf(HOCH if s() <= 4 else BALKON, 0.2, t * t)))
	var h := HOCH if fahrt_art == "hoch" else BALKON
	var k := smoothstep(0.0, 1.0, t)
	var drehung := 330.0 if fahrt_art == "hoch" else 0.0
	return welt(P(drehung * k, lerpf(5.75, 6.6, smoothstep(0.85, 1.0, t)) if fahrt_art == "hoch" else lerpf(9.0, 7.2, smoothstep(0.85, 1.0, t)), (h + 0.4) * minf(1.0, k * 1.04)))


func fahrt_ende() -> void:
	ton("klack", main.local_player.global_position, 0.0, 0.9)


func target() -> Array:
	var lp = main.local_player
	var e := super()
	if not e.is_empty():
		return e
	var id: int = main._my_id()
	var l := hier(lp.global_position)
	match s():
		2:
			if traegt.has(id):
				for i in 4:
					if anteil(i) <= 0.0 and schaut(welt(P(KEIL_W[i], 5.4, 1.4)), 5.0, 0.4):
						return ["setzen", i]
			elif schaut(welt(KISTE + Vector3(0, 0.8, 0)), 3.8, 0.55):
				return ["keil"]
		3:
			if l.y < 4.0 and schaut(welt(Vector3(0, 1.5, -5.4)), 4.6, 0.55):
				return ["hoch"]
			if l.y > HOCH - 2.0 and ab(winkel(lp.global_position), 330.0) < 20.0 and schaut(welt(P(330.0, 8.2, HOCH + 1.0)), 3.4, 0.5):
				return ["runter"]
		4:
			var t := tier_st.find(id)
			if l.y > HOCH - 2.0:
				return ["runter"]
			if t >= 0:
				if schaut(welt(nest_ort(t) + Vector3(0, 0.5, 0)), 5.0, 0.4):
					return ["nest", t]
			else:
				for i in tier_st.size():
					if int(tier_st[i]) == 0 and schaut(welt(tier_ort(i) + Vector3(0, 0.6, 0)), 3.6, 0.55):
						return ["nehmen", i]
		5:
			if schaut(welt(Vector3(0, 1.8, -6.0)), 5.0, 0.5):
				return ["schau"]
		7:
			if friedlich() and Vector2(l.x, l.z).length() < 11.0 and l.y < 5.0 and schaut(welt(P(winkel(lp.global_position), 5.0, 1.8)), 7.0, 0.4):
				return ["bauen"]
		8:
			if friedlich():
				if l.y < 4.0 and schaut(welt(Vector3(0, 1.8, -6.0)), 4.4, 0.6):
					return ["schau"]
				if l.y < 4.0 and schaut(welt(P(20.0, 8.6, 1.4)), 3.6, 0.5):
					return ["haus"]
				if l.y > BALKON - 1.0 and l.y < BALKON + 5.0 and schaut(welt(P(8.0, 8.2, BALKON + 0.9)), 3.2, 0.6):
					return ["runter"]
			elif stumpf.visible and schaut(welt(Vector3(-1.0, 2.6, -2.6)), 6.0, 0.6):
				return ["schau"]
	return []


func prompt(t: Array) -> String:
	match t[0]:
		"keil":
			return "[E] Einen Keil auf die Schulter nehmen"
		"setzen":
			return "[E] Den Keil in die Spalte setzen"
		"hoch":
			return "[E] Mit den Steigeisen hochlaufen"
		"haus":
			return "[E] Mit dem Seilzug ins Baumhaus"
		"runter":
			return "[E] Am Seil hinunterrutschen"
		"nehmen":
			return "[E] Das Tier auf den Arm nehmen"
		"nest":
			return "[E] Ins Nest setzen"
		"schau":
			return "[E] Hineinschauen" if s() < 8 else "[E] Opas Brief lesen"
		"bauen":
			for i in BAU.size():
				if anteil(i) < 1.0:
					return tr("[E] Hämmern: %s (%d %%)") % [tr(BAU[i][0]), int(anteil(i) * 100.0)]
			return ""
	return super(t)


func use(t: Array) -> void:
	match t[0]:
		"hoch", "haus", "runter":
			fahrt_art = t[0]
			sp.losfahren(z, {"hoch": 5.0, "haus": 2.2, "runter": 1.3}[t[0]])
			ton("klack", main.local_player.global_position, 2.0, 0.7)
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

func selbsttest() -> Array:
	var f := super()
	var alt: Dictionary = mf().duplicate(true)
	var er0: Array = er().duplicate()
	var won0: bool = main.won
	var geld: float = main.money
	var dk: Array = main.prog.get("denkmal", []).duplicate(true)
	var ins: Variant = main.prog.get("inseln")
	var wo: Vector3 = main.local_player.global_position
	var lp = main.local_player
	for e in ["faellen", "stehen"]:
		main.won = false
		main.prog.erase("inseln")
		main.prog["mf"] = {}
		setze_er(3, 0)
		_baum_da()
		if not main.specials.has(0):
			f.append("mega fehlt")
			break
		if hieb(1, 1e9):
			f.append("mega vor dem Horn")
		stufe_setzen(1)
		# 1 Wurzeln: nur wer davor steht, trifft
		lp.global_position = welt(P(0.0, 8.0, 0.5))
		hieb(1, main.tool_dmg_fuer(1))
		if mf().d.any(func(x): return float(x) > 0.0):
			f.append("mega wurzel daneben")
		for i in 5:
			lp.global_position = welt(P(36.0 + 72.0 * i, 8.5, 0.5))
			var n := 0
			while s() == 1 and anteil(i) < 1.0 and n < 4000:
				hieb(1, main.tool_dmg_fuer(1) * MITTEL)
				n += 1
			var sek: float = n * main.tool_cd_fuer(1)
			if absf(sek - SEK[1]) > 3.0:
				f.append("mega wurzel %d dauert %.0f s" % [i, sek])
		# 2 Keile
		if s() != 2:
			f.append("mega stufe 2: %d" % s())
		for i in 4:
			bitte(1, "setzen", i)
			if anteil(i) > 0.0:
				f.append("mega keil ohne holen")
			lp.global_position = welt(KISTE)
			bitte(1, "keil", 0)
			var netz := stand()  # so kommt es bei jemandem an, der gerade dazukommt
			traegt = {}
			setze(netz)
			if not traegt.has(1):
				f.append("mega stand für neue")
			lp.global_position = welt(P(KEIL_W[i], 6.5, 0.5))
			bitte(1, "setzen", i)
			for n in 4000:
				if s() != 2 or anteil(i) >= 1.0:
					break
				hieb(1, main.tool_dmg_fuer(1) * MITTEL)
		# 3 Äste: von unten geht es nicht
		lp.global_position = welt(P(AST_W[0], 6.5, 0.5))
		hieb(1, main.tool_dmg_fuer(1))
		if s() != 3 or anteil(0) > 0.0:
			f.append("mega ast von unten %d" % s())
		for i in 3:
			lp.global_position = welt(P(AST_W[i], 6.5, HOCH + 0.5))
			for n in 4000:
				if s() != 3 or anteil(i) >= 1.0:
					break
				hieb(1, main.tool_dmg_fuer(1) * MITTEL)
		# 4 Tiere
		if s() != 4 or tier_st.size() < 4:
			f.append("mega stufe 4: %d" % s())
		for i in tier_st.size():
			lp.global_position = welt(tier_ort(i))
			bitte(1, "nehmen", i)
			lp.global_position = welt(nest_ort(i))
			bitte(1, "nest", i)
		# 5, 6 Geheimnis und Wahl
		if s() != 5:
			f.append("mega stufe 5: %d" % s())
		lp.global_position = welt(Vector3(0, 0.5, -8.0))
		bitte(1, "schau", 0)
		_wahl_takt(20.0)
		if s() != 6 or ende() != "":
			f.append("mega wahl ohne Kreis")
		lp.global_position = welt(WAHL[0 if e == "faellen" else 1] + Vector3(0, 0.3, 0))
		_wahl_takt(0.5)
		_wahl_takt(WAHL_S * 0.5)
		if ende() != "":
			f.append("mega wahl zu schnell")
		_wahl_takt(WAHL_S * 0.6)
		if s() != 7 or ende() != e:
			f.append("mega wahl %s: %d %s" % [e, s(), ende()])
		# Speichern: der Stand übersteht das Laden
		var gesichert: Dictionary = JSON.parse_string(JSON.stringify(main.prog.mf))
		if int(gesichert.s) != 7 or str(gesichert.e) != e or gesichert.d.size() != (1 if e == "faellen" else BAU.size()):
			f.append("mega speichern %s" % str(gesichert))
		main.prog["mf"] = gesichert
		if e == "faellen":
			lp.global_position = welt(P(0.0, 6.5, 0.5))
			var faellt := false
			for n in 9000:
				faellt = hieb(1, main.tool_dmg_fuer(1) * MITTEL)
				if faellt:
					break
			if not faellt:
				f.append("mega fällt nicht")
			main._damage_special(1, 0, main.tool_dmg_fuer(1))
		else:
			for n in 200:
				if s() == 8:
					break
				bauschlag(1.0, "Test")
			hieb(1, 1e12)
		if s() != 8 or not main.won or not main.draussen.insel.offen() or main.finale.last_entry().get("e", "") != e:
			f.append("mega ende %s: %d %s %s" % [e, s(), str(main.won), str(main.finale.last_entry())])
		_baum_da()
		if main.specials.has(0) != (e == "stehen"):
			f.append("mega baum nach %s" % e)
		zeigen()
		if e == "stehen" and info({}).get("msg", "") == "":
			f.append("mega friedlich")
		neue_runde()
		main.won = false
		_baum_da()
		if s() != 0 or not main.specials.has(0) or not main.draussen.insel.offen() or kap() != (2 if entdeckt_einmal() else 0):
			f.append("mega neue runde nach %s" % e)
	# vier Leute: mehr Arbeit, aber jeder hat es etwas leichter
	if arbeit(4) <= 2.5 or arbeit(4) >= 4.0:
		f.append("mega team")
	lp.global_position = wo
	main.prog["mf"] = alt
	setze_er(int(er0[0]), int(er0[1]))
	main.won = won0
	main.money = geld
	main.prog["denkmal"] = dk
	if ins == null:
		main.prog.erase("inseln")
	tier_st = []
	_baum_da()
	return f


func bilder() -> Array:
	return [
		["", 0.5, Vector3(3.0, 0.6, -21.0), Vector3(-2.0, 0, -2.0), 0.16, _stell.bind(0, 1, [], "")],
		["_wurzeln", 0.5, P(16, 19.0, 0.6), Vector3(0, 4.0, 0), 0.1, _stell.bind(1, 3, [1.0, 0.6, 0.0, 0.0, 0.3], "")],
		["_keile", 0.5, P(86, 14.0, 0.6), P(75, 5.0, 2.4), 0.06, _stell.bind(2, 3, [0.7, 0.05, 0.0, 0.0], "")],
		["_oben", 0.5, P(18, 7.2, HOCH + 0.3), P(72, 8.0, HOCH + 2.6), 0.18, _stell.bind(3, 3, [0.0, 0.0, 0.0], "")],
		["_tiere", 0.5, P(150, 20.5, 1.2), P(180, 8.0, 1.2), 0.02, _stell.bind(4, 3, [0.0, 1.0, 0.0, 0.0, 1.0, 0.0], "")],
		["_hoehle", 0.5, Vector3(-0.5, 0.1, -9.8), Vector3(0, 2.0, -5.0), 0.06, _stell.bind(6, 3, [], "")],
		["_wahl", 0.5, Vector3(0, 0.6, -21.0), Vector3(0, 2.4, 0), 0.08, _stell.bind(6, 3, [], "")],
		["_schnitt", 0.5, Vector3(-4.0, 0.6, -20.0), Vector3(0, 9.0, 0), 0.25, _stell.bind(7, 3, [0.6], "faellen")],
		["_stumpf", 0.42, P(12, 13.0, 1.4), Vector3(0, 2.2, 0), 0.0, _stell.bind(8, 3, [], "faellen")],
		["_haus", 0.42, Vector3(4.0, 0.6, -20.0), Vector3(0, 9.5, 0), 0.26, _stell.bind(8, 3, [], "stehen")],
		["_haus_n", 0.95, Vector3(-3.0, 0.6, -19.0), Vector3(0, 9.5, 0), 0.28, _stell.bind(8, 3, [], "stehen")],
		["_balkon", 0.42, P(28, 7.6, BALKON + 0.3), P(-20, 7.4, BALKON + 1.0), 0.0, _stell.bind(8, 3, [], "stehen")]]


func _stell(st: int, k: int, d: Array, e: String) -> void:
	setze_er(k, 0)
	main.prog["mf"] = {"s": st, "d": d, "e": e, "w": "Opa"}
	tier_st = d.map(func(x): return -1 if float(x) >= 1.0 else 0)
	stand_s = -1
	haus_auf = [1.0, 1.0, 1.0, 1.0]
	wahl_st = [1, 0, 1, 3.0]
	_baum_da()
	_wahl_text()
	main.draussen.wald.sturm = sturm_k()
	if st in [1, 3, 7]:
		blitz()
		blitz_t = 9.0
