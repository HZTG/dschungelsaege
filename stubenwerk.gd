extends "res://zielmodul.gd"
## Runde 215 Das eigene Haus lebt. Wer eine Hütte hat, bekommt nach und nach Dinge hineingestellt, die von allein arbeiten und wachsen:
## - Kleiderschrank ohne Absender. Darin klopft es. Klopft man genauso oft zurück, geht dahinter ein Gang auf (sockenland.gd).
## - Zacharias, ein Zimmerbaum im Topf. Einmal am Camp-Tag gießen, nach fünf Tagen trägt er eine goldene Nuss, dann fängt er klein an. Er geht nie ein.
## - Maulwurf Murkel zieht mit seiner Werkbank ein, sobald der Gang offen ist. Jede Nacht schnitzt er etwas. Es wird nie, was es werden sollte.
## Außerdem: Möbel, die etwas können (Fisch singt, Verstärker rockt, Discokugel dreht sich).
## Host rechnet: main.prog.stube {Name: {auf: Gang offen, tag: letztes Geschenk, mt: Tag des letzten Murks, mn: wie viele, zt: zuletzt gegossen, zs: Größe 0..5, sk: gefundene Socken, st: Tag der letzten Socke}}

const GLB := "haus215"
const KANN := ["schrank", "zimmerbaum", "murkelbank", "singfisch", "verstaerker", "discokugel"]
const REIF := 5
const NUSS_LOHN := 3.0
const MURKS_LOHN := 1.5
const RUHE_S := 25.0                 # so lange ist es nach einem Klopfen still
## [das sollte es werden, das ist es geworden]
const MURKS := [["ein Stuhl", "Es ist eine Ente."], ["ein Stuhl", "Es ist eine Kartoffel. Mit Meinung."], ["ein Stuhl", "Es ist ein Löffel. Er steht wenigstens."], ["ein Stuhl", "Es ist ein Igel. Bitte nicht setzen."],
	["ein Stuhl", "Es ist eine Gießkanne, die glaubt, sie ist ein Elefant."], ["ein Stuhl", "Es ist ein Turm. Er ist nur vom Zugucken schief geworden."], ["ein Stuhl", "Es ist ein Fisch. Mit Beinen. Er wollte auch mal raus."],
	["ein Stuhl", "Es ist eine Schnecke. Sie ist nicht fertig geworden, sie war zu langsam."], ["ein Stuhl", "Es ist ein Regenwurm mit guter Haltung."]]
const NACHSCHLAG := ["Heute habe ich extra eine Ente geplant. Es ist ein Stuhl. Ein sehr kleiner. Ich habe ihn aus Versehen gegessen.", "Ich habe die ganze Nacht geschliffen. Jetzt ist nichts mehr da. Aber es war glatt!",
	"Das ist ein Zahnstocher. Er war mal ein Balken.", "Heute habe ich nur gefegt. Hier, das lag unter der Bank.", "Ich habe ein Loch geschnitzt. Du kannst es behalten.", "Das sollte ein Geschenk werden. Es ist eins!"]
const ZACHA := [["Psst. Ich bin noch ein Keim. Aber einer mit Plänen.", "Ich heiße Zacharias. Wachsen ist mein Beruf."], ["Schau, ein Blatt! Ich habe es selbst gemacht.", "Bin ich schon ein Wald?"],
	["Ich kann jetzt aus dem Fenster gucken. Draußen stehen Bäume! Größer als ich!", "Gestern war ich noch kleiner. Heute stoße ich mir bald den Kopf."], ["Kannst du bitte etwas Nettes sagen, während du gießt?", "Der Schrank hat geklopft. Ich war es nicht."],
	["Morgen passiert etwas. Ich spüre es in der Rinde.", "Ich bin aufgeregt bis in die Wurzelspitzen."], ["Tadaa! Eine goldene Nuss! Pflück sie, das kitzelt nur ein bisschen.", "Ich trage! Ich trage! Bitte einmal ernten."]]
const DURST := "Endlich! Ich habe schon mit der Lampe geredet. Die hört nie zu."
const FALSCH := ["Auf Maulwurfisch heißt das: Bitte zwei Pizzen.", "Das war fast richtig. Das heißt: Mein Ohr ist ein Käse.", "Drinnen wird geflüstert. Dann lacht jemand.", "Aus dem Schrank ruft es: Verklopft!"]
const RIFF := [[0, 0.0], [0, 0.18], [3, 0.36], [0, 0.6], [5, 0.78], [3, 1.0], [0, 1.2], [-2, 1.45], [0, 1.7], [7, 2.0], [6, 2.2], [5, 2.4], [3, 2.6], [0, 2.9]]

