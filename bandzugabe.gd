extends "res://spassort.gd"
## Runde 219: die ungeplante Zugabe. Lief ein Lied richtig gut, geht manchmal plötzlich das Licht aus. Das Publikum stampft und ruft "ZU-GA-BE!",
## bis die Band ein kurzes Überraschungs-Lied anfängt. Im Hut landet dann doppelt so viel. Nach dem allerersten guten Lied kommt sie sicher, danach
## nur ab und zu. Der Host würfelt, gemerkt wird main.prog.bandzugabe = so oft gab es schon eine.

const SATZ := preload("res://bandsatz.gd")
const GUT := 0.7                # so viele von allen Scheiben muss einer getroffen haben
const OFT := 0.3
const SPAET := 5                # nach so vielen guten Liedern ohne Zugabe kommt sie sicher
const WARTE_S := 2.4            # so lange sieht man noch die Karte mit den Sternen
const DUNKEL_S := 7.6
const RUF_S := 0.95             # je Ruf: ZU, GA, BE und einmal Luft holen
const RUFE := ["ZU", "ZU - GA", "ZU - GA - BE!", ""]
const KURZ_MS := 60000

var gut_key := -1               # Host: Lied, das gut lief
var warte := 0.0
var ohne := 0                   # Host: gute Lieder seit der letzten Zugabe
var zug_key := -1               # Beginn vom Zugabe-Lied
var dunkel := 0.0               # so lange ist es noch dunkel
var ruf_i := -1
var decke: ColorRect
var aus_key := -1


# ---------------------------------------------------------------- Host

## Aus bandheld.ergebnis: so gut war jemand
func fertig(_s: int, q: float, ganz: bool) -> void:
	if ganz and q >= GUT and gut_key != fk.bandheld.lied_da[1]:
		gut_key = fk.bandheld.lied_da[1]
		warte = WARTE_S


## In der Zugabe liegt im Hut das Doppelte (bandhut.gd)
func mal() -> float:
	return 2.0 if zug_key >= 0 and zug_key == fk.bandheld.lied_da[1] else 1.0


## Kommt jetzt eine? wurf: 0 bis 1
func kommt(wurf: float) -> bool:
	return int(main.prog.get("bandzugabe", 0)) == 0 or ohne >= SPAET or wurf < OFT


func laeuft() -> bool:
	return dunkel > 0.0


func _host(delta: float) -> void:
	var b: Node = fk.bandheld
	if zug_key >= 0 and aus_key != zug_key and not main.juke.playing:   # die Zugabe ist zu Ende
		aus_key = zug_key
		if not b.wer.is_empty():
			main.prog["bandzugabe"] = int(main.prog.get("bandzugabe", 0)) + 1
			main.sync_prog.rpc(main.prog)
			aus.rpc(int(main.prog.bandzugabe))
	if gut_key < 0:
		return
	if main.juke.playing or b.wer.is_empty() or b.uebt != 0 or b.lied_da[1] != gut_key or gut_key == zug_key:
		if not main.juke.playing or b.lied_da[1] != gut_key:
			gut_key = -1
		return
	warte -= delta
	if fk.bandwahl.sucht != 0:   # wer schon ein Lied aussucht, dem nimmt das Publikum die Wahl nicht weg
		gut_key = -1
		return
	if warte > 0.0 or b.fremd() or main.band_pause():
		return
	gut_key = -1
	if kommt(randf()):
		ohne = 0
		los.rpc()
	else:
		ohne += 1


## Ein kurzes Lied, das nicht gerade schon dran war
func lied() -> int:
	var b: Node = fk.bandheld
	var l: Array = b.lieder()
	var best := -1
	var kurz := INF
	for k in 5:
		var i := randi() % mini(l.size(), b.FEST)
		if l[i] == b.lied_da[0]:
			continue
		var n: PackedInt32Array = b._noten(i)
		var ende: int = n[n.size() - 2] + n[n.size() - 1]
		if ende > 18000 and ende < kurz:
			kurz = ende
			best = i
		if kurz < KURZ_MS:
			break
	return best if best >= 0 else 0


func _anfangen() -> void:
	var b: Node = fk.bandheld
	if b.wer.is_empty() or main.juke.playing:
		return
	var i := lied()
	main.play_song_z.rpc(b.lieder()[i], SATZ.packen(b._noten(i)), "Publikum", 0)
	beginnt.rpc(main.juke.start_ms if multiplayer.is_server() else 0)


# ---------------------------------------------------------------- Alle Rechner

@rpc("authority", "call_local", "reliable")
func los() -> void:
	dunkel = DUNKEL_S
	ruf_i = -1
	if headless or not fk.bandheld.spiele:
		return
	fk.bandheld.anzeige.art_t = 0.0
	fk.bandheld.anzeige.karte_t = minf(fk.bandheld.anzeige.karte_t, 0.25)
	main.play_sfx("klack", null, -2.0, 0.6)
	main.play_sfx("st_ohh", main.drum_p, -4.0)


@rpc("authority", "call_local", "reliable")
func beginnt(_ms: int) -> void:
	zug_key = main.juke.start_ms
	dunkel = 0.0
	if headless or not fk.bandheld.spiele:
		return
	fk.bandshow.sagen(tr("Zugabe! Im Hut landet das Doppelte."))
	fk.bandpogo.toben(5.0)
	fk.bandshow.feuerwerk(4)
	main.play_sfx("applaus", main.drum_p, -1.0)


