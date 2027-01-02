extends Node
## Musikant pro Zone: in jeder freigeschalteten Zone steht neben einem Trampelpfad eine eigene Figur auf einem Baumscheiben-Podest
## und spielt ihre eigene kleine Melodie (musikanten/zNN.ogg aus art/musikanten.py, sauber gestimmt, wird nie verstimmt abgespielt).
## - Arme, Bogen, Schlegel und Balg machen genau die Töne der Aufnahme mit (Update 149, Hand-Listen wie bei der Band).
## - Wer eine Weile zuhört, bekommt das Lied ins Liederbuch (Team). [E] öffnet das Liederbuch.
## - Eine Münze in den Hut (einmal am Tag je Musikant): Verbeugung und 3 Minuten "Ohrwurm" (etwas schneller laufen).
## Der Host sucht die Plätze (main.prog.musiker {"z": [x, z, Drehung]}), Lieder stehen in main.prog.lieder [z, ...]

const Figuren := preload("res://figuren.gd")
const SATZ := preload("res://bandsatz.gd")
const NOTEN := preload("res://musikanten/noten.gd").NOTEN  # die Melodie jeder Aufnahme, Ton für Ton
var main: Node
var fk: Node
var node: Node3D = null         # kein Ort im Camp: funktionen.gd überspringt die Platz-Suche
var headless := DisplayServer.get_name() == "headless"

const PLATZ := AABB(Vector3(-1.0, 0.25, -1.9), Vector3(2.0, 2.4, 2.8))
const GLB := "spass"
const SICHT := 80.0
const WEG := 105.0
const HOER := 34.0
const LERN_S := 9.0
const PAUSE_S := 3.5
const MUENZE := 1.0
const OHRWURM_S := 180.0
## z: [Instrument, Figur, Look, Hut, Name, Lied, Spruch]
const LEUTE := {
	1: ["banjo", "holz", 5, "", "Banjo-Bert", "Der Bambus-Hüpfer", "Vier Saiten, drei Zähne, ein Lied!"],
	2: ["floete", "holz", 2, "Hut_pflanzer", "Flöten-Flori", "Wiegenlied der Kiefer", "Die Flöte hab ich selbst geschnitzt. Aus einem Ast. Aus Versehen."],
	3: ["marimba", "affe", 0, "", "Trixi Trommelstab", "Farn-Tanz", "Ich haue auf Holz, genau wie du!"],
	4: ["bass", "holz", 8, "", "Brumm-Bertram", "Gummiband-Blues", "Brumm. Das heißt Hallo."],
	5: ["banjo", "affe", 0, "Hut_saeger", "Zupf-Zoe", "Bananen-Galopp", "Schneller! Schneller! Banane!"],
	6: ["akkordeon", "holz", 9, "", "Quetsch-Quirin", "Walzer im Teak-Tal", "Ziehen, drücken, lächeln!"],
	7: ["horn", "holz", 7, "Hut_koehler", "Nebel-Norbert", "Ruf durch den Nebel", "Wenn du mich nicht siehst, dann hörst du mich."],
	8: ["geige", "holz", 4, "", "Geigen-Günni", "Orchideen-Walzer", "Psst, die Orchideen hören zu."],
	9: ["trommel", "affe", 0, "", "Klopf-Kiki", "Schluchten-Klopfer", "Die Schlucht klopft zurück!"],
	10: ["marimba", "affe", 0, "Hut_koehler", "Sumpf-Sigi", "Mitternacht im Sumpf", "Dreivierteltakt mit nassen Füßen."],
	11: ["floete", "affe", 0, "", "Lianen-Lilo", "Lianen-Schwung", "Ich spiele auch kopfüber!"],
	12: ["horn", "holz", 3, "", "Echo-Eberhard", "Gruß vom Gipfel", "Warte ... gleich kommt das Echo."],
	13: ["floete", "holz", 0, "Hut_pflanzer", "Bambus-Benni", "Wasser und Bambus", "Vier Töne, mehr braucht man nicht."],
	14: ["geige", "affe", 0, "Hut_faeller", "Fiedel-Fips", "Der fliegende Ahorn", "Tanz mit, dann fallen die Blätter!"],
	15: ["akkordeon", "affe", 0, "Hut_spaeher", "Ufer-Ulf", "Tango der Krabben", "Zwei Schritte vor, einen zur Seite."],
	16: ["trommel", "tukan", 0, "Hut_koehler", "Glut-Greta", "Heiße Füße", "Der Boden ist warm, da tanzt man von allein."],
	17: ["bass", "affe", 0, "", "Asche-Anton", "Langsam wie Asche", "Leise. Noch leiser. Schön."],
	18: ["marimba", "holz", 1, "", "Kristall-Karl", "Glitzer-Regen", "Hörst du die Steine mitklingen?"],
	19: ["trommel", "tukan", 0, "", "Mondschein-Moni", "Pilz-Laternen", "Wenn ich klopfe, leuchten die Pilze."],
	20: ["floete", "holz", 7, "Hut_spaeher", "Wolken-Willi", "Über den Wolken", "Hier oben ist die Luft für hohe Töne."],
	21: ["geige", "holz", 6, "", "Kirsch-Kuno", "Blütenfall", "Eine Blüte pro Ton."],
	22: ["banjo", "holz", 3, "Hut_faeller", "Gold-Gustl", "Goldener Reigen", "Das Banjo ist nicht aus Gold. Leider."],
	23: ["akkordeon", "holz", 8, "Hut_spaeher", "Stern-Steffen", "Sternschnuppen-Walzer", "Wünsch dir was, ich spiele dazu."],
	24: ["marimba", "tukan", 0, "", "Prisma-Paula", "Regenbogen-Treppe", "Jede Farbe hat einen Ton."],
	25: ["horn", "holz", 9, "Hut_koehler", "Der alte Ulmo", "Lied der Uralten", "Dieses Lied ist älter als die Bäume."],
}
## Tempo je Lied, wie LIEDER in art/musikanten.py
const BPM := {1: 132, 2: 92, 3: 116, 4: 108, 5: 148, 6: 126, 7: 66, 8: 104, 9: 112, 10: 96, 11: 118, 12: 72, 13: 88, 14: 124, 15: 104, 16: 138, 17: 84, 18: 108, 19: 94, 20: 72, 21: 112, 22: 120, 23: 80, 24: 128, 25: 60}
const BRUST := {"holz": Vector3(0, 0.98, -0.42), "affe": Vector3(0, 0.9, -0.4), "tukan": Vector3(0, 0.5, -0.45)}
const MUND := {"holz": Vector3(0, 1.38, -0.36), "affe": Vector3(0, 1.24, -0.4), "tukan": Vector3(0, 0.7, -0.7)}
const HUT_POS := Vector3(0.72, 0, -0.95)

