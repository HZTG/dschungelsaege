extends "res://spassort.gd"
## Runde 215, das größte Ziel der Band: ein Konzert, zu dem die ganze Insel kommt.
## Im Camp steht eine große Tafel mit der Insel als Relief. Sieben Marken liegen am Weg, jede steht für etwas, das die Band schon kann (STATION).
## Ist eine geschafft, leuchtet ihre Laterne. Brennen alle sieben, lädt man an der Tafel ein. Am Abend kommt dann ein langer Zug mit Laternen ins Camp
## (je Tierart ein MultiMesh, das kostet zusammen vier Zeichen-Aufrufe), die Goldschnäbel spielen vor, ihr spielt drei Lieder, und bei der Zugabe
## steigen Himmelslaternen auf. Der Ablauf ist der vom großen Konzert (konzert.gd), an = true macht ihn zum Insel-Konzert.
## Daten: main.prog.inselkonzert {l: [geschaffte Stationen], ein: [drei Lieder] = eingeladen, n: so oft gespielt, b: beste Sterne, zug: Camp-Tag}

const PLATZ := AABB(Vector3(-2.95, 0.1, -0.7), Vector3(5.9, 4.0, 1.4))
const RINGE := [26.0, 34.0, 42.0, 62.0]
const G := "inselkonzert215"
const BOX := preload("res://musikbox.gd")
const VOEGEL_BILD := preload("res://goldschnaebel.gd")
const SATZ := preload("res://bandsatz.gd")
const NR := 9                     # Zeile in spassort.BAND
const ORTE := [Vector3(1.82, 0.98, -0.165), Vector3(1.3, 1.55, -0.165), Vector3(0.62, 0.98, -0.165), Vector3(0.05, 1.62, -0.165), Vector3(-0.62, 1.08, -0.165), Vector3(-1.2, 1.72, -0.165), Vector3(-1.85, 1.2, -0.165)]
## [Name, Bild, so viel ist nötig, wie weit ("%d von %d ..."), was man tun muss]
const STATION := [
	["Eine große Band", "mu_trommel", 4, "%d von %d Musikern gefunden", "Neue Musiker wohnen im Wald. Am Konzert-Bogen hängt ein Zettel, wo sie sind."],
	["Volle Plätze", "f_stern", 8, "%d von %d Konzert-Sternen", "Gebt große Konzerte. Das Plakat hängt am Konzert-Bogen."],
	["Goldene Schallplatten", "ein_goldwand", 5, "%d von %d Goldenen Platten im Team", "Spielt Lieder an der Notenbahn fast ohne Fehler."],
	["Der Wald kennt euch", "item_gitarre", 6, "%d von %d Zonen sind eure Fans", "Macht Straßenmusik: Nehmt im Wald die Gitarre in die Hand und klappt den Koffer auf."],
	["Die Goldschnäbel", "vogel_pavo", 4, "%d von %d Runden mit der Vogelband", "In Zone 7 steht die Bühne einer eingebildeten Vogelband. Gewinnt gegen sie, dann spielt ein Lied zusammen."],
	["Auf Tour", "st_laster", 3, "%d von %d Touren gefahren", "Fahrt mit dem Bandwagen in den Wald und spielt dort."],
	["Eine schöne Bühne", "band", 3, "%d von %d Teilen an der Bühne", "Für eure Band-Sterne baut Fritz die Bühne aus."]]
const TEXT := {"einlass": "Die ganze Insel ist unterwegs!", "vorband": "Die Vorband: %s", "haupt": "Das Insel-Konzert", "zugabe": "Zugabe für die ganze Insel!", "aus": "So einen Abend gab es noch nie!"}
const LIEDER := 3
const VOR_S := 30.0
const GAESTE := 60
const GAESTE_HANDY := 24
const ARTEN := 4
const LATERNEN := 44
const ABEND := 0.72               # ab dann ist es Abend (wie main.is_night, etwas früher)
const LOHN := 24.0                # x Holzwert beim ersten Mal, danach ein Drittel. Ein Konzert gibt selbst schon bis zu 18
const SCHRITT := 4.2              # so schnell läuft der Zug

var an := false                   # das laufende Konzert ist das Insel-Konzert
var wahl := [-1, -1, -1]
var acc := 0.0
var schau_ := {}                  # was die Tafel gerade zeigt
var wegbild: MeshInstance3D
var titel: Label3D
# der große Abend
var phase := ""
var gaeste: Array = []            # {von, zu, t, i, da}
var plaetze_da: Array = []
var such_i := 0
var mms: Array = []
var himmel: MultiMeshInstance3D
var himmel_t := 0.0
var bild_n := 0
var voegel: RefCounted
var vogel_n: Node3D
var box: Node3D
var achtel := -1
var uhr := 0.0


