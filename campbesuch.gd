extends "res://spassort.gd"
## Runde 196 Idee E "Besuch aus dem Wald": Leute aus den Zonen, denen ihr schon einmal geholfen habt, kommen tagsüber im Camp vorbei.
## Jeder hat seinen eigenen Grund und sein eigenes Ziel: rein durch ein Tor, die Straße entlang, eine Weile zuschauen und wieder gehen.
## Höchstens zwei zugleich. Mit [E] redet man mit ihnen, beim ersten Mal hat jeder eine Kleinigkeit für dich dabei (nur einmal je Spieler).
## Der Host läuft die Wege (lagerplan.schritt) und schickt sie viermal je Sekunde herum, die anderen gleiten dazwischen.
## Modelle: art/besuch199.py. main.prog.besuch {Name des Spielers: [Zonen, von denen er schon etwas hat]}

const PLATZ := AABB()
const D := "res://models/besuch199.glb"
const HOECHSTENS := 2
const TEMPO := 1.9
const BLEIBT := [60.0, 90.0]
const PAUSE := [420.0, 720.0]
const SENDE_S := 0.25
const VON_WEIT := 77.0
## Zone: [Ziel im Lagerplan, bei der Ankunft, [dort], beim Gehen, Mitbringsel]
const LEUTE := {
	1: ["Holzhof", "Hallo! Ich suche dünnes Holz für Körbe.", ["Hier liegt ja genug für tausend Körbe!", "Darf ich einen Span mitnehmen? Nur einen kleinen."], "Mein Korb ist voll. Bis bald!", "banane"],
	2: ["erfinder", "Hohoho! Baut ihr auch Vogelhäuser?", ["So viele Pläne! Auf keinem ist ein Zapfen.", "Das Dach ist gut. Da passt ein Vogelhaus drauf."], "Hohoho! Die Vögel warten schon.", "harz"],
	3: ["Gaertnerei", "Psst! Ich will nur schnell die Pflanzen begrüßen.", ["Hallo, du Kleine. Du bist aber gewachsen!", "Pflanzen mögen es, wenn man ihnen etwas vorsingt."], "Tschüss, ihr Pflanzen. Tschüss, du auch.", "samen"],
	4: ["garage", "Boing! Braucht hier jemand neue Reifen?", ["Dieser Reifen hüpft gar nicht. Den muss ich retten.", "Aus Gummi könnte man auch das Dach bauen. Dann springt der Regen weg."], "Boing, boing, ich bin weg!", "harz"],
	5: ["Taverne", "Hier riecht es nach Essen. Ich muss nachsehen!", ["Der Wirt nimmt zu wenig Pfeffer. Viel zu wenig!", "Ich habe heimlich umgerührt. Jetzt ist es besser."], "Mein Herd ist noch an! Schnell heim!", "grillfisch"],
	6: ["teich", "Ahoi! Man hat mir gesagt, hier gibt es Wasser.", ["Der Teich ist zu klein für mein Boot. Ich habe gemessen.", "Schwimmt da eine Ente? Der Kapitän von dem Teich, nehme ich an."], "Leinen los! Bis zum nächsten Mal!", "fisch"],
	7: ["Wetterstation", "Bin ich hier richtig? Im Nebel war das leichter.", ["Morgen kein Nebel? Wie schade.", "Der Hahn da oben zeigt immer woanders hin. Der arme Kerl."], "Ich gehe dem Nebel nach. Oder er mir.", "kokos"],
	8: ["NaturEcke", "Guten Tag! Hier soll es winzige Bäume geben.", ["So klein und schon so krumm! Wunderbar!", "Bitte nicht pusten. Er ist empfindlich."], "Ich muss meinen Orchideen davon erzählen.", "samen"],
	9: ["schreinerei", "Ich höre eine Säge. Sie singt ein bisschen schief.", ["Klopf mal gegen das Brett. Das ist ein Ton in Grün.", "Aus dem Stuhl hätte man eine Geige machen können."], "Ich habe jetzt einen Ohrwurm. Danke dafür.", "harz"],
	10: ["Waschbach", "Quak. Ich meine, guten Tag. Wohnt hier ein Frosch?", ["Da! Ein Frosch! Nein, ein Stein. Ein sehr netter Stein.", "Frösche baden nur in Wasser, das ihnen gefällt."], "Ich trage den Stein in mein Heft ein. Quak!", "fisch"],
	11: ["HolzTurm", "Wo ist denn hier etwas zum Klettern?", ["Der Turm wackelt. Genau so mag ich das.", "Oben war es gemütlich. Runter war es schneller."], "Bis bald! Ich nehme den Weg über die Dächer.", "kokos"],
	12: ["SkulpturenPark", "Hm. Guten Tag. Ich wollte eure Kunst sehen.", ["Aus Holz. Hm. Stein wäre schwerer gewesen.", "Die Nase ist gut. Nasen sind schwierig."], "Hm. Schön hier. Sag es keinem.", "kupfer"],
	13: ["portal", "Halt! Wer geht hier hindurch? Ach, das bin ja ich.", ["Man geht hinein und ist weg? So etwas nenne ich eine schlechte Brücke.", "Ich passe kurz darauf auf. Einer muss es ja tun."], "Ich muss zurück. Meine Brücke hat Heimweh.", "eisen"],
	14: ["Karawane", "Ich bringe Sirup! Na ja, ich habe welchen getragen. Und gekostet.", ["Der Händler will Sirup gegen einen Teppich tauschen. Ich denke nach.", "Alles hier klebt ein bisschen. Das bin leider ich."], "Mein Sirup kocht über! Tschüss!", "honig"],
	15: ["Badehaus", "Zwick! Keine Angst, sie macht das zur Begrüßung.", ["Meine Krabbe wollte mal warm baden.", "Sie sagt, das Wasser ist prima. Sie sagt es mit der Schere."], "Komm, Krabbe. Nein, die Seife bleibt hier.", "fisch"],
	16: ["schmiede", "Endlich ein Ort, der so heiß ist wie zu Hause!", ["Für ein Feuer ohne Vulkan ist das gar nicht schlecht.", "Ich messe mal. Heiß. Das habe ich mir gedacht."], "Mir wird kalt. Ich gehe zurück zum Vulkan.", "gluterz"],
	17: ["Koehlerplatz", "Hust. Tag auch. Wie läuft eure Kohle?", ["Der Meiler duftet. Duften ist gut.", "Ihr habt sauber gestapelt. Mein Bruder kann das nicht."], "Hust. War schön. Jetzt brauche ich ein Bad.", "kohle"],
	18: ["Museum", "Kling, klang! Habt ihr hier Kristalle?", ["Der funkelt links herum. Das können nur wenige.", "Wenn alle still sind, summt die Vitrine."], "Kling, klang, ich geh dann mal lang!", "kristall"],
	19: ["Harzkueche", "Hihihi! Ich rieche einen Kessel!", ["Ein Löffel Harz, zwei Löffel Geduld. Oder umgekehrt?", "Meine Suppe zu Hause ist leider weggelaufen."], "Hihihi! Mein Pilz ruft. Er ruft wirklich.", "pilz"],
	20: ["Tierhaus", "Habt ihr mein Lama gesehen? Es sieht aus wie eine Wolke.", ["Guten Tag, Tier. Bist du eine Wolke? Nein? Schade.", "Die Tiere hier haben es warm. Meine auch, die sind aus Wolle."], "Da oben ist es! Nein, das war eine echte Wolke.", "banane"],
	21: ["Wunschbrunnen", "Ich brauche gutes Wasser für den Tee.", ["Ein Tropfen noch. Nein, halber Tropfen. Jetzt.", "Der Brunnen sagt nichts. Das macht ihn zu einem guten Gast."], "Der Tee ist fertig. Ich muss los, bevor er es merkt.", "honig"],
	22: ["trophaeen", "Eins, zwei, drei Leute. Moment, ich zähle noch einmal.", ["Drei Pokale. Oder vier. Bitte nicht bewegen!", "Alles glänzt. Ich fühle mich wie zu Hause."], "Tausend Schritte bis heim. Ich zähle sie jedes Mal.", "kupfer"],
	23: ["Leuchtturm", "Guten Tag! Bei Tag sehe ich so schlecht Sterne.", ["Das ist also ein Stern auf einem Stiel. Sehr klug.", "Wenn das Licht dreimal blinkt, winke ich dreimal zurück."], "Es wird bald dunkel. Meine Lieblingszeit!", "splitter"],
	24: ["muehle", "Leise bitte! Eure Säge spielt gerade ein Solo.", ["Das ist ein hohes C. Mit Spänen.", "Ich würde die Säge gern mit auf Tour nehmen."], "Ich gehe auf Zehenspitzen. Hört ihr? Eben nicht.", "kristall"],
	25: ["WunderGarten", "Ich habe gewusst, dass du heute hier stehst.", ["Dieser Garten erinnert sich an jeden Schritt.", "Ich war hier, als alles noch ein Samenkorn war."], "Der Wald ruft mich. Er ruft sehr leise.", "bernstein"],
}

