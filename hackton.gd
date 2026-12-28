extends Node
## Überarbeitung C: Klang rund ums Hacken (Klänge selbst: hackklang.gd, im Hintergrund erzeugt).
## Zwei Schichten je Hieb (Axt-Klasse + Holzart), Kettensäge als Dauerton, Umgebung je Zone mit weichen Übergängen.
## Alles vom Hacken läuft über den Bus "Hacken" (Kompressor + Begrenzer), der Master hat auch einen Begrenzer.

const KL := preload("res://hackklang.gd")
const BUS := "Hacken"

var main: Node
var wald: Node               # Update 217: Waldmusik (waldmusik.gd)


func _ready() -> void:
	_bus()
	wald = preload("res://waldmusik.gd").new()
	wald.main = main
	add_child(wald)
	aufgabe = WorkerThreadPool.add_task(_klaenge_rechnen)
	for i in 2:
		bett_pl.append(_leise())
		pad_pl.append(_leise())


func _process(delta: float) -> void:
	_klaenge_holen()
	_saegen(delta)


func _exit_tree() -> void:
	for a in [aufgabe, bett_aufgabe]:
		if a >= 0:
			WorkerThreadPool.wait_for_task_completion(a)


# ================================================================ Klang

var aufgabe := -1
var fertig := {}
var lagen := {}             # zuletzt gespielte Variante je Holzart: nie zweimal dieselbe


func _bus() -> void:
	if AudioServer.get_bus_index(BUS) < 0:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, BUS)
		AudioServer.set_bus_send(i, "Master")
		var comp := AudioEffectCompressor.new()  # vier Leute hacken: lauter wird es nur wenig
		comp.threshold = -15.0
		comp.ratio = 3.5
		comp.attack_us = 4000.0  # Anschlag kommt durch
		comp.release_ms = 140.0
		comp.gain = 2.0
		AudioServer.add_bus_effect(i, comp)
		var lim := AudioEffectHardLimiter.new()
		lim.ceiling_db = -2.0
		AudioServer.add_bus_effect(i, lim)
	if AudioServer.get_bus_effect_count(0) == 0:  # alles zusammen übersteuert nie
		var l0 := AudioEffectHardLimiter.new()
		l0.ceiling_db = -1.0
		AudioServer.add_bus_effect(0, l0)


func _klaenge_rechnen() -> void:
	fertig = _wavs(KL.alle(22050))


func _wavs(d: Dictionary) -> Dictionary:
	var o := {}
	for k in d:
		var w: AudioStreamWAV = main._wav(d[k][0], d[k][1])
		if d[k][2]:
			w.loop_mode = AudioStreamWAV.LOOP_FORWARD
			w.loop_end = d[k][0].size()
		o[k] = w
	return o


func _klaenge_holen() -> void:
	if aufgabe < 0 or not WorkerThreadPool.is_task_completed(aufgabe):
		return
	WorkerThreadPool.wait_for_task_completion(aufgabe)
	aufgabe = -1
	main.sfx.merge(fertig, true)
	fertig = {}


func spiel(name: String, pos: Vector3, vol: float, ton: float) -> void:
	main.play_sfx(name, pos, vol, ton, false, BUS)


## Axt-Klasse aus der Werkzeug-Stufe, Art der eigenen Axt (Beil hell, Spalter tief) über die Tonhöhe
const KLASSE := [0, 1, 2, 3, 4, 5, 6, 1, 1, 1, 1, 1, 1, 1, 7]


func saege_in_hand() -> bool:
	return main.saege_hand(main._pname(main._my_id()))


