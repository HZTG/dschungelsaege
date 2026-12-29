extends "res://neuort.gd"
## Update 170 Ein Gegner mit Namen: Kasimir von Span, der eitle Holzfäller aus dem Nachbartal, steht mit Spiegel und Selbstbildnis an der Nordstraße.
## Er prahlt und stellt fünf Aufgaben nacheinander. Schafft ihr alle, gibt er zu, dass er gar nicht sägen kann. Wer es ihm zeigt, hat einen Freund:
## das Bild auf der Staffelei zeigt dann zwei Leute, und jeden Tag liegt ein kleines Geschenk bereit.
## Daten: main.prog.rival {s: Schritt 0..6, n: wie weit, lehrer: Name}

const KGLB := "rivale"
## [Art, wie viel, Prahlen, Zweifel beim Schaffen, Aufgabe]
const SCHRITTE := [
	["baum", 15, "Kasimir von Span. Du hast sicher von mir gehört. Fünfzehn Bäume fälle ich vor dem Frühstück. Und du?", "Fünfzehn?! Nun ja. Mein Frühstück war heute sehr kurz.", "Fällt %d Bäume"],
	["dick", 3, "Kleine Bäume kann jeder. Ich fälle nur dicke. Mit links. Während ich mich kämme.", "Drei dicke? Hm. Der Wind hat bestimmt geholfen.", "Fällt %d dicke Bäume"],
	["holz", 25, "Mich sieht hier keiner richtig. Baut mir ein Podest! Ich würde ja selbst, aber meine Handschuhe sind neu.", "Oh. Das ist ja richtig schön geworden. Ich meine: es geht so.", "Bringt ihm %d Holz für ein Podest"],
	["banane", 5, "Mein Haar braucht Bananen. Frag nicht. Der Glanz kommt nicht von allein.", "Schau dir diesen Glanz an! Selbst der Spiegel muss blinzeln.", "Bringt ihm %d Bananen für sein Haar"],
	["riese", 1, "Den ganz Großen da draußen hätte ich fast gefällt. Er hatte Angst und ist stehen geblieben.", "Ihr habt ... den ganz Großen? Ich glaube, ich muss mich kurz setzen.", "Fällt einen Riesenbaum"],
]
const BEICHTE := "Ich muss dir etwas sagen. Ich habe noch nie einen Baum gefällt. Die Axt ist mir zu laut. Zeigst du mir, wie das geht?"
const FREUND := ["Mein Freund! Ich habe heute einen Zweig gesägt. Ganz allein!", "Der Spiegel ist langweilig geworden. Ich schaue lieber euch zu.", "Weißt du, was besser ist als ich? Wir.", "Ich kämme mich nur noch zweimal am Tag. Fühlt sich gut an."]
const ANGEBEN := [["Ich habe mal einen Baum nur angeschaut, da ist er umgefallen.", "Ich habe zwölf Pokale. Elf davon habe ich selbst gekauft."], ["Und ich habe mal mit dem Mega-Baum gefrühstückt!", "Mega ... was? Und wer hat bezahlt?"], ["Mein Schnurrbart gewinnt jedes Rennen. Um eine Nase.", "Meiner auch. Um zwei."], ["Ich kann vier Stämme auf einmal tragen!", "Ich kann vier Spiegel auf einmal tragen. Fast."]]
const DA := Vector3(0, 0, 0.1)
const GABEN := ["banane", "kokos", "melone", "honig"]

var kasi: Dictionary = {}
var podest: Node3D
var bilder: Array = []
var gebaut := -1
var antwort := ""


func _init() -> void:
	_init_ort(5)
	titel = "Kasimir von Span"
	neu_text = "Der beste Holzfäller der Welt. Sagt er."
	icon = "ks_kopf"
	PLATZ = AABB(Vector3(-1.5, 0.1, -1.5), Vector3(3.0, 2.8, 3.0))


func stand() -> Dictionary:
	var d: Dictionary = main.prog.get("rival", {})
	return d if d.has("s") else {"s": 0, "n": 0}


func schritt() -> int:
	return int(stand().s)


## Figur zum Hinstellen, auch auf der Festwiese (gleiche Schlüssel wie figuren.gd)
func figur_bauen(eltern: Node3D, pos: Vector3, ry: float) -> Dictionary:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = ry
	eltern.add_child(n)
	var k := Node3D.new()
	n.add_child(k)
	fk.teil(k, KGLB, "KasiK", Vector3.ZERO)
	var d := {"n": n, "k": k, "kopf": fk.teil(k, KGLB, "KasiKopf", Vector3(0, 1.5, 0))}
	d["arm_l"] = fk.teil(k, KGLB, "KasiArm", Vector3(-0.36, 1.38, 0))
	d["arm_r"] = fk.teil(k, KGLB, "KasiArm", Vector3(0.36, 1.38, 0))
	d.arm_l.scale.x = -1.0
	fk.kasduell.hut_auf(d.kopf)
	return d


