extends "res://spassort.gd"
## Update 169 Geheimer Auftrag: Jeder zieht am roten Kasten eine lustige Aufgabe, von der die anderen nichts wissen. Abends wird geraten.
## - Leute aus dem Camp (LEUTE) spielen immer mit, bis es mindestens drei sind. Sie tun am Platz wirklich, was in ihrem Umschlag steht.
## - Abends am Kasten: zu jedem drei Antworten, eine stimmt. Punkte: Auftrag geschafft 2, richtig geraten 1, nicht erwischt 1.
## Was ein Spieler tun soll, weiß nur der Host (geheim) und er selbst. prog.auftrag {ph "tag"/"raten", l [[Name, Camp-Auftrag oder -1, Auswahl]], rat {Name: {Nummer: Antwort}}}

const PLATZ := AABB(Vector3(-0.7, 0, -0.7), Vector3(1.4, 1.8, 1.4))
const RINGE := [58.0]
const VON := 0.22
const BIS := 0.60
const ABEND := 0.72
const RATEN_S := 210.0
const PLATZ_R := 27.0                   # so weit vom Feuer zählt es
## [was im Umschlag steht, was man raten kann, wie viel, Einheit]
const TUN := [
	["Hüpf heute zwölfmal auf dem Lagerfeuerplatz herum.", "Hüpft dauernd herum", 12, "Hüpfer"],
	["Lauf zweimal ganz um das Lagerfeuer herum.", "Läuft im Kreis ums Feuer", 2, "Runden"],
	["Bleib vor dem jungen Mega-Baum am Nordtor zehn Sekunden ganz still stehen.", "Bewundert den jungen Baum", 10, "Sekunden"],
	["Tanze dreimal auf dem Lagerfeuerplatz. Tanzen kannst du im Teamfenster.", "Tanzt ohne Grund", 3, "Tänze"],
	["Schleich zwölf Meter weit über den Lagerfeuerplatz.", "Schleicht wie ein Dieb", 12, "Meter"],
	["Lauf fünfzehn Meter rückwärts über den Lagerfeuerplatz.", "Läuft rückwärts", 15, "Meter"],
	["Wink dreimal auf dem Platz. Winken kannst du im Teamfenster.", "Winkt allen zu", 3, "Winker"],
	["Hau acht Sekunden lang Löcher in die Luft, mitten auf dem Platz.", "Hackt Löcher in die Luft", 8, "Sekunden"],
]
const LEUTE := [["Hannes", 5, "Hut_pflanzer"], ["Frieda", 7, "Hut_koehler"], ["Knut", 2, ""]]
const WO := [Vector3(-7.6, 0, -6.4), Vector3(6.9, 0, 6.6), Vector3(-6.4, 0, 6.2)]   # hier treiben sie sich herum, vom Feuer aus

var umschlag: Node3D
var figuren: Array = []
var mein := -1                          # mein Auftrag
var mein_n := 0.0
var mein_tag := ""                      # für welche Runde
# Host
var geheim := {}                        # Name -> [Auftrag, geschafft]
var merk := {}                          # Nummer -> {pos, w, luft, hack, em}
var acc := 0.0
var raten_t := 0.0


func _init() -> void:
	_init_ort(3)


func daten() -> Dictionary:
	return main.prog.get("auftrag", {})


func ph() -> String:
	return str(daten().get("ph", ""))


func feuer() -> Vector3:
	return main._flat(main.FIRE_POS)


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_ziehen() -> void:
	var s: int = main._sender()
	if multiplayer.is_server() and offen() and spieler_nah(s, 8.0):
		_ziehen(s)


func _ziehen(s: int) -> void:
	var n: String = main._pname(s)
	if ph() == "" or geheim.is_empty():
		if main.day_time < VON or main.day_time > BIS:
			main._tell(s, "Für heute ist der Kasten zu. Morgen früh gibt es neue Aufträge.")
			return
		geheim = {}
		merk = {}
		main.prog["auftrag"] = {"ph": "tag", "l": [], "rat": {}}
		var menschen: int = main.players_node.get_child_count()
		var frei := range(TUN.size())
		frei.shuffle()
		for k in clampi(3 - menschen, 1, 2):
			_mitspieler(LEUTE[k][0], frei.pop_back(), true)
		main._send_team(0, "%s hat einen geheimen Auftrag gezogen. Im Kasten liegt für jeden einer. Heute Abend wird geraten!" % n)
	if ph() != "tag" or geheim.has(n):
		if geheim.has(n):
			mein_fx.rpc_id(s, int(geheim[n][0]), float(geheim[n][1]))
		return
	var weg_ := geheim.values().map(func(g): return int(g[0]))
	var frei := range(TUN.size()).filter(func(i): return not i in weg_)
	_mitspieler(n, frei[randi() % frei.size()], false)
	main.sync_prog.rpc(main.prog)
	mein_fx.rpc_id(s, int(geheim[n][0]), 0.0)


