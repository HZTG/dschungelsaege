extends Node
## Update 167: Probe-Version. Dasselbe Spiel, aber die Welt endet am Tor hinter Zone ENDE mit einem großen Moment. Danach spielt man bis dorthin weiter.
## ENDE = 2: Der erste große Wächter fällt nach gut einer Stunde, dann geht das Tor einen Spalt auf. Bis Zone 6 wären es über vier Stunden.
## Schalter: Export-Merkmal "probe" (Vorlage "Windows Probe", dort mit "steam", also ohne Rauchen und Automaten) oder --probe zum Testen.
## Es zählt immer das Spiel des GASTGEBERS: In einer ganzen Welt darf ein Gast mit der Probe überall hin, in einer Probe-Welt hört es für alle nach Zone ENDE auf.
## Welten liegen im selben Ordner wie bei der Vollversion (user://), die ganze Version findet sie von selbst.
## Die Probe lädt nie ein Update: boot.gd und main._check_update fragen ist().

const ENDE := 2
const DAUER := 15.0
const AUF := 6.4            # ab hier über den Wipfeln
const SPALT := 0.34         # so weit (0 bis 1) geht das Tor auf

var main: Node
var hier := ist()           # dieses Spiel ist die Probe
var welt := false           # die Welt, in der wir sind, gehört zu einer Probe


static func ist() -> bool:
	return OS.has_feature("probe") or "--probe" in OS.get_cmdline_user_args()


## Letzte Zone dieser Welt
func grenze() -> int:
	return ENDE if welt else int(main.MAX_ZONE)


## Der Weg in die nächste Zone endet hier
func zu() -> bool:
	return welt and int(main.unlocked_zone) == ENDE


func gesehen() -> bool:
	return bool(main.prog.get("probe_ende", false))


## Darf dieses Spiel eine Welt mit dieser Zone selbst öffnen? Sonst wäre die Kopie von einem Freund das ganze Spiel.
func darf(zone: int) -> bool:
	return not hier or zone <= ENDE


## Aus main._host: Meldung, warum die Welt nicht aufgeht ("" = geht)
func sperre(pfad: String) -> String:
	var z := int(main.SPEICHER.lesen(pfad).daten.get("zone", 1)) if hier else 1
	return "" if darf(z) else "Diese Welt ist schon in Zone %d. Die Probe geht bis Zone %d. In der ganzen Version kannst du sie weiterspielen." % [z, ENDE]


# ---------------------------------------------------------------- Zusammen spielen

## Host an jeden neuen Gast
@rpc("authority", "reliable")
func stand(probe_welt: bool) -> void:
	welt = probe_welt
	if welt == hier:
		return
	var text := "Diese Welt ist eine Probe. Sie geht bis Zone %d." % ENDE
	if hier:
		text = "Dein Freund hat das ganze Spiel. Bei ihm darfst du überall mitspielen."
	print("PROBE GAST ", text)
	get_tree().create_timer(4.0).timeout.connect(func(): main.notify_local(text))  # erst nach dem Ladebild


## Host: jemand schlägt die Hecke hinter der letzten Zone auf (main.req_buy). Kostet nichts.
func ende(wer: int) -> void:
	if gesehen():  # noch einmal ansehen: nur wer am Tor steht
		moment.rpc_id(wer)
		return
	main.prog["probe_ende"] = true
	main.sync_prog.rpc(main.prog)
	main.save_game()
	moment.rpc()


# ---------------------------------------------------------------- Der große Moment

