extends Node
## Update 163 Der Waschbär als Begleiter (tiere.gd wählt ihn aus): Er wächst mit der Freundschaft und lernt drei Sachen, indem er sie tut:
## - klauen (ab Stufe 1): verschwindet im Busch oder in den Tonnen am Tierhaus, wackelt mit dem Po und bringt Beute. Am Anfang oft Müll.
## - tragen (ab Stufe 2): schnallt sich Stämme auf den Rücken, du kannst 1 bis 3 mehr mitnehmen.
## - Bass (ab Stufe 3): spielt am Lagerfeuer auf seinem Wannen-Bass. Erst schief, dann immer besser. Ganz am Ende bekommt er einen echten.
## Host zählt die Übung in main.prog.begl[Name].ue {klau, trag, bass}. Aussehen und Töne macht jeder Rechner selbst.

var main: Node
var fk: Node
var headless := DisplayServer.get_name() == "headless"
var node: Node3D
const LP := preload("res://lagerplan.gd")
const GLB := "res://models/affendorf.glb"
const PLATZ := AABB(Vector3(-0.5, 0.1, -0.5), Vector3(1.9, 1.3, 1.0))
const LERNEN := {"klau": "Klauen", "trag": "Tragen", "bass": "Bass spielen"}
const AB := {"klau": 1, "trag": 2, "bass": 3}   # Freundschafts-Stufe
const SCHRITTE := [0, 3, 9, 18, 30]              # Übungen für Können 1..5
const TRAG := [0, 1, 1, 2, 2, 3]
const KOENNEN := {"klau": ["", "findet meistens Müll", "findet auch mal was Gutes", "kennt jede Tonne", "flinke Pfoten", "Meisterdieb"],
	"trag": ["", "trägt 1 Stamm, stöhnt laut", "trägt 1 Stamm", "trägt 2 Stämme", "trägt 2 Stämme und pfeift", "trägt 3 Stämme"],
	"bass": ["", "klingt nach Magenknurren", "trifft jeden zweiten Ton", "man erkennt das Lied", "groovt richtig", "Ronny ist neidisch"]}
const SCHILD := preload("res://waschschild.gd")   # Update 217: er redet nur mit Schildern
const SCHWUNG := preload("res://schwung.gd")
const MUELL := ["Quatsch2", "Quatsch3", "Quatsch6", "PappFisch"]
const TAG_MAX := 30
const FEUER_R := 11.0
const LAUF := [0, 0, 7, 0, 5, 7, 10, 7]          # Basslauf in Halbtönen

var tonnen: Array = []
var deckel: Array = []
var klapper := 0.0
var takt := 0.0
var cd := {}               # Host: Name -> Sekunden bis zur nächsten Tour
var tour := {}             # alle: Name -> {t, ort, was, item}
var ueb := {}              # Host: Name -> {trag, bass} angefangene Sekunden


func bauen() -> void:
	node = Node3D.new()
	node.name = "WaschbaerTonnen"
	var r: float = LP.dreh("Tierhaus")
	node.position = LP.ort("Tierhaus") + Basis(Vector3.UP, r) * Vector3(0.75, 0, -2.0)
	node.position.y = 0.0
	node.rotation.y = r
	main.add_child(node)
	for i in 2:
		var t := MeshInstance3D.new()
		t.mesh = main.glb_mesh(GLB, "Tonne")
		t.position = Vector3(0.9 * i, 0, 0)
		t.rotation.y = i * 1.3
		node.add_child(t)
		var d := MeshInstance3D.new()
		d.mesh = main.glb_mesh(GLB, "TonneDeckel")
		d.position = Vector3(0.9 * i, 0.92, 0.0) if i == 0 else Vector3(1.3, 0.0, -0.1)
		if i == 1:  # einer lehnt schon an der Tonne
			d.position = Vector3(0.9, 0.42, -0.46)
			d.rotation = Vector3(-PI / 2 + 0.12, 0, 0)
		node.add_child(d)
		tonnen.append(t)
		deckel.append(d)
	fk.kollision(node, [[Vector3(1.7, 0.95, 0.8), Vector3(0.45, 0.47, 0)]])