var da := {}                    # z -> {n, f, teile, ton, takt, pause, nick, bogen, l, r}
var acc := 0.0
var frei_z := {}               # Zone -> Platz: hier sind die Büsche schon weg
var such_acc := 0.0
var alle: Array = []            # Mesh-Liste für eine Such-Runde
var sucht := false             # Host: gerade läuft eine Suche
var hoer_z := 0
var hoer_t := 0.0
var fenster_z := 1


func bauen() -> void:
	pass


# ---------------------------------------------------------------- Platz (Host)

func orte() -> Dictionary:
	return main.prog.get("musiker", {})


func lieder() -> Array:
	return main.prog.get("lieder", [])


func pos(z: int) -> Vector3:
	var o: Array = orte().get(str(z), [])
	return Vector3(float(o[0]), 0, float(o[1])) if o.size() == 3 else Vector3.INF


func frei_halten(p: Vector3) -> bool:
	for k in orte():
		if pos(int(k)).distance_squared_to(p) < 12.0:  # auch große Büsche ragen nicht hinein
			return true
	return false


func _frei(p: Vector3, z: int, r := 1.9) -> bool:
	var o: Dictionary = main.funktionen.zonenleute.ort(z)  # nicht direkt neben der Geschichten-Figur der Zone und ihren Fundstellen
	if p.distance_to(main._flat(o.p)) < 14.0 or o.d.any(func(d): return p.distance_to(main._flat(d)) < 4.0) or p.distance_to(main._flat(o.z)) < 4.0:
		return false
	return main.zone_at(p) == z and main.zonen.frei(p, r, false, z, Vector2i(999999, 0)) and not (main.draussen and main.draussen.frei_halten(p)) and not main.funktionen.radiospur.frei(p, r + 1.6)


## Freier Fleck neben einem Trampelpfad: nah genug, dass man ihn beim Vorbeilaufen hört und sieht
func suche(z: int, meshes: Array, breit := 1.9, platz_ := PLATZ) -> Array:
	for i in _reihen(z).size() * main.TRAILS:
		var o := _am_weg(z, i, meshes, breit, platz_)
		if not o.is_empty():
			return o
	return []


## Dasselbe in kleinen Stücken (am Stück hielt es das Bild 35 ms an): erst nur die Modelle ringsum, dann jedes Bild ein Weg
func suche_sanft(z: int, meshes: Array, breit := 1.9, platz_ := PLATZ) -> Array:
	var nah := []
	for i in meshes.size():
		if i % 400 == 0:
			await get_tree().process_frame
		if is_instance_valid(meshes[i]) and meshes[i].is_inside_tree() and absi(main.zone_at(meshes[i].global_position) - z) <= 1:
			nah.append(meshes[i])
	for i in _reihen(z).size() * main.TRAILS:
		await get_tree().process_frame
		var o := _am_weg(z, i, nah, breit, platz_)
		if not o.is_empty():
			return o
	return []


