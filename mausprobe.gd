extends "res://zielmodul.gd"
## Runde 218 (Adrian: "Kannst du einbauen, dass sich meine Mausgeschwindigkeit perfekt anpasst?"). Nur am PC, nur auf dem eigenen Bildschirm.
## Erst zwei bequeme Wische zu einer Scheibe im Rücken, dann zehn Scheiben zum Anklicken. Gemessen wird, wie weit der erste schnelle Schwung
## kommt: drüber hinaus = zu schnell, zu kurz = zu langsam. Das echte Umschauen (player.gd) läuft weiter, die Figur hält feld.gd fest.
## Gespeichert wird erst mit "Übernehmen". Bei allem, was dazwischenkommt, ist Schluss und das alte Tempo gilt wieder.
## Dazu die Umrechnung aus anderen Spielen (Einstellungen, Reiter Maus).

const KLEIN := 0.05            # Grenzen vom Regler
const GROSS := 4.0
const JE_PUNKT := 0.003        # Bogenmaß je Mauspunkt bei Tempo 1 (player.gd _unhandled_input)
const NORMAL := 0.95           # auch mit dem richtigen Tempo hört der erste Schwung ein wenig zu früh auf
const GENUG := 4               # so viele Scheiben müssen gemessen sein
const WINKEL := [32, -42, 22, -28, 45, -36, 16, 40, -45, 26]   # Grad vom Blick weg, alles noch im Bild
const HOECHSTENS := 40000      # ms
const JE_ZIEL := 6000
const FEST_MS := 40            # so lange langsam = der erste Schwung ist vorbei
const SPIELE := ["Minecraft (Prozent)", "Counter-Strike", "Valorant"]
const TIPPS := ["Tipp: Dreht sich dein Blick zu schnell oder zu langsam? Drück [Esc] und dann Maus. Dort findet die Maus-Probe dein Tempo."]
const FRAGE := "Maus zu schnell oder zu langsam? Unter Maus gibt es die Maus-Probe, die findet dein Tempo."
const DREH := "Dreh dich mit EINEM bequemen Wisch zur Scheibe hinter dir und klick sie an."
const ZIELEN := "Schau schnell zur nächsten Scheibe und klick sie an."
const SPRUCH := {
	"weit": ["Huhu, hier! Du bist an mir vorbeigerauscht.", "Zu weit! Dahinten steht nur ein Busch.", "Hoppla, vorbei. Deine Maus hat es eilig."],
	"kurz": ["Zu kurz! Ich beiße nicht.", "Komm schon, noch ein Stückchen!", "Meine Oma dreht sich schneller. Und die ist eine Schnecke."],
	"gut": ["Genau auf die Nase! Aua.", "Volltreffer! Angeber.", "Na gut, das war schön."],
}
## [Datei, Teile, Größe, Ort auf der Scheibe]
const TIERE := [["tiere", ["Eule"], 1.0, Vector3(0, 2.33, 0)], ["affe", ["AffeKoerper", "AffeKopf", "AffeArmL", "AffeArmR", "AffeBeinL", "AffeBeinR"], 1.0, Vector3(0, 1.0, 0.45)],
	["tiere", ["Frosch"], 2.4, Vector3(0, 2.32, 0)], ["tiere216", ["OtterK", "OtterKopf"], 0.95, Vector3(0, 2.33, 0)], ["tiere216", ["TukanK", "TukanKopf", "TukanUnter"], 1.0, Vector3(0, 2.33, 0)]]

var an := false
var dreh := true              # Teil 1: die Wische nach hinten
var nr := 0
var ab := 0
var ziel_ms := 0
var weiter_ms := 0            # so lange fällt die alte Scheibe noch um
var alt := 1.0
var tempo := 1.0
var wuensche: Array = []
var spur: Array = []          # [ms, Vector2(yaw, pitch)] seit die Scheibe steht
var plaetze: Array = []       # [Ort am Boden, Größe], wo eine Scheibe frei steht
var ziel: Node3D
var mitte := Vector3.ZERO
var groesse := 1.0
var ort := Vector3.ZERO
var war_hinten := false
var tafel: PanelContainer
var satz: Label
var spruch: Label
var ergebnis := 0.0
var pruef := false            # Prüfung: die Uhr und die Maus kommen von dort
var tipp_t := 0.0


