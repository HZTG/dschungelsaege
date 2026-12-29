extends RefCounted
## Runde 201 (Adrian: "das es aufhört zu laggen"): alles, was am Handy die Bildrate hält. Am PC tut es nichts.
## - Automatik: läuft es zu langsam, sinkt nach drei Sekunden die Auflösung der Welt (Schrift bleibt scharf) und ein wenig die Sichtweite.
## - Runde 202: auch wer eine Stufe selbst wählt, bekommt bei Bedarf weniger Bildpunkte. Nur die Stufe bleibt dann seine.
##   Hoch geht es erst nach einer ruhigen Minute. Wird es davon wieder zu langsam, wartet der nächste Versuch viermal so lange.
## - Ferne Bäume zeichnen ohne "discard": sonst rechnet der Handy-Grafikchip jedes verdeckte Blatt mit aus.

const FENSTER := 3.0
const EILIG := 1.5   # Runde 210: unter 30 Bildern wird nicht so lange überlegt
const AUFL := [1.0, 0.85, 0.72, 0.6]
const WEIT := [1.0, 0.95, 0.88, 0.8]
const AUFL_STUFE := [0.5, 0.65, 0.8, 1.0]      # Anteil der echten Bildpunkte je Grafik-Stufe ...
const ZEILEN := [540.0, 700.0, 860.0, 1080.0]  # ... aber nie mehr Zeilen als so
const RUHE := 60.0
const RUHE_MAX := 960.0
const STUFE_RUHE := 300.0                      # eine ganze Grafik-Stufe höher
const LEISE := 30                              # Runde 214: so viele Bilder, wenn gerade niemand das Handy berührt (Menü, Fenster, Pause): kühler und länger Akku
const LEISE_AB := 1.5                          # Sekunden nach dem letzten Finger, bis ein Fenster ausgeblättert hat
const PAUSE_AB := 45.0                         # so lange im Spiel nichts berührt: nur zugeschaut
const HAELT := 0.93                            # darunter wechseln auf 120 Hz kurze und lange Bilder: das sieht man als Ruckeln
const NAMEN := ["Automatisch (empfohlen)", "Flüssig", "Ausgewogen", "Schön"]
const NAH := 28.0                              # bis hierher wird Laub vor der Kamera durchsichtig (laub.gdshader)
const SCHATTEN_WEIT := [16.0, 13.0]            # Runde 208: Blöcke dahinter werfen keinen Schatten (im Wald ein Viertel der Zeit), die zweite Zahl, wenn es trotzdem zu langsam ist
const WEIT_AB := 18.0                          # Runde 210: Blöcke dahinter zeichnen die Formen "...Weit" (art/baeume.py): gleicher Umriss, ein Drittel bis die Hälfte der Dreiecke
const WEIT_AB_UNTEN := 18.0                    # dasselbe fürs Unterholz (art/unterholz.py)
const NAH_HINTEN := 13.0                       # Kamera hinter der Figur: durchsichtig wird nur, was näher als 5,6 m ist (dazu die halbe Krone)
const WERTE := [["laube", "tint", "wind", "tag", "tanz", "takt", "tanz_mitte", "sturm", "holzwelt"], ["rinden", "tag", "ringlicht", "tanz", "takt", "tanz_mitte", "sturm", "holzwelt"]]

var main: Node
var t := -8.0             # nach dem Einsteigen erst fertig laden lassen
var zeit := 0.0
var bilder := 0
var ruhig := 0.0
var gesagt := false
var gang := 0             # Update 213: gleichmäßiger Takt, 0 = keiner. 44 Bilder zeigt eine 120er-Anzeige mal kurz, mal lang: das ruckelt. 40 stehen alle gleich lang
var gang_vor := 0         # der Takt vor der Band
var knapp := 0            # so viele Messungen hintereinander knapp daneben
var leise := false
var still_s := 0.0        # seit dem letzten Finger
var schirm_hz := 0.0      # nur für die Prüfung, sonst fragt er die Anzeige
var band := false
var warte := RUHE
var seit_hoch := INF
var gebremst: Array = []  # [Knoten, Zeit seit dem letzten Mal]
var bild_nr := 0
var probe := 0            # nur Messung (handymess.gd): 1 = drosseln wie bis Update 213, 2 = wie jetzt
var fern: Array = []      # [Laub, Rinde] ohne discard
var saum := preload("res://waldsaum.gd").new()