func _reihen(z: int) -> Array:
	return [0.78, 0.86, 0.92, 0.7, 0.62] if z == 1 else [0.45, 0.35, 0.55, 0.65, 0.28, 0.75, 0.2, 0.85, 0.5, 0.4, 0.6, 0.3, 0.7, 0.24, 0.8, 0.14, 0.92]


func _am_weg(z: int, nr: int, meshes: Array, breit: float, platz_: AABB) -> Array:
	var q: float = lerpf(main.ZR[z - 1], main.ZR[z], _reihen(z)[nr / main.TRAILS])
	var k: int = (z * 3 + nr) % main.TRAILS
	var r := q
	var a: float = main.trail_angle(k, r)
	for n in 3:
		r = main._eucl_c(main._at_q(a, q))
		a = main.trail_angle(k, r)
	var weg: Vector3 = main.CENTER + Vector3(cos(a), 0, sin(a)) * r
	var probe := Node3D.new()
	main.add_child(probe)
	var out := []
	for off in [4.6, -4.6, 5.6, -5.6, 7.0, -7.0, 8.5, -8.5, 10.0, -10.0] + ([12.0, -12.0, 14.0, -14.0, 16.0, -16.0] if breit > 1.9 else []):  # im dichten Wald (Zone 9) steht das Haus weiter weg
		var p: Vector3 = main._flat(weg + Vector3(-sin(a), 0, cos(a)) * float(off))
		if not _frei(p, z, breit) or breit > 1.9 and (absf(float(off)) < breit + 3.0 or pos(z) != Vector3.INF and pos(z).distance_to(p) < 25.0):  # Häuser (bandsuche.gd) brauchen mehr Platz
			continue
		var zu: Vector3 = main._flat(weg) - p
		probe.position = p
		probe.rotation.y = atan2(-zu.x, -zu.z)
		if not meshes.is_empty() and not main.stationen._treffer(probe, meshes, platz_).is_empty():
			continue
		out = [snappedf(p.x, 0.01), snappedf(p.z, 0.01), snappedf(probe.rotation.y, 0.001)]
		break
	main.remove_child(probe)
	probe.queue_free()
	return out


## Host: pro Runde höchstens eine Zone, damit nichts ruckelt
func _host_platz() -> void:
	if sucht:
		return
	for z in range(1, mini(main.unlocked_zone, main.MAX_ZONE) + 1):
		if orte().has(str(z)):
			continue
		sucht = true
		if alle.is_empty():
			alle = main.find_children("*", "MeshInstance3D", true, false)
		var l: Array = await suche_sanft(z, alle)
		sucht = false
		var o := orte().duplicate()
		o[str(z)] = l
		main.prog["musiker"] = o
		if l.size() == 3:
			fk.pflanzen_neu(pos(z))
		if z == mini(main.unlocked_zone, main.MAX_ZONE):
			alle = []
			main.sync_prog.rpc(main.prog)
		return


# ---------------------------------------------------------------- Figur bauen

func _bauen(z: int) -> void:
	var __a := Time.get_ticks_usec()
	_x__bauen(z)
	var __k := Time.get_ticks_usec() - __a
	if __k > 800 and "mt_log" in main: main.mt_log["  musikanten._bauen"] = int(main.mt_log.get("  musikanten._bauen", 0)) + __k


func _x__bauen(z: int) -> void:
	var o: Array = orte()[str(z)]
	if frei_z.get(z) != pos(z):  # Büsche, die schon standen, bevor der Platz bekannt war (Mitspieler, alter Spielstand)
		frei_z[z] = pos(z)
		fk.pflanzen_neu(pos(z))
	da[z] = figur_bauen(z, main, Vector3(float(o[0]), 0, float(o[1])), float(o[2]))
	fk.kollision(da[z].n, [[Vector3(1.25, 1.9, 1.25), Vector3(0, 0.95, 0)], [Vector3(1.0, 0.9, 0.7), Vector3(0, 0.45, -0.95)]])
	_spielen(z, 0.0)


## Figur mit Instrument und Ton, im Wald und als Vorgruppe auf dem Platz (konzertschau.gd)
func figur_bauen(z: int, eltern: Node, ort_: Vector3, dreh: float) -> Dictionary:
	var __a := Time.get_ticks_usec()
	var __r = _x_figur_bauen(z, eltern, ort_, dreh)
	var __k := Time.get_ticks_usec() - __a
	if __k > 800 and "mt_log" in main: main.mt_log["  musikanten.figur_bauen"] = int(main.mt_log.get("  musikanten.figur_bauen", 0)) + __k
	return __r


