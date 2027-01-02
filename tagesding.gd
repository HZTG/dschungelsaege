extends "res://zielmodul.gd"
## Update 168: jeden Spieltag eine kleine Überraschung im Camp oder gleich davor. Morgens steht irgendwo am Weg etwas Komisches herum,
## wer es anfasst, erlebt etwas Lustiges und bekommt eine Kleinigkeit. Am nächsten Tag ist etwas anderes woanders.
## Erst ab Zone 2 und dem dritten Spieltag, damit Neue am Anfang nicht noch mehr sehen. Nichts blockiert den Weg.
## Der Host sucht Art und Platz aus, alle sehen dasselbe: main.prog.tagding {tag, art, x, z, r, da: gefunden, vor: [letzte Arten], tipp}

const FIGUREN := preload("res://figuren.gd")
const LP := preload("res://lagerplan.gd")
const AB_ZONE := 2
const AB_TAG := 2
const SICHT := 90.0
const R := 1.1
## Art: [Hinweis, was passiert, Belohnung, Anzahl]
const ARTEN := {
	"huhn": ["[E] Das Huhn vorsichtig hochheben", "Das Ei ist aus Schokolade. Das Huhn weiß von nichts.", "banane", 2],
	"kokos": ["[E] Dem Kokosmann die Hand geben", "Er war so gerührt, dass er auseinandergefallen ist.", "kokos", 2],
	"affe": ["[E] Den Schläfer wecken", "Er hat von dir geträumt. Du warst eine Banane.", "banane", 2],
	"pilz": ["[E] Auf den Pilz steigen", "Boing! Der ist über Nacht gewachsen.", "pilz", 1],
	"paket": ["[E] Das hüpfende Paket öffnen", "Ein Frosch! Er wollte nur mal verreisen.", "melone", 1],
	"ente": ["[E] Vor der Riesenente salutieren", "Quaaak! Du bist jetzt Oberförster der Enten.", "melone", 1],
	"turm": ["[E] Ganz leicht antippen", "Du hast ihn nur angeschaut. Das kann jeder bezeugen.", "banane", 2],
	"boss": ["[E] Dem gefährlichen Baum gegenübertreten", "Er ist aus Pappe! Dahinter kichert ein Affe.", "kokos", 2],
	"stiefel": ["[E] An der Stiefelblume riechen", "Sie riecht nach Fuß. Aber nach einem netten Fuß.", "stiefel", 1],
	"laterne": ["[E] Die tanzende Laterne fangen", "Hab dich! Die Glühwürmchen darin üben für den Abendtanz.", "kokos", 1],
}
## Art: [Radio Wald sagt morgens (davor steht der Ort), was beim nächsten Mal passiert (reihum), Meldung für den Finder]
const SAETZE := {
	"huhn": ["Dort sitzt ein Huhn auf etwas, das glänzt.", ["Gack! Es brütet weiter. Schokolade braucht Zeit.", "Das Huhn schaut dich an. Du hast das Ei nie gesehen."], "Das Huhn schenkt dir etwas, damit du nichts verrätst."],
	"kokos": ["Dort steht ein Mann aus Kokosnüssen und wartet auf Besuch.", ["Er hat sich wieder zusammengesetzt. Fast richtig.", "Diesmal war es kein Händedruck. Es war ein Handklau."], "Der Kokosmann lässt dir ein Stück von sich da."],
	"affe": ["Dort schläft jemand und schnarcht lauter als meine Musik.", ["Fünf Minuten noch! Dann noch einmal fünf.", "Jetzt hat er vergessen, wie der Traum ausging."], "Der Schläfer teilt sein Frühstück mit dir."],
	"pilz": ["Dort ist über Nacht ein Pilz gewachsen, so groß wie ein Tisch.", ["Boing! Der Pilz kichert. Oder war das dein Bauch?", "Boing! Höher geht es nur mit Anlauf."], "Unter dem Riesen stand noch ein kleiner Pilz für dich."],
	"paket": ["Dort hüpft ein Paket. Ich habe es nicht bestellt.", ["Der Frosch will zurück. Er sagt, hier ist die Post zu laut.", "Quak! Der Absender ist unbekannt verzogen."], "Im Paket lag noch etwas zum Naschen."],
	"ente": ["Dort sitzt eine Ente, so groß wie ein Schwein. Bitte freundlich grüßen.", ["Quaaak! Rührt euch!", "Quaaak! Deine Stiefel sind nicht geputzt, Oberförster."], "Die Ente ist zufrieden mit dir. Das gibt eine Belohnung."],
	"turm": ["Dort steht ein Turm aus Kisten. Ganz oben sitzt ein Huhn.", ["Er stand schon wieder. Jetzt liegt er schon wieder.", "Das Huhn findet, das war Absicht."], "In einer Kiste war sogar noch etwas drin."],
	"boss": ["Dort wartet ein furchtbar gefährlicher Baum. Sagt jedenfalls ein Affe.", ["Buh! Der Affe übt noch.", "Der Baum fällt um, und der Affe ruft: Baum fällt!"], "Der Affe gibt dir etwas, weil du so mutig warst."],
	"stiefel": ["Dort blüht eine Blume. Sie wächst aus einem Stiefel.", ["Heute riecht sie nach Regen und ein wenig nach Käse.", "Hatschi! Die Blume wünscht dir Gesundheit."], "Neben der Blume stand noch der zweite Stiefel."],
	"laterne": ["Dort tanzt eine Laterne ganz allein.", ["Eins, zwei, Wiegeschritt! Sie führt.", "Fast! Sie war schneller als du."], "Die Glühwürmchen bedanken sich für den Tanz."],
}

