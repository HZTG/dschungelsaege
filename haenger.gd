extends Node
## Update 168: merkt sich auf diesem Gerät, wo ein neuer Spieler hängen bleibt (Kind von komfort.gd). Nichts davon geht ins Netz.
## - ziel: dasselbe Ziel auf der Ziel-Karte ungewöhnlich lange offen
## - steht: lange keinen Schritt gemacht, obwohl jemand an der Maus oder am Bildschirm ist
## - taste: an derselben Stelle mehrmals [E] gedrückt, und nichts ging
## Anzeige und Knopf "Kopieren": Einstellungen > Komfort. Datei: user://haenger.json [{a, o, x, z, w, n, s, m}]

const DATEI := "user://haenger.json"
const MAX := 40
const ZEIGEN := 12
const BIS_ZONE := 6          # danach kennt man das Spiel
const ZIEL_S := 480.0
const LANG_S := 1200.0       # Ziele, die von Natur aus dauern
const LANGE := ["faellen", "waechter", "mega", "moment"]
const STEH_S := 60.0
const WACH_MS := 20000       # so lange nach der letzten Eingabe sitzt noch jemand davor
const TASTE_N := 4
const TASTE_MS := 30000
const TASTE_R := 3.5

var main: Node
var liste: Array = []
var zeit := 0.0              # Sekunden gespielt, solange noch gemessen wird
var acc := 0.0
var ziel_id := ""
var ziel_s := 0.0
var steh_ort := Vector3.INF
var steh_s := 0.0
var eingabe_ms := -99999
var fehl: Array = []         # [Ort, ms]


func _ready() -> void:
	laden()


func laden(datei := DATEI) -> void:
	if not FileAccess.file_exists(datei):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(datei))
	if not d is Dictionary:
		return
	zeit = float(d.get("zeit", 0.0)) if typeof(d.get("zeit")) == TYPE_FLOAT else 0.0
	liste = []
	for e in d.get("liste", []) if d.get("liste") is Array else []:
		if e is Dictionary and ["a", "o", "w"].all(func(k): return e.get(k) is String) and ["n", "s", "m", "x", "z"].all(func(k): return e.get(k) is float):
			liste.append(e)


func speichern() -> void:
	var f := FileAccess.open(DATEI, FileAccess.WRITE)
	if f == null:
		push_warning("haenger.json lässt sich nicht schreiben: %d" % FileAccess.get_open_error())
		return
	f.store_string(JSON.stringify({"zeit": zeit, "liste": liste}))


# ---------------------------------------------------------------- Messen

func _misst() -> bool:
	return main != null and main.in_game and main.local_player != null and int(main.unlocked_zone) <= BIS_ZONE and not main.film.an and not main.anfang.aktiv()


func _process(delta: float) -> void:
	acc += delta
	if acc < 1.0:
		return
	var d := acc
	acc = 0.0
	if DisplayServer.get_name() == "headless" or not _misst() or not DisplayServer.window_is_focused():
		return
	if Time.get_ticks_msec() - eingabe_ms > WACH_MS:
		return
	zeit += d
	if main.hud2 and main.hud2.quests:
		ziel_tick(main.hud2.quests.ziel, d)
	if main.overlay_kind == "" and not main.build_mode:
		steh_tick(main.local_player.global_position, d)


func ziel_tick(z: Dictionary, d: float) -> void:
	var id := str(z.get("id", ""))
	if id == "" or id != ziel_id:
		ziel_id = id
		ziel_s = 0.0
		return
	var vor := ziel_s
	ziel_s += d
	var ab := LANG_S if id in LANGE else ZIEL_S
	if ziel_s >= ab and int(ziel_s / 60.0) > int(vor / 60.0) or vor < ab and ziel_s >= ab:
		merken("ziel", tr(str(z.get("titel", id))), ziel_s)


func steh_tick(p: Vector3, d: float) -> void:
	if steh_ort == Vector3.INF or p.distance_to(steh_ort) > 1.5:
		steh_ort = p
		steh_s = 0.0
		return
	var vor := steh_s
	steh_s += d
	if vor < STEH_S and steh_s >= STEH_S or steh_s >= STEH_S and int(steh_s / 60.0) > int(vor / 60.0):
		merken("steht", "", steh_s)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and (event as InputEventMouseMotion).relative.length_squared() < 4.0:
		return
	eingabe_ms = Time.get_ticks_msec()
	if event.is_action_pressed("chop") or event.is_action_pressed("shoot"):
		steh_s = 0.0  # wer hackt oder angelt, steht nicht ratlos herum
	if event.is_action_pressed("interact") and not event.is_echo() and _misst() and main.overlay_kind == "" and not main.build_mode and main.steuert():
		var i: Node = main.interact
		if i.ziel.is_empty() or not i.geht:
			taste(main.local_player.global_position, "" if i.ziel.is_empty() else str(i.text))


func taste(p: Vector3, stand: String) -> void:
	var jetzt := Time.get_ticks_msec()
	fehl = fehl.filter(func(e): return jetzt - int(e[1]) < TASTE_MS and (e[0] as Vector3).distance_to(p) < TASTE_R)
	fehl.append([p, jetzt])
	if fehl.size() >= TASTE_N:
		merken("taste", tr(stand), 0.0, fehl.size())
		fehl.clear()