func _init() -> void:
	nr = NR


func offen() -> bool:
	return band_offen(NR)


func daten_() -> Dictionary:
	return main.prog.get("inselkonzert", {})


func geschafft() -> Array:
	return daten_().get("l", []).map(func(i): return int(i))


func eingeladen() -> bool:
	return not daten_().get("ein", []).is_empty()


## Wie weit ist die Station? Zählt nur, was es im Spiel schon gibt
func weit(i: int) -> int:
	var n := 0
	match i:
		0:
			n = main.prog.get("bandsuche", {}).get("da", []).size()
		1:
			for x in main.prog.get("konzert", {}).get("s", {}).values():
				n += int(x[0])
			for x in main.prog.get("konzert", {}).get("alt", {}).values():
				n += int(x)
		2:
			var da := {}
			for l in main.prog.get("goldplatten", {}).values():
				for t in l:
					da[t] = true
			n = da.size()
		3:
			n = fk.strassenmusik.zonen().size()
		4:
			n = fk.vogelband.geschafft() + int(fk.vogelband.freunde())
		5:
			for x in main.prog.get("bandtour", {}).get("n", {}).values():
				n += int(x)
		6:
			n = int(main.prog.get("buehne", {}).get("st", 0))
	return mini(n, STATION[i][2])


# ---------------------------------------------------------------- Host

func _host(delta: float) -> void:
	acc -= delta
	if acc > 0.0:
		return
	acc = 2.0
	var l := geschafft()
	for i in STATION.size():
		if not i in l and weit(i) >= STATION[i][2]:   # eine nach der anderen, jede soll man feiern können
			var d := daten_().duplicate()
			d["l"] = l + [i]
			_merken(d)
			leuchtet.rpc(i, l.size() + 1)
			return
	if eingeladen() and fk.konzert.phase == "" and main.day_time >= ABEND and _hindernis() == "":
		if main.players_node.get_children().any(func(p): return p.global_position.distance_to(fk.konzert.feuer()) < fk.konzert.RUF):
			beginnen()


func _merken(d: Dictionary) -> void:
	main.prog["inselkonzert"] = d
	main.sync_prog.rpc(main.prog)


## Warum geht es gerade nicht? "" = es geht
func _hindernis() -> String:
	if fk.naechte(str(daten_().get("zug", ""))) > 0:
		return tr("Die Gäste ruhen sich vom letzten Insel-Konzert aus.") + " " + tr(fk.naechte_text(str(daten_().zug)))
	return fk.konzert.hindernis(false)


@rpc("any_peer", "call_local", "reliable")
func req_einladen(a: int, b: int, c: int) -> void:
	var s: int = main._sender()
	if multiplayer.is_server() and spieler_nah(s, 9.0):
		var nein := einladen(s, [a, b, c])
		if nein != "":
			main._tell(s, nein)


func einladen(s: int, lieder: Array) -> String:
	var l: Array = fk.bandheld.lieder()
	if geschafft().size() < STATION.size() or eingeladen() or lieder.any(func(i): return i < 0 or i >= l.size()):
		return "Erst müssen alle sieben Laternen brennen."
	if fk.naechte(str(daten_().get("zug", ""))) > 0:
		return _hindernis()
	var d := daten_().duplicate()
	d["ein"] = lieder
	_merken(d)
	main._send_team(0, "%s hat die ganze Insel eingeladen! Heute Abend, wenn es dunkel wird, kommen alle ins Camp." % main._pname(s))
	return ""


## Host: es geht los. Den Rest führt konzert.gd
func beginnen() -> void:
	gross.rpc(true)
	fk.konzert.beginnen(daten_().ein.map(func(i): return int(i)))


## Aus konzert.stand mit "aus": geschafft, die Krone kommt aufs Dach
func _fertig(sterne_: int) -> void:
	var d := daten_().duplicate()
	var erst := int(d.get("n", 0)) == 0
	d["n"] = int(d.get("n", 0)) + 1
	d["b"] = maxi(int(d.get("b", 0)), sterne_)
	d["zug"] = "c%d" % main.draussen.klima.tage()
	d.erase("ein")
	_merken(d)
	var g: float = fk.preis(LOHN if erst else LOHN / 3.0)
	for p in main.players_node.get_children():
		if p.global_position.distance_to(fk.konzert.feuer()) < fk.konzert.WEIT:
			main.money += g
			main._tell(p.peer_id, "Die ganze Insel hat für euch gesammelt: %s Geld." % main.fmt(g))
	if erst:
		main._send_team(0, "Ihr habt es geschafft! Die ganze Insel war da. Auf der Tafel leuchtet jetzt eine goldene Krone.")


