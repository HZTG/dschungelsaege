extends "res://sonder_zweit.gd"
## Prüfung zu zweit (Runde 203): --host --port=7000 --netzzwei startet selbst Ada und Ben. Beide sehen am Erkundungs-Tor dieselbe Restzeit.
## Ben lädt 20 s ohne Antwort, hakt, geht am Handy in den Hintergrund und fliegt nie raus. Wer wirklich weg ist, ist es nach 8 s (NETZZWEI ...).

const LAHM_S := 20.0
const STAND_S := 12.0          # so lange stand Bens Spiel beim letzten Laden
const WEG_S := 10.0            # so lange darf es dauern, bis ein Absturz auffällt

const LEUCHTET := "main._player(%d).has_node(\"Leuchten\") and main._player(%d).has_node(\"Leuchten\")"
const TOR := "main.waechter.use([\"waechter\", \"tor\"])"

var text := ""                 # die Zeile im Erkundungs-Logbuch
var wechsel := 0.0             # wann sie zuletzt umsprang
var still_max := 0.0           # Host: so lange war Ben höchstens still
var geduld := 0.0              # Host: so lange hätte er beim Laden auf Ben gewartet
var ben := 0


func _init() -> void:
	lauf = "netzzwei"


func _ready() -> void:
	super()
	_nach_oben.call_deferred()   # überlebt das Neuladen, wenn jemand rausfliegt und wiederkommt


func _process(_d: float) -> void:
	if not is_instance_valid(main):
		main = get_tree().current_scene
		if main and main.get("name_edit") and rolle > 0:
			main.name_edit.text = ["", "Ada", "Ben"][rolle]   # sonst heißt er im neuen Menü irgendwie
	if rolle == 2 and main and main.get("menues") and not has_meta("geladen") and not is_instance_valid(main.menues.lade_ebene):   # das Ladebild steht schon vor dem Verbinden
		main.menues.lade_ebene = CanvasLayer.new()
		main.netzwelt._ladezeit_merken(STAND_S)
	if main == null or not main.get("in_game") or main.local_player == null:
		return
	if rolle == 2 and not has_meta("geladen") and main.players_node.get_child_count() > 1:   # wie ein langsames Handy hinter dem Ladebild
		set_meta("geladen", true)
		await _warte(0.5)
		OS.delay_msec(int(LAHM_S * 1000.0))
		main.menues.lade_ebene.free()
	if not is_instance_valid(main) or not main.in_game:
		return
	if main.berufe and main.berufe.erk and main.prog.has("hw"):
		var neu: String = main.berufe.erk.logbuch_text()
		if neu != text:
			text = neu
			wechsel = Time.get_unix_time_from_system()
	var p = main._player(ben) if ben != 0 else null
	if p:
		still_max = maxf(still_max, p.stille)
		if p.laedt:
			geduld = p.geduld


func schlaf(sek: float, hinten: bool) -> void:
	if hinten:
		main.netzwelt.notification(NOTIFICATION_APPLICATION_PAUSED)
	OS.delay_msec(int(sek * 1000.0))


func _weg_nach(id: int, was: String) -> void:
	while main._player(id) and main._player(id).stille < 0.3:   # erst jetzt ist er wirklich still
		await _warte(0.05)
	var t0 := Time.get_ticks_msec()
	await _bis(was, func(): return main._player(id) == null, 40.0)
	var sek := (Time.get_ticks_msec() - t0) / 1000.0
	_pruef(sek < WEG_S and not id in multiplayer.get_peers(), "%s nach %.1f s" % [was, sek])


