extends RefCounted
## Runde 218: Prüfbilder (--figurbild) und Selbsttest für die eigene Figur (figurbau.gd, look.gd). Im Spiel selbst läuft hiervon nichts.

const BAU := preload("res://figurbau.gd")
const L := preload("res://lookliste.gd")

## Zwölf ganz verschiedene Leute, dazu mit Absicht schwierige Mischungen (dicker Bauch mit langem Bart, Hut auf Locken ...)
const LEUTE := [
	["Holzer", {}],
	["Kugel-Karl", {"kb": 100, "kg": 30, "ks": 40, "kl": 0, "ho": 2, "ob": 2, "sc": 2, "au": 1, "na": 1, "mu": 1, "bs": 2, "hut": 7}],
	["Lange Lena", {"kb": 5, "kg": 100, "ks": 15, "kl": 100, "hut": -2, "ha": 5, "bs": 6, "bf": 4, "au": 6, "af": 2, "so": 2, "ob": 6, "ho": 1, "sc": 3, "br": 2, "na": 2, "hl": 4}],
	["Schrank-Uwe", {"kb": 40, "kg": 85, "ks": 100, "kl": 40, "ob": 5, "ho": 3, "sc": 4, "ja": 1, "hut": 6, "bf": 3, "bs": 5, "hf": 3, "au": 5, "br": 4, "nr": 2, "tat": "Axt"}],
	["Königin Mia", {"kb": 65, "kg": 45, "kl": 60, "um": 3, "ob": 7, "ho": 7, "sc": 5, "hut": -2, "ha": 4, "bs": 6, "bf": 7, "hf": 6, "af": 5, "mu": 9, "hl": 5, "bl": 1}],
	["Moosi", {"kb": 80, "kg": 10, "ks": 80, "kl": 0, "hf": 8, "bf": 8, "bs": 0, "um": 2, "ob": 8, "ho": 5, "sc": 3, "hut": 5, "au": 8, "af": 3, "na": 4}],
	["Punker Pit", {"kb": 10, "kg": 60, "ks": 60, "hut": -2, "ha": 7, "bf": 10, "bs": 6, "ja": 4, "ob": 1, "ho": 3, "ho_a": 1, "ho_m": 3, "sc": 0, "sc_a": 18, "bl": 3, "nr": 3, "mu": 3, "br": 0}],
	["Doktor Frack", {"kb": 90, "kg": 70, "ks": 30, "kl": 70, "ja": 5, "ob": 0, "ob_a": 15, "ob_m": 1, "ho": 0, "ho_a": 18, "sc": 5, "sc_a": 18, "hut": 0, "bs": 3, "bf": 6, "bl": 5, "hl": 2, "hf": 5}],
	["Regen-Rosa", {"kb": 55, "kg": 0, "ks": 0, "kl": 30, "ja": 2, "ho": 6, "sc": 2, "hut": -1, "mf": 11, "ha": 6, "bf": 2, "bs": 6, "au": 9, "af": 6, "hf": 4, "mu": 5, "hl": 1}],
	["Vampir Vlad", {"kb": 0, "kg": 90, "ks": 55, "kl": 80, "um": 5, "ob": 0, "ob_a": 18, "ob_m": 1, "ho": 0, "ho_a": 17, "sc": 0, "sc_a": 18, "hut": -2, "ha": 3, "bf": 2, "bs": 4, "hf": 1, "af": 8, "br": 4, "na": 3, "tr": 2}],
	["Tante Trude", {"kb": 100, "kg": 65, "ks": 70, "kl": 35, "ja": 6, "ob": 3, "ho": 5, "sc": 6, "hut": 10, "ha": 8, "bf": 5, "bs": 6, "bl": 4, "hf": 0, "so": 1, "mu": 2, "hand": 2}],
	["Taucher Tom", {"kb": 30, "kg": 40, "ks": 90, "kl": 10, "ob": 4, "ob_a": 7, "ho": 1, "ho_m": 9, "sc": 7, "bl": 6, "hut": -1, "mf": 3, "bs": 1, "bf": 9, "hf": 9, "au": 10, "mu": 8, "ja": 7}],
]
const HOEHE := 90.0     # über dem Wald, vor einer glatten Wand

var main: Node
var kam: Camera3D
var o := Vector3.ZERO
var rennt := false


