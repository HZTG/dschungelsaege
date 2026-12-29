extends "res://einfallort.gd"
## Runde 196 Idee H "Entdecker-Wand": im Westen vom Camp hängt, was ihr im Wald schon gefunden habt: Orte, Leute und Wunder.
## Gefundenes hängt als buntes Bild, was in offenen Zonen noch fehlt als dunkler Umriss, dazu ein sanfter Hinweis auf das Nächste.
## Eine Lupe wandert über die Wand und bleibt am nächsten Umriss stehen. Neue Bilder fliegen erst an, wenn jemand davor steht.
## Die geheimen Orte zeigt schon der Globus und Opas Fotos hängen dort (andenken.gd), sie kommen hier nicht noch einmal vor.
## Kein eigener Spielstand: alles steht schon in prog (spaet, verb, zq, wunder, affendorf).

const Fern216 := preload("res://fern216.gd")
const PLATZ := AABB(Vector3(-3.2, 0.1, -0.7), Vector3(6.4, 3.6, 1.3))
const RINGE := [62.0, 64.0]
const MODELL := "dorf199"
const VERBORGEN := [4, 5, 6, 8, 9, 10, 11]       # Nummern in verborgen.gd ORTE, jeder Ort nur einmal
const NICHT := 25                                # Zone 25 und die Wurzeln bleiben eine Überraschung
const FELDER := ["Orte", "Leute", "Wunder"]
const SPALTEN := [9, 5, 3]
const ZEILEN := [9, 5, 4]
const FELD := Vector2(1.66, 1.88)
const FELD_X := [1.83, 0.0, -1.83]               # Vorderseite ist -Z: links für den Betrachter ist +X
const FELD_Y := 1.73
const PX := 88
const NEU_WEIT := 11.0

var felder := []              # je Feld {bild: Material, text: Label3D}
var lupe: Node3D
var rahmen: MeshInstance3D    # goldener Rahmen um das Nächste
var hell: StandardMaterial3D
var gezeigt := {}             # was schon als Bild hängt
var sig := ""
var acc := 0.0
var dran := Vector3.ZERO      # Platz auf der Wand, an dem die Lupe stehen bleibt
var reiter := 0


func _init() -> void:
	_init_name("entdeckerwand")


# ---------------------------------------------------------------- Was gibt es zu finden?