# ---------------------------------------------------------------- Rechnen (ohne Spiel)

static func median(a: Array) -> float:
	var s := a.duplicate()
	s.sort()
	return NAN if s.is_empty() else (float(s[(s.size() - 1) / 2]) + float(s[s.size() / 2])) * 0.5


## Aus dem Weg des Blicks: anteil = so viel vom nötigen Winkel schaffte der Schwung (1 = genau), zittern = so viel Weg war danach mehr als nötig.
## Es zählt der erste Schwung. Nur wenn ein späterer viel größer ist, war der erste bloß ein Umschauen
static func schwung(weg: Array, noetig: Vector2) -> Dictionary:
	var nichts := {"anteil": NAN, "zittern": 0.0}
	if weg.size() < 3:
		return nichts
	var teile := []
	var von := 0
	var spitze := 0.0
	var j := 0
	for i in range(1, weg.size()):
		while j + 1 < i and weg[i][0] - weg[j + 1][0] >= FEST_MS:
			j += 1
		var dt := float(weg[i][0] - weg[j][0])
		if dt < FEST_MS * 0.5 or j < von:
			continue
		var schritt_: Vector2 = weg[i][1] - weg[j][1]
		var bis: Vector2 = weg[j][1] - weg[von][1]
		spitze = maxf(spitze, schritt_.length() / dt)
		if bis.length() > 0.04 and (schritt_.length() / dt < spitze * 0.12 or schritt_.dot(bis) < 0.0):
			teile.append([von, j])
			von = j
			spitze = 0.0
	teile.append([von, weg.size() - 1])   # geklickt, bevor er ruhig stand
	var lang := func(t: Array) -> float: return ((weg[t[1]][1] - weg[t[0]][1]) as Vector2).length()
	var best: Array = teile[0]
	for t in teile:
		if lang.call(t) > lang.call(best) * 2.0:
			best = t
	var rest: Vector2 = weg[0][1] + noetig - weg[best[0]][1]
	if lang.call(best) < 0.04 or rest.length() < 0.12:
		return nichts
	var danach := 0.0
	for i in range(best[1] + 1, weg.size()):
		danach += ((weg[i][1] - weg[i - 1][1]) as Vector2).length()
	return {"anteil": ((weg[best[1]][1] - weg[best[0]][1]) as Vector2).dot(rest) / rest.length_squared(), "zittern": maxf(0.0, danach - lang.call([best[1], weg.size() - 1])) / rest.length()}


## Welches Tempo hätte bei dieser einen Scheibe gepasst? NAN = kein richtiger Versuch
static func wunsch(jetzt: float, m: Dictionary) -> float:
	if is_nan(m.anteil) or m.anteil < 0.06 or m.anteil > 8.0:
		return NAN
	return jetzt / m.anteil * NORMAL * (1.0 - 0.3 * clampf(m.zittern - 0.15, 0.0, 0.5))   # wer viel nachzittert, braucht es ruhiger


## Messwerte rein, neues Tempo raus. kraft unter 1 = nur ein Stück in diese Richtung
static func neues_tempo(jetzt: float, werte: Array, kraft: float) -> float:
	var m := median(werte)
	return jetzt if is_nan(m) else clampf(jetzt * pow(m / jetzt, kraft), KLEIN, GROSS)


## Tempo hier, das sich genauso schnell dreht. spiel wie in SPIELE
static func umrechnen(spiel: int, wert: float) -> float:
	var grad: float = [pow(wert / 200.0 * 0.6 + 0.2, 3.0) * 8.0 * 0.15, 0.022 * wert, 0.07 * wert][spiel]
	return grad / rad_to_deg(JE_PUNKT)


# ---------------------------------------------------------------- Einstellungen, Reiter Maus