var dn: Node3D               # das Ding von heute
var teile := {}
var art := ""
var stand := ""
var zeit := -1.0             # läuft gerade die Vorstellung? Sekunden seit [E]
var acc := 0.0
var mal := 0                 # so oft hat heute schon jemand [E] gedrückt
var letzt_ms := {}


func tag() -> int:
	return int(main.draussen.klima.tage())


func st() -> Dictionary:
	var d = main.prog.get("tagding", {})
	return d if d is Dictionary else {}


func ort() -> Vector3:
	return Vector3(float(st().get("x", 0.0)), 0, float(st().get("z", 0.0)))


func _da() -> bool:
	return ARTEN.has(str(st().get("art", ""))) and int(st().get("tag", -1)) == tag()


## Was Radio Wald heute darüber sagt ([] = heute nichts oder schon gefunden)
func radio() -> Array:
	return [] if wo() == "" else ["Etwas Komisches steht heute hier: %s." % wo(), SAETZE[str(st().art)][0]]


## Beim ersten [E] der Hauptsatz, danach die anderen reihum
func satz() -> String:
	var alle_: Array = [ARTEN[art][1]] + SAETZE[art][1]
	return alle_[mal % alle_.size()]


## Für Radio Wald: in der Nähe von was? ("" = heute nichts oder schon gefunden)
func wo() -> String:
	return "" if not _da() or bool(st().get("da", false)) else naechster(ort())


## Schild-Name des nächsten Gebäudes (auch für chamaeleon.gd)
func naechster(p: Vector3) -> String:
	var best := ""
	var bd := INF
	for k in LP.PLAN:
		var d := p.distance_to(LP.ort(k))
		if d < bd and not main.baustellen.zu(k):
			bd = d
			best = str(LP.PLAN[k][5])
	return best


## Kein Gras durch das Ding (funktionen.frei_halten)
func frei(p: Vector3) -> bool:
	return dn != null and Vector2(p.x - dn.position.x, p.z - dn.position.z).length() < R + 0.3


# ---------------------------------------------------------------- Host

func _host() -> void:
	if int(main.unlocked_zone) < AB_ZONE or tag() < AB_TAG or int(st().get("tag", -1)) == tag() or main.ereignisse.ruht():
		return
	var p := platz_suchen()
	if p == Vector3.INF or not main.ereignisse.darf("tagesding"):
		acc = -30.0  # gerade steht überall jemand, später wieder
		return
	var vor: Array = st().get("vor", []) if st().get("vor") is Array else []
	var frei_: Array = ARTEN.keys().filter(func(a): return not a in vor)
	var a: String = frei_.pick_random()
	vor = (vor + [a]).slice(-(ARTEN.size() - 3))
	var tipp: bool = st().get("tipp", false)
	main.prog["tagding"] = {"tag": tag(), "art": a, "x": snappedf(p.x, 0.01), "z": snappedf(p.z, 0.01), "r": snappedf(randf() * TAU, 0.01), "da": false, "vor": vor, "tipp": true}
	if not tipp:
		main._send_team(0, "Heute steht im Camp etwas Komisches herum. Findest du es?")
	else:
		main.sync_prog.rpc(main.prog)


