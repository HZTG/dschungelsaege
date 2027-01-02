extends Node
## Update 225 "Erster Blick": wer das erste Mal in einer neuen Zone steht, bekommt einen kurzen Film (6,5 Sekunden):
## die Kamera steigt am Waldweg hoch in die Kronen, dann winkt der, der hier wohnt. Dafür kommen kein Titel und keine Meldung.
## Jeder Spieler sieht ihn für sich. Daten: prog.blick {Name: höchste Zone, in der er schon war}.

const SATZ := ["", "", "Achtung, hier werfen die Bäume mit Zapfen!", "Hier wächst Farn. Und dahinter noch mehr Farn.", "Alles aus Gummi! Wer hinfällt, kommt zurück.",
	"Bananen! Verrat es bloß nicht den Affen.", "Feines Teakholz. Vorher bitte Hände waschen.", "Wo ist denn der Wald? Ach, da!", "Riecht wie Omas Seife. Nur größer.",
	"Rotes Holz! Das Klavier steckt noch drin.", "Matsch bis zum Knie. Die Frösche lachen schon.", "Die Lianen halten. Sagt der, der dranhängt.", "So dunkel, da sieht man den eigenen Schatten nicht.",
	"Bambus, aber in groß. Pandas haben Hausverbot.", "Immer Herbst. Irgendwer muss das Laub noch harken.", "Nasse Füße gibt es hier umsonst.", "Schön warm hier. Ein bisschen zu warm.",
	"Fegen lohnt sich nicht. Hab ich probiert.", "Es glitzert! Nicht ablecken, schmeckt nach nichts.", "Hier braucht keiner ein Nachtlicht.", "Wir sind in den Wolken. Nicht so laut auftreten!",
	"So hübsch. Und du kommst mit der Axt.", "Alles Gold! Ruhig atmen. Nicht sabbern.", "Sterne zum Anfassen. Finger weg, die sind heiß!", "Bunt wie ein Regenbogen, hart wie Opas Brot.",
	"Diese Bäume waren schon alt, als Opa jung war."]
const SEK := 6.5
const SCHNITT := 3.4
const TIEF := 9.0     # so weit muss man drin sein, sonst steht man noch im Tor

var main: Node
var takt := 0.0
var film_z := 0       # diese Figur bleibt so lange stehen (zonenleute.gd)


func _process(delta: float) -> void:
	takt -= delta
	if takt > 0.0 or not main.in_game or main.local_player == null or main.prog.is_empty():
		return
	takt = 0.5
	var ich: String = main._pname(main._my_id())
	var war := int(main.prog.get("blick", {}).get(ich, 0))
	if war == 0:  # neu hier, oder ein Spielstand von früher: was schon offen ist, kennt er
		req_blick.rpc_id(1, main.unlocked_zone)
		return
	var p: Vector3 = main.local_player.global_position
	var z: int = main.zone_at(p)
	if z <= war or z > main.unlocked_zone or z >= SATZ.size() or p.y < -5.0 or main._eucl_c(p) > main.ZR[main.MAX_ZONE] or main.zone_at(main._flat(p) + main._flat(main.CENTER - p).normalized() * TIEF) != z:
		return
	if DisplayServer.get_name() != "headless":
		if not main.tutor.fertig() or main.local_player.riding or main.local_player.chopping or not main.funktionen.zonenleute._orte.has(z) or not main.film.kann():
			return
		zeigen(z)
	req_blick.rpc_id(1, z)


@rpc("any_peer", "call_local", "reliable")
func req_blick(z: int) -> void:
	if not multiplayer.is_server():
		return
	var d: Dictionary = main.prog.get_or_add("blick", {})
	d[main._pname(main._sender())] = clampi(z, 1, main.unlocked_zone)
	main.sync_prog.rpc(main.prog)