static func einstellungen(m: Node, g: Node, regler: Range) -> void:
	m._btn(g, "Maus-Tempo anpassen" if m.in_game else "Maus-Tempo anpassen (geht erst im Spiel)", m.in_game, func(): m.funktionen.mausprobe.start())
	var r: HBoxContainer = m._settings_zeile(g, "Aus anderem Spiel übernehmen")
	var o := OptionButton.new()
	o.set_meta("nur_wahl", true)   # speichert selbst nichts (pause.gd selbsttest)
	for s in SPIELE:
		o.add_item(s)
	o.add_theme_font_size_override("font_size", 18)
	r.add_child(o)
	var zahl_ := LineEdit.new()
	zahl_.placeholder_text = "100"
	zahl_.max_length = 6
	zahl_.custom_minimum_size = Vector2(80, 0)
	r.add_child(zahl_)
	var antwort: RichTextLabel = m.guistil.absatz(g, "Schreib die Zahl hin, die dort in den Einstellungen steht.")
	o.item_selected.connect(func(i: int): zahl_.placeholder_text = ["100", "1.5", "0.4"][i])
	var los := func():
		var t := zahl_.text.strip_edges().replace(",", ".").trim_suffix("%").strip_edges()
		var x := t.to_float()
		if not t.is_valid_float() or x < 0.0 or (x == 0.0 and o.selected > 0) or x > 200.0:
			antwort.text = "Das ist keine passende Zahl. Schreib zum Beispiel 100 bei Minecraft oder 1,5 bei Counter-Strike."
			return
		var neu := umrechnen(o.selected, x)
		var geht := clampf(neu, KLEIN, GROSS)
		regler.value = geht
		m._set_cfg("sens", snappedf(geht, 0.001))   # genauer als der Regler
		antwort.text = ("Fertig! Dein Tempo ist jetzt %s, das fühlt sich an wie dort." if is_equal_approx(neu, geht) else "Weiter geht der Regler nicht: Dein Tempo ist jetzt %s.") % zahl(m, geht)
	m._btn(r, "Übernehmen", true, los).theme_type_variation = "SmallButton"
	zahl_.text_submitted.connect(func(_t: String): los.call())


static func zahl(m: Node, x: float) -> String:
	return ("%.2f" % x) if int(m.cfg.sprache) == 1 else ("%.2f" % x).replace(".", ",")


# ---------------------------------------------------------------- Ablauf

func start() -> void:
	if main.mobile or an:
		return
	main.open_overlay("")
	main.cfg["maus_tipp"] = true
	var lp = main.local_player
	if lp == null or not pruef and (not lp._playing() or not lp.is_on_floor() or lp.riding or lp.ride_t >= 0.0 or lp.kopf or lp.squash_t > 0.0 or main.build_mode or main.fish_state != ""
			or fk.spiel() != null or fk.feld.frei != null or main.laster.platz_von(lp.peer_id) >= 0 or main.draussen.bahn.platz_von(lp.peer_id) >= 0):
		main.notify_local("Die Maus-Probe geht nur, wenn du frei auf dem Boden stehst.")
		return
	plaetze = _frei_suchen()
	if plaetze.size() < 14:
		main.notify_local("Hier ist es zu eng für die Scheiben. Stell dich auf einen freien Platz.")
		return
	war_hinten = not lp.first_person
	if war_hinten:
		lp.toggle_view()   # von hinten zielt man neben der Figur vorbei
	an = true
	dreh = true
	nr = 0
	wuensche = []
	alt = float(main.cfg.sens)
	tempo = alt
	ort = lp.global_position
	ab = 0
	fk.feld.nimm(self)
	_tafel_bauen()