func _mitspieler(n: String, was: int, camp: bool) -> void:
	geheim[n] = [was, 0.0 if not camp else float(TUN[was][2])]
	var aus := range(TUN.size()).filter(func(i): return i != was)
	aus.shuffle()
	var drei := [was, aus[0], aus[1]]
	drei.shuffle()
	daten().l.append([n, was if camp else -1, drei])


## Zehnmal in der Sekunde: Wer tut gerade, was in seinem Umschlag steht?
func _schauen(delta: float) -> void:
	for p in main.players_node.get_children():
		var id := int(p.peer_id)
		var g: Array = geheim.get(main._pname(id), [])
		var o: Vector3 = main._flat(p.global_position)
		var m: Dictionary = merk.get(id, {})
		if not g.is_empty() and not m.get("weiss", false):  # gerade geladen oder wieder da: er bekommt seinen Umschlag zurück
			mein_fx.rpc_id(id, int(g[0]), float(g[1]))
		merk[id] = {"weiss": not g.is_empty(), "pos": o, "luft": p.global_position.y > 0.45, "em": p.emote_t, "yaw": p.yaw if p.is_local() else p.target_yaw}
		if g.is_empty() or m.is_empty() or int(g[0]) != 2 and o.distance_to(feuer()) > PLATZ_R or float(g[1]) >= float(TUN[g[0]][2]):
			continue
		var w: Vector3 = o - m.pos
		if w.length() > 3.0:
			continue
		g[1] = float(g[1]) + schritt(int(g[0]), w, delta, merk[id], m, p, o - feuer())
		if int(float(g[1])) != int(m.get("n", 0)) or float(g[1]) >= float(TUN[g[0]][2]):
			mein_fx.rpc_id(id, int(g[0]), float(g[1]))
		merk[id]["n"] = int(float(g[1]))


## Wie viel zählt dieser Augenblick für den Auftrag?
func schritt(was: int, w: Vector3, delta: float, neu: Dictionary, alt: Dictionary, p, vom_feuer: Vector3) -> float:
	match was:
		0:
			return 1.0 if neu.luft and not alt.luft else 0.0
		1:
			var a := vom_feuer - w
			return absf(wrapf(atan2(vom_feuer.x, vom_feuer.z) - atan2(a.x, a.z), -PI, PI)) / TAU if vom_feuer.length() > 1.6 else 0.0
		2:
			return delta if w.length() < 0.03 and main._flat(p.global_position).distance_to(LP.ort("Ableger")) < 5.5 else 0.0
		3:
			return 1.0 if p.emote_t > alt.em + 0.5 and p.emote_kind in main.DANCES else 0.0
		4:
			return w.length() if p.schleicht else 0.0
		5:
			return w.length() if w.length() > 0.02 and w.normalized().dot(Vector3(-sin(neu.yaw), 0, -cos(neu.yaw))) < -0.6 else 0.0
		6:
			return 1.0 if p.emote_t > alt.em + 0.5 and p.emote_kind == "wink" else 0.0
		_:
			return delta if p.chopping else 0.0


@rpc("any_peer", "call_local", "reliable")
func req_rate(i: int, was: int) -> void:
	if multiplayer.is_server():
		_rate(main._pname(main._sender()), i, was)


func _rate(n: String, i: int, was: int) -> bool:
	var d := daten()
	if ph() != "raten" or i < 0 or i >= d.l.size() or str(d.l[i][0]) == n or not geheim.has(n) or not was in d.l[i][2].map(func(x): return int(x)):
		return false
	var r: Dictionary = d.rat.get_or_add(n, {})
	if r.has(str(i)):
		return false
	r[str(i)] = was
	main.sync_prog.rpc(main.prog)
	return true


func _alle_geraten() -> bool:
	var d := daten()
	for g in d.l:
		if int(g[1]) < 0 and _da(str(g[0])) and d.rat.get(str(g[0]), {}).size() < d.l.size() - 1:
			return false
	return true