func _x_figur_bauen(z: int, eltern: Node, ort_: Vector3, dreh: float) -> Dictionary:
	var L: Array = LEUTE[z]
	var n := Node3D.new()
	n.name = "Musikant%d" % z
	n.position = ort_
	n.rotation.y = dreh
	eltern.add_child(n)
	var h := 0.0
	if L[0] != "horn":  # das Alphorn steht mit dem Trichter auf dem Waldboden
		fk.teil(n, GLB, "IPodest", Vector3(0, 0, 0))
		h = 0.19
	var f := Figuren.bauen(main, n, L[1], Vector3(0, h, 0), 0.0, L[2], L[3])
	var d := {"n": n, "f": f, "teile": [], "l": Vector3.ZERO, "r": Vector3.ZERO, "pause": 0.4, "nick": 0.0, "ruf": 0.0, "bogen": null, "haende": _haende(z)}
	fk.teil(n, GLB, "IHut", HUT_POS, 0.4)
	var c: Vector3 = BRUST[L[1]]
	match L[0]:
		"banjo":
			var b: Node3D = fk.teil(f.k, GLB, "IBanjo", c + Vector3(0.08, -0.06, 0), 0.0, 0.9)
			b.rotation.z = PI - 0.38
		"floete":
			fk.teil(f.k, GLB, "IFloete", MUND[L[1]], 0.0, 1.0).rotation.x = -0.55
		"marimba":
			fk.teil(f.n, "dorf", "Marimba", Vector3(0, -h if L[1] == "holz" else -h - 0.12, -0.95))
		"bass":
			fk.teil(f.n, "dorf", "Kontrabass", Vector3(-0.24, -h, -0.88), 0.12, 0.92)
		"akkordeon":
			d.teile = [fk.teil(f.k, GLB, "IAkkoSeite", c, PI), fk.teil(f.k, GLB, "IAkkoSeite", c), fk.teil(f.k, GLB, "IAkkoBalg", c)]
		"horn":
			var hn: Node3D = fk.teil(f.n, GLB, "IHorn", MUND.holz, 0.0, 1.35)
			hn.rotation.x = -0.36
		"geige":
			var g: Node3D = fk.teil(f.k, GLB, "IGeige", _geige(L[1]), 0.5, 1.1)
			g.rotation.x = 0.08
			d.bogen = fk.teil(f.k, GLB, "IBogen", Vector3.ZERO, 0.0, 1.1)
		"trommel":
			fk.teil(f.n, GLB, "Trommel", Vector3(0, -h, -0.95), 0.0, 0.75 if L[1] == "tukan" else 0.95)
	if L[0] in ["marimba", "trommel"]:
		for a in ["arm_l", "arm_r"]:
			var s: Node3D = fk.teil(f[a], GLB, "ISchlegel", f.hand, 0.0, 0.85)
			s.rotation.x = PI  # verlängert den Arm
	d["ton"] = AudioStreamPlayer3D.new()
	var ton: AudioStreamPlayer3D = d.ton
	ton.stream = load("res://musikanten/z%02d.ogg" % z)
	ton.unit_size = 7.0
	ton.max_distance = HOER + 8.0
	ton.position = Vector3(0, 1.2, -0.4)
	ton.bus = main.juke.band_bus()
	n.add_child(ton)
	d["blase"] = fk.blase(n, {"holz": 2.75, "affe": 2.4, "tukan": 1.8}[L[1]] + (0.35 if L[3] != "" else 0.0))
	return d


func _geige(art: String) -> Vector3:
	return {"holz": Vector3(-0.16, 1.17, -0.3), "affe": Vector3(-0.14, 1.05, -0.3)}.get(art, Vector3(-0.15, 0.8, -0.3))


# ---------------------------------------------------------------- Ablauf

func _process(delta: float) -> void:
	if not main.in_game or main.prog.is_empty():
		return
	acc -= delta
	such_acc += delta
	if multiplayer.is_server() and such_acc > 13.0:  # erst wenn die Welt steht
		such_acc = 12.6
		_host_platz()
	if headless:
		return
	var lp = main.local_player
	if lp == null:
		return
	var mp: Vector3 = main._flat(lp.global_position)
	if acc <= 0.0:
		acc = 0.5
		for k in orte():
			var z := int(k)
			var p := pos(z)
			if p == Vector3.INF or not LEUTE.has(z):
				continue
			var ab: float = mp.distance_to(p)
			var fort: bool = z == fk.konzertschau.vor_z and not fk.konzertschau.gast.is_empty()  # steht gerade im Camp auf dem Platz
			if ab < SICHT and not da.has(z) and not fort:
				_bauen(z)
			elif (ab > WEG or fort) and da.has(z):
				(da[z].n as Node3D).queue_free()
				da.erase(z)
	for z in da:
		var ab: float = mp.distance_to((da[z].n as Node3D).position)
		_ton(z, ab, delta)
		if ab < 45.0:
			bild(z, ab, delta, da[z])


