extends "res://ort7.gd"
## Papiermühle mit Kartograf (ab Zone 5).
## Mühle: [E] am Hebel kippt bis zu 10 Stämme in den Trog (aus dem Rucksack, sonst Holzlager). Stampfer hämmern, die
##   Trommel trocknet, je Stamm entstehen 2 Blatt (mit Harz-Leim aus der Harz-Küche 4). Der Stapel auf dem Tisch wächst.
## Kartograf Kuno zeichnet aus Papier Karten: verborgene Orte und Baumriesen stehen dann auf der Weltkarte ([M]).
## Papier braucht auch die Dschungel-Zeitung (zeitung.gd).
## Daten: main.prog.papier {brei, blatt, leim (Unixzeit), malt {a, bis}}, main.prog.karten [{a, z oder i}]

const TAKT := 4.0
const TROG_MAX := 30
const BLATT_MAX := 80
const JE_STAMM := 2
const MAL_SEK := 8.0
const HEBEL := Vector3(2.9, 0.95, -1.2)
const PULT := Vector3(-2.35, 1.1, -0.55)
## Art -> [Name, Papier, Erklärung, Bild]
const KARTEN := {
	"licht": ["Lichtungs-Karte", 10, "Zeigt eine geheime Lichtung, die ihr noch nicht gefunden habt.", "x_lichtung"],
	"truhe": ["Truhen-Karte", 12, "Zeigt eine Puzzle-Truhe: drin sind Geld, 1 Juwel und 3 Harz.", "wk_puzzletruhe"],
	"riese": ["Baumriesen-Karte", 6, "Zeigt die 3 dicksten Bäume eurer besten Zone. Viel Holz und gut für den Rekord.", "ent"],
	"ente": ["Enten-Karte", 8, "Zeigt das Versteck einer Gummi-Ente.", "item_ente"],
}

var stampfer: Array = []
var trommel: Node3D
var rad: Node3D
var hebel: Node3D
var stapel: Node3D
var nass: Array = []
var globus: Node3D
var feder: Node3D
var tick := 0.0
var schlag := -1


func _init() -> void:
	ab = 5
	titel = "Papiermühle"
	neu_text = "Aus Holz wird Papier. Kuno zeichnet daraus Karten für die Weltkarte."
	icon = "item_karte"
	PLATZ = AABB(Vector3(-4.0, 0.1, -2.6), Vector3(8.7, 4.3, 5.0))


func d() -> Dictionary:
	return main.prog.get("papier", {})


func blatt() -> int:
	return int(d().get("blatt", 0))


func brei() -> int:
	return int(d().get("brei", 0))


func leim() -> bool:
	return float(d().get("leim", 0.0)) > jetzt()


func _ort() -> void:
	teil("Papiermuehle").mesh = main.glb_mesh("res://models/werkviertel.glb", "Papiermuehle")  # Update 149
	schild("PAPIERMÜHLE", Vector3(2.2, 2.62, -1.925), 36)
	schild("KARTOGRAF", Vector3(-2.35, 2.62, -1.925), 36)
	for i in 3:
		stampfer.append(teil("Stampfer", Vector3(1.95 + i * 0.45, 0.66, 0.6)))
	laterne(Vector3(-0.9, 2.5, -0.2), 7.0)
	trommel = teil("PapierTrommel", Vector3(-0.1, 1.4, 0.85))
	rad = teil("MuehlRad", Vector3(3.95, 1.35, 0.5))
	hebel = teil("Hebel", HEBEL)
	stapel = teil("PapierBlatt", Vector3(-0.1, 0.9, -0.6))
	for i in 7:
		nass.append(teil("PapierNass", Vector3(-0.8 + i * 0.6, 2.3, -1.45)))
	globus = teil("Globus", Vector3(-1.55, 1.15, 1.2))
	mensch("Helfer5", Vector3(-2.35, 0.14, 0.35), PI)
	feder = teil("Feder", PULT)
	fk.kollision(node, [[Vector3(7.2, 0.14, 3.8), Vector3(0, 0.07, 0)], [Vector3(7.0, 2.8, 0.3), Vector3(0, 1.4, 1.75)], [Vector3(1.9, 1.9, 0.8), Vector3(2.4, 1.05, 0.6)], [Vector3(1.8, 1.7, 1.2), Vector3(-0.1, 0.9, 0.85)],
		[Vector3(1.3, 0.9, 0.8), Vector3(-0.1, 0.5, -0.6)], [Vector3(1.0, 0.9, 1.0), Vector3(1.05, 0.5, -0.55)], [Vector3(1.35, 1.1, 1.0), Vector3(-2.35, 0.6, -0.55)], [Vector3(0.4, 1.0, 0.4), Vector3(2.9, 0.6, -1.2)], [Vector3(0.7, 1.2, 0.7), Vector3(-3.05, 0.7, 1.05)],
		[Vector3(0.26, 2.6, 0.26), Vector3(-3.4, 1.4, -1.7)], [Vector3(0.26, 2.6, 0.26), Vector3(-1.25, 1.4, -1.7)], [Vector3(0.26, 2.6, 0.26), Vector3(1.1, 1.4, -1.7)], [Vector3(0.26, 2.6, 0.26), Vector3(3.4, 1.4, -1.7)], [Vector3(0.4, 1.9, 1.9), Vector3(3.95, 1.35, 0.5)]])


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_holz() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	if not da(s):
		return
	var p := daten("papier")
	var frei := mini(10, TROG_MAX - brei())
	if frei <= 0:
		main._tell(s, "Der Trog ist voll. Die Stampfer arbeiten schon!")
		return
	var n := holz_nehmen(s, frei)
	if n <= 0:
		main._tell(s, "Du trägst kein Holz und das Holzlager ist leer.")
		return
	p["brei"] = brei() + n
	main._send_team(0, "")
	hebel_fx.rpc()


