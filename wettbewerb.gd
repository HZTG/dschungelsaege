extends Node
## C-Liste "Wochen-Wettbewerb": jede Woche eine andere Aufgabe (meiste Stämme, dickster Baum, schönste Skulptur ...).
## Im Camp steht das Wettbewerbs-Brett mit der Rangliste, daneben das Sieger-Podest und das Pokal-Regal.
## Am Montag ist Siegerehrung: die besten drei bekommen Gold, Silber, Bronze (Pokal ins Regal, kleines Preisgeld fürs Team),
## das Podest zeigt die Sieger, Konfetti und Fanfare. Allein spielt man gegen die eigene Bestmarke: schlägt man sie, gibt es Gold.
## Host zählt mit (Haken in main._stat und main._damage_tree, Skulpturen aus skulpturen.gd).
## Daten: main.prog.wett {woche, werte {name: wert}, best {art: {name: wert}}, sieger [[woche, art, [[name, wert] ...]]],
##        pokale [[name, platz, art, woche]], gemeldet {name: true}}. Modelle: art/bauwerk.py (WettBrett, Podest, Pokal, PokalRegal).

var main: Node
var bw: Node
var headless := DisplayServer.get_name() == "headless"
const VIERTEL := "res://models/spassviertel.glb"  # art/spassviertel.py
const GLB := "res://models/bauwerk.glb"
const AUFGABEN := [
	{"k": "holz", "name": "Meiste Stämme", "text": "Wer liefert die meisten Stämme ab?", "einheit": "Stämme", "max": false},
	{"k": "dick", "name": "Dickster Baum", "text": "Wer fällt den dicksten Baum? Der Umfang zählt.", "einheit": "cm Umfang", "max": true},
	{"k": "baeume", "name": "Fleißigster Fäller", "text": "Wer fällt die meisten Bäume?", "einheit": "Bäume", "max": false},
	{"k": "skulptur", "name": "Schönste Skulptur", "text": "Wer schnitzt im Skulpturen-Park die schönste Figur?", "einheit": "Punkte", "max": true},
	{"k": "geld", "name": "Bester Händler", "text": "Wer verdient am meisten mit Holz?", "einheit": "Geld", "max": false},
	{"k": "hoch", "name": "Höchster Baum", "text": "Wer fällt den höchsten Baum?", "einheit": "m", "max": true},
]
const WOCHE_S := 604800.0
## Update 117: Team-Ziele der Woche (alle zusammen, kein Wettkampf). Jede Woche 3 aus dieser Liste, unten auf dem Brett.
## Daten: main.prog.wett.team {woche, ziele [{k, n, ziel, have, done}], alle}
const TEAM_POOL := [
	{"k": "baeume", "n": "Bäume fällen", "ziel": 600},
	{"k": "holz", "n": "Stämme abliefern", "ziel": 800},
	{"k": "spezial", "n": "Besondere Bäume fällen", "ziel": 8},
	{"k": "axt", "n": "Äxte finden", "ziel": 15},
	{"k": "nebeltal", "n": "Nebeltal-Läufe schaffen", "ziel": 2},
	{"k": "waechter", "n": "Wächter fällen", "ziel": 1},
]
const PREIS := [0.03, 0.02, 0.01]   # Preisgeld fürs Team: Anteil vom nächsten Zonen-Preis
const FARBE := [Color(1.0, 0.78, 0.2), Color(0.82, 0.84, 0.88), Color(0.8, 0.5, 0.25)]
const PLATZ := AABB(Vector3(-5.4, 0.1, -2.6), Vector3(11.2, 3.6, 3.6))
const BRETT := Vector3(-3.4, 0, 0.4)
const PODEST := Vector3(0.6, 0, 0)
const REGAL := Vector3(4.4, 0, 0.4)
const STUFEN := [Vector3(0, 1.0, 0), Vector3(-1.22, 0.7, 0), Vector3(1.22, 0.45, 0)]  # Platz 1, 2, 3 (Podest-lokal)
const SLOTS := 24