# ---------------------------------------------------------------- Alle Rechner

@rpc("authority", "call_local", "reliable")
func leuchtet(i: int, n: int) -> void:
	if headless:
		return
	main.show_banner(tr("STATION GESCHAFFT: %s") % tr(STATION[i][0]).to_upper(), tr("%d von %d Laternen brennen auf dem Weg zum Insel-Konzert.") % [n, STATION.size()] if n < STATION.size() else tr("Alle Laternen brennen! An der Tafel könnt ihr jetzt die ganze Insel einladen."))
	main.play_fanfare()
	if node and node.visible:
		main.chips(node.global_transform * (ORTE[i] + Vector3(0, 0.2, -0.3)), Color(1.0, 0.82, 0.35), 24)


@rpc("authority", "call_local", "reliable")
func gross(ja: bool) -> void:
	an = ja


func vor_name() -> String:
	return "Die Goldschnäbel"


## konzert.stand(): eine neue Phase fängt an, auf jedem Rechner
func stand(ph: String, sterne_: int) -> void:
	if not an:
		return
	var war := phase
	phase = ph
	if ph == "aus" and war != "aus" and multiplayer.multiplayer_peer != null and multiplayer.is_server():
		_fertig(sterne_)
	if headless:
		if ph == "":
			an = false
		return
	match ph:
		"einlass":
			main.show_banner("DAS INSEL-KONZERT", "Schaut nach Westen: Die ganze Insel kommt zu euch!")
		"zugabe":
			_himmel_bauen()
			bild_n = 0
		"":
			an = false
			_heim()
	if ph != "" and gaeste.is_empty() and such_i == 0:
		_gaeste_bauen(ph != "einlass")
	if ph in ["vorband", "haupt", "zugabe", "aus"] and voegel == null:
		_voegel_kommen()
	if ph == "vorband":
		var i: int = maxi(0, fk.bandheld.lieder().find("Hin und her"))
		box.los(fk.bandheld.lieder()[i], fk.bandheld.BN.laenger(fk.bandheld._noten(i)))
	elif box and box.laeuft:
		box.stopp()


func _weg_n() -> int:
	return GAESTE_HANDY if main.mobile else GAESTE


## Vier Arten, je ein MultiMesh
func _gaeste_bauen(sofort: bool) -> void:
	if mms.is_empty():
		for a in ARTEN:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = main.glb_mesh("res://models/%s.glb" % G, "Gast%d" % a)
			mm.instance_count = ceili(float(_weg_n()) / ARTEN)
			mm.visible_instance_count = 0
			mm.custom_aabb = AABB(Vector3(-70, -1, -70), Vector3(140, 6, 140))
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.material_override = main.zonen.blick_stoff
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.position = fk.konzert.feuer()
			main.add_child(mi)
			mms.append(mi)
	such_i = 1
	plaetze_da = fk.konzert.plaetze(26)
	_sofort = sofort


var _sofort := false


## Freie Plätze rund um die Tanzfläche, von innen nach außen. Ein paar je Bild, damit beim Einlass nichts hakt
func _suchen(wie_viele: int) -> void:
	while wie_viele > 0 and such_i > 0:
		wie_viele -= 1
		var k := such_i - 1
		such_i += 1
		var r: float = 9.0 + 1.25 * int(k / 34)
		if r > 27.0 or gaeste.size() >= _weg_n():
			such_i = -1
			return
		var w := PI + (k % 34 - 16.5) * 0.125 + 0.06 * (int(k / 34) % 2)
		var p: Vector3 = fk.konzert.feuer() + Vector3(cos(w), 0, sin(w)) * r
		if plaetze_da.any(func(q): return q.distance_to(p) < 1.15) or not fk.konzert._platz_frei(p, 0.55):
			continue
		plaetze_da.append(p)
		var i := gaeste.size()
		gaeste.append({"zu": p - fk.konzert.feuer(), "quer": ((i % 3) - 1) * 0.9, "t": 999.0 if _sofort else -i * (0.3 if _weg_n() > 30 else 0.6), "i": i})