var bilder := {}                     # Haus -> {art: Knoten, ...} was hier zusätzlich an den Möbeln hängt
var acc := 0.0
var klopf := {}                      # Host: Haus -> [Zahl, Spieler]
var hoert := {}                      # bei mir: {i, n: gezählte Antworten, bis: ms}
var ruhe := {}                       # Haus|was -> ms
var dreht := {}                      # Haus -> true: Discokugel an
var knarz := 12.0
var gerufen := -1


# ---------------------------------------------------------------- Daten

func d_von(nm: String) -> Dictionary:
	return main.prog.get("stube", {}).get(nm, {})


func _setze(nm: String, neu: Dictionary) -> void:
	var alle: Dictionary = (main.prog.get("stube", {}) as Dictionary).duplicate()
	var d := d_von(nm).duplicate()
	d.merge(neu, true)
	alle[nm] = d
	main.prog["stube"] = alle


func tag() -> int:
	return int(main.draussen.klima.tage())


func offen() -> bool:
	return main.haus != null and main.haus.stufe(fk.ich()) >= 2


func gang_auf(nm: String) -> bool:
	return int(d_von(nm).get("auf", 0)) == 1


func hat(nm: String, k: String) -> bool:
	return (main.haus.daten(nm).get("m", {}) as Dictionary).has(k)


func murks_da(nm: String) -> bool:
	return hat(nm, "murkelbank") and int(d_von(nm).get("mt", -1)) != tag()


func durst(nm: String) -> bool:
	return hat(nm, "zimmerbaum") and int(d_von(nm).get("zt", -1)) != tag()


func reif(nm: String) -> bool:
	return int(d_von(nm).get("zs", 0)) >= REIF


## Zusatz am Schild vor dem Haus, "" = nichts Neues
func schild(nm: String) -> String:
	if murks_da(nm):
		return tr("Murkel ist fertig!")
	if durst(nm):
		return tr("Zacharias hat eine Nuss!") if reif(nm) else tr("Zacharias hat Durst!")
	return tr("Im Schrank klopft es ...") if hat(nm, "schrank") and not gang_auf(nm) else ""


# ---------------------------------------------------------------- Host: Geschenke

## Erster freier Platz für ein Möbel, hinten zuerst. [] = keiner, dann liegt es in der Möbelkiste
func freier_platz(d: Dictionary, k: String, st: int) -> Array:
	var e: Node = fk.einrichten
	for wand in [true, false]:              # erst an die Wände, nur im vollen Haus mitten ins Zimmer
		for z in range(20, -18, -2):
			for x in [0, 4, -4, 8, -8, 12, -12, 15, -15, 17, -17]:
				for r in [0, 1, 3]:
					if wand and (z < 13 if r == 0 else absi(x) < 12):
						continue
					var l := [x * 0.1, z * 0.1, r]
					if e.passt(d, k, l, st) == "":
						return l
	return []


func schenken(nm: String, k: String) -> bool:
	var d: Dictionary = main.haus.daten(nm).duplicate(true)
	var st := int(d.get("st", 0))
	if st < 2 or d.get("m", {}).has(k):
		return false
	var p: Dictionary = d.get("p", {})
	p[k] = freier_platz(d, k, st)
	d["p"] = p
	d["m"][k] = 1
	main.haus._setzen(nm, d)
	return true


## Einmal je Camp-Tag höchstens ein Geschenk. Der Schrank kommt sofort, wenn die Hütte steht
func _host() -> void:
	for p in main.players_node.get_children():
		var nm := str(p.player_name)
		var d := d_von(nm)
		if main.haus.stufe(nm) < 2 or not p.bekannt():
			continue
		var satz := ""
		if not hat(nm, "schrank"):
			if schenken(nm, "schrank"):
				satz = "In deinem Haus steht ein Kleiderschrank. Kein Absender. Und er klopft!"
		elif int(d.get("tag", -1)) == tag():
			continue
		elif not hat(nm, "zimmerbaum"):
			if schenken(nm, "zimmerbaum"):
				satz = "Durch euren Schornstein ist ein Samen in einen Topf gefallen. Er steht in deinem Haus und heißt Zacharias."
		if satz != "":
			_setze(nm, {"tag": tag()})
			main.sync_prog.rpc(main.prog)
			main._tell(int(p.peer_id), satz)