## Freie Wiese, die man von einer Straße aus sieht, nie auf dem Weg, und nicht direkt vor der Nase von jemandem
func platz_suchen() -> Vector3:
	var q := PhysicsShapeQueryParameters3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(R * 2.0 + 0.6, 1.8, R * 2.0 + 0.6)
	q.shape = bs
	var raum: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	for i in 400:
		var w := randf() * TAU
		var p: Vector3 = LP.MITTE + Vector3(cos(w), 0, sin(w)) * randf_range(15.0, 88.0)
		if not LP.auf_strasse(p, 4.0) or LP.auf_strasse(p, R + 0.5) or not main.lplan.gruen(p) or main.lplan.deko_nah(p, R) or LP.kreis_nah(p, R + 1.0) or LP.davor(p):   # Update 225: nicht vor einer Tafel oder Tür
			continue
		if [Vector3(R, 0, 0), Vector3(-R, 0, 0), Vector3(0, 0, R), Vector3(0, 0, -R)].any(func(o): return main.lplan.flaeche(p + o, "", 0.6) != "") or main._tree_near(p, R + 0.6):
			continue
		if main.players_node.get_children().any(func(s): return main._flat(s.global_position).distance_to(p) < 14.0):
			continue
		if fk.module.any(func(m): return m.get("node") != null and m.node.visible and (m.node.global_transform * m.PLATZ).grow(R).has_point(p + Vector3(0, 0.5, 0))):
			continue
		q.transform = Transform3D(Basis(), p + Vector3(0, 1.1, 0))
		if raum.intersect_shape(q, 1).is_empty():
			return p
	return Vector3.INF


@rpc("any_peer", "call_local", "reliable")
func req_anfassen() -> void:
	if not multiplayer.is_server() or not _da():
		return
	var s: int = main._sender()
	var p = main._player(s)
	if p == null or main._flat(p.global_position).distance_to(ort()) > 6.0 or Time.get_ticks_msec() - int(letzt_ms.get(0, -9999)) < 5000:
		return
	letzt_ms[0] = Time.get_ticks_msec()
	var a: Array = ARTEN[st().art]
	var neu: bool = not bool(st().get("da", false))
	if neu:
		main.prog.tagding["da"] = true
		main._give(s, a[2], int(a[3]))
		main.sync_prog.rpc(main.prog)
	los_fx.rpc(s, neu)


@rpc("authority", "call_local", "reliable")
func los_fx(s: int, neu: bool) -> void:
	zeit = 0.0
	if headless or dn == null:
		return
	var a: Array = ARTEN[art]
	var o := dn.global_position
	main.play_sfx({"huhn": "huhn", "pilz": "boing", "paket": "pop", "turm": "kiste", "boss": "kicher", "laterne": "funkeln", "affe": "kicher"}.get(art, "pop"), o, 0.0)
	main.float_text(o + Vector3(0, 2.6, 0), satz(), Color(1, 0.92, 0.6), 44)
	mal += 1
	var p = main._player(s)
	if art == "pilz" and p and p.is_local():
		p.velocity.y = 11.0
	if neu:
		main.confetti_at(o + Vector3(0, 1.5, 0))
		if s == main._my_id():
			main.notify_local(main.tr(SAETZE[art][2]) + "  " + main.tr("+%d x %s" % [int(a[3]), main.ITEMS[a[2]].name]))


# ---------------------------------------------------------------- Bild

func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty():
		return
	acc += delta
	if acc > 1.0:
		acc = 0.0
		if multiplayer.is_server():
			_host()
		if not headless:
			_abgleich()
	if headless or dn == null or not dn.visible:
		return
	if zeit >= 0.0:
		zeit += delta
		if zeit > 5.0:
			zeit = -1.0
	_bewegen(Time.get_ticks_msec() * 0.001)


func _abgleich() -> void:
	var soll := "%s %s %s" % [st().get("tag"), st().get("art"), st().get("x")] if _da() else ""
	if soll != stand:
		stand = soll
		zeit = -1.0
		if dn:
			main.chips(dn.global_position + Vector3(0, 0.8, 0), Color(1, 0.95, 0.8), 14)
			dn.queue_free()
			dn = null
		if soll != "":
			_bauen()
	if dn:
		dn.visible = fk.nah(dn, SICHT)
		if dn.visible and not bool(st().get("da", false)) and fk.nah(dn, 30.0) and randf() < 0.3:
			main.chips(dn.global_position + Vector3(0, 1.4, 0), Color(1, 0.9, 0.45), 3)