## [Schlüssel, Name, Bild, Zone, gefunden, Hinweis]
func liste(feld: int) -> Array:
	var a := []
	if feld == 0:
		var sp: Node = main.draussen.spaet
		for z in sp.DINGE:
			var zo: int = z % 100
			if zo != NICHT and z < 200:
				a.append(["s%d" % z, sp.DINGE[z][1], "sz_%d" % z, zo, sp.entdeckt(z), tr(sp.DINGE[z][4]).trim_prefix("Lumi: ")])
		var vb: Node = main.draussen.verborgen
		for i in VERBORGEN:
			var h := tr(vb.ORTE[i][5]).trim_prefix("Lumi: ")
			a.append(["v%d" % i, vb.ORTE[i][4], "vb_%s" % ["stumpf", "dorf", "wurzel", "labyrinth", "garten", "murmel", "karussell"][VERBORGEN.find(i)], int(vb.ORTE[i][2]), vb.entdeckt(i),
				h if h != "" else tr("Vier Stücke einer alten Karte liegen im Wald. Zusammen zeigen sie den Weg.")])
		var af: Node = fk.affendorf
		a.append(["a", "Affen-Dorf", "affenkoenig", af.AB_ZONE, af.q() > 0, tr("Im Wald gibt es ein Dorf, in dem nur Affen wohnen. Ihr Baumhaus ist kaputt.")])
		for m in [fk.fern_mammut, fk.fern_popcorn, fk.fern_pilz, fk.fern_schafe, fk.fern_kranich, fk.fern_streit, fk.fern_netz, fk.fern_domino, fk.fern_tilda, fk.vogelband, fk.fern_schlange, fk.fern_ameisenbaer, fk.fern_kroko, fk.fern_maschine, fk.fern_axtbaum, fk.fern_zeit, fk.fern_karla, fk.fern_skelett]:  # Runde 210
			a.append(["f%d" % m.wild, m.name_da, "sz_fern%d" % m.wild, m.wild, m.entdeckt(), tr(m.ruf).trim_prefix("Lumi: ")])
		for m in [fk.kullertal, fk.yeti, fk.wintertal, fk.kurbad]:  # Runde 215, 217
			a.append(["q" + m.art, m.name_da, m.bild_name(), m.wild, m.entdeckt(), tr(m.ruf).trim_prefix("Lumi: ")])
		for m in fk.module:  # Update 216: mehrere Orte teilen sich eine Zone, darum der eigene Name als Schlüssel
			if m is Fern216:
				a.append(["g" + m.art, m.name_da, m.bild_name(), m.wild, m.entdeckt(), tr(m.ruf).trim_prefix("Lumi: ")])
		var pr: Dictionary = main.prog   # Runde 216: was seit Runde 215 dazukam und nicht zu den Fern-Orten gehört
		for e in [["x1", "Sockenland", "ein_sockenthron", 1, pr.get("stube", {}).values().any(func(d): return int(d.get("sk", 0)) > 0), "In deinem Haus fehlt immer eine Socke. Folge dem Gang unter deinem Haus."],
			["x4", "Kopfüber-Höhle", "vb_hoehle", fk.kopfhoehle.ZONE, int(pr.get("hoehle", {}).get("f", 0)) > 0, "Irgendwo am Waldweg liegt ein Loch, in dem oben unten ist."],
			["x7", "Ottokar im Bergsee", "otto216", 7, int(pr.get("verb", {}).get("otto", 0)) > 0, "Im versunkenen Dorf hängt eine Glocke an einer Boje. Läutet sie drei Mal."],
			["x9", "Bibber-Ei", "ei216", 9, int(pr.get("riesenei", {}).get("s", 0)) + int(pr.get("riesenei", {}).get("o", 0)) > 0, "In Zone 9 klappert ein Ei mit den Zähnen. Ihm ist kalt."],
			["x13", "Traum des Riesen", "traum216", 13, int(pr.get("traum", {}).get("n", 0)) > 0, "Lehnt euch an das Ohr des schlafenden Riesen in Zone 13."],
			["n1", "Schlafwandler", "nacht_schlaf", 1, _nachts("schlafwandler"), "Nachts läuft manchmal einer eurer Helfer schlafend durch den Wald. Bringt ihn ins Bett, ohne ihn zu wecken."],
			["n2", "Gespenst Bettina", "nacht_geist", 1, _nachts("gespenst"), "Nachts weint jemand im Wald. Es hat Angst vor euch. Schleicht euch an und redet mit ihm."],
			["n3", "Polarlicht", "nacht_polar", 1, _nachts("polarlicht"), "In manchen Nächten berührt grünes Licht den Boden. Stellt euch hinein, dann wächst etwas."],
			["n4", "Geheime Party der Tiere", "nacht_party", 1, _nachts("nachtparty"), "Hört ihr nachts Trommeln im Wald? Geht leise hin, dann dürft ihr mitfeiern."],
			["n5", "Längste Leiter der Welt", "nacht_mond", 2, _nachts("mondleiter"), "Eines Nachts geht dem Mond das Licht aus. Jemand muss die Birne wechseln."]]:
			a.append([e[0], e[1], e[2], e[3], e[4], tr(e[5])])
		if main.inseln_open():
			a.append(["i", "Dschungel-Dorf", "insel", NICHT, main.prog.get("dorf199", {}).has("da"), tr("Auf der ersten Insel riecht es nach Suppe, und abends hört man Trommeln.")])
	elif feld == 1:
		for z in range(1, 26):
			a.append(["l%d" % z, fk.zonenleute.LEUTE[z].n, "zl_%d" % z, z, int(fk.zonenleute.daten(z)[0]) > 0, tr("Neben einem Weg in Zone %d wartet jemand auf dich.") % z])
	else:
		for z in fk.wunder.WUNDER:
			var rest: int = maxi(0, fk.wunder.noetig(z) - fk.wunder.baeume(z))
			a.append(["w%d" % z, fk.wunder.WUNDER[z][0], "wu_%d" % z, z, fk.wunder.wach(z), tr("In Zone %d schläft ein Wunder. Es wacht auf, wenn ihr dort noch %d Bäume fällt.") % [z, rest] if rest > 0 else tr("In Zone %d ist ein Wunder bereit. Weck es auf!") % z])
	a.sort_custom(func(x, y): return x[3] < y[3])
	return a