func _nah(s: int, i: int) -> bool:
	return i >= 0 and i < main.haus.grund.size() and fk.steht_bei(s, main.haus.grund[i].node, 9.0) and str(main.haus.grund[i].name) != ""


# ---------------------------------------------------------------- Schrank: klopfen

@rpc("any_peer", "call_local", "reliable")
func req_lauschen(i: int) -> void:
	var s: int = main._sender()
	if not host() or not _nah(s, i) or not hat(main.haus.grund[i].name, "schrank"):
		return
	klopf[i] = [randi_range(2, 5), s]
	klopf_fx.rpc(i, klopf[i][0], s)


@rpc("any_peer", "call_local", "reliable")
func req_antwort(i: int, n: int) -> void:
	var s: int = main._sender()
	if not host() or not _nah(s, i) or not klopf.has(i) or klopf[i][1] != s:
		return
	var richtig: bool = klopf[i][0] == n
	klopf.erase(i)
	var nm: String = main.haus.grund[i].name
	if richtig and not gang_auf(nm):
		_setze(nm, {"auf": 1})
		var neu := schenken(nm, "murkelbank")
		main.sync_prog.rpc(main.prog)
		if neu:
			main._send_team(0, "Bei %s ist ein Maulwurf eingezogen. Er heißt Murkel und hat seine Werkbank mitgebracht." % nm)
	antwort_fx.rpc(i, richtig, randi() % FALSCH.size())


@rpc("authority", "call_local", "reliable")
func klopf_fx(i: int, n: int, wer: int) -> void:
	if headless:
		return
	for k in n:
		get_tree().create_timer(0.5 + k * 0.42).timeout.connect(func(): _wackel(i, "schrank", "klopf", 0.95))
	if wer == main._my_id():
		await get_tree().create_timer(0.7 + n * 0.42).timeout
		hoert = {"i": i, "n": 0, "bis": Time.get_ticks_msec() + 9000, "ab": 0}


@rpc("authority", "call_local", "reliable")
func antwort_fx(i: int, richtig: bool, satz: int) -> void:
	if headless:
		return
	var o := _ort(i, "schrank")
	if not richtig:
		main.play_sfx("kicher", o, -4.0, 0.8)
		_sagt(i, "schrank", tr(FALSCH[satz]))
		return
	main.play_sfx("funkeln", o, -2.0)
	_sagt(i, "schrank", tr("Das ist unser Klopfen! Kommt rein, aber putzt euch die Füße ab!"))
	schrank_schiebt(i)
	main.chips(o + Vector3(0, 0.4, 0), Color(0.5, 0.35, 0.22), 26)


## Der Schrank rutscht zur Seite, dahinter leuchtet das Loch. Nach drei Sekunden steht er wieder da
func schrank_schiebt(i: int) -> void:
	var n = main.haus.grund[i].moebel.get("schrank")
	if headless or not is_instance_valid(n) or n.has_node("Loch"):
		return
	var mi: Node3D = n.get_child(0)
	var loch := Node3D.new()
	loch.name = "Loch"
	n.add_child(loch)
	for q in [[0.46, Color(0.1, 0.07, 0.06), 0.0], [0.52, Color(0.35, 1.0, 0.8), 0.01]]:
		var m := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = q[0]
		c.bottom_radius = q[0]
		c.height = 0.02
		c.radial_segments = 14
		m.mesh = c
		var st := StandardMaterial3D.new()
		st.albedo_color = q[1]
		st.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.material_override = st
		m.rotation.x = PI / 2
		m.position = Vector3(0, 0.62, 0.2 + q[2])
		loch.add_child(m)
	var tw = n.create_tween()
	main.play_sfx("creak", n.global_position, 0.0, 0.8)
	tw.tween_property(mi, "position:x", 0.62, 0.7).set_trans(Tween.TRANS_CUBIC)
	tw.tween_interval(2.4)
	tw.tween_property(mi, "position:x", 0.0, 0.6).set_trans(Tween.TRANS_CUBIC)
	tw.tween_callback(loch.queue_free)


