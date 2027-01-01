extends Node
## Affen-Flohmarkt (ab Zone 6): drei Affen verkaufen, was sie so gefunden haben. Jeden Spieltag liegt etwas anderes auf dem Tisch.
## - Vier Plätze: zwei Kuriositäten (Teekanne, Gebiss, Taucherhelm ...) und zwei nützliche Kleinigkeiten.
## - Feilschen: eine Banane drauflegen, dann kostet das Stück die Hälfte. Die Affen feiern jede Banane.
## - Gekaufte Kuriositäten stehen im Kram-Regal daneben und machen Quatsch, wenn man sie anstupst. Alle 12: Affen-Fest.
## Daten: main.prog.floh {tag, waren [[art, k, verkauft, gefeilscht]], kram {k: Käufer}, fest}

const Figuren := preload("res://figuren.gd")
var main: Node
var fk: Node
var headless := DisplayServer.get_name() == "headless"

const AB_ZONE := 6
const PLATZ := AABB(Vector3(-2.7, 0.1, -2.9), Vector3(6.3, 3.0, 4.6))
const RINGE := [28.0, 32.0, 36.0, 41.0, 46.0, 52.0, 58.0, 64.0]
const GLB := "spass"
const STAND := Vector3(-0.8, 0, 0)
const REGAL := Vector3(2.3, 0, 0.5)
const KAUF_MAX := 6                 # so viele Käufe pro Spieler und Tag
## Kuriosität -> [Name, Preis-Faktor, was der Affe sagt, Klang, Tonhöhe]
const KRAM := {
	"teekanne": ["Teekanne ohne Tee", 6.0, "Da war Tee drin. Früher.", "pling", 0.8],
	"kuckucksuhr": ["Kuckucksuhr", 9.0, "Geht genau. Zweimal am Tag.", "huhu", 1.4],
	"gartenzwerg": ["Gartenzwerg Günter", 8.0, "Er beobachtet dich nachts.", "kicher", 0.8],
	"grammophon": ["Kratziges Grammophon", 12.0, "Spielt nur ein Lied. Rückwärts.", "ritsch", 1.2],
	"flaschenpost": ["Flaschenpost", 7.0, "Drin steht: Bitte Bananen schicken.", "pop", 0.7],
	"globus": ["Globus mit Beule", 10.0, "Die Beule ist ein neuer Kontinent.", "boing", 1.3],
	"taucherhelm": ["Taucherhelm", 14.0, "Super gegen Regen!", "platsch", 0.7],
	"rollschuh": ["Ein Rollschuh", 6.0, "Der zweite ist schneller weggerollt.", "ratter", 1.4],
	"regenschirm": ["Schirmchen", 7.0, "Für sehr kleine Regentage.", "wusch", 1.6],
	"gebiss": ["Aufziehgebiss", 11.0, "Es beißt nicht. Meistens.", "rassel", 1.5],
	"kaktus": ["Kaktus mit Hut", 9.0, "Er heißt Carlos. Nicht umarmen!", "quiek", 1.0],
	"nussknacker": ["Nussknacker", 10.0, "Knackt auch Kokosnüsse. Sagt er.", "knack", 1.0],
}
const NUTZ := {"keil": 3.0, "sandale": 3.0, "kokos": 2.0, "melone": 3.0, "harz": 4.0, "pilz": 3.0, "samen": 3.0, "stiefel": 0.5, "ente": 9.0}
const NUTZ_MESH := {"kokos": ["fruechte", "Kokos", 0.6], "melone": ["fruechte", "Melone", 0.55], "stiefel": ["items", "stiefel", 0.4], "sandale": ["items", "sandale", 0.4], "samen": ["berufe", "Setzling", 0.5]}
const RUFE := ["Alles gefunden! Fast alles.", "Heute billig, morgen auch!", "Banane drauf, halber Preis!", "Nicht anfassen! Doch, anfassen!", "Beste Ware vom Waldboden!",
	"Kauf zwei, trag zwei!", "Das war schon kaputt. Ehrlich!", "Nur echte Sachen! Echt gefunden!", "Wer guckt, muss lachen!", "Heute ohne Kratzer! Fast ohne.",
	"Der Hut war mal berühmt!", "Frisch aus dem Gebüsch!", "Das gehört niemandem. Glaube ich.", "Tauschen? Nur gegen Bananen!", "Einmal gebraucht, zweimal geliebt!",
	"Geld her! Ich meine: Guten Tag!", "Opa kauft hier auch ein!", "Ich habe das poliert. Mit Spucke!", "Der Preis ist krumm, wie die Banane!", "Oh, das wollte ich selbst behalten!",
	"Schnell, bevor der Besitzer kommt!", "Zwei Hände, zwei Einkäufe!", "Das quietscht, also lebt es noch!", "Wer lacht, zahlt genauso viel!", "Riecht komisch, sieht super aus!",
	"Mein Bruder sagt, das ist Kunst!", "Garantie bis zur nächsten Ecke!", "Passt in jede Hütte! Meistens.", "Alles muss raus! Ich auch!", "Das hier ist sehr alt. Seit gestern!",
	"Nimm es mit, sonst nimmt es dich mit!", "Die Ente ist nicht zu verkaufen!", "Kommt näher! Nicht so nah!", "Ich zähle bis drei. Eins, zwei, viele!"]
