extends "res://zielmodul.gd"
## Runde 215 Goldene Schallplatten: für jedes Lied, das jemand an der Notenbahn von Anfang bis Ende mit höchstens FEHLER verpassten Scheiben
## spielt, hängt eine Goldene Schallplatte in seinem Haus. Die Plattenwand (Möbel "goldwand" in einrichten.gd) hängt sich beim ersten Mal selbst auf
## und lässt sich umhängen wie jedes Möbel. [E] davor: eine Platte auflegen, alle im Haus hören sie, auf dem Teller dreht sie sich.
## Gemerkt: main.prog.goldplatten {Name: [Titel, ...]}. Der Host vergibt. Kein Geld, die Platte ist der Lohn.

const BOX := preload("res://musikbox.gd")
const KEY := "goldwand"
const FEHLER := 2
const HOER := 14.0
const TELLER := Vector3(0.2, 1.008, -0.2)   # Modell-Raum der Plattenwand (art/einrichtung.py)
const MITTE := Vector3(0, 1.62, -0.066)
const REIHEN := 4
const SPALTEN := 5                          # bis 20 Platten einzeln, danach überlappen sie wie Schuppen
const FARBEN := [Color(0.85, 0.24, 0.2), Color(0.2, 0.46, 0.72), Color(0.36, 0.66, 0.28), Color(0.56, 0.36, 0.66), Color(0.98, 0.93, 0.78), Color(0.93, 0.5, 0.2)]

var boxen := {}            # Grundstück -> Musikbox, die dort spielt
var teller := {}           # Grundstück -> Platte, die sich dreht
var offen_i := -1          # an dieser Wand ist mein Fenster offen


func offen() -> bool:
	return fk.bandheld.offen()


func von(nm: String) -> Array:
	return main.prog.get("goldplatten", {}).get(nm, [])


# ---------------------------------------------------------------- Host

## Aus bandheld.ergebnis: ein Lied ist ganz gespielt
func gespielt(s: int, titel: String, treffer: int, n: int) -> bool:
	var nm: String = main._pname(s)
	if n - treffer > FEHLER or titel in von(nm) or not titel in fk.bandheld.lieder():
		return false
	var alle: Dictionary = main.prog.get("goldplatten", {}).duplicate(true)
	alle[nm] = von(nm) + [titel]
	main.prog["goldplatten"] = alle
	wand(nm)
	main.sync_prog.rpc(main.prog)
	main._send_team(0, "Goldene Schallplatte für %s! \"%s\" war fast ohne Fehler." % [nm, titel])
	main._tell(s, wo_text(nm))
	return true


func wo_text(nm: String) -> String:
	var d: Dictionary = main.haus.daten(nm)
	if int(d.get("st", 0)) < 2 or not d.get("m", {}).has(KEY):
		return "Deine Platten warten bei Fritz, bis du eine Hütte hast. Dann hängen sie an deiner Wand."
	if fk.einrichten.ort(d, KEY, int(d.st)).is_empty():
		return "Deine Plattenwand liegt in der Möbelkiste. Häng sie in deinem Haus auf, dann kannst du die Platten hören."
	return "Sie hängt jetzt in deinem Haus an der Wand. Dort kannst du sie auflegen und anhören."


## Die Plattenwand gehört jedem mit einer Platte und einer Hütte (auch aus haus.bauen_logik, wenn die Hütte später kommt)
func wand(nm: String) -> void:
	var d: Dictionary = main.haus.daten(nm).duplicate(true)
	if von(nm).is_empty() or int(d.get("st", 0)) < 2 or d.get("m", {}).has(KEY):
		return
	d.get_or_add("m", {})[KEY] = 1
	d.get_or_add("p", {})[KEY] = freier_platz(d)
	main.haus._setzen(nm, d)


func freier_platz(d: Dictionary) -> Array:
	for w in [0, 3, 2, 1]:
		for k in 33:
			var l := [snappedf((k + 1) / 2 * 0.1 * (1 if k % 2 else -1), 0.01), w]
			if fk.einrichten.passt(d, KEY, l, int(d.st)) == "":
				return l
	return []


## Auflegen (titel) oder ausmachen ("")
@rpc("any_peer", "call_local", "reliable")
func req(i: int, titel: String) -> void:
	if host():
		auflegen(main._sender(), i, titel)


func auflegen(s: int, i: int, titel: String) -> bool:
	var p = main._player(s)
	if p == null or i < 0 or i >= main.haus.grund.size() or p.global_position.distance_to(main.haus._welt(i, main.haus.HAUS_POS)) > main.haus.ein().REICHWEITE:
		return false
	var nm: String = main.haus.grund[i].name
	if titel != "" and not titel in von(nm):
		return false
	an.rpc(i, titel, 0)
	return true