## Start-Werte, wenn noch nichts gespeichert ist oder nur etwas von vor Runde 201
func start_werte() -> Dictionary:
	return {"quality": 0, "auto_q": true, "auto_q_hoch": 0, "spar": 0, "view": 100.0, "fps": 60, "schaerfe": 100.0, "pixel": 0, "takt": 0}


func auto_name() -> int:
	return 0 if main.cfg.auto_q else mini(int(main.cfg.quality), 2) + 1


func waehlen(i: int) -> void:
	main.cfg.auto_q = i == 0
	main.cfg.auto_q_hoch = 0
	main.cfg.spar = 0
	warte = RUHE
	ruhig = 0.0
	seit_hoch = INF
	_takt(0)
	if i > 0:  # bei "Automatisch" bleibt die Stufe und passt sich von dort an
		main.cfg.quality = i - 1
	main._apply_settings()
	main._save_settings()


# ---------------------------------------------------------------- Automatik

func tick(delta: float, aktiv: bool) -> void:
	if not aktiv:
		_neu(-2.0)
		return
	var jetzt_band: bool = main.funktionen != null and main.funktionen.bandheld.ruhe.an
	if jetzt_band != band:  # die Bühne ist viel leichter als der Wald: dort neu messen, danach auch
		band = jetzt_band
		if band:
			gang_vor = gang
		_takt(0 if band else gang_vor, false)
		_neu(-1.0)
	t += delta
	if t < 0.0:
		return
	zeit += minf(delta, 0.1)  # ein einzelner langer Hänger ist kein Dauer-Lag
	bilder += 1
	if zeit < (EILIG if bilder < zeit * 30.0 else FENSTER):
		return
	var fps := bilder / zeit
	var dauer := zeit
	_neu(0.0)
	seit_hoch += dauer
	var grenze := float(mini(int(main.cfg.fps), 60) if int(main.cfg.fps) > 0 else 60)
	if gang > 0:
		grenze = minf(grenze, gang)
	var gleich := not _takte().is_empty()
	if fps < grenze * (HAELT if gleich else 0.85):
		knapp += 1
		if knapp > 1 or fps < grenze * 0.85:
			_runter(fps < grenze * 0.5, fps)
	elif fps >= grenze * 0.95:
		knapp = 0
		ruhig += dauer
		if gang > 0 and gang < 60:
			if int(main.cfg.spar) > 0 and gang > LEISE:
				_hoch()
			else:
				_takt_hoch()
			return
		if gang == 0 and int(main.cfg.fps) > 60 and fps < int(main.cfg.fps) * 0.9:
			_takt(_takt_fuer(fps, INF))
		_hoch()


## Die Takte, die die Anzeige gleichmäßig zeigen kann, der schnellste zuerst
func _takte() -> Array:
	var hz := schirm_hz if schirm_hz > 0.0 else DisplayServer.screen_get_refresh_rate()
	if hz < 85.0:  # auf 60 Hz wäre der nächste Takt 30, das ist zu wenig
		return []
	return [2, 3, 4].map(func(k): return roundi(hz / k)).filter(func(n): return n >= 30 and n <= 60)


## Der schnellste Takt unter "unter", der hier zu halten ist (0 = keiner)
func _takt_fuer(fps: float, unter: float) -> int:
	for n in _takte():
		if n <= fps * 1.1 and n < unter:
			return n
	return 0


func _takt(n: int, merken := true) -> void:
	knapp = 0
	if merken:
		main.cfg.takt = n  # Runde 214: beim nächsten Mal gleich im richtigen Takt anfangen
	if n == gang:
		return
	gang = n
	stellen()


## vom letzten Mal, wenn diese Anzeige den Takt kann
func gemerkt() -> void:
	gang = int(main.cfg.takt) if int(main.cfg.takt) in _takte() else 0


func stellen() -> void:
	Engine.max_fps = main._fps_grenze(DisplayServer.screen_get_refresh_rate())
	Engine.physics_ticks_per_second = physik()


## Rechen-Schritte je Sekunde. Mehr als Bilder sieht niemand (player.weich gleicht aus), und 60 Schritte auf 40 Bilder hieß: mal einer, mal zwei je Bild
func physik() -> int:
	if leise or main.funktionen and main.funktionen.bandheld.ruhe.an:
		return 30
	return gang if gang > 0 else 60