func _da(n: String) -> bool:
	return main.players_node.get_children().any(func(p): return main._pname(int(p.peer_id)) == n)


func punkte(n: String) -> int:
	var d := daten()
	var s := 0
	if float(geheim[n][1]) >= float(TUN[geheim[n][0]][2]):
		s += 2
	for i in d.l.size():
		if int(d.rat.get(n, {}).get(str(i), -1)) == int(geheim[str(d.l[i][0])][0]):
			s += 1
	var ich_i: int = d.l.map(func(g): return str(g[0])).find(n)
	for m in d.rat:
		if m != n and int(d.rat[m].get(str(ich_i), -1)) != int(geheim[n][0]):
			s += 1
	return s


## Alles auf den Tisch: wer musste was, wer hat es gemerkt?
func _aufloesen() -> void:
	var d := daten()
	var zeilen := []
	for g in d.l:
		var n := str(g[0])
		zeilen.append([n, int(geheim[n][0]), punkte(n) if int(g[1]) < 0 else -1, int(float(geheim[n][1]) >= float(TUN[geheim[n][0]][2]))])
	for p in main.players_node.get_children():
		var id := int(p.peer_id)
		var n: String = main._pname(id)
		if not geheim.has(n):
			continue
		var s := punkte(n)
		if s > 0:
			var m: float = fk.preis(1.5 * s)
			main.money += m
			main._give(id, "banane", 1)
			main._tell(id, "Geheimer Auftrag: %d Punkte. Dafür gibt es %s und eine Banane." % [s, main.fmt(m)])
	main.prog["auftrag"] = {"ph": "", "l": [], "rat": {}, "ende": zeilen}
	geheim = {}
	main._send_team(0, "Die Umschläge sind offen! Am roten Kasten steht, wer was tun musste.")
	ende_fx.rpc()


func _host(delta: float) -> void:
	if main.prog.has("auftrag_geheim"):  # neu geladen (main.spielstand): nur hier, sonst könnten die Freunde im Stand nachlesen
		var g: Dictionary = main.prog.auftrag_geheim
		main.prog.erase("auftrag_geheim")
		if ph() != "":
			geheim = g
			raten_t = RATEN_S
	if ph() == "":
		return
	if geheim.is_empty():  # alter Stand ohne Umschläge, morgen gibt es neue
		main.prog["auftrag"] = {"ph": "", "l": [], "rat": {}}
		return
	acc += delta
	if acc < 0.1:
		return
	if ph() == "tag":
		_schauen(acc)
		if main.day_time >= ABEND or main.day_time < VON - 0.02:
			daten().ph = "raten"
			raten_t = RATEN_S
			main._send_team(0, "Jetzt wird geraten! Kommt zum roten Kasten: Wer hatte welchen geheimen Auftrag?")
	else:
		raten_t -= acc
		if raten_t <= 0.0 or _alle_geraten():
			_aufloesen()
	acc = 0.0


# ---------------------------------------------------------------- Alle Rechner

## Nur für mich: mein Auftrag und wie weit ich bin
@rpc("authority", "call_local", "reliable")
func mein_fx(was: int, n: float) -> void:
	if was < 0 or was >= TUN.size():
		return
	var neu := was != mein
	var vorher := mein_n
	mein = was
	mein_n = n
	if headless or neu:
		if not headless:
			main.play_sfx("ritsch", null, -4.0)
			main.overlay_auffrischen()
		return
	if n >= float(TUN[was][2]) and vorher < float(TUN[was][2]):
		main.notify_local("Psst! Geschafft. Lass dir nichts anmerken.")
		main.play_sfx("perfekt", null, -8.0)


@rpc("authority", "call_local", "reliable")
func ende_fx() -> void:
	mein = -1
	mein_n = 0.0
	if headless or node == null:
		return
	main.play_sfx("fanfare", node.global_position, -3.0)
	main.confetti_at(node.global_position + Vector3(0, 2.2, 0))
	main.overlay_auffrischen()


# ---------------------------------------------------------------- Bauen und Bild

func bauen() -> void:
	node = Node3D.new()
	node.name = "GeheimKasten"
	main.add_child(node)
	fk.teil(node, GLB, "GeheimKasten", Vector3.ZERO)
	fk.schild(node, "?", Vector3(-0.2, 1.0, -0.315), 90, Color(1, 0.88, 0.5))
	umschlag = fk.teil(node, GLB, "Umschlag", Vector3(0, 1.95, 0), PI)
	umschlag.set_meta("darf_rein", true)
	fk.kollision(node, [[Vector3(0.9, 1.7, 0.7), Vector3(0, 0.85, 0)]])
	fk.verstecken(self)


