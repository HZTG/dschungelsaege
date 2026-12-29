extends RefCounted
## Runde 215: Pinos Programmheft. Links alle Stücke zum Aufführen, dazu der Baukasten für eigene (stuecke215.gd). Gehört zu schattentheater.gd

const SK := preload("res://stuecke215.gd")
var reiter := 0            # 0 Programm, 1 Baukasten
var bau := {}              # {n, e, b} in Arbeit
var platz := 0             # welches der eigenen Stücke
var bild := 0              # welches Bild gerade gebaut wird


func neu(th: Node) -> void:
	reiter = 1
	platz = eigene(th, th.fk.ich()).size()
	bau = {"n": randi() % SK.NAMEN.size(), "e": randi() % SK.ENDEN.size(), "b": [zufall(th), zufall(th), zufall(th)]}
	bild = 0


func eigene(th: Node, nm: String) -> Array:
	return th.main.prog.get("schatten", {}).get("eigen", {}).get(nm, [])


func zufall(th: Node) -> Array:
	var a: int = randi() % th.REIHE.size()
	return [randi() % SK.ORT.size(), randi() % SK.SAETZE.size(), a, partner(th, a).pick_random(), [0, 0, 1, 2, 3, 4, 5].pick_random()]


func partner(th: Node, a: int) -> Array:
	return range(th.REIHE.size()).filter(func(k): return th.passt(th.REIHE[a], th.REIHE[k]))


func fill(th: Node) -> void:
	var body: VBoxContainer = th.main.overlay_body
	th.kopf("PINOS PROGRAMMHEFT", "Such dir ein Stück aus oder schreib dein eigenes. Abends schaut Publikum zu.")
	th.main.overlay_icon.texture = th.main.icon_tex("sh_affe")
	th.main.overlay_icon.visible = true
	th.main.guistil.reiter(body, ["Programm", "Mein Stück"], reiter, func(i):
		reiter = i
		if i == 1 and bau.is_empty():
			neu(th)
		th.main._fill_overlay())
	if reiter == 0:
		_programm(th, body)
	else:
		_baukasten(th, body)


func _los(th: Node, k: int, nm: String, i: int) -> void:
	th.main.open_overlay("")
	th.req_programm.rpc_id(1, k, nm, i)


func _programm(th: Node, body: Node) -> void:
	var g: Node = th.main.guistil
	var r: GridContainer = g.raster(body)
	var da: Array = th.main.prog.get("schatten", {}).get("st", {}).get(th.fk.ich(), []).map(func(x): return int(x))
	for k in SK.STUECKE.size():
		var s: Array = SK.STUECKE[k]
		g.kachel(r, "sh_" + s[2][0][2], g.GOLD, s[0], th.tr("Schon aufgeführt!") if k in da else th.tr("Noch nie gespielt. Sechs Bilder und ein Schluss, den keiner erwartet."), [["Aufführen", th.st.m == "frei", _los.bind(th, k, "", 0)]], "card_max" if k in da else "card")
	var alle: Dictionary = th.main.prog.get("schatten", {}).get("eigen", {})
	if alle.values().any(func(l): return not l.is_empty()):
		g.leiste(body, "Selbst geschrieben")
		r = g.raster(body)
	for nm in alle:
		for i in alle[nm].size():
			var s: Array = SK.bauen(alle[nm][i], th.REIHE)
			var kn := [["Aufführen", th.st.m == "frei", _los.bind(th, -1, nm, i)]]
			if nm == th.fk.ich():
				kn.append(["Umschreiben", true, func():
					bau = alle[nm][i].duplicate(true)
					platz = i
					bild = 0
					reiter = 1
					th.main._fill_overlay()])
				kn.append(["Weg damit", true, func(): th.req_eigen.rpc_id(1, i, {})])
			g.kachel(r, "sh_" + s[2][0][2], g.GOLD, th.titel(s), th.tr("Von %s · %d Bilder") % [nm, s[2].size()], kn, "card")


func _baukasten(th: Node, body: Node) -> void:
	var g: Node = th.main.guistil
	var s: Array = SK.bauen(bau, th.REIHE)
	bild = clampi(bild, 0, bau.b.size() - 1)
	var dreh := func(d: Dictionary, k: String, n: int, um: int): d[k] = posmod(int(d[k]) + um, n)
	th.wahl(body, "Titel", th.titel(s), func(um): dreh.call(bau, "n", SK.NAMEN.size(), um))
	th.wahl(body, "Bild", th.tr("%d von %d") % [bild + 1, bau.b.size()], func(um): bild = posmod(bild + um, bau.b.size()))
	var z: Array = bau.b[bild]
	var zd := func(i: int, n: int, um: int): z[i] = posmod(int(z[i]) + um, n)
	th.wahl(body, "Wo?", th.tr(SK.ORT.values()[int(z[0])]), func(um): zd.call(0, SK.ORT.size(), um))
	th.wahl(body, "Wer?", th.wer(th.REIHE[int(z[2])]), func(um):
		zd.call(2, th.REIHE.size(), um)
		if not int(z[3]) in partner(th, int(z[2])):
			z[3] = partner(th, int(z[2]))[0])
	th.wahl(body, "Mit wem?", th.wer(th.REIHE[int(z[3])]), func(um):
		var p := partner(th, int(z[2]))
		z[3] = p[posmod(p.find(int(z[3])) + um, p.size())])
	th.wahl(body, "Was passiert?", th.satz(s[2][bild][1], s[2][bild][2], s[2][bild][3]), func(um): zd.call(1, SK.SAETZE.size(), um))
	th.wahl(body, "Überraschung", th.tr(SK.EFFEKT[int(z[4])][1]), func(um): zd.call(4, SK.EFFEKT.size(), um))
	th.wahl(body, "Schluss", th.tr(s[1]), func(um): dreh.call(bau, "e", SK.ENDEN.size(), um))
	var r: HBoxContainer = th.main._row(body)
	g.knopf(r, "Neues Bild", bau.b.size() < SK.BILDER_MAX, func():
		bild += 1
		bau.b.insert(bild, zufall(th))
		th.main._fill_overlay())
	g.knopf(r, "Bild weg", bau.b.size() > 1, func():
		bau.b.remove_at(bild)
		th.main._fill_overlay())
	g.knopf(r, "Würfeln", true, func():
		bau.b[bild] = zufall(th)
		th.main.play_sfx("wuerfel", null, -8.0, 1.0)
		th.main._fill_overlay())
	var voll: bool = platz >= SK.EIGENE_MAX
	if voll:
		g.hinweis(body, "In deinem Heft ist Platz für drei Stücke. Das hier ersetzt das letzte.")
	g.knopf(body, "Ins Heft schreiben", true, func():
		th.req_eigen.rpc_id(1, mini(platz, SK.EIGENE_MAX - 1), bau)
		bau = {}
		reiter = 0
		th.main.play_sfx("ping"))