@rpc("authority", "call_local", "reliable")
func moment() -> void:
	print("PROBE ENDE Zone ", main.unlocked_zone)
	var tor: Node = main.draussen.wald.tor
	var z := ENDE + 1
	for i in 60:  # läuft gerade noch ein anderer Film (Kapitel 1), kommt dieser danach
		if not main.film.an:
			break
		await get_tree().create_timer(0.5).timeout
	if tor.headless or not main.in_game or not main.film.kann():
		main.notify_local("Hier geht das ganze Spiel weiter. Eure Welt kommt einfach mit. In Zone 1 bis %d könnt ihr weiterspielen." % ENDE)
		return
	var k: int = tor.naechstes(z, main.local_player.global_position)
	var key := Vector2i(z, k)
	if not tor.tore.has(key):
		tor.bauen(z, k)
	var e: Dictionary = tor.tore[key]
	var x: Transform3D = tor.ort(z, k)
	main.build_all_near(x.origin)
	var licht := OmniLight3D.new()  # goldener Schein hinter dem Tor
	licht.light_color = Color(1.0, 0.78, 0.36)
	licht.light_energy = 0.0
	licht.omni_range = 16.0
	e.n.add_child(licht)
	licht.position = Vector3(0, 2.6, 2.5)
	var heim: Vector3 = x.basis * Vector3(0, 0, -1)
	var rw: float = main._eucl_c(x.origin)
	var hoch: float = tor.w.wipfel(z) + 7.0
	var mega: Vector3 = main._flat(main.mega_pos())
	var dreh := (-heim).signed_angle_to((mega - x.origin).normalized(), Vector3.UP)
	var weg := func(t: float) -> Array:
		if t < AUF:
			var u := smoothstep(0.4, AUF, t)
			return [main.zonen._weg_punkt(k, rw - lerpf(14.0, 7.0, u)) + Vector3(0, lerpf(2.6, 2.1, u), 0), x * Vector3(0, 3.0, 0)]
		var f := smoothstep(0.0, 1.0, (t - AUF) / (DAUER - AUF))
		var p: Vector3 = x.origin - heim * lerpf(-9.0, 4.0, f) + Vector3(0, hoch + 7.0 * f, 0)
		var ab := (-heim).rotated(Vector3.UP, dreh * smoothstep(0.15, 0.7, f))
		return [p, p + ab * 60.0 + Vector3(0, -11.0 + 13.0 * f, 0)]
	var gemacht := {}
	var einmal := func(was: String, t: float, ab_t: float) -> bool:
		if t < ab_t or gemacht.has(was):
			return false
		gemacht[was] = true
		return true
	var takt := func(t: float) -> void:
		if not is_instance_valid(e.n):
			return
		var ruck := 0.03 * absf(sin(t * 21.0)) * float(t > 1.2 and t < 2.4)  # erst rütteln, dann einen Spalt auf
		tor._stellen(e, ruck + SPALT * smoothstep(2.8, 4.6, t))
		licht.light_energy = 9.0 * smoothstep(2.6, 4.8, t)
		if t > AUF:
			main.env_res.fog_density = 0.0015  # klare Luft, sonst ist der Mega-Baum kaum zu sehen (welt2 holt den Dunst zurück)
		if einmal.call("ruettel", t, 1.2):
			main.play_sfx("creak", null, 2.0, 0.8)
			for s: float in [-1.0, 1.0]:
				main.hg.laub(x * Vector3(s * 2.0, 5.0, 0), main.ZONES[z].leaf, 1.4)
		if einmal.call("spalt", t, 2.8):
			main.play_sfx("creak", null, 2.0, 0.55)
		if einmal.call("licht", t, 3.4):
			main.play_sfx("fanfare", null, -2.0)
			tor.w.funkeln(x * Vector3(0, 2.6, -0.6), Color(1.0, 0.85, 0.45))
		if einmal.call("lied", t, AUF - 0.4):
			tor.w.lied_spielen(z)
	main.film.szene(DAUER, weg, "HIER GEHT DAS ABENTEUER WEITER", "Das ganze Spiel hat %d Zonen, und eure Welt kommt mit. In Zone 1 bis %d könnt ihr weiterspielen." % [main.MAX_ZONE, ENDE], AUF + 2.6, takt, func():
		if is_instance_valid(e.n):
			tor._stellen(e, 0.0)
			licht.queue_free()
		if main.local_player:
			for i in 5:
				get_tree().create_timer(0.35 * i).timeout.connect(func(): main._firework_launch(main.local_player.global_position + Vector3(randf_range(-4, 4), 1.2, randf_range(-4, 4)))))


## zonentor.bauen: die Tafel am letzten Tor ist in der Probe das Schild. [Überschrift, Text] oder leer
func tafel(z: int) -> Array:
	return ["HIER GEHT ES WEITER", "Im ganzen Spiel geht dieses Tor auf."] if welt and z == ENDE + 1 else []


# ---------------------------------------------------------------- Prüfen (--selftest, --probetest)

