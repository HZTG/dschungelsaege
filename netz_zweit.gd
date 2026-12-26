extends "res://sonder_zweit.gd"
## Prüfung zu zweit (Runde 203): --host --port=7000 --netzzwei startet selbst Ada und Ben. Beide sehen am Erkundungs-Tor dieselbe Restzeit.
## Ben lädt 20 s ohne Antwort, hakt, geht am Handy in den Hintergrund und fliegt nie raus. Wer wirklich weg ist, ist es nach 8 s (NETZZWEI ...).

const LAHM_S := 20.0
const WEG_S := 10.0            # so lange darf es dauern, bis ein Absturz auffällt

var text := ""                 # die Zeile im Erkundungs-Logbuch
var wechsel := 0.0             # wann sie zuletzt umsprang
var still_max := 0.0           # Host: so lange war Ben höchstens still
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
	if main == null or not main.get("in_game") or main.local_player == null:
		return
	if rolle == 2 and not has_meta("geladen") and main.players_node.get_child_count() > 1:   # wie ein langsames Handy hinter dem Ladebild
		set_meta("geladen", true)
		main.menues.lade_ebene = CanvasLayer.new()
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
	main.unlocked_zone = 6
	main._send_team(0, "")
	var ada: int = await _dazu("ada", "Ada", 1)
	if ada == 0:
		return
	await _bis("Ada ist bereit", func(): return pid.has(ada) and not main._player(ada).laedt, 30.0)
	await _uhr(ada)
	# Ben lädt lange
	ben = await _dazu("ben", "Ben", 2)
	if ben == 0:
		return
	await _bis("Ben hat fertig geladen", func(): return pid.has(ben) and main._player(ben) != null and not main._player(ben).laedt, LAHM_S + 40.0)
	_pruef(still_max > LAHM_S * 0.7 and _nr("Ben") == ben, "Ben war beim Laden %.0f s still und ist noch da" % still_max)
	var ab = await _sieht(ben, "main.uhr_ab")
	_pruef(ab is float and absf(ab) < 0.15, "Bens Uhr stimmt nach dem Laden auf %s s" % ab)
	for w in [[2.0, false, "hakt 2 s"], [5.0, false, "hakt 5 s"], [20.0, true, "ist 20 s im Hintergrund"]]:
		still_max = 0.0
		await _sieht(ben, "schlaf(%f, %s)" % [w[0], str(w[1])])
		await _warte(w[0] - 9.0 if w[0] > 10.0 else 1.0)
		await _bis("Ben %s und antwortet wieder" % w[2], func(): return main._player(ben) != null and main._player(ben).stille < 1.0 and not main._player(ben).laedt, 10.0)
		_pruef(_nr("Ben") == ben and still_max > w[0] * 0.6, "Ben %s und bleibt (still %.1f s)" % [w[2], still_max])
	# Ben steht zu lange: er fliegt raus und kommt von selbst wieder
	auftrag.rpc_id(ben, "schlaf(14.0, false)")
	await _weg_nach(ben, "Host merkt, dass Bens Spiel steht")
	await _bis("Ben kommt von selbst wieder", func(): return _nr("Ben") != 0, 90.0)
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
	for g in pid:
		if g != ada and OS.is_process_running(pid[g]):
			OS.kill(pid[g])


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
	while true:   # der Host beendet uns
		await _warte(1.0)