const RUF_TAKT := 20.0               # alle Rufe einmal durch dauert länger als zehn Minuten, vorher wiederholt sich keiner

var node: Node3D
var affen: Array = []
var tisch: Array = []               # je Platz {n, zettel}
var regal := {}                     # kram -> Node3D
var reiter_ := 0                   # Fenster: 0 Krimskrams, 1 Möbel, 2 Kleidung (Runde 215)
var sig := ""
var acc := 0.0
var jubel := 0.0
var ruf_reihe: Array = range(RUFE.size())


func offen() -> bool:
	return main.unlocked_zone >= AB_ZONE


func daten() -> Dictionary:
	return main.prog.get("floh", {})


func kram() -> Dictionary:
	return daten().get("kram", {})


func w_name(w: Array) -> String:
	return KRAM[w[1]][0] if w[0] == "kram" else main.ITEMS[w[1]].name


func preis(w: Array) -> float:
	var f: float = KRAM[w[1]][1] if w[0] == "kram" else NUTZ[w[1]]
	var p: float = fk.preis(f) * (0.5 if bool(w[3]) else 1.0)
	return p if w[0] == "kram" else maxf(p, main.kauf_preis(w[1], 1, 0.0))


# ---------------------------------------------------------------- Host

## Neue Ware: zwei Kuriositäten (erst die, die im Regal noch fehlen), zwei nützliche Sachen
func neue_waren(tag: int) -> void:
	var d := daten().duplicate(true)
	var fehlt: Array = KRAM.keys().filter(func(k): return not d.get("kram", {}).has(k))
	fehlt.shuffle()
	var nutz: Array = NUTZ.keys()
	nutz.shuffle()
	var waren := []
	for k in fehlt.slice(0, 2):
		waren.append(["kram", k, false, false])
	while waren.size() < 4:
		waren.append(["item", nutz.pop_back(), false, false])
	d.merge({"tag": tag, "waren": waren, "kram": d.get("kram", {})}, true)
	main.prog["floh"] = d