# ---------------------------------------------------------------- Können

func eintrag(wer: String) -> Dictionary:
	var e: Dictionary = main.prog.get("begl", {}).get(wer, {})
	return e if str(e.get("a", "")) == "waschbaer" else {}


## Können 0 (noch nicht gelernt) bis 5
func kann(wer: String, was: String) -> int:
	var e := eintrag(wer)
	if e.is_empty() or main.tiere.stufe(e) < int(AB[was]):
		return 0
	var n := float(e.get("ue", {}).get(was, 0.0))
	return SCHRITTE.filter(func(s): return n >= float(s)).size()


## So viel mehr Holz passt mit (main.bag_cap, auf allen Rechnern gleich)
func extra_platz(peer: int) -> int:
	if main.prog.get("begl", {}).is_empty():
		return 0
	var wer: String = main._pname(peer)
	var e := eintrag(wer)
	return TRAG[kann(wer, "trag")] if not e.is_empty() and float(e.get("g", 0.0)) >= 25.0 else 0


func effekt(wer: String) -> String:
	var l := []
	for k in LERNEN:
		var n := kann(wer, k)
		l.append("%s: %s" % [tr(LERNEN[k]), tr(KOENNEN[k][n]) if n > 0 else tr("lernt er ab Freundschaft %d") % AB[k]])
	return "\n".join(l)


## Host: eine Übung mehr
func ueben(wer: String, was: String, n := 1.0) -> void:
	var vor := kann(wer, was)
	if vor == 0:
		return
	var e: Dictionary = main.prog.begl[wer]
	var u: Dictionary = e.get("ue", {})
	u[was] = minf(float(u.get(was, 0.0)) + n, 99.0)
	e["ue"] = u
	if kann(wer, was) > vor:
		main._send_team(0, "%s hat geübt! %s: %s." % [str(e.get("n", "Der Waschbär")), {"klau": "Klauen", "trag": "Tragen", "bass": "Bass spielen"}[was], KOENNEN[was][kann(wer, was)]])
		main.sync_prog.rpc(main.prog)
		var p = _spieler(wer)
		if p:
			main.tiere.happy_fx.rpc(p.peer_id, "")


func _spieler(wer: String) -> Node:
	for p in main.players_node.get_children():
		if p.player_name == wer:
			return p
	return null


# ---------------------------------------------------------------- Host

func _host(dt: float) -> void:
	var jetzt := Time.get_ticks_msec()
	for p in main.players_node.get_children():
		var wer: String = p.player_name
		if eintrag(wer).is_empty():
			continue
		var u: Dictionary = ueb.get_or_add(wer, {"trag": 0.0, "bass": 0.0})
		var bei_tonnen: bool = main._flat(p.global_position).distance_to(node.global_position) < 9.0
		var fleissig: bool = jetzt - int(main.last_hit.get(p.peer_id, -99999)) < 25000
		if kann(wer, "klau") > 0 and (fleissig or bei_tonnen):
			cd[wer] = float(cd.get(wer, 20.0)) - dt * (1.6 if bei_tonnen else 1.0)
			if float(cd[wer]) <= 0.0:
				cd[wer] = randf_range(75.0, 110.0) - 7.0 * kann(wer, "klau")
				los(p, bei_tonnen)
		if kann(wer, "trag") > 0 and int(main.carry.get(p.peer_id, 0)) >= 3 and fleissig:
			u.trag += dt
			if u.trag > 45.0:
				u.trag = 0.0
				ueben(wer, "trag")
		if kann(wer, "bass") > 0 and am_feuer(p):
			u.bass += dt
			if u.bass > 20.0:
				u.bass = 0.0
				ueben(wer, "bass")