var gaeste := []              # Host: {z, p, ry, ph 0 kommt 1 da 2 geht, weg: [Punkte], i, t, m: merkt sich schritt()}
var pause := 60.0
var zuletzt := []             # Host: wer kürzlich da war, kommt erst nach den anderen wieder
var sende_t := 0.0
var stand_ms := 0             # letzte Nachricht vom Host
var bilder := {}              # Zone -> Figur {n, k, arm_l, arm_r, bein_l, bein_r, hin, ry, ph, geh, wort, wort_t}


func _init() -> void:
	pass


func offen() -> bool:
	return not bekannte().is_empty()


# ---------------------------------------------------------------- Wege

## Wo steht man vor dem Ziel?
static func vor(nm: String) -> Vector3:
	var e: Array = LP.PLAN[nm]
	return LP.ort(nm) + Basis(Vector3.UP, LP.dreh(nm)) * Vector3(0, 0, -float(e[4]) * 0.5 - 1.2)


## Vom Tor über die Straßen bis vor das Ziel. seite = welche Hälfte der Straße, damit sich zwei nicht im Weg stehen
static func weg_zu(nm: String, seite: float) -> Array:
	var ziel := vor(nm)
	var r := ziel - LP.MITTE
	var wahl := [[absf(r.x) if absf(r.z) > LP.PLATZ_R else 99.0, 0], [absf(r.z) if absf(r.x) > LP.PLATZ_R else 99.0, 1], [absf(r.z + LP.GASSE_Z), 2], [absf(r.z - LP.GASSE_Z), 3]]
	wahl.sort_custom(func(a, b): return a[0] < b[0])
	var l := []
	match wahl[0][1]:
		0:
			l = [Vector3(seite, 0, signf(r.z) * VON_WEIT), Vector3(seite, 0, r.z)]
		1:
			l = [Vector3(signf(r.x) * VON_WEIT, 0, seite), Vector3(r.x, 0, seite)]
		_:
			var z: float = LP.GASSE_Z * (-1.0 if wahl[0][1] == 2 else 1.0)
			l = [Vector3(seite, 0, signf(z) * VON_WEIT), Vector3(seite, 0, z), Vector3(r.x, 0, z)]
	return l.map(func(p): return p + LP.MITTE) + [ziel]


