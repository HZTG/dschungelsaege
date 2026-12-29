extends "res://spassort.gd"
## Runde 207 "Und jetzt?": Nach jedem Lied an der Notenbahn (bandheld.gd) stehen drei Knöpfe unter der Ergebnis-Karte: Noch einmal, Aussuchen,
## Überrasch uns. Wer zuerst drückt, bestimmt, alle sehen seinen Namen. Drückt keiner, geht es wie immer von selbst weiter.
## Fritz' Wunschliste und die Gäste vom Wunsch-Abend kommen beim Weiterspielen und bei der Überraschung zuerst dran, danach Lieder, die heute noch
## keiner gespielt hat. Der Host entscheidet (req), gemerkt wird nichts Neues: "heute" ist der Tages-Zähler vom Trinkgeld (bandhut.gd).

const FRIST := 10.0         # so lange ist Zeit, dann spielt die Band von selbst weiter
const SUCH_S := 45.0        # spielen mehrere mit, wartet die Band höchstens so lange, bis einer ausgesucht hat
const SPERRE := 0.9         # wer am Ende vom Lied noch hämmert, drückt nichts aus Versehen
const TEXT_S := 4.5
enum {NOCHMAL, AUSSUCHEN, ZUFALL, ZURUECK}
const KNOPF := [["Noch einmal", "kn_drehen"], ["Aussuchen", "f_buch"], ["Überrasch uns", "f_stern"]]
const UM := ["Gegeneinander spielen", "Zusammen spielen"]
const TASTEN := {KEY_1: NOCHMAL, KEY_2: AUSSUCHEN, KEY_3: ZUFALL, KEY_KP_1: NOCHMAL, KEY_KP_2: AUSSUCHEN, KEY_KP_3: ZUFALL}
const PAD := {JOY_BUTTON_X: NOCHMAL, JOY_BUTTON_A: AUSSUCHEN, JOY_BUTTON_B: ZUFALL}

var sucht := 0              # dieser Spieler sucht gerade aus, 0 = keiner
var seit := 0.0             # so lange stehen die Knöpfe schon da
var text := ""              # "Mia will das Lied noch einmal spielen."
var text_t := 0.0
var liste := false          # mein Fenster zum Aussuchen ist offen


## Stehen die drei Knöpfe gerade da?
func da() -> bool:
	var b: Node = fk.bandheld
	return b.spiele and b.ueb == null and not main.juke.playing and str(b.lied_da[0]) != "" and not b.fremd()


func bereit_zum_druecken() -> bool:
	return da() and seit > SPERRE and sucht == 0 and main.overlay_kind == ""


# ---------------------------------------------------------------- Host

## So lange wartet die Band nach einem Lied (bandheld._host)
func frist() -> float:
	var b: Node = fk.bandheld
	if sucht != 0 and not b.wer.has(sucht):
		gewaehlt.rpc(0, ZURUECK, "")
	if sucht != 0:
		return SUCH_S if b.wer.size() > 1 else INF
	return FRIST if str(b.lied_da[0]) != "" else b.PAUSE_S


## Nummer eines Liedes, das heute noch keiner gespielt hat, der hier steht. Waren schon alle dran, eins von den seltensten
func zufall() -> int:
	var l: Array = fk.bandheld.lieder()
	var wer: Array = fk.bandheld.wer.keys() if not fk.bandheld.wer.is_empty() else main.players_node.get_children().map(func(p): return p.peer_id)
	var oft: Array = l.map(func(t): return wer.reduce(func(n, s): return n + fk.heute_n(s, "hut" + str(t)), 0))
	var frei := range(l.size()).filter(func(i): return l[i] != fk.bandheld.lied_da[0])
	var wenig: int = frei.reduce(func(m, i): return mini(m, oft[i]), 1 << 30)
	return frei.filter(func(i): return oft[i] == wenig).pick_random()


@rpc("any_peer", "call_local", "reliable")
func req(was: int, titel: String) -> void:
	if multiplayer.is_server():
		waehlen(main._sender(), was, titel)