func kaufen(s: int, i: int) -> bool:
	var ws: Array = daten().get("waren", [])
	if i < 0 or i >= ws.size() or bool(ws[i][2]):
		return false
	var w: Array = ws[i]
	if not fk.heute_frei(s, "floh", KAUF_MAX):
		main._tell(s, "Die Affen: \"Du hast heute schon genug! Lass den anderen auch was.\"")
		return false
	var p := preis(w)
	if main.money < p:
		main._tell(s, "Die Affen: \"Das kostet %s. Bananen nehmen wir auch!\"" % main.fmt(p))
		return false
	main.money -= p
	fk.heute_plus(s, "floh")
	w[2] = true
	if w[0] == "kram":
		main.prog.floh.kram[w[1]] = main._pname(s)
		if kram().size() >= KRAM.size() and not bool(daten().get("fest", false)):
			main.prog.floh["fest"] = true
			for pl in main.players_node.get_children():
				main._give(int(str(pl.name)), "gold", 1)
			main._send_team(0, "Das Trödelregal ist voll! Die Affen feiern euch und schenken jedem eine Goldene Frucht.")
		else:
			main._send_team(0, "%s hat gekauft: %s. Steht jetzt im Trödelregal (%d von %d)." % [main._pname(s), w_name(w), kram().size(), KRAM.size()])
	else:
		main._give(s, w[1], 1)
		main._send_team(0, "")
	return true


@rpc("any_peer", "call_local", "reliable")
func req_kauf(i: int) -> void:
	if not multiplayer.is_server() or not offen():
		return
	var s: int = main._sender()
	if fk.steht_bei(s, node, 8.0) and kaufen(s, i):
		kauf_fx.rpc(s, i)


@rpc("any_peer", "call_local", "reliable")
func req_feilschen(i: int) -> void:
	if not multiplayer.is_server() or not offen():
		return
	var s: int = main._sender()
	var ws: Array = daten().get("waren", [])
	if i < 0 or i >= ws.size() or bool(ws[i][2]) or bool(ws[i][3]) or not fk.steht_bei(s, node, 8.0):
		return
	if main.hat(s, "banane") < 1:
		main._tell(s, "Die Affen: \"Ohne Banane kein Feilschen!\"")
		return
	main.nimm(s, "banane", 1)
	main._send_inv(s)
	ws[i][3] = true
	main.sync_prog.rpc(main.prog)
	banane_fx.rpc(s, i)


@rpc("any_peer", "call_local", "reliable")
func req_stups(k: String) -> void:
	if multiplayer.is_server() and kram().has(k) and fk.steht_bei(main._sender(), node, 8.0):
		stups_fx.rpc(k)


# ---------------------------------------------------------------- Effekte

func _platz_pos(i: int) -> Vector3:
	return STAND + Vector3(1.05 - i * 0.7, 0.86, -0.15)


@rpc("authority", "call_local", "reliable")
func kauf_fx(peer: int, i: int) -> void:
	if headless or node == null:
		return
	var von: Vector3 = node.global_transform * _platz_pos(i)
	main.play_sfx("geldregen", von, 2.0)
	main.play_sfx("kicher", von + Vector3(0, 0.6, 0), -4.0)
	jubel = 2.0
	_affe_sagt(i % 3, ["Verkauft! Kein Umtausch!", "Hihi, wieder einer weg!", "Gute Wahl. Schlechter Geschmack."].pick_random())
	var w: Array = daten().get("waren", [[], [], [], []])[i]
	if w.size() > 1 and w[0] == "item":
		var p = main._player(peer)
		if p:
			_fliegen(w, von, p.global_position + Vector3(0, 1.2, 0))
	main.overlay_auffrischen()


@rpc("authority", "call_local", "reliable")
func banane_fx(peer: int, i: int) -> void:
	if headless or node == null:
		return
	var p = main._player(peer)
	var ziel: Vector3 = (affen[i % 3].n as Node3D).global_position + Vector3(0, 1.4, 0)
	if p:
		var b: MeshInstance3D = fk.teil(main, "fruechte", "Banane", p.global_position + Vector3(0, 1.4, 0), 0.0, 0.6)
		var von := b.global_position
		var tw := b.create_tween()
		tw.tween_method(func(t: float):
			b.global_position = von.lerp(ziel, t) + Vector3(0, sin(t * PI) * 0.7, 0)
			b.rotation.x = t * 9.0, 0.0, 1.0, 0.5)
		tw.tween_callback(b.queue_free)
	main.play_sfx("kicher", ziel, -1.0, 1.1)
	jubel = 2.5
	_affe_sagt(i % 3, "Banane! Halber Preis, Freund!")
	main.overlay_auffrischen()