## Dasselbe an derselben Stelle wird eine Zeile. Bei "ziel" und "steht" zählt die längste Zeit.
func merken(art: String, was: String, sek: float, n := 1) -> void:
	var p: Vector3 = main.local_player.global_position if main.local_player else Vector3.ZERO
	was = _ohne_namen(was).left(120)
	for e in liste:
		if e.a == art and e.w == was and (art == "ziel" or Vector2(e.x, e.z).distance_to(Vector2(p.x, p.z)) < 6.0):
			e.n = float(e.n) + (n if art == "taste" else 0)
			e.s = maxf(float(e.s), sek)
			speichern()
			return
	liste.append({"a": art, "o": ort(p), "w": was, "n": float(n), "s": sek, "m": floorf(zeit / 60.0), "x": roundf(p.x), "z": roundf(p.z)})
	if liste.size() > MAX:
		liste.pop_front()
	speichern()


## Namen von Mitspielern gehören nicht in eine Liste, die man weitergibt
func _ohne_namen(t: String) -> String:
	for nm in main.stats:
		if str(nm).length() > 2 and not str(nm).begins_with("_"):
			t = t.replace(str(nm), "...")
	return t


func ort(p: Vector3) -> String:
	if main._dist_c(p) > main.ZR[0]:
		return tr("Zone %d" % main.zone_at(p))
	var best := ""
	var bd := 12.0
	var LP: Script = main.LP
	for k in LP.PLAN:
		var d: float = main._flat(p).distance_to(LP.ort(k)) - maxf(float(LP.PLAN[k][3]), float(LP.PLAN[k][4])) * 0.5
		if d < bd:
			bd = d
			best = str(LP.PLAN[k][5])
	return tr("Camp") if best == "" else tr("Camp, bei: %s" % tr(best))


# ---------------------------------------------------------------- Zeigen

func satz(e: Dictionary) -> String:
	var dauer := maxi(1, roundi(float(e.s) / 60.0))
	match str(e.a):
		"ziel":
			return tr("Das Ziel \"%s\" war %d Min lang offen." % [e.w, dauer])
		"steht":
			return tr("Hier hast du %d Min lang stillgestanden." % dauer)
	return tr("[E] hat hier %d Mal nichts gemacht." % int(e.n)) + ("" if str(e.w) == "" else " " + tr("Da stand: %s") % str(e.w))


func text() -> String:
	var z := ["%s (%s)" % [tr("Hier bin ich hängen geblieben"), main.VERSION]]
	for e in liste:
		z.append("%s %d, %s (%d, %d): %s" % [tr("Minute"), int(e.m), e.o, int(e.x), int(e.z), satz(e)])
	return "\n".join(PackedStringArray(z))


func settings(k: Node) -> void:
	var g: Node = main.guistil
	g.absatz(k, "[b]Wo bin ich hängen geblieben?[/b]", 20)
	if liste.is_empty():
		g.absatz(k, "Hier steht noch nichts. Das Spiel merkt sich am Anfang, wo du nicht weiterkommst. Die Liste bleibt auf diesem Gerät.")
		return
	var zeilen := []
	for e in liste.slice(-ZEIGEN):
		zeilen.push_front("[b]%s[/b]  %s" % [g.roh(str(e.o)), g.roh(satz(e))])
	g.absatz(k, "\n".join(PackedStringArray(zeilen)))
	main._btn(k, "Liste kopieren", true, func():
		DisplayServer.clipboard_set(text())
		main.notify_local("Die Liste ist kopiert. Du kannst sie jetzt irgendwo einfügen."))
	main._btn(k, "Liste löschen", true, func():
		liste = []
		speichern()
		main._fill_overlay())
	g.absatz(k, "Die Liste bleibt auf diesem Gerät. Das Spiel schickt sie nirgendwohin.")


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt := liste
	var sicher := FileAccess.get_file_as_string(DATEI) if FileAccess.file_exists(DATEI) else ""
	liste = []
	ziel_id = ""
	for i in int(ZIEL_S) + 5:
		ziel_tick({"id": "probe", "titel": "Fäll den Baum"}, 1.0)
	for i in int(STEH_S) + 5:
		steh_tick(Vector3(1, 0, 1), 1.0)
	for i in TASTE_N:
		taste(main.local_player.global_position, "")
	if liste.map(func(e): return e.a) != ["ziel", "steht", "taste"]:
		f.append("haenger liste %s" % str(liste))
	ziel_tick({"id": "anders", "titel": "x"}, 1.0)
	if ziel_s != 0.0 or text().count("\n") != liste.size() or "%" in text():
		f.append("haenger text %s" % text())
	var n := liste.size()
	liste = []
	laden()
	if liste.size() != n:
		f.append("haenger datei %d statt %d" % [liste.size(), n])
	liste = alt
	ziel_id = ""
	steh_ort = Vector3.INF
	fehl.clear()
	if sicher == "":
		DirAccess.remove_absolute(ProjectSettings.globalize_path(DATEI))
	else:
		speichern()
	return f