# ---------------------------------------------------------------- Murkel und Zacharias

@rpc("any_peer", "call_local", "reliable")
func req_murks(i: int) -> void:
	var s: int = main._sender()
	if not host() or not _nah(s, i):
		return
	var nm: String = main.haus.grund[i].name
	if main._pname(s) != nm or not murks_da(nm):
		return
	var n := int(d_von(nm).get("mn", 0))
	_setze(nm, {"mt": tag(), "mn": n + 1})
	if n == MURKS.size():
		schenken(nm, "murkelstuhl")
	main.money += fk.preis(MURKS_LOHN)
	main._send_team(0, "")
	main.sync_prog.rpc(main.prog)
	murks_fx.rpc(i, n, randi() % NACHSCHLAG.size())


@rpc("authority", "call_local", "reliable")
func murks_fx(i: int, n: int, z: int) -> void:
	if headless:
		return
	var o := _ort(i, "murkelbank") + Vector3(0, 0.9, 0)
	main.play_sfx("pop", o, -2.0)
	main.chips(o, Color(0.9, 0.7, 0.42), 14)
	if n < MURKS.size():
		_sagt(i, "murkelbank", tr("Das sollte %s werden.") % tr(MURKS[n][0]) + " " + tr(MURKS[n][1]), 5.5)
	elif n == MURKS.size():
		_sagt(i, "murkelbank", tr("Es ist ... ein Stuhl! Er hat drei Beine! Ich weine nicht, das ist Sägemehl!"), 7.0)
		main.play_sfx("fanfare", o, -2.0)
		main.confetti_at(o + Vector3(0, 1, 0))
		if main.haus.grund[i].name == fk.ich():
			main.notify_local("Murkels Meisterwerk liegt in deinem Haus. Setz dich ganz vorsichtig!")
	else:
		_sagt(i, "murkelbank", tr(NACHSCHLAG[z]), 5.5)
	bilder.erase(i)


@rpc("any_peer", "call_local", "reliable")
func req_giessen(i: int) -> void:
	var s: int = main._sender()
	if not host() or not _nah(s, i):
		return
	var nm: String = main.haus.grund[i].name
	if not durst(nm):
		return
	var d := d_von(nm)
	var r := reif(nm)
	if r and main._pname(s) != nm:
		main._tell(s, "Zacharias: \"Die Nuss ist für %s. Aber danke fürs Gießen!\"" % nm)
		return
	var her := tag() - int(d.get("zt", tag() - 1))
	_setze(nm, {"zt": tag(), "zs": 1 if r else int(d.get("zs", 0)) + 1})
	if r:
		main.money += fk.preis(NUSS_LOHN)
		main._send_team(0, "")
	main.sync_prog.rpc(main.prog)
	giess_fx.rpc(i, r, her > 2)


@rpc("authority", "call_local", "reliable")
func giess_fx(i: int, geerntet: bool, lange: bool) -> void:
	if headless:
		return
	var o := _ort(i, "zimmerbaum") + Vector3(0, 0.5, 0)
	if geerntet:
		main.play_sfx("geldregen", o, -2.0)
		main.play_sfx("kicher", o, -6.0, 1.4)
		main.chips(o + Vector3(0, 0.5, 0), Color(1.0, 0.8, 0.25), 22)
		_sagt(i, "zimmerbaum", tr("Hihi, das kitzelt! So, jetzt mach ich mich klein und fange von vorn an."), 5.0)
	else:
		main.play_sfx("spritz", o, -6.0, 1.3)
		main.chips(o, Color(0.5, 0.8, 1.0), 14)
		var z: Array = ZACHA[clampi(int(d_von(main.haus.grund[i].name).get("zs", 1)), 0, REIF)]
		_sagt(i, "zimmerbaum", tr(DURST) if lange else tr(z[randi() % z.size()]), 4.5)


# ---------------------------------------------------------------- Möbel, die etwas können

@rpc("any_peer", "call_local", "reliable")
func req_spiel(i: int, k: String) -> void:
	if not host() or not k in ["singfisch", "verstaerker", "discokugel"] or not _nah(main._sender(), i) or Time.get_ticks_msec() < int(ruhe.get("%d%s" % [i, k], 0)):
		return
	ruhe["%d%s" % [i, k]] = Time.get_ticks_msec() + (800 if k == "discokugel" else 4500)
	spiel_fx.rpc(i, k)


