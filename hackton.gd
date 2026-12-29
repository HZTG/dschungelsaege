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
	for k: String in fertig.keys():  # Runde 214: "chop~0", "chop~1" ... -> ein Zufalls-Klang "chop", nie zweimal dieselbe Aufnahme
		if "~" in k:
			var name_ := k.get_slice("~", 0)
			if not fertig.has(name_):
				fertig[name_] = AudioStreamRandomizer.new()
				fertig[name_].playback_mode = AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS
			fertig[name_].add_stream(-1, fertig[k])
			fertig.erase(k)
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
		if int(a.get("m", 0)) >= main.beute.verrueckt.AB:
			main.beute.verrueckt.hieb(int(a.m), pos, wer)  # Runde 216
		spiel("hk_axt_%d" % KLASSE[main.tool_tier()], pos, vol - 6.0 + randf_range(-1.5, 0.5), 1.0 / leicht)
	if crit:
		spiel("hk_kern", pos, vol - 8.0, hoehe)
	if crit or perfekt > 0:
		spiel("pf_%d" % art, pos, vol + (0.0 if crit else -5.0), hoehe * leiter(art, maxi(perfekt, kombo)))


## Mit jedem Treffer in Folge geht es eine Stufe hoch. Tiefes und dumpfes Holz steigt nur ein wenig, sonst wäre es nicht mehr tief
const DUMPF := [2, 3, 5, 6, 7, 11]


func leiter(art: int, n: int) -> float:
	return pow(main.COIN_SCALE[clampi(n - 1, 0, main.COIN_SCALE.size() - 1)], 0.4 if art in DUMPF else 1.0)


## Kettensäge (Runde 214, "Wild und laut"): Seil ziehen, anspringen, dann drei Dauerklänge, die ineinander übergehen:
## Leerlauf blubbert leise weiter, in der Luft gibt sie Gas, im Holz geht die Drehzahl erst runter, dann heult sie dagegen an.
## Bleibt sie eine Weile unbenutzt, stottert sie aus. Das Rütteln in Bild und Händen (player.gd ratter) kommt aus derselben Drehzahl.
const SAEGE := ["l_saege_leer", "l_saege_voll", "l_saege_holz"]
const SAEGE_AUS := 12.0      # s ohne Sägen, dann geht der Motor aus
const SAEGE_AN := 0.62       # s: so lange dauert das Anlassen (steckt in saege_an_*.ogg)
var saegen := {}             # Spieler-Knoten-Id -> {pl: [3 Spieler], an, ruhe: s ohne Sägen, hoch: s seit dem Anlassen, holz: s im Holz}


## Lautstärke der drei Dauerklänge in dB
static func saege_laut(an: bool, saegt: bool, holz: bool, ruhe: float) -> Array:
	return [-24.0 - ruhe * 0.6 if an and not saegt else -60.0, -15.0 if an and saegt and not holz else -60.0, -11.0 if an and saegt and holz else -60.0]


## Drehzahl im Holz: sackt beim Reinbeißen ab und zieht dann hoch
static func saege_dreh(holz_s: float) -> float:
	return 0.80 + 0.30 * smoothstep(0.05, 0.9, holz_s)


func _saegen(delta: float) -> void:
	if not main.in_game or not main.sfx.has(SAEGE[0]) or main.tool_tier() < 7 and saegen.is_empty():
		return
	for p in main.players_node.get_children():
		var id: int = p.get_instance_id()
		var hat: bool = main.saege_hand(p.player_name)
		if not saegen.has(id):
			if not (hat and p.chopping):
				continue
			for alt in saegen.keys():
				if not is_instance_valid(saegen[alt].pl[0]):
					saegen.erase(alt)
			saegen[id] = {"pl": SAEGE.map(_saege_neu.bind(p)), "an": false, "ruhe": 0.0, "hoch": 0.0, "holz": 0.0}
		_saege_schritt(p, saegen[id], hat, delta)


func _saege_neu(k: String, p: Node3D) -> AudioStreamPlayer3D:
	var pl := AudioStreamPlayer3D.new()
	pl.stream = main.sfx[k]
	pl.bus = BUS
	pl.unit_size = 7.0
	pl.max_db = 0.0
	pl.max_distance = 70.0
	pl.attenuation_filter_cutoff_hz = 5000.0
	pl.volume_db = -60.0
	pl.position.y = 1.1
	p.add_child(pl)
	return pl


func _saege_schritt(p: Node3D, z: Dictionary, hat: bool, delta: float) -> void:
	var saegt: bool = hat and p.chopping
	var holz: bool = saegt and p.im_holz()
	z.ruhe = 0.0 if saegt else z.ruhe + delta
	z.hoch += delta
	if saegt and not z.an:
		z.an = true
		z.hoch = 0.0
		spiel("saege_an", p.global_position + Vector3(0, 1.1, 0), -5.0, 1.0)
	elif z.an and (not hat or z.ruhe > SAEGE_AUS):
		z.an = false
		if hat:
			spiel("saege_stotter", p.global_position + Vector3(0, 1.1, 0), -14.0, 0.9)
	z.holz = z.holz + delta if holz else maxf(0.0, z.holz - delta * 3.0)
	var laeuft: bool = z.an and z.hoch > SAEGE_AN
	var ziel := saege_laut(laeuft, saegt, holz, z.ruhe)
	var regler := linear_to_db(maxf(0.001, float(main.cfg.sfx) / 100.0))
	var zittern := sin(Time.get_ticks_msec() * 0.011 + p.get_instance_id() % 7) * 0.02
	var stufe: float = 0.04 * (main.tool_tier() - 7)
	var dreh := [1.0 + zittern, 1.0 + stufe + 0.16 * clampf(z.holz, 0.0, 1.0) + zittern, saege_dreh(z.holz) + stufe + zittern]  # aus dem Holz heraus jault sie kurz hoch
	for i in 3:
		var pl: AudioStreamPlayer3D = z.pl[i]
		var laut: float = ziel[i] + regler + main.KLANGLISTE.db(main, SAEGE[i]) if ziel[i] > -60.0 else -60.0
		if laut <= -59.0 and not pl.playing:
			continue
		if not pl.playing:
			pl.play(randf())
		pl.volume_db = move_toward(pl.volume_db, laut, delta * (300.0 if laut > pl.volume_db else 160.0))
		pl.pitch_scale = lerpf(pl.pitch_scale, dreh[i], minf(1.0, delta * 9.0))
		if laut <= -59.0 and pl.volume_db <= -55.0:
			pl.stop()
	p.ratter = move_toward(p.ratter, 0.0 if not z.an else (1.0 if holz else (0.45 if saegt else 0.16)), delta * 6.0)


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
	var stumm: bool = main.funktionen != null and main.funktionen.sondertag.an == "stumm"  # Runde 216: da spielt nur das Klavier
	var nah := _musik_nah() or stumm
	wald.schritt(delta, nah or z == 0 or stille_t > 0.0 or main.film.an or main.draussen.wald.lied_pl.playing or main.eigenklang.pl.playing or main.funktionen.bandheld.spiele)
	var leiser := 0.0 if wald.an() else (0.35 if nah else 1.0)
	if stille_t > 0.0 or stumm:  # Update 158: der Wald hält den Atem an, bevor ein dicker Baum kippt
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
	if main.funktionen != null and main.funktionen.gitarre.spielt_nah(pp, 45.0) or main.funktionen != null and main.funktionen.nachtparty.zu_hoeren():
		return true
	return main.funktionen != null and main.funktionen.musikanten != null and main.funktionen.musikanten.spielt_nah(pp)