@rpc("authority", "call_local", "reliable")
func hebel_fx() -> void:
	if headless or node == null:
		return
	var tw := create_tween()
	tw.tween_property(hebel, "rotation:z", 1.0, 0.25)
	tw.tween_property(hebel, "rotation:z", -0.4, 0.5).set_trans(Tween.TRANS_BACK)
	main.play_sfx("rumpel", welt(Vector3(2.4, 0.8, 0.6)), -4.0)
	main.chips(welt(Vector3(2.4, 1.0, 0.6)), Color(0.7, 0.48, 0.28), 16)


func nehmen(n: int) -> bool:  # Host: Papier verbrauchen (Karten, Zeitung)
	if blatt() < n:
		return false
	daten("papier")["blatt"] = blatt() - n
	return true


## ein Takt der Mühle: 1 Stamm wird Papier
func mahlen() -> void:
	var p := daten("papier")
	p["brei"] = brei() - 1
	p["blatt"] = mini(BLATT_MAX, blatt() + JE_STAMM * (2 if leim() else 1))


@rpc("authority", "call_remote", "unreliable_ordered")
func stand(b: int, bl: int) -> void:
	var p := daten("papier")
	p["brei"] = b
	p["blatt"] = bl


func _host(delta: float) -> void:
	tick -= delta
	if tick <= 0.0:
		tick = TAKT
		if brei() > 0 and blatt() < BLATT_MAX:
			mahlen()
			stand.rpc(brei(), blatt())
	var malt: Dictionary = d().get("malt", {})
	if not malt.is_empty() and jetzt() > float(malt.get("bis", 0.0)):
		var a := str(malt.get("a", ""))
		main.prog.papier["malt"] = {}
		var neu := finden(a)
		var l: Array = main.prog.get("karten", [])
		l = l.filter(func(k): return str(k.a) != "riese" or main.t_state[int(k.n)] == 0)  # Gefälltes braucht keine Marke mehr
		l.append_array(neu)
		main.prog["karten"] = l
		if not neu.is_empty():
			main._send_team(0, "Kuno hat eine %s gezeichnet. Drück [M]: die Stelle ist mit einem roten Kreuz markiert." % KARTEN[a][0])
			karte_fx.rpc()
		else:
			main.sync_prog.rpc(main.prog)


@rpc("authority", "call_local", "reliable")
func karte_fx() -> void:
	if headless or node == null:
		return
	main.play_sfx("raschel", welt(PULT), 0.0)
	main.confetti_at(welt(PULT) + Vector3(0, 0.6, 0))
	sagen("Fertig! Schaut auf die Weltkarte.")


@rpc("any_peer", "call_local", "reliable")
func req_karte(a: String) -> void:
	if not multiplayer.is_server() or not KARTEN.has(a):
		return
	var s: int = main._sender()
	if not da(s):
		return
	if not d().get("malt", {}).is_empty():
		main._tell(s, "Kuno: \"Moment, ich zeichne noch!\"")
		return
	if finden(a).is_empty():
		main._tell(s, "Kuno: \"Da gibt es gerade nichts Neues zu zeichnen.\"")
		return
	if not nehmen(int(KARTEN[a][1])):
		main._tell(s, "Kuno: \"Dafür brauche ich %d Blatt Papier. Wirf vorne Holz in die Mühle!\"" % int(KARTEN[a][1]))
		return
	daten("papier")["malt"] = {"a": a, "bis": jetzt() + MAL_SEK}
	main.sync_prog.rpc(main.prog)


