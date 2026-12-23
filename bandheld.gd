extends Node
## Update 184: Mit der Band spielen. Wer sich auf den Platz vor der Bühne stellt, sucht ein Instrument aus und bekommt eine Notenbahn aus Holz
## (bandbahn.gd). Die Noten kommen aus der echten Stimme dieses Musikers im laufenden Lied (bandnoten.gd). Treffer: die Stimme ist voll da,
## daneben: sie setzt kurz aus. Bis zu fünf Leute gleichzeitig, jeder mit eigenem Instrument.
## Der Host vergibt die Plätze (stand) und lässt Lieder spielen, solange jemand mitspielt. Was einer trifft, sagt er den anderen selbst (tat).
## Gemerkt: main.prog.bandheld {Lied: [[Name, Sterne, Punkte, Instrument], ...]}, die besten fünf je Lied (Holztafel an der Bühne).

const SATZ := preload("res://bandsatz.gd")
const BN := preload("res://bandnoten.gd")
const BAHN := preload("res://bandbahn.gd")
const ANZEIGE := preload("res://bandheld_bild.gd")
const PLATZ := AABB(Vector3(-0.8, 0, -0.3), Vector3(1.6, 2.6, 0.6))
## Musiker aus bandsatz.gd -> [Instrument, Bild, wer es sonst spielt]
const INSTR := {SATZ.FRITZ: ["Gitarre", "item_gitarre", "Fritz"], SATZ.RONNY: ["Bass", "mu_geige", "Ronny"], SATZ.BONGO: ["Trommeln", "mu_trommel", "Bongo"],
	SATZ.FINE: ["Marimba", "mu_trichter", "Fine"], SATZ.TIKI: ["Flöte", "mu_floete", "Tiki"]}
const SPUR := [0.0, 3.0, -3.0, 6.0, -6.0]   # Bahnen nebeneinander vor der Bühne
const NAH_X := -7.7                         # Spieler-Ende der Bahn, vom Feuer aus
const BAND_X := 5.7
const STEHT := Vector3(-1.3, 0, 0.2)        # Spieler neben seiner Bahn
const KAMERA := Vector3(0, 2.1, 1.35)
const BLICK := Vector3(0, 0.75, -2.6)
const TASTE := {KEY_D: 0, KEY_F: 1, KEY_J: 2, KEY_K: 3, KEY_1: 0, KEY_2: 1, KEY_3: 2, KEY_4: 3, KEY_LEFT: 0, KEY_DOWN: 1, KEY_UP: 2, KEY_RIGHT: 3}
const PAD := {JOY_BUTTON_X: 0, JOY_BUTTON_A: 1, JOY_BUTTON_B: 2, JOY_BUTTON_Y: 3, JOY_BUTTON_DPAD_LEFT: 0, JOY_BUTTON_DPAD_DOWN: 1, JOY_BUTTON_DPAD_UP: 2, JOY_BUTTON_DPAD_RIGHT: 3}
const VORLAUF := 2300       # so viel später fängt ein Lied an, wenn jemand an der Bahn steht (ms)
const PAUSE_S := 7.0        # zwischen zwei Liedern
const UEBEN_MAX := 60.0
const BESTE := 5
const MAX_LIEDER := 80
const TAFEL := Vector3(-3.7, 1.75, -0.5)
enum {PERFEKT, GUT, DANEBEN, HARZ, LOS}

var main: Node
var fk: Node
var node: Node3D = null      # kein eigener Platz im Camp: gehört zur Bühne
var headless := DisplayServer.get_name() == "headless"
var wer := {}                # Spieler-Nummer -> [Musiker, Spur, Stufe, ab ms]
var pkt := {}                # Spieler-Nummer -> [Punkte, Serie] im laufenden Lied
var bahnen := {}             # Spieler-Nummer -> {n: Bahn, l: Lauf, key: Lied, fertig}
var spiele := false          # ich stehe an einer Bahn
var aus_t := 0.0
var cam: Camera3D
var ebene: CanvasLayer
var anzeige: Control
var war_oben := false
var war_ego := false
var ueb: RefCounted = null   # Üben vor dem ersten Lied
var ueb_t := 0.0
var fest_bis := 0
var wahl := -1               # Lied im Fenster, -1 = was gerade läuft
var fenster := "platz"
var tafel: Node3D
var tafel_text: Label3D
var acc := 0.0
var zaehl_i := 0
var bild_t := -1.0           # nur für Bilder: Zeit steht
# Host
var pause_t := 0.0
var uebt := 0
var uebt_t := 0.0
var naechstes := -1
var gezaehlt := {}
var lied_da := ["", 0]


# ---------------------------------------------------------------- Lage

func bauen() -> void:
	main.juke.los_gehts.connect(_lied_beginnt)


func ort(spur: int) -> Transform3D:
	var a: Transform3D = main.dorf.anker_xf()
	var von := Vector3(NAH_X, 0, SPUR[spur])
	var r: Vector3 = a.basis * (Vector3(BAND_X, 0, 0) - von)
	var wo: Vector3 = a * von
	wo.y = main._ground_y(wo, main.FIRE_POS.y)
	return Transform3D(Basis(Vector3.UP, atan2(-r.x, -r.z)), wo)


## Steht dieser Punkt in einer besetzten Bahn oder ihrem Spieler im Bild? (Tänzer und Zuschauer machen dort Platz)
func im_weg(p: Vector3) -> bool:
	for s in bahnen:
		var o: Vector3 = (bahnen[s].n as Node3D).global_transform.affine_inverse() * p
		if absf(o.x) < 1.7 and o.z > -5.8 and o.z < 2.6:
			return true
	return false