## Host: der Waschbär geht auf Beutezug
func los(p: Node, tonne: bool) -> String:
	var wer: String = p.player_name
	var k := kann(wer, "klau")
	var item := ""
	if randf() < 0.35 + 0.13 * k and fk.heute_frei(p.peer_id, "waschklau", TAG_MAX):
		fk.heute_plus(p.peer_id, "waschklau")
		item = ["banane", "banane", "kokos", "kokos", "melone", "harz"].pick_random()
	var a := randf() * TAU
	var ort: Vector3 = node.global_position + Basis(Vector3.UP, node.rotation.y) * Vector3(0, 0, -1.0) if tonne else main._flat(p.global_position) + Vector3(cos(a), 0, sin(a)) * 5.0
	tour_fx.rpc(wer, ort, item, randi() % MUELL.size(), tonne)
	ueben(wer, "klau")
	if item != "":
		var peer: int = p.peer_id
		get_tree().create_timer(6.0).timeout.connect(func():
			if main._player(peer):
				main._give(peer, item, 1))
	return item


@rpc("authority", "call_local", "reliable")
func tour_fx(wer: String, ort: Vector3, item: String, muell: int, tonne: bool) -> void:
	tour[wer] = {"t": 0.0, "ort": ort, "item": item, "muell": muell, "tonne": tonne}


# ---------------------------------------------------------------- Aussehen (tiere._comp_node / _comp_tick)

func am_feuer(p: Node3D) -> bool:
	return main._flat(p.global_position).distance_to(main.FIRE_POS) < FEUER_R


func bauen_figur(root: Node3D) -> Node3D:
	var v := Node3D.new()
	root.add_child(v)
	var teile := {}
	for t in ["WbKoerper", "WbKopf", "WbSchwanz", "WbBeinVL", "WbBeinVR", "WbBeinHL", "WbBeinHR"]:
		var mi := MeshInstance3D.new()
		mi.mesh = main.glb_mesh(GLB, t)
		mi.position = main.glb_pos(GLB, t)
		mi.visibility_range_end = 70.0
		v.add_child(mi)
		teile[t] = mi
	var st := []
	for i in 3:  # Stämme auf dem Rücken
		var l := MeshInstance3D.new()
		l.mesh = main.log_mesh
		l.material_override = main.log_mat
		l.scale = Vector3.ONE * 0.62
		l.rotation = Vector3(PI / 2, 0, 0)
		l.position = Vector3([-0.13, 0.13, 0.0][i], [0.74, 0.74, 0.95][i], 0.03)
		l.visible = false
		v.add_child(l)
		st.append(l)
	var maul := MeshInstance3D.new()
	maul.position = Vector3(0, -0.02, -0.38)
	teile.WbKopf.add_child(maul)
	maul.visible = false
	var bass := MeshInstance3D.new()
	root.add_child(bass)
	bass.visible = false
	v.set_meta("t", teile)
	v.set_meta("staemme", st)
	v.set_meta("maul", maul)
	v.set_meta("bass", bass)
	return v


