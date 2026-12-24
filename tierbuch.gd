extends Node
## Update 163 Das Tierbuch: füllt sich nur mit Fotos, die ihr selbst macht. Kamera [P], ein Tier in den Sucher, auslösen.
## Jedes Tier hat eine Seite mit eurem Bild, dem Namen des Fotografen und einem Satz. Was fehlt, ist ein Fragezeichen mit einem Hinweis.
## Das Buch liegt im Foto-Album an der Bonsai-Bank (Knopf "Tierbuch", natur.gd / fotos.gd). Ein neues Bild ersetzt das alte.
## Host prüft Bild und Art. Daten: main.prog.tierbuch {art: {von, n}}, Bilder: user://fotowand/tier_<art>.jpg

var main: Node
var fk: Node
var headless := DisplayServer.get_name() == "headless"
var node: Node3D              # bleibt null
const ORDNER := "user://fotowand"
## Art -> [Name, Reichweite, Satz ins Buch, Hinweis, wenn es noch fehlt]
const ARTEN := {
	"affe": ["Klau-Affe", 25.0, "Lebt im Wald, mag Holz, das anderen gehört.", "Er will dein Holz."],
	"goldaffe": ["Goldaffe", 30.0, "Glänzt so sehr, dass er sich selbst nicht sehen kann.", "Ein Affe, der glänzt."],
	"lothar": ["Langfinger Lothar", 25.0, "Trägt immer den letzten Hut, den er geklaut hat.", "Er hat deinen Hut auf."],
	"koenig": ["Affen-König", 40.0, "Seine Krone besteht aus unseren Löffeln.", "Er sitzt auf einem Thron im Wald."],
	"kruemel": ["Krümel", 15.0, "Bringt alles, nur kein Holz.", "Der Kleinste im Affen-Dorf."],
	"katze": ["Camp-Katze", 14.0, "Arbeitet nie. Wird trotzdem gefüttert.", "Sie schläft im Camp."],
	"waschbaer": ["Waschbär", 14.0, "Wäscht seine Beute. Und klaut die Seife.", "Er mag volle Tonnen."],
	"kapi": ["Kapibara", 25.0, "Regt sich über nichts auf.", "Im Camp gibt es einen Stall für sie."],
	"pfau": ["Pfau", 20.0, "Schlägt ein Rad, wenn man ihn lobt.", "Stolziert ums Tierhaus."],
	"eule": ["Eule", 16.0, "Schaut dich an. Schaut dich immer noch an.", "Sitzt auf einem Pfahl beim Tierhaus."],
	"frosch": ["Frosch", 9.0, "Sagt quak und meint es auch so.", "Er wohnt am Teich."],
	"papagei": ["Papagei Paco", 18.0, "Holt Holz und redet dabei ohne Pause.", "Er kann dir Holz bringen."],
	"faultier": ["Faultier Fritz", 20.0, "Hat für dieses Foto extra stillgehalten.", "Er spielt Gitarre."],
	"ferkel": ["Wildes Ferkel", 25.0, "Rollt Stämme weg, um sie dann zu vergessen.", "Es rempelt im Wald."],
	"tukan": ["Frecher Tukan", 25.0, "Pickt Späne von deinem Rucksack.", "Er landet gern auf Rucksäcken."],
	"gans": ["Wach-Gans Gerda", 18.0, "Salutiert. Schreit. Salutiert.", "Sie bewacht etwas im Camp."],
	"schildkroete": ["Schildkröte Moosi", 18.0, "Kommt heute noch an. Vielleicht.", "Sehr langsam und sehr grün."],
	"tapir": ["Tapir", 25.0, "Nase wie ein Gartenschlauch.", "Er braucht vielleicht deine Hilfe."],
	"kitz": ["Tapir-Kinder", 18.0, "Gestreift, damit man sie nicht sieht. Klappt nicht.", "Nur wer schleicht, sieht sie."],
	"biber": ["Biber", 20.0, "Findet Kettensägen übertrieben.", "Er hilft manchmal im Camp."],
}

var bilder := {}              # Art -> Texture2D
var angefragt := {}
var offen_ := false
var letzte := {}
var im_sucher := ""           # Art, die fotos.gd gerade im Sucher hat


func bauen() -> void:
	pass


func buch() -> Dictionary:
	return main.prog.get("tierbuch", {})


# ---------------------------------------------------------------- Was ist im Sucher?