var node: Node3D
var tafel: Label3D
var podest_namen: Array = []
var podest_pokale: Array = []
var regal_pokale: Array = []
var mats: Array = []
var test_plus := 0           # Selbsttest: Wochen vorspulen
var host_acc := 0.0
var sync_t := 0.0
var dirty := false
var sig := ""
var anz_acc := 0.0
var ehrung_t := 0.0


func woche() -> int:
	return int(floor((Time.get_unix_time_from_system() - 4.0 * 86400.0) / WOCHE_S)) + test_plus  # Woche ab Montag


func tage_rest() -> int:
	var s: float = fmod(Time.get_unix_time_from_system() - 4.0 * 86400.0, WOCHE_S)
	return maxi(1, ceili((WOCHE_S - s) / 86400.0))


func aufgabe(w: int) -> Dictionary:
	return AUFGABEN[posmod(w, AUFGABEN.size())]


func wd() -> Dictionary:
	var w: Dictionary = main.prog.get("wett", {})
	if w.is_empty():
		w = {"woche": woche(), "werte": {}, "best": {}, "sieger": [], "pokale": [], "gemeldet": {}}
		main.prog["wett"] = w
	return w


# ---------------------------------------------------------------- Host: mitzählen

## Haken aus main._stat: zählt Summen-Aufgaben (Stämme, Bäume, Geld)
func stat(id: int, key: String, add: float) -> void:
	if not multiplayer.is_server() or main.prog.is_empty():
		return
	team_add(key, add)
	var a := aufgabe(int(wd().woche))
	if a.k == key and not a.max:
		_wert(id, add, false)


## Haken aus main._damage_tree: Baum gefällt (dickster / höchster Baum)
func baum(id: int, idx: int) -> void:
	if not multiplayer.is_server() or main.prog.is_empty():
		return
	var a := aufgabe(int(wd().woche))
	if a.k == "dick":
		_wert(id, roundf(main.tree_r(idx) * TAU * 100.0), true)
	elif a.k == "hoch":
		_wert(id, snappedf(main.tree_h(idx), 0.1), true)


## Aus dem Skulpturen-Park: fertige Figur mit Qualität q (0..100)
func skulptur(id: int, q: float) -> void:
	if multiplayer.is_server() and aufgabe(int(wd().woche)).k == "skulptur":
		_wert(id, q, true)


func _wert(id: int, v: float, ist_max: bool) -> void:
	var w := wd()
	var nm: String = main._pname(id)
	var alt := float(w.werte.get(nm, 0.0))
	var neu := maxf(alt, v) if ist_max else alt + v
	if neu == alt:
		return
	w.werte[nm] = neu
	dirty = true
	var best := float(w.best.get(aufgabe(int(w.woche)).k, {}).get(nm, 0.0))
	if best > 0.0 and neu > best and not w.gemeldet.has(nm):
		w.gemeldet[nm] = true
		main._tell(id, "Wochen-Wettbewerb: NEUE BESTMARKE! %s: %s (vorher %s)" % [aufgabe(int(w.woche)).name, _zahl(neu), _zahl(best)])


func _team_moeglich(k: String) -> bool:
	match k:
		"nebeltal":
			return main.waechter != null and main.waechter.anzahl() >= main.waechter.EXP_NOETIG
		"waechter":
			return main.waechter != null and main.unlocked_zone + 1 <= main.MAX_ZONE and main.unlocked_zone + 1 >= main.waechter.AB_ZONE
	return true


## Team-Ziele dieser Woche (Host legt sie beim ersten Blick neu an)
func team() -> Dictionary:
	var w := wd()
	var t: Dictionary = w.get("team", {})
	if int(t.get("woche", -1)) != woche() and multiplayer.is_server():
		var pool: Array = TEAM_POOL.filter(func(e): return _team_moeglich(str(e.k)))
		var rng := RandomNumberGenerator.new()
		rng.seed = woche() * 7919
		var ziele := []
		while ziele.size() < 3 and not pool.is_empty():
			var e: Dictionary = pool.pop_at(rng.randi() % pool.size())
			ziele.append({"k": e.k, "n": e.n, "ziel": int(e.ziel), "have": 0.0, "done": false})
		t = {"woche": woche(), "ziele": ziele, "alle": false}
		w["team"] = t
		dirty = true
	return t