## Welcher Umriss kommt als Nächstes? Der mit der kleinsten Zone in offenen Zonen, -1 = keiner
func naechstes(l: Array) -> int:
	for i in l.size():
		if not l[i][4] and l[i][3] <= int(main.unlocked_zone):
			return i
	return -1


## Wo ist das in der Welt? INF = noch nicht zu sagen
func wo_ist(k: String) -> Vector3:
	var n := k.substr(1).to_int()
	match k[0]:
		"s": return main.draussen.spaet.ort(n).p
		"v": return main.draussen.verborgen.ort(n).p
		"a": return fk.affendorf.ORT
		"f":
			for m in fk.module:
				if m.get("name_da") != null and m.wild == n:
					return m.node.position if m.node.visible else Vector3.INF
		"q":
			for m in [fk.kullertal, fk.yeti, fk.wintertal, fk.kurbad]:
				if m.art == k.substr(1):
					return m.node.position if m.node.visible else Vector3.INF
		"g":
			for m in fk.module:
				if m is Fern216 and m.art == k.substr(1):
					return m.node.position if m.node.visible else Vector3.INF
		"i": return main.INSELN[0].pos
		"x":
			match n:
				1: return Vector3.INF   # unter jedem Haus
				4: return fk.kopfhoehle.EINGANG
				7: return main.draussen.verborgen.ort(5).p
				9: return fk.riesenei.node.position if fk.riesenei.node else Vector3.INF
			return main.draussen.spaet.ort(13).p
		"l": return fk.zonenleute.ort(n).p
		"n":   # Runde 217: nur solange es gerade läuft
			var z: Array = fk.nachtregie.zeichen()
			return z[0] if not z.is_empty() and fk.nachtregie.dran == fk.nachtregie.REIHE_N[n - 1] else Vector3.INF
	var o: Node3D = fk.wunder._naechste(n)
	return o.global_position if o else Vector3.INF


# ---------------------------------------------------------------- Bauen

## Runde 217: Abenteuer der Nacht (nachtregie.gd), schon einmal geschafft?
func _nachts(was: String) -> bool:
	return int(fk.nachtregie.stand("nacht").get(was, 0)) > 0


func bauen() -> void:
	node = Node3D.new()
	node.name = "EntdeckerWand"
	main.add_child(node)
	fk.kollision(node, [[Vector3(5.9, 3.0, 0.35), Vector3(0, 1.5, 0)]])
	if not headless:
		fk.teil(node, MODELL, "WandGestell", Vector3.ZERO).visibility_range_end = 150.0
		for i in 3:
			var q := QuadMesh.new()
			q.size = FELD
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.albedo_color = Color(0.92, 0.9, 0.86)
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			q.material = m
			var mi := MeshInstance3D.new()
			mi.mesh = q
			mi.position = Vector3(FELD_X[i], FELD_Y, -0.03)
			mi.rotation.y = PI
			mi.visibility_range_end = 60.0
			node.add_child(mi)
			var l: Label3D = fk.schild(node, "", Vector3(FELD_X[i], 2.81, -0.035), 40, Color(1.0, 0.9, 0.62))
			l.visibility_range_end = 40.0
			felder.append({"bild": m, "text": l})
		hell = StandardMaterial3D.new()
		hell.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		hell.albedo_color = Color(1.0, 0.8, 0.25)
		rahmen = _rahmen_bauen()
		lupe = fk.teil(node, MODELL, "Lupe", Vector3(0, 1.7, -0.3), 0.0, 1.15)
		lupe.visibility_range_end = 45.0
	fk.verstecken(self)


## Vier Leisten in einem Stück, damit der Rahmen nur einmal gezeichnet wird
func _rahmen_bauen() -> MeshInstance3D:
	var st := SurfaceTool.new()
	for e in [[Vector3(1.1, 0.07, 0.02), Vector3(0, 0.52, 0)], [Vector3(1.1, 0.07, 0.02), Vector3(0, -0.52, 0)], [Vector3(0.07, 1.1, 0.02), Vector3(0.52, 0, 0)], [Vector3(0.07, 1.1, 0.02), Vector3(-0.52, 0, 0)]]:
		var b := BoxMesh.new()
		b.size = e[0]
		st.append_from(b, 0, Transform3D(Basis(), e[1]))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = hell
	mi.visibility_range_end = 45.0
	node.add_child(mi)
	return mi


