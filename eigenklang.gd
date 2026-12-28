extends Node
## Update 187 (Adrian: "vielleicht eigene Sounds machen für alles"): der eigene Klang des Spiels.
## - laden(): alle gebackenen Klänge (klaenge/, errechnet von art/klang/geraeusche.py) nach main.sfx. Mehrere Varianten = nie zweimal dieselbe.
## - Erkennungsmelodie "Hin und her" (art/klang/thema.py): Startmenü, Abspann, große Momente, kurz bei einer neuen Zone.
## - Dauer-Klänge an Orten: Feuer, Wasserrad, Wasserfall, Bach, Bienen, Sägewerk. dauer() meldet eine Stelle an, es klingt immer nur die nächste.
## - Regen, solange es regnet.
## Alles nur bei diesem Spieler, kein Netz. Lautstärke: Geräusche-Regler, die Melodie hängt am Musik-Regler. Das Urteil aus klangliste.gd gilt auch hier.

const LISTE := preload("res://klaenge/liste.gd").LISTE
const THEMA := {"thema": -12.0, "thema_gross": -9.0, "thema_kurz": -9.0}
const REFRAIN := 17.14       # Sekunde im Lied, an der der Refrain anfängt
const GROSS_PAUSE := 90.0    # so lange gibt es danach nur die kleine Fanfare
const HOER := 38.0           # so weit trägt ein Dauer-Klang
const TAKT := 0.4

var main: Node
var pl: AudioStreamPlayer
var pl_name := ""
var weg := false             # Melodie blendet gerade aus
var bis := INF
var pause := 0.0
var quellen := {}            # Klang -> [[Knoten oder null, Versatz, dB, Bedingung], ...]
var stellen := {}            # Klang -> {pl, ziel}
var regen: AudioStreamPlayer
var regnet := false
var t := 0.0
var headless := DisplayServer.get_name() == "headless"


static func laden(m: Node) -> void:
	if DisplayServer.get_name() == "headless":
		return
	for k: String in LISTE:
		var alle := []
		for i in int(LISTE[k]):
			alle.append(load("res://klaenge/%s_%d.ogg" % [k, i]))
		if k.begins_with("l_"):
			alle[0].loop = true
		if alle.size() == 1:
			m.sfx[k] = alle[0]
			continue
		var zufall := AudioStreamRandomizer.new()
		zufall.playback_mode = AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS
		for st in alle:
			zufall.add_stream(-1, st)
		m.sfx[k] = zufall
	for k: String in THEMA:
		m.sfx[k] = load("res://klaenge/%s.ogg" % k)


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--klangdump="):
			_dump(a.trim_prefix("--klangdump="))
	if headless:
		return
	pl = AudioStreamPlayer.new()
	pl.bus = preload("res://jukebox.gd").band_bus()
	add_child(pl)
	regen = AudioStreamPlayer.new()
	regen.volume_db = -60.0
	regen.stream = main.sfx["l_regen"]
	add_child(regen)


# ---------------------------------------------------------------- Erkennungsmelodie

func _spiele(k: String, ab := 0.0, dauer_s := INF) -> void:
	pl.stream = main.sfx[k]
	pl.stream.loop = k == "thema"
	pl.volume_db = THEMA[k] + main.KLANGLISTE.db(main, k)
	pl_name = k
	weg = false
	bis = dauer_s
	pl.play(ab)


func _stumm() -> bool:
	return headless or float(main.cfg.musik) <= 0.0 or main.KLANGLISTE.db(main, "thema") <= main.KLANGLISTE.STUMM


## Ein großer Moment (main.play_fanfare). Spielt gerade die Band oder war eben erst einer, reicht die kleine Fanfare.
func gross() -> void:
	if headless or pl_name == "thema" and pl.playing:
		return
	if _stumm() or pause > 0.0 or pl.playing or main.hg.ton._musik_nah():
		main.play_sfx("fanfare", null, 2.0)
		return
	pause = GROSS_PAUSE
	_spiele("thema_gross")


## Eine neue Zone geht auf
func zone() -> void:
	if _stumm():
		main.play_sfx("fanfare", null, 3.0)
	else:
		_spiele("thema_kurz")


## Der Mega-Baum ist gefallen: Endflug und Abspann mit dem ganzen Refrain, dann einmal durch
func abspann() -> void:
	if not _stumm():
		_spiele("thema", REFRAIN, 52.0)


func _melodie(delta: float) -> void:
	pause -= delta
	if not main.in_game and pl_name == "" and not _stumm() and Engine.get_process_frames() > 30:
		_spiele("thema")  # Startmenü
		pl.volume_db -= 4.0
	if not pl.playing:
		return
	bis -= delta
	if pl_name == "thema" and main.in_game and bis == INF or bis <= 0.0:
		weg = true
	if weg:
		pl.volume_db -= delta * 14.0
		if pl.volume_db < -50.0:
			pl.stop()