## Host: Fortschritt für ein Team-Ziel. Fertig = jeder bekommt eine Axt-Truhe und eine Goldene Frucht.
func team_add(k: String, add: float) -> void:
	if not multiplayer.is_server() or main.prog.is_empty():
		return
	var t := team()
	for z in t.get("ziele", []):
		if str(z.k) != k or bool(z.done):
			continue
		z.have = minf(float(z.ziel), float(z.have) + add)
		dirty = true
		if float(z.have) >= float(z.ziel):
			z.done = true
			_team_lohn(2)
			main._send_team(0, "WOCHEN-ZIEL GESCHAFFT: %s! Jeder bekommt eine Axt-Truhe und eine Goldene Frucht." % z.n)
	if not bool(t.get("alle", false)) and not t.get("ziele", []).is_empty() and t.ziele.all(func(z): return bool(z.done)):
		t.alle = true
		_team_lohn(3)
		main._send_team(0, "ALLE 3 WOCHEN-ZIELE GESCHAFFT! Jeder bekommt eine epische Axt. Nächsten Montag gibt es neue Ziele.")


func _team_lohn(s_min: int) -> void:
	for p in main.players_node.get_children():
		var pid := int(str(p.name)) if str(p.name).is_valid_int() else 1
		main.beute.truhe(pid, p.global_position, s_min)
		main._give(pid, "gold", 1)


func _team_text() -> String:
	var t: Dictionary = main.prog.get("wett", {}).get("team", {})
	if t.is_empty():
		return ""
	var out := "\nTEAM-ZIELE (alle zusammen):\n"
	for z in t.get("ziele", []):
		var teil := int(10.0 * float(z.have) / maxf(1.0, float(z.ziel)))
		out += "%s %s  [%s%s] %d/%d\n" % ["OK" if bool(z.done) else "--", z.n, "#".repeat(teil), "-".repeat(10 - teil), int(z.have), int(z.ziel)]
	return out


func _zahl(v: float) -> String:
	var a := aufgabe(int(wd().woche))
	if a.k == "geld":
		return main.fmt(v)
	if a.k == "hoch":
		return "%.1f m" % v
	return "%d %s" % [int(v), a.einheit]


## Wochenwechsel: Siegerehrung
func abschluss() -> void:
	var w := wd()
	var a := aufgabe(int(w.woche))
	var liste := []
	for nm in w.werte:
		if float(w.werte[nm]) > 0.0:
			liste.append([str(nm), float(w.werte[nm])])
	liste.sort_custom(func(x, y): return float(x[1]) > float(y[1]))
	var best: Dictionary = w.best.get(a.k, {})
	var plaetze := []  # [[name, wert, platz]]
	if liste.size() == 1:  # allein: gegen die eigene Bestmarke
		if float(liste[0][1]) > float(best.get(liste[0][0], 0.0)):
			plaetze.append([liste[0][0], liste[0][1], 1])
	else:
		for i in mini(3, liste.size()):
			plaetze.append([liste[i][0], liste[i][1], i + 1])
	for e in liste:
		best[e[0]] = maxf(float(best.get(e[0], 0.0)), float(e[1]))
	w.best[a.k] = best
	var preis := 0.0
	for p in plaetze:
		w.pokale.append([p[0], p[2], a.k, int(w.woche)])
		preis += main.zone_price(clampi(main.unlocked_zone + 1, 1, main.MAX_ZONE)) * PREIS[int(p[2]) - 1]
	w.pokale = w.pokale.slice(maxi(0, w.pokale.size() - SLOTS))
	if not liste.is_empty():
		w.sieger.append([int(w.woche), a.k, plaetze.map(func(p): return [p[0], p[1]])])
		w.sieger = w.sieger.slice(maxi(0, w.sieger.size() - 10))
	print("MP wettbewerb.gd:225 ", main.money)
	main.money += preis
	w.woche = woche()
	w.werte = {}
	w.gemeldet = {}
	main.sync_prog.rpc(main.prog)
	if liste.is_empty():
		return
	var t := "SIEGEREHRUNG Wochen-Wettbewerb \"%s\": " % a.name
	if plaetze.is_empty():
		t += "%s hat die eigene Bestmarke diesmal nicht geknackt. Neue Woche, neue Chance!" % liste[0][0]
	elif liste.size() == 1:
		t += "%s schlägt die eigene Bestmarke: GOLD-POKAL!" % plaetze[0][0]
	else:
		t += ", ".join(plaetze.map(func(p): return "%d. %s" % [p[2], p[0]]))
	if preis > 0.0:
		t += "  Preisgeld fürs Team: +%s" % main.fmt(preis)
	main._send_team(0, t)