## Mitte der Kachel auf der Wand
func kachel_ort(feld: int, i: int) -> Vector3:
	var g := Vector2(FELD.x / SPALTEN[feld], FELD.y / ZEILEN[feld])
	return Vector3(FELD_X[feld] + FELD.x * 0.5 - g.x * (i % SPALTEN[feld] + 0.5), FELD_Y + FELD.y * 0.5 - g.y * (i / SPALTEN[feld] + 0.5), -0.05)


## Ein ganzes Feld als ein Bild: 65 Bilder kosten so nur drei Zeichenaufrufe
func _malen(feld: int, l: Array) -> ImageTexture:
	var gr := Vector2i(PX * SPALTEN[feld], PX * ZEILEN[feld] if feld != 0 else int(PX * SPALTEN[0] * FELD.y / FELD.x))
	gr.y = int(gr.x * FELD.y / FELD.x)
	var zelle := Vector2(gr.x / float(SPALTEN[feld]), gr.y / float(ZEILEN[feld]))
	var im := Image.create(gr.x, gr.y, false, Image.FORMAT_RGBA8)
	im.fill(Color(0.42, 0.28, 0.16))
	for i in mini(l.size(), SPALTEN[feld] * ZEILEN[feld]):
		var e: Array = l[i]
		var auf: bool = e[3] <= int(main.unlocked_zone)
		var r := Rect2i(Vector2i(Vector2(i % SPALTEN[feld], i / SPALTEN[feld]) * zelle) + Vector2i(3, 3), Vector2i(zelle) - Vector2i(6, 6))
		if not auf and not e[4]:
			im.fill_rect(r, Color(0.36, 0.235, 0.135))
			continue
		im.fill_rect(r, Color(0.98, 0.93, 0.8) if e[4] else Color(0.74, 0.62, 0.45))
		im.fill_rect(r.grow(-3), Color(0.72, 0.86, 0.72) if e[4] else Color(0.62, 0.5, 0.35))
		var tex: Texture2D = main.icon_tex(e[2])
		if tex == null:
			continue
		var b := tex.get_image()
		if b.is_compressed():
			b.decompress()
		b.convert(Image.FORMAT_RGBA8)
		var s := mini(r.size.x, r.size.y) - 8
		b.resize(s, s, Image.INTERPOLATE_LANCZOS)
		var hin := r.position + (r.size - Vector2i(s, s)) / 2
		if e[4] and gezeigt.has(e[0]):
			im.blend_rect(b, Rect2i(0, 0, s, s), hin)
		else:
			var u := Image.create(s, s, false, Image.FORMAT_RGBA8)
			u.fill(Color(0.24, 0.15, 0.09))
			im.blit_rect_mask(u, b, Rect2i(0, 0, s, s), hin)
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)


# ---------------------------------------------------------------- Ablauf

func _process(delta: float) -> void:
	if not ort_da() or headless:
		return
	acc -= delta
	if acc <= 0.0:
		acc = 1.0
		if fk.nah(node, 70.0):
			_zeigen()
	if not fk.nah(node, 45.0):
		return
	var t := Time.get_ticks_msec() * 0.001
	# Die Lupe schaut kurz hierhin und dorthin und kommt immer wieder zum Nächsten zurück
	var ziel := dran
	if ziel == Vector3.ZERO or fmod(t, 14.0) > 9.0:
		ziel = Vector3(sin(t * 0.7) * 2.3, 1.75 + sin(t * 1.1) * 0.6, 0.0)
	ziel += Vector3(sin(t * 1.9) * 0.05, cos(t * 1.4) * 0.05 , -0.24)
	lupe.position = lupe.position.lerp(ziel, minf(1.0, delta * 1.8))
	lupe.rotation.z = sin(t * 1.6) * 0.12
	if rahmen.visible:
		var g := 0.75 + 0.25 * sin(t * 3.0)
		hell.albedo_color = Color(1.0, 0.8 * g + 0.1, 0.25 * g)