## Jedes Bild, auch im Hauptmenü. Ohne Finger auf dem Bild genügen in Menü und Fenstern 30 Bilder, im Spiel nach einer Weile auch
func sparen(delta: float) -> void:
	var beruehrt: bool = Input.is_anything_pressed() or main.touch and not main.touch.finger.is_empty()
	still_s = 0.0 if beruehrt else still_s + delta
	var neu := still_s > (LEISE_AB if not main.in_game or main.overlay_kind != "" else PAUSE_AB) and not _spannend()
	if neu != leise:
		leise = neu
		stellen()
		_neu(-1.0)


## Hier zählt jedes Bild, auch wenn gerade kein Finger da ist: Laden, Messen, Musik machen, Filmszene, Mitfahren, von allein weiterhacken
func _spannend() -> bool:
	if is_instance_valid(main.menues.lade_ebene) or main.komfort.handytest.laeuft or main.komfort.ruckel.an:
		return true
	if not main.in_game or main.overlay_kind != "":
		return false
	var lp: Node = main.local_player
	return lp == null or lp.weiter or lp._faehrt_mit() or not lp._playing()


func _takt_hoch() -> void:
	if ruhig < maxf(warte, STUFE_RUHE if gang > LEISE else 0.0):  # Runde 214: jeder Versuch ist ein Wechsel, den man sieht, und heizt
		return
	ruhig = 0.0
	seit_hoch = 0.0
	var alle := _takte()
	var i := alle.find(gang)
	_takt(alle[i - 1] if i > 0 else 0)
	_neu(-1.0)


func _neu(ab: float) -> void:
	t = ab
	zeit = 0.0
	bilder = 0


func _runter(viel: bool, fps: float) -> void:
	ruhig = 0.0
	if seit_hoch < warte:  # der letzte Versuch nach oben war zu viel
		warte = minf(warte * 4.0, RUHE_MAX)
	seit_hoch = INF
	var n := _takt_fuer(fps, gang if gang > 0 else 60)
	if n > LEISE:  # Runde 214: erst ein gleichmäßiger Takt, dann erst weniger Bild. Das hält das Handy auch kühler
		_takt(n)
		_neu(-1.0)
		return
	if main.cfg.auto_q and int(main.cfg.quality) > 0:
		if int(main.cfg.auto_q_hoch) == 1:
			main.cfg.auto_q_hoch = 2
		_setze(0 if viel else maxi(0, int(main.cfg.quality) - 1), 0)
		return
	elif int(main.cfg.spar) < AUFL.size() - 1:
		_setze(int(main.cfg.quality), mini(int(main.cfg.spar) + (2 if viel else 1), AUFL.size() - 1))
		return
	elif n > 0:
		_takt(n)
	if viel and not main.cfg.auto_q and not gesagt:
		gesagt = true
		main.notify_local("Es ruckelt? Stell die Grafik in den Einstellungen auf Automatisch.")


func _hoch() -> void:
	if int(main.cfg.spar) > 0:
		if ruhig >= warte:
			seit_hoch = 0.0
			_setze(int(main.cfg.quality), int(main.cfg.spar) - 1)
	elif main.cfg.auto_q and int(main.cfg.quality) == 0 and int(main.cfg.auto_q_hoch) < 2 and ruhig >= STUFE_RUHE:
		main.cfg.auto_q_hoch = 1
		seit_hoch = 0.0
		_setze(1, 0)


func _setze(q: int, spar: int) -> void:
	knapp = 0
	ruhig = 0.0
	_neu(-1.0)
	var alt: int = int(main.cfg.quality)
	main.cfg.quality = q
	main.cfg.spar = spar
	if q != alt:
		main._apply_settings()
	else:
		sicht()
		main.get_viewport().scaling_3d_scale = aufloesung()
		nachbild()
	main._save_settings()


func aufloesung() -> float:
	var q := clampi(int(main.cfg.quality), 0, 3)
	var hoehe := maxf(1.0, minf(main.get_window().size.x, main.get_window().size.y))
	var scharf := clampf(float(main.cfg.schaerfe), 50.0, 100.0) / 100.0
	return clampf(minf(AUFL_STUFE[q], ZEILEN[q] / hoehe) * scharf * AUFL[clampi(int(main.cfg.spar), 0, 3)], 0.25, 0.99)  # nie genau 1, das braucht andere Zeichen-Formen (handyformen.gd)