## Alle Stellen, an denen gerade so ein Tier ist (nur sichtbare). Andere Module dürfen fehlen.
func _stellen(art: String) -> Array:
	var out := []
	var dazu := func(n, h := 0.6):
		if n is Node3D and is_instance_valid(n) and (n as Node3D).is_visible_in_tree():
			out.append((n as Node3D).global_position + Vector3(0, h, 0))
	match art:
		"affe", "goldaffe", "lothar":
			for i in main.monkeys.size():
				var m: Dictionary = main.monkeys[i]
				var soll: String = "lothar" if fk.affenbande.traegt_hut(i) else ("goldaffe" if m.gold else "affe")
				if soll == art:
					dazu.call(m.node, 0.9)
		"koenig":
			dazu.call(main.koenig, 3.0)
		"kruemel":
			dazu.call(fk.affendorf.figur.kruemel.f.n if not fk.affendorf.figur.is_empty() else null, 0.6)
			dazu.call(fk.affenbande.kind.get("n"), 0.6)
		"katze":
			for c in main.cats:
				dazu.call(c.node, 0.3)
		"waschbaer", "eule":
			for nm in main.tiere.comps:
				if main.tiere.comps[nm].art == art:
					dazu.call(main.tiere.comps[nm].node, 0.4)
			if art == "eule":
				dazu.call(main.tiere.eule_cam, 0.3)
		"kapi":
			for k in fk.kapistall.kapis:
				dazu.call(k.n, 0.6)
		"pfau":
			dazu.call(main.tiere.pfau, 0.7)
		"frosch":
			for fr in main.tiere.frogs:
				dazu.call(fr.node, 0.2)
		"papagei":
			for k in main.parrots:
				dazu.call(main.parrots[k].node, 0.2)
		"faultier":
			dazu.call(main.sloth, 1.0)
		"ferkel", "tukan":
			for id in main.stoerer.vis:
				if str(main.stoerer.vis[id].art) == art:
					dazu.call(main.stoerer.vis[id].node, 0.4)
		"gans", "schildkroete", "tapir":
			var ct = fk.get("camptiere")
			if ct:
				var d = ct.get({"gans": "gans", "schildkroete": "moosi", "tapir": "tapir"}[art])
				if d is Dictionary and d.has("n"):
					dazu.call(d.n, 0.6)
		"kitz":
			var ek = main.draussen.get("ecken") if main.draussen else null
			if ek:
				for e in ek.dinge:
					if e.art == "tiere" and e.node:
						for k in e.kitze:
							if k[1].visible or k[2].visible:
								dazu.call(k[0], 0.5)
		"biber":
			for h in get_tree().get_nodes_in_group("tier_biber"):
				dazu.call(h, 0.6)
	return out


## Das Tier, das am genauesten in der Mitte ist ("" = keins). k3 = Kamera, weit = großer Bildwinkel (freie Kamera)
func suchen(k3: Camera3D, weit := false) -> String:
	var co := k3.global_position
	var fw := -k3.global_basis.z
	var best := 0.86 if weit else 0.93
	im_sucher = ""
	for art in ARTEN:
		for p in _stellen(art):
			var d: Vector3 = p - co
			var l := d.length()
			if l > float(ARTEN[art][1]) or l < 0.4:
				continue
			var w := fw.dot(d / l)
			if w > best:
				best = w
				im_sucher = art
	return im_sucher


## fotos.gd ruft das nach jedem Foto: das kleine Bild geht zusätzlich ins Tierbuch
func foto(bytes: PackedByteArray) -> void:
	if im_sucher != "":
		req_tierfoto.rpc_id(1, im_sucher, bytes)


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_tierfoto(art: String, bytes: PackedByteArray) -> void:
	if not multiplayer.is_server() or not ARTEN.has(art):
		return
	var s: int = main._sender()
	var jetzt := Time.get_ticks_msec()
	if jetzt - int(letzte.get(s, -99999)) < 2000 or not _jpg(bytes):
		return
	letzte[s] = jetzt
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ORDNER))
	var f := FileAccess.open("%s/tier_%s.jpg" % [ORDNER, art], FileAccess.WRITE)
	if f:
		f.store_buffer(bytes)
		f.close()
	eintragen(s, art)
	tierbild.rpc(art, bytes)


func _jpg(bytes: PackedByteArray) -> bool:
	if bytes.size() < 4 or bytes.size() > fk.fotos.MAX_BYTES or bytes[0] != 0xFF or bytes[1] != 0xD8:
		return false
	var img := Image.new()
	return img.load_jpg_from_buffer(bytes) == OK and img.get_width() <= fk.fotos.BREITE and img.get_height() <= fk.fotos.HOEHE


func eintragen(s: int, art: String) -> void:
	var b := buch()
	var neu := not b.has(art)
	b[art] = {"von": main._pname(s), "n": int(b.get(art, {}).get("n", 0)) + 1}
	main.prog["tierbuch"] = b
	if neu:
		var m: float = fk.preis(5.0)
		if b.size() == ARTEN.size():
			m = fk.preis(80.0)
			main._send_team(0, "Das Tierbuch ist VOLL! Alle Tiere kleben drin. Die Zeitung will ein Bild von eurem Bild.  +%s" % main.fmt(m))
		else:
			main._send_team(0, "Neu im Tierbuch: %s! (%d von %d)  +%s" % [ARTEN[art][0], b.size(), ARTEN.size(), main.fmt(m)])
		print("MP tierbuch.gd:181 ", main.money)
		main.money += m
	main.sync_prog.rpc(main.prog)


@rpc("any_peer", "call_local", "reliable")
func req_tierbild(art: String) -> void:
	if not multiplayer.is_server() or not ARTEN.has(art):
		return
	var s: int = main._sender()
	var b := FileAccess.get_file_as_bytes("%s/tier_%s.jpg" % [ORDNER, art])
	if not b.is_empty():
		tierbild.rpc_id(s, art, b)