func _ehrung_start() -> void:
	ehrung_t = 7.0
	main.play_fanfare()
	var p: Vector3 = node.global_transform * (PODEST + Vector3(0, 2.0, 0))
	for k in 3:
		get_tree().create_timer(k * 0.7).timeout.connect(func(): main.confetti_at(p + Vector3(randf_range(-1.5, 1.5), 0, 0)))
	main.play_sfx("bell", p, 0.0, 1.2)


# ---------------------------------------------------------------- Welt

func bauen() -> void:
	node = Node3D.new()
	node.name = "WochenWettbewerb"
	main.add_child(node)
	_mi("WettBrett", BRETT, node, VIERTEL)
	var po := _mi("Podest", PODEST, node, VIERTEL)
	_mi("PokalRegal", REGAL, node, VIERTEL)
	for f in FARBE:
		var m := StandardMaterial3D.new()
		m.albedo_color = f
		m.metallic = 0.85
		m.roughness = 0.3
		mats.append(m)
	tafel = _label("", BRETT + Vector3(0, 1.72, -0.17), 26, Color(0.2, 0.1, 0.03))
	tafel.width = 600
	tafel.set_meta("schrift_frei", true)  # eigener großer Bogen Papier über die ganze Tafel
	var bogen := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(2.9, 1.85, 0.03)
	bm.material = main.schrift.papier()
	bogen.mesh = bm
	bogen.position = BRETT + Vector3(0, 1.72, -0.14)
	node.add_child(bogen)
	tafel.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label("WOCHEN-WETTBEWERB", BRETT + Vector3(0, 3.0, -0.15), 30, Color(0.3, 0.16, 0.06))
	_label("POKALE", REGAL + Vector3(0, 2.5, -0.1), 28, Color(0.3, 0.16, 0.06))
	for i in 3:
		var l := _label("", PODEST + STUFEN[i] + Vector3(0, 0.0, -0.62), 22, Color(0.98, 0.92, 0.75))
		l.position.y = STUFEN[i].y * 0.5
		l.outline_size = 8
		l.outline_modulate = Color(0.2, 0.08, 0.04)
		podest_namen.append(l)
		var pk := _mi("Pokal", STUFEN[i] + Vector3(0, 0.04, 0), po)
		pk.material_override = mats[i]
		pk.visible = false
		podest_pokale.append(pk)
	for k in SLOTS:
		var pk := _mi("Pokal", REGAL + Vector3(-1.0 + (k % 6) * 0.4, [0.11, 0.66, 1.21, 1.76][k / 6], 0.0), node)
		pk.scale = Vector3.ONE * 0.6
		pk.visible = false
		regal_pokale.append(pk)
	var body := StaticBody3D.new()
	node.add_child(body)
	for b in [[Vector3(3.4, 2.0, 0.3), BRETT + Vector3(0, 1.75, 0)], [Vector3(0.3, 3.4, 0.3), BRETT + Vector3(-1.7, 1.7, 0)], [Vector3(0.3, 3.4, 0.3), BRETT + Vector3(1.7, 1.7, 0)],
			[Vector3(1.2, 1.0, 1.2), PODEST + Vector3(0, 0.5, 0)], [Vector3(1.2, 0.7, 1.2), PODEST + Vector3(-1.22, 0.35, 0)], [Vector3(1.2, 0.45, 1.2), PODEST + Vector3(1.22, 0.225, 0)],
			[Vector3(2.6, 2.4, 0.5), REGAL + Vector3(0, 1.2, 0)]]:
		bw._box(body, b[0], b[1])