## Ton: läuft nur in der Nähe, nach jedem Lied eine kurze Pause. Ohne Tonhöhen-Zufall, die Stimmung bleibt genau.
func _ton(z: int, ab: float, delta: float) -> void:
	var d: Dictionary = da[z]
	var ton: AudioStreamPlayer3D = d.ton
	var still: bool = ab > HOER + 6.0 or fk.gitarre.spielt_nah((da[z].n as Node3D).position, 40.0)  # Update 149: hört zu, wenn ein Spieler Gitarre spielt
	if ton.playing:
		d["blende"] = move_toward(float(d.get("blende", 0.0)), 0.0 if still else 1.0, delta * 1.2)  # kommt und geht weich
		ton.volume_db = linear_to_db(maxf(0.0001, float(d.blende))) - 1.0
		if still:
			if float(d.blende) <= 0.0:
				ton.stop()
		elif ab < 8.0 and not z in lieder():
			hoer_t = hoer_t + delta if hoer_z == z else 0.0
			hoer_z = z
			if hoer_t > LERN_S:
				hoer_t = -20.0  # falls der Host nein sagt, erst später wieder fragen
				req_lied.rpc_id(1, z)
		return
	d.pause = float(d.pause) - delta
	if ab < HOER and float(d.pause) <= 0.0 and not still:
		_spielen(z, 0.0)


## für hackgefuehl.umgebung: spielt hier gerade jemand?
func spielt_nah(pp: Vector3) -> bool:
	for z in da:
		if (da[z].ton as AudioStreamPlayer3D).playing and pp.distance_to((da[z].n as Node3D).position) < HOER:
			return true
	return false


## Zwei Hände mit ihren Tönen: Schlegel wechseln sich ab, sonst führt die rechte alles und w ist Tonhöhe 0..127 plus AUF im Wechsel
func _haende(z: int) -> Array:
	var h := [SATZ.Hand.new(), SATZ.Hand.new()]
	var nt: Array = NOTEN[z]
	var zwei: bool = LEUTE[z][0] in ["marimba", "trommel"]
	var tief := 127
	var hoch := 0
	for i in range(1, nt.size(), 3):
		tief = mini(tief, nt[i])
		hoch = maxi(hoch, nt[i])
	for i in nt.size() / 3:
		var lage := (int(nt[i * 3 + 1]) - tief) * 127 / maxi(1, hoch - tief)
		h[i % 2 if zwei else 1].dazu(nt[i * 3], lage | (SATZ.AUF if i % 2 == 1 else 0), nt[i * 3 + 2])
	return h


func _spielen(z: int, ab_s: float) -> void:
	var __a := Time.get_ticks_usec()
	_x__spielen(z, ab_s)
	var __k := Time.get_ticks_usec() - __a
	if __k > 800 and "mt_log" in main: main.mt_log["  musikanten._spielen"] = int(main.mt_log.get("  musikanten._spielen", 0)) + __k


func _x__spielen(z: int, ab_s: float) -> void:
	for h in da[z].haende:
		h.i = 0
	da[z].pause = PAUSE_S
	da[z]["blende"] = 0.0
	(da[z].ton as AudioStreamPlayer3D).volume_db = -60.0
	(da[z].ton as AudioStreamPlayer3D).play(ab_s)


## Schläge seit Liedanfang, -1 = gerade Pause
func schlag(z: int, d: Dictionary = da.get(z, {})) -> float:
	var ton: AudioStreamPlayer3D = d.ton
	return ton.get_playback_position() * float(BPM[z]) / 60.0 if ton.playing else -1.0


## Arm so drehen, dass die Hand zum Zielpunkt zeigt (Figur-Raum)
func _arm(f: Dictionary, a: String, ziel: Vector3) -> void:
	var arm: Node3D = f[a]
	arm.quaternion = Quaternion((f.hand as Vector3).normalized(), (ziel - arm.position).normalized())