@rpc("authority", "call_local", "reliable")
func an(i: int, titel: String, ab: int) -> void:
	if i < 0 or i >= main.haus.grund.size():
		return
	var b = boxen.get(i)
	if titel == "":
		if b:
			b.stopp()
	else:
		var nr: int = fk.bandheld.lieder().find(titel)
		if nr < 0:
			return
		if b == null:
			b = BOX.new()
			main.haus.grund[i].haus.get_parent().add_child(b)
			b.position = main.haus.HAUS_POS + Vector3(0, 0.6, 0)
			b.bauen(main, 9, 3.0, HOER)
			b.zu_ende.connect(_aus.bind(i))
			boxen[i] = b
		b.los(titel, fk.bandheld._noten(nr), ab)
		main.play_sfx("klack", b.global_position, -8.0, 0.8)
	_teller(i)
	if main.overlay_kind == "fk_" + str(name):
		main._fill_overlay()


func _aus(i: int) -> void:
	_teller(i)
	if main.overlay_kind == "fk_" + str(name) and offen_i == i:
		main._fill_overlay()


func fuer_neue(id: int) -> void:
	for i in boxen:
		if boxen[i].laeuft:
			an.rpc_id(id, i, boxen[i].titel, maxi(1, boxen[i].jetzt() + BOX.VORLAUF))


# ---------------------------------------------------------------- An der Wand (haus.auffrischen)

## Alle Platten von nm an das Möbel n hängen
func haengen(n: Node3D, nm: String, i: int) -> void:
	if headless:
		return
	var l := von(nm)
	var spalten := maxi(SPALTEN, ceili(l.size() / float(REIHEN)))
	var weit := 0.76 / (spalten - 1)
	for teil in ["GoldPlatte", "GoldEtikett"]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = teil == "GoldEtikett"
		mm.mesh = main.glb_mesh("res://models/einrichtung.glb", teil)
		mm.instance_count = l.size()
		for k in l.size():
			var p := MITTE + Vector3(-0.38 + (k % spalten) * weit, 0.33 - (k / spalten) * 0.22, -0.002 * (k % spalten) * (1.0 if spalten > SPALTEN else 0.0))
			mm.set_instance_transform(k, Transform3D(Basis(Vector3.BACK, k * 1.3).scaled(Vector3(0.86, 0.86, 1.0)), p))
			if mm.use_colors:
				mm.set_instance_color(k, farbe(l[k]))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 16.0
		if mm.use_colors:
			mi.material_override = _etikett()
		n.add_child(mi)
	_teller(i)


static func farbe(titel: String) -> Color:
	return FARBEN[absi(titel.hash()) % FARBEN.size()]


var _stoff: StandardMaterial3D
func _etikett() -> StandardMaterial3D:
	if _stoff == null:
		_stoff = StandardMaterial3D.new()
		_stoff.vertex_color_use_as_albedo = true
		_stoff.vertex_color_is_srgb = true
		_stoff.roughness = 0.7
	return _stoff


## Die Platte auf dem Teller: nur da, solange sie läuft
func _teller(i: int) -> void:
	if headless:
		return
	var alt = teller.get(i)
	if alt != null and is_instance_valid(alt):
		alt.queue_free()
	teller.erase(i)
	var n = main.haus.grund[i].moebel.get(KEY)
	if not boxen.has(i) or not boxen[i].laeuft or n == null or not is_instance_valid(n):
		return
	var t := Node3D.new()
	t.position = TELLER
	n.add_child(t)
	var p: MeshInstance3D = fk.teil(t, "einrichtung", "GoldPlatte", Vector3.ZERO)
	p.rotation.x = -PI / 2
	var e: MeshInstance3D = fk.teil(p, "einrichtung", "GoldEtikett", Vector3.ZERO)
	e.material_override = fk.mat(farbe(boxen[i].titel))
	teller[i] = t


func _process(delta: float) -> void:
	for i in teller:
		if is_instance_valid(teller[i]):
			teller[i].rotation.y -= delta * 3.5   # gut 33 Umdrehungen in der Minute


# ---------------------------------------------------------------- [E] und Fenster

func _ort(i: int) -> Vector3:
	var n = main.haus.grund[i].moebel.get(KEY)
	return n.global_transform * Vector3(0, 1.45, -0.1) if n != null and is_instance_valid(n) else Vector3.INF


func target(_p: Vector3) -> Array:
	if headless or main.haus == null or fk.einrichten.hand != "":
		return []
	for i in main.haus.grund.size():
		var o := _ort(i)
		if o != Vector3.INF and fk.schaut(o, 2.6, 0.88):
			return [i]
	return []


func prompt(t: Array) -> String:
	return "[E] Goldene Schallplatte auflegen" if str(main.haus.grund[t[0]].name) == fk.ich() else "[E] Die Schallplatten von %s hören" % main.haus.grund[t[0]].name


func use(t: Array) -> void:
	offen_i = t[0]
	fk.oeffnen(self, _ort(offen_i))