## Wo ist der Gast? Erst die Weststraße entlang, dann auf seinen Platz. [Ort, Richtung, angekommen]
static func lauf(g: Dictionary) -> Array:
	var a := Vector3(-52, 0, g.quer)
	var b := Vector3(-18, 0, g.quer)
	var m: float = maxf(0.0, g.t) * SCHRITT
	var ab := a.distance_to(b)
	if m < ab:
		return [a.move_toward(b, m), Vector3(1, 0, 0), false]
	var zu: Vector3 = g.zu
	var ort := b.move_toward(zu, m - ab)
	return [ort, (zu - b).normalized(), ort.is_equal_approx(zu)]


func _gaeste_bild(delta: float) -> void:
	var puls: float = main.juke.puls() if main.juke.playing else box.puls() if box and box.laeuft else 0.0
	var laune: float = fk.konzert.stim
	var hin: Vector3 = fk.konzert.bogen_xf() - fk.konzert.feuer()
	var n := [0, 0, 0, 0]
	for i in range(gaeste.size() - 1, -1, -1):
		var g: Dictionary = gaeste[i]
		g.t += -delta if g.has("heim") else delta
		if g.t < 0.0:
			if g.has("heim"):
				gaeste.remove_at(i)
			continue
		var l := lauf(g)
		var y := 0.0
		var neigt := 0.0
		var ri: Vector3 = l[1]
		if l[2] and not g.has("heim"):
			ri = main._flat(hin - l[0])
			var s := sin(puls * PI + (g.i % 3) * 0.15)
			y = absf(s) * (0.05 + 0.22 * laune * (0.5 + 0.5 * float(g.i % 2)))
			neigt = s * 0.09 if puls > 0.0 else 0.03 * sin(uhr * 1.4 + g.i)
		else:
			y = absf(sin(uhr * 9.0 + g.i)) * 0.13
			neigt = sin(uhr * 9.0 + g.i) * 0.05
			if g.has("heim"):
				ri = -ri
		var a: int = g.i % ARTEN
		var gr: float = 0.95 + 0.06 * (g.i * 7 % 5)
		(mms[a].multimesh as MultiMesh).set_instance_transform(n[a], Transform3D((Basis(Vector3.UP, atan2(-ri.x, -ri.z)) * Basis(Vector3.BACK, neigt)).scaled(Vector3.ONE * gr), l[0] + Vector3(0, y, 0)))
		n[a] += 1
	for a in ARTEN:
		(mms[a].multimesh as MultiMesh).visible_instance_count = n[a]


## Der Zug läuft denselben Weg zurück
func _heim() -> void:
	such_i = 0
	for g in gaeste:
		var weg: float = (Vector3(-52, 0, g.quer).distance_to(Vector3(-18, 0, g.quer)) + Vector3(-18, 0, g.quer).distance_to(g.zu)) / SCHRITT
		g.t = minf(g.t, weg) + 0.12 * g.i
		g["heim"] = true
	if vogel_n:
		main.chips(vogel_n.position + Vector3(0, 0.6, 0), Color(0.6, 0.45, 0.3), 14)
		vogel_n.queue_free()
	vogel_n = null
	voegel = null
	box = null


func _aufraeumen() -> void:
	for m in mms:
		m.queue_free()
	mms.clear()
	gaeste.clear()
	such_i = 0


func _voegel_kommen() -> void:
	vogel_n = Node3D.new()
	vogel_n.position = fk.konzert.feuer() + fk.konzertschau.ORT
	var d: Vector3 = Vector3(-5.5, 0, 0.4) - fk.konzertschau.ORT
	vogel_n.rotation.y = atan2(-d.x, -d.z)
	vogel_n.set_meta("darf_rein", true)
	main.add_child(vogel_n)
	voegel = VOEGEL_BILD.new(fk, vogel_n)
	box = BOX.new()
	vogel_n.add_child(box)
	box.bauen(main, 12, 8.0, 40.0)
	box.nur = [SATZ.ROSI, SATZ.RONNY, SATZ.BONGO]   # Gesang, Bass und Trommel, mehr sind sie ja nicht
	box.bis = int((VOR_S - 5.0) * 1000.0)
	main.chips(vogel_n.position + Vector3(0, 0.6, 0), Color(1.0, 0.8, 0.3), 16)
	if phase == "vorband":
		sagt(voegel.alle[0], voegel.HOCH[0], "Heute spielen wir nur die Vorband. Die Besten kommen nach uns!", 5.0)
		fk.konzert.leute_hin = vogel_n.position