## Leuchten und Kantenglättung gehen über jeden Bildpunkt der Anzeige, auch bei kleiner Auflösung der Welt. Bei "Schön" gehen sie als Erstes, bevor es unscharf wird
func nachbild() -> void:
	var gut: bool = int(main.cfg.quality) >= 2
	if main.env_res:
		main.env_res.glow_enabled = gut and int(main.cfg.spar) < 2
	main.get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if gut and int(main.cfg.spar) == 0 and main._pixel_size() == 1 else Viewport.SCREEN_SPACE_AA_DISABLED


## So weit stehen Bäume
func sicht() -> void:
	main.vis_r = clampf(float(main.cfg.view), 60.0, 300.0) * (0.75 if int(main.cfg.quality) <= 0 else 1.0) * WEIT[clampi(int(main.cfg.spar), 0, 3)]
	for key in main.chunk_vis:
		for mmi in main.chunk_vis[key].inst:
			mmi.visibility_range_end = main.vis_r
	saum.sicht()
	if main.wall_holder:  # die Hecken
		for h in main.wall_holder.get_children():
			if h is MultiMeshInstance3D:
				h.visibility_range_end = main.vis_r + 40.0


# ---------------------------------------------------------------- Nebensachen seltener

## Was im Camp nebenher lebt, rechnet auf der einfachsten Stufe nur jedes zweite Bild (ganz unten jedes dritte), immer reihum. Nichts davon hat
## mit Laufen, Hacken oder Zielen zu tun.
const NEBENBEI := ["meinbaum", "ecken", "dorf", "wettbewerb", "leben", "camptiere", "helfermarkt", "posten", "kunden", "koehlerei", "talentbaum", "taverne", "feierabend",
	"campleute", "garten", "wunder", "feste", "tiere", "minen2", "affen", "karawane", "campschmuck",
	"zonenleute", "museum", "faehig", "welt2", "welt3", "welt6", "waldneu", "waldzonen", "zonen", "spiel", "werkstatt", "flohmarkt", "tierfutter", "stammkunden"]  # Runde 212
## Runde 210: das gibt es nur im Camp. Wer allein spielt und weit weg im Wald steht, sieht davon nichts: zehnmal je Sekunde genügt
const NUR_CAMP := ["meinbaum", "dorf", "wettbewerb", "camptiere", "helfermarkt", "kunden", "koehlerei", "talentbaum", "taverne", "feierabend", "campleute", "garten", "karawane", "campschmuck", "museum", "flohmarkt", "stammkunden"]
const CAMP_WEIT := 130.0
## Runde 214: noch mehr Nebensachen, die meist nur ihre Uhr zählen. Ihr Ort (node) entscheidet: nah dran jedes Bild, sonst jedes zweite, weit weg jedes vierte.
## Nicht hier: alles, worauf man fährt, was am Finger hängt, Musik und laufende Figuren
const KLEIN := ["ausguck", "bauwerk", "bretter", "brunnen", "campjahr", "erkundung", "holzhof", "insel_ort", "kapistall", "kurs", "mitspieler", "natur", "ort7", "polaroid", "rangtafel", "regal", "schneeberg", "tiefe", "tierbuch",
	"viertel", "waschbaer", "wetterwette", "zunft", "andenken", "aufgabenzettel", "ausbau", "bettbaum", "bodenbild", "burg", "campmitte", "campwege", "entdeckerwand", "erfahrung", "fahrer", "finale", "flagge", "flasche", "forst", "fotoraetsel",
	"fotowett", "frage", "fuhrpark", "haus", "hausstufen", "helferherz", "helfersitze", "holz2", "insel_schnee", "kisten6", "klima", "konzertplakat", "lagerhaus", "luecken", "lustig", "morgenrot", "notizbuch", "opaspur", "orte6", "pakete",
	"rueckgabe", "rueckkehr", "runde_jahr", "sammler", "spassrekorde", "totems", "trupp", "waldklein", "waldwunsch", "wanderstempel", "witzbaum", "wuensche", "zeitkapsel", "zonentor", "campstreit"]
const KLEIN_NAH := 15.0
const KLEIN_WEIT := 60.0


var gesucht := false
var funken: Array = []    # Rauch, Funken, Blätter (main._perf_knoten)
var funken_t := 0.0