func tick(c: Dictionary, p: Node3D, e: Dictionary, delta: float) -> void:
	var wer: String = p.player_name
	var n: Node3D = c.node
	var v: Node3D = c.mesh
	var tl: Dictionary = v.get_meta("t")
	var ts := Time.get_ticks_msec() * 0.001
	var g := float(e.get("g", 0.0))
	var sk: float = 0.62 + 0.1 * main.tiere.stufe(e)  # wächst sichtbar mit der Freundschaft
	v.scale = v.scale.lerp(Vector3.ONE * sk, minf(1.0, delta * 3.0))
	var yaw: float = p.yaw if "yaw" in p else 0.0
	var ziel: Vector3 = p.global_position + Basis(Vector3.UP, yaw) * (Vector3(-1.4, 0, 1.6) if g < 25.0 else Vector3(-1.4, 0, 0.3))
	var to: Dictionary = tour.get(wer, {})
	var graebt := false
	var traegt := false
	var bass_an := false
	if not to.is_empty():
		to.t += delta
		if to.t < 4.2:
			ziel = Vector3(to.ort.x, p.global_position.y, to.ort.z)
			graebt = main._flat(n.global_position).distance_to(to.ort) < 0.5
			if graebt and fmod(to.t, 0.35) < delta:
				main.chips(n.global_position + Vector3(0, 0.3, 0), Color(0.45, 0.6, 0.3) if not to.tonne else Color(0.6, 0.5, 0.4), 6)
				if to.tonne:
					klapper = 0.4
					main.play_sfx("klack", n.global_position, -6.0, randf_range(1.2, 1.7))
		elif to.t < 7.0:
			traegt = true
			if not to.has("satz") and to.t > 5.6:
				to["satz"] = true
				var sc: Label3D = c.get("schild") if is_instance_valid(c.get("schild")) else SCHILD.neu(main, n, Vector3(0.18, 0.55, 0))
				c["schild"] = sc
				sc.text = tr("%s. Lag da so rum.") % tr(main.ITEMS[to.item].name) if to.item != "" else tr(["Ein Stiefel. Nur links.", "Ein Eimer. Mit Loch. Gern geschehen.", "Ein Pömpel. Frag nicht.", "Ein Fisch aus Pappe. Schmeckt auch so."][to.muell])
				sc.visible = true
				get_tree().create_timer(4.5).timeout.connect(func():
					if is_instance_valid(sc):
						sc.visible = false)
		else:
			tour.erase(wer)
	elif kann(wer, "bass") > 0 and am_feuer(p) and p.velocity.length() < 0.5:
		var w := atan2(p.global_position.z - main.FIRE_POS.z, p.global_position.x - main.FIRE_POS.x) + 0.35
		ziel = main.FIRE_POS + Vector3(cos(w), 0, sin(w)) * maxf(3.2, main._flat(p.global_position).distance_to(main.FIRE_POS) - 0.6)
		ziel.y = p.global_position.y
		bass_an = main._flat(n.global_position).distance_to(main._flat(ziel)) < 0.4
	var alt := n.global_position
	var weg := ziel - alt
	var d: float = main._flat(weg).length()
	var np: Vector3 = ziel if d > 25.0 else main.lplan.geh(c, alt, Vector3(ziel.x, alt.y, ziel.z), minf(d, delta * (3.0 + d * 2.6)), delta, true)
	np.y = lerpf(alt.y, p.global_position.y, minf(1.0, delta * 8.0)) if d < 25.0 else ziel.y
	c.t = maxf(0.0, float(c.t) - delta)
	n.global_position = np
	var tempo: float = main._flat(np - alt).length() / maxf(delta, 0.001)
	var lauf := tempo > 0.35
	if lauf:
		n.rotation.y = lerp_angle(n.rotation.y, atan2(-weg.x, -weg.z), minf(1.0, delta * 9.0))
	elif bass_an:
		n.rotation.y = lerp_angle(n.rotation.y, main._yaw_to(n.global_position, main.FIRE_POS), minf(1.0, delta * 6.0))
	_haltung(c, v, tl, delta, {"tempo": tempo, "lauf": lauf, "graebt": graebt, "bass": bass_an, "auf": bass_an or float(c.t) > 0.0, "g": g, "sk": sk, "ts": ts, "satt": traegt})
	var maul: MeshInstance3D = v.get_meta("maul")
	if maul.visible != traegt:
		maul.visible = traegt
		if traegt:
			if to.item != "":
				main.item_modell(maul, to.item, 0.5)
			else:
				maul.mesh = main.glb_mesh(GLB, MUELL[to.muell])
				maul.scale = Vector3.ONE * 0.7
	var platz: int = TRAG[kann(wer, "trag")] if g >= 25.0 and not bass_an and int(main.carry.get(p.peer_id, 0)) > 0 else 0
	var st: Array = v.get_meta("staemme")
	for i in 3:
		st[i].visible = i < platz
	_bass(c, v, wer, bass_an, ts, sk)
	c.light.visible = main.is_night()
	c.glow.visible = c.light.visible
	c.lbl.text = "%s  (%s)" % [str(e.get("n", "")), main.tiere.laune_wort(g)]