func waehlen(s: int, was: int, titel: String) -> bool:
	var b: Node = fk.bandheld
	if not b.wer.has(s) or main.juke.playing or b.uebt != 0 or b.fremd() or main.band_pause() or str(b.lied_da[0]) == "" or was < NOCHMAL or was > ZURUECK:
		return false
	if sucht != 0 and sucht != s and b.wer.has(sucht):
		main._tell(s, "%s sucht gerade ein Lied aus." % main._pname(sucht))
		return false
	b.pause_t = 0.0
	match was:
		NOCHMAL:
			var t: String = b.lied_da[0]
			gewaehlt.rpc(s, was, t)
			main.play_song_z.rpc(t, main.juke.SATZ.packen(b.BN.laenger(main.juke.daten)), main._pname(s), 0)
		AUSSUCHEN:
			var i: int = b.lieder().find(titel)
			gewaehlt.rpc(s, was, titel if i >= 0 else "")
			if i >= 0:
				b._spiel_lied(i, s)
		ZUFALL:
			gewaehlt.rpc(s, was, "")
			b.weiter(s)
		ZURUECK:
			if sucht == s:
				gewaehlt.rpc(0, was, "")
	return true


func fuer_neue(id: int) -> void:
	if sucht != 0:
		gewaehlt.rpc_id(id, sucht, AUSSUCHEN, "")


# ---------------------------------------------------------------- Alle Rechner

@rpc("authority", "call_local", "reliable")
func gewaehlt(s: int, was: int, titel: String) -> void:
	sucht = s if was == AUSSUCHEN and titel == "" else 0
	seit = SPERRE
	if headless or was == ZURUECK:
		return
	var nm: String = main.SPRACHE.verdecken(main._pname(s))
	match was:
		NOCHMAL:
			text = tr("%s will das Lied noch einmal spielen.") % nm
		AUSSUCHEN:
			text = "" if titel == "" else tr("%s hat ausgesucht: %s") % [nm, tr(titel)]
		ZUFALL:
			text = tr("%s will eine Überraschung.") % nm
	text_t = TEXT_S
	if sucht == main._my_id() and fk.bandheld.spiele:
		_liste_zeigen(true)
		main.open_overlay("fk_" + str(name))
	else:
		main.play_sfx("ping", null, -8.0, 1.2)


## An der Notenbahn sind die Fenster sonst ausgeblendet (bandheld._los), für die Lieder-Liste tauschen Fenster und Bahn-Anzeige den Platz
func _liste_zeigen(an: bool) -> void:
	liste = an
	if fk.bandheld.spiele and fk.bandheld.ebene:
		main.ui_root.visible = an
		fk.bandheld.ebene.visible = not an


func druecken(i: int) -> bool:
	if not bereit_zum_druecken():
		return false
	req.rpc_id(1, i, "")
	return true


## bandheld._input fragt zuerst hier: solange die Knöpfe da stehen, gehören 1, 2 und 3 ihnen
func eingabe(e: InputEvent) -> bool:
	if not da() or not e.is_pressed() or e.is_echo():
		return false
	var i := -1
	if e is InputEventKey:
		i = TASTEN.get(e.physical_keycode if e.physical_keycode != 0 else e.keycode, -1)
	elif e is InputEventJoypadButton:
		i = PAD.get(e.button_index, -1)
	if i < 0 and (e is InputEventKey and e.physical_keycode in [KEY_4, KEY_KP_4] or e is InputEventJoypadButton and e.button_index == JOY_BUTTON_Y):
		return umschalten()
	if i >= 0:
		druecken(i)
	return i >= 0


## Runde 215: zu zweit gibt es einen vierten Knopf, zusammen oder gegeneinander (bandkampf.gd)
func zu_zweit() -> bool:
	return fk.bandheld.wer.size() > 1


func umschalten() -> bool:
	if zu_zweit() and bereit_zum_druecken():
		fk.bandkampf.req_modus.rpc_id(1, 1 - fk.bandkampf.modus)
	return zu_zweit()


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.juke == null:
		return
	text_t = maxf(0.0, text_t - delta)
	var an := da()
	if an:
		seit += delta
	elif seit > 0.0:
		seit = 0.0
		if fk.bandheld.anzeige:  # das nächste Lied kommt schon: die Karte geht zur Seite
			fk.bandheld.anzeige.karte_t = minf(fk.bandheld.anzeige.karte_t, 0.25)
	if sucht != 0 and (main.juke.playing or not fk.bandheld.wer.has(sucht)):   # auch beim Host, der selbst nicht mitspielt: sonst wartet die Band nicht
		sucht = 0
	if liste and (main.overlay_kind != "fk_" + str(name) or not an):
		_liste_zeigen(false)
		if main.overlay_kind == "fk_" + str(name):
			main.open_overlay("")
		elif an and sucht == main._my_id():
			req.rpc_id(1, ZURUECK, "")
	if an and sucht != 0 and fk.bandheld.anzeige and fk.bandheld.anzeige.karte_t > 0.0:
		fk.bandheld.anzeige.karte_t = maxf(fk.bandheld.anzeige.karte_t, 1.0)