## perfekt: wievielter Schlag im Takt hintereinander, kombo: wievielter kritische. Ab eins klingt der ganze Baum (pf_<Holzart>, Update 217)
func hieb(pos: Vector3, crit: bool, wer: Node, baum: int, vol: float, perfekt := 0, kombo := 0) -> void:
	var hoehe: float = 1.0 if baum < 0 else main.hg._dick_ton(baum) * KL.TON_VON[clampi(main.t_zone[baum], 0, KL.TON_VON.size() - 1)]
	var art: int = main.hg._holzart(baum)
	if not saege_in_hand():
		var a: Dictionary = main.beute.axt(wer.player_name) if wer and main.beute else {}
		var leicht: float = float(main.beute.art(a).cd) if not a.is_empty() else 1.0  # 0.85 Beil, 1.25 Spalter
		var v := (int(lagen.get(art, 0)) + randi_range(1, KL.VARIANTEN - 1)) % KL.VARIANTEN
		lagen[art] = v
		spiel("hk_holz_%d_%d" % [art, v], pos, vol - 3.0 + randf_range(-1.2, 0.6), hoehe / lerpf(1.0, leicht, 0.6))
		spiel("hk_axt_%d" % KLASSE[main.tool_tier()], pos, vol - 6.0 + randf_range(-1.5, 0.5), 1.0 / leicht)
	if crit:
		spiel("hk_kern", pos, vol - 8.0, hoehe)
	if crit or perfekt > 0:
		print("X217 pf ", art, " ", main.sfx.has("pf_%d" % art), " ", perfekt, " ", kombo)
		spiel("pf_%d" % art, pos, vol + (0.0 if crit else -5.0), hoehe * leiter(art, maxi(perfekt, kombo)))


## Mit jedem Treffer in Folge geht es eine Stufe hoch. Tiefes und dumpfes Holz steigt nur ein wenig, sonst wäre es nicht mehr tief
const DUMPF := [2, 3, 5, 6, 7, 11]


func leiter(art: int, n: int) -> float:
	return pow(main.COIN_SCALE[clampi(n - 1, 0, main.COIN_SCALE.size() - 1)], 0.4 if art in DUMPF else 1.0)


## Kettensäge: ein laufender Motor je Spieler statt 16 Einzelschlägen pro Sekunde
var saege_pl := {}          # Spieler-Knoten-Id -> AudioStreamPlayer3D


func _saegen(delta: float) -> void:
	if not main.in_game or not main.sfx.has("hk_saege"):
		return
	var an := saege_in_hand()
	if not an and saege_pl.is_empty():
		return
	for p in main.players_node.get_children():
		var id: int = p.get_instance_id()
		var pl: AudioStreamPlayer3D = saege_pl.get(id)
		if pl == null:
			if not (an and p.chopping):
				continue
			for alt in saege_pl.keys():
				if not is_instance_valid(saege_pl[alt]):
					saege_pl.erase(alt)
			pl = AudioStreamPlayer3D.new()
			pl.stream = main.sfx["hk_saege"]
			pl.bus = BUS
			pl.unit_size = 7.0
			pl.max_db = 0.0
			pl.max_distance = 70.0
			pl.attenuation_filter_cutoff_hz = 3500.0
			pl.volume_db = -50.0
			pl.position.y = 1.1
			p.add_child(pl)
			saege_pl[id] = pl
		var laeuft: bool = an and p.chopping and float(main.cfg.sfx) > 0.0 and main.KLANGLISTE.db(main, "hk_saege") > main.KLANGLISTE.STUMM
		if laeuft and not pl.playing:
			pl.play(randf())
		if not pl.playing:
			continue
		var last: bool = p.im_holz()
		var laut: float = (-11.0 if last else -15.0) + linear_to_db(maxf(0.001, float(main.cfg.sfx) / 100.0)) + main.KLANGLISTE.db(main, "hk_saege")
		pl.volume_db = move_toward(pl.volume_db, laut if laeuft else -50.0, delta * (260.0 if laeuft else 130.0))
		var dreh: float = (0.9 if last else 1.2) + 0.05 * (main.tool_tier() - 7) + sin(Time.get_ticks_msec() * 0.011 + id % 7) * 0.02
		pl.pitch_scale = lerpf(pl.pitch_scale, dreh if laeuft else 0.6, minf(1.0, delta * 7.0))
		if not laeuft and pl.volume_db <= -49.0:
			pl.stop()


# ================================================================ Umgebung je Zone, weiche Übergänge

const BETT := ["", "blaetter", "blaetter", "wasser", "blaetter", "blaetter", "blaetter", "wind", "blaetter", "wind", "wasser", "blaetter", "wind",
	"wind", "blaetter", "wasser", "glut", "wind", "wind", "wasser", "wind", "blaetter", "blaetter", "wind", "wind", "wind", "blaetter", "wind", "wind"]