# ---------------------------------------------------------------- Host

func on_fell(s: int, idx: int) -> void:
	if not dran() or schritt() >= SCHRITTE.size():
		return
	var art: String = SCHRITTE[schritt()][0]
	if art == "baum" or (art == "dick" and main.t_size[idx] == 2) or (art in ["dick", "riese"] and main.gross_f.has(idx)):
		weiter(s, 1)


## So viel mehr geschafft. Ist die Aufgabe voll, wartet Kasimir, bis jemand vorbeikommt
func weiter(_s: int, n: int) -> void:
	var d := stand().duplicate(true)
	var soll: int = SCHRITTE[int(d.s)][1]
	var vor := int(d.n)
	if vor >= soll:
		return
	d.n = mini(soll, vor + n)
	main.prog["rival"] = d
	if int(d.n) >= soll:
		main._send_team(0, "Geschafft! Zeigt es Kasimir von Span. Folge den Pfeilen am Boden!")
		fk.wegvogel.zu_ort.rpc("rivale")
		main.sync_prog.rpc(main.prog)
	elif soll <= 5 or int(d.n) % 5 == 0:
		main.sync_prog.rpc(main.prog)


@rpc("any_peer", "call_local", "reliable")
func req_tun(was: String) -> void:
	if multiplayer.is_server() and da(main._sender(), 7.0):
		tun(main._sender(), was)


func tun(s: int, was: String) -> void:
	var d := stand().duplicate(true)
	var i := int(d.s)
	match was:
		"geben":
			if i >= SCHRITTE.size() or not SCHRITTE[i][0] in ["holz", "banane"]:
				return
			var fehlt := int(SCHRITTE[i][1]) - int(d.n)
			var n := 0
			if SCHRITTE[i][0] == "holz":
				n = holz_nehmen(s, fehlt)
			else:
				n = mini(fehlt, main.hat(s, "banane"))
				main.nimm(s, "banane", n)
				main._send_inv(s)
			if n > 0:
				weiter(s, n)
				main.sync_prog.rpc(main.prog)  # sein Holz ist weg, also sieht er auch die neue Zahl
		"zeigen":
			if i >= SCHRITTE.size() or int(d.n) < int(SCHRITTE[i][1]):
				return
			var g: float = fk.preis(3.0 + i)
			main.money += g
			main._send_team(0, "Kasimir von Span staunt! Er zahlt %s." % main.fmt(g))
			d.s = i + 1
			d.n = 0
			main.prog["rival"] = d
			main.sync_prog.rpc(main.prog)
			fx.rpc("staunt", i, main._pname(s))
		"lehren":
			if i != SCHRITTE.size():
				return
			d.s = i + 1
			d["lehrer"] = main._pname(s)
			main.prog["rival"] = d
			main.sync_prog.rpc(main.prog)
			fx.rpc("freund", i, main._pname(s))
		"gabe":
			if i > SCHRITTE.size() and fk.heute_frei(s, "kasimir", 1):
				fk.heute_plus(s, "kasimir")
				var it: String = GABEN[randi() % GABEN.size()]
				main._give(s, it, 2)
				main._tell(s, "Kasimir hat dir etwas aufgehoben: zweimal %s." % main.ITEMS[it].name)
				main.sync_prog.rpc(main.prog)


@rpc("authority", "call_local", "reliable")
func fx(was: String, i: int, wer: String) -> void:
	if headless or node == null:
		return
	if fk.ort_auf == self and main.overlay_kind == "ort7":
		main.open_overlay("")
	var o := welt(DA + Vector3(0, 2.4, 0))
	if was == "staunt":
		kasi["staunt"] = 3.0
		sagen(SCHRITTE[i][3], 7.0)
		main.play_sfx("ausruf", o)
		main.chips(o, Color(1, 0.85, 0.35), 20)
	else:
		kasi["freut"] = 6.0
		sagen("Das hat Spaß gemacht! Und es war gar nicht laut. Na ja. Ein bisschen.", 8.0)
		main.confetti_at(o)
		main.play_sfx("fanfare", o)
		main.show_banner("EIN NEUER FREUND", tr("%s hat Kasimir gezeigt, wie man sägt. Er hängt gleich ein neues Bild auf.") % wer)


# ---------------------------------------------------------------- Bauen und Bild