func bild(z: int, ab: float, delta: float, d: Dictionary) -> void:
	var f: Dictionary = d.f
	var L: Array = LEUTE[z]
	var b := schlag(z, d)
	var an := b >= 0.0
	if not an:
		b = Time.get_ticks_msec() * 0.0004
	var laut := 1.0 if an else 0.15
	d.nick = maxf(0.0, float(d.nick) - delta)
	var k: Node3D = f.k
	k.position.y = absf(sin(b * PI)) * 0.045 * laut
	k.rotation.z = sin(b * PI * 0.5) * 0.05 * laut
	k.rotation.x = -0.75 * sin(clampf(float(d.nick) / 1.4, 0.0, 1.0) * PI)  # Verbeugung nach der Münze
	if f.art in ["holz", "affe"]:
		(f.kopf as Node3D).rotation.z = sin(b * PI * 0.5 + 0.6) * 0.1 * laut
	var c: Vector3 = BRUST[f.art]
	var ms := int((d.ton as AudioStreamPlayer3D).get_playback_position() * 1000.0) if an else -99999
	for h in d.haende:
		h.lauf(ms)
	var re: SATZ.Hand = d.haende[1]
	var lage := (re.wert(64) & 127) / 127.0               # Tonhöhe im Lied: 0 tiefster, 1 höchster Ton
	d["lage"] = lerpf(float(d.get("lage", 0.5)), lage, minf(1.0, delta * 16.0))
	lage = d.lage
	var ton := 1.0 if an and re.klingt() else 0.0
	var stoss := exp(-re.seit / 90.0) if an else 0.0      # kurz nach jedem Ton
	var strich := re.strich() if an else 0.5
	var l := c
	var r := c
	match L[0]:
		"banjo":  # links greift: hohe Töne näher am Bauch, rechts zupft jeden Ton
			var hals := Vector3(-0.93, 0.37, 0)
			l = c + hals * (0.54 - 0.24 * lage) + Vector3(0.08, 0, -0.04)
			r = c + Vector3(0.12, -0.13 + 0.22 * strich, -0.1)
		"floete":  # Finger wandern mit der Tonhöhe, bei langen Tönen macht er sich lang
			var ri := Vector3(0, -0.52, -0.85)
			l = MUND[f.art] + ri * (0.2 + 0.04 * lage)
			r = MUND[f.art] + ri * (0.4 + 0.05 * (1.0 - lage) + 0.012 * stoss)
			k.position.y = k.position.y * 0.4 + 0.05 * ton * lage
		"marimba", "trommel":  # tiefe Töne links, hohe rechts, der Schlegel trifft genau mit dem Ton
			var mitte := Vector3(0, 0.66, -0.95) if f.art in ["holz", "affe"] else Vector3(0, 0.62, -0.95)
			var breit := 0.42 if L[0] == "marimba" else 0.15
			var zi := []
			for q in 2:
				var h: SATZ.Hand = d.haende[q]
				var x := ((h.naechster(64) if h.bis < 300 or h.seit > 130 else h.wert(64)) & 127) / 127.0 * 2.0 - 1.0
				var mx: float = lerpf(float(d.get("mx%d" % q, 0.0)), x, minf(1.0, delta * 18.0))
				d["mx%d" % q] = mx
				zi.append(mitte + Vector3(mx * breit + (0.1 if q == 1 else -0.1), 0.03 + (0.42 * h.hoehe(140) if an else 0.12), 0))
			l = zi[0]
			r = zi[1]
		"bass":
			l = Vector3(-0.24, 1.52 - 0.3 * lage, -0.72)
			r = Vector3(-0.17 + 0.16 * strich, 0.86, -0.72)
		"akkordeon":  # der Balg wechselt mit jedem Ton die Richtung
			d["zug"] = lerpf(float(d.get("zug", 0.235)), 0.155 + 0.17 * strich if an else 0.235, minf(1.0, delta * 5.0))
			var zug: float = d.zug
			(d.teile[0] as Node3D).position = c + Vector3(-zug, 0.0, 0)
			(d.teile[1] as Node3D).position = c + Vector3(zug, 0.0, 0)
			(d.teile[2] as Node3D).scale.x = (zug - 0.02) / 0.293
			l = c + Vector3(-zug - 0.05, 0, 0.02)
			r = c + Vector3(zug + 0.05, 0.12 * (lage - 0.5) - 0.02 * stoss, 0.02)
		"horn":
			l = MUND.holz + Vector3(-0.05, -0.24, -0.36)
			r = MUND.holz + Vector3(0.05, -0.36, -0.52)
			k.position.y = k.position.y * 0.3 + 0.03 * ton * lage
		"geige":  # Bogen: ab, auf, ab ... so lange, wie der Ton dauert
			var g := _geige(f.art)
			var hals := Vector3(-0.48, 0.05, -0.87)
			var u := Vector3(-0.87, -0.12, 0.48).normalized()
			var weg := clampf(re.seit / maxf(120.0, re.d[re.i - 1]), 0.0, 1.0) if an and re.i > 0 else 0.5
			var zieht := (weg * 2.0 - 1.0) * (-1.0 if re.wert() & SATZ.AUF else 1.0)
			d["bo"] = lerpf(float(d.get("bo", 0.0)), 0.14 * zieht, minf(1.0, delta * 25.0))
			var kreuz := g + hals * 0.24 + Vector3(0, 0.11, 0)
			var bo: Node3D = d.bogen
			var ob := Vector3.UP.slide(u).normalized()
			bo.basis = Basis(u.cross(ob), u, ob) * 1.1
			bo.position = kreuz - u * (0.2 + float(d.bo)) + ob * 0.02
			l = g + hals * (0.47 - 0.06 * lage)
			r = bo.position - u * 0.13
	_arm(f, "arm_l", l)
	_arm(f, "arm_r", r)
	if f.art == "tukan":  # kleine Flügel: weiter ausholen
		(f.arm_l as Node3D).rotation.z -= 0.3 * (d.haende[0] as SATZ.Hand).hoehe(140) * laut
		(f.arm_r as Node3D).rotation.z += 0.3 * re.hoehe(140) * laut
	var bl: Label3D = d.blase
	d.ruf = float(d.ruf) - delta
	if ab < 6.0 and float(d.ruf) < -25.0:
		d.ruf = 4.0
		bl.text = L[6]
	bl.visible = float(d.ruf) > 0.0