func _bauen() -> void:
	art = str(st().art)
	mal = 0
	dn = Node3D.new()
	dn.name = "Tagesding"
	main.add_child(dn)
	dn.position = ort()
	dn.rotation.y = float(st().get("r", 0.0)) if art not in ["boss", "affe", "ente"] else _zur_strasse(ort())
	teile = {}
	match art:
		"huhn":
			teile["ei"] = fk.teil(dn, "fruechte", "GoldFrucht", Vector3.ZERO, 0.0, 1.5)
			teile["huhn"] = Node3D.new()
			dn.add_child(teile.huhn)
			teile.huhn.position.y = _hoch(teile.ei) - 0.08
			fk.teil(teile.huhn, "campdeko", "Huhn", Vector3.ZERO)
			teile["kopf"] = fk.teil(teile.huhn, "campdeko", "HuhnKopf", main.glb_pos("res://models/campdeko.glb", "HuhnKopf"))
		"kokos":
			var y := 0.0
			for i in 3:
				var k: Node3D = fk.teil(dn, "fruechte", "Kokos", Vector3.ZERO, 0.4 * i, [1.5, 1.15, 0.85][i])
				k.position.y = y
				y += _hoch(k) * 0.86
				teile["k%d" % i] = k
			var h := Node3D.new()
			teile.k2.add_child(h)
			var hut: Node3D = main._monkey_hat(h)
			hut.position = Vector3(0, (teile.k2 as MeshInstance3D).get_aabb().end.y - 0.02, 0)
			hut.visible = true
			for x in [-1.0, 1.0]:
				fk.rolle(teile.k1, 0.035, 0.8, Vector3(0.55 * x, 0.45, 0), Color(0.42, 0.28, 0.15), 6, Vector3(0, 0, -1.1 * x))
		"affe":
			fk.teil(dn, "team", "Schlafmatte", Vector3.ZERO)
			teile["f"] = FIGUREN.bauen(main, dn, "affe", Vector3(0, 0.35, 0.55), 0.0, 0, "Hut_spaeher")
			teile["z"] = fk.schild(dn, "z Z z", Vector3(0.3, 1.0, -0.4), 60, Color(0.95, 0.97, 1.0))
			teile.z.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		"pilz":
			teile["p"] = fk.teil(dn, "items", "pilz", Vector3.ZERO, 0.0, 1.9)
			teile.p.position.y = -(teile.p as MeshInstance3D).get_aabb().position.y * 1.9
			for i in 3:
				var kl: Node3D = fk.teil(dn, "items", "pilz", Vector3(cos(i * 2.1), 0, sin(i * 2.1)) * 1.0, i, 0.4)
				kl.position.y = -(kl as MeshInstance3D).get_aabb().position.y * 0.4
		"paket":
			teile["p"] = fk.teil(dn, "freunde", "Paket", Vector3.ZERO, 0.0, 1.5)
			teile["d"] = fk.teil(dn, "freunde", "PaketDeckel", Vector3(0, 0.62, 0), 0.0, 1.5)
			teile["fr"] = fk.teil(dn, "tiere", "Frosch", Vector3(0, 0.1, 0), 0.0, 1.8)
			teile.fr.visible = false
		"ente":
			teile["e"] = fk.teil(dn, "items", "ente", Vector3.ZERO, 0.0, 1.9)
			teile.e.position.y = -(teile.e as MeshInstance3D).get_aabb().position.y * 1.9
		"turm":
			var y := 0.0
			for i in 5:
				var k: Node3D = fk.teil(dn, "freunde" if i % 2 == 0 else "band2", "Paket" if i % 2 == 0 else "Kiste", Vector3(0, y, 0), 0.5 * i, 1.1 - i * 0.08)
				y += _hoch(k)
				teile["k%d" % i] = k
			teile["huhn"] = fk.teil(dn, "campdeko", "HuhnWeiss", Vector3(0, y, 0))
			fk.teil(teile.huhn, "campdeko", "HuhnWeissKopf", main.glb_pos("res://models/campdeko.glb", "HuhnWeissKopf"))
		"boss":
			teile["b"] = fk.teil(dn, "affendorf", "PappBoss", Vector3.ZERO, 0.0, 1.5)
			teile["f"] = FIGUREN.bauen(main, dn, "affe", Vector3(0.1, 0, 0.7), 0.0)
		"stiefel":
			teile["s"] = fk.teil(dn, "items", "stiefel", Vector3.ZERO, 0.0, 1.1)
			teile.s.position.y = -(teile.s as MeshInstance3D).get_aabb().position.y * 1.1
			teile["b"] = fk.teil(dn, "campdeko", "Randblume", Vector3(0, _hoch(teile.s) - 0.08, 0.2), 0.0, 2.4)
		"laterne":
			teile["l"] = fk.teil(dn, "items", "glaterne", Vector3(0, 0.8, 0), 0.0, 0.8)
	fk.pflanzen_neu(dn.position)