## bandspiel.gd: 0 = der Musiker spielt selbst, 1 = ein Spieler trifft, 2 = ein Spieler hat danebengegriffen
func stimme(w: int) -> int:
	for s in wer:
		if wer[s][0] == w:
			var l: RefCounted = bahnen[s].l if bahnen.has(s) else null
			return 0 if l == null or l.noten.is_empty() else (1 if l.voll else 2)
	return 0


func serie() -> int:
	var b = bahnen.get(main._my_id())
	return b.l.serie if spiele and b and b.l else 0


func springt() -> bool:
	return Time.get_ticks_msec() < fest_bis


## Zeit im Lied, wie man es hört
func zeit() -> float:
	if bild_t >= 0.0:
		return bild_t
	return main.juke.jetzt() - AudioServer.get_output_latency() * 1000.0


## Zeit für die eigenen Finger: dazu, was der Takt-Test in den Einstellungen gemessen hat
func meine_zeit() -> float:
	return ueb_t if ueb else zeit() - (float(main.cfg.get("band_versatz", 0.0)) if bild_t < 0.0 else 0.0)


# ---------------------------------------------------------------- Lieder

func lieder() -> Array:
	var out := []
	for s in main.juke.SONGS:
		out.append(str(s.t))
	for l in fk.karaoke.LIEDER:
		out.append(str(l.t))
	return out


func _noten(i: int) -> PackedInt32Array:
	var n: int = main.juke.SONGS.size()
	return main.juke.text_notes(main.juke.SONGS[i].n, main.juke.SONGS[i].bpm) if i < n else fk.karaoke.als_lied(i - n)


## Ein Lied, das bald dran ist (main._start_next_song): spielt jemand mit, hat es mehr Strophen
func fuer_lied(n: PackedInt32Array) -> PackedInt32Array:
	return n if wer.is_empty() else BN.laenger(n)


## Bestimmt gerade jemand anderes, was gespielt wird?
func fremd() -> bool:
	return fk.konzert.phase != "" or fk.karaoke.phase != "" or fk.bandtour.unterwegs()


func _spiel_lied(i: int, s := 1) -> void:
	var l := lieder()
	if i < 0 or i >= l.size():
		i = randi() % l.size()
		if l[i] == lied_da[0]:
			i = (i + 1) % l.size()
	main.play_song_z.rpc(l[i], SATZ.packen(BN.laenger(_noten(i))), main._pname(s), 0)


func _lied_beginnt() -> void:
	pkt.clear()
	zaehl_i = 0
	if main.juke.auto:
		return
	lied_da = [main.juke.title, main.juke.start_ms]
	if main.juke.jetzt() < 1500:  # von vorn: alle spielen ganz mit
		for s in wer:
			wer[s][3] = 0
	if ueb:
		_ueben_aus()


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_platz(instr: int, stufe: int, lied: int, ueben: bool) -> void:
	if multiplayer.is_server():
		platz_geben(main._sender(), instr, stufe, lied, ueben)


func platz_geben(s: int, instr: int, stufe: int, lied: int, ueben: bool) -> bool:
	var p = main._player(s)
	if wer.has(s) or not INSTR.has(instr) or p == null or main._flat(p.global_position).distance_to(main._flat(main.dorf.spot_pos())) > 14.0:
		return false
	if main.band_pause():
		main._tell(s, "Die Band macht gerade Pause. Schlag auf Bongos Trommel, dann spielt sie wieder.")
		return false
	if wer.values().any(func(v): return v[0] == instr):
		main._tell(s, "Dieses Instrument spielt schon jemand. Nimm ein anderes.")
		return false
	var spur := -1
	for k in SPUR.size():
		if spur < 0 and not wer.values().any(func(v): return v[1] == k):
			spur = k
	if spur < 0:
		main._tell(s, "Vor der Bühne ist gerade alles voll.")
		return false
	var juke = main.juke
	var laeuft: bool = juke.playing and not juke.auto
	var frei: bool = wer.is_empty() and not fremd()
	var neu := wer.duplicate(true)
	var kurz: bool = laeuft and BN.laenger(juke.daten).size() != juke.daten.size()
	var von_vorn := frei and (lied >= 0 or not laeuft or kurz or ueben)
	neu[s] = [instr, spur, clampi(stufe, 0, BN.STUFEN - 1), maxi(0, juke.jetzt()) + 2500 if laeuft and not von_vorn else 0]
	var titel: String = juke.title if laeuft and lied < 0 else ""
	var daten: PackedInt32Array = juke.daten
	stand.rpc(neu)
	if not von_vorn:
		return true
	naechstes = lied
	if ueben:
		uebt = s
		uebt_t = 0.0
		if laeuft:
			main.stop_song.rpc()
		ueben_los.rpc_id(s)
	elif titel != "":  # dasselbe Lied noch einmal ganz, mit mehr Strophen
		main.play_song_z.rpc(titel, SATZ.packen(BN.laenger(daten)), main.song_by, 0)
	else:
		_spiel_lied(lied, s)
	return true


@rpc("any_peer", "call_local", "reliable")
func req_geuebt() -> void:
	if multiplayer.is_server() and uebt == main._sender():
		uebt = 0
		if not fremd() and not (main.juke.playing and not main.juke.auto):
			_spiel_lied(naechstes, main._sender())


@rpc("any_peer", "call_local", "reliable")
func req_weg() -> void:
	if multiplayer.is_server():
		weg(main._sender())


func weg(s: int) -> void:
	if not wer.has(s):
		return
	var neu := wer.duplicate(true)
	neu.erase(s)
	if uebt == s:
		uebt = 0
	stand.rpc(neu)
	if neu.is_empty() and not main.juke.playing:
		main._start_next_song()