func _host() -> void:
	fk = main.funktionen
	main.unlocked_zone = 7   # fünf Wächter sind gefallen, das Nebel-Tor ist offen
	main._send_team(0, "")
	var ada: int = await _dazu("ada", "Ada", 1)
	if ada == 0:
		return
	await _bis("Ada ist bereit", func(): return pid.has(ada) and not main._player(ada).laedt, 30.0)
	await _uhr(ada)
	for id in [1, ada]:
		fk.buff(id, "leucht", 900.0)
	# Ben lädt lange
	ben = await _dazu("ben", "Ben", 2)
	if ben == 0:
		return
	await _bis("Ben hat fertig geladen", func(): return pid.has(ben) and main._player(ben) != null and not main._player(ben).laedt, LAHM_S + 40.0)
	_pruef(still_max > LAHM_S * 0.7 and _nr("Ben") == ben, "Ben war beim Laden %.0f s still und ist noch da" % still_max)
	_pruef(is_equal_approx(geduld, main.netzwelt.lade_geduld(STAND_S)), "Ben hat gesagt, wie lange er beim Laden braucht: %.0f s Geduld" % geduld)
	var ab = await _sieht(ben, "main.uhr_ab")
	_pruef(ab is float and absf(ab) < 0.15, "Bens Uhr stimmt nach dem Laden auf %s s" % ab)
	_pruef(await _sieht(ben, LEUCHTET % [1, ada]) == true, "Ben kommt später dazu und sieht den Gastgeber und Ada leuchten")
	for w in [[2.0, false, "hakt 2 s"], [5.0, false, "hakt 5 s"], [20.0, true, "ist 20 s im Hintergrund"]]:
		still_max = 0.0
		await _sieht(ben, "schlaf(%f, %s)" % [w[0], str(w[1])])
		await _warte(w[0] - 9.0 if w[0] > 10.0 else 1.0)
		await _bis("Ben %s und antwortet wieder" % w[2], func(): return main._player(ben) != null and main._player(ben).stille < 1.0 and not main._player(ben).laedt, 10.0)
		if w[1]:
			_pruef(main.messages.any(func(m): return "Ben hat das Handy" in str(m[0]) or "Ben ist wieder am Handy" in str(m[0])) and not main._player(ben).handy_weg, "Der Host liest, dass Bens Handy weg war")
		_pruef(_nr("Ben") == ben and still_max > w[0] * 0.6, "Ben %s und bleibt (still %.1f s)" % [w[2], still_max])
	# Ben steht zu lange: er fliegt raus und kommt von selbst wieder. Der Lauf im Nebeltal ist inzwischen vorbei
	var w: Node = main.waechter
	fk.buff(ben, "leucht", 900.0)
	w.req_start()
	await _sieht(ben, TOR)
	await _bis("Ben ist im Nebeltal", func(): return w.im_tal(ben))
	auftrag.rpc_id(ben, "schlaf(14.0, false)")
	await _weg_nach(ben, "Host merkt, dass Bens Spiel steht")
	w._exp_schluss(false)
	await _bis("Ben kommt von selbst wieder", func(): return _nr("Ben") != 0, 90.0)
	await _warte(3.0)
	_pruef(main._flat(main._player(_nr("Ben")).global_position).distance_to(main._flat(w.EXP_POS)) > 200.0, "Ben steht im Camp und nicht allein im leeren Nebeltal")
	_pruef(main._player(_nr("Ben")).has_node("Leuchten") and await _sieht(ada, LEUCHTET % [_nr("Ben"), _nr("Ben")]) == true, "Ben leuchtet nach dem Wiederkommen weiter, auch bei Ada")
	# Der Gastgeber steht zu lange: beide warten nicht ewig und kommen wieder
	await _warte(4.0)
	var alt := [_nr("Ada"), _nr("Ben")]
	OS.delay_msec(12000)
	await _bis("beide haben gemerkt, dass der Gastgeber steht", func(): return main._player(alt[0]) == null and main._player(alt[1]) == null, 15.0)
	await _bis("beide sind wieder da", func(): return _nr("Ada") != 0 and _nr("Ben") != 0, 90.0)
	await _warte(4.0)
	# Absturz
	OS.kill(pid[ada])
	await _weg_nach(_nr("Ada"), "Host merkt Adas Absturz")
	ben = _nr("Ben")
	var sicht = await _sieht(ben, "main.players_node.get_child_count()")
	_pruef(str(sicht) == "2", "Ben sieht Ada auch nicht mehr (%s Figuren)" % sicht)
	await _neu_laden()
	for g in pid:
		if g != ada and OS.is_process_running(pid[g]):
			OS.kill(pid[g])