## Alle zehn Grad: wie weit weg steht eine Scheibe dort frei und ist ganz zu sehen?
func _frei_suchen() -> Array:
	var lp = main.local_player
	var raum: PhysicsDirectSpaceState3D = lp.get_world_3d().direct_space_state
	var auge: Vector3 = lp.global_position + Vector3(0, 1.6, 0)
	var aus := []
	var kugel := PhysicsShapeQueryParameters3D.new()
	kugel.shape = SphereShape3D.new()
	kugel.collision_mask = 3
	kugel.exclude = [lp.get_rid()]
	for i in 36:
		var vor := Vector3(-sin(i * TAU / 36.0), 0, -cos(i * TAU / 36.0))
		var weit: Array = [10.0, 7.5, 6.0, 4.5] if i % 2 == 0 else [7.0, 5.5, 4.0]
		for d in weit:
			var gr := 0.85 if d > 5.0 else 0.65
			var b := _strahl(raum, auge + vor * d, auge + vor * d - Vector3(0, 4, 0))
			if b.is_empty() or absf(b.position.y - lp.global_position.y) > 1.0 or b.normal.y < 0.8:
				continue
			var m: Vector3 = b.position + Vector3(0, 1.6 * gr, 0)
			kugel.shape.radius = 0.9 * gr
			kugel.transform.origin = m + Vector3(0, 0.15, 0)
			var quer := Vector3(-vor.z, 0, vor.x) * 0.75 * gr
			if [Vector3.ZERO, quer, -quer].all(func(q): return _strahl(raum, auge, m + q).is_empty()) and raum.intersect_shape(kugel, 1).is_empty():
				aus.append([b.position, gr])
				break
	return aus


func _strahl(raum: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a, b, 3)
	q.exclude = [main.local_player.get_rid()]
	return raum.intersect_ray(q)


func _blick() -> Vector2:
	return Vector2(main.local_player.yaw, main.local_player.pitch)


## So weit muss sich der Blick bis zur Mitte der Scheibe drehen
func _hin() -> Vector2:
	var d: Vector3 = mitte - main.local_player.pivot.global_position
	return Vector2(angle_difference(_blick().x, atan2(-d.x, -d.z)), atan2(d.y, Vector2(d.x, d.z).length()) - _blick().y)


func _naechste(ms: int) -> void:
	var soll := PI if dreh else deg_to_rad(WINKEL[nr % WINKEL.size()])
	var blick := _blick().x
	var lp: Vector3 = main.local_player.global_position
	var best: Array = plaetze[0]
	var bw := INF
	for p in plaetze:
		var ab_ := angle_difference(blick, main._yaw_to(lp, p[0]))
		var w := absf(angle_difference(ab_, soll)) + (9.0 if absf(ab_) < 0.2 else 0.0)   # nie dort, wo man schon hinschaut
		if w < bw:
			bw = w
			best = p
	groesse = best[1]
	mitte = best[0] + Vector3(0, 1.6 * groesse, 0)
	ziel_ms = ms
	spur = [[ms, _blick()]]
	if headless:
		return
	ziel = Node3D.new()
	main.add_child(ziel)
	ziel.global_transform = Transform3D(Basis(Vector3.UP, main._yaw_to(best[0], lp)).scaled(Vector3.ONE * best[1]), best[0])
	_teil("res://models/feste.glb", "Zielscheibe", Transform3D.IDENTITY)
	var t: Array = TIERE[(nr + int(dreh)) % TIERE.size()]
	var datei := "res://models/%s.glb" % t[0]
	for n in t[1]:
		_teil(datei, n, Transform3D(Basis().scaled(Vector3.ONE * t[2]), t[3] + main.glb_pos(datei, n) * t[2]))
	main.play_sfx("pop", mitte, -4.0, 1.2)
	_sagen()


func _teil(datei: String, teil: String, wo: Transform3D) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(datei, teil)
	mi.transform = wo
	ziel.add_child(mi)