func _process(delta: float) -> void:
	if not ort_da():
		return
	if multiplayer.is_server():
		_host(delta)
	if headless or main.local_player == null:
		return
	if fk.nah(node, 40.0):
		var t := Time.get_ticks_msec() * 0.001
		umschlag.visible = ph() == "raten" or ph() == "tag" and mein < 0 or ph() == "" and main.day_time > VON and main.day_time < BIS
		umschlag.position.y = 1.98 + sin(t * 2.2) * 0.07
		umschlag.rotation.z = sin(t * 1.7) * 0.12
	_camp_leute(delta)


func _camp_leute(delta: float) -> void:
	var l: Array = daten().get("l", []).filter(func(g): return int(g[1]) >= 0) if ph() == "tag" else []
	if l.size() != figuren.size() or main.local_player.global_position.distance_to(feuer()) > 60.0:
		if not figuren.is_empty():
			weg(figuren)
		if l.is_empty() or main.local_player.global_position.distance_to(feuer()) > 55.0:
			return
		for k in l.size():
			var f := FIG.bauen(main, main, "holz", feuer() + WO[k], k * 2.0, LEUTE[k][1], LEUTE[k][2])
			f.n.set_meta("darf_rein", true)
			main.laufregel.dazu(f.n, 1.3)
			f["name"] = fk.blase(f.n, 2.35)
			f.name.text = str(l[k][0])
			f.name.set_meta("gebrabbelt", [f.name.text, 1 << 60])  # nur ein Namensschild
			f.name.visible = true
			f.name.visibility_range_end = 16.0
			figuren.append(f)
	for k in figuren.size():
		_treiben(figuren[k], int(l[k][1]), k, delta)


## Elf Sekunden lang tut er heimlich seinen Auftrag, dreizehn Sekunden schaut er ganz unschuldig
func _treiben(f: Dictionary, was: int, k: int, delta: float) -> void:
	var t: float = main.day_time * main.DAY_SECONDS + k * 11.0
	var s := fmod(t, 24.0)
	var tut := s < 11.0
	var n: Node3D = f.n
	var o: Vector3 = feuer() + WO[k]
	var ziel := o
	var blick := atan2(o.x - feuer().x, o.z - feuer().z)
	var arm_l := sin(t * 1.3) * 0.06
	var arm_r := -arm_l
	var hoch := 0.0
	var beug := 0.0
	var tempo := 2.6
	var lauf := false
	if tut:
		match was:
			0:
				hoch = absf(sin(s * 5.0)) * 0.55
			1:
				var a := atan2(WO[k].x, WO[k].z) + s / 11.0 * TAU
				ziel = feuer() + Vector3(sin(a), 0, cos(a)) * 8.7
				tempo = 6.0
				lauf = true
			2:
				ziel = LP.ort("Ableger") + Vector3(-1.9 + k * 3.8, 0, 2.6)
				blick = atan2(ziel.x - LP.ort("Ableger").x, ziel.z - LP.ort("Ableger").z)
				arm_l = 1.3
				arm_r = 1.3
				tempo = 5.0
			3:
				hoch = absf(sin(s * 6.0)) * 0.2
				arm_l = 2.6 if sin(s * 6.0) > 0.0 else 0.4
				arm_r = 3.0 - arm_l
				blick += s * 1.5
			4, 5:
				ziel = o + Vector3(sin(s * 0.55) * 3.0, 0, 0)
				beug = 0.45 if was == 4 else 0.0
				tempo = 2.0 if was == 4 else 3.2
				lauf = true
			6:
				arm_r = 2.7 + sin(s * 13.0) * 0.4
			7:
				arm_r = 1.6 + sin(s * 6.0) * 1.1
				arm_l = arm_r - 0.15
	var w: Vector3 = main._flat(ziel - n.position)
	if w.length() > 0.12:
		n.position = main.lplan.geh(f, n.position, n.position + w, delta * tempo, delta, true)
		blick = atan2(-w.x, -w.z) + (PI if was == 5 and tut else 0.0)
		var g := sin(t * 9.0)
		hoch = absf(g) * 0.06
		if f.has("bein_l"):
			f.bein_l.rotation.x = g * 0.6
			f.bein_r.rotation.x = -g * 0.6
		if not tut or was != 2:
			arm_l = -g * 0.5
			arm_r = g * 0.5
	elif f.has("bein_l") and not lauf:
		f.bein_l.rotation.x = 0.0
		f.bein_r.rotation.x = 0.0
	n.rotation.y = lerp_angle(n.rotation.y, blick, minf(1.0, delta * 8.0))
	f.k.position.y = hoch - beug * 0.3
	f.k.rotation.x = -beug
	f.arm_l.rotation.x = lerpf(f.arm_l.rotation.x, arm_l, minf(1.0, delta * 12.0))
	f.arm_r.rotation.x = lerpf(f.arm_r.rotation.x, arm_r, minf(1.0, delta * 12.0))