@rpc("authority", "call_local", "reliable")
func aus(n: int) -> void:
	if headless or not fk.bandheld.spiele:
		return
	fk.bandshow.sagen(tr("Eure erste Zugabe! Das Publikum will gar nicht nach Hause.") if n == 1 else tr("Das war eure Zugabe Nummer %d!") % n)
	fk.bandpogo.toben(6.0)
	fk.bandpogo.rad_los()
	fk.bandshow.feuerwerk(4)
	main.play_sfx("applaus", main.drum_p, 0.0, 0.95)


func fuer_neue(id: int) -> void:
	if laeuft():
		los.rpc_id(id)


func _process(delta: float) -> void:
	if main == null or not main.in_game or fk.bandheld == null or main.juke == null or main.prog.is_empty():
		return
	var host: bool = multiplayer.is_server()
	if host:
		_host(delta)
	if dunkel > 0.0:
		dunkel -= delta
		if dunkel <= 0.0 and host:
			_anfangen()
	if headless or not fk.bandheld.spiele:
		if decke:
			decke.visible = false
		return
	if decke == null and dunkel <= 0.0:
		return
	_dunkel()


## Es wird dunkel, nur die Leuchtstäbe im Publikum bleiben. Alle stampfen im selben Takt
func _dunkel() -> void:
	if decke == null:
		var l := CanvasLayer.new()
		l.layer = 2
		add_child(l)
		decke = ColorRect.new()
		decke.set_anchors_preset(Control.PRESET_FULL_RECT)
		decke.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.add_child(decke)
	var t := DUNKEL_S - dunkel
	var stark := smoothstep(0.0, 0.25, t) * smoothstep(0.0, 0.3, dunkel) if dunkel > 0.0 else 0.0
	decke.visible = stark > 0.0
	decke.color = Color(0.01, 0.01, 0.05, 0.62 * stark)
	fk.bandheld.ruhe.saal.licht.light_energy = lerpf(1.9, 0.25, stark)
	if dunkel <= 0.0:
		return
	var i := int((t - 0.9) / RUF_S)
	if t > 0.9 and i != ruf_i:
		ruf_i = i
		if i % 4 < 3:
			fk.bandshow.beben(0.5 + 0.25 * (i % 4))
			main.play_sfx("fass", main.drum_p, -2.0, 0.8)
			main.play_sfx("klatsch", main.drum_p, -6.0, 0.9 + 0.1 * (i % 4))
		if i % 4 == 2:
			main.play_sfx("applaus", main.drum_p, -10.0, 1.3)
	fk.bandpogo.wild = maxf(fk.bandpogo.wild, 0.8)


## Aus bandheld_bild.gd. true: die Mitte oben ist belegt
func rufen(a: Control, g: Vector2) -> bool:
	if dunkel <= 0.0:
		return false
	var t := DUNKEL_S - dunkel - 0.9
	var m := Vector2(g.x * 0.5, g.y * 0.24)
	if t < 0.0:
		a._text(tr("Nanu? Wer hat das Licht ausgemacht?"), m, 28, a.CREME, true)
		return true
	var q := fmod(t, RUF_S) / RUF_S
	a._text(tr(RUFE[int(t / RUF_S) % 4]), m, int(lerpf(76.0, 58.0, q)), a.GOLD, true)
	a._text(tr("Das Publikum lässt euch nicht gehen!"), m + Vector2(0, 46), 22, a.CREME, true)
	return true


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var b: Node = fk.bandheld
	if main.band_pause() or b.fremd() or not b.wer.is_empty() or main.juke.playing and not main.juke.auto:
		return f
	var ich: int = main._my_id()
	var merk := [main.prog.get("bandzugabe"), b.wer, b.lied_da, ohne]
	main.juke.stop()
	gut_key = -1   # Reste vom Test der Notenbahn
	zug_key = -1
	main.prog.erase("bandzugabe")
	b.wer = {ich: [0, 0, 0, 0]}
	b.lied_da = ["Prüfung", 1234]
	fertig(ich, 0.5, true)
	if gut_key >= 0:
		f.append("bandzugabe: kommt auch nach einem schlechten Lied")
	fertig(ich, 0.9, true)
	_host(WARTE_S + 0.1)
	if not laeuft() or not b.fremd():
		f.append("bandzugabe: die erste kommt nicht")
	dunkel = 0.0
	_anfangen()
	if not main.juke.playing or zug_key != main.juke.start_ms:
		f.append("bandzugabe: das Lied fängt nicht an")
	b.lied_da = [main.juke.title, main.juke.start_ms]
	if mal() != 2.0:
		f.append("bandzugabe: zählt nicht doppelt")
	main.juke.stop()
	_host(0.1)
	_host(0.1)
	if int(main.prog.get("bandzugabe", 0)) != 1 or kommt(0.99) or not kommt(0.1):
		f.append("bandzugabe: gezählt %s" % main.prog.get("bandzugabe"))
	b.wer = merk[1]
	b.lied_da = merk[2]
	ohne = merk[3]
	gut_key = -1
	zug_key = -1
	if merk[0] == null:
		main.prog.erase("bandzugabe")
	else:
		main.prog["bandzugabe"] = merk[0]
	return f


func posen() -> void:
	main.shot_posen.append(["bz_dunkel", func():
		await fk.bandheld._szene(3, 15200.0)
		await get_tree().create_timer(1.0).timeout
		main.juke.stop()
		los()
		dunkel = DUNKEL_S - 0.9 - RUF_S * 2.3
		await get_tree().create_timer(0.4).timeout
		set_process(false)])