func fill() -> void:
	fk.bandheld.lieder_liste("Tipp auf das Lied, das ihr spielen wollt." if main.mobile else "Klick auf das Lied, das ihr spielen wollt.", -1, func(i):
		_liste_zeigen(false)
		req.rpc_id(1, AUSSUCHEN, str(fk.bandheld.lieder()[i]))
		main.open_overlay(""))


## Was von selbst käme, wenn keiner drückt
func danach() -> String:
	if not main.queue_view.is_empty():
		return tr("Gleich kommt der Wunsch von %s: %s") % [main.SPRACHE.verdecken(str(main.queue_view[0][1])), tr(str(main.queue_view[0][0]))]
	if fk.wunschabend.als_naechstes() >= 0:
		return tr("Gleich kommt ein Lied, das sich ein Gast wünscht.")
	return tr("Gleich kommt das nächste Lied von selbst.")


## Unter der Ergebnis-Karte, gemalt von bandheld_bild.gd. m = Mitte oben. Am Handy sind die Knöpfe echte große Tasten (touch.gd)
func zeichnen(c: Control, m: Vector2) -> void:
	var r := Rect2(m.x - 285.0, m.y, 570.0, 70.0 if main.mobile or sucht != 0 else 176.0 if zu_zweit() else 124.0)
	c.draw_style_box(main.guistil.brett(), r)
	var y := r.position.y + 36.0
	if sucht != 0:
		c._text(tr("%s sucht gerade ein Lied aus ...") % main.SPRACHE.verdecken(main._pname(sucht)) + ".".repeat(int(seit * 2.0) % 3), Vector2(m.x, y + 6.0), 21, c.GOLD, true)
		return
	c._text(danach(), Vector2(m.x, y), 17, c.CREME, true)
	c.draw_rect(Rect2(r.position.x + 28.0, y + 10.0, 514.0, 6.0), Color(0.2, 0.11, 0.05))
	c.draw_rect(Rect2(r.position.x + 28.0, y + 10.0, 514.0 * clampf(1.0 - seit / FRIST, 0.0, 1.0), 6.0), c.GOLD)
	if main.mobile:
		return
	for i in KNOPF.size() + (1 if zu_zweit() else 0):
		var k := Rect2(r.position.x + 24.0 + i * 176.0, y + 26.0, 170.0, 46.0) if i < 3 else Rect2(r.position.x + 24.0, y + 78.0, 522.0, 46.0)
		c.draw_style_box(main.guistil.leiste_sb(seit < SPERRE + 0.4 and seit > SPERRE), k)
		c.draw_style_box(main.guistil.taste_sb(), Rect2(k.position + Vector2(6, 6), Vector2(34, 34)))
		c._text(str(i + 1), k.position + Vector2(23, 31), 21, c.GOLD, true)
		var t := tr(KNOPF[i][0] if i < 3 else UM[fk.bandkampf.modus])
		var breit: float = main.font_bold.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		c._text(t, k.position + Vector2(46, 29), mini(17, int(17.0 * (116.0 if i < 3 else 460.0) / maxf(1.0, breit))), c.CREME)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var b: Node = fk.bandheld
	var ich: int = main._my_id()
	if main.band_pause() or b.fremd() or not b.wer.is_empty():
		print("BANDWAHL: Band hat keine Zeit, nicht geprüft")
		return f
	var alt := [b.lied_da, main.prog.get("tag_limit"), main.song_queue.duplicate(), main.juke.daten]
	main.prog.erase("tag_limit")
	main.song_queue.clear()
	main.juke.stop()
	var l: Array = b.lieder()
	b.lied_da = [l[3], 1]
	b.wer = {ich: [0, 0, 0, 0], 78: [3, 1, 0, 0]}
	for i in l.size():  # alles war heute schon dran, nur 5 und 7 nicht
		if i != 5 and i != 7:
			fk.heute_plus(78 if i % 2 == 0 else ich, "hut" + str(l[i]))
	for n in 12:
		if not zufall() in [5, 7]:
			f.append("bandwahl: Zufall nimmt ein Lied von heute")
			break
	b.lied_da = [l[5], 1]
	if zufall() != 7:
		f.append("bandwahl: Zufall nimmt dasselbe Lied noch einmal")
	main.juke.daten = b._noten(5)
	if not waehlen(ich, AUSSUCHEN, "") or sucht != ich or frist() != SUCH_S:
		f.append("bandwahl: Aussuchen fängt nicht an")
	_process(0.1)
	_process(0.1)
	if not b.spiele and sucht != ich:
		f.append("bandwahl: der Host spielt nicht mit und vergisst, wer aussucht")
	if waehlen(78, NOCHMAL, "") or main.juke.playing:
		f.append("bandwahl: der Zweite redet dazwischen")
	if not waehlen(ich, ZURUECK, "") or sucht != 0 or frist() != FRIST:
		f.append("bandwahl: Zurück geht nicht")
	if not waehlen(78, NOCHMAL, "") or main.juke.title != l[5] or not main.juke.playing:
		f.append("bandwahl: Noch einmal spielt %s" % main.juke.title)
	if waehlen(ich, ZUFALL, ""):
		f.append("bandwahl: mitten im Lied")
	main.juke.stop()
	if not waehlen(ich, AUSSUCHEN, str(l[9])) or main.juke.title != l[9]:
		f.append("bandwahl: ausgesucht, aber es spielt %s" % main.juke.title)
	main.juke.stop()
	main.song_queue.append({"t": "Wunsch", "n": b._noten(1), "by": "Tom"})  # Fritz' Wunschliste geht vor
	if not waehlen(ich, ZUFALL, "") or main.juke.title != "Wunsch" or not main.song_queue.is_empty():
		f.append("bandwahl: der Wunsch von Tom geht unter (%s)" % main.juke.title)
	main.juke.stop()
	if waehlen(99, NOCHMAL, ""):
		f.append("bandwahl: wer nicht mitspielt, darf nicht bestimmen")
	main.open_overlay("")
	liste = false
	sucht = 0
	b.wer = {}
	b.lied_da = alt[0]
	b.pause_t = 0.0
	main.song_queue = alt[2]
	main.juke.daten = alt[3]
	if alt[1] == null:
		main.prog.erase("tag_limit")
	else:
		main.prog["tag_limit"] = alt[1]
	return f