func _weg_damit() -> void:
	if is_instance_valid(ziel):
		var z := ziel
		var tw := z.create_tween()
		tw.tween_property(z, "rotation:x", 1.45, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(z.queue_free)
	ziel = null


func _process(delta: float) -> void:
	if an:
		if not pruef:
			schritt(Time.get_ticks_msec())
	elif not headless and not main.mobile:
		_tipp(delta)


func schritt(ms: int) -> void:
	var lp = main.local_player
	if not is_instance_valid(lp) or not main.in_game:
		ende()
		return
	if not pruef and (main.overlay_kind != "" or main.film.an or not main.steuert() or fk.feld.wer != self or lp.squash_t > 0.0 or lp.global_position.distance_to(ort) > 1.5):
		ende("Die Maus-Probe ist beendet. Dein Tempo bleibt, wie es war.")
		return
	if ab == 0:
		ab = ms
		_naechste(ms)
		return
	if weiter_ms > 0:
		if ms >= weiter_ms:
			weiter_ms = 0
			_naechste(ms)
		return
	spur.append([ms, _blick()])
	if ms - ab > HOECHSTENS:
		_fertig()
	elif ms - ziel_ms > JE_ZIEL:
		_geschafft(ms, {"anteil": NAN, "zittern": 0.0})


## Linksklick
func schuss(ms: int) -> void:
	if not an or ab == 0 or weiter_ms > 0:
		return
	var hin := _hin()
	hin.x *= cos(_blick().y)
	var d: float = mitte.distance_to(main.local_player.pivot.global_position)
	if hin.length() > atan(0.75 * groesse * 1.15 / d):
		main.play_sfx("holzblock", null, -10.0, 0.7)
		return
	spur.append([ms, _blick()])
	_geschafft(ms, schwung(spur, _hin() + _blick() - spur[0][1]))


func _geschafft(ms: int, m: Dictionary) -> void:
	var w := wunsch(tempo, m)
	if not is_nan(w):
		wuensche.append(w)
	_weg_damit()
	main.play_sfx("holzblock", null, -4.0, 1.3)
	weiter_ms = ms + 380
	nr += 1
	if dreh:
		if nr >= 3 or nr == 2 and wuensche.size() == 2 and absf(log(wuensche[0] / wuensche[1])) < 0.3:   # zwei sind sich einig, sonst noch ein dritter
			tempo = neues_tempo(tempo, wuensche, 1.0)
			main.cfg.sens = tempo
			dreh = false
			nr = 0
			wuensche = []
	else:
		tempo = neues_tempo(tempo, wuensche.slice(-5), 0.6)
		main.cfg.sens = tempo
		if spruch and not is_nan(m.anteil):
			spruch.text = SPRUCH["weit" if m.anteil > 1.2 else "kurz" if m.anteil < 0.75 else "gut"].pick_random()
		if nr >= WINKEL.size():
			_fertig()


func _fertig() -> void:
	if dreh or wuensche.size() < GENUG:
		ende("Das waren zu wenige Treffer für die Maus-Probe. Dein Tempo bleibt, wie es war.")
		return
	ergebnis = snappedf(clampf(median(wuensche), KLEIN, GROSS), 0.01)
	ende()
	if not headless:
		main.play_sfx("funkeln", null, -4.0)
		main.open_overlay("fk_" + str(name))


## Räumt alles weg. Die Maus rührt sie nicht an: Gefangen und wieder frei macht sie nur open_overlay
func ende(text := "") -> void:
	if not an:
		return
	an = false
	weiter_ms = 0
	main.cfg.sens = alt
	if is_instance_valid(ziel):
		ziel.queue_free()
	ziel = null
	if is_instance_valid(tafel):
		tafel.queue_free()
	tafel = null
	spruch = null
	fk.feld.lass(self)
	if war_hinten and is_instance_valid(main.local_player) and main.local_player.first_person:
		main.local_player.toggle_view()
	if text != "":
		main.notify_local(text)


func _notification(was: int) -> void:
	if an and was in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_EXIT_TREE]:
		if was == NOTIFICATION_APPLICATION_FOCUS_OUT and not pruef:
			ende("Die Maus-Probe ist beendet. Dein Tempo bleibt, wie es war.")
		else:
			main.cfg.sens = alt


func _input(e: InputEvent) -> void:
	if not an or headless or main.overlay_kind != "" or not e is InputEventMouseButton:
		return
	if e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		schuss(Time.get_ticks_msec())
	get_viewport().set_input_as_handled()