# ---------------------------------------------------------------- Host

## Wem habt ihr schon einmal geholfen?
func bekannte() -> Array:
	return LEUTE.keys().filter(func(z): return z <= int(main.unlocked_zone) and int(fk.zonenleute.daten(z)[0]) >= 1)


func _kann(z: int) -> bool:
	if main.baustellen.zu(LEUTE[z][0]) or zuletzt.has(z) or gaeste.any(func(g): return g.z == z):
		return false
	return not _daheim_gebraucht(z)


## Steht gerade jemand bei ihm im Wald? Dann bleibt er dort. Aus der Zone daneben sieht man nur seinen leeren Platz (zonenleute._process)
func _daheim_gebraucht(z: int) -> bool:
	return main.players_node.get_children().any(func(p): return main.zone_at(p.global_position) == z)


func _im_camp() -> bool:
	return main.players_node.get_children().any(func(p): return main._flat(p.global_position).distance_to(LP.MITTE) < 60.0)


func _tag() -> bool:
	return main.day_time > 0.27 and main.day_time < 0.62


func kommt(z: int) -> void:
	var w := weg_zu(LEUTE[z][0], 1.4 if gaeste.is_empty() or gaeste[0].seite < 0.0 else -1.4)
	gaeste.append({"z": z, "p": w[0], "ry": 0.0, "ph": 0, "weg": w, "i": 1, "t": 0.0, "m": {}, "seite": 1.4 if gaeste.is_empty() or gaeste[0].seite < 0.0 else -1.4})
	zuletzt = (zuletzt + [z]).slice(-maxi(0, mini(8, bekannte().size() - 2)))