@rpc("any_peer", "call_local", "reliable")
func req_stufe(st: int) -> void:
	var s: int = main._sender()
	if multiplayer.is_server() and wer.has(s):
		var neu := wer.duplicate(true)
		neu[s][2] = clampi(st, 0, BN.STUFEN - 1)
		stand.rpc(neu)


func _host(delta: float) -> void:
	if wer.is_empty():
		pause_t = 0.0
		return
	for s in wer.keys():
		if main._player(s) == null or main.band_pause():
			weg(s)
	if uebt != 0:
		uebt_t += delta
		if uebt_t < UEBEN_MAX:
			return
		uebt = 0
	if fremd() or main.juke.playing:
		pause_t = 0.0
		return
	pause_t += delta
	if pause_t > PAUSE_S:
		pause_t = 0.0
		if main.song_queue.is_empty():
			_spiel_lied(-1)
		else:
			main._start_next_song()


func fuer_neue(id: int) -> void:
	if not wer.is_empty():
		stand.rpc_id(id, wer)


@rpc("any_peer", "call_local", "reliable")
func req_ergebnis(treffer: int, n: int, beste: int, punkte: int, ganz: bool) -> void:
	var s: int = main._sender()
	if multiplayer.is_server() and wer.has(s) and gezaehlt.get(s, -1) != lied_da[1]:
		gezaehlt[s] = lied_da[1]
		ergebnis(s, str(lied_da[0]), wer[s][0], treffer, n, beste, punkte, ganz)


## Host: ein Lied ist gespielt. Lohn wie immer (dorf.gd), dazu die Bestenliste, wenn es das ganze Lied war
func ergebnis(s: int, titel: String, instr: int, treffer: int, n: int, beste: int, punkte: int, ganz: bool) -> void:
	if n < 8 or treffer < 0 or treffer > n or titel == "":
		return
	main.dorf.lohn(s, treffer, n, beste)
	if not ganz or treffer * 2 < n:
		return
	var alle: Dictionary = main.prog.get("bandheld", {}).duplicate(true)
	if not alle.has(titel) and alle.size() >= MAX_LIEDER:
		alle.erase(alle.keys()[0])
	var l: Array = alle.get(titel, [])
	var nm: String = main._pname(s)
	var alt: Array = l.filter(func(e): return e[0] == nm)
	if not alt.is_empty() and int(alt[0][2]) >= punkte:
		return
	var vorn: bool = l.is_empty() or int(l[0][2]) < punkte
	l = l.filter(func(e): return e[0] != nm)
	l.append([nm, BN.Lauf.sterne_fuer(float(treffer) / n), clampi(punkte, 0, 9999999), instr])
	l.sort_custom(func(a, b): return int(a[2]) > int(b[2]))
	alle[titel] = l.slice(0, BESTE)
	main.prog["bandheld"] = alle
	main.sync_prog.rpc(main.prog)
	if vorn:
		main._send_team(0, "%s steht bei \"%s\" jetzt ganz oben auf der Tafel an der Bühne!" % [nm, titel])


# ---------------------------------------------------------------- Alle

@rpc("authority", "call_local", "reliable")
func stand(neu: Dictionary) -> void:
	wer = neu
	var ich: int = main._my_id()
	for s in bahnen.keys():
		if not wer.has(s) or wer[s][1] != bahnen[s].spur:
			bahnen[s].n.queue_free()
			bahnen.erase(s)
			pkt.erase(s)
	if wer.is_empty() or headless:
		if spiele and not headless:
			_aufhoeren()
		return
	if main.juke.playing and main.juke.auto:
		main.juke.stop()  # Fritz zupft nicht vor sich hin, wenn gleich ein Lied kommt
	if wer.has(ich) != spiele:
		if spiele:
			_aufhoeren()
		else:
			_anfangen()


## Was ein Spieler gerade getan hat. Seine Bahn, seine Stimme und seine Punkte stimmen damit bei allen
@rpc("any_peer", "call_remote", "reliable")
func tat(was: int, i: int, punkte: int, reihe: int) -> void:
	var s := multiplayer.get_remote_sender_id()
	if not wer.has(s):
		return
	pkt[s] = [punkte, reihe]
	if was == HARZ:
		fest(s)
	var l: RefCounted = bahnen[s].l if bahnen.has(s) else null
	if l == null:
		return
	l.punkte = punkte
	l.serie = reihe
	match was:
		PERFEKT, GUT:
			if i < 0 or i >= l.noten.size():
				return
			var e: Array = l.noten[i]
			var stumm: bool = not l.voll
			l.st[i] = 1
			l.voll = true
			if e[2] > 0:
				l.haelt[e[1]] = i
			_getroffen(s, e, was == PERFEKT, stumm)
		DANEBEN:
			l.voll = false
		HARZ:
			l.harz_bis = zeit() + l.HARZ_MS
		LOS:
			l.haelt.clear()


## Harz gezündet: Funken über der Bühne, alle springen
func fest(s: int) -> void:
	fest_bis = Time.get_ticks_msec() + int(BN.Lauf.HARZ_MS)
	if headless:
		return
	var a: Transform3D = main.dorf.anker_xf()
	for z in [-3.5, 0.0, 3.5]:
		main.confetti_at(a * Vector3(6.6, 2.6, z))
	main.play_sfx("klatsch", a.origin, 0.0)
	if bahnen.has(s):
		main.chips(bahnen[s].n.global_position + Vector3(0, 1.3, 0), BAHN.GOLD, 40)