## funktionen.spiel(): solange gehört der Linksklick der Probe, keine Axt schlägt
func taste() -> String:
	return "Zielen" if an else ""


## feld.gd: Tasten tun solange nichts, Esc hört auf
func knopf(_code: int, _an: bool) -> bool:
	return true


func raus() -> void:
	ende("Die Maus-Probe ist beendet. Dein Tempo bleibt, wie es war.")


func finger(_t: Control) -> Array:
	return []


# ---------------------------------------------------------------- Anzeige

func _tafel_bauen() -> void:
	if headless:
		return
	tafel = PanelContainer.new()
	tafel.add_theme_stylebox_override("panel", main.guistil.kachel_sb())
	tafel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	tafel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	tafel.offset_top = 130
	tafel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main.ui_root.add_child(tafel)
	var v := VBoxContainer.new()
	tafel.add_child(v)
	satz = main.guistil._label(v, DREH, 24, main.guistil.INK, true)
	spruch = main.guistil._label(v, "Bleib einfach stehen. [Esc] hört auf.", 19, main.guistil.INK)
	for l in [satz, spruch]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _sagen() -> void:
	if tafel == null:
		return
	satz.text = DREH if dreh else tr(ZIELEN) + "  %d / %d" % [nr + 1, WINKEL.size()]
	if not dreh and nr == 0:
		spruch.text = "Prima! Jetzt zeigen dir die Tiere, ob das Tempo passt."