@rpc("authority", "call_local", "reliable")
func spiel_fx(i: int, k: String) -> void:
	var n = main.haus.grund[i].moebel.get(k) if i < main.haus.grund.size() else null
	if k == "discokugel":
		dreht[i] = not dreht.get(i, false)
	if headless or not is_instance_valid(n):
		return
	var o: Vector3 = n.global_position + Vector3(0, 1.2, 0)
	var tw: Tween = n.create_tween()
	match k:
		"singfisch":  # Kopf dreht sich zum Raum, dann wird geschmettert
			var mi: Node3D = n.get_child(0)
			for z in [[0, 0.24], [4, 0.24], [7, 0.24], [12, 0.6], [11, 0.2], [12, 0.8]]:
				tw.tween_callback(func(): main.play_sfx("br_tier", o, 0.0, pow(2.0, (z[0] - 5) / 12.0)))
				tw.tween_property(mi, "rotation:x", -0.16, z[1] * 0.5)
				tw.tween_property(mi, "rotation:x", 0.0, z[1] * 0.5)
			_sagt(i, k, tr("Blubb, blubb, bluuuuuubb!"), 3.0)
		"verstaerker":
			for z in RIFF:
				get_tree().create_timer(z[1]).timeout.connect(func(): main.play_sfx("pluck", o, 3.0, 0.5 * pow(2.0, z[0] / 12.0)))
			for z in 7:
				get_tree().create_timer(z * 0.4).timeout.connect(func(): main.play_sfx("bumm" if z % 2 == 0 else "becken", o, -8.0, 1.1))
				tw.tween_property(n.get_child(0), "scale", Vector3(1.06, 0.95, 1.06), 0.1)
				tw.tween_property(n.get_child(0), "scale", Vector3.ONE, 0.3)
		"discokugel":
			main.play_sfx("klack", o, -4.0)
	bilder.erase(i)


# ---------------------------------------------------------------- Zeigen

func _ort(i: int, k: String) -> Vector3:
	var n = main.haus.grund[i].moebel.get(k)
	return n.global_position if is_instance_valid(n) else main.haus._welt(i, main.haus.HAUS_POS + Vector3(0, 0.5, 0))


func _wackel(i: int, k: String, ton: String, hoch := 1.0) -> void:
	var n = main.haus.grund[i].moebel.get(k)
	if not is_instance_valid(n):
		return
	main.play_sfx(ton, n.global_position + Vector3(0, 1, 0), 2.0, hoch)
	var mi: Node3D = n.get_child(0)
	var tw := mi.create_tween()
	for w in [0.03, -0.025, 0.0]:
		tw.tween_property(mi, "rotation:z", w, 0.06)


func _sagt(i: int, k: String, text: String, sek := 4.0) -> void:
	var n = main.haus.grund[i].moebel.get(k)
	if headless or not is_instance_valid(n):
		return
	if not n.has_meta("blase"):
		n.set_meta("blase", fk.blase(n, {"schrank": 2.2, "singfisch": 2.0}.get(k, 1.75)))
	var b: Label3D = n.get_meta("blase")
	b.text = text
	b.visible = true
	b.set_meta("bis", Time.get_ticks_msec() + int(sek * 1000))
	get_tree().create_timer(sek + 0.05).timeout.connect(func():
		if is_instance_valid(b) and Time.get_ticks_msec() >= int(b.get_meta("bis")):
			b.visible = false)