## Runde 214: Funken und Rauch rechnet der Prozessor, auch wenn sie so weit weg sind, dass Godot sie gar nicht zeichnet. Dort stehen sie jetzt still
func _funken(delta: float) -> void:
	funken_t -= delta
	if funken_t > 0.0:
		return
	funken_t = 0.4
	var cam: Camera3D = main.get_viewport().get_camera_3d()
	if cam == null:
		return
	for i in range(funken.size() - 1, -1, -1):
		if not is_instance_valid(funken[i]):
			funken.remove_at(i)
			continue
		var f: CPUParticles3D = funken[i]
		if f.is_inside_tree():
			var modus := Node.PROCESS_MODE_DISABLED if f.global_position.distance_to(cam.global_position) > f.visibility_range_end + 6.0 else Node.PROCESS_MODE_INHERIT
			if f.process_mode != modus:
				f.process_mode = modus
	for g: Array in gebremst:
		if g[3] > 0 and is_instance_valid(g[0]):
			var ort = g[0].get("node")
			g[3] = klein_takt(ort.global_position.distance_to(cam.global_position)) if is_instance_valid(ort) and ort is Node3D and ort.is_inside_tree() else 2


func klein_takt(weit: float) -> int:
	return 1 if weit < KLEIN_NAH else (2 if weit < KLEIN_WEIT else 4)


func takten(delta: float) -> void:
	if probe != 1:
		_funken(delta)
	if not gesucht:
		gesucht = true
		for n: Node in main.find_children("*", "", true, false):
			var datei: String = (n.get_script() as Script).resource_path.get_file().get_basename() if n.get_script() and n.is_processing() else ""
			if datei in NEBENBEI or probe != 1 and datei in KLEIN:
				n.set_process(false)
				gebremst.append([n, 0.0, datei in NUR_CAMP, 2 if datei in KLEIN else 0])  # hinten: jedes wievielte Bild (0 = wie jedes)
	var jedes := 1 if int(main.cfg.quality) > 0 and int(main.cfg.spar) == 0 else (3 if int(main.cfg.spar) >= 3 else 2)
	var weg: bool = main.players_node.get_child_count() == 1 and main.local_player != null and main._dist_c(main.local_player.global_position) > CAMP_WEIT
	bild_nr += 1
	for i in gebremst.size():
		var g: Array = gebremst[i]
		g[1] += delta
		var n: int = jedes if g[3] == 0 or jedes == 1 else (1 if g[3] == 1 else maxi(jedes, g[3]))
		if g[1] >= 0.1 if weg and g[2] else (i + bild_nr) % n == 0:
			if is_instance_valid(g[0]) and g[0].can_process():
				g[0]._process(g[1])
			g[1] = 0.0


# ---------------------------------------------------------------- Ferne Bäume

func _stoffe() -> Array:
	if fern.is_empty() and main.leaf_shader:
		for m: ShaderMaterial in [main.leaf_shader, main.bark_shader]:
			var sh := Shader.new()
			sh.code = m.shader.code.replace("shader_type spatial;", "shader_type spatial;\n#define FERN")
			var neu := ShaderMaterial.new()
			neu.shader = sh
			fern.append(neu)
	return fern


## Aus main._stream_chunks: jedes Bild die Farben und den Wind der echten Stoffe übernehmen, alle 0,15 s nah und fern neu aufteilen
func baeume(cp: Vector3, teilen: bool) -> void:
	var st := _stoffe()
	if st.is_empty():
		return
	for k in 2:
		var echt: ShaderMaterial = [main.leaf_shader, main.bark_shader][k]
		for w in WERTE[k]:
			var v = echt.get_shader_parameter(w)
			if v != st[k].get_shader_parameter(w):
				st[k].set_shader_parameter(w, v)
	if not teilen:
		return
	saum.tick(cp)
	if main.plants_root and main.plants_root.visible:
		_pflanzen(cp)
	var oben: bool = main.leaf_shader.get_shader_parameter("mob_fade") == 2  # von oben ist rund um die Figur alles offen, auch die Stämme
	var grenze := NAH if oben else NAH_HINTEN
	for key in main.chunk_vis:
		var ck: Dictionary = main.chunk_vis[key]
		var weg := _weg(key, cp)
		var ist: bool = weg.length() > grenze
		var stand := [ist, ist or not oben, weg.length() > SCHATTEN_WEIT[int(int(main.cfg.spar) > 1)], false]  # Laub, Rinde: ohne discard? Ohne Schatten? Einfache Form?
		var alt: Array = ck.get("fern", [false, false, false, false])
		stand[3] = weg.length() > WEIT_AB - (4.0 if alt[3] else 0.0)  # 4 m Spiel, sonst wechselt es an der Grenze hin und her
		if ck.has("fern") and alt == stand:
			continue
		ck["fern"] = stand
		if alt[3] != stand[3]:
			for form in ck.mm:
				ck.mm[form].mesh = main.baum_mesh[form + "Weit"] if stand[3] else main.baum_mesh[form]
		for mmi: MultiMeshInstance3D in ck.inst:
			if not mmi.has_meta("schatten"):
				mmi.set_meta("schatten", mmi.cast_shadow)
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if stand[2] else mmi.get_meta("schatten")
			var rinde: bool = mmi.material_override == main.bark_shader or mmi.material_override == st[1]
			mmi.material_override = st[int(rinde)] if stand[int(rinde)] else (main.bark_shader if rinde else main.leaf_shader)


