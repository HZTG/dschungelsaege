extends Node
## Update 158 Welten mit Name und Bild: der Name der Welt ist auch der Name vom Camp und steht groß auf den drei Außentoren.
## Name: main.prog.weltname (Gastgeber bestimmt, Gäste bekommen ihn mit prog). Spielzeit in Sekunden: main.prog.spielzeit.
## Bild: <Spielstand>_bild.jpg neben dem Spielstand, nur auf diesem Rechner. Fehlt eins davon, geht es auch.

const SPEICHER := preload("res://speicher.gd")
const LP := preload("res://lagerplan.gd")
const NAME_OHNE := "Unser Camp"
const BILD := Vector2i(480, 270)
const BILD_ALLE_MS := 60000
const FOTOS := "user://fotos"

var main: Node
var neuer_name := ""       # für die Welt, die gleich angefangen wird
var tafeln: Array = []     # Label3D auf den Toren
var gezeigt := ""
var acc := 0.0
var bild_ms := -BILD_ALLE_MS
var vp: SubViewport


func _process(delta: float) -> void:
	if not main.in_game:
		return
	acc += delta
	if acc < 1.0:
		return
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		main.prog["spielzeit"] = float(main.prog.get("spielzeit", 0.0)) + acc
	acc = 0.0
	if main.font_bold and gezeigt != str([main.prog.get("weltname", NAME_OHNE), main.cfg.streamer]):
		_schreiben()


# ---------------------------------------------------------------- Name

func welt_name() -> String:
	var n := SPEICHER.name_ordnen(str(main.prog.get("weltname", "")))
	return n if n != "" else NAME_OHNE


## Ohne eigenen Namen steht der Name in der Sprache des Spielers da (Eingabefelder übersetzt Godot nicht)
func gezeigter_name() -> String:
	return welt_name() if welt_name() != NAME_OHNE else tr(NAME_OHNE)


## Nur der Gastgeber. Auch für die Anfangs-Szene: main.welten.benennen("Affenfels")
func benennen(t: String) -> bool:
	var n := SPEICHER.name_ordnen(t)
	if n == "" or not multiplayer.has_multiplayer_peer() or not multiplayer.is_server():
		return false
	main.prog["weltname"] = n
	main.sync_prog.rpc(main.prog)
	_schreiben()
	return true


## Welt aus der Liste im Hauptmenü umbenennen, ohne sie zu starten
static func datei_benennen(pfad: String, t: String) -> bool:
	var n := SPEICHER.name_ordnen(t)
	SPEICHER.aufraeumen(pfad)
	var d: Dictionary = SPEICHER.lesen(pfad).daten
	if n == "" or d.is_empty():
		return false
	if typeof(d.get("prog")) != TYPE_DICTIONARY:
		d.prog = {}
	d.prog.weltname = n
	return SPEICHER.schreiben(pfad, JSON.stringify(d))


## Host, gleich nach dem Anlegen einer neuen Welt
func neue_welt() -> void:
	SPEICHER.festhalten(main.save_path, true)  # stand hier schon eine Welt, bleibt sie als früherer Stand liegen
	SPEICHER._weg(bild_pfad(main.save_path))
	var n := SPEICHER.name_ordnen(neuer_name)
	if n != "":
		main.prog["weltname"] = n
	neuer_name = ""


## Kurzes über einen Stand für Listen: {name, zone, geld, zeit, spielzeit}; hält auch alte und verbogene Spielstände aus
static func kurz(d: Dictionary) -> Dictionary:
	var p: Dictionary = d.get("prog") if typeof(d.get("prog")) == TYPE_DICTIONARY else {}
	var zahl := func(v) -> float: return float(v) if typeof(v) in [TYPE_INT, TYPE_FLOAT] else 0.0
	return {"name": SPEICHER.name_ordnen(str(p.get("weltname", ""))), "zone": int(zahl.call(d.get("zone"))), "geld": zahl.call(d.get("money")),
		"zeit": int(zahl.call(d.get("time"))), "spielzeit": int(zahl.call(p.get("spielzeit")))}


## "23.12. um 14:05 Uhr" in der Zeit vom Rechner
static func wann(unix: int) -> String:
	if unix <= 0:
		return ""
	var z := Time.get_datetime_dict_from_unix_time(unix + int(Time.get_time_zone_from_system().bias) * 60)
	return "%02d.%02d. um %02d:%02d Uhr" % [z.day, z.month, z.hour, z.minute]


static func dauer(s: int) -> String:
	if s < 60:
		return ""
	return "%d Std %d Min gespielt" % [s / 3600, s / 60 % 60] if s >= 3600 else "%d Min gespielt" % (s / 60)


# ---------------------------------------------------------------- Schild am Camp-Eingang

func _schreiben() -> void:
	gezeigt = str([main.prog.get("weltname", NAME_OHNE), main.cfg.streamer])
	if DisplayServer.get_name() == "headless":
		return
	if tafeln.is_empty():
		_bauen()
	var n := gezeigter_name()
	var breit: float = main.font_bold.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, 128).x
	for l in tafeln:
		l.text = main.SPRACHE.verdecken(n)
		l.pixel_size = minf(TAFEL.x - 0.9, breit * 0.0105) / maxf(breit, 1.0)


const TAFEL := Vector3(8.6, 1.7, 0.2)
const TAFEL_Y := 6.75