## Himmelslaternen steigen aus dem Publikum auf
func _himmel_bauen() -> void:
	if himmel:
		himmel.queue_free()
	himmel = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = main.glb_mesh("res://models/%s.glb" % G, "Laterne")
	mm.instance_count = LATERNEN / (2 if main.mobile else 1)
	mm.custom_aabb = AABB(Vector3(-50, -1, -50), Vector3(100, 90, 100))
	himmel.multimesh = mm
	himmel.material_override = main.zonen.blick_stoff
	himmel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	himmel.position = fk.konzert.feuer()
	main.add_child(himmel)
	himmel_t = 0.0


func _himmel_bild(delta: float) -> void:
	himmel_t += delta
	var mm: MultiMesh = himmel.multimesh
	for i in mm.instance_count:
		var t := himmel_t - 1.0 - i * 0.55 * (44.0 / mm.instance_count)
		var g: Dictionary = gaeste[(i * 7) % gaeste.size()] if not gaeste.is_empty() else {"zu": Vector3(cos(i), 0, sin(i)) * 9.0}
		var gr := clampf(t * 0.8, 0.0, 1.0) * clampf((56.0 - t) / 8.0, 0.0, 1.0)
		var o: Vector3 = g.zu + Vector3(sin(t * 0.31 + i) * 1.4 + t * 0.22, 1.7 + maxf(0.0, t) * (0.85 + 0.05 * (i % 4)), cos(t * 0.27 + i * 2.0) * 1.4)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i + t * 0.2).scaled(Vector3.ONE * maxf(gr, 0.001) * 1.15), o))
	if himmel_t > 1.0 + LATERNEN * 0.55 + 56.0:
		himmel.queue_free()
		himmel = null


## Bilder aus Feuerwerk am Himmel: Stern, Wasserschwein, Stern
func _bilder_am_himmel() -> void:
	if bild_n >= 4 or himmel_t < 6.0 + bild_n * 9.0:
		return
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null or fk.bandheld.spiele:
		return
	var sr: Node = fk.sternrakete
	var vor: Vector3 = main._flat(-cam.global_basis.z).normalized()
	sr.himmelsbild(sr._kapi() if bild_n % 2 else sr._stern(), [Color(1.0, 0.85, 0.3), Color(1.0, 0.62, 0.3), Color(0.6, 0.85, 1.0), Color(1.0, 0.6, 0.75)][bild_n], cam.global_position + vor * 62.0 + vor.cross(Vector3.UP) * (-14.0 if bild_n % 2 else 14.0) + Vector3(0, 27, 0), vor)
	bild_n += 1


func _voegel_bild(delta: float) -> void:
	var puls: float = box.puls() if box.laeuft else main.juke.puls() if main.juke.playing else 0.0
	if box.laeuft and puls > 0.0 and int(puls * 2.0) != achtel:
		achtel = int(puls * 2.0)
		voegel.klopf = 1.0
		voegel.zupf = 1.0 if achtel % 2 == 0 else voegel.zupf
		voegel.singt = 1.0 if achtel % 4 < 3 else 0.0
	voegel.bild(delta, sin(puls * PI), 1.0, puls > 0.0, false)


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or main.juke == null:
		return
	if phase != "" or himmel or not gaeste.is_empty():
		uhr += delta
		_abend(delta)
	if not ort_da():
		return
	if multiplayer.is_server():
		_host(delta)
	if not headless and fk.nah(node, 60.0):
		_tafel_bild()


func _abend(delta: float) -> void:
	if headless or main.local_player == null:
		return
	if such_i > 0:
		_suchen(10)
	if voegel:
		_voegel_bild(delta)
	if himmel:
		_himmel_bild(delta)
		if phase == "zugabe":
			_bilder_am_himmel()
	if gaeste.is_empty():
		if phase == "" and not mms.is_empty():
			_aufraeumen()
	elif not fk.bandheld.spiele:   # im Konzertsaal sieht man sie nicht, dann rechnet auch keiner
		_gaeste_bild(delta)


# ---------------------------------------------------------------- Tafel

func bauen() -> void:
	node = Node3D.new()
	node.name = "InselTafel"
	main.add_child(node)
	fk.kollision(node, [[Vector3(5.4, 3.2, 0.4), Vector3(0, 1.6, 0)]])
	if not headless:
		fk.teil(node, G, "Tafel", Vector3.ZERO).visibility_range_end = 150.0
		titel = fk.schild(node, "", Vector3(0, 2.72, -0.16), 52, Color(0.45, 0.16, 0.08))
		titel.visibility_range_end = 45.0
		wegbild = MeshInstance3D.new()
		wegbild.material_override = main.zonen.blick_stoff
		wegbild.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wegbild.visibility_range_end = 70.0
		node.add_child(wegbild)
	fk.verstecken(self)