func _getroffen(s: int, e: Array, genau: bool, stumm: bool) -> void:
	var n: Node3D = bahnen[s].n
	n.treffer(e[1], genau, e[3])
	if e[4] >= 0:
		n.treffer(e[4], genau, e[3])
	var allein: bool = ueb != null and s == main._my_id()
	if main.bandspiel and (allein or e[7] or stumm and e[0] <= main.juke.jetzt()):  # die Band hat an dieser Stelle nichts gespielt: der Ton kommt vom Finger
		var w: int = wer[s][0]
		var ton: int = [SATZ.CONGA, SATZ.TIEF, SATZ.MITTE, SATZ.HOCH][e[1]] if w == SATZ.BONGO and e[7] else e[5]
		main.bandspiel.klang_von(w, ton, e[6], 100 | SATZ.LEAD, 3.0)


# ---------------------------------------------------------------- Ich spiele

func _anfangen() -> void:
	var lp = main.local_player
	if lp == null:
		return
	spiele = true
	main.open_overlay("")
	main.dorf.modus = "spielen"
	war_oben = lp.mob
	if war_oben:
		lp.sicht_oben(false)
	war_ego = lp.first_person
	if war_ego:
		lp.toggle_view()
	var xf := ort(wer[main._my_id()][1])
	lp.global_position = xf * STEHT + Vector3(0, 0.05, 0)
	lp.velocity = Vector3.ZERO
	lp.yaw = xf.basis.get_euler().y
	lp.pitch = 0.0
	if cam == null:
		cam = Camera3D.new()
		cam.fov = 60.0
		add_child(cam)
		ebene = CanvasLayer.new()
		ebene.layer = 3
		add_child(ebene)
		anzeige = ANZEIGE.new()
		anzeige.b = self
		ebene.add_child(anzeige)
	cam.far = lp.cam.far
	cam.attributes = lp.cam.attributes
	cam.global_position = xf * KAMERA
	cam.look_at(xf * BLICK)
	cam.make_current()
	ebene.visible = true
	anzeige.neu()
	main.ui_root.visible = false
	main.play_sfx("ping")


func _aufhoeren() -> void:
	spiele = false
	ueb = null
	aus_t = 0.35  # die Taste zum Aufhören soll nicht gleich das Nächste benutzen
	main.ui_root.visible = true
	if ebene:
		ebene.visible = false
	var lp = main.local_player
	if lp == null or not is_instance_valid(lp):
		return
	lp.cam.make_current()
	if war_ego and not lp.first_person:
		lp.toggle_view()
	if war_oben:
		lp.sicht_oben(true)


@rpc("authority", "call_local", "reliable")
func ueben_los() -> void:
	if headless:
		return
	var n := []
	for k in 4:
		n.append([2400 + k * 1500, [1, 2, 0, 3][k], 0, false, -1, [55, 60, 64, 67][k], 700, true])
	ueb = BN.Lauf.new(n)
	ueb_t = 0.0


func _ueben_aus() -> void:
	ueb = null
	main.cfg["band_geuebt"] = true
	main._save_settings()


## Üben: die Scheibe wartet auf dem Knopf, bis die richtige Taste kommt
func _ueben(delta: float) -> void:
	var offen := -1
	for i in ueb.noten.size():
		if ueb.st[i] == 0:
			offen = i
			break
	if offen < 0:
		ueb_t += delta * 1000.0
		if ueb_t > ueb.noten[-1][0] + 1100.0:
			_ueben_aus()
			req_geuebt.rpc_id(1)
		return
	ueb_t = minf(ueb_t + delta * 800.0, ueb.noten[offen][0])
	ueb.fern(ueb_t)


## Saite, deren Taste beim Üben gerade gebraucht wird, sonst -1
func ueb_saite() -> int:
	if ueb:
		for i in ueb.noten.size():
			if ueb.st[i] == 0:
				return ueb.noten[i][1] if ueb.noten[i][0] - ueb_t < 500.0 else -1
	return -1


func _input(e: InputEvent) -> void:
	if not spiele or headless or main.overlay_kind != "":
		return
	var fo := get_viewport().gui_get_focus_owner()
	if fo is LineEdit or fo is TextEdit:
		return
	if e is InputEventKey:
		var c: int = e.physical_keycode if e.physical_keycode != 0 else e.keycode
		if c >= KEY_F1 and c <= KEY_F12:
			return
		if e.echo:
			pass
		elif TASTE.has(c):
			druck(TASTE[c], e.pressed)
		elif e.pressed and c == KEY_SPACE:
			harz()
		elif e.pressed and c in [KEY_E, KEY_ESCAPE]:
			req_weg.rpc_id(1)
	elif e is InputEventJoypadButton:
		if PAD.has(e.button_index):
			druck(PAD[e.button_index], e.pressed)
		elif e.pressed and e.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
			harz()
		elif e.pressed and e.button_index in [JOY_BUTTON_START, JOY_BUTTON_BACK]:
			req_weg.rpc_id(1)
	elif not (e is InputEventMouse and not main.mobile):
		return
	get_viewport().set_input_as_handled()


func druck(s: int, an: bool) -> void:
	var b = bahnen.get(main._my_id())
	if b == null:
		return
	b.n.taste(s, an)
	var l: RefCounted = ueb if ueb else b.l
	if l == null:
		return
	if not an:
		if l.haelt.has(s):
			l.los(s)
			tat.rpc(LOS, -1, int(l.punkte), l.serie)
		return
	var stumm: bool = not l.voll
	var r: Array = l.druck(s, meine_zeit())
	match r[0]:
		"leer":
			main.play_sfx("klack", null, -14.0, 0.8)
			if ueb:
				anzeige.wort("Warte, bis die Scheibe auf dem Knopf liegt!", 1)
		"halb":
			pass
		_:
			var e: Array = l.noten[r[1]]
			_getroffen(main._my_id(), e, r[0] == "perfekt", stumm)
			main.play_sfx("holzblock", null, -20.0, 1.5)
			anzeige.wort("Perfekt!" if r[0] == "perfekt" else "Gut!", 0 if r[0] == "perfekt" else 1)
			if not ueb:
				tat.rpc(PERFEKT if r[0] == "perfekt" else GUT, r[1], int(l.punkte), l.serie)
				anzeige.reihe(l)