func fill() -> void:
	var g: Node = main.guistil
	var b: VBoxContainer = main.overlay_body
	var i := clampi(offen_i, 0, main.haus.grund.size() - 1)
	var nm: String = main.haus.grund[i].name
	var l := von(nm)
	kopf("GOLDENE SCHALLPLATTEN", "Spiel ein Lied an der Notenbahn ganz durch und verpass höchstens %d Scheiben. Dann hängt hier seine Platte." % FEHLER)
	g.leiste(b, "%d von %d Liedern" % [l.size(), fk.bandheld.lieder().size()])
	var r: GridContainer = g.raster(b)
	for t in l:
		var spielt: bool = boxen.has(i) and boxen[i].laeuft and boxen[i].titel == t
		g.kachel(r, fk.bandheld.lied_bild(t), g.GOLD, t, "Dreht sich gerade." if spielt else "Fast ohne Fehler gespielt.",
			[["Ausmachen", true, func(): req.rpc_id(1, i, "")] if spielt else ["Anhören", true, func(): req.rpc_id(1, i, t)]], "card_max" if spielt else "card")


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt := [main.prog.get("goldplatten"), main.prog.get("haus")]
	var nm: String = fk.ich()
	var t: String = fk.bandheld.lieder()[0]
	main.prog.erase("goldplatten")
	main.prog["haus"] = {nm: {"st": 1, "holz": 500.0, "m": {}}}
	if gespielt(1, t, 97, 100) or gespielt(1, "Gibt es nicht", 100, 100) or not von(nm).is_empty():
		f.append("goldplatten zu leicht")
	if not gespielt(1, t, 98, 100) or gespielt(1, t, 100, 100) or von(nm) != [t] or main.haus.daten(nm).m.has(KEY) or not "Hütte" in wo_text(nm):
		f.append("goldplatten im Zelt: %s" % [main.haus.daten(nm)])
	main.haus.bauen_logik(nm, "haus")
	var d: Dictionary = main.haus.daten(nm)
	if not d.m.has(KEY) or fk.einrichten.ort(d, KEY, 2).is_empty() or fk.einrichten.passt(d, KEY, d.p[KEY], 2) != "":
		f.append("goldplatten hängt nicht in der Hütte: %s" % [d])
	for i in fk.einrichten.PROBE.size():   # auch in eine volle Stube hängt sie ohne Überlappen oder liegt in der Kiste
		var voll: Dictionary = fk.einrichten.probe(i)
		main.prog["haus"] = {nm: voll}
		wand(nm)
		var l: Array = main.haus.daten(nm).p[KEY]
		if not l.is_empty() and fk.einrichten.passt(voll, KEY, l, 3) != "":
			f.append("goldplatten in voller Stube %d" % i)
	# auflegen: nur, was dort hängt, und nur, wer im Haus steht
	main.haus.auffrischen()
	var ort0: Vector3 = main.local_player.position
	main.local_player.position = main.haus._welt(0, main.haus.HAUS_POS)
	if auflegen(1, 0, fk.bandheld.lieder()[1]) or not auflegen(1, 0, t) or not boxen[0].laeuft or boxen[0].lied.is_empty():
		f.append("goldplatten auflegen")
	if not auflegen(1, 0, "") or boxen[0].laeuft:
		f.append("goldplatten ausmachen")
	main.local_player.position += Vector3(30, 0, 0)
	if auflegen(1, 0, t):
		f.append("goldplatten von weitem")
	main.local_player.position = ort0
	for k in 2:
		if alt[k] == null:
			main.prog.erase(["goldplatten", "haus"][k])
		else:
			main.prog[["goldplatten", "haus"][k]] = alt[k]
	main.haus.sig = ""
	main.haus.auffrischen()
	return f


func posen() -> void:
	var ma = main
	var h: Node = ma.haus
	var stube := func(n: int):
		ma.prog["goldplatten"] = {fk.ich(): fk.bandheld.lieder().slice(0, n)}
		var d: Dictionary = fk.einrichten.probe(1)
		for k in ["buecher", "schrank", "standuhr", "kommode"]:
			d.p[k] = []
		d.m[KEY] = 1
		d.p[KEY] = [0.0, 0]
		ma.prog["haus"] = {fk.ich(): d}
		await get_tree().create_timer(1.2).timeout
	var blick := func(von_: Vector3, zu: Vector3):
		var t: Transform3D = h.grund[0].node.global_transform
		ma._pose(t * (h.HAUS_POS + von_), t * (h.HAUS_POS + zu), 0.05)
	ma.shot_posen.append(["gold_wand", func():
		await stube.call(9)
		auflegen(1, 0, fk.bandheld.lieder()[0])
		an(0, fk.bandheld.lieder()[0], 0)
		blick.call(Vector3(0.2, 0.16, -0.1), Vector3(0, 1.4, 1.9))
		await get_tree().create_timer(1.0).timeout])
	ma.shot_posen.append(["gold_voll", func():
		await stube.call(fk.bandheld.lieder().size())
		blick.call(Vector3(-0.7, 0.16, 0.2), Vector3(0.1, 1.4, 1.9))])
	ma.shot_posen.append(["gold_fenster", func():
		await stube.call(9)
		offen_i = 0
		await fk.zeig_fenster(self, _ort(0))])