## Was an den Möbeln eines Hauses hängt: Murkel mit seinen Werken, die Krone von Zacharias, die Discokugel
func _zeigen(i: int) -> void:
	var g: Dictionary = main.haus.grund[i]
	var nm: String = g.name
	var d := d_von(nm)
	var b := {}
	var bank = g.moebel.get("murkelbank")
	var baum = g.moebel.get("zimmerbaum")
	var kugel = g.moebel.get("discokugel")
	for n in [bank, baum, kugel]:
		if is_instance_valid(n) and n.has_node("Extra"):
			n.get_node("Extra").free()
	if is_instance_valid(bank):
		var x := _extra(bank)
		var n := int(d.get("mn", 0))
		for k in mini(n, MURKS.size()):
			_klein(fk.teil(x, GLB, "Murks%d" % k, Vector3(0.44 - k * 0.11, 1.115, 0.16), 0.0, 0.52))
		if murks_da(nm):
			var neu: MeshInstance3D = _klein(fk.teil(x, GLB, "Murks%d" % (n % MURKS.size()) if n < MURKS.size() else "ZbFrucht", Vector3(-0.12, 0.745, -0.08)))
			b["neu"] = neu
		b["murkel"] = fk.sockenland.maulwurf(x, Vector3(0.24, 0.74, 0.02), 0.0, "MwHelm", 0.62)
	if is_instance_valid(baum):
		var x := _extra(baum)
		var z := int(d.get("zs", 0))
		var k := Node3D.new()
		k.position.y = 0.32
		x.add_child(k)
		if z < 2:
			_klein(fk.teil(k, GLB, "ZbKeim", Vector3.ZERO, 0.0, 0.8 + 0.7 * z))
		else:
			_klein(fk.teil(k, GLB, "ZbKrone", Vector3.ZERO, 0.0, 0.32 + 0.14 * z))
			if z >= REIF:
				_klein(fk.teil(k, GLB, "ZbFrucht", Vector3(0.14, 0.72, -0.22), 0.0, 1.5))
		b["krone"] = k
	if is_instance_valid(kugel):
		var x := _extra(kugel)
		var ku := _klein(fk.teil(x, GLB, "DiscoKugel", Vector3(0, 1.4, -0.1)))
		if dreht.get(i, false):
			b["kugel"] = ku
			for w in 3:
				var l := OmniLight3D.new()
				l.light_color = [Color(1.0, 0.35, 0.6), Color(0.3, 0.9, 1.0), Color(1.0, 0.9, 0.3)][w]
				l.light_energy = 1.6
				l.omni_range = 2.4
				l.position = Vector3(cos(w * TAU / 3), 0.1, sin(w * TAU / 3)) * 0.9
				l.distance_fade_enabled = true
				l.distance_fade_begin = 14.0
				ku.add_child(l)
	bilder[i] = b


func _extra(n: Node3D) -> Node3D:
	var x := Node3D.new()
	x.name = "Extra"
	x.set_meta("darf_rein", true)
	n.add_child(x)
	return x


func _klein(mi: MeshInstance3D) -> MeshInstance3D:
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 25.0
	return mi


var _stand := {}


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or main.haus == null or main.haus.grund.is_empty() or main.local_player == null:
		return
	acc -= delta
	if acc <= 0.0:
		acc = 1.0
		if host() and main.haus.platziert > 0:
			_host()
		if not headless:
			_abgleich()
	if headless:
		return
	if not hoert.is_empty() and (int(hoert.n) > 0 and Time.get_ticks_msec() > int(hoert.ab) or Time.get_ticks_msec() > int(hoert.bis)):
		if int(hoert.n) > 0:
			req_antwort.rpc_id(1, int(hoert.i), int(hoert.n))
		hoert = {}
	var t := Time.get_ticks_msec() * 0.001
	for i in bilder:
		if not fk.nah(main.haus.grund[i].node, 16.0):
			continue
		var b: Dictionary = bilder[i]
		if b.has("murkel") and is_instance_valid(b.murkel.n):
			var haut: bool = b.has("neu")
			fk.sockenland.maul_atmet(b.murkel, t + i)
			b.murkel.arm_r.rotation.x = -0.9 + absf(sin(t * 5.0)) * 0.9 if not haut else -2.3 + sin(t * 9.0) * 0.3   # hämmert, oder winkt mit dem fertigen Stück
			if haut and is_instance_valid(b.neu):
				b.neu.rotation.y = t
		if b.has("krone") and is_instance_valid(b.krone):
			b.krone.rotation.z = sin(t * 1.3) * 0.05
		if b.has("kugel") and is_instance_valid(b.kugel):
			b.kugel.rotation.y = t * 1.6
	# ab und zu kratzt es im Schrank, bis der Gang offen ist
	knarz -= delta
	if knarz <= 0.0:
		knarz = randf_range(9.0, 18.0)
		for i in main.haus.grund.size():
			var nm: String = main.haus.grund[i].name
			if fk.nah(main.haus.grund[i].node, 9.0) and hat(nm, "schrank") and not gang_auf(nm) and hoert.is_empty():
				_wackel(i, "schrank", "klopf", 1.2)