## Marken, Laternen und Krone sind ein einziges Netz: ein Zeichen-Aufruf
func _tafel_bild() -> void:
	var soll := {"l": geschafft(), "n": int(daten_().get("n", 0)) > 0, "ein": eingeladen()}
	if soll == schau_:
		return
	schau_ = soll
	titel.text = tr("Heute Abend kommt die ganze Insel!") if soll.ein else tr("Der Weg zum Insel-Konzert")
	var st := SurfaceTool.new()
	for i in ORTE.size():
		var da: bool = i in soll.l
		st.append_from(main.glb_mesh("res://models/%s.glb" % G, "Marke%d" % i if da else "MarkeLeer"), 0, Transform3D(Basis(), ORTE[i]))
		st.append_from(main.glb_mesh("res://models/%s.glb" % G, "LampeAn" if da else "LampeAus"), 0, Transform3D(Basis(), ORTE[i] + Vector3(0, 0.4, 0.045)))
	if soll.n:
		st.append_from(main.glb_mesh("res://models/%s.glb" % G, "Krone"), 0, Transform3D(Basis(), Vector3(0, 3.27, 0)))
	wegbild.mesh = st.commit()


func target(_p: Vector3) -> Array:
	if node == null or not node.visible:
		return []
	return ["insel"] if fk.schaut(node.global_transform * Vector3(0, 1.4, 0), 5.5, 0.72) else []


func prompt(_t: Array) -> String:
	return "[E] Der Weg zum Insel-Konzert"


func use(_t: Array) -> void:
	fk.oeffnen(self)


func fill() -> void:
	var g: Node = main.guistil
	var o: Control = main.overlay_body
	main.overlay_title.text = "DAS INSEL-KONZERT"
	var l := geschafft()
	var fertig: bool = l.size() >= STATION.size()
	g.hinweis(o, "Ein Konzert, zu dem die ganze Insel kommt! Dafür müssen alle sieben Laternen auf dem Weg brennen." if not fertig else "Alle Laternen brennen. Sucht drei Lieder aus und ladet alle ein. Am Abend geht es los.")
	var ka: PanelContainer = g.kachel(o, "f_pokal", g.GOLD, "Euer Weg", "" if int(daten_().get("n", 0)) == 0 else tr("Insel-Konzerte: %d. Das beste hatte %d von 5 Sternen.") % [int(daten_().n), int(daten_().get("b", 0))], [], "card_max" if fertig else "card", -1, true)
	g.balken(g.spalte(ka), l.size(), STATION.size(), tr("%d von %d Laternen brennen") % [l.size(), STATION.size()])
	if fertig:
		_fill_einladen(g, o)
	var ra: GridContainer = g.raster(o, 2)
	for i in STATION.size():
		var s: Array = STATION[i]
		var da: bool = i in l
		var k: PanelContainer = g.kachel(ra, s[1], g.GOLD, s[0], "Geschafft! Die Laterne brennt." if da else s[4], [], "card_max" if da else "card")
		if not da:
			g.balken(g.spalte(k), weit(i), s[2], tr(s[3]) % [weit(i), s[2]])