@rpc("authority", "call_local", "reliable")
func stups_fx(k: String) -> void:
	if headless or not regal.has(k):
		return
	var n: Node3D = regal[k]
	main.play_sfx(KRAM[k][3], n.global_position, -1.0, KRAM[k][4])
	var tw := n.create_tween()
	for w in [0.35, -0.3, 0.2, -0.1, 0.0]:
		tw.tween_property(n, "rotation:z", w, 0.09)
	tw.parallel().tween_property(n, "scale", Vector3.ONE * 1.25, 0.1)
	tw.tween_property(n, "scale", Vector3.ONE, 0.2)
	main.float_text(n.global_position + Vector3(0, 0.6, 0), KRAM[k][2], Color(1, 0.92, 0.7), 34)


func _fliegen(w: Array, von: Vector3, nach: Vector3) -> void:
	var n := _ware_bauen(main, w)
	n.global_position = von
	var tw := n.create_tween()
	tw.tween_method(func(t: float): n.global_position = von.lerp(nach, t) + Vector3(0, sin(t * PI) * 0.6, 0), 0.0, 1.0, 0.5)
	tw.tween_callback(n.queue_free)


func _affe_sagt(i: int, t: String) -> void:
	affen[i].blase.text = t
	affen[i].ruf = 4.0


# ---------------------------------------------------------------- Bauen

func bauen() -> void:
	ruf_reihe.shuffle()
	node = Node3D.new()
	node.name = "Flohmarkt"
	main.add_child(node)
	fk.teil(node, "handel", "FlohStand", STAND)  # Update 149: art/handel.py
	fk.teil(node, "handel", "KramRegal", REGAL)
	fk.schild(node, "TRÖDELREGAL", REGAL + Vector3(0, 2.53, -0.16), 30, Color(0.3, 0.17, 0.07))
	fk.schild(node, "AFFENFLOHMARKT", STAND + Vector3(0, 0.24, -0.76), 32, Color(0.3, 0.17, 0.07))
	for i in 3:
		var a := Figuren.bauen(main, node, "affe", STAND + Vector3(0.95 - i * 0.95, 0, 0.62 if i != 1 else 0.56), 0.0, 0, ["Hut_saeger", "Hut_pflanzer", ""][i])
		a["blase"] = fk.blase(a.n, 2.0)
		a["ruf"] = 0.0
		affen.append(a)
	for i in 4:
		var n := Node3D.new()
		n.position = _platz_pos(i)
		node.add_child(n)
		var z: Label3D = fk.schild(node, "", _platz_pos(i) + Vector3(0, -0.09, -0.4), 22, Color(0.25, 0.13, 0.05))
		tisch.append({"n": n, "zettel": z})
	fk.kollision(node, [[Vector3(3.1, 1.0, 1.1), STAND + Vector3(0, 0.5, 0)], [Vector3(3.0, 1.3, 0.6), STAND + Vector3(0, 0.65, 0.65)], [Vector3(2.1, 2.4, 0.4), REGAL + Vector3(0, 1.2, 0)]])
	fk.verstecken(self)


func _ware_bauen(parent: Node3D, w: Array) -> Node3D:
	if w[0] == "kram":
		return fk.teil(parent, GLB, "Kram_" + str(w[1]), Vector3.ZERO)
	if NUTZ_MESH.has(w[1]):
		var m: Array = NUTZ_MESH[w[1]]
		return fk.teil(parent, m[0], m[1], Vector3.ZERO, 0.0, m[2])
	var h := Node3D.new()  # sonst: offenes Kistchen mit etwas Farbigem drin
	parent.add_child(h)
	fk.kiste(h, Vector3(0.32, 0.14, 0.26), Vector3(0, 0.07, 0), Color(0.6, 0.4, 0.23))
	for i in 3:
		fk.kiste(h, Vector3(0.09, 0.08, 0.1), Vector3(-0.09 + i * 0.09, 0.17, 0.03 * (i % 2)), main.ITEMS[w[1]].color, Vector3(0, i, 0))
	return h