func _host(delta: float) -> void:
	if gaeste.size() < HOECHSTENS and _tag():
		pause -= delta
		if pause <= 0.0:
			pause = 15.0
			var l: Array = main.ereignisse.waehle("gast", bekannte().filter(_kann))
			if not l.is_empty() and _im_camp() and not fk.campfest.laeuft() and fk.konzert.phase == "":  # beim Konzert ist die Straße voll
				var z: int = l.pick_random()
				if not main.ereignisse.darf("gast:%d" % z):
					return
				kommt(z)
				pause = randf_range(PAUSE[0], PAUSE[1])
	for g in gaeste.duplicate():
		_schritt(g, delta)
		if g.ph == 3 or _daheim_gebraucht(g.z):
			gaeste.erase(g)
			if gaeste.is_empty():
				stand.rpc([])
	sende_t -= delta
	if sende_t <= 0.0 and not gaeste.is_empty():
		sende_t = SENDE_S
		stand.rpc(gaeste.map(func(g): return [g.z, snappedf(g.p.x, 0.01), snappedf(g.p.z, 0.01), snappedf(g.ry, 0.01), g.ph]))


func _schritt(g: Dictionary, delta: float) -> void:
	if g.ph == 1:
		var zu: Vector3 = LP.ort(LEUTE[g.z][0]) - g.p
		g.ry = lerp_angle(g.ry, atan2(-zu.x, -zu.z), minf(1.0, delta * 4.0))
		g.t -= delta
		if g.t <= 0.0:
			g.ph = 2
			g.weg.reverse()
			g.i = 1
		return
	# Wer mit ihm reden will, braucht ihm nicht nachzulaufen
	if main.players_node.get_children().any(func(p): return main._flat(p.global_position).distance_to(g.p) < 2.4):
		g.halt = float(g.get("halt", 0.0)) + delta
		if g.halt < 12.0:
			return
	elif g.get("halt", 0.0) > 0.0:
		g.halt = maxf(0.0, g.halt - delta * 0.3)
	var ziel: Vector3 = g.weg[g.i]
	var neu: Vector3 = main.lplan.schritt(g.m, g.p, ziel, TEMPO * delta, delta)
	var r: Vector3 = neu - g.p
	if r.length() > 0.001:
		g.ry = lerp_angle(g.ry, atan2(-r.x, -r.z), minf(1.0, delta * 6.0))
	g.p = neu
	if neu.distance_to(ziel) < 0.7 or g.m.get("fest", false):
		g.i += 1
		if g.i >= g.weg.size():
			g.ph += 1
			g.t = randf_range(BLEIBT[0], BLEIBT[1])


@rpc("any_peer", "call_local", "reliable")
func req_reden(z: int) -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var p: Node3D = main._player(s)
	if p == null or not LEUTE.has(z) or not gaeste.any(func(g): return g.z == z and main._flat(p.global_position).distance_to(g.p) < 6.0):
		return
	var d: Dictionary = main.prog.get_or_add("besuch", {})
	var schon: Array = d.get_or_add(main._pname(s), [])
	if schon.any(func(x): return int(x) == z):
		return
	schon.append(z)
	main._give(s, LEUTE[z][4], 1)
	main._tell(s, "%s hat dir etwas mitgebracht: %s!" % [fk.zonenleute.LEUTE[z].n, main.ITEMS[LEUTE[z][4]].name])
	main.sync_prog.rpc(main.prog)


# ---------------------------------------------------------------- Alle Rechner

@rpc("authority", "call_local", "unreliable_ordered")
func stand(l: Array) -> void:
	stand_ms = Time.get_ticks_msec()
	if headless:
		return
	var da := {}
	for e in l:
		da[int(e[0])] = true
		if not bilder.has(int(e[0])):
			bilder[int(e[0])] = _figur(int(e[0]), Vector3(e[1], 0, e[2]))
		var b: Dictionary = bilder[int(e[0])]
		b.hin = Vector3(e[1], 0, e[2])
		b.ry = e[3]
		if b.ph != int(e[4]):
			b.ph = int(e[4])
			b.wort_t = 1.5
	for z in bilder.keys():
		if not da.has(z):
			bilder[z].n.queue_free()
			bilder.erase(z)