# ---------------------------------------------------------------- Lied lernen, Münze

@rpc("any_peer", "call_local", "reliable")
func req_lied(z: int) -> void:
	var s: int = main._sender()
	if multiplayer.is_server() and pos(z) != Vector3.INF and main._player(s) and main._flat(main._player(s).global_position).distance_to(pos(z)) < 12.0:
		lernen(s, z)


## Host: neues Lied fürs Team-Liederbuch. Einmal je Lied, dazu eine kleine Frucht
func lernen(s: int, z: int) -> bool:
	if not LEUTE.has(z) or z > main.unlocked_zone or z in lieder():
		return false
	main.prog["lieder"] = lieder() + [z]
	var n := lieder().size()
	main._give(s, "gold" if n % 5 == 0 else "melone", 1)
	main._send_team(0, "Neues Lied im Liederbuch: %s (%d von 25)%s" % [LEUTE[z][5], n, ". Dafür gibt es eine Goldene Frucht!" if n % 5 == 0 else ""])
	lied_fx.rpc(z)
	return true


@rpc("authority", "call_local", "reliable")
func lied_fx(z: int) -> void:
	if headless or not da.has(z):
		return
	da[z].nick = 1.4
	main.confetti_at((da[z].n as Node3D).position + Vector3(0, 2.2, 0))
	main.play_sfx("applaus", (da[z].n as Node3D).position, -4.0)
	main.overlay_auffrischen()


@rpc("any_peer", "call_local", "reliable")
func req_muenze(z: int) -> void:
	var s: int = main._sender()
	if multiplayer.is_server() and pos(z) != Vector3.INF and main._player(s) and main._flat(main._player(s).global_position).distance_to(pos(z)) < 8.0:
		if muenze(s, z):
			main._send_team(0, "")
			muenze_fx.rpc(s, z)


func muenze(s: int, z: int) -> bool:
	var p: float = fk.preis(MUENZE)
	if not LEUTE.has(z) or z > main.unlocked_zone or main.money < p or not fk.heute_frei(s, "hut%d" % z, 1):
		return false
	main.money -= p
	fk.heute_plus(s, "hut%d" % z)
	fk.buff(s, "ohrwurm", OHRWURM_S)
	return true


@rpc("authority", "call_local", "reliable")
func muenze_fx(peer: int, z: int) -> void:
	if headless or not da.has(z):
		return
	var n: Node3D = da[z].n
	var p = main._player(peer)
	var von: Vector3 = p.global_position + Vector3(0, 1.4, 0) if p else n.position + Vector3(0, 2, 0)
	var nach: Vector3 = n.global_transform * (HUT_POS + Vector3(0, 0.12, 0))
	var m: MeshInstance3D = fk.teil(main, "welt6", "Muenze", von)
	main.play_sfx("pling", von, -8.0)
	var tw := m.create_tween()
	tw.tween_method(func(t: float):
		m.global_position = von.lerp(nach, t) + Vector3(0, sin(t * PI) * 0.8, 0)
		m.rotation = Vector3(t * 12.0, t * 5.0, 0), 0.0, 1.0, 0.6)
	tw.tween_callback(func():
		m.queue_free()
		main.play_sfx("coin", nach, -6.0)
		if da.has(z):
			da[z].nick = 1.4
			da[z].ruf = 3.0
			(da[z].blase as Label3D).text = ["Danke, danke!", "Oh! Eine Münze!", "Dafür gibt es einen Ohrwurm!"][z % 3])
	main.overlay_auffrischen()


# ---------------------------------------------------------------- Ziel, Fenster