func _mi(name: String, pos: Vector3, parent: Node3D, glb := GLB) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(glb, name)
	mi.position = pos
	parent.add_child(mi)
	return mi


func _label(text: String, pos: Vector3, size: int, col: Color) -> Label3D:
	var l := Label3D.new()
	l.font = main.font_bold
	l.text = text
	l.font_size = size
	l.pixel_size = 0.0045
	l.modulate = col
	l.outline_size = 0
	l.position = pos
	l.rotation.y = PI
	node.add_child(l)
	return l


## Neben dem Turm, aber nicht in ihm (der Turm ist schon platziert)
func platz() -> void:
	if node:
		bw.suche(node, PLATZ, [22.0, 25.0, 28.0, 31.0, 34.0, 37.0], 30.0, bw.belegt())


func _process(delta: float) -> void:
	if node == null or not main.in_game:
		return
	if multiplayer.is_server() and not main.prog.is_empty():
		host_acc += delta
		if host_acc >= 5.0:
			host_acc = 0.0
			if int(wd().woche) != woche():
				abschluss()
			team()  # Update 117: neue Team-Ziele am Montag
		if dirty:
			sync_t -= delta
			if sync_t <= 0.0:
				sync_t = 3.0
				dirty = false
				main.sync_prog.rpc(main.prog)
	if headless:
		return
	anz_acc -= delta
	var s := str(main.prog.get("wett", {}))
	if s != sig or anz_acc <= 0.0:
		sig = s
		anz_acc = 30.0
		_anzeige()
	var lp = main.local_player
	if lp == null or lp.global_position.distance_to(node.global_position) > 60.0:
		return
	var w: Dictionary = main.prog.get("wett", {})
	var sg: Array = w.get("sieger", [])
	if not sg.is_empty() and int(sg[-1][0]) != int(main.cfg.get("wett_gesehen", -1)) and lp.global_position.distance_to(node.global_position) < 25.0:
		main.cfg["wett_gesehen"] = int(sg[-1][0])  # jede Siegerehrung sieht man einmal, beim nächsten Besuch am Podest
		_ehrung_start()
	if ehrung_t > 0.0:  # Pokale steigen auf und drehen sich
		ehrung_t = maxf(0.0, ehrung_t - delta)
		for i in 3:
			var pk: Node3D = podest_pokale[i]
			pk.position.y = STUFEN[i].y + 0.04 + sin(minf(1.0, (7.0 - ehrung_t) / 1.5) * PI * 0.5) * 0.5 * (1.0 if ehrung_t > 1.0 else ehrung_t)
			pk.rotation.y += delta * 3.0
	_karte()


func _anzeige() -> void:
	var w: Dictionary = main.prog.get("wett", {})
	var wo: int = int(w.get("woche", woche()))
	var a := aufgabe(wo)
	var t := "Diese Woche: %s\n%s\nnoch %d Tage\n" % [a.name, a.text, tage_rest()]
	var liste := []
	for nm in w.get("werte", {}):
		liste.append([str(nm), float(w.werte[nm])])
	liste.sort_custom(func(x, y): return float(x[1]) > float(y[1]))
	for i in mini(3, liste.size()):
		t += "%d. %s  %s\n" % [i + 1, liste[i][0], _zahl(liste[i][1])]
	if liste.is_empty():
		t += "Noch keiner dabei. Los geht's!\n"
	var ich: String = str(main.local_player.player_name) if main.local_player else ""
	var best := float(w.get("best", {}).get(a.k, {}).get(ich, 0.0))
	if best > 0.0:
		t += "Deine Bestmarke: %s" % _zahl(best)
	t += _team_text()
	tafel.text = t
	var sg: Array = w.get("sieger", [])
	var letzte: Array = sg[-1][2] if not sg.is_empty() else []
	for i in 3:
		(podest_namen[i] as Label3D).text = str(letzte[i][0]) if i < letzte.size() else ""
		(podest_pokale[i] as Node3D).visible = i < letzte.size()
	var pk: Array = w.get("pokale", [])
	for k in SLOTS:
		var n: MeshInstance3D = regal_pokale[k]
		n.visible = k < pk.size()
		if n.visible:
			n.material_override = mats[clampi(int(pk[k][1]) - 1, 0, 2)]