func _figur(z: int, p: Vector3) -> Dictionary:
	var n := Node3D.new()
	n.name = "Besuch%d" % z
	main.add_child(n)
	n.global_position = p
	var k := Node3D.new()
	n.add_child(k)
	var f := {"n": n, "k": k, "hin": p, "ry": 0.0, "ph": -1, "geh": 0.0, "wort": 0, "wort_t": 1.5, "still": 0.0}
	for e in [["rumpf", D, "Besuch%dRumpf"], ["bein_l", D, "Besuch%dBeinL"], ["bein_r", D, "Besuch%dBeinR"], ["arm_l", D, "Besuch%dArmL"], ["arm_r", "res://models/natur.glb", "Zone%dArm"]]:
		var mi := MeshInstance3D.new()
		mi.mesh = main.glb_mesh(e[1], e[2] % z)
		mi.position = main.glb_pos(e[1], e[2] % z)
		mi.visibility_range_end = 90.0
		k.add_child(mi)
		f[e[0]] = mi
	f["blase"] = fk.blase(n, 2.15)
	main.laufregel.dazu(n, 1.4)
	var body: StaticBody3D = fk.kollision(n, [[Vector3(0.5, 1.6, 0.5), Vector3(0, 0.8, 0)]])
	body.collision_layer = 0  # man läuft durch ihn hindurch, er soll nie jemanden einklemmen
	return f


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or main.draussen == null:
		return
	if multiplayer.is_server():
		_host(delta)
	if not bilder.is_empty() and Time.get_ticks_msec() - stand_ms > 3000:  # das letzte "alle weg" kann verloren gehen
		stand([])
	for z in bilder:
		_bewegen(z, bilder[z], delta)


func _bewegen(z: int, b: Dictionary, delta: float) -> void:
	var weit: Vector3 = b.hin - b.n.global_position
	b.n.global_position += weit * minf(1.0, delta * 5.0)
	if not fk.nah(b.n, 70.0):
		return
	b.geh = lerpf(b.geh, clampf(weit.length() * 6.0, 0.0, 1.0), minf(1.0, delta * 6.0))
	var t := Time.get_ticks_msec() * 0.001 + z
	var schau: float = b.ry
	var zu: Vector3 = main._flat(main.local_player.global_position - b.n.global_position)
	var redet: bool = zu.length() < 4.0 and b.geh < 0.3
	if redet:
		schau = atan2(-zu.x, -zu.z)
	b.k.rotation.y = lerp_angle(b.k.rotation.y, schau, minf(1.0, delta * 6.0))
	var s: float = sin(t * 8.5) * b.geh
	b.bein_l.rotation.x = s * 0.7
	b.bein_r.rotation.x = -s * 0.7
	b.arm_l.rotation.x = -s * 0.6
	b.arm_r.rotation.x = s * 0.6 if b.geh > 0.2 or b.ph != 1 else 1.2 + sin(t * 3.0) * 0.35
	b.arm_r.rotation.z = lerpf(b.arm_r.rotation.z, 2.5 + sin(t * 8.0) * 0.35 if redet and b.ph != 1 else 0.05, minf(1.0, delta * 8.0))
	b.k.position.y = absf(sin(t * 8.5)) * 0.05 * b.geh
	b.k.scale.y = 1.0 + sin(t * 2.0) * 0.012
	b.wort_t -= delta
	if b.wort_t <= 0.0 and zu.length() < 16.0:
		b.wort_t = 16.0
		_wort(z, b)


func _wort(z: int, b: Dictionary) -> void:
	var e: Array = LEUTE[z]
	b.wort += 1
	sagt(b, 2.15, e[1] if b.ph == 0 else e[3] if b.ph == 2 else e[2][b.wort % 2], 5.0)


# ---------------------------------------------------------------- [E]

func target(_p: Vector3) -> Array:
	for z in bilder:
		if fk.schaut(bilder[z].n.global_position + Vector3(0, 1.0, 0), 3.8, 0.8):
			return [z]
	return []


func prompt(t: Array) -> String:
	return tr("[E] Mit %s reden") % tr(fk.zonenleute.LEUTE[t[0]].n)