func _zeigen() -> void:
	var l := [liste(0), liste(1), liste(2)]
	var erst := gezeigt.is_empty()
	var neu := []
	for f in 3:
		for i in l[f].size():
			if l[f][i][4] and not gezeigt.has(l[f][i][0]):
				if erst:
					gezeigt[l[f][i][0]] = true
				else:
					neu.append([f, i, l[f][i]])
	if erst:
		gezeigt["-"] = true
	elif not neu.is_empty() and fk.nah(node, NEU_WEIT):  # eins nach dem anderen, sonst sieht man keins
		gezeigt[neu[0][2][0]] = true
		_anfliegen(neu[0][0], neu[0][1], neu[0][2])
		acc = 1.6
	var s := "%d %s %s" % [main.unlocked_zone, gezeigt.keys(), l.map(func(x): return x.size())]
	if s == sig:
		return
	sig = s
	var best := []
	for f in 3:
		felder[f].bild.albedo_texture = _malen(f, l[f])
		var da: int = l[f].filter(func(e): return e[4]).size()
		felder[f].text.text = "%s %d/%d" % [tr(FELDER[f]).to_upper(), da, l[f].size()]
		felder[f].text.modulate = Color(1.0, 0.8, 0.25) if da == l[f].size() else Color(1.0, 0.92, 0.72)
		var n := naechstes(l[f])
		if n >= 0 and (best.is_empty() or l[f][n][3] < best[2]):
			best = [f, n, l[f][n][3]]
	rahmen.visible = not best.is_empty()
	dran = Vector3.ZERO
	if not best.is_empty():
		dran = kachel_ort(best[0], best[1])
		rahmen.position = dran
		rahmen.scale = Vector3(FELD.x / SPALTEN[best[0]], FELD.y / ZEILEN[best[0]], 1.0)