## Was käme als Nächstes auf diese Karte? [] = nichts mehr
func finden(a: String) -> Array:
	var schon := {}
	for k in main.prog.get("karten", []):
		schon["%s%d" % [k.a, int(k.n)]] = true
	match a:
		"licht":
			for z in range(2, int(main.unlocked_zone) + 1):
				if not main.lichtung_found(z) and not schon.has("licht%d" % z):
					return [{"a": a, "n": z}]
		"truhe":
			for z in main.werkstatt.PUZ_ZONES:
				if z <= main.unlocked_zone and not _truhe_auf(z) and not schon.has("truhe%d" % z):
					return [{"a": a, "n": z}]
		"ente":
			var gef: Array = main.leben.enten_found()
			for i in main.leben.enten.size():
				if not _drin(gef, i) and not schon.has("ente%d" % i) and main.zone_at(main.leben.enten[i].global_position) <= main.unlocked_zone:
					return [{"a": a, "n": i}]
		"riese":
			var best: Array = []  # [Dicke, Index], die 3 dicksten stehenden Bäume der besten Zone
			for i in main.t_pos.size():
				if main.t_zone[i] != main.unlocked_zone or main.t_state[i] != 0 or main.t_size[i] < 2 or schon.has("riese%d" % i):
					continue
				var h: float = main.tree_h(i)
				if best.size() < 3 or h > float(best[2][0]):
					best.append([h, i])
					best.sort_custom(func(x, y): return x[0] > y[0])
					best = best.slice(0, 3)
			return best.map(func(b): return {"a": a, "n": b[1]})
	return []


static func _drin(l: Array, i: int) -> bool:  # nach dem Laden sind Zahlen Kommazahlen
	for x in l:
		if int(x) == i:
			return true
	return false


func _truhe_auf(z: int) -> bool:
	return _drin(main.prog.get("puzzle", []), z)


## Für die Weltkarte (karte.gd): noch offene Marken als [Weltpunkt, Text]
func marken() -> Array:
	var out := []
	for k in main.prog.get("karten", []):
		var n := int(k.n)
		match str(k.a):
			"licht":
				if not main.lichtung_found(n):
					out.append([main.lichtung_pos(n), "Geheime Lichtung"])
			"truhe":
				if not _truhe_auf(n):
					out.append([main.werkstatt.puz_pos(n), "Puzzle-Truhe"])
			"ente":
				if n < main.leben.enten.size() and not _drin(main.leben.enten_found(), n):
					out.append([main.leben.enten[n].global_position, "Gummi-Ente"])
			"riese":
				if n < main.t_pos.size() and main.t_state[n] == 0:
					out.append([main.tree_pos(n), "Baumriese (%d m)" % int(main.tree_h(n))])
	return out


# ---------------------------------------------------------------- Bewegung

func _nah(delta: float) -> void:
	var laeuft := brei() > 0 and blatt() < BLATT_MAX
	var zt := t()
	if laeuft:
		trommel.rotation.x += delta * 1.6
		rad.rotation.x += delta * 0.9
		for i in 3:
			var ph := fmod(zt * 0.9 + i / 3.0, 1.0)
			stampfer[i].position.y = 0.66 + (0.55 * ph / 0.8 if ph < 0.8 else 0.55 * (1.0 - (ph - 0.8) / 0.2))
		var s := int(floor(zt * 2.7))
		if s != schlag:
			schlag = s
			main.play_sfx("klopf", welt(Vector3(2.4, 0.8, 0.6)), -13.0, 0.7)
	for i in nass.size():
		nass[i].visible = i < (7 if laeuft else 3)
		nass[i].rotation.x = sin(zt * 1.7 + i * 0.8) * 0.13
	stapel.visible = blatt() > 0
	stapel.scale.y = maxf(1.0, blatt() * 0.6)
	var malt: bool = not d().get("malt", {}).is_empty()
	globus.rotation.y += delta * (2.5 if malt else 0.25)
	var f := 5.0 if malt else 0.7
	feder.position = PULT + Vector3(sin(zt * f) * 0.32, 0.02 + absf(sin(zt * f * 2.0)) * 0.03, cos(zt * f * 0.7) * 0.1)
	feder.rotation = Vector3(0.3, 0, sin(zt * f) * 0.3)
	(figur.k as Node3D).rotation.x = -0.1 + sin(zt * f) * 0.03
	if malt and fmod(zt, 0.7) < delta:
		main.play_sfx("ritsch", welt(PULT), -16.0, 1.6)
	var z := _ziel()
	if z == "hebel":
		fk.karte(welt(Vector3(2.0, 2.2, -1.2)), icon, "[b]Papiermühle[/b]\nIm Trog: [b]%d[/b] Stämme  ·  Papier: [b]%d[/b] / %d\n1 Stamm = %d Blatt%s\n[color=#6b4a1e]Papier braucht Kuno für Karten und Tina für die Zeitung.[/color]" % [brei(), blatt(), BLATT_MAX, JE_STAMM * (2 if leim() else 1), "  [b](Harz-Leim: doppelt!)[/b]" if leim() else ""])
	elif z == "kuno":
		fk.karte(welt(Vector3(-3.4, 2.2, -0.8)), icon, "[b]Kartograf Kuno[/b]\n%s\nPapier: [b]%d[/b]  ·  Offene Marken auf der Karte: [b]%d[/b]" % ["[b]Er zeichnet gerade ...[/b]" if malt else "Zeichnet verborgene Orte auf eure Weltkarte.", blatt(), marken().size()])