func _hoch(m: MeshInstance3D) -> float:
	return m.get_aabb().end.y * m.scale.y


func _zur_strasse(p: Vector3) -> float:
	for r in [2.0, 3.0, 4.0, 5.0, 6.0]:
		for i in 16:
			var d := Vector3(cos(i * TAU / 16.0), 0, sin(i * TAU / 16.0))
			if LP.auf_strasse(p + d * r):
				return atan2(-d.x, -d.z)
	return 0.0


func _bewegen(t: float) -> void:
	var los := zeit >= 0.0
	var u := maxf(0.0, zeit)
	var auf := smoothstep(0.0, 0.25, u) * (1.0 - smoothstep(4.0, 4.8, u))  # 0..1..0
	match art:
		"huhn":
			teile.huhn.position.y = _hoch(teile.ei) - 0.08 + absf(sin(u * 5.0)) * 0.7 * auf
			teile.huhn.rotation.y = u * 7.0 * auf
			teile.kopf.rotation.x = maxf(0.0, sin(t * 2.3)) * 0.35
		"kokos":
			for i in 3:
				var k: Node3D = teile["k%d" % i]
				if not k.has_meta("y"):
					k.set_meta("y", k.position.y)
				var y0: float = k.get_meta("y")
				var ziel: Vector3 = [Vector3(0, 0, 0), Vector3(-0.75, 0.0, 0.2), Vector3(0.65, 0.0, -0.4)][i]
				k.position = Vector3(0, y0, 0).lerp(ziel, auf * auf)
				k.rotation.z = auf * (i * 1.3) + sin(t * 1.6 + i) * 0.03
		"affe":
			var f: Dictionary = teile.f
			f.n.rotation.x = lerpf(PI / 2.0, 0.0, auf)
			f.n.position = Vector3(0, lerpf(0.4, 0.15 + absf(sin(u * 7.0)) * 0.5, auf), lerpf(0.55, 0.0, auf))
			f.k.scale = Vector3.ONE * (1.0 + sin(t * 2.2) * 0.03)
			f.arm_l.rotation.x = 2.9 * auf
			f.arm_r.rotation.x = 2.9 * auf
			teile.z.visible = not los
			teile.z.position.y = 1.0 + fmod(t * 0.35, 0.6)
		"pilz":
			var q := sin(u * 22.0) * exp(-u * 3.0) * 0.5 if los else sin(t * 1.8) * 0.02
			teile.p.scale = Vector3(1.0 + q * 0.5, 1.0 - q, 1.0 + q * 0.5) * 1.9
		"paket":
			var h := absf(sin(t * 4.0)) * (0.22 if fmod(t, 3.0) < 1.6 and not los else 0.0)
			teile.p.position.y = h
			teile.p.rotation.z = sin(t * 9.0) * h * 0.4
			teile.d.position = Vector3(0.75 * auf, 0.62 + h + sin(minf(u, 1.0) * PI) * 0.9 * auf - 0.6 * auf, 0)
			teile.d.rotation.z = -1.4 * auf
			teile.fr.visible = los
			teile.fr.position = Vector3(0, 0.3 + auf * (0.45 + absf(sin(u * 5.0)) * 0.6), 0)
			teile.fr.rotation.y = u * 2.0
		"ente":
			teile.e.rotation.x = -0.5 * absf(sin(u * 3.0)) * auf
			teile.e.rotation.z = sin(t * 1.3) * 0.05
		"turm":
			for i in 6:
				var k: Node3D = teile["k%d" % i] if i < 5 else teile.huhn
				if not k.has_meta("y"):
					k.set_meta("y", k.position.y)
				var y0: float = k.get_meta("y")
				var w := i * 2.4
				var hin := Vector3(cos(w) * 0.8, 0.0, sin(w) * 0.8) if i > 0 else Vector3.ZERO
				k.position = Vector3(sin(t * 1.4) * 0.035 * i, y0, 0).lerp(hin + Vector3(0, absf(sin(u * 6.0)) * 0.4 if i == 5 else 0.0, 0), auf * auf)
				k.rotation.z = sin(t * 1.4) * 0.02 * i * (1.0 - auf)
		"boss":
			teile.b.rotation.x = PI / 2.0 * -auf + sin(t * 1.9) * 0.05 * (1.0 - auf)
			var f: Dictionary = teile.f
			f.k.position.y = absf(sin(t * 9.0)) * 0.12 * auf
			f.arm_l.rotation.x = 1.4 + 1.3 * auf
			f.arm_r.rotation.x = 1.4 + 1.3 * auf
		"stiefel":
			teile.b.rotation.z = sin(t * 1.7) * 0.18
			teile.s.rotation.x = -0.25 * absf(sin(u * 8.0)) * auf
		"laterne":
			var r := 0.55 * (1.0 - auf)
			teile.l.position = Vector3(cos(t * 1.4) * r, 0.75 + sin(t * 2.7) * 0.25, sin(t * 1.4) * r)
			teile.l.rotation = Vector3(0, t * 1.4, sin(t * 3.0) * 0.2)