## Ein neues Bild kommt aus dem Wald angesegelt und klebt sich an seinen Platz
func _anfliegen(f: int, i: int, e: Array) -> void:
	var b := Sprite3D.new()
	b.texture = main.icon_tex(e[2])
	b.pixel_size = 0.9 / maxf(1.0, b.texture.get_width() if b.texture else 96.0)
	b.position = Vector3(randf_range(-3.0, 3.0), 4.6, -3.0)
	b.rotation.y = PI
	node.add_child(b)
	var hin := kachel_ort(f, i) + Vector3(0, 0, -0.04)
	var tw := create_tween().set_parallel()
	tw.tween_property(b, "position", hin, 1.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(b, "scale", Vector3.ONE * (FELD.x / SPALTEN[f] / 0.9), 1.1)
	tw.tween_property(b, "rotation:z", TAU, 1.1)
	tw.chain().tween_callback(func():
		b.queue_free()
		main.chips(node.to_global(hin), Color(1.0, 0.85, 0.4), 14)
		main.play_sfx("papier" if main.sfx.has("papier") else "ping", node.global_position, -4.0)
		main.float_text(node.to_global(hin + Vector3(0, 0.35, -0.2)), tr(e[1]), Color(1.0, 0.9, 0.5), 40))


# ---------------------------------------------------------------- [E]

func target(_p: Vector3) -> Array:
	if node == null or not node.is_visible_in_tree():
		return []
	for x in [0.0, 1.83, -1.83]:
		if fk.schaut(node.to_global(Vector3(x, 1.7, 0)), 5.0, 0.86):
			return [0]
	return []


func prompt(_t: Array) -> String:
	return "[E] Entdecker-Wand ansehen"


func use(_t: Array) -> void:
	fk.oeffnen(self)


func fill() -> void:
	var g: Node = main.guistil
	var body: VBoxContainer = main.overlay_body
	kopf("ENTDECKER-WAND", "Bunte Bilder habt ihr schon gefunden. Dunkle Umrisse warten noch auf euch.")
	g.reiter(body, FELDER, reiter, func(i: int):
		reiter = i
		main._fill_overlay())
	var l := liste(reiter)
	var auf: Array = l.filter(func(e): return e[4] or e[3] <= int(main.unlocked_zone))
	g.balken(g.blatt(body), auf.filter(func(e): return e[4]).size(), l.size(), "%d von %d" % [auf.filter(func(e): return e[4]).size(), l.size()])
	var offen_: Array = auf.filter(func(e): return not e[4])
	if not offen_.is_empty():
		g.leiste(body, "Als Nächstes")
		var r: GridContainer = g.raster(body)
		for i in offen_.size():
			var e: Array = offen_[i]
			var k: PanelContainer = g.kachel(r, e[2], g.GOLD, tr("??? in Zone %d") % e[3], e[5] if i < 2 else tr("Hier fehlt noch ein Bild."), [], "card_off")
			for t in k.find_children("*", "TextureRect", true, false):
				t.modulate = Color(0.1, 0.06, 0.04)
	var da: Array = auf.filter(func(e): return e[4])
	if not da.is_empty():
		g.leiste(body, "Schon gefunden")
		var r2: GridContainer = g.raster(body)
		for e in da:
			var p := wo_ist(e[0])
			g.kachel(r2, e[2], g.GOLD, e[1], tr("Zone %d") % e[3], [["Weg zeigen", p != Vector3.INF, func():
				main.open_overlay("")
				fk.wegvogel.zeig(p)]])
	if auf.size() < l.size():
		g.hinweis(body, "Weiter draußen im Wald gibt es noch mehr zu finden.")
	if reiter == 0 and fk.andenken.offen():
		g.hinweis(body, "Die geheimen Orte zeigt euch der Globus im Norden vom Camp, gleich bei Opas Fotos.")


## Wie zielmodul.gd: Überschrift und Satz im Fenster
func kopf(text: String, satz := "") -> void:
	main.overlay_title.text = text
	main.overlay_help.text = satz


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt := [main.unlocked_zone, main.prog.get("zq", {}).duplicate(true)]
	for i in 3:
		var l := liste(i)
		if l.size() > SPALTEN[i] * ZEILEN[i]:
			f.append("entdeckerwand: %s passt nicht aufs Feld" % FELDER[i])
		for e in l:
			if not ResourceLoader.exists("res://icons/%s.png" % e[2]) or e[5] == "":
				f.append("entdeckerwand: Bild oder Hinweis fehlt %s" % e[0])
			if e[0] in ["s25", "s202"]:
				f.append("entdeckerwand verrät zu viel")
	main.prog["zq"] = {"1": [1, 0, 0]}
	main.unlocked_zone = 2
	var l1 := liste(1)
	if naechstes(l1) != 1 or not l1[0][4] or l1[1][4]:
		f.append("entdeckerwand: das Nächste stimmt nicht")
	main.prog.zq["2"] = [1, 0, 0]
	if naechstes(liste(1)) != -1:
		f.append("entdeckerwand: verrät eine Zone, die noch zu ist")
	main.unlocked_zone = alt[0]
	main.prog["zq"] = alt[1]
	return f


func posen() -> void:
	var ma = main
	ma.shot_posen.append(["entdeckerwand", func():
		ma.day_time = 0.45
		ma.unlocked_zone = 16
		var sp: Dictionary = ma.prog.get_or_add("spaet", {})
		sp["e"] = {"3": 1, "5": 1, "6": 1, "8": 1, "11": 1, "12": 1}
		ma.prog["wunder"] = {"n": {}, "w": {"14": 1, "15": 1}}
		var zq := {}
		for i in range(1, 12):
			zq[str(i)] = [1, 0, 0]
		ma.prog["zq"] = zq
		for i in 40:
			if ort_da():
				break
			await get_tree().create_timer(0.25).timeout
		_zeigen()
		ma._pose(node.to_global(Vector3(0.6, 0.1, -5.0)), node.to_global(Vector3(0, 1.6, 0)), 0.0)
		await get_tree().create_timer(1.4).timeout])
	ma.shot_posen.append(["entdeckerwand_weit", func():
		ma.prog.zq["12"] = [1, 0, 0]
		ma._pose(node.to_global(Vector3(4.5, 0.3, -11.0)), node.to_global(Vector3(0, 1.4, 0)), 0.0)
		await get_tree().create_timer(1.2).timeout])
	ma.shot_posen.append(["entdeckerwand_fenster", func():
		await fk.zeig_fenster(self)])