func harz() -> void:
	var b = bahnen.get(main._my_id())
	if b and b.l and not ueb and b.l.zuenden(meine_zeit()):
		tat.rpc(HARZ, -1, int(b.l.punkte), b.l.serie)
		fest(main._my_id())
		anzeige.wort("Das Harz brennt! Doppelte Punkte!", 0)


func _verpasst(l: RefCounted, weg_: Array, voll: bool) -> void:
	tat.rpc(DANEBEN, weg_[-1], int(l.punkte), 0)
	if voll:  # lustiges Schnarren, aber nur beim ersten Mal
		fk.campmusik.klinge(fk.campmusik.FROSCH, 43 + randi() % 4, bahnen[main._my_id()].n.global_position + Vector3(0, 1, 0), -7.0, 220)
		anzeige.wort("Daneben", 2)


## Das Lied ist vorbei: Sterne zeigen, Stufe anpassen, dem Host melden
func _abrechnen(b: Dictionary) -> void:
	b.fertig = true
	var l: RefCounted = b.l
	if l.noten.size() < 8 or l.i0 < l.noten.size() * 0.9:
		return
	var ganz: bool = l.noten[0][0] < 12000
	var rek: Array = bestenliste(str(b.titel))
	var vorher := 0
	for e in rek:
		if e[0] == fk.ich():
			vorher = int(e[2])
	anzeige.ergebnis(l, str(b.titel), ganz and l.treffer * 2 >= l.noten.size() and l.punkte > vorher)
	req_ergebnis.rpc_id(1, l.treffer, l.noten.size(), l.beste, int(l.punkte), ganz)
	var st: int = int(main.cfg.get("band_stufe", 0))
	var neu := clampi(st + (1 if l.quote() >= 0.9 else (-1 if l.quote() < 0.6 else 0)), 0, BN.STUFEN - 1)
	if neu != st:  # die Bahn wird von selbst voller oder leerer, ohne dass man etwas einstellt
		main.cfg["band_stufe"] = neu
		main._save_settings()
		req_stufe.rpc_id(1, neu)


# ---------------------------------------------------------------- jedes Bild

func _process(delta: float) -> void:
	if main == null or not main.in_game or main.juke == null or main.prog.is_empty() or main.dorf == null:
		return
	if multiplayer.is_server():
		_host(delta)
	if headless or main.local_player == null:
		return
	if aus_t > 0.0 and not spiele:
		aus_t -= delta
		if aus_t <= 0.0:
			main.dorf.modus = ""
	for s in wer:
		_bahn_tick(s, delta)
	if not wer.is_empty() and main.juke.playing:
		_vorzaehlen()
	acc -= delta
	if acc <= 0.0:
		acc = 1.0
		_tafel_tick()