func posen() -> void:
	var b: Node = fk.bandheld
	main.shot_posen.append(["bw_karte", func():
		await b._szene(b.SATZ.FRITZ, 15200.0)
		var l: RefCounted = b.bahnen[main._my_id()].l
		main.juke.stop()
		b.bild_t = -1.0
		b.pause_t = -999.0
		b.anzeige.ergebnis(l, str(b.lied_da[0]), false)
		b.anzeige.karte.merge({"st": 4, "p": 14850, "q": 88, "s": 47, "geld": tr("Trinkgeld: +%s Geld") % "1.240"}, true)
		await get_tree().create_timer(3.0).timeout])
	main.shot_posen.append(["bw_sucht", func():
		var p: Node3D = main._spawn_player(201)
		p.player_name = "Mia"
		p.global_position = main.dorf.spot_pos()
		b.wer[201] = [b.SATZ.TIKI, 1, 1, 0]
		b.anzeige.karte_t = 4.0
		b.pause_t = -999.0
		waehlen(201, AUSSUCHEN, "")
		await get_tree().create_timer(1.2).timeout])
	main.shot_posen.append(["bw_nochmal", func():
		b.pause_t = 0.0
		waehlen(201, NOCHMAL, "")
		await get_tree().create_timer(1.4).timeout])
	main.shot_posen.append(["bw_liste", func():
		main.juke.stop()
		b.pause_t = -999.0
		await get_tree().create_timer(1.5).timeout
		waehlen(main._my_id(), AUSSUCHEN, "")
		await get_tree().create_timer(1.2).timeout])