## Laufen, Graben, Aufstehen und was ein Waschbär so macht, wenn er wartet. c merkt sich Schritt und Schwung
func _haltung(c: Dictionary, v: Node3D, tl: Dictionary, delta: float, l: Dictionary) -> void:
	var ts: float = l.ts
	var sk: float = l.sk
	var tempo: float = lerpf(float(c.get("tempo", 0.0)), l.tempo, minf(1.0, delta * 12.0))
	c["tempo"] = tempo
	if not c.has("schwung"):
		c["schwung"] = SCHWUNG.new()
	var s: SCHWUNG = c.schwung
	s.tick(delta, tempo, v.global_rotation.y)
	var renn := smoothstep(3.0, 6.0, tempo)
	var weit := clampf(0.4 + tempo * 0.08, 0.0, 0.85) * minf(1.0, tempo * 2.0)
	var ph := float(c.get("ph", 0.0)) + delta * SCHWUNG.takt(tempo, 0.34 * sk, maxf(weit, 0.3), 1.5 + 0.5 * renn)   # mitzählen: Zeit mal Tempo sprang bei jedem Tempowechsel
	c["ph"] = ph
	var beine := [tl.WbBeinVL, tl.WbBeinVR, tl.WbBeinHL, tl.WbBeinHR]
	var trab := [0.0, PI, PI, 0.0]
	var galopp := [0.0, 0.5, PI - 0.3, PI + 0.2]
	# Pause: nach einer Weile putzt er sich, macht Männchen, kratzt sich oder setzt sich hin
	var pause: float = 0.0 if l.lauf or l.graebt or l.auf or l.satt else float(c.get("pause", 0.0)) + delta
	c["pause"] = pause
	var was: String = ["", "maennchen", "putzt", "", "kratzt", "sitzt"][int(pause / 3.6) % 6] if pause > 0.0 else ""
	var auf := 1.0 if l.auf or was in ["maennchen", "putzt"] else 0.0   # stellt sich auf die Hinterbeine
	var hockt := 1.0 if was in ["kratzt", "sitzt"] else 0.0
	var k := minf(1.0, delta * 7.0)
	v.rotation.x = lerpf(v.rotation.x, 1.05 if auf > 0.0 else (-0.55 if l.graebt else 0.5 * hockt + 0.08 * renn * sin(ph + 0.4)) + s.nick * 0.6, k if auf + hockt > 0.0 or not l.lauf else minf(1.0, delta * 16.0))
	v.position.y = lerpf(v.position.y, 0.3 * sk if auf > 0.0 else (-0.36 * sk * (1.0 - cos(weit * sin(ph))) * (1.0 - renn) if l.lauf else -0.03 * hockt), k) + (absf(sin(ph)) * (0.03 + 0.05 * renn) * minf(1.0, tempo) * k * 2.0 if l.lauf else 0.0)
	v.rotation.z = sin(ts * 15.0) * 0.12 if l.graebt else (sin(ph) * 0.05 * minf(1.0, tempo) + s.gier * 0.25)
	for i in 4:
		var x: float = sin(ph + lerpf(trab[i], galopp[i], renn)) * weit if l.lauf else (sin(ts * 17.0 + PI * i) * 0.6 if l.graebt and i < 2 else 0.0)
		if auf > 0.0:
			x = -1.0 if i > 1 else 0.5
			if was == "putzt" and i < 2:   # reibt die Pfoten aneinander, wie Waschbären eben sind
				x = 0.95 + sin(ts * 13.0 + PI * i) * 0.28
			elif i == 1:
				x = 0.35 + (sin(ts * 6.0) * 0.35 if l.bass else 0.0)
		elif hockt > 0.0:
			x = 0.9 if i > 1 else -0.35
			if was == "kratzt" and i == 3:
				x = 1.5 + sin(ts * 24.0) * 0.3
		beine[i].rotation.x = x if l.lauf else lerpf(beine[i].rotation.x, x, minf(1.0, delta * 14.0))
	var kopf := Vector3(-0.75 * auf - 0.4 * hockt + (0.3 if l.g < 25.0 else 0.0), sin(ts * 0.8) * 0.3 if not l.bass else sin(ts * 3.0) * 0.12, 0)
	match was:
		"maennchen":   # schaut sich um, erst links, dann rechts
			kopf.y = 0.6 * signf(sin(ts * 1.7))
		"putzt":
			kopf = Vector3(-1.0 + sin(ts * 6.5) * 0.06, 0, 0.1)
		"kratzt":
			kopf.z = -0.35
	if l.lauf:
		kopf += Vector3(-0.08 * sin(2.0 * ph - 0.8) * minf(1.0, tempo * 0.4), 0, 0)
	kopf += Vector3(-s.nick * 0.9, s.gier * 0.8, 0)
	tl.WbKopf.rotation = (tl.WbKopf.rotation as Vector3).lerp(kopf, minf(1.0, delta * 11.0))
	# der Schwanz federt nach, bei guten Freunden wedelt er
	var wedelt := sin(ts * (9.0 if l.g >= 60.0 else 2.0)) * (0.35 if l.g >= 25.0 else 0.08) if not l.lauf else sin(ph - 0.9) * 0.3
	tl.WbSchwanz.rotation = (tl.WbSchwanz.rotation as Vector3).lerp(Vector3(-0.5 * auf - s.nick * 1.2 + 0.18 * renn * sin(2.0 * ph), wedelt - s.gier * 1.1, 0), minf(1.0, delta * 10.0))