var stille_t := 0.0
var bett_pl: Array[AudioStreamPlayer] = []
var bett_an := 0
var bett_art := ""
var betten := {}
var bett_aufgabe := -1
var bett_fertig: AudioStreamWAV
var bett_will := ""
var pad_pl: Array[AudioStreamPlayer] = []
var pad_an := 0
var pad_art := ""


func _leise() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.volume_db = -60.0
	main.add_child(p)
	return p


## jeden Schritt aus zonen._klang. akkord = Klang-Teppich der Zone (leer = keiner), teppich_vol linear.
func umgebung(delta: float, z: int, in_hoehle: bool, akkord: Array, teppich_vol: float) -> void:
	if bett_pl.is_empty():
		return
	var laut: float = main.klang_regler("bett_")
	var art: String = "wind" if in_hoehle else ("nacht" if main.is_night() and z != 16 else ("blaetter" if z == 0 else BETT[clampi(z, 0, BETT.size() - 1)]))
	if art != bett_art and betten.has(art):
		bett_art = art
		bett_an = 1 - bett_an
		bett_pl[bett_an].stream = betten[art]
		bett_pl[bett_an].play(randf() * 5.0)
	var teppich := "pad_%d" % z if not akkord.is_empty() else ""
	if teppich != "" and teppich != pad_art and betten.has(teppich):
		pad_art = teppich
		pad_an = 1 - pad_an
		pad_pl[pad_an].stream = betten[teppich]
		pad_pl[pad_an].play()
	if bett_aufgabe < 0:  # was noch fehlt, rechnet im Hintergrund (ruckelt nicht beim Betreten)
		if not betten.has(art):
			bett_will = art
			bett_aufgabe = WorkerThreadPool.add_task(func(): bett_fertig = _wavs({"b": KL.bett(bett_will)}).b)
		elif teppich != "" and not betten.has(teppich):
			bett_will = teppich
			var noten := akkord.duplicate()  # feste Listen (STIMMUNG) sind in Godot 4.4 nicht fadensicher
			bett_aufgabe = WorkerThreadPool.add_task(func(): bett_fertig = main.zonen._pad(noten))
	elif WorkerThreadPool.is_task_completed(bett_aufgabe):
		WorkerThreadPool.wait_for_task_completion(bett_aufgabe)
		bett_aufgabe = -1
		betten[bett_will] = bett_fertig
	var nah := _musik_nah()
	wald.schritt(delta, nah or z == 0 or stille_t > 0.0 or main.film.an or main.draussen.wald.lied_pl.playing or main.eigenklang.pl.playing or main.funktionen.bandheld.spiele)
	var leiser := 0.0 if wald.an() else (0.35 if nah else 1.0)
	if stille_t > 0.0:  # Update 158: der Wald hält den Atem an, bevor ein dicker Baum kippt
		stille_t -= delta
		for pl in bett_pl + pad_pl:
			pl.volume_db = minf(pl.volume_db, -46.0)
		return
	_blende(bett_pl, bett_an, 0.075 * laut * (0.6 if leiser < 1.0 else 1.0) * db_to_linear(main.KLANGLISTE.db(main, "bett_" + bett_art)), delta)
	_blende(pad_pl, pad_an, teppich_vol * leiser, delta)


## einer kommt, der andere geht (gut 2 Sekunden), beide laufen dabei weiter
func _blende(pl: Array[AudioStreamPlayer], an: int, ziel: float, delta: float) -> void:
	for i in 2:
		if not pl[i].playing:
			continue
		var v := move_toward(db_to_linear(pl[i].volume_db), ziel if i == an else 0.0, delta * 0.055)
		pl[i].volume_db = linear_to_db(maxf(0.0005, v))
		if i != an and v <= 0.0006:
			pl[i].stop()


## Band, Radio oder ein Musikant spielt in der Nähe: dann macht der Klang-Teppich Platz (sonst zwei Tonarten übereinander)
func _musik_nah() -> bool:
	var pp: Vector3 = main.local_player.global_position
	if main._band_near() and main.juke and (main.juke.playing or main.juke.radio_file != ""):
		return true
	if main.funktionen != null and main.funktionen.gitarre.spielt_nah(pp, 45.0):
		return true
	return main.funktionen != null and main.funktionen.musikanten != null and main.funktionen.musikanten.spielt_nah(pp)