# ---------------------------------------------------------------- [E]

func target(_pos: Vector3) -> Array:
	if dn == null or not dn.visible or zeit >= 0.0 or not fk.nah(dn, 5.0):
		return []
	return ["ding"] if fk.schaut(dn.global_position + Vector3(0, 0.7, 0), 4.2, 0.84) else []


func prompt(_t: Array) -> String:
	return ARTEN[art][0]


func use(_t: Array) -> void:
	req_anfassen.rpc_id(1)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	for a in ARTEN:
		if not main.ITEMS.has(ARTEN[a][2]):
			f.append("tagesding belohnung " + a)
	var texte := []
	for a in ARTEN:
		art = a
		mal = 0
		for i in 3:
			texte.append(satz())
			mal += 1
		texte.append_array([SAETZE[a][0], SAETZE[a][2]])
	mal = 0
	if texte.any(func(t): return texte.count(t) > 1):
		f.append("tagesding: gleiche Sätze")
	var alt = main.prog.get("tagding")
	var uz: int = main.unlocked_zone
	var kl = main.prog.get("klima", {}).duplicate()
	main.unlocked_zone = 4
	var arten := {}
	for i in 5:
		main.prog["klima"] = {"tage": 40 + i}
		for v in 5:   # 400 zufällige Punkte treffen nicht immer, im Spiel fragt er auch wieder
			_host()
		if not _da():
			f.append("tagesding fehlt an tag %d" % i)
			continue
		arten[st().art] = true
		var p := ort()
		if LP.auf_strasse(p, R) or main.lplan.flaeche(p, "", R * 0.5) != "":
			f.append("tagesding im weg %s" % str(p))
	if arten.size() != 5:
		f.append("tagesding wiederholt sich %s" % str(arten.keys()))
	if _da():
		var lp = main.local_player
		var war: Vector3 = lp.global_position
		var was: String = ARTEN[st().art][2]
		var n := int(main.inv.get(1, {}).get(was, 0))
		lp.global_position = ort() + Vector3(1, 0.2, 0)
		req_anfassen()
		letzt_ms.clear()
		req_anfassen()
		if int(main.inv.get(1, {}).get(was, 0)) - n != int(ARTEN[st().art][3]) or not st().da:
			f.append("tagesding belohnung %d" % (int(main.inv.get(1, {}).get(was, 0)) - n))
		lp.global_position = war
	letzt_ms.clear()
	main.unlocked_zone = uz
	main.prog["klima"] = kl
	if alt == null:
		main.prog.erase("tagding")
	else:
		main.prog["tagding"] = alt
	zeit = -1.0
	return f


func posen() -> void:
	for a in ARTEN:
		for los in [false, true]:
			if los and a not in ["kokos", "affe", "boss", "paket"]:
				continue
			main.shot_posen.append(["tagesding_%s%s" % [a, "_los" if los else ""], func():
				main.day_time = 0.45
				if not los:
					var p := platz_suchen()
					main.prog["tagding"] = {"tag": tag(), "art": a, "x": p.x, "z": p.z, "r": 0.0, "da": false}
					_abgleich()
				else:
					zeit = 0.0
				var v := Basis(Vector3.UP, _zur_strasse(dn.position)) * Vector3(0.7, 0, -3.4)
				main._pose(dn.position + v + Vector3(0, 0.1, 0), dn.position + Vector3(0, 0.9, 0), 0.0)
				await get_tree().create_timer(0.4).timeout])