## Vom Blick bis zum Rand eines Blocks
func _weg(key: Vector2i, cp: Vector3) -> Vector2:
	var halb: float = main.CHUNK * 0.5
	return Vector2(maxf(0.0, absf((key.x + 0.5) * main.CHUNK - cp.x) - halb), maxf(0.0, absf((key.y + 0.5) * main.CHUNK - cp.z) - halb))


func _pflanzen(cp: Vector3) -> void:
	for key in main.plant_vis:
		var block: Array = main.plant_vis[key]
		if block.is_empty():
			continue
		var war: bool = block[0].has_meta("weit")
		var ist := _weg(key, cp).length() > WEIT_AB_UNTEN - (3.0 if war else 0.0)
		if ist == war:
			continue
		for mmi: MultiMeshInstance3D in block:
			if ist:
				mmi.set_meta("weit", true)
			else:
				mmi.remove_meta("weit")
			mmi.multimesh.mesh = main.glb_mesh(main.unterholz.GLB, mmi.get_meta("form") + ("Weit" if ist else ""))


## Kontrollbilder (--handybild)
func posen() -> void:
	var schmiede_zu := func():  # h198_glut hält das Schmieden an, sonst zeigt jedes Bild danach nur die Glut
		main.schmiede2.frei = false
		main.schmiede2._ende()
	var weg: Vector3 = main.station_pos.muehle + Vector3(4, 0.6, 8.5)
	main.shot_posen.append(["h201_grafik", func():
		schmiede_zu.call()
		main._pose(weg, weg + Vector3(-3, 0, -6), -0.1)
		main.einst_tab = 0
		main.open_overlay("einstellungen")])
	main.shot_posen.append(["h201_ruckel", func():
		var ru: Node = main.komfort.ruckel
		main.open_overlay("")
		ru.schalten(true)
		await main.get_tree().create_timer(4.0).timeout
		ru.schalten(false)])
	for w in ["ich", "dritte", "oben", "camp_oben", "schmiede", "insel", "mine"]:
		main.shot_posen.append(["h202_" + w, func():
			schmiede_zu.call()
			main.open_overlay("")
			var lp: Node3D = main.local_player
			main.sicht_oben(w.ends_with("oben"))
			if lp.first_person != (w == "ich"):
				lp._toggle_view() if lp.has_method("_toggle_view") else lp.set("first_person", w == "ich")
			var sm: Node3D = main.station_nodes.schmiede
			var orte := {"camp_oben": main.CENTER + Vector3(4, 0, 4), "schmiede": sm.global_transform * Vector3(0, 0, -5), "insel": main.DOCK_END + Vector3(0, 0, -2), "mine": main.mine_door() + main.mine_dir() * 4.0}
			main.teleport_to(orte.get(w, main._flat(main._at_q(0.6, (main.ZR[0] + main.ZR[1]) * 0.5))))
			if w == "schmiede":
				lp.yaw = PI
			await main.get_tree().create_timer(3.0).timeout])
	main.shot_posen.append(["h202_test", func():
		main.open_overlay("")
		await main.komfort.handytest.starten()
		print(main.komfort.handytest.text())])
	main.shot_posen.append(["h201_ziel_zu", func():
		main.open_overlay("")
		main.hud2.quests.gleich_s = INF])
	main.shot_posen.append(["h201_ziel_auf", func(): main.hud2.quests.tippen()])


# ---------------------------------------------------------------- Prüfung