func _ort() -> void:
	fk.teil(node, KGLB, "EitelSpiegel", Vector3(1.0, 0, 0.75), 0.75)
	bilder = [fk.teil(node, KGLB, "EitelBild", Vector3(-0.98, 0, 0.7), -0.4), fk.teil(node, KGLB, "FreundBild", Vector3(-0.98, 0, 0.7), -0.4)]
	podest = fk.teil(node, KGLB, "EitelPodest", DA, 0.0, 0.75)
	kasi = figur_bauen(node, DA, 0.0)
	kasi["blase"] = fk.blase(kasi.n, 2.75)
	figur = kasi
	fk.kollision(node, [[Vector3(0.7, 1.9, 0.6), DA + Vector3(0, 0.95, 0)], [Vector3(0.8, 1.7, 0.3), Vector3(1.0, 0.85, 0.75)], [Vector3(0.8, 1.6, 0.5), Vector3(-0.98, 0.8, 0.8)]])


func _takt(_delta: float) -> void:
	if headless:
		return
	kasi.n.visible = fk.kasduell.phase == ""   # Update 179: gerade zu Besuch im Camp
	var s := schritt()
	if s == gebaut:
		return
	gebaut = s
	podest.visible = s >= 3
	kasi.n.position = DA + Vector3(0, 0.375 if s >= 3 else 0.0, 0)
	bilder[0].visible = s <= SCHRITTE.size()
	bilder[1].visible = s > SCHRITTE.size()


func _nah(delta: float) -> void:
	var u := t()
	var staunt := float(kasi.get("staunt", 0.0))
	var freut := float(kasi.get("freut", 0.0))
	kasi["staunt"] = maxf(0.0, staunt - delta)
	kasi["freut"] = maxf(0.0, freut - delta)
	var lp: Vector3 = main.local_player.global_position
	var bei: bool = lp.distance_to(kasi.n.global_position) < 5.0
	# Allein schaut er in den Spiegel, kommt jemand, dreht er sich um
	var y: float = main._yaw_to(kasi.n.global_position, lp) - node.global_rotation.y if bei else -2.2 + sin(u * 0.5) * 0.2
	kasi.n.rotation.y = lerp_angle(kasi.n.rotation.y, y, minf(1.0, delta * 3.0))
	kasi.k.position.y = absf(sin(u * 7.0)) * 0.14 if freut > 0.0 else 0.0
	kasi.k.rotation.x = 0.06 + sin(u * 1.1) * 0.015 - (0.16 if staunt > 0.0 else 0.0)
	kasi.kopf.rotation = Vector3(0.12 - (0.2 if staunt > 0.0 else 0.0), sin(u * 0.8) * 0.2, sin(u * 0.6) * 0.06)
	var kaemmt := fmod(u, 9.0) < 3.0 and staunt <= 0.0 and freut <= 0.0 and ruf <= 0.0
	kasi.arm_r.rotation = Vector3(2.75 + sin(u * 6.0) * 0.18, 0, -0.35) if kaemmt else (Vector3(2.6, 0, 0.5) if staunt > 0.0 or freut > 0.0 else Vector3(-0.35, 0, 0.55))   # sonst die Hand in der Hüfte
	kasi.arm_l.rotation = Vector3(2.6, 0, -0.5) if staunt > 0.0 or freut > 0.0 else Vector3(-0.35 + (0.5 + sin(u * 5.0) * 0.2 if ruf > 0.0 else 0.0), 0, -0.55)


# ---------------------------------------------------------------- Ziel und Fenster

func target(_p: Vector3) -> Array:
	if headless or node == null or not kasi.n.visible or not fk.nah(node, 5.5):
		return []
	return ["kasi", 0] if fk.schaut(kasi.n.global_position + Vector3(0, 1.3, 0), 3.8, 0.8) else []


func prompt(_z: Array) -> String:
	return "[E] Mit Kasimir von Span reden"


func use(_z: Array) -> void:
	antwort = ""
	main.play_sfx("huhu", kasi.n.global_position, -6.0, 0.85)
	auf()