@rpc("authority", "call_local", "reliable")
func tierbild(art: String, bytes: PackedByteArray) -> void:
	if headless or not ARTEN.has(art) or not _jpg(bytes):
		return
	var img := Image.new()
	img.load_jpg_from_buffer(bytes)
	bilder[art] = ImageTexture.create_from_image(img)
	if offen_:
		fk.natur.buch.neu()


# ---------------------------------------------------------------- Buch

func oeffnen() -> void:
	main.open_overlay("")
	await get_tree().process_frame
	fk.natur.buch.zeigen(Color(0.24, 0.42, 0.5), 1 + ARTEN.size(), _seite, [["Foto-Album", func():
		main.open_overlay("")
		await get_tree().process_frame
		fk.fotos.album_oeffnen()]])
	offen_ = true


func _process(_d: float) -> void:
	if offen_ and not fk.natur.buch.aktiv:
		offen_ = false


func _seite(s: Control, i: int) -> void:
	var b: Node = fk.natur.buch
	var hab := buch()
	if i == 0:
		b.text(s, "Tierbuch", Rect2(40, 170, 520, 80), 64, Color(0.16, 0.36, 0.44), true)
		b.text(s, "%d von %d Tieren fotografiert" % [hab.size(), ARTEN.size()], Rect2(40, 280, 520, 40), 28, Color(0.5, 0.38, 0.22))
		b.text(s, "Nimm mit [P] die Kamera hoch und such ein Tier. Steht sein Name im Sucher, drück ab. Dann klebt dein Bild hier im Buch.", Rect2(60, 400, 480, 180), 27)
		b.text(s, "Ein schöneres Bild ersetzt das alte.", Rect2(60, 620, 480, 60), 24, Color(0.5, 0.38, 0.22))
		return
	var art: String = ARTEN.keys()[i - 1]
	var a: Array = ARTEN[art]
	var da: bool = hab.has(art)
	b.text(s, a[0] if da else "???", Rect2(40, 50, 520, 60), 46, Color(0.16, 0.36, 0.44), true)
	var pap := ColorRect.new()
	pap.color = Color(1, 1, 0.98) if da else Color(0.88, 0.82, 0.66)
	pap.position = Vector2(50, 140)
	pap.size = Vector2(500, 330)
	pap.rotation = 0.018 if i % 2 else -0.02
	s.add_child(pap)
	if not da:
		b.text(pap, "?", Rect2(15, 60, 470, 200), 150, Color(0.62, 0.52, 0.34), true)
		b.text(s, a[3], Rect2(60, 530, 480, 100), 28, Color(0.5, 0.38, 0.22))
		return
	if bilder.has(art):
		b.bild(pap, bilder[art], Rect2(15, 15, 470, 264), Color.WHITE, 0.0, true)
	else:
		b.text(pap, "Bild kommt ...", Rect2(15, 130, 470, 40), 26, Color(0.6, 0.55, 0.45))
		if not angefragt.has(art):
			angefragt[art] = true
			req_tierbild.rpc_id(1, art)
	b.text(pap, "Foto von %s" % str(hab[art].von), Rect2(15, 286, 470, 34), 22)
	b.text(s, a[2], Rect2(60, 530, 480, 120), 30)


# ---------------------------------------------------------------- Prüfen

func target(_pos: Vector3) -> Array:
	return []


func prompt(_t: Array) -> String:
	return ""


func use(_t: Array) -> void:
	pass


func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("tierbuch", null)
	var geld: float = main.money
	main.prog["tierbuch"] = {}
	req_tierfoto("affe", PackedByteArray([1, 2, 3, 4, 5]))
	req_tierfoto("einhorn", PackedByteArray())
	if not buch().is_empty():
		f.append("tierbuch nimmt muell")
	eintragen(1, "affe")
	eintragen(1, "affe")
	if buch().size() != 1 or int(buch().affe.n) != 2:
		f.append("tierbuch eintragen")
	for a in ARTEN:
		_stellen(a)
	print("MP tierbuch.gd:286 ", main.money)
	main.money = geld
	if alt == null:
		main.prog.erase("tierbuch")
	else:
		main.prog["tierbuch"] = alt
	return f


func posen() -> void:
	var ma = main
	ma.shot_posen.append(["tierbuch", func():
		var img := Image.create(480, 270, false, Image.FORMAT_RGB8)
		img.fill(Color(0.4, 0.6, 0.35))
		ma.prog["tierbuch"] = {"affe": {"von": "Adrian", "n": 1}}
		bilder["affe"] = ImageTexture.create_from_image(img)
		oeffnen()
		await ma.get_tree().create_timer(1.2).timeout])
	ma.shot_posen.append(["tierbuch_seite", func():
		fk.natur.buch.blaettern(1)
		await ma.get_tree().create_timer(1.0).timeout])
	ma.shot_posen.append(["tierbuch_zu", func(): ma.open_overlay("")])