func use(t: Array) -> void:
	var b: Dictionary = bilder[t[0]]
	_wort(t[0], b)
	b.wort_t = 12.0
	main.play_sfx("pop", b.n.global_position, -6.0)
	req_reden.rpc_id(1, t[0])


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	for z in LEUTE:
		var e: Array = LEUTE[z]
		if not main.ITEMS.has(e[4]) or not LP.PLAN.has(e[0]) or e[2].size() != 2:
			f.append("campbesuch Zeile %d" % z)
		var ziel := vor(e[0])
		if main.lplan.flaeche(ziel) != "" and not LP.HALLEN.has(main.lplan.flaeche(ziel)):
			f.append("campbesuch: %s steht vor %s auf %s" % [z, e[0], main.lplan.flaeche(ziel)])
	var alt := [main.prog.get("zq", {}).duplicate(true), main.prog.get("besuch"), main.inv.get(1, {}).duplicate(), main.local_player.global_position, main.unlocked_zone]
	main.prog["zq"] = {}
	main.unlocked_zone = 25
	if not bekannte().is_empty():
		f.append("campbesuch: Fremde kommen")
	for z in LEUTE:
		main.prog.zq[str(z)] = [1, 0, 0]
	main.local_player.global_position = Vector3(0, 0, 3000)
	var haengt := []
	for z in LEUTE:  # jeder läuft einmal seinen ganzen Weg hin und zurück
		gaeste = []
		zuletzt = []
		kommt(z)
		var g: Dictionary = gaeste[0]
		for i in 1600:
			_schritt(g, 0.1)
			if g.ph == 1:
				if g.p.distance_to(vor(LEUTE[z][0])) > 4.0:
					haengt.append("%d hin %.0f m" % [z, g.p.distance_to(vor(LEUTE[z][0]))])
				g.t = 0.0
			if g.ph == 3:
				break
		if g.ph != 3 or g.p.distance_to(LP.MITTE) < 66.0:
			haengt.append("%d zurück %s" % [z, str(g.p)])
	print("CAMPBESUCH hängen: ", haengt)
	if haengt.size() > 3:
		f.append("campbesuch kommt nicht an: %s" % str(haengt))
	gaeste = []
	kommt(3)
	main.local_player.global_position = gaeste[0].p + Vector3(1, 0, 0)
	main.prog["besuch"] = {}
	main.inv[1] = {}
	var vorher := int(main.inv.get(1, {}).get("samen", 0))
	req_reden(3)
	req_reden(3)
	if int(main.inv.get(1, {}).get("samen", 0)) != vorher + 1:
		f.append("campbesuch: Mitbringsel nicht genau einmal")
	gaeste = []
	zuletzt = []
	main.prog["zq"] = alt[0]
	if alt[1] == null:
		main.prog.erase("besuch")
	else:
		main.prog["besuch"] = alt[1]
	main.inv[1] = alt[2]
	main.local_player.global_position = alt[3]
	main.unlocked_zone = alt[4]
	return f


func posen() -> void:
	var ma = main
	ma.shot_posen.append(["campbesuch", func():
		ma.day_time = 0.45
		for z in LEUTE:
			ma.prog.get_or_add("zq", {})[str(z)] = [1, 0, 0]
		ma.unlocked_zone = 16
		gaeste = []
		pause = 999.0
		kommt(6)
		kommt(16)
		for g in gaeste:  # schon da
			g.p = vor(LEUTE[g.z][0])
			g.ph = 1
			g.t = 999.0
		var a: Vector3 = gaeste[1].p
		ma._pose(a + Vector3(2.6, 0.2, -3.4), a + Vector3(0, 1.0, 0), 0.0)
		await get_tree().create_timer(3.0).timeout])
	ma.shot_posen.append(["campbesuch_geht", func():
		gaeste[0].ph = 0
		gaeste[0].i = 1
		gaeste[0].p = gaeste[0].weg[1] + Vector3(0, 0, -18.0)
		var p: Vector3 = gaeste[0].p
		ma._pose(p + Vector3(-3.0, 0.2, 7.5), p + Vector3(0, 1.0, 3.0), 0.0)
		await get_tree().create_timer(1.7).timeout])
	ma.shot_posen.append(["campbesuch_alle", func():
		gaeste = []
		stand([])
		var m: Vector3 = LP.MITTE + Vector3(0, 0, -26)
		for z in LEUTE:
			var b := _figur(z, m + Vector3((z - 1) % 9 * 1.1 - 4.4, 0, -1.4 * ((z - 1) / 9)))
			b.k.rotation.y = PI
			b.n.reparent(ma)
		ma._pose(m + Vector3(0, 1.1, 5.5), m + Vector3(0, 0.6, -1.5), 0.0)
		await get_tree().create_timer(1.5).timeout])