func _fill_einladen(g: Node, o: Control) -> void:
	var lieder: Array = fk.bandheld.lieder()
	for i in LIEDER:
		if wahl[i] < 0 or wahl[i] >= lieder.size():
			wahl[i] = [2, 7, 12][i] % lieder.size()
	if eingeladen():
		g.hinweis(o, "Alle sind eingeladen! Seid heute Abend im Camp, dann kommt der Zug mit den Laternen.")
		return
	var nein := _hindernis() if fk.naechte(str(daten_().get("zug", ""))) > 0 else ""
	var ra: GridContainer = g.raster(o, 3)
	for i in LIEDER:
		g.kachel(ra, fk.bandheld.lied_bild(lieder[wahl[i]]), g.GOLD, ["Erstes Lied", "Zweites Lied", "Drittes Lied"][i], tr(lieder[wahl[i]]), [["Anderes Lied", nein == "", func():
			wahl[i] = (wahl[i] + 1) % lieder.size()
			main._fill_overlay()]])
	g.kachel(o, "band", g.GOLD, "Die ganze Insel einladen", nein if nein != "" else "Vorband: Die Goldschnäbel. Zugabe mit Himmelslaternen.", [["Einladen", nein == "", func():
		req_einladen.rpc_id(1, wahl[0], wahl[1], wahl[2])
		main.open_overlay("")]], "card" if nein == "" else "card_off", -1, true)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	for m in ["Tafel", "Krone", "MarkeLeer", "LampeAn", "LampeAus", "Laterne"] + range(7).map(func(i): return "Marke%d" % i) + range(ARTEN).map(func(i): return "Gast%d" % i):
		if main.glb_mesh("res://models/%s.glb" % G, m) == null:
			f.append("inselkonzert: Modell %s fehlt" % m)
	for s in STATION:
		if main.icon_tex(s[1]) == null:
			f.append("inselkonzert: Bild %s fehlt" % s[1])
	if fk.konzert.phase != "":
		return f
	var keys := ["bandsuche", "konzert", "goldplatten", "strasse", "vogelband", "bandtour", "buehne", "inselkonzert", "bandpause", "spass169"]
	var war := {}
	for k in keys:
		war[k] = main.prog.get(k).duplicate(true) if main.prog.get(k) is Dictionary else main.prog.get(k)
		main.prog.erase(k)
	var geld: float = main.money
	var ort0: Vector3 = main.local_player.position
	var zeit: float = main.day_time
	if range(7).any(func(i): return weit(i) != 0):
		f.append("inselkonzert: am Anfang schon etwas geschafft")
	acc = 0.0
	_host(0.1)
	if not geschafft().is_empty() or einladen(1, [0, 1, 2]) == "":
		f.append("inselkonzert: Einladung ohne Laternen")
	main.prog["bandsuche"] = {"da": [0, 1, 2, 3, 4]}
	main.prog["konzert"] = {"s": {"0": [5, "A"]}, "alt": {"1": 4}, "r": int(main.season)}
	main.prog["goldplatten"] = {"A": ["a", "b", "c"], "B": ["c", "d", "e"]}
	main.prog["strasse"] = {"z": [1, 2, 3, 4, 5, 6]}
	main.prog["vogelband"] = {"r": 3, "f": 1}
	main.prog["bandtour"] = {"n": {"5": 2, "10": 1}}
	main.prog["buehne"] = {"st": 3}
	for i in 8:
		acc = 0.0
		_host(0.1)
	if geschafft().size() != 7:
		f.append("inselkonzert: nur %s geschafft, weit %s" % [geschafft(), range(7).map(func(i): return weit(i))])
	if einladen(1, [0, 1, 9999]) == "" or einladen(1, [2, 3, 4]) != "" or not eingeladen():
		f.append("inselkonzert: Einladung")
	main.local_player.position = fk.konzert.feuer() + Vector3(-5, 0.3, 0)
	main.day_time = 0.5
	acc = 0.0
	_host(0.1)
	if an:
		f.append("inselkonzert: fängt am hellen Tag an")
	if _hindernis() == "":
		main.day_time = 0.8
		acc = 0.0
		_host(0.1)
		var ko: Node = fk.konzert
		if not an or ko.phase != "einlass" or ko.programm.size() != LIEDER:
			f.append("inselkonzert: fängt nicht an (%s)" % ko.phase)
		else:
			var gab := []
			for i in 30:
				if gab.is_empty() or gab[-1] != ko.phase:
					gab.append(ko.phase)
				if ko.phase == "":
					break
				ko.seit += 999.0
				ko.acc = 5.0
				ko.pause = 0.01 if ko.pause > 0.0 else ko.pause
				main.juke.playing = false
				ko._host(0.1)
			if gab != ["einlass", "vorband", "haupt", "zugabe", "aus", ""] or ko.lied_n != LIEDER or an:
				f.append("inselkonzert: Ablauf %s, %d Lieder" % [gab, ko.lied_n])
			if int(daten_().get("n", 0)) != 1 or eingeladen() or main.money <= geld or fk.naechte(str(daten_().zug)) == 0:
				f.append("inselkonzert: Ende %s" % [daten_()])
			fk.autogramm.schluss()
	main.stop_song()
	fk.campfest._aufraeumen()
	fk.campfest.rest = 0.0
	such_i = 1
	gaeste = []
	plaetze_da = fk.konzert.plaetze(26)
	_suchen(5000)
	if gaeste.size() < _weg_n() * 2 / 3:
		f.append("inselkonzert: nur %d Plätze für Gäste" % gaeste.size())
	for g in gaeste:
		g.t = 999.0
		if not lauf(g)[2] or not (lauf(g)[0] as Vector3).is_equal_approx(g.zu):
			f.append("inselkonzert: Gast kommt nicht an")
			break
	print("INSELKONZERT %d Gäste, Fehler: %s" % [gaeste.size(), f])
	gaeste = []
	such_i = 0
	phase = ""
	an = false
	for k in keys:
		if war[k] == null:
			main.prog.erase(k)
		else:
			main.prog[k] = war[k]
	main.money = geld
	main.local_player.position = ort0
	main.day_time = zeit
	return f