## Bass am Feuer: Wannen-Bass, mit Können 5 ein echter Kontrabass. Falsche Töne werden mit jeder Stufe seltener
func _bass(c: Dictionary, v: Node3D, wer: String, an: bool, ts: float, sk: float) -> void:
	var b: MeshInstance3D = v.get_meta("bass")
	b.visible = an
	if not an:
		return
	var k := kann(wer, "bass")
	var echt := k >= 5
	if b.get_meta("k", -1) != int(echt):
		b.set_meta("k", int(echt))
		b.mesh = main.glb_mesh("res://models/dorf.glb", "Kontrabass") if echt else main.glb_mesh(GLB, "WannenBass")
	b.position = Vector3(0.1, 0, -0.42 * sk - 0.1)
	b.rotation = Vector3(0, 0, 0.12)
	b.scale = Vector3.ONE * (0.55 if echt else 0.95) * sk
	var schlag := int(ts / 0.42)
	if schlag == int(c.get("schlag", -1)):
		return
	c["schlag"] = schlag
	if main.juke and main.juke.playing or (k < 3 and schlag % 2 == 1):  # die Band hat Vorrang, dann spielt er nur so mit
		return
	var ton: int = LAUF[schlag % LAUF.size()]
	var rng := randf()
	if rng < 0.55 - 0.13 * k:
		ton += [-1, 1, 3, -4, 6].pick_random()  # daneben
	main.play_sfx("kontrabass", b.global_position, -7.0, pow(2.0, ton / 12.0) * (1.0 + randf_range(-0.03, 0.03) * (5 - k) / 4.0), true)