func target(_p: Vector3) -> Array:
	for z in da:
		if fk.schaut((da[z].n as Node3D).position + Vector3(0, 1.2, 0), 4.6, 0.9):
			return ["m", z]
	return []


func prompt(t: Array) -> String:
	return "[E] %s und das Liederbuch" % LEUTE[t[1]][4]


func use(t: Array) -> void:
	fenster_z = t[1]
	fk.oeffnen(self, pos(fenster_z))


func fill() -> void:
	var g: Node = main.guistil
	var body: VBoxContainer = main.overlay_body
	main.overlay_title.text = "LIEDERBUCH  %d / 25" % lieder().size()
	var L: Array = LEUTE[fenster_z]
	var z := fenster_z
	var frei: bool = fk.heute_frei(main._my_id(), "hut%d" % z, 1)
	var kn := [["Nochmal spielen", da.has(z), func():
		if da.has(z):
			_spielen(z, 0.0)]]
	if frei:
		kn.append(["Münze geben", true, func(): req_muenze.rpc_id(1, z), fk.preis(MUENZE)])
	g.kachel(body, "f_sprechen", main.guistil.GOLD, L[4], "Spielt: \"%s\"\n%s" % [L[5], "Eine Münze, und du läufst 3 Minuten schneller." if frei else "Danke für die Münze! Nach der Nacht im Camp wieder."], kn, "card_max", -1, true)
	g.leiste(body, "Diese Lieder kennst du")
	var ra: GridContainer = g.raster(body)
	for i in range(1, 26):
		if i in lieder():
			g.kachel(ra, "lied_w%d" % i, main.guistil.GOLD, "%d. %s" % [i, LEUTE[i][5]], "von %s" % LEUTE[i][4], [])
	var fehlt := []
	for i in range(1, mini(main.unlocked_zone, 25) + 1):
		if not i in lieder():
			fehlt.append(str(main.ZONES[i].name))
	if not fehlt.is_empty():
		g.leiste(body, "Hier spielt noch jemand für dich")
		g.absatz(g.blatt(body), ", ".join(fehlt))


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var weit := 0
	for z in range(1, 26):
		var st = load("res://musikanten/z%02d.ogg" % z)
		if st == null or st.get_length() < 9.0 or not LEUTE.has(z) or not BPM.has(z):
			f.append("musikant %d Lied fehlt" % z)
		var o := suche(z, [])
		if o.is_empty():
			f.append("musikant %d kein Platz" % z)
		elif main.zone_at(Vector3(o[0], 0, o[1])) != z or main._tree_near(Vector3(o[0], 0, o[1]), 1.2):
			f.append("musikant %d falscher Platz" % z)
		else:
			weit += 1
	var alt = main.prog.get("lieder")
	var alt_l = main.prog.get("tag_limit")
	var geld: float = main.money
	var inv: Dictionary = main.inv.get(1, {}).duplicate()
	main.prog.erase("lieder")
	main.prog.erase("tag_limit")
	main.money = fk.preis(10.0)
	if not lernen(1, 1) or lernen(1, 1) or lernen(1, 99):
		f.append("musikant lernen")
	if not muenze(1, 1) or muenze(1, 1) or not main._srv_buff(1, "ohrwurm"):
		f.append("musikant münze")
	main.money = geld
	main.inv[1] = inv
	main.buffs.get(1, {}).erase("ohrwurm")
	for e in [["lieder", alt], ["tag_limit", alt_l]]:
		if e[1] == null:
			main.prog.erase(e[0])
		else:
			main.prog[e[0]] = e[1]
	print("MUSIKANTEN %d von 25 Plätzen gefunden" % weit)
	return f


func innen_check() -> Array:
	return []


func posen() -> void:
	var ma = main
	for z in [2, 5, 9, 11, 12, 13, 17, 22]:
		ma.shot_posen.append(["musikant%02d" % z, func():
			ma.day_time = 0.5
			var o := orte().duplicate()
			if not o.has(str(z)):
				o[str(z)] = suche(z, [])
				ma.prog["musiker"] = o
			if not da.has(z):
				_bauen(z)
			var n: Node3D = da[z].n
			ma._pose(n.global_transform * Vector3(1.1, 0.2, -3.0), n.global_transform * Vector3(0, 1.1, 0), -0.12)
			await get_tree().create_timer(1.6).timeout])
	ma.shot_posen.append(["liederbuch", func():
		ma.prog["lieder"] = [1, 2, 3]
		fenster_z = 1
		if not da.has(1):
			_bauen(1)
		ma._pose((da[1].n as Node3D).global_transform * Vector3(0.6, 0.2, -3.6), (da[1].n as Node3D).position + Vector3(0, 1.1, 0), -0.05)
		fk.zeig_fenster(self, pos(1))])