func _ziel() -> String:
	if node == null:
		return ""
	if fk.schaut(welt(HEBEL + Vector3(0, 0.4, 0)), 3.6, 0.88):
		return "hebel"
	if fk.schaut(welt(PULT + Vector3(0, 0.1, 0.4)), 4.2, 0.85):
		return "kuno"
	return ""


func target(_pos: Vector3) -> Array:
	var z := _ziel()
	return [z] if z != "" else []


func prompt(tt: Array) -> String:
	return "[E] Holz in die Mühle werfen" if tt[0] == "hebel" else "[E] Karten ansehen"


func use(tt: Array) -> void:
	if tt[0] == "hebel":
		req_holz.rpc_id(1)
	else:
		auf()


func fuellen() -> void:
	kopf("KARTOGRAF KUNO", "item_karte", "Kuno zeichnet geheime Orte auf eure Weltkarte.")
	var malt: bool = not d().get("malt", {}).is_empty()
	main.guistil.kachel(main.overlay_body, "auftrag", Color(0.95, 0.75, 0.45), "Er zeichnet gerade ..." if malt else "Ihr habt %d Blatt Papier" % blatt(), "Papier macht die Papiermühle.", [], "card_max")
	var ra: GridContainer = main.guistil.raster(main.overlay_body)
	for a in KARTEN:
		var k: Array = KARTEN[a]
		var gibt: bool = a == "riese" or not finden(a).is_empty()  # Riesen gibt es immer (und die Suche ist lang)
		main.guistil.kachel(ra, k[3], Color(0.95, 0.75, 0.45), k[0], str(k[2]) if gibt else "Schon alles gezeichnet.",
			[["Zeichnen: %d Blatt" % k[1], blatt() >= int(k[1]) and not malt, func(): req_karte.rpc_id(1, a)]] if gibt else [], "card" if gibt else "card_off")


func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("papier", null)
	var kalt = main.prog.get("karten", null)
	var zalt: int = main.unlocked_zone
	main.unlocked_zone = 5
	main.prog["papier"] = {"brei": 2, "blatt": 0, "leim": 0.0}
	main.prog["karten"] = []
	mahlen()
	main.prog.papier["leim"] = jetzt() + 50.0
	mahlen()
	if brei() != 0 or blatt() != JE_STAMM * 3:
		f.append("papier mahlen %d %d" % [brei(), blatt()])
	if nehmen(99) or not nehmen(6) or blatt() != 0:
		f.append("papier nehmen")
	var r := finden("riese")
	if r.size() != 3 or main.t_zone[int(r[0].n)] != 5:
		f.append("papier riesen %s" % str(r))
	main.prog.karten.append_array(r)
	if marken().size() != 3 or finden("riese").any(func(x): return x in r):
		f.append("papier marken %d" % marken().size())
	var l := finden("licht")
	if not l.is_empty():
		main.prog.karten.append(l[0])
		if finden("licht") == l:
			f.append("papier lichtung doppelt")
	main.unlocked_zone = zalt
	for p in [["papier", alt], ["karten", kalt]]:
		if p[1] == null:
			main.prog.erase(p[0])
		else:
			main.prog[p[0]] = p[1]
	return f


func posen() -> void:
	var voll := func(): main.prog["papier"] = {"brei": 25, "blatt": 42, "leim": 0.0, "malt": {"a": "riese", "bis": jetzt() + 1.0}}
	pose("papiermuehle", Vector3(0, 0.5, -7.0), Vector3(0, 1.7, 0), 0.02, voll)
	pose("papier_maschine", Vector3(1.6, 0.5, -4.6), Vector3(1.4, 1.3, 0.5), -0.05)
	pose("kartograf", Vector3(-2.6, 0.5, -4.2), Vector3(-2.3, 1.4, 0.4), -0.05)
	main.shot_posen.append(["kuno_fenster", func(): auf()])
	main.shot_posen.append(["karte_marken", func(): main.open_overlay("weltkarte")])