## --probetest: Gastgeber (--host) stellt die Welt auf Zone ENDE, der Gast (--join) schlägt die Hecke auf. Beide melden, was bei ihnen gilt.
func _ready() -> void:
	if not "--probetest" in OS.get_cmdline_user_args() or Engine.has_meta("probetest"):
		return
	Engine.set_meta("probetest", true)
	while not main.in_game or main.players_node.get_child_count() < 2:
		await get_tree().process_frame
	await get_tree().create_timer(3.0).timeout
	if multiplayer.is_server():
		main.prog["waechter"] = main.MAX_ZONE
		main.prog["lvl"] = main.MAX_LVL - 1
		main.unlocked_zone = ENDE
		main._send_team(0, "")
	await get_tree().create_timer(3.0).timeout
	if not multiplayer.is_server():
		main.req_buy.rpc_id(1, "zone")
	await get_tree().create_timer(3.0).timeout
	print("PROBETEST %s hier=%s welt=%s zone=%d gesehen=%s ziel=%s" % ["host" if multiplayer.is_server() else "gast", hier, welt, main.unlocked_zone, gesehen(), main.hud2.quests.naechstes().id if main.hud2 and main.hud2.quests else "-"])
	if multiplayer.is_server():
		main.save_game()
		await get_tree().create_timer(4.0).timeout
	get_tree().quit()



func selbsttest() -> Array:
	var f := []
	var m = main
	var alt := [hier, welt, m.unlocked_zone, m.prog.get("probe_ende"), m.prog.get("waechter"), m.money, m.prog.get("lvl", 0), m.save_path, m.inv.get(1, {}).duplicate(), m.gh.pending.duplicate(), m.gh.karten.duplicate()]
	var saison: int = m.season
	m.season = 1  # ab Runde 2 öffnet das Runden-Level die Hecken
	m.save_path = "user://probe_test.json"
	m.prog.erase("probe_ende")
	m.prog["waechter"] = m.MAX_ZONE
	m.prog["lvl"] = m.MAX_LVL - 1
	m.money = 1.0e12
	for z in [ENDE - 1, ENDE, ENDE]:
		hier = true
		welt = true
		m.unlocked_zone = z
		m.prog["hecke"] = m.HECKE_TEILE - 1  # das letzte Stück der ersten Hecke
		m.req_buy("zone")
		if m.unlocked_zone != ENDE:
			f.append("probe: aus Zone %d wird %d" % [z, m.unlocked_zone])
	m.prog.erase("hecke")
	if not gesehen() or m.money < 0.9e12:
		f.append("probe: das Ende kam nicht oder hat Geld gekostet")
	m.kreativ.zone(m.MAX_ZONE)
	if m.unlocked_zone != ENDE:
		f.append("probe: Kreativ-Modus geht über die Grenze")
	if darf(ENDE + 1) or not darf(ENDE) or tafel(ENDE + 1).is_empty() or not tafel(ENDE).is_empty():
		f.append("probe: Grenze falsch")
	hier = false
	welt = false
	m.unlocked_zone = ENDE
	m.req_buy("zone")   # dieselbe Welt im ganzen Spiel: das Tor geht auf
	if m.unlocked_zone != ENDE + 1 or not darf(m.MAX_ZONE) or zu():
		f.append("probe: in der ganzen Version geht es nicht weiter")
	for z in [ENDE, ENDE + 1]:  # Spielstand der Probe geht in beiden auf, einer von später nur in der ganzen Version
		m.unlocked_zone = z
		m.save_game()
		for p in [true, false]:
			hier = p
			if (sperre(m.save_path) != "") != (p and z > ENDE):
				f.append("probe: Welt in Zone %d, Probe %s: falsch gesperrt" % [z, p])
	for p in DirAccess.get_files_at("user://"):
		if p.begins_with("probe_test"):
			DirAccess.remove_absolute("user://" + p)
	hier = alt[0]
	welt = alt[1]
	m.season = saison
	m.unlocked_zone = alt[2]
	for w in [["probe_ende", alt[3]], ["waechter", alt[4]]]:
		if w[1] == null:
			m.prog.erase(w[0])
		else:
			m.prog[w[0]] = w[1]
	m.money = alt[5]
	m.prog["lvl"] = alt[6]
	m.save_path = alt[7]
	m.inv[1] = alt[8]
	m.gh.pending = alt[9]
	m.gh.karten = alt[10]
	return f