func posen(m: Node) -> void:
	main = m
	o = main._flat(main.CENTER) + Vector3(0, HOEHE, 0)
	main.day_time = 0.42
	main._box(Vector3(40, 1, 30), o + Vector3(0, -0.5, 0), Color(0.55, 0.62, 0.42), main)
	main._box(Vector3(40, 16, 0.5), o + Vector3(0, 7, 5.5), Color(0.72, 0.8, 0.86), main)
	kam = Camera3D.new()
	kam.fov = 34.0
	main.add_child(kam)
	main.prog["look"] = {}
	main.prog["bart"] = {"Kugel-Karl": 0, "Moosi": 400, "Holzer": 100, "Schrank-Uwe": 0}
	for i in LEUTE.size():
		var p: Node3D = main._spawn_player(201 + i)
		p.player_name = LEUTE[i][0]
		p.collision_layer = 0
		main.prog.look[LEUTE[i][0]] = LEUTE[i][1]
		p._apply_skin(i % main.SKINS.size())
		for l in p.find_children("*", "Label3D", true, false):
			l.get_parent().visible = false
	main.get_tree().process_frame.connect(_takt)
	for g in 2:
		for z in ["vorn", "seite", "hinten", "last", "rennen", "hacken", "sitzen", "reiten", "gitarre", "camp", "holz", "jubel", "gesicht"]:
			main.shot_posen.append(["figur_%s_%d" % [z, g], _bild.bind(z, g)])
	main.shot_posen.append(["figur_alle", _bild.bind("alle", 0)])
	for was in STREIFEN:
		main.shot_posen.append(["zug_" + was, _streifen.bind(was)])
	main.shot_posen.append(["zug_tiere", _tiere])
	for s in 2:
		main.shot_posen.append(["figur_wand%d" % s, _wand.bind(-1.0 if s == 0 else 1.0)])


## Update 214: Bildfolgen. Dieselbe Figur zwölfmal nebeneinander, jede ein Stück weiter in der Bewegung: [Start in Sekunden, Abstand, Meter je Sekunde]
const STREIFEN := {"gehen": [2.0, 0.06, 2.5], "laufen": [2.0, 0.042, 6.5], "rennen": [2.0, 0.037, 10.5], "seite": [2.0, 0.06, 5.0], "halt": [1.0, 0.045, 0.0], "hacken": [2.0, 0.04, 0.0],
	"springen": [1.0, 0.09, 0.0], "tragen": [2.0, 0.06, 5.0], "sitzen": [2.0, 0.5, 0.0], "jubel": [0.05, 0.07, 0.0], "pausen": [2.2, 0.0, 0.0], "reden": [1.0, 0.05, 0.0]}
const DT := 1.0 / 60.0


func _streifen(was: String) -> void:
	await _bild("vorn", 0)
	var st: Array = STREIFEN[was]
	var t0 := Time.get_ticks_usec()
	var n := 0
	for i in LEUTE.size():
		var p: Node3D = main._player(201 + i)
		p.set_physics_process(false)
		p.player_name = "Holzer"
		p.kleiden(main.look.aussehen("Holzer", 0, p))
		p.yaw = {"hacken": -1.1, "springen": -1.1, "seite": 0.0, "pausen": 0.0, "reden": 0.0, "sitzen": -0.6, "jubel": -0.3}.get(was, -PI / 2)
		main.carry[p.peer_id] = 3 if was == "tragen" else 0
		main.rucksack3d.am_guertel[p.peer_id] = []
		p.chopping = false
		p.walk_t = 0.0
		var ziel: float = st[0] + st[1] * i
		var t := 0.0
		p.position = o + Vector3(0, 0, 3)
		while t < ziel:
			t += DT
			var v: float = st[2]
			if was == "halt":
				v = 8.0 if t < 1.0 else 0.0
			p.position += Vector3(1, 0, 0) * v * DT
			if was == "springen":
				var u := t - 1.0
				p.position.y = o.y + maxf(0.0, 5.5 * u - 8.0 * u * u) if u > 0.0 else o.y
			p.chopping = was == "hacken"
			p.idle_next = 99.0
			p.idle_t = t
			p.idle_kind = "sitzen" if was == "sitzen" else (["", "schulter", "gaehnen", "pfeifen", "strecken", "kratzen", "bart", "wippen", "fliege", "schauen", "schulter", "schauen"][i] if was == "pausen" else "")
			if was == "jubel" and t <= DT:
				p.cheer_t = 1.1
			if was == "reden" and p.get("bew"):
				p.bew.redet = 1.0
			p._update_visuals(DT)
			n += 1
		var y: float = p.position.y - o.y
		p.position = o + Vector3((5.5 - i) * 1.15, y, 0)
	var us := float(Time.get_ticks_usec() - t0) / maxi(1, n)
	t0 = Time.get_ticks_usec()
	var x := 0.0
	for i in 200000:
		x += sin(x + i)
	print("STREIFEN %s: %.1f us je Figur und Bild, Vergleichsschleife %.1f ms" % [was, us, (Time.get_ticks_usec() - t0) * 0.001])  # Rechner sind verschieden schnell
	kam.fov = 34.0
	kam.look_at_from_position(o + Vector3(0, 1.9, -13.2), o + Vector3(0, 1.0, 0), Vector3.UP)
	await main.get_tree().create_timer(0.4).timeout