func fill() -> void:
	kopf("DEIN MAUS-TEMPO")
	var v: VBoxContainer = main.guistil.blatt(main.overlay_body)
	var l: Label = main.guistil._label(v, "Dein Tempo: %s. Vorher %s." % [zahl(main, ergebnis), zahl(main, alt)], 28, main.guistil.INK, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	main.guistil.absatz(v, "[center]%s[/center]" % tr("Du drehst dich jetzt genauer." if absf(log(ergebnis / alt)) > 0.07 else "Dein altes Tempo war schon fast perfekt."), 19)
	var r: HBoxContainer = main._row(v)
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	main._btn(r, "Übernehmen", true, func():
		main._set_cfg("sens", ergebnis)
		main.open_overlay("")
		main.notify_local("Dein neues Maus-Tempo ist gespeichert."))
	main._btn(r, "Nochmal", true, start)
	main._btn(r, "Lassen, wie es war", true, func(): main.open_overlay(""))


## Einmal, nach den ersten Schritten und wenn gerade nichts los ist
func _tipp(delta: float) -> void:
	if main.cfg.get("maus_tipp", false):
		return
	tipp_t += delta
	if tipp_t < 90.0:
		return
	tipp_t = 60.0
	if main.in_game and main.overlay_kind == "" and main.tutor and int(main.cfg.tut) >= int(main.tutor.basis) and int(main.cfg.tut) != 99 and not main.film.an and not main.hud2.ruhe():
		main.cfg["maus_tipp"] = true
		main._save_settings()
		if is_equal_approx(float(main.cfg.sens), 1.0):   # wer schon daran gedreht hat, weiß Bescheid
			main.notify_local(TIPPS[0])


# ---------------------------------------------------------------- Prüfen

## Ein Spieler, dem das Tempo w passt: Schwung, kurze Pause, der nächste Schwung, bis er auf der Scheibe ist. Gibt seine Blicke zurück
static func _spieler(rng: RandomNumberGenerator, von: Vector2, hin: Vector2, jetzt: float, w: float, ms: int) -> Array:
	var aus := [[ms, von]]
	var ist := von
	while (von + hin - ist).length() > 0.03 and aus.size() < 330:
		var teil := NORMAL * jetzt / w * exp(rng.randfn(0.0, 0.07))
		if rng.randf() < 0.1:
			teil *= [0.4, 2.2][rng.randi() % 2]   # Ausreißer
		if aus.size() > 1:
			teil = clampf(teil, 0.1, 1.2)   # beim Nachbessern passt er auf
		var weg := (von + hin - ist) * teil
		for i in 22:
			aus.append([aus[-1][0] + 16, ist + weg * smoothstep(0.0, 1.0, minf(1.0, i / 15.0)) + Vector2(rng.randfn(0.0, 0.0006), 0)])
		ist += weg
	return aus


func selbsttest() -> Array:
	var f := []
	for x in [[0, 100.0, 0.873], [0, 200.0, 3.574], [1, 1.0, 0.128], [2, 0.4, 0.163]]:
		if absf(umrechnen(x[0], x[1]) - x[2]) > 0.002:
			f.append("mausprobe: %s mit %s gibt %.3f" % [SPIELE[x[0]], x[1], umrechnen(x[0], x[1])])
	if absf(umrechnen(1, 7.0) - umrechnen(2, 2.2)) > 0.001 or not is_nan(wunsch(1.0, schwung([], Vector2.ONE))) or absf(median([9.0, 1.0, 2.0, 3.0]) - 2.5) > 0.001:
		f.append("mausprobe: Grundrechnung")
	if main.mobile:
		return f
	# der ganze Ablauf mit eigener Uhr: von 0,4 und von 2,5 aus zum Wunsch-Tempo
	var lp = main.local_player
	var war := [float(main.cfg.sens), lp.yaw, lp.pitch, lp.pivot.rotation, main.cfg.get("maus_tipp", false)]
	var rng := RandomNumberGenerator.new()
	pruef = true
	for von in [0.4, 2.5]:
		for w in [0.5, 1.0, 1.8]:
			for saat in 4:
				rng.seed = saat + 11
				main.cfg.sens = von
				start()
				if not an:  # die Prüffigur steht irgendwo im Camp: dann eben ein Kreis auf freiem Feld
					f.append("mausprobe: kein Platz")
					break
				var ms := 1000
				var n := 0
				while an and n < 40:
					n += 1
					schritt(ms)
					if weiter_ms > 0:
						ms = weiter_ms
						schritt(ms)
					for s in _spieler(rng, _blick(), _hin(), tempo, w, ms + 16):
						ms = s[0]
						_schau(s[1])
						schritt(ms)
					schuss(ms)
				if an or absf(ergebnis / w - 1.0) > 0.1 or float(main.cfg.sens) != von or ms > 41000:
					f.append("mausprobe: von %.1f nach %.1f kam %.2f, %d ms, Tempo danach %.2f" % [von, w, ergebnis, ms, main.cfg.sens])
					ende()
	start()
	raus()
	pruef = false
	if an or fk.feld.wer != null or taste() != "":
		f.append("mausprobe: lässt nicht los")
	main.cfg.sens = war[0]
	main.cfg["maus_tipp"] = war[4]
	_schau(Vector2(war[1], war[2]))
	lp.pivot.rotation = war[3]
	return f


func _schau(b: Vector2) -> void:
	var lp = main.local_player
	lp.yaw = b.x
	lp.pitch = b.y
	lp.pivot.rotation = Vector3(b.y, b.x, 0)


## --mausprobetest (mit Bildschirm): echte Maus-Ereignisse vom gefangenen Zeiger bis zum gespeicherten Tempo, dazu Esc und ein Fenster mittendrin
func bauen() -> void:
	if "--mausprobetest" in OS.get_cmdline_user_args():
		_test()


func _warte(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _test() -> void:
	await _warte(20.0)
	get_viewport().disable_3d = true   # ohne Grafikkarte sonst nur ein paar Bilder pro Sekunde
	main.cfg.tut = 99
	var lp = main.local_player
	lp.position = main.CENTER + Vector3(6, 0.3, 14)
	main.open_overlay("einstellungen")
	main.open_overlay("")
	await _warte(2.0)
	var gut := func(was: String, ok: bool): print("MAUSPROBE ", "OK " if ok else "FAIL ", was)
	const PASST := 1.0
	main.cfg.sens = 2.5
	start()
	gut.call("läuft, Zeiger gefangen", an and main.steuert())
	var t0 := Time.get_ticks_msec()
	var erst_ms := 0
	while an and Time.get_ticks_msec() - t0 < 60000:
		await get_tree().process_frame
		if not an or ab == 0 or weiter_ms > 0:
			continue
		var weg := -_hin() / (JE_PUNKT * (PASST if erst_ms != ziel_ms else tempo)) * NORMAL   # nur der erste Schwung ist blind
		erst_ms = ziel_ms
		if _hin().length() < 0.05:
			_klick()
			await _warte(0.1)
			continue
		var war := 0.0
		var a := Time.get_ticks_msec()
		while an and war < 1.0:
			await get_tree().process_frame
			var u := smoothstep(0.0, 1.0, minf(1.0, (Time.get_ticks_msec() - a) / 260.0))
			var e := InputEventMouseMotion.new()
			e.relative = weg * (u - war)
			e.screen_relative = e.relative
			Input.parse_input_event(e)
			war = u
		await _warte(0.12)
	gut.call("Ergebnis %.2f, soll 1,00, nach %.1f s, Bilder/s %d" % [ergebnis, (Time.get_ticks_msec() - t0) / 1000.0, Engine.get_frames_per_second()], absf(ergebnis - PASST) < 0.1)
	gut.call("Fenster offen, Zeiger frei, altes Tempo %.2f gilt noch" % main.cfg.sens, main.overlay_kind == "fk_MausProbe" and not main.steuert() and main.cfg.sens == 2.5)
	main.open_overlay("")
	start()
	await _warte(1.0)
	var esc := InputEventKey.new()
	esc.physical_keycode = KEY_ESCAPE
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	Input.parse_input_event(esc)
	await _warte(0.5)
	gut.call("Esc: Schluss, Zeiger gefangen, Tempo wie vorher", not an and main.steuert() and main.overlay_kind == "" and main.cfg.sens == 2.5 and fk.feld.wer == null)
	start()
	await _warte(1.0)
	main.open_overlay("inventar")
	await _warte(0.5)
	gut.call("Fenster mittendrin: Schluss, Zeiger frei", not an and not main.steuert() and main.overlay_kind == "inventar" and main.cfg.sens == 2.5)
	main.open_overlay("")
	start()
	await _warte(0.5)
	_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	gut.call("anderes Fenster vorne: Schluss", not an and main.cfg.sens == 2.5)
	main.open_overlay("fk_" + str(name))
	main._set_cfg("sens", ergebnis)
	main.open_overlay("")
	gut.call("danach steuert man wieder", main.steuert() and lp._playing())
	print("MAUSPROBE ENDE")
	get_tree().quit()


func _klick() -> void:
	for d in [true, false]:
		var k := InputEventMouseButton.new()
		k.button_index = MOUSE_BUTTON_LEFT
		k.pressed = d
		Input.parse_input_event(k)


## --spass=mausprobe
func posen() -> void:
	var bild := func(teil: String):
		main.ui_root.visible = true
		ende()
		pruef = true
		main._pose(main.CENTER + Vector3(6, 0.3, 14), main.CENTER, 0.0)
		await get_tree().create_timer(1.0).timeout
		start()
		schritt(1000)
		if teil != "dreh" and an:
			_weg_damit()
			dreh = false
			nr = 2 if teil == "ziel" else 4
			_naechste(2000)
			spruch.text = SPRUCH.kurz[2] if teil == "ziel" else SPRUCH.weit[0]
		print("MAUSPROBE Bild ", teil, " an ", an, " Plätze ", plaetze.size())
		if an:
			_schau(_blick() + _hin() * (1.0 if teil == "dreh" else 0.55))
		await get_tree().create_timer(0.8).timeout
	for t in ["dreh", "ziel", "ziel2"]:
		main.shot_posen.append(["maus_" + t, bild.bind(t)])
	main.shot_posen.append(["maus_ergebnis", func():
		ende()
		ergebnis = 0.83
		alt = 1.0
		main.open_overlay("fk_" + str(name))
		await get_tree().create_timer(1.0).timeout])
	main.shot_posen.append(["maus_einstellungen", func():
		main.einst_tab = 2
		main.open_overlay("einstellungen")
		await get_tree().create_timer(1.0).timeout])