func _schaut(wo: Vector3, reich: float) -> bool:
	var lp = main.local_player
	if lp == null or lp.cam == null or main.overlay_kind != "" or main.build_mode:
		return false
	var ziel: Vector3 = node.global_transform * wo
	if lp.global_position.distance_to(ziel) > reich:
		return false
	return (-lp.cam.global_basis.z).dot((ziel - lp.cam.global_position).normalized()) > 0.9


func _karte() -> void:
	var w: Dictionary = main.prog.get("wett", {})
	var a := aufgabe(int(w.get("woche", woche())))
	var s := ""
	var wo := Vector3.ZERO
	if _schaut(BRETT + Vector3(0, 1.8, 0), 9.0):
		s = "[b]Wochen-Wettbewerb[/b]  ·  %s\n%s Siegerehrung in %d Tagen am Podest." % [a.name, a.text, tage_rest()]
		var ich: String = str(main.local_player.player_name)
		s += "\nDu: [b]%s[/b]" % _zahl(float(w.get("werte", {}).get(ich, 0.0)))
		var best := float(w.get("best", {}).get(a.k, {}).get(ich, 0.0))
		s += ("  ·  Bestmarke: %s" % _zahl(best)) if best > 0.0 else ""
		s += "\n[color=#6b4a1e]Die besten drei bekommen Gold, Silber und Bronze. Allein zählt die eigene Bestmarke: schlag sie für Gold![/color]"
		wo = BRETT + Vector3(-2.0, 2.2, 0)
	elif _schaut(REGAL + Vector3(0, 1.2, 0), 7.0):
		var zahl := {}
		for p in w.get("pokale", []):
			zahl[p[0]] = int(zahl.get(p[0], 0)) + 1
		s = "[b]Pokal-Regal[/b]  ·  alle Wochen-Sieger"
		for nm in zahl:
			s += "\n%s: %d Pokale" % [nm, zahl[nm]]
		if zahl.is_empty():
			s += "\nNoch leer. Am Montag ist die erste Siegerehrung."
		wo = REGAL + Vector3(1.8, 2.0, 0)
	elif _schaut(PODEST + Vector3(0, 1.2, 0), 7.0):
		var sg: Array = w.get("sieger", [])
		s = "[b]Sieger-Podest[/b]"
		if sg.is_empty():
			s += "\nHier stehen die Sieger der letzten Woche."
		else:
			s += "  ·  %s" % aufgabe(int(sg[-1][0])).name
			for i in (sg[-1][2] as Array).size():
				s += "\n%d. %s" % [i + 1, sg[-1][2][i][0]]
		wo = PODEST + Vector3(0, 2.4, 0)
	if s != "":
		main.stationen.fremd = [node.global_transform * wo, main.icon_tex("st_trophaeen"), s]


func target(_pos: Vector3) -> Array:
	return []


func prompt(_t: Array) -> String:
	return ""