## Oben Waschbären, darunter Affen, jedes ein Stück weiter in der Bewegung
func _tiere() -> void:
	await _bild("vorn", 0)
	for i in LEUTE.size():
		main._player(201 + i).position.y = -50.0
	var wb: Node = main.funktionen.waschbaer
	for i in 8:
		var steht: bool = i > 3
		var x := (3.5 - i) * 1.6
		var n := _halt(Vector3(x, 1.9, 1.5), -PI / 2 if not steht else -0.5)
		var v: Node3D = wb.bauen_figur(n)
		var c := {"pause": 3.6 * (i - 3) - 1.0} if steht else {}
		var affe := {"parts": {}, "vis": Node3D.new(), "node": _halt(Vector3(x, 0, 0), -PI / 2 if not steht else -0.5), "hop": float(i), "tempo": 0.0, "hold": i == 3}
		affe.node.add_child(affe.vis)
		for pn in ["AffeKoerper", "AffeKopf", "AffeArmL", "AffeArmR", "AffeBeinL", "AffeBeinR", "AffeSchwanz"]:
			var mi := MeshInstance3D.new()
			mi.mesh = main.glb_mesh("res://models/affe.glb", pn)
			mi.position = main.glb_pos("res://models/affe.glb", pn)
			affe.vis.add_child(mi)
			affe.parts[pn] = mi
		for k in 60 + i * 5:
			wb._haltung(c, v, v.get_meta("t"), DT, {"tempo": 0.0 if steht else 5.5, "lauf": not steht, "graebt": false, "bass": false, "auf": false, "g": 70.0, "sk": 1.0, "ts": k * DT, "satt": false})
			affe.tempo = 0.0 if steht else 6.0
			if steht:
				main.affen.rast(affe, DT)
			else:
				main.Gang.affe(affe, DT, true)
	kam.look_at_from_position(o + Vector3(0, 2.2, -13.2), o + Vector3(0, 1.4, 0), Vector3.UP)
	await main.get_tree().create_timer(0.4).timeout


func _halt(p: Vector3, ry: float) -> Node3D:
	var n := Node3D.new()
	main.add_child(n)
	n.position = o + p
	n.rotation.y = ry
	return n


## Holzbilder im Camp (mitspieler.gd)
func _wand(seite: float) -> void:
	var mi: Node = main.funktionen.mitspieler
	var leute := {}
	for i in LEUTE.size():
		leute[LEUTE[i][0]] = {"sk": 0, "bis": "2026-12-2%d" % (i % 9), "nr": i}
	main.prog["leute"] = leute
	mi.sig = ""
	mi._auffrischen()
	kam.current = true
	kam.look_at_from_position(mi.wand.global_transform * Vector3(0, 1.8, 4.2 * seite), mi.wand.global_transform * Vector3(0, 1.4, 0), Vector3.UP)
	await main.get_tree().create_timer(3.0).timeout