## Großes Brett auf dem Balken der drei Außentore, gehalten von zwei Pfosten, oben ein Dach aus zwei Latten
func _bauen() -> void:
	var holz: Material = main.campwege._mat(Color(0.45, 0.28, 0.14))
	var dunkel: Material = main.campwege._mat(Color(0.33, 0.2, 0.1))
	for v in main.campwege.TORE:
		if float(v[3]) != LP.TOR_R:
			continue
		var a := deg_to_rad(float(v[2]))
		var dir := Vector3(cos(a), 0, sin(a))
		var t := Node3D.new()
		t.name = "CampName"
		main.add_child(t)
		t.global_position = main._flat(main.FIRE_POS) + dir * float(v[3])
		t.rotation.y = atan2(dir.x, dir.z)
		var teil: Callable = main.campwege._teil
		teil.call(t, TAFEL + Vector3(0.3, 0.3, -0.06), Vector3(0, TAFEL_Y, 0), dunkel)
		teil.call(t, TAFEL, Vector3(0, TAFEL_Y, 0), main.schrift.papier())
		for sx in [-2.6, 2.6]:
			teil.call(t, Vector3(0.34, 0.6, 0.3), Vector3(sx, 5.55, 0), holz)
		for sx in [-1.0, 1.0]:
			var d: MeshInstance3D = teil.call(t, Vector3(4.95, 0.2, 0.75), Vector3(sx * 2.38, TAFEL_Y + 1.32, 0), holz)
			d.rotation.z = -sx * 0.13
		for seite in [1.0, -1.0]:
			var l := Label3D.new()
			l.font = main.font_bold
			l.font_size = 128
			l.outline_size = 0
			l.modulate = Color(0.2, 0.1, 0.03)
			l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			l.set_meta("schrift_frei", true)
			l.position = Vector3(0, TAFEL_Y, (TAFEL.z * 0.5 + 0.02) * seite)
			l.rotation.y = 0.0 if seite > 0 else PI
			t.add_child(l)
			tafeln.append(l)


# ---------------------------------------------------------------- Bild

static func bild_pfad(pfad: String) -> String:
	return pfad.get_basename() + "_bild.jpg"


static func bild(pfad: String) -> Texture2D:
	return _jpg(bild_pfad(pfad))


static func _jpg(pfad: String) -> Texture2D:
	if not FileAccess.file_exists(pfad):
		return null
	var im := Image.new()
	if im.load_jpg_from_buffer(FileAccess.get_file_as_bytes(pfad)) != OK or im.is_empty():
		return null
	return ImageTexture.create_from_image(im)


## Fürs Ladebild: ein eigenes Foto, sonst das Bild der Welt, sonst nichts
func lade_bild() -> Texture2D:
	var fotos := Array(DirAccess.get_files_at(FOTOS)).filter(func(d: String): return d.ends_with(".jpg")) if DirAccess.dir_exists_absolute(FOTOS) else []
	var t := _jpg(FOTOS + "/" + str(fotos.pick_random())) if not fotos.is_empty() else null
	return t if t else bild(main.save_path)


## Ein sauberes Bild ohne Anzeigen: eine zweite kleine Kamera steht genau dort, wo die echte steht
func knipsen() -> void:
	var cam: Camera3D = main.get_viewport().get_camera_3d()
	if vp or cam == null or main.kreativ.an or DisplayServer.get_name() == "headless" or Time.get_ticks_msec() - bild_ms < BILD_ALLE_MS or not multiplayer.is_server():
		return
	bild_ms = Time.get_ticks_msec()
	vp = SubViewport.new()
	vp.size = BILD
	vp.world_3d = main.get_viewport().find_world_3d()
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)
	var k := Camera3D.new()
	vp.add_child(k)
	k.global_transform = cam.global_transform
	k.fov = cam.fov
	k.far = cam.far
	k.current = true
	var pfad := bild_pfad(main.save_path)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var im: Image = vp.get_texture().get_image()
	vp.queue_free()
	vp = null
	if im and not im.is_empty():
		im.save_jpg(pfad, 0.85)


# ---------------------------------------------------------------- Prüfen (main --selftest, Host)

func selbsttest() -> Array:
	var f: Array = SPEICHER.selbsttest()
	var p := "user://welten_probe.json"
	SPEICHER.schreiben(p, JSON.stringify({"money": 5, "zone": 3}))  # alter Stand ohne Name
	if kurz(SPEICHER.lesen(p).daten).name != "" or not datei_benennen(p, " Affen\nfels ") or kurz(SPEICHER.lesen(p).daten) != {"name": "Affen fels", "zone": 3, "geld": 5.0, "zeit": 0, "spielzeit": 0}:
		f.append("welt-umbenennen %s" % [kurz(SPEICHER.lesen(p).daten)])
	if datei_benennen(p, "\n") or not benennen("Test-Camp") or benennen("  ") or welt_name() != "Test-Camp":
		f.append("welt-benennen")
	kurz({"money": "x", "prog": [], "time": null, "zone": {}})  # darf nicht abstürzen
	main.prog.erase("weltname")
	if welt_name() != NAME_OHNE or bild(p) != null or dauer(3720) != "1 Std 2 Min gespielt" or wann(0) != "":
		f.append("welt-ohne-name")
	for x in [p, p + ".alt1", p + ".alt2"]:
		SPEICHER._weg(x)
	return f