func fuellen() -> void:
	var i := schritt()
	kopf("KASIMIR VON SPAN", "ks_kopf", "Der beste Holzfäller der Welt. Sagt er." if i <= SCHRITTE.size() else "Euer Freund aus dem Nachbartal.")
	if i < SCHRITTE.size():
		var a: Array = SCHRITTE[i]
		var n := int(stand().n)
		absatz("[center]%s[/center]" % (tr(antwort) if antwort != "" else tr(a[2])), 22)
		var kn := []
		if n >= int(a[1]):
			kn.append(["Zeigen, was ihr geschafft habt", true, func(): req_tun.rpc_id(1, "zeigen")])
		elif a[0] in ["holz", "banane"]:
			kn.append(["Abgeben", true, func(): _dann("geben")])
		kn.append(["Zurück angeben", true, _angeben])
		main.guistil.kachel(main.overlay_body, {"holz": "st_holzlager", "banane": "item_banane"}.get(a[0], "auftrag"), main.guistil.GOLD, tr(a[4]) % [a[1]] if "%d" in a[4] else a[4], "Geschafft! Er glaubt es noch nicht." if n >= int(a[1]) else tr("%d von %d") % [n, a[1]], kn, "card_max")
	elif i == SCHRITTE.size():
		absatz("[center]%s[/center]" % tr(BEICHTE), 22)
		main.guistil.kachel(main.overlay_body, "ks_kopf", main.guistil.GOLD, "Kasimir hat ein Geheimnis", "Er flüstert es ganz leise.", [["Zeigen, wie man sägt", true, func(): req_tun.rpc_id(1, "lehren")]], "card_max")
	else:
		absatz("[center]%s[/center]" % (tr(antwort) if antwort != "" else tr(FREUND[int(t()) % FREUND.size()])), 22)
		var frei: bool = fk.heute_frei(main._my_id(), "kasimir", 1)
		main.guistil.kachel(main.overlay_body, "ks_freund", main.guistil.GOLD, "Ein kleines Geschenk", "Er hebt dir jeden Tag etwas auf." if frei else "Heute hast du es schon bekommen. Nach der Nacht im Camp gibt es wieder etwas.",
			[["Annehmen", frei, func(): _dann("gabe")], ["Zusammen angeben", true, _angeben]], "card_max")


func _angeben() -> void:

	var p: Array = ANGEBEN.pick_random()
	antwort = "[i]%s[/i]\n%s" % [tr(p[0]), tr(p[1])]
	main.open_overlay("ort7")


func _dann(was: String) -> void:
	req_tun.rpc_id(1, was)
	await get_tree().create_timer(0.25).timeout
	if fk.ort_auf == self and main.overlay_kind == "ort7":
		main.open_overlay("ort7")


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("rival")
	var war := [main.money, main.wood_store, main.inv.get(1, {}).duplicate(), main.carry_list.get(1, []).duplicate(), main.prog.get("tag_limit")]
	main.prog.erase("rival")
	main.money = 0.0
	tun(1, "zeigen")
	if schritt() != 0:
		f.append("rivale zu früh")
	weiter(1, 99)
	tun(1, "zeigen")
	weiter(1, 3)
	tun(1, "zeigen")
	main._set_carry_list(1, [])
	main.wood_store = 20
	tun(1, "geben")
	tun(1, "zeigen")
	if schritt() != 2 or int(stand().n) != 20 or main.wood_store != 0:
		f.append("rivale Holz %s" % str(stand()))
	main.wood_store = 20
	tun(1, "geben")
	tun(1, "zeigen")
	main.inv[1] = {"banane": 9}
	tun(1, "geben")
	if schritt() != 3 or main.wood_store != 15 or main.hat(1, "banane") < 4:
		f.append("rivale Bananen %s" % str(stand()))
	tun(1, "zeigen")
	tun(1, "lehren")
	weiter(1, 1)
	tun(1, "zeigen")
	tun(1, "gabe")
	tun(1, "lehren")
	if schritt() != 6 or main.money <= 0.0 or stand().get("lehrer", "") != main._pname(1):
		f.append("rivale Freund %s" % str(stand()))
	main.prog.erase("tag_limit")
	main.inv[1] = {}
	tun(1, "gabe")
	tun(1, "gabe")
	if main.inv[1].values() != [2]:
		f.append("rivale Geschenk %s" % str(main.inv[1]))
	main.money = war[0]
	main.wood_store = war[1]
	main.inv[1] = war[2]
	main._set_carry_list(1, war[3])
	for x in [["tag_limit", war[4]], ["rival", alt]]:
		if x[1] == null:
			main.prog.erase(x[0])
		else:
			main.prog[x[0]] = x[1]
	return f


func posen() -> void:
	foto("t170_kasimir", Vector3(0.9, 0.0, -3.0), Vector3(0, 1.4, 0.2), func(): main.prog["rival"] = {"s": 0, "n": 0}, -0.02)
	foto("t170_kasimir_freund", Vector3(-1.0, 0.1, -3.2), Vector3(-0.2, 1.5, 0.2), func(): main.prog["rival"] = {"s": 6, "n": 0}, -0.02)
	foto("t170_kasimir_fenster", Vector3(0.6, 0.0, -2.8), Vector3(0, 1.4, 0.2), func():
		main.prog["rival"] = {"s": 2, "n": 8}
		antwort = ""
		auf(), -0.02)