func _bild(was: String, g: int) -> void:
	main.open_overlay("")
	for c in main.get_tree().root.find_children("*", "CanvasLayer", true, false):
		c.visible = false
	var lp: Node = main.local_player
	lp.position = o + Vector3(0, 1, 14)
	lp.set_physics_process(false)
	lp.model.visible = false
	var camp: Node = main.funktionen.campmusik
	camp.haelt.clear()
	main.hotbar.hand.clear()
	var breit := 1.55 if was in ["reiten", "gitarre", "camp"] else 1.25
	for i in LEUTE.size():
		var p: Node3D = main._player(201 + i)
		var hier: bool = i / 6 == g or was == "alle"
		var x := (i % 6 - 2.5) * breit if was != "alle" else (i - 5.5) * 1.25
		var ort := o + Vector3(-x, 0, 0) if hier else o + Vector3(0, -40, 0)
		p.position = ort
		p.target_pos = ort
		p.yaw = {"seite": -PI / 2, "hinten": PI, "rennen": -0.9, "hacken": 0.6, "sitzen": 0.7, "reiten": 0.8, "gitarre": 0.35, "camp": -0.5, "holz": 0.8 + PI, "last": PI - 0.5}.get(was, 0.25)
		p.target_yaw = p.yaw
		p.chopping = was == "hacken"
		p.hub = 0.0
		p.idle_t = 0.0
		p.idle_kind = "sitzen" if was == "sitzen" else ""
		p.idle_next = 99.0
		p.riding = was == "reiten"
		p.reittier = ["kapi", "strauss", "troedel"][i % 3]
		p.cheer_t = 9.0 if was == "jubel" else 0.0
		main.carry[p.peer_id] = 5 if was == "holz" else 0
		main.rucksack3d.am_guertel[p.peer_id] = ["kokos", "melone", "banane", "gold", "juwel", "grillfisch"] if was in ["holz", "hinten", "vorn"] else []
		main.hotbar.hand[p.peer_id] = ""
		var last: Node3D = p.model.get_node_or_null("Last")
		if last:
			last.free()
		if was in ["last"]:   # Köcher und Wanderstab, wie waldlieder.gd und wanderstempel.gd sie anhängen
			last = Node3D.new()
			last.name = "Last"
			p.model.add_child(last)
			var ko: Node3D = main.funktionen.teil(last, "waldlieder", "Notenkoecher", Vector3.ZERO)
			ko.rotation = Vector3(0.1, PI, -0.28)
			p.am_rumpf(ko, Vector3(0.4, 0.62, 0.4))
			var st: Node3D = main.funktionen.teil(last, "stempel", "Wanderstab3", Vector3.ZERO, 0.0, 0.95)
			st.rotation = Vector3(0.12, 0, 0.1)
			p.am_rumpf(st, Vector3(-0.56, 0.42, 0.44))
		if was == "gitarre":
			camp.haelt[p.peer_id] = [0, Time.get_ticks_msec() + 99999]
		elif was == "camp":
			camp.haelt[p.peer_id] = [[1, 2, 3, camp.TROMMEL, camp.ORGEL, 2][i % 6], Time.get_ticks_msec() + 99999]
	kam.current = true
	var hoch := 1.15 if was != "reiten" else 1.6
	var weit := 7.6 if not was in ["reiten", "gitarre", "camp"] else 9.4
	if was == "alle":
		weit = 13.5
	if was == "gesicht":
		hoch = 1.72
		weit = 5.2
		kam.fov = 34.0
	kam.look_at_from_position(o + Vector3(0, hoch + 0.5, -weit), o + Vector3(0, hoch, 0), Vector3.UP)
	rennt = was == "rennen"
	await main.get_tree().create_timer(1.5).timeout


## Laufen auf der Stelle: die Figur glaubt, sie käme gerade von hinten
func _takt() -> void:
	if rennt:
		for i in LEUTE.size():
			var p: Node3D = main._player(201 + i)
			p.last_pos = p.position + p.global_basis.z * 7.0 * main.get_process_delta_time()
			p.walk_t = [1.4, 4.5, 0.6][i % 3]   # im vollen Schritt festgehalten, sonst trifft das Bild oft die Mitte


# ================================================================ Selbsttest