## Nur wenn sich etwas geändert hat (Tag, Stand, Möbel neu gestellt), wird neu gehängt
func _abgleich() -> void:
	for i in main.haus.grund.size():
		var g: Dictionary = main.haus.grund[i]
		var ids := ["murkelbank", "zimmerbaum", "discokugel"].map(func(k): return g.moebel[k].get_instance_id() if g.moebel.has(k) and is_instance_valid(g.moebel[k]) else 0)
		var s := "%s|%s|%s|%d" % [g.name, ids, d_von(g.name), tag()]
		if s != _stand.get(i, "") or not bilder.has(i) and ids != [0, 0, 0]:
			_stand[i] = s
			_zeigen(i)
	# einmal am Camp-Tag ruft es aus dem Haus, wenn man in der Nähe vorbeikommt
	var ich: String = fk.ich()
	var j: int = main.haus.index_von(ich)
	if j >= 0 and gerufen != tag() and murks_da(ich) and fk.nah(main.haus.grund[j].node, 34.0) and not fk.im_lied():
		gerufen = tag()
		main.play_sfx("br_hektisch", _ort(j, "murkelbank"), 2.0, 1.3)
		main.notify_local("Murkel ruft aus deinem Haus: \"Fertig! Diesmal ist es bestimmt ein Stuhl!\"")


# ---------------------------------------------------------------- [E]

func ziel(i: int, k: String) -> Array:
	var nm: String = main.haus.grund[i].name
	match k:
		"murkelbank":
			if nm != fk.ich() and murks_da(nm):
				return []
		"zimmerbaum":
			pass
		"schrank":
			if not hoert.is_empty() and int(hoert.i) != i:
				return []
	return ["fk", str(name), k, i]


func prompt(t: Array) -> String:
	var nm: String = main.haus.grund[t[1]].name
	match t[0]:
		"schrank":
			if gang_auf(nm):
				return tr("[E] Hinter den Schrank klettern")
			if not hoert.is_empty():
				return tr("[E] Zurückklopfen (%d)") % int(hoert.n)
			return tr("[E] Am Schrank lauschen")
		"murkelbank":
			return tr("[E] Nachsehen, was Murkel geschnitzt hat") if murks_da(nm) else tr("[E] Mit Murkel reden")
		"zimmerbaum":
			return tr("[E] Mit Zacharias reden") if not durst(nm) else tr("[E] Goldene Nuss pflücken") if reif(nm) else tr("[E] Zacharias gießen")
		"singfisch":
			return tr("[E] Auf den Knopf drücken")
		"verstaerker":
			return tr("[E] In die Saiten hauen")
	return tr("[E] Discokugel an oder aus")