func _auslage() -> void:
	for i in 4:
		var t: Dictionary = tisch[i]
		for c in (t.n as Node3D).get_children():
			c.queue_free()
		(t.zettel as Label3D).text = ""
		var ws: Array = daten().get("waren", [])
		if i >= ws.size():
			continue
		if bool(ws[i][2]):
			(t.zettel as Label3D).text = "weg!"
			continue
		_ware_bauen(t.n, ws[i])
		(t.zettel as Label3D).text = main.fmt(preis(ws[i]))
	var j := 0
	for k in KRAM:
		if kram().has(k) and not regal.has(k):
			var kn: Node3D = fk.teil(node, GLB, "Kram_" + k, _regal_pos(j))
			regal[k] = kn
			kn.scale = Vector3.ONE * 0.05
			kn.create_tween().tween_property(kn, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		elif not kram().has(k) and regal.has(k):
			regal[k].queue_free()
			regal.erase(k)
		j += 1


func _regal_pos(j: int) -> Vector3:
	return REGAL + Vector3(0.69 - (j % 4) * 0.46, [1.565, 0.945, 0.325][j / 4], -0.02)


func _process(delta: float) -> void:
	if node == null or not main.in_game:
		return
	fk.setzen(self, 16.2)
	acc += delta
	if acc > 0.5:
		acc = 0.0
		if multiplayer.is_server() and not main.prog.is_empty():
			var tag: int = main.draussen.klima.tage()
			if int(daten().get("tag", -1)) != tag:
				neue_waren(tag)
				main.sync_prog.rpc(main.prog)
		if not headless and node.visible:
			var s := str(daten().get("waren", [])) + str(kram().size()) + str(main.unlocked_zone)
			if s != sig:
				sig = s
				_auslage()
	if headless or not node.visible or not fk.nah(node, 45.0):
		return
	var t := Time.get_ticks_msec() * 0.001
	jubel = maxf(0.0, jubel - delta)
	for i in 3:
		var a: Dictionary = affen[i]
		var tt := t + i * 1.7
		var h := absf(sin(tt * 9.0)) * 0.16 if jubel > 0.0 else 0.0
		(a.k as Node3D).position.y = h
		(a.kopf as Node3D).rotation.y = sin(tt * 0.8) * 0.45
		(a.arm_l as Node3D).rotation.x = 2.8 + sin(tt * 14.0) * 0.3 if jubel > 0.0 else 0.35 + sin(tt * 1.6) * 0.15
		(a.arm_r as Node3D).rotation.x = 2.8 - sin(tt * 14.0) * 0.3 if jubel > 0.0 else (1.7 + sin(tt * 5.0) * 0.5 if fmod(tt, 6.0) < 1.6 else 0.35 - sin(tt * 1.6) * 0.15)
		if a.ruf <= 0.0 and i == int(t / RUF_TAKT) % 3 and fmod(t, RUF_TAKT) < delta and fk.nah(node, 12.0) and offen():
			_affe_sagt(i, RUFE[ruf_reihe[int(t / RUF_TAKT) % RUFE.size()]])
			main.play_sfx("kicher", (a.n as Node3D).global_position + Vector3(0, 1.3, 0), -9.0, 1.2)
		a.ruf = maxf(0.0, float(a.ruf) - delta)
		(a.blase as Label3D).visible = float(a.ruf) > 0.0


# ---------------------------------------------------------------- Ziel, Fenster

func target(_pos: Vector3) -> Array:
	if node == null or not node.visible:
		return []
	for k in regal:
		if fk.schaut((regal[k] as Node3D).global_position + Vector3(0, 0.18, 0), 3.2, 0.985):
			return ["kram", k]
	if fk.schaut(node.global_transform * (STAND + Vector3(0, 1.1, 0)), 4.6, 0.86) or fk.schaut(node.global_transform * (REGAL + Vector3(0, 1.3, 0)), 4.0, 0.9):
		return ["stand"]
	return []


func prompt(t: Array) -> String:
	if t[0] == "kram":
		return "[E] %s anstupsen (von %s)" % [KRAM[t[1]][0], kram().get(t[1], "?")]
	return "[E] Affenflohmarkt: was gibt es heute?" if offen() else "Affenflohmarkt: ab Zone %d" % AB_ZONE


func use(t: Array) -> void:
	if t[0] == "kram":
		req_stups.rpc_id(1, t[1])
	elif offen():
		fk.oeffnen(self)


func fill() -> void:
	var g: Node = main.guistil
	var body: VBoxContainer = main.overlay_body
	main.overlay_title.text = "AFFENFLOHMARKT"
	g.reiter(body, ["Krimskrams", "Fürs Haus", "Lustige Kleidung"], reiter_, func(i):
		reiter_ = i
		main._fill_overlay())
	if reiter_ == 1:
		if main.haus.stufe(fk.ich()) < 2:
			g.hinweis(body, "Dafür brauchst du erst eine Hütte. Bring Stämme zu deinem Bauplatz!")
		fk.einrichten.laden(body)
		return
	if reiter_ == 2:
		main.look.fenster.laden(body)
		return
	var rest: int = maxi(0, KAUF_MAX - fk.heute_n(main._my_id(), "floh"))
	var ws: Array = daten().get("waren", [])
	for i in ws.size():
		var w: Array = ws[i]
		var kram_da: bool = w[0] == "kram"
		var ii: int = i
		var t := "\"%s\"" % KRAM[w[1]][2] if kram_da else (str(main.ITEMS[w[1]].use) if str(main.ITEMS[w[1]].use) != "" else "Kann man immer brauchen.")
		if kram_da:
			t += "\n[b]Fürs Trödelregal[/b]"
		var kn := []
		if w[2]:
			t += "\n[color=#9a3b1e][b]Schon verkauft[/b][/color]"
		else:
			kn.append(["Kaufen", rest > 0, func(): req_kauf.rpc_id(1, ii), preis(w)])
			if w[3]:
				t += "\n[color=#2f7a1f][b]Halber Preis![/b][/color]"
			else:
				kn.append(["Feilschen: 1 Banane", main.hat(main._my_id(), "banane") > 0, func(): req_feilschen.rpc_id(1, ii)])
		g.kachel(body, ("kram_" if kram_da else "item_") + str(w[1]), main.guistil.GOLD, w_name(w), t, kn, "card_off" if w[2] else ("card_max" if kram_da else "card"), -1, true)
	var k: PanelContainer = g.kachel(body, "kram_globus", main.guistil.GOLD, "Dein Trödelregal", "Heute darfst du noch %d Sachen kaufen." % rest, [])
	g.balken(g.spalte(k), kram().size(), KRAM.size(), "%d / %d" % [kram().size(), KRAM.size()])


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	if RUFE.size() * RUF_TAKT < 620.0:
		f.append("flohmarkt: Rufe wiederholen sich in zehn Minuten")
	var alt = main.prog.get("floh")
	var alt_l = main.prog.get("tag_limit")
	var geld: float = main.money
	var inv: Dictionary = main.inv.get(1, {}).duplicate()
	main.prog.erase("floh")
	main.prog.erase("tag_limit")
	main.money = fk.preis(1000.0)
	for k in NUTZ:
		if not main.ITEMS.has(k):
			f.append("floh ware " + k)
	neue_waren(1)
	var ws: Array = daten().waren
	if ws.size() != 4 or ws[0][0] != "kram" or ws[2][0] != "item":
		f.append("floh waren %s" % str(ws))
	var p0 := preis(ws[0])
	ws[0][3] = true
	if absf(preis(ws[0]) - p0 * 0.5) > 0.001:
		f.append("floh feilschen")
	var m0: float = main.money
	if not kaufen(1, 0) or kaufen(1, 0) or absf(m0 - main.money - p0 * 0.5) > 0.01 or kram().size() != 1:
		f.append("floh kauf %s" % str(kram()))
	var k1: String = ws[0][1]
	neue_waren(2)
	if daten().waren.any(func(w): return w[1] == k1) or kram().size() != 1:
		f.append("floh doppelt")
	for i in KAUF_MAX:
		fk.heute_plus(1, "floh")
	if kaufen(1, 1):
		f.append("floh grenze")
	main.money = geld
	main.inv[1] = inv
	for z in [["floh", alt], ["tag_limit", alt_l]]:
		if z[1] == null:
			main.prog.erase(z[0])
		else:
			main.prog[z[0]] = z[1]
	return f


func innen_check() -> Array:
	return []


func posen() -> void:
	main.shot_posen.append(["floh_kleider", func():   # Runde 215: alle vierzehn lustigen Stücke an sechs Figuren
		var B = preload("res://figurbau.gd")
		var an := [{"ob": 9, "sc": 8, "ho": 1}, {"ob": 10, "ho": 9, "sc": 10, "kb": 90}, {"ob": 11, "ho": 8, "ks": 100}, {"ob": 2, "ja": 8, "sc": 9, "ho": 1, "kb": 100}, {"ob": 0, "hl": 7, "um": 6, "bs": 0}, {"ob": 1, "hl": 6, "um": 8, "ho": 2}, {"ob": 4, "um": 7, "sc": 8}]
		main.day_time = 0.45
		var t: Transform3D = main.local_player.global_transform
		main.local_player.position = Vector3(0, main.local_player.position.y, 262)
		for i in an.size() * 2:
			var a: Dictionary = an[i % an.size()]
			if i >= an.size() and not a.has("um"):
				continue
			var f: Dictionary = B.bauen(main, main, B.mit_skin(main, a, i % 4), Vector3(-3.6 + (i % an.size()) * 1.2, main.local_player.position.y, 258.0 if i < an.size() else 256.6), PI if i < an.size() else 0.0)
			f.arm_l.rotation.x = 0.3
		main._pose(Vector3(0, main.local_player.position.y, 262.6), Vector3(0, main.local_player.position.y + 1.0, 258), -0.12)
		await get_tree().create_timer(1.5).timeout])
	main.shot_posen.append(["floh_moebel", func():
		main.prog["haus"] = {fk.ich(): {"st": 3, "holz": 20.0, "m": {"donut": 1, "frosch": 1}, "p": {}}}
		main.prog["hausplatz"] = [fk.ich()]
		main.money = 1e6
		reiter_ = 1
		fk.oeffnen(self)
		await get_tree().create_timer(0.8).timeout])
	main.shot_posen.append(["floh_kleidung", func():
		reiter_ = 2
		main._fill_overlay()
		await get_tree().create_timer(0.8).timeout
		reiter_ = 0])
	var ma = main
	var n: Node3D = node
	ma.shot_posen.append(["floh", func():
		ma.day_time = 0.5
		var kr := {}
		for k in KRAM.keys().slice(0, 9):
			kr[k] = "Adrian"
		ma.prog.floh["kram"] = kr
		ma._pose(n.global_transform * Vector3(0.9, 0.4, -5.4), n.global_transform * Vector3(0.4, 1.2, 0), 0.0)
		await get_tree().create_timer(1.2).timeout])
	ma.shot_posen.append(["floh_nah", func():
		_affe_sagt(1, "Banane drauf, halber Preis!")
		jubel = 3.0
		ma._pose(n.global_transform * Vector3(-0.8, 0.1, -2.6), n.global_transform * Vector3(-0.8, 1.1, 0), -0.12)])
	ma.shot_posen.append(["floh_regal", func():
		ma._pose(n.global_transform * Vector3(2.2, 0.0, -2.1), n.global_transform * Vector3(2.3, 1.2, 0.5), -0.1)])
	ma.shot_posen.append(["floh_fenster", func():
		ma._pose(n.global_transform * Vector3(0.9, 0.4, -5.4), n.global_transform * Vector3(0.4, 1.2, 0), 0.0)
		fk.zeig_fenster(self)])