## Update 214: Füße bleiben am Boden und rutschen nicht, Federn kommen zur Ruhe
static func _bewegung_pruefen(main: Node) -> Array:
	var f := []
	var p = main.local_player
	if p == null:
		return f
	var b = p.bew.get_script().new(p)
	if absf(b._reicht(0.55, 0.0, 0.0) - 0.55) > 0.001 or b._reicht(0.55, 0.9, 0.9) >= 0.55 or b._reicht(0.55, 0.0, 1.2) >= 0.55:
		f.append("bewegung: Sohle am Boden")
	var s = preload("res://schwung.gd").new()
	var groesstes := 0.0
	for i in 240:
		s.tick(1.0 / 60.0, 6.0 if i > 0 and i < 60 else 0.0, 0.5 if i > 30 else 0.0)
		groesstes = maxf(groesstes, absf(s.nick))
	if groesstes < 0.05 or absf(s.nick) > 0.01 or absf(s.gier) > 0.01:
		f.append("schwung: Feder %.3f %.3f %.3f" % [groesstes, s.nick, s.gier])
	if absf(s.takt(2.0, 0.5, 0.5, 1.0) - TAU / (sin(0.5))) > 0.01 or s.takt(50.0, 0.3, 0.3) > 24.0:
		f.append("schwung: Takt")
	return f