# ---------------------------------------------------------------- Ziel, Fenster

func target(_p: Vector3) -> Array:
	return ["kasten"] if node and node.visible and fk.schaut(wo(Vector3(0, 1.1, 0)), 4.0, 0.88) else []


func prompt(_t: Array) -> String:
	match ph():
		"raten":
			return "[E] Raten: Wer hatte welchen Auftrag?"
		"tag":
			return "[E] Geheimen Auftrag ziehen" if mein < 0 else "[E] Heimlich nachlesen"
	return "[E] Geheime Aufträge"


func use(_t: Array) -> void:
	fk.oeffnen(self)


func fill() -> void:
	var g: Node = main.guistil
	var body: VBoxContainer = main.overlay_body
	main.overlay_title.text = "GEHEIME AUFTRÄGE"
	var d := daten()
	if ph() == "raten":
		_fill_raten(g, body, d)
		return
	if mein >= 0 and ph() == "tag":
		g.kachel(body, "item_seite", g.GOLD, "Dein geheimer Auftrag", "[b]%s[/b]\n%s" % [tr(TUN[mein][0]), tr("Geschafft! Lass dir nichts anmerken.") if mein_n >= float(TUN[mein][2]) else tr("Bis jetzt: %d von %d %s" % [int(mein_n), int(TUN[mein][2]), tr(TUN[mein][3])])], [], "card_max", -1, true)
		g.hinweis(body, "Erzähl es keinem! Pass lieber auf, was die anderen am Lagerfeuerplatz Seltsames tun. Heute Abend wird hier geraten.")
		return
	g.hinweis(body, "Jeder zieht einen lustigen Auftrag, von dem die anderen nichts wissen. Leute aus dem Camp machen auch mit. Abends wird geraten, wer was tun musste.")
	var geht: bool = ph() == "tag" or main.day_time >= VON and main.day_time <= BIS
	g.kachel(body, "item_seite", g.GOLD, "Umschlag ziehen", "Schau genau hin, wer sich seltsam benimmt." if geht else "Für heute ist der Kasten zu. Morgen früh gibt es neue Aufträge.", [["Nehmen", geht, func(): req_ziehen.rpc_id(1)]], "card", -1, true)
	if d.has("ende"):
		g.leiste(body, "Das war beim letzten Mal")
		var ra: GridContainer = g.raster(body)
		for z in d.ende:
			g.kachel(ra, "helfer0", Color(0.6, 0.85, 0.5) if z[3] else Color(0.8, 0.7, 0.55), g.roh(str(z[0])), tr(TUN[int(z[1])][1]) + ("\n[b]" + tr("%d Punkte" % int(z[2])) + "[/b]" if int(z[2]) >= 0 else ""), [])