func zeigen(z: int) -> void:
	var leute: Node = main.funktionen.zonenleute
	var p: Vector3 = main._flat(main.local_player.global_position)
	var k := _weg(p)
	var ab: float = main._eucl_c(p)
	var hoch: float = clampf(main.draussen.wald.wipfel(z) * 0.55, 7.0, 15.0)
	var o: Dictionary = leute.ort(z)
	main.build_all_near(o.p)
	var wer: bool = not main.funktionen.campbesuch.bilder.has(z)
	film_z = z
	if wer and not leute.gebaut.has(z):
		leute._figur(z)
	var vorn: Vector3 = Basis(Vector3.UP, float(o.ry)) * Vector3(0, 0, -1)
	var kam := _platz(o.p, vorn)
	main.anfang._busch_weg((o.p as Vector3).lerp(kam, 0.5), 2.2)
	main.zonen.titel_cd[z] = Time.get_ticks_msec() / 1000.0 + 600.0  # der Name steht im Film
	main.meld.zone_weg()
	leute.gezeigt[[z, main.season]] = true
	var wegpunkt := func(x: float) -> Vector3: return main.zonen._weg_punkt(k, ab + x)
	var fahrt := func(t: float) -> Array:
		if t < SCHNITT or not wer:
			var u := smoothstep(0.0, SCHNITT if wer else SEK, t)
			return [wegpunkt.call(-1.0 + 7.0 * u) + Vector3(0, lerpf(2.2, hoch, u), 0), wegpunkt.call(22.0 + 8.0 * u) + Vector3(0, lerpf(5.0, hoch * 0.8, u), 0)]
		return [kam.lerp(o.p, 0.1 * (t - SCHNITT) / (SEK - SCHNITT)) + Vector3(0, 1.75, 0), o.p + Vector3(0, 1.15, 0) + vorn.cross(Vector3.UP) * 0.5]
	var tick := func(t: float) -> void:
		if t < SCHNITT or not wer:
			main.film.sagen("Lumi: " + tr(SATZ[z]))
			return
		main.film.titel_ab = SEK  # das Namensschild macht Platz für die Figur
		main.film.sagen(tr(leute.LEUTE[z].n) + ": " + tr(leute.LEUTE[z].g))
		if leute.gebaut.has(z):
			(leute.gebaut[z].arm as Node3D).rotation.z = 2.5 + sin(t * 8.0) * 0.35
	main.film.szene(SEK, fahrt, tr(str(main.ZONES[z].name)).to_upper(), "", 1.0, tick, func(): film_z = 0)
	main.eigenklang.zone()


## Waldweg, auf dem man gerade am nächsten steht
func _weg(p: Vector3) -> int:
	var best := 0
	for k in main.TRAILS:
		if main.zonen._weg_punkt(k, main._eucl_c(p)).distance_to(p) < main.zonen._weg_punkt(best, main._eucl_c(p)).distance_to(p):
			best = k
	return best


## Schräg vor der Figur, ohne Baum davor
func _platz(um: Vector3, vorn: Vector3) -> Vector3:
	for w in [0.35, -0.35, 0.0, 0.7, -0.7, 1.1, -1.1]:
		var d := vorn.rotated(Vector3.UP, w) * 4.4
		if not [0.3, 0.5, 0.7, 0.85, 1.0].any(func(f): return main._tree_near(um + d * f, 0.6)):
			return um + d
	return um + vorn * 4.0


func selbsttest() -> Array:
	var f := []
	if SATZ.size() != main.MAX_ZONE + 1:
		f.append("erster Blick: %d Sätze für %d Zonen" % [SATZ.size() - 1, main.MAX_ZONE])
	var war = main.prog.get("blick")
	main.prog.erase("blick")
	req_blick(99)
	if int(main.prog.blick.values()[0]) != main.unlocked_zone:
		f.append("erster Blick: Zone nicht begrenzt")
	if war == null:
		main.prog.erase("blick")
	else:
		main.prog.blick = war
	return f


## --blickbild[=Zone]: Kontrollbilder
func posen(zonen: Array) -> void:
	set_process(false)  # sonst läuft beim Aufstellen schon der echte Film an
	for z in zonen:
		main.shot_posen.append(["blick_%02d" % z, func():
			main.unlocked_zone = maxi(main.unlocked_zone, z)
			var p: Vector3 = main.zonen._weg_punkt(0, (main.ZR[z - 1] + main.ZR[z]) * 0.5)
			main._pose(p + Vector3(0, 0.5, 0), p + main._flat(p - main.CENTER).normalized() * 9.0 + Vector3(0, 1.5, 0), 0.0)
			main.build_all_near(p)
			await get_tree().create_timer(3.0).timeout
			main.film.set_process(false)
			zeigen(z)
			for zt in [0.8, 3.0, 5.4]:
				while main.film.t < zt:
					main.film._process(0.1)
				await get_tree().create_timer(0.5).timeout
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("user://snap_blick%02d_%d.png" % [z, int(zt * 10)])
			main.film.beenden()
			main.film.set_process(true)])