static func selbsttest(main: Node) -> Array:
	var f := []
	var lo: Node = main.look
	var who: String = lo.ich()
	var alt := [main.prog.get("look", {}).duplicate(true), main.prog.get("look_da", {}).duplicate(true), main.money, main.unlocked_zone, main.stats.get(who, {}).duplicate()]
	f.append_array(_bewegung_pruefen(main))
	# Schichten bleiben Schichten: weiter außen bleibt bei jedem Körper weiter außen
	for b in [-1.0, 0.0, 1.0]:
		for s in [-1.0, 1.0]:
			var k := {"b": b, "s": s, "l": s * 0.12, "g": 1.0}
			for w in 16:
				for y in [0.5, 0.65, 0.8, 0.95, 1.1, 1.2]:
					var r := Vector3(cos(TAU * w / 16.0), 0, sin(TAU * w / 16.0))
					var a := BAU.rumpf(Vector3(r.x * 0.3, y, r.z * 0.22), k)
					var c := BAU.rumpf(Vector3(r.x * 0.32, y, r.z * 0.24), k)
					if (c - a).dot(r) <= 0.0:
						f.append("figur: Schicht dreht sich um %s %.2f" % [k, y])
	# Jedes Stück baut sich, mit und ohne Jacke, dick und dünn: sechs Netze, eine Fläche, nicht zu viele Dreiecke
	var viele := 0
	for e in LEUTE + range(60).map(func(i): return ["", lo.fenster.zufall().merged({"ob": i % 9, "ho": i % 8, "sc": i % 8, "ja": i % 7, "um": i % 6, "hl": i % 5, "hut": i % 13 - 2}, true)]):
		var a: Dictionary = lo.aussehen(who, 0, null, e[1])
		var n := 0
		var netze := BAU.netze(main, a)
		for t in BAU.TEILE:
			var me: ArrayMesh = netze[t]
			if me == null or me.get_surface_count() != 1 or not me.get_aabb().is_finite() or me.get_aabb().get_longest_axis_size() > 2.4:
				f.append("figur: Netz %s kaputt bei %s" % [t, e[1]])
				continue
			n += me.surface_get_array_index_len(0) / 3
		viele = maxi(viele, n)
		var kb := BAU.koerper(a)
		if absf((BAU.HUEFTE + float(kb.l)) * float(kb.g) + BAU.sitz(kb) - BAU.HUEFTE) > 0.001:
			f.append("figur: Po neben dem Sitz")
	if viele > 7000:   # Runde 222: Hüte in Kopfform, Mütze und Pony sind feiner
		f.append("figur: %d Dreiecke" % viele)
	for k in L.STUECKE:
		if L.STUECKE[k].size() != int(L.WERTE[k][0]) + 1:
			f.append("lookliste: %s hat %d Stücke" % [k, L.STUECKE[k].size()])
	for k in L.GESICHT:
		if L.GESICHT[k].size() != int(L.WERTE[k][0]) + 1:
			f.append("lookliste: %s" % k)
	# Was vom Client kommt, wird geprüft
	main.prog["look"] = {}
	main.prog["look_da"] = {}
	main.unlocked_zone = 1
	main.stats[who] = {"baeume": 0, "boss": 0, "holz": 0}
	var s: Dictionary = lo.sauber(who, {"au": 3, "kb": 101, "kg": -1, "ho": 7, "ob": 1, "um": 99, "hut": 99, "quatsch": 1, "kl": "x", "ks": NAN, "bl": 2.0, 7: 1, "tat": "Axt", "hf": 2.5, "ja": [1]})
	if s != {"au": 3, "ob": 1, "bl": 2, "tat": "Axt"}:
		f.append("look: geprüft ist %s" % s)
	lo.req_aussehen({"kb": 80, "au": 0, "ho": 2})
	if main.prog.look.get(who) != {"kb": 80, "ho": 2}:
		f.append("look: gespeichert ist %s" % main.prog.look.get(who))
	# Runde 222: freie Farbe vom Kreis, Regler, Ärmel und Tattoo, auch durch die gespeicherte Datei
	var frei: int = L.FREI + 0x12ab34
	s = lo.sauber(who, {"ob_a": float(frei), "ob": L.FREI, "tc": 2 * L.FREI, "hs": 101, "hw": 7, "tp": 3, "tg": 100, "ae": 4, "hf": L.FREI - 1})
	if s != {"ob_a": frei, "hw": 7, "tp": 3, "tg": 100} or L.farbe(L.FARBEN, frei).to_html(false) != "12ab34" or L.wert({"ob_a": frei}, "ob_a") != frei or L.wert({"ob_a": 77}, "ob_a") != 18 or L.wert({"au": frei}, "au") != 10:
		f.append("look: Farbkreis und Regler %s" % s)
	for p in 4:
		for ob in 12:
			for ja in 9:
				var d := {"ob": ob, "ja": ja}
				var ae: int = lo.fenster.aermel_fuer(p, d)
				if ae > 0 and L.arm_frei(d.merged({"ae": ae})) <= mini(p, 1) or BAU.tattoo(lo.aussehen(who, 0, null, {"tat": "Axt", "tp": p}), "ArmR" if p < 2 else "Torso") < 100.0:
					f.append("tattoo: Platz %d bei %s nicht zu sehen" % [p, d])
	# Unter dem Hut: nichts schaut oben durch, egal wie er sitzt
	for i in 60:
		var a: Dictionary = lo.aussehen(who, 0, null, {"hut": i % 10 - 1, "ha": i % 9, "bl": i % 8, "hs": (i * 37) % 101, "hw": (i * 53) % 101, "hv": (i * 71) % 101, "bs": 6})
		if a.hut == 9:
			continue
		a.extra = []      # ohne den Hut selbst
		a["hut"] = maxi(0, a.hut)
		var hin := BAU.hut_ort(a).affine_inverse()
		for p in (BAU.netze(main, a).Head as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if (hin * p).y > BAU.HUT_RAND + 0.05:   # Strähnen und Dutt stecken ein Stück im Rand
				f.append("hut: etwas schaut durch bei %s" % [a.hut])
				break
	# Kaufen: kostet einmal, gehört nur mir, Fundstücke kann man nicht kaufen
	main.money = 1.0e6
	var preis: float = lo.stueck_preis("ja", 2)
	lo.req_kauf("ja", 2)
	lo.req_kauf("ja", 2)
	lo.req_kauf("sc", 6)
	lo.req_kauf("xx", 2)
	if absf(1.0e6 - main.money - preis) > 0.01 or preis <= 0.0 or int(lo.data(who).get("ja", 0)) != 2 or main.prog.look_da.get(who) != ["ja2"] or lo.stueck_frei("Fremder", "ja", 2):
		f.append("look: Kauf %s %s" % [main.money, main.prog.look_da])
	# Fund im Baum: spätestens nach FUND_SICHER, nie doppelt
	for i in lo.FUND_SICHER * (L.funde().size() + 1):
		lo.on_fell(main._my_id())
	var da: Array = main.prog.look_da[who]
	if da.size() != 1 + L.funde().size() or L.funde().any(func(id): return da.count(id) != 1):
		f.append("look: Funde %s" % [da])
	# Alter Stand: Kommazahlen, unbekannte Sachen, und so darf er auch übers Netz (weltkopie.gd)
	main.prog["look"] = JSON.parse_string('{"%s": {"hut": 1.0, "hand": 0.0, "tat": "Anker", "gurt": 2.0, "gang": 0.0, "kap": 3.0, "au": 99.0, "ob": "x"}}' % who)
	var al: Dictionary = lo.aussehen(who)
	if al.hut != 1 or BAU.netze(main, al).size() != 6 or L.wert(al, "au") != 10 or L.wert(al, "ob") != 0:
		f.append("look: alter Stand")
	var WK := preload("res://weltkopie.gd")
	if not WK._passt({"look": {"Tom": {"hut": -1, "kb": 100, "tat": "Axt"}}, "look_da": {"Tom": ["ja2"]}}, WK.FORM) or WK._passt({"look": {"Tom": {"kb": "x"}}}, WK.FORM) or WK._passt({"look": {"Tom": {"kb": 500}}}, WK.FORM):
		f.append("look: FORM in weltkopie.gd")
	# Körperbau ändert nur das Bild
	var lp: Node = main.local_player
	lp.kleiden(lo.aussehen(who, 0, null, {"kb": 100, "kg": 100, "kl": 100}))
	var form: CapsuleShape3D = lp.get_child(0).shape
	if absf(form.radius - 0.4) + absf(form.height - 1.8) > 0.001 or absf((1.65 + (float(lp.bau.g) - 1.0) * 0.45) - 1.65) > 0.08 or lp.vorn.z > -0.05:
		f.append("figur: Körper ändert mehr als das Bild")
	main.prog["look"] = alt[0]
	main.prog["look_da"] = alt[1]
	main.money = alt[2]
	main.unlocked_zone = alt[3]
	main.stats[who] = alt[4]
	lp.kleiden(lo.aussehen(who, lp.skin, lp))
	lo.fund_n.clear()
	print("Figur: höchstens %d Dreiecke, %d Netze gemerkt" % [viele, BAU._netze.size()])
	return f


# ================================================================ Zu zweit: --host --port=N --lookzwei startet den Gast selbst

static func zweit(main: Node) -> void:
	var warte := func(s: float): await main.get_tree().create_timer(s).timeout
	while main.local_player == null:
		await warte.call(0.5)
	if main.multiplayer.is_server():
		OS.create_process(OS.get_executable_path(), ["--headless", "--path", ".", "--", "--join=127.0.0.1", "--port=%d" % main.PORT, "--lookzwei"])
	var zeit := 0.0
	while main.players_node.get_child_count() < 2 and zeit < 240.0:
		await warte.call(0.5)
		zeit += 0.5
	await warte.call(6.0)
	var gast: bool = not main.multiplayer.is_server()
	if gast:
		main.look.req_aussehen.rpc_id(1, {"kb": 100, "kg": 0, "ob": 1, "um": 3, "hut": 999, "au": 77, "ho": 2, "unfug": [1, 2], "hs": 90, "tat": "Herz", "tp": 1, "ae": 2, "tc": L.FREI + 0xff8800, "ho_a": 3 * L.FREI})
	else:
		main.look.req_aussehen({"kg": 100, "ja": 1, "hf": 4})
	await warte.call(3.0)
	for p in main.players_node.get_children():
		p.kleiden(main.look.aussehen(p.player_name, p.skin, p))   # ohne Bild macht das sonst keiner
		print("LOOKZWEI %s sieht %s: %s Bau %s" % ["Gast" if gast else "Host", p.player_name, main.look.data(p.player_name), p.bau])
	var alle: Array = main.players_node.get_children().map(func(p): return main.look.data(p.player_name))
	var ok: bool = alle.size() == 2 and alle.any(func(d): return int(d.get("kg", 0)) == 100 and int(d.get("hf", 0)) == 4) \
			and alle.any(func(d): return int(d.get("kb", 0)) == 100 and int(d.get("ob", 0)) == 1 and int(d.get("hut", -1)) != 999 and int(d.get("um", 0)) == 0 \
				and int(d.get("hs", 0)) == 90 and d.get("tat", "") == "Herz" and int(d.get("tp", 0)) == 1 and int(d.get("tc", 0)) == L.FREI + 0xff8800 and not d.has("ho_a"))  # Umhang ist noch gesperrt
	print("LOOKZWEI ENDE %s%s" % ["OK" if ok else "FAIL", " (Gast)" if gast else ""])
	await warte.call(1.0 if gast else 6.0)
	main.get_tree().quit()