func posen() -> void:
	var ma = main
	var tafel := func(l: Array, n: int, ein: Array):
		ma.day_time = 0.44
		ma.prog["inselkonzert"] = {"l": l, "n": n, "ein": ein, "b": 5}
		for k in 200:
			if node.visible:
				break
			await get_tree().process_frame
		ma._pose(node.global_transform * Vector3(-0.7, 0.2, -4.6), node.global_transform * Vector3(0, 1.7, 0), 0.0)
		await get_tree().create_timer(1.0).timeout
	ma.shot_posen.append(["ik_tafel", func():
		ma.prog["bandsuche"] = {"da": [0, 1, 2]}
		ma.prog["strasse"] = {"z": [1, 2]}
		await tafel.call([1, 2, 4], 0, [])])
	ma.shot_posen.append(["ik_fenster", func(): await fk.zeig_fenster(self, node.global_position)])
	ma.shot_posen.append(["ik_einladen", func():
		await tafel.call(range(7), 1, [])
		await fk.zeig_fenster(self, node.global_position)])
	var kam: Camera3D = null
	var abend := func(ph: String, seit_: float, von: Vector3, zu: Vector3):
		var fe: Vector3 = fk.konzert.feuer()
		ma.open_overlay("")
		ma.day_time = 0.86
		an = true
		if phase != ph:
			fk.konzert.programm = [0, 1, 2]
			fk.konzert.stand(ph, 0.0, 0, 0.9, 5)
		fk.konzert.set_process(false)
		ma._pose(fe + Vector3(-24, 0.2, 9), fe, 0.1)
		if kam == null:
			kam = Camera3D.new()
			ma.add_child(kam)
			kam.fov = 62.0
			kam.environment = ma.local_player.cam.environment
		kam.look_at_from_position(fe + von, fe + zu)
		kam.make_current()
		await get_tree().create_timer(1.0).timeout
		_suchen(3000)
		for g in gaeste:
			g.t = maxf(g.t, seit_ - g.i * 0.25)
		for l in fk.konzert.leute:
			l.n.position = l.ziel
			l.n.visible = true
			l.warte = 0.0
	ma.shot_posen.append(["ik_zug", func(): await abend.call("einlass", 9.0, Vector3(-14, 3.4, 3.4), Vector3(-30, 0.5, 0))])
	ma.shot_posen.append(["ik_voegel", func(): await abend.call("vorband", 99.0, Vector3(-6.4, 2.3, -0.6), Vector3(-4.4, 1.3, -5.1))])
	ma.shot_posen.append(["ik_voll", func():
		await abend.call("haupt", 99.0, Vector3(3.5, 5.6, 1.0), Vector3(-12, 0.0, 0))
		var zahl := func() -> Array:   # was kostet der volle Platz?
			var n := [0, 0]
			for k in 6:
				await get_tree().process_frame
			for k in 6:
				await get_tree().process_frame
				n[0] += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME) / 6
				n[1] += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 6
			return n
		var mit: Array = await zahl.call()
		for m in mms + [vogel_n]:
			m.visible = false
		var ohne: Array = await zahl.call()
		for m in mms + [vogel_n]:
			m.visible = true
		var t := Time.get_ticks_usec()
		for k in 100:
			_gaeste_bild(0.0)
		print("INSELKONZERT Messung: %d Gäste und drei Vögel kosten %d Zeichen-Aufrufe und %d Dreiecke (ohne: %d, %d), Bewegen %.2f ms je Bild" % [gaeste.size(), mit[0] - ohne[0], mit[1] - ohne[1], ohne[0], ohne[1], (Time.get_ticks_usec() - t) / 100000.0])])
	ma.shot_posen.append(["ik_zugabe", func():
		await abend.call("zugabe", 99.0, Vector3(-22, 3.0, 2.0), Vector3(0, 7.5, 0))
		himmel_t = 24.0
		await get_tree().create_timer(3.0).timeout])