func _bahn_tick(s: int, delta: float) -> void:
	var ich: bool = s == main._my_id()
	if not bahnen.has(s):
		var n: Node3D = BAHN.new()
		n.main = main
		n.fk = fk
		main.add_child(n)
		n.global_transform = ort(wer[s][1])
		n.bauen(ich)
		n.scale = Vector3.ONE * 0.02
		n.create_tween().tween_property(n, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		bahnen[s] = {"n": n, "l": null, "key": 0, "fertig": true, "spur": wer[s][1], "titel": ""}
	var b: Dictionary = bahnen[s]
	var juke = main.juke
	var t := meine_zeit() if ich else zeit()
	if ich and ueb:
		_ueben(delta)
		if ueb:
			b.n.bild(ueb_t, ueb, PackedInt32Array(), delta)
		return
	if ich and b.l and not b.fertig and (not juke.playing or b.key != juke.start_ms or not b.l.noten.is_empty() and t > b.l.noten[-1][0] + b.l.noten[-1][2] + 1300.0):
		_abrechnen(b)
	if juke.playing and not juke.auto and not juke.lied.is_empty() and b.key != juke.start_ms:
		b.key = juke.start_ms
		b.titel = juke.title
		b.fertig = false
		b.n.leeren()
		b.l = BN.Lauf.new(BN.bahn(juke.lied, wer[s][0], wer[s][2], wer[s][3]))
	if b.l:
		if ich:
			var voll: bool = b.l.voll
			var w: Array = b.l.lauf(t)
			if not w.is_empty():
				_verpasst(b.l, w, voll)
			pkt[s] = [int(b.l.punkte), b.l.serie]
		else:
			b.l.fern(t)
	b.n.bild(t, b.l, juke.lied.get("schlag", PackedInt32Array()), delta)
	b.n.schild.text = "" if ich else "%s  %s" % [main._pname(s), punkte_text(int(pkt.get(s, [0, 0])[0]))]


## Vier Schläge zum Einzählen, bevor das Lied losgeht
func _vorzaehlen() -> void:
	var t: float = main.juke.jetzt()
	if t >= 0.0 or zaehl_i >= 4 or main.juke.auto:
		return
	var schlag: float = minf(main.juke.beat_ms, 520.0)
	if t >= -(4 - zaehl_i) * schlag:
		zaehl_i += 1
		main.play_sfx("holzblock", main.drum_p, -4.0, 1.25 if zaehl_i == 1 else 1.0, true)


static func punkte_text(n: int) -> String:
	var t := str(n)
	return t.left(-3) + "." + t.right(3) if n >= 1000 else t


# ---------------------------------------------------------------- Instrument am Körper (gitarre.arme fragt zuerst hier)

func arme(p: Node) -> bool:
	var alt := p.model.get_node_or_null("BandInstrument") as Node3D
	if not wer.has(p.peer_id):
		if alt:
			alt.queue_free()
			alt.name = "weg"
			p.shown_sammel = -9
			p.arm_l.rotation = Vector3(0, 0, -0.15)
			p.arm_r.rotation = Vector3(0, 0, 0.15)
			var eig = p.model.get_node_or_null("EigeneGitarre")
			if eig:
				eig.visible = true
		return false
	var w: int = wer[p.peer_id][0]
	if alt == null or int(alt.get_meta("w")) != w:
		if alt:
			alt.queue_free()
			alt.name = "weg"
		alt = _instrument(w)
		alt.name = "BandInstrument"
		alt.set_meta("w", w)
		p.model.add_child(alt)
		var eig = p.model.get_node_or_null("EigeneGitarre")
		if eig:
			eig.visible = false
	for t in p.tools:
		t.visible = false
	p.sammel.visible = false
	var stoss := [0.0, 0.0, 0.0, 0.0]
	if bahnen.has(p.peer_id):
		stoss = bahnen[p.peer_id].n.blitz
	var li: float = maxf(stoss[0], stoss[1])
	var re: float = maxf(stoss[2], stoss[3])
	var l := Vector3(-0.3, 1.0, -0.4)
	var r := Vector3(0.3, 1.0, -0.4)
	match w:
		SATZ.FRITZ:
			var hals := Vector3(-0.92, 0.38, 0)
			l = Vector3(0.1, 0.86, -0.48) + hals * (0.58 - 0.12 * re + 0.1 * li)
			r = Vector3(0.16, 0.92 - 0.14 * maxf(li, re), -0.56)
		SATZ.RONNY:
			l = Vector3(-0.2, 1.55 - 0.12 * li, -0.5)
			r = Vector3(0.1, 1.0 - 0.1 * maxf(li, re), -0.55)
		SATZ.TIKI:
			l = Vector3(-0.03, 1.24 + 0.03 * li, -0.5)
			r = Vector3(0.03, 1.1 + 0.03 * re, -0.6)
		_:  # Trommeln und Marimba: beide Hände schlagen
			l = Vector3(-0.2 - 0.1 * stoss[0], 1.12 - 0.26 * li, -0.55)
			r = Vector3(0.2 + 0.1 * stoss[3], 1.12 - 0.26 * re, -0.55)
	p.arm_l.quaternion = Quaternion(Vector3.DOWN, (l - p.arm_l.position).normalized())
	p.arm_r.quaternion = Quaternion(Vector3.DOWN, (r - p.arm_r.position).normalized())
	return true


func _instrument(w: int) -> Node3D:
	var n := Node3D.new()
	match w:
		SATZ.FRITZ:
			fk.teil(n, "gitarre", "Gitarre", Vector3(0.1, 0.86, -0.45)).basis = Basis(Vector3.BACK, 1.19)
		SATZ.RONNY:
			fk.teil(n, "dorf", "Kontrabass", Vector3(0.05, 0, -0.62), 0.0, 0.92).rotation = Vector3(0.1, 0, 0.12)
		SATZ.TIKI:
			fk.teil(n, "spass", "IFloete", Vector3(0, 1.34, -0.37)).rotation.x = -0.55
		SATZ.FINE:
			fk.teil(n, "dorf", "Marimba", Vector3(0, 0, -0.75))
		_:
			for x in [-0.24, 0.24]:
				fk.teil(n, "spass", "Trommel", Vector3(x, 0.1, -0.62), 0.0, 0.8)
	return n


# ---------------------------------------------------------------- Fenster, Tafel

func oeffnen() -> void:
	fenster = "platz"
	wahl = -1
	fk.oeffnen(self, main.dorf.spot_pos())


func bestenliste(titel: String) -> Array:
	return main.prog.get("bandheld", {}).get(titel, [])


func fill() -> void:
	if fenster == "tafel":
		_fill_tafel()
	else:
		_fill_platz()


func _fill_platz() -> void:
	var g = main.guistil
	var o: Control = main.overlay_body
	main.overlay_title.text = "SPIEL MIT DER BAND"
	var l := lieder()
	var laeuft: bool = main.juke.playing and not main.juke.auto
	if wer.is_empty() and not fremd():
		if wahl < 0 and not laeuft:
			wahl = randi() % l.size()
		var t: String = main.juke.title if wahl < 0 else l[wahl]
		var top := bestenliste(t)
		var txt: String = "Läuft gerade." if wahl < 0 else "Hier steht noch niemand auf der Tafel." if top.is_empty() else "Vorn auf der Tafel: %s mit %d Sternen." % [g.roh(str(top[0][0])), int(top[0][1])]
		g.kachel(o, "band", g.GOLD, t, txt, [["Anderes Lied", true, func():
			wahl = (wahl + 1) % l.size()
			main._fill_overlay()]], "card_max", -1, true)
	elif laeuft:
		g.hinweis(o, "Gerade spielt die Band \"%s\". Du steigst einfach mit ein." % main.juke.title)
	g.absatz(o, "Such dir ein Instrument aus. Bunte Scheiben rutschen auf dich zu. Tipp auf das Feld, sobald eine auf dem Knopf liegt." if main.mobile else "Such dir ein Instrument aus. Bunte Scheiben rutschen auf dich zu. Drück [b]D F J K[/b], sobald eine auf dem Knopf liegt.")
	var ra: GridContainer = g.raster(o)
	for w in INSTR:
		var da := ""
		for s in wer:
			if wer[s][0] == w:
				da = main._pname(s)
		var i: Array = INSTR[w]
		g.kachel(ra, i[1], g.GOLD, i[0], "Hier spielt schon %s." % g.roh(da) if da != "" else "%s macht dir Platz." % i[2], [["Nehmen", da == "", func():
			main.open_overlay("")
			req_platz.rpc_id(1, w, int(main.cfg.get("band_stufe", 0)), wahl, not bool(main.cfg.get("band_geuebt", false)))]])


func _fill_tafel() -> void:
	var g = main.guistil
	var o: Control = main.overlay_body
	main.overlay_title.text = "DIE BESTEN DER BAND"
	var alle: Dictionary = main.prog.get("bandheld", {})
	if alle.is_empty():
		g.hinweis(o, "Hier ist noch alles leer. Stell dich vor die Bühne und spiel ein Lied bis zum Ende mit.")
		return
	var ra: GridContainer = g.raster(o)
	for t in alle:
		var z := []
		for k in alle[t].size():
			var e: Array = alle[t][k]
			z.append("%d. %s   %s   %s" % [k + 1, g.roh(str(e[0])), "★".repeat(int(e[1])), punkte_text(int(e[2]))])
		g.kachel(ra, INSTR.get(int(alle[t][0][3]), INSTR[0])[1], g.GOLD, str(t), "\n".join(z), [])


func _tafel_tick() -> void:
	if tafel == null or not is_instance_valid(tafel):
		tafel = Node3D.new()
		tafel.name = "BandTafel"
		tafel.position = TAFEL
		fk.konzert.bogen_knoten().add_child(tafel)
		fk.teil(tafel, "bandheld", "Tafel", Vector3.ZERO)
		tafel_text = fk.schild(tafel, "", Vector3(0, 0.0, -0.075), 21, Color(0.28, 0.15, 0.06))
		tafel_text.width = 250.0
		tafel_text.visibility_range_end = 30.0
	var titel: String = main.juke.title if main.juke.playing and not bestenliste(main.juke.title).is_empty() else (str(main.prog.bandheld.keys()[-1]) if not main.prog.get("bandheld", {}).is_empty() else "")
	var t := "Die Besten\n\nHier ist noch Platz\nfür deinen Namen."
	if titel != "":
		t = titel + "\n"
		for e in bestenliste(titel):
			t += "\n%s  %s" % [str(e[0]).left(12), "★".repeat(int(e[1]))]
	if tafel_text.text != t:
		tafel_text.text = t


func target(_p: Vector3) -> Array:
	return ["tafel"] if tafel and is_instance_valid(tafel) and tafel.is_inside_tree() and wer.is_empty() and fk.schaut(tafel.global_position, 6.0, 0.93) else []


func prompt(_t: Array) -> String:
	return "[E] Nachsehen, wer mit der Band am besten gespielt hat"


func use(_t: Array) -> void:
	fenster = "tafel"
	fk.oeffnen(self, tafel.global_position)


func offen() -> bool:
	return true


func innen_check() -> Array:
	return []


func harz_da() -> bool:
	var b = bahnen.get(main._my_id())
	return b != null and b.l != null and ueb == null and b.l.harz_voll(meine_zeit())


# ---------------------------------------------------------------- Prüfen, Bilder

func selbsttest() -> Array:
	var f := []
	var dazu := []
	for i in range(main.juke.SONGS.size(), lieder().size()):
		dazu.append([lieder()[i], _noten(i)])
	f.append_array(BN.selbsttest(INSTR.keys(), false, dazu))
	var lp = main.local_player
	var ich: int = main._my_id()
	if lp == null or main.band_pause() or fremd():
		return f
	var alt: Vector3 = lp.global_position
	var prog0: Dictionary = main.prog.duplicate(true)
	var geld: float = main.money
	main.prog.erase("bandheld")
	lp.global_position = main.dorf.spot_pos() + Vector3(40, 0, 0)
	if platz_geben(ich, SATZ.FRITZ, 0, 2, false):
		f.append("bandheld: Platz von weit weg")
	lp.global_position = main.dorf.spot_pos()
	if not platz_geben(ich, SATZ.FRITZ, 0, 2, false) or not wer.has(ich) or main.juke.title != lieder()[2]:
		f.append("bandheld: Lied fängt nicht an (%s, %s)" % [str(wer), main.juke.title])
	elif main.juke.lied.ende < 45000 or main.juke.jetzt() > -1000:
		f.append("bandheld: Lied nur %d ms, Vorlauf %d" % [main.juke.lied.ende, main.juke.jetzt()])
	var gast: Node3D = main._spawn_player(77)
	gast.global_position = lp.global_position
	if platz_geben(77, SATZ.FRITZ, 0, -1, false) or not platz_geben(77, SATZ.TIKI, 0, -1, false) or wer[77][1] == wer[ich][1]:
		f.append("bandheld: zweiter Spieler %s" % str(wer))
	bahnen[77] = {"l": BN.Lauf.new(BN.bahn(main.juke.lied, SATZ.TIKI, 1))}
	if stimme(SATZ.TIKI) != 1 or stimme(SATZ.RONNY) != 0:
		f.append("bandheld: Stimme %d %d" % [stimme(SATZ.TIKI), stimme(SATZ.RONNY)])
	bahnen[77].l.verpasst(0)
	if stimme(SATZ.TIKI) != 2:
		f.append("bandheld: Stimme setzt nicht aus")
	bahnen.erase(77)
	var t: String = main.juke.title
	ergebnis(ich, t, SATZ.FRITZ, 90, 100, 40, 5000, true)
	ergebnis(ich, t, SATZ.FRITZ, 70, 100, 20, 3000, true)   # schlechter: bleibt
	ergebnis(77, t, SATZ.TIKI, 99, 100, 90, 8000, true)
	ergebnis(77, t, SATZ.TIKI, 101, 100, 90, 99000, true)   # geht nicht
	var l := bestenliste(t)
	if l.size() != 2 or int(l[0][2]) != 8000 or int(l[0][1]) != 5 or int(l[1][2]) != 5000 or int(l[1][1]) != 4:
		f.append("bandheld: Tafel %s" % str(l))
	if main.money != geld:
		f.append("bandheld: gibt Geld")
	weg(77)
	weg(ich)
	if not wer.is_empty():
		f.append("bandheld: Platz bleibt besetzt")
	gast.get_parent().remove_child(gast)
	gast.queue_free()
	main.juke.stop()
	main.prog = prog0
	main.sync_prog.rpc(main.prog)
	lp.global_position = alt
	return f


## Für Bilder: ich spiele, die Zeit steht bei ms, alles davor ist getroffen
func _szene(instr: int, ms: float, lied := 2, st := 2) -> void:
	var ma = main
	ma.day_time = 0.74
	ma.cfg["band_geuebt"] = true
	ma.local_player.global_position = ma.dorf.spot_pos()
	wer.clear()
	platz_geben(ma._my_id(), instr, st, lied, false)
	while ma.juke.lied.is_empty() or bahnen.is_empty() or bahnen[ma._my_id()].l == null:
		await get_tree().process_frame
	bild_t = 0.0
	_vor(ma._my_id(), ms)
	bild_t = ms
	await get_tree().create_timer(1.6).timeout
	anzeige.wort("Perfekt!", 0)
	_vor(ma._my_id(), ms)


func _vor(s: int, ms: float) -> void:
	var l: RefCounted = bahnen[s].l
	for i in l.noten.size():
		if l.noten[i][0] <= ms and l.st[i] == 0:
			l.druck(l.noten[i][1], l.noten[i][0])
			if l.noten[i][4] >= 0:
				l.druck(l.noten[i][4], l.noten[i][0])
			l.lauf(l.noten[i][0] + 1.0)
			bahnen[s].n.blitz[l.noten[i][1]] = 1.0


func posen() -> void:
	var ma = main
	ma.shot_posen.append(["bh_platz", func():
		ma.day_time = 0.74
		ma._pose(ma.dorf.anker_xf() * Vector3(-10.5, 0.2, 3.4), ma.dorf.anker_xf() * Vector3(0, 0.5, 0.3), -0.1)
		await get_tree().create_timer(1.0).timeout])
	ma.shot_posen.append(["bh_fenster", func():
		ma._pose(ma.dorf.spot_pos(), ma.FIRE_POS, -0.1)
		fenster = "platz"
		fk.zeig_fenster(self, ma.dorf.spot_pos())
		await get_tree().create_timer(1.2).timeout])
	ma.shot_posen.append(["bh_bahn", func(): await _szene(SATZ.FRITZ, 15200.0)])
	ma.shot_posen.append(["bh_harz", func():
		var l: RefCounted = bahnen[ma._my_id()].l
		l.gold = 12
		l.zuenden(bild_t)
		fest(ma._my_id())
		await get_tree().create_timer(0.8).timeout])
	ma.shot_posen.append(["bh_karte", func():
		anzeige.ergebnis(bahnen[ma._my_id()].l, ma.juke.title, true)
		anzeige.karte.st = 5
		anzeige.karte_t = 4.0
		await get_tree().create_timer(0.3).timeout
		anzeige.karte_t = 4.0])
	ma.shot_posen.append(["bh_zusammen", func():
		anzeige.karte_t = 0.0
		var k := 0
		for g in [[201, "Adrian", SATZ.FINE], [202, "Lumi", SATZ.BONGO]]:
			var p: Node3D = ma._spawn_player(g[0])
			p.player_name = g[1]
			p.global_position = ma.dorf.spot_pos()
			platz_geben(g[0], g[2], 1, -1, false)
			wer[g[0]][3] = 0
			for i in 3:
				await get_tree().process_frame
			p.global_position = ort(wer[g[0]][1]) * STEHT
			p.model.rotation.y = ort(wer[g[0]][1]).basis.get_euler().y
			_vor(g[0], bild_t)
			pkt[g[0]] = [3150 + k * 820, 7]
			k += 1
		await get_tree().create_timer(1.2).timeout])
	ma.shot_posen.append(["bh_seite", func():
		ebene.visible = false
		cam.global_position = ma.dorf.anker_xf() * Vector3(-11.5, 3.6, 7.5)
		cam.look_at(ma.dorf.anker_xf() * Vector3(-1.0, 0.6, -0.5))
		await get_tree().create_timer(0.8).timeout])
	ma.shot_posen.append(["bh_tafel", func():
		weg(201)
		weg(202)
		weg(ma._my_id())
		for x in [[ma._my_id(), 5, 12400, SATZ.FRITZ], [201, 4, 9100, SATZ.FINE], [202, 3, 6200, SATZ.BONGO]]:
			ergebnis(x[0], lieder()[2], x[3], x[1] * 19, 100, 30, x[2], true)
		await get_tree().create_timer(1.2).timeout
		_tafel_tick()
		var o: Transform3D = tafel.global_transform
		ma._pose(ma._flat(o * Vector3(0.4, 0, -2.6)), ma._flat(o.origin), 0.05)
		await get_tree().create_timer(0.8).timeout])