func _fill_raten(g: Node, body: VBoxContainer, d: Dictionary) -> void:
	var ich: String = fk.ich()
	var dabei: bool = d.l.any(func(x): return str(x[0]) == ich)
	g.hinweis(body, "Wer hatte welchen Auftrag? Du hast bei jedem nur einen Versuch." if dabei else "Du hattest heute keinen Umschlag. Morgen kannst du mitraten.")
	var ra: GridContainer = g.raster(body, 1)
	for i in d.l.size():
		if str(d.l[i][0]) == ich:
			continue
		var nr_: int = i
		var tipp := int(d.rat.get(ich, {}).get(str(i), -1))
		var kn := []
		for w in d.l[i][2]:
			var was := int(w)
			if tipp < 0 or tipp == was:
				kn.append([TUN[was][1], dabei and tipp < 0, func(): req_rate.rpc_id(1, nr_, was)])
		g.kachel(ra, "helfer%d" % (i % 4), g.GOLD, g.roh(str(d.l[i][0])), "Was musste er oder sie tun?" if tipp < 0 else "Dein Tipp steht.", kn)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("auftrag")
	var geld: float = main.money
	var inv: Dictionary = main.inv.get(1, {}).duplicate()
	var dt: float = main.day_time
	main.prog["auftrag"] = {}
	geheim = {}
	main.day_time = 0.9
	_ziehen(1)
	if ph() != "":
		f.append("auftrag nachts")
	main.day_time = 0.4
	_ziehen(1)
	var n: String = main._pname(1)
	if ph() != "tag" or not geheim.has(n) or daten().l.size() < 3 - int(main.players_node.get_child_count() > 1):
		f.append("auftrag ziehen %s" % str(daten()))
	else:
		var was := {}
		for g in daten().l:
			was[int(geheim[str(g[0])][0])] = true
			if not int(geheim[str(g[0])][0]) in g[2] or g[2].size() != 3 or (int(g[1]) >= 0) == (str(g[0]) == n):
				f.append("auftrag Auswahl")
		if was.size() != daten().l.size():
			f.append("auftrag doppelt")
		geheim[n][1] = 99.0
		daten().ph = "raten"
		var ich_i: int = daten().l.map(func(g): return str(g[0])).find(n)
		if _rate(n, ich_i, 0) or _alle_geraten():
			f.append("auftrag sich selbst raten")
		for i in daten().l.size():
			if i != ich_i and not _rate(n, i, int(geheim[str(daten().l[i][0])][0])):
				f.append("auftrag raten")
		if not _alle_geraten() or punkte(n) != 1 + daten().l.size():
			f.append("auftrag Punkte %d" % punkte(n))
		_aufloesen()
		if ph() != "" or main.money <= geld or daten().ende.size() < 2:
			f.append("auftrag Ende")
	var p = main.local_player
	if p and (schritt(0, Vector3.ZERO, 0.1, {"luft": true}, {"luft": false}, p, Vector3.ZERO) != 1.0 or absf(schritt(1, Vector3(5, 0, -5), 0.1, {}, {}, p, Vector3(5, 0, 0)) - 0.25) > 0.01 or schritt(5, Vector3(0, 0, 1), 0.1, {"yaw": 0.0}, {}, p, Vector3.ZERO) != 1.0 or schritt(5, Vector3(0, 0, -1), 0.1, {"yaw": 0.0}, {}, p, Vector3.ZERO) != 0.0):
		f.append("auftrag schritt")
	main.prog["auftrag"] = {"ph": "tag", "l": [], "rat": {}}
	main.prog["auftrag_geheim"] = {n: [2.0, 3.0]}   # so kommt es aus dem Spielstand
	geheim = {}
	merk = {}
	mein = -1
	_host(1.0)
	if ph() == "" or geheim.get(n, []) != [2.0, 3.0] or main.prog.has("auftrag_geheim") or mein != 2:
		f.append("auftrag nach dem Laden %s %d" % [geheim, mein])
	merk = {}
	mein = -1
	main.day_time = dt
	main.money = geld
	main.inv[1] = inv
	geheim = {}
	if alt == null:
		main.prog.erase("auftrag")
	else:
		main.prog["auftrag"] = alt
	return f


func posen() -> void:
	var ma = main
	ma.shot_posen.append(["au_kasten", func():
		ma.day_time = 0.4
		ma._pose(wo(Vector3(0.9, 0.3, -3.6)), wo(Vector3(0, 1.1, 0)), -0.1)
		await get_tree().create_timer(1.0).timeout])
	ma.shot_posen.append(["au_fenster", func():
		_ziehen(1)
		fk.zeig_fenster(self)
		await get_tree().create_timer(1.2).timeout])
	ma.shot_posen.append(["au_leute", func():
		ma.open_overlay("")
		for k in 2:
			ma.prog.auftrag.l[k][1] = [3, 7][k]
		ma._pose(feuer() + Vector3(1.0, 0.8, -0.8), feuer() + WO[0], -0.05)
		ma.day_time = (floorf(0.4 * 720.0 / 24.0) * 24.0) / 720.0
		await get_tree().create_timer(4.0).timeout])
	ma.shot_posen.append(["au_raten", func():
		ma.prog.auftrag.ph = "raten"
		raten_t = 99.0
		ma._pose(wo(Vector3(0.9, 0.3, -3.6)), wo(Vector3(0, 1.1, 0)), -0.1)
		fk.zeig_fenster(self)
		await get_tree().create_timer(1.2).timeout])