func selbsttest() -> Array:
	var f := []
	var alt: Dictionary = main.cfg.duplicate()
	main.cfg.merge(start_werte(), true)
	_neu(0.0)
	warte = RUHE
	ruhig = 0.0
	seit_hoch = INF
	var lauf := func(schritt: float, sekunden: float) -> Array:
		_neu(0.0)
		for i in int(sekunden / schritt):
			tick(schritt, true)
		return [int(main.cfg.quality), int(main.cfg.spar)]
	var ist := [lauf.call(1.0 / 40.0, 3.5), lauf.call(1.0 / 60.0, 30.0), lauf.call(1.0 / 60.0, 45.0), lauf.call(1.0 / 40.0, 5.0), lauf.call(1.0 / 60.0, 100.0), lauf.call(1.0 / 20.0, 12.0),
		lauf.call(1.0 / 60.0, 3400.0)]
	if ist != [[0, 1], [0, 1], [0, 0], [0, 1], [0, 1], [0, 3], [1, 0]]:
		f.append("handytempo Automatik " + str(ist))
	if lauf.call(1.0 / 20.0, 2.4) != [0, 0] or lauf.call(1.0 / 60.0, 900.0) != [0, 0]:
		f.append("handytempo springt hin und her")
	_neu(0.0)
	tick(2.0, true)  # ein einzelner Hänger
	for i in 200:
		tick(1.0 / 60.0, true)
	if [int(main.cfg.quality), int(main.cfg.spar)] != [0, 0]:
		f.append("handytempo: ein Hänger senkt die Grafik")
	waehlen(3)
	if lauf.call(1.0 / 15.0, 4.6) != [2, 3] or main.env_res and main.env_res.glow_enabled:
		f.append("handytempo: bei 15 Bildern zu langsam %s" % str([main.cfg.quality, main.cfg.spar]))
	waehlen(3)
	if main.cfg.auto_q or lauf.call(0.05, 20.0) != [2, 3] or auto_name() != 3 or lauf.call(1.0 / 60.0, 3000.0) != [2, 0]:
		f.append("handytempo: selbst gewählt bleibt nicht")
	gang = 0
	schirm_hz = 120.0
	waehlen(3)
	lauf.call(1.0 / 44.0, 20.0)
	var takt := [gang, main._fps_grenze(120.0)]
	lauf.call(1.0 / 40.0, 200.0)
	takt.append(gang)
	for i in 40 * 130:  # nach fünf ruhigen Minuten versucht er es schneller ...
		if gang == 40:
			tick(1.0 / 40.0, true)
	takt.append(gang)
	lauf.call(1.0 / 44.0, 9.0)   # ... und geht zurück, wenn es nicht reicht
	takt.append(gang)
	takt.append(int(main.cfg.spar))
	lauf.call(1.0 / 39.0, 30.0)  # hält ihn: nichts ändert sich
	takt.append(int(main.cfg.spar))
	lauf.call(1.0 / 28.0, 16.0)  # erst weniger Bild, dann der langsamere Takt
	takt.append_array([gang, int(main.cfg.spar), physik()])
	leise = true
	takt.append_array([main._fps_grenze(120.0), physik()])
	leise = false
	gang = 0
	main.cfg.takt = 40
	gemerkt()
	takt.append(gang)
	if takt != [40, 40, 40, 60, 40, 0, 0, 30, 3, 30, 30, 30, 40]:
		f.append("handytempo: Takt %s" % [takt])
	schirm_hz = 0.0
	gang = 0
	main.cfg.merge(alt, true)
	warte = RUHE
	_neu(-8.0)
	main._apply_settings()
	main._save_settings()
	if main.mobile:
		f.append_array(saum.selbsttest())
	for form in main.baum_mesh.keys():
		if not form.ends_with("Weit") and (not main.baum_mesh.has(form + "Weit") or main.baum_mesh[form + "Weit"] == null):
			f.append("handytempo: keine Form für die Ferne: " + form)
	if [klein_takt(3.0), klein_takt(30.0), klein_takt(300.0)] != [1, 2, 4] or KLEIN.any(func(k): return k in NEBENBEI or not ResourceLoader.exists("res://%s.gd" % k)):
		f.append("handytempo: Nebensachen falsch eingeteilt")
	if not _stoffe().is_empty() and not (main.leaf_shader.shader.code.contains("#ifndef FERN") and main.leaf_shader.shader.code.contains("#define HANDY")):
		f.append("handytempo: Laub ohne FERN-Schalter")
	return f