func _process(delta: float) -> void:
	if node == null or not main.in_game or main.prog.is_empty():
		return
	if multiplayer.is_server():
		takt += delta
		if takt >= 1.0:
			_host(takt)
			takt = 0.0
	if klapper > 0.0:
		klapper = maxf(0.0, klapper - delta)
		var t := Time.get_ticks_msec() * 0.03
		tonnen[0].rotation.z = sin(t) * 0.05 * klapper * 2.0
		deckel[0].position.y = 0.92 + absf(sin(t * 1.3)) * 0.14 * klapper * 2.0
		deckel[0].rotation.z = sin(t * 1.3) * 0.2 * klapper


# ---------------------------------------------------------------- Prüfen

func target(_pos: Vector3) -> Array:
	return []


func prompt(_t: Array) -> String:
	return ""


func use(_t: Array) -> void:
	pass


func innen_check() -> Array:
	return []


func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("begl", null)
	var wer: String = main._pname(1)
	main.prog["begl"] = {wer: {"a": "waschbaer", "g": 80.0, "f": 0, "n": "Ringo"}}
	if kann(wer, "klau") != 1 or kann(wer, "trag") != 0 or extra_platz(1) != 0:
		f.append("waschbaer anfang")
	var voll: int = main.bag_cap(1)
	main.prog.begl[wer].f = 25
	if main.bag_cap(1) != voll + 1:
		f.append("waschbaer traegt %d" % (main.bag_cap(1) - voll))
	for i in 30:
		ueben(wer, "trag")
	if kann(wer, "trag") != 5 or extra_platz(1) != 3:
		f.append("waschbaer uebung %d" % kann(wer, "trag"))
	main.prog.begl[wer].g = 5.0
	if extra_platz(1) != 0:
		f.append("waschbaer traurig")
	main.prog.begl[wer].a = "katze"
	if kann(wer, "klau") != 0:
		f.append("waschbaer andere art")
	if alt == null:
		main.prog.erase("begl")
	else:
		main.prog["begl"] = alt
	return f


func posen() -> void:
	var ma = main
	var sp: Array = ma.shot_posen
	sp.append(["waschbaer", func():
		ma.day_time = 0.45
		ma.prog["begl"] = {ma.my_name: {"a": "waschbaer", "g": 90.0, "f": 9, "n": "Ringo"}}
		ma._pose(node.global_transform * Vector3(-0.8, 0.5, -6.0), node.global_transform * Vector3(-0.8, 0, -20.0), -0.25)
		if ma.local_player.first_person:
			ma.local_player.toggle_view()
		await ma.get_tree().create_timer(1.5).timeout])
	sp.append(["waschbaer_tonne", func():
		ma._pose(node.global_transform * Vector3(1.6, 0.5, -3.4), node.global_position, -0.2)
		tour_fx(ma.my_name, node.global_transform * Vector3(0, 0, -1.0), "banane", 0, true)
		await ma.get_tree().create_timer(2.4).timeout])
	sp.append(["waschbaer_traegt", func():
		ma.prog.begl[ma.my_name]["f"] = 25
		ma.prog.begl[ma.my_name]["ue"] = {"trag": 30, "bass": 3}
		ma.carry[1] = 5
		ma._pose(node.global_transform * Vector3(0.0, 0.5, -8.0), node.global_transform * Vector3(4.0, 0, -8.0), -0.2)
		if ma.local_player.first_person:
			ma.local_player.toggle_view()
		await ma.get_tree().create_timer(2.0).timeout])
	sp.append(["waschbaer_bass", func():
		if not ma.local_player.first_person:
			ma.local_player.toggle_view()
		ma.carry[1] = 0
		ma._pose(ma.FIRE_POS + Vector3(-7.0, 0.5, 1.0), ma.FIRE_POS, -0.2)
		await ma.get_tree().create_timer(2.5).timeout
		var c: Dictionary = ma.tiere.comps[ma.my_name]
		ma.local_player.yaw = ma._yaw_to(ma.local_player.global_position, c.node.global_position)
		await ma.get_tree().create_timer(0.6).timeout])