# ---------------------------------------------------------------- Dauer-Klänge an Orten

## Eine Stelle anmelden, die immer klingt. n = null: versatz ist ein fester Platz in der Welt. an: klingt nur, solange das stimmt.
func dauer(k: String, n: Node3D, versatz := Vector3.ZERO, db := 0.0, an := Callable()) -> void:
	if not headless:
		quellen.get_or_add(k, []).append([n, versatz, db, an, n != null])


func _naechste(k: String, ohr: Vector3) -> Array:
	var best := []
	var bd := HOER
	for i in range(quellen[k].size() - 1, -1, -1):
		var q: Array = quellen[k][i]
		if q[4] and not is_instance_valid(q[0]):
			quellen[k].remove_at(i)
			continue
		if q[4] and not (q[0].is_inside_tree() and q[0].is_visible_in_tree()) or q[3].is_valid() and not q[3].call():
			continue
		var o: Vector3 = q[0].global_transform * q[1] if q[4] else q[1]
		if o.distance_to(ohr) < bd:
			bd = o.distance_to(ohr)
			best = [o, q[2]]
	return best


func _orte() -> void:
	var laut: float = main.klang_regler("l_")
	var ohr: Vector3 = main.local_player.global_position
	for k: String in quellen:
		var q := _naechste(k, ohr) if main.in_game and laut > 0.0 else []
		if not stellen.has(k):
			if q.is_empty():
				continue
			var p := AudioStreamPlayer3D.new()
			p.stream = main.sfx[k]
			p.unit_size = 5.0
			p.max_distance = HOER
			p.volume_db = -50.0
			add_child(p)
			stellen[k] = {"pl": p, "ziel": -60.0}
		var s: Dictionary = stellen[k]
		s.ziel = -60.0
		if not q.is_empty():
			if not s.pl.playing:
				s.pl.play(randf() * 3.0)
			s.pl.global_position = q[0]
			s.ziel = q[1] + linear_to_db(laut) + main.KLANGLISTE.db(main, k)
	regnet = main.in_game and main.unwetter.nass() > 0.0


func _process(delta: float) -> void:
	if headless:
		return
	_melodie(delta)
	if main.local_player == null or not is_instance_valid(main.local_player):
		return
	t -= delta
	if t <= 0.0:
		t = TAKT
		_orte()
	for k in stellen:
		var s: Dictionary = stellen[k]
		s.pl.volume_db = move_toward(s.pl.volume_db, s.ziel, delta * 40.0)
		if s.pl.volume_db <= -55.0:
			s.pl.stop()
	var ziel: float = lerpf(-24.0, -8.0, main.unwetter.nass()) + linear_to_db(maxf(0.001, main.klang_regler("l_regen"))) + main.KLANGLISTE.db(main, "l_regen") if regnet else -60.0
	if regnet and not regen.playing:
		regen.play()
	regen.volume_db = move_toward(regen.volume_db, ziel, delta * 14.0)
	if regen.volume_db <= -59.0:
		regen.stop()


# ---------------------------------------------------------------- Prüfen

## --klangdump=ORDNER: was im Spiel noch selbst rechnet, als Datei zum Nachmessen (art/klang/messen.py), dann Schluss
func _dump(ordner: String) -> void:
	await get_tree().create_timer(25.0).timeout
	DirAccess.make_dir_recursive_absolute(ordner)
	var n := 0
	for k in main.sfx:
		var st: AudioStream = main.sfx[k]
		if st is AudioStreamWAV:
			st.save_to_wav(ordner.path_join(k + ".wav"))
			n += 1
	print("KLANGDUMP %d von %d, Melodie \"%s\" %s %.1f dB bei %.1f s, Orte %s, Quellen %s" % [n, main.sfx.size(), pl_name, pl.playing, pl.volume_db, pl.get_playback_position(), stellen.keys(), quellen.keys()])
	get_tree().quit()


## Klänge gibt es alle als Datei, jeder Name im Spiel ist bekannt, die Lieder reichen für die ganze Band
static func selbsttest(main: Node) -> Array:
	var f := []
	for k: String in LISTE:
		for i in int(LISTE[k]):
			if not ResourceLoader.exists("res://klaenge/%s_%d.ogg" % [k, i]):
				f.append("klang fehlt %s_%d" % [k, i])
		if not main.KLANGLISTE.NAMEN.has(main.KLANGLISTE.stamm(k)):
			f.append("klang ohne Namen " + k)
	for k: String in THEMA:
		if not ResourceLoader.exists("res://klaenge/%s.ogg" % k):
			f.append("thema fehlt " + k)
	var lieder: Array = main.juke.SONGS
	if lieder.size() < 9:
		f.append("zu wenig Lieder")
	for s in lieder:
		if main.juke.text_notes(s.n, s.bpm).size() < 900:
			f.append("Lied zu dünn: " + str(s.t))
	return f