func use(_t: Array) -> void:
	pass


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("wett")
	var geld: float = main.money
	main.prog.erase("wett")
	var w := wd()
	w.woche = woche() - 1
	w.werte = {"Anna": 30.0, "Ben": 50.0, "Cem": 10.0, "Dora": 5.0}
	abschluss()
	w = wd()
	if w.pokale.size() != 3 or str(w.pokale[0][0]) != "Ben" or int(w.pokale[2][1]) != 3 or int(w.woche) != woche() or main.money <= geld:
		f.append("wett mehrere %s" % [w.pokale])
	var art: String = aufgabe(woche() - 1).k
	if float(w.best[art].Dora) != 5.0:
		f.append("wett best")
	# allein gegen die eigene Bestmarke: erst geschlagen (Gold), dann nicht (kein Pokal)
	main.prog.erase("wett")
	w = wd()
	w.best = {aufgabe(woche() - 1).k: {"Anna": 20.0}}
	w.woche = woche() - 1
	w.werte = {"Anna": 25.0}
	abschluss()
	if wd().pokale.size() != 1 or int(wd().pokale[0][1]) != 1:
		f.append("wett solo gold %s" % [wd().pokale])
	wd().woche = woche() - 1
	wd().werte = {"Anna": 21.0}
	abschluss()
	if wd().pokale.size() != 1 or wd().sieger.size() != 2:
		f.append("wett solo ohne %s" % [wd().pokale])
	# mitzählen: Summen-Aufgabe und Max-Aufgabe
	main.prog.erase("wett")
	test_plus = posmod(-woche(), AUFGABEN.size())  # Woche mit Aufgabe 0 (Stämme)
	wd()
	stat(1, "holz", 4)
	stat(1, "holz", 3)
	stat(1, "baeume", 9)
	var nm: String = main._pname(1)
	if float(wd().werte.get(nm, 0.0)) != 7.0:
		f.append("wett summe %s" % [wd().werte])
	main.prog.erase("wett")
	test_plus += 3  # Aufgabe 3: schönste Skulptur
	wd()
	skulptur(1, 70.0)
	skulptur(1, 55.0)
	if float(wd().werte.get(nm, 0.0)) != 70.0:
		f.append("wett max %s" % [wd().werte])
	test_plus = 0
	# Update 117: Team-Ziele der Woche
	main.prog.erase("wett")
	var tz: Array = team().get("ziele", [])
	if tz.size() != 3:
		f.append("team ziele %s" % [tz])
	else:
		var a0 := int(main.beute.daten(nm).n)
		var g0 := int(main.inv.get(1, {}).get("gold", 0))
		for z in tz:
			team_add(str(z.k), float(z.ziel))
		if not team().get("alle", false) or int(main.inv.get(1, {}).get("gold", 0)) < g0 + 4:
			f.append("team fertig %s" % [team()])
		if int(main.beute.daten(nm).n) <= a0:
			f.append("team axt")
		if not "TEAM-ZIELE" in _team_text():
			f.append("team tafel")
	print("MP wettbewerb.gd:529 ", main.money)
	main.money = geld
	if alt == null:
		main.prog.erase("wett")
	else:
		main.prog["wett"] = alt
	sig = ""
	return f


func pruef() -> Array:
	return main.stationen._treffer(node, main.find_children("*", "MeshInstance3D", true, false), PLATZ)


func posen() -> void:
	var ma = main
	var wn: Node3D = node
	ma.shot_posen.append(["wett_brett", func():
		ma.prog["wett"] = {"woche": woche(), "werte": {"Adrian": 412.0, "Lumi": 380.0, "Bruno": 95.0}, "best": {"holz": {str(ma.local_player.player_name): 300.0}}, "sieger": [], "pokale": [], "gemeldet": {}}
		ma._pose(wn.global_transform * (BRETT + Vector3(0.0, 0.5, -4.0)), wn.global_transform * (BRETT + Vector3(0, 1.8, 0)), 0.0)])
	ma.shot_posen.append(["wett_ehrung", func():
		var pk := []
		for i in 14:
			pk.append(["Adrian" if i % 3 else "Lumi", 1 + i % 3, "holz", woche() - i])
		ma.prog["wett"] = {"woche": woche(), "werte": {}, "best": {}, "sieger": [[woche() - 1, "holz", [["Adrian", 412.0], ["Lumi", 380.0], ["Bruno", 95.0]]]], "pokale": pk, "gemeldet": {}}
		sig = ""
		_anzeige()
		_ehrung_start()
		ehrung_t = 5.5
		ma._pose(wn.global_transform * (PODEST + Vector3(0.0, 0.5, -6.0)), wn.global_transform * (PODEST + Vector3(0, 1.2, 0)), 0.05)])
	ma.shot_posen.append(["wett_regal", func(): ma._pose(wn.global_transform * (REGAL + Vector3(0.0, 0.5, -3.5)), wn.global_transform * (REGAL + Vector3(0, 1.2, 0)), 0.0)])