## Mitten im Wächter-Kampf und mitten im Konzert ins Menü und die Welt neu laden. Ben kommt zurück und sieht dasselbe
func _neu_laden() -> void:
	main.prog.get_or_add("spass169", {"da": [], "t": 0}).da.append(main.funktionen.konzert.BAND[0][0])   # der Bogen steht
	var w: Node = main.waechter
	# Auf Stufe 2 im Nebeltal, einer der Bäume ist schon weg
	w.req_start()
	w.karten = ["klinge"]
	for id in main.specials.keys():
		if main.specials[id].type == "nebel":
			main.fell_special.rpc(id, Vector3.FORWARD)
	w.stufe = 2
	w._stufe_spawn()
	main.fell_special.rpc(main.next_special - 1, Vector3.FORWARD)
	var lauf_war := [2, w.baeume_fuer(2) - 1, ["klinge"]]
	main.prog.exp_wer[main.my_name] = w.JE_TAG   # es war sein dritter Lauf heute
	await _bis("der Wächter steht", func(): return w._waechter_id() >= 0)
	var s: Dictionary = main.specials[w._waechter_id()]
	s.hp = s.max * 0.35
	s.last = Time.get_ticks_msec()   # sonst heilt er schon
	main.local_player.global_position = s.pos + Vector3(0, 1, 7)
	w.trick.erzwungen = ["lichter"]
	w.trick.start(w._waechter_id())
	var war := [w.trick.art, w.trick.n, w.trick.orte.size()]
	var k: Node = main.funktionen.konzert
	k.kap = 0
	k.programm = [1, 2]
	k.stand.rpc("haupt", 50.0, 0, 0.6, 0)
	k.lied_n = 1
	k._spiele(2, 20000)
	await _warte(3.0)
	var lied: String = main.juke.title
	rein_nach_ende.rpc()
	await _warte(0.5)
	main._show_menu("", true)
	await _neues_menue()
	main._host(true)
	await _bis("die Welt ist neu geladen", func(): return main.in_game and main.local_player != null and main.funktionen != null, 60.0)
	w = main.waechter
	k = main.funktionen.konzert
	await _bis("Wächter und Konzert sind wieder da", func(): return w._waechter_id() >= 0 and k.phase != "")
	s = main.specials.get(w._waechter_id(), {"hp": 0.0, "max": 1.0})
	_pruef(absf(s.hp / s.max - 0.35) < 0.01 and [w.trick.art, w.trick.n, w.trick.orte.size()] == war, "der Wächter hat %.0f %% Leben, Trick %s (vorher %s)" % [100.0 * s.hp / s.max, [w.trick.art, w.trick.n, w.trick.orte.size()], war])
	_pruef(k.phase == "haupt" and k.lied_n == 1 and k.stim > 0.5 and main.juke.title == lied and main.juke.playing and main.juke.jetzt() > 22000 and main.juke.jetzt() < 45000,
		"das Konzert geht weiter: %s, Lied %d %s bei %.0f s, Stimmung %.2f" % [k.phase, k.lied_n + 1, main.juke.title, main.juke.jetzt() / 1000.0, k.stim])
	await _bis("Ben ist auch wieder da", func(): return _nr("Ben") != 0, 90.0)
	await _warte(4.0)
	ben = _nr("Ben")
	var b = await _sieht(ben, "[main.specials[main.waechter._waechter_id()].hp / main.specials[main.waechter._waechter_id()].max, main.waechter.trick.art, main.funktionen.konzert.phase, main.juke.title]")
	_pruef(b is Array and absf(b[0] - 0.35) < 0.01 and b.slice(1) == ["lichter", "haupt", lied], "Ben sieht dasselbe: %s" % [b])
	# Nicht der Gastgeber, der den Lauf angefangen hat, sondern Ben geht als Erster weiter
	b = await _sieht(ben, "[main.waechter.wartet(), main.waechter.prompt([\"waechter\", \"tor\"])]")
	_pruef(w.wartet() and w.exp_ende <= 0.0 and b is Array and b[0] and "2" in b[1], "der Lauf wartet am Nebel-Tor, auch für Ben: %s" % [b])
	_pruef(main._player(1).has_node("Leuchten") and await _sieht(ben, LEUCHTET % [1, 1]) == true, "der Gastgeber leuchtet nach dem Laden weiter, auch bei Ben")
	await _sieht(ben, TOR)
	await _bis("Ben ist wieder im Nebeltal, der Gastgeber noch nicht", func(): return w.im_tal(ben) and not w.im_tal(1))
	_pruef([w.stufe, w._nebel_rest(), w.karten] == lauf_war and not w.wartet(), "der Lauf geht weiter: %s, vorher %s" % [[w.stufe, w._nebel_rest(), w.karten], lauf_war])
	b = await _sieht(ben, "[main.waechter.stufe, main.waechter._nebel_rest(), main.waechter.karten, main.waechter.wartet(), main.waechter.exp_ende > 0.0]")
	_pruef(b == lauf_war + [false, true], "Ben sieht denselben Lauf: %s" % [b])
	_pruef(main.frage.fragen.any(func(f): return f[0] == "nebel"), "der Gastgeber wird gefragt, obwohl er heute schon dreimal war: er gehört zum Lauf")
	w.use(["waechter", "tor"])
	await _bis("der Gastgeber darf auch wieder hinein", func(): return w.im_tal(1))


## Hört der Gastgeber auf, kommt ein Gast nicht von selbst wieder: er tippt im Menü auf seinen Freund
@rpc("authority", "reliable")
func rein_nach_ende() -> void:
	await _neues_menue()
	await _warte(20.0)
	main.einladen.beitreten("127.0.0.1")


func _uhr(ada: int) -> void:
	await _sieht(ada, "main.set(\"uhr_ab\", main.uhr_ab - 0.9)")
	await _warte(2.5)
	var ab = await _sieht(ada, "main.uhr_ab")
	_pruef(ab is float and absf(ab) < 0.15, "Adas Uhr geht %s s anders als die vom Gastgeber" % ab)
	main.prog["hw"] = main.prog.get("hw", []) + [{"n": "Test", "xp": 0.0, "mood": 100.0, "task": "faellen", "tr": "flink", "k": 0, "exp": {"bis": main.zeit() + 126.0}}]
	main.sync_prog.rpc(main.prog)
	await _warte(1.0)
	var t0 := Time.get_unix_time_from_system()
	await _bis("beim Gastgeber springt die Restzeit um", func(): return wechsel > t0, 10.0)
	await _warte(1.0)
	var w = await _sieht(ada, "[wechsel, text]")
	_pruef(w is Array and absf(w[0] - wechsel) < 0.3 and w[1] == text, "bei Ada springt sie %.2f s später um" % (w[0] - wechsel if w is Array else 99.0))
	main.prog.hw.pop_back()
	main.sync_prog.rpc(main.prog)


# ---------------------------------------------------------------- Gast

func _gast() -> void:
	hier_bin_ich.rpc_id(1, OS.get_process_id())
	await _warte(900.0)   # sonst beendet uns der Host