func use(t: Array) -> void:
	var i := int(t[1])
	var nm: String = main.haus.grund[i].name
	match t[0]:
		"schrank":
			if gang_auf(nm):
				schrank_schiebt(i)
				fk.sockenland.hinein(i)
			elif not hoert.is_empty():
				hoert.n = int(hoert.n) + 1
				hoert.ab = Time.get_ticks_msec() + 1500
				_wackel(i, "schrank", "klopf", 0.7)
			elif Time.get_ticks_msec() > int(ruhe.get("horch", 0)):
				ruhe["horch"] = Time.get_ticks_msec() + 3500
				main.notify_local("Hör genau hin und klopf dann genauso oft zurück.")
				req_lauschen.rpc_id(1, i)
		"murkelbank":
			if murks_da(nm):
				req_murks.rpc_id(1, i)
			else:
				_sagt(i, "murkelbank", tr(["Komm morgen wieder. Nachts bin ich am besten.", "Pssst! Der Stuhl muss sich erst an die Idee gewöhnen.", "Ich schnitze nur nach Gefühl. Mein Gefühl kann keine Stühle.", "Hier oben im Keller ist es schön ruhig."].pick_random()))
		"zimmerbaum":
			if durst(nm):
				req_giessen.rpc_id(1, i)
			else:
				var z: Array = ZACHA[clampi(int(d_von(nm).get("zs", 0)), 0, REIF)]
				_sagt(i, "zimmerbaum", tr(z.pick_random()))
				main.play_sfx("raschel", _ort(i, "zimmerbaum"), -8.0, 1.3)
		_:
			req_spiel.rpc_id(1, i, str(t[0]))


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var ich: String = fk.ich()
	var alt := [main.prog.get("haus"), main.prog.get("hausplatz"), main.prog.get("stube"), main.money]
	main.prog["haus"] = {ich: {"st": 2, "holz": 0.0, "m": {"bett": 1, "ofen": 1}}}
	main.prog["hausplatz"] = [ich]
	main.prog["stube"] = {}
	main.haus.auffrischen()
	var lp = main.local_player
	var war: Vector3 = lp.global_position
	lp.global_position = main.haus.grund[0].node.global_position
	_host()
	if not hat(ich, "schrank") or fk.einrichten.ort(main.haus.daten(ich), "schrank", 2).is_empty():
		f.append("stube: kein Schrank %s" % [main.haus.daten(ich)])
	_host()
	if hat(ich, "zimmerbaum"):
		f.append("stube: zwei Geschenke an einem Tag")
	_setze(ich, {"tag": -1})
	_host()
	if not hat(ich, "zimmerbaum"):
		f.append("stube: kein Zimmerbaum")
	main.haus.auffrischen()
	req_lauschen(0)
	var n: int = klopf[0][0]
	req_antwort(0, n + 1)
	if gang_auf(ich) or klopf.has(0):
		f.append("stube: falsches Klopfen öffnet")
	req_lauschen(0)
	req_antwort(0, klopf[0][0])
	if not gang_auf(ich) or not hat(ich, "murkelbank"):
		f.append("stube: Gang bleibt zu")
	for k in MURKS.size() + 2:
		_setze(ich, {"mt": -1})
		var g: float = main.money
		req_murks(0)
		req_murks(0)
		if absf(main.money - g - fk.preis(MURKS_LOHN)) > 0.01 * fk.preis(1.0):
			f.append("stube: Murkel zahlt %.2f" % (main.money - g))
			break
	if not hat(ich, "murkelstuhl") or int(d_von(ich).mn) != MURKS.size() + 2:
		f.append("stube: kein Meisterwerk")
	for k in REIF:
		_setze(ich, {"zt": -1})
		req_giessen(0)
		req_giessen(0)
	if int(d_von(ich).zs) != REIF:
		f.append("stube: Zacharias ist %s" % [d_von(ich)])
	_setze(ich, {"zt": -1})
	req_giessen(0)
	if int(d_von(ich).zs) != 1:
		f.append("stube: Nuss nicht geerntet")
	lp.global_position = war
	for k in [["haus", 0], ["hausplatz", 1], ["stube", 2]]:
		if alt[k[1]] == null:
			main.prog.erase(k[0])
		else:
			main.prog[k[0]] = alt[k[1]]
	main.money = alt[3]
	klopf.clear()
	main.haus.auffrischen()
	return f


func posen() -> void:
	var ma = main
	main.shot_posen.append(["stubenwerk", func():
		ma.day_time = 0.4
		ma.prog["haus"] = {fk.ich(): {"st": 3, "holz": 20.0, "m": {"schrank": 1, "zimmerbaum": 1, "murkelbank": 1, "bananenlampe": 1, "donut": 1, "pizza": 1, "singfisch": 1}, "p": {"schrank": [-1.4, 1.72, 0], "zimmerbaum": [-0.4, 1.6, 0], "murkelbank": [0.7, 1.7, 0], "bananenlampe": [1.7, 1.6, 0], "donut": [-1.4, 0.3, 3], "pizza": [0.2, 0.2, 0], "singfisch": [-0.4, 0]}}}
		ma.prog["hausplatz"] = [fk.ich()]
		ma.prog["stube"] = {fk.ich(): {"auf": 1, "tag": tag(), "mt": -1, "mn": 6, "zt": -1, "zs": REIF}}
		ma.haus.auffrischen()
		while ma.haus.grund[0].node.position == Vector3.ZERO:
			await get_tree().create_timer(0.5).timeout
		await get_tree().create_timer(1.6).timeout
		var t: Transform3D = ma.haus.grund[0].node.global_transform
		var h: Vector3 = ma.haus.HAUS_POS
		ma._pose(t * (h + Vector3(0.2, 0.16, -1.5)), t * (h + Vector3(-0.1, 0.9, 1.6)), -0.12)
		await get_tree().create_timer(1.0).timeout])
	main.shot_posen.append(["stube_schrank", func():
		schrank_schiebt(0)
		await get_tree().create_timer(1.3).timeout])
