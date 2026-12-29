extends "res://zielmodul.gd"
## Update 213 Leute im Camp: jeden Vormittag kommen zwei Dickköpfe die Nordstraße herunter und zanken um ein Ding. Sie ziehen beide daran, fallen um,
## schmollen Rücken an Rücken unter ihrer eigenen Wolke und vertragen sich wieder. Wer mag, kitzelt sie mit [E], dann geht es schneller.
## Alles hängt an der Tageszeit, darum sehen es alle Rechner gleich. Nur das Kitzeln merkt sich der Host: main.prog.zank {tag, s: Sekunde, wer}
## Außerdem hier: feiern(). Schafft ihr etwas, hüpfen und jubeln alle Leute in der Nähe mit.

const FIGUREN := preload("res://figuren.gd")
const DATEI := "res://models/camp213.glb"
const TAG_S := 720.0
const AB := 0.35                       # Tageszeit, zu der sie losgehen
const TEMPO := 2.3
const ORT := Vector3(8.0, 0, 256.5)
const WEG := [Vector3(-1.4, 0, 208.5), Vector3(-1.4, 0, 254.8), Vector3(6.4, 0, 254.8), ORT]  # zwischen Duell und Geheim-Kasten hindurch zum Platz hinter der Straße
const ZIEHEN := 30.0
const SCHMOLLEN := 90.0
const VERTRAGEN := 122.0
const GEHEN := 150.0
const SATZ := 5.0
const SICHT := 75.0
## Name, Aussehen (main.SKINS), Hut, Größe
const KOEPFE := [["Tilda", 4, "Hut_pflanzer", Vector3(0.95, 0.84, 0.95)], ["Ole", 9, "Hut_saeger", Vector3(1.05, 1.1, 1.05)], ["Martha", 6, "Hut_koehler", Vector3(1.12, 0.92, 1.12)],
	["Pit", 3, "Hut_fahrer", Vector3(0.9, 1.08, 0.9)], ["Lina", 1, "Hut_spaeher", Vector3(0.92, 0.88, 0.92)], ["Jupp", 7, "Hut_traeger", Vector3(1.15, 0.98, 1.15)]]
## [Ding, abwechselnd gesagt, so vertragen sie sich]
const ZANK := [
	["MarEnte", ["Das ist meine Ente! Sie hat meine Augen.", "Unsinn. Sie hat Hunger und schaut darum mich an.", "Ich habe sie Rüdiger genannt!", "Sie heißt Gudrun!", "Rüdiger, komm zu Papa!", "Gudrun, hör nicht hin!"], ["Dann heißt sie eben Rüdiger Gudrun.", "Quak. Sie sagt Ja!"]],
	["MarKissen", ["Das Kissen gehört auf meine Seite vom Bett!", "Wir haben gar kein gemeinsames Bett!", "Eben! Darum ist es ja meins.", "Ich habe drei Jahre darauf geschlafen.", "Man riecht es.", "Das ist Harz! Das ist edel!"], ["Mittagsschlaf? Jeder eine Ecke?", "Ich nehme die weiche."]],
	["MarSchirm", ["Es regnet, also ist es mein Schirm.", "Es regnet doch gar nicht!", "Dann brauchst du ihn ja nicht.", "Ich habe ihn aus dem Wind gefischt!", "Und ich habe ihn dem Wind geliehen!", "Der Wind kennt dich nicht einmal!"], ["Unter den passen auch zwei.", "Aber ich halte ihn. Montags."]],
	["MarTrommel", ["Um sechs Uhr früh trommelt man nicht!", "Das war kein Trommeln. Das war Gefühl.", "Dein Gefühl hat mein Frühstück umgeworfen.", "Dein Frühstück hatte keinen Takt.", "Gib her!", "Nur mit Trommelwirbel!"], ["Und wenn ich dazu pfeife?", "Dann sind wir eine Band!"]],
	["MarWecker", ["Der Wecker geht falsch!", "Nein, du stehst falsch auf.", "Er hat gestern dreimal Mittag geklingelt!", "Drei Mittage sind besser als einer.", "Ich stelle ihn jetzt auf Abend.", "Finger weg vom Morgen!"], ["Drei Mittage klingen eigentlich lecker.", "Sag ich doch. Komm essen!"]],
	["MarBuch", ["Du hast das Ende verraten!", "Es ist ein Kochbuch!", "Ja! Und am Ende gibt es Suppe!", "Das steht vorne drauf!", "Ich lese eben von hinten!", "Dann ist ja der Anfang noch neu!"], ["Lies du vorne, ich lese hinten.", "In der Mitte treffen wir uns."]],
	["MarKanne", ["Du hast meinen Stein gegossen!", "Er sah durstig aus.", "Er ist jetzt nass und beleidigt!", "Steine können gar nicht beleidigt sein.", "Siehst du? Jetzt schweigt er.", "Er hat immer geschwiegen!"], ["Gießen wir ihn morgen zusammen?", "Aber nur mit warmem Wasser."]],
	["MarTopf", ["Die Blume hat mir zuerst gewinkt!", "Das war der Wind.", "Der Wind winkt nicht mit gelben Blättern!", "Mir hat sie zugezwinkert.", "Womit denn?", "Mit Gefühl!"], ["Vielleicht winkt sie uns beiden.", "Dann winken wir jetzt zurück."]],
]
const JUBEL := ["Hurra!", "Bravo, %s!", "Das muss gefeiert werden!", "Juhu!", "Ich wusste, dass ihr das schafft!", "Hoch die Mützen!"]

var paar: Array = []            # zwei Figuren {n, k, kopf, arm_l, arm_r, bein_l, bein_r, blase, wolke}
var paar_tag := -1
var ding: Node3D
var satz_i := -1
var phase := ""
var feier_ms := -100000
var gefragt := -1                # an diesem Tag hat man schon den Schiedsrichter gemacht


func tag() -> int:
	return int(main.draussen.klima.tage())


func offen() -> bool:
	return true


func zank() -> Array:
	return ZANK[posmod(tag(), ZANK.size())]


## Wer heute zankt: jeden Tag ein anderes Paar
static func wer(t: int) -> Array:
	var a := posmod(t, KOEPFE.size())
	return [a, posmod(a + 1 + posmod(t / KOEPFE.size(), KOEPFE.size() - 1), KOEPFE.size())]


func weg_s() -> float:
	return range(WEG.size() - 1).reduce(func(a, i): return a + WEG[i].distance_to(WEG[i + 1]), 0.0) / TEMPO


## Sekunden seit dem Losgehen, -1 = heute nicht (mehr) da. Hat jemand gekitzelt, springt die Zeit zum Vertragen
func sek() -> float:
	var s: float = (main.day_time - AB) * TAG_S
	var z: Dictionary = main.prog.get("zank", {})
	if int(z.get("tag", -1)) == tag() and s >= float(z.get("s", 9999.0)):
		s = VERTRAGEN + (s - float(z.s))
	return s if s >= 0.0 and s < GEHEN + weg_s() else -1.0


static func welche(s: float) -> String:
	return "weg" if s < 0.0 else ("kommen" if s < ZIEHEN else ("ziehen" if s < SCHMOLLEN else ("schmollen" if s < VERTRAGEN else ("vertragen" if s < GEHEN else "gehen"))))


## Ort auf dem Weg nach m Metern, um seit zur Seite
static func auf(m: float, seit: float) -> Array:
	var p: Vector3 = WEG[-1]
	var d := Vector3.RIGHT
	for i in WEG.size() - 1:
		var l: float = WEG[i].distance_to(WEG[i + 1])
		d = (WEG[i + 1] - WEG[i]).normalized()
		if m <= l:
			p = WEG[i] + d * maxf(m, 0.0)
			break
		m -= l
	return [p + d.cross(Vector3.UP) * seit, d]


func _process(delta: float) -> void:
	if headless or main == null or not main.in_game or main.prog.is_empty() or main.local_player == null:
		return
	var s := sek()
	var da: bool = s >= 0.0 and main.tutor.fertig() and main._flat(main.local_player.global_position).distance_to(ORT) < SICHT
	if not da:
		if not paar.is_empty():
			_weg()
		return
	if paar_tag != tag():
		_weg()
		_bauen_paar()
	_spiel(s, delta)


func _weg() -> void:
	for f in paar:
		f.n.queue_free()
	if ding:
		ding.queue_free()
	ding = null
	paar = []
	paar_tag = -1


func _bauen_paar() -> void:
	paar_tag = tag()
	satz_i = -1
	phase = ""
	for i in wer(tag()):
		var e: Array = KOEPFE[i]
		var f: Dictionary = FIGUREN.bauen(main, main, "holz", auf(0.0, 0.0)[0], 0.0, e[1], e[2])
		f.n.name = "Zank%s" % e[0]
		f.n.set_meta("darf_rein", true)
		f.k.scale = e[3]
		f["blase"] = fk.blase(f.n, 2.6)
		f["wolke"] = fk.teil(f.n, "camp213", "MarWolke", Vector3(0, 2.35, 0))
		f.wolke.visible = false
		paar.append(f)
	ding = Node3D.new()
	main.add_child(ding)
	fk.teil(ding, "camp213", zank()[0], Vector3(0, -0.25, 0))


func _spiel(s: float, delta: float) -> void:
	var ph := welche(s)
	var t := Time.get_ticks_msec() * 0.001
	if ph != phase:
		if ph == "schmollen" and phase == "ziehen":
			main.play_sfx("plumps", ORT, -6.0)
			main.chips(ORT + Vector3(0, 0.3, 0), Color(0.8, 0.75, 0.6), 14)
		elif ph == "vertragen" and phase != "":
			main.play_sfx("kicher", ORT, -5.0, 0.7)
		phase = ph
		satz_i = -1
	var ziel := [Vector3.ZERO, Vector3.ZERO]
	for i in 2:
		var f: Dictionary = paar[i]
		var sg := -1.0 if i == 0 else 1.0
		var steh: Vector3 = ORT + Vector3(sg * 0.95, 0, 0)
		var dir := Vector3(-sg, 0, 0)       # schauen sich an
		var p := steh
		var lauf := 0.0
		var arm := 0.0
		var kipp := 0.0
		var hoch := 0.0
		var u := s
		match ph:
			"kommen", "gehen":
				var lang := weg_s() * TEMPO
				var m: float = s * TEMPO - i * 2.2 if ph == "kommen" else lang - 1.0 - (s - GEHEN) * TEMPO * 0.9
				var a := auf(m, sg * (0.7 if ph == "gehen" else 0.35))
				if ph == "gehen" or m < lang - 1.0:
					p = a[0]
					dir = a[1] * (-1.0 if ph == "gehen" else 1.0)
					lauf = 1.0
				arm = 0.0 if ph == "gehen" or i == 0 else 1.6 + sin(t * 14.0) * 0.4   # der Zweite rennt schimpfend hinterher
			"ziehen":
				u = s - ZIEHEN
				var zug := sin(u * 1.5) * 0.28 + sin(u * 9.0) * 0.03
				p.x += zug
				arm = 1.35 + sin(u * 9.0 + i) * 0.1
				kipp = 0.16 * (1.0 + sin(u * 1.5) * sg)
				lauf = 0.35
			"schmollen":
				u = s - SCHMOLLEN
				var um := smoothstep(0.0, 0.35, u) * (1.0 - smoothstep(2.2, 3.0, u))  # umgefallen, wieder hoch
				p.x += sg * 0.45 * smoothstep(0.0, 0.35, u)
				kipp = 1.35 * um
				hoch = 0.18 * um
				if u > 2.8:
					dir = Vector3(sg, 0, 0)
				arm = 2.6 * um + 0.95 * smoothstep(3.0, 3.6, u)
				f.kopf.rotation.y = sin(u * 0.9 + i * 2.0) * 0.25 if u > 3.0 else 0.0
			"vertragen":
				u = s - VERTRAGEN
				var nah := smoothstep(3.0, 5.0, u) * (1.0 - smoothstep(9.0, 10.0, u))
				p.x -= sg * 0.5 * nah
				if u < 3.0:                                        # kichern
					hoch = absf(sin(u * 11.0 + i)) * 0.1
					kipp = 0.12 * sin(u * 11.0)
				elif u < 9.0:                                      # drücken
					arm = 1.45 * nah
					kipp = sin(u * 3.0) * 0.05
				else:                                              # Tanz im Kreis
					var w := (u - 9.0) * 1.5 + (PI if i == 0 else 0.0)
					p = ORT + Vector3(cos(w), 0, sin(w)) * 0.95
					dir = Vector3(-sin(w), 0, cos(w))
					hoch = absf(sin(u * 6.0)) * 0.16
					arm = 2.5 + sin(u * 6.0) * 0.4
					lauf = 0.8
		var n: Node3D = f.n
		n.position = p if n.position.distance_to(p) > 5.0 else n.position.lerp(p, minf(1.0, delta * 9.0))
		n.rotation.y = lerp_angle(n.rotation.y, atan2(-dir.x, -dir.z) + (main.wende if ph in ["kommen", "gehen"] and lauf > 0.5 else 0.0), minf(1.0, delta * 9.0))
		f.k.rotation.x = kipp
		f.k.position.y = hoch + absf(sin(t * 9.0)) * 0.05 * lauf
		FIGUREN.schritt([f.bein_l, f.bein_r], t * 9.0, 0.6 * lauf)
		if ph == "schmollen" and s - SCHMOLLEN < 2.4:
			FIGUREN.schritt([f.bein_l, f.bein_r], t * 12.0, 0.7)
		var schwung := sin(t * 9.0) * 0.5 * lauf if arm == 0.0 else 0.0
		f.arm_l.rotation = Vector3(arm + schwung, 0, 0)
		f.arm_r.rotation = Vector3((2.7 + sin(t * 8.0) * 0.3 if ph == "gehen" and i == 1 and fmod(s, 7.0) < 2.5 else arm - schwung), 0, 0)
		if ph == "schmollen" and arm > 0.0 and s - SCHMOLLEN > 3.0:  # verschränkte Arme
			f.arm_l.rotation.z = 0.75
			f.arm_r.rotation.z = -0.75
		if ph != "schmollen":
			f.kopf.rotation.y = 0.0
		f.wolke.visible = ph == "schmollen" and s - SCHMOLLEN > 3.4
		f.wolke.position.y = 2.35 + sin(t * 2.0 + i) * 0.05
		ziel[i] = p
	_ding(s, ph, t, delta)
	if ph == "ziehen" and gefragt != tag() and s > ZIEHEN + 8.0 and fk.nah(paar[0].n, 6.0) and not fk.antwort.offen() and fk.gerede.rest <= 0.0:
		gefragt = tag()   # Runde 219: sie wollen wissen, wer recht hat
		fk.antwort.stellen("_streit" if posmod(tag(), 2) == 0 else "_streit2", paar[0].n, 2.6)
	if gefragt == tag() and (fk.antwort.wartet() or fk.antwort.offen()) and fk.antwort.g.get("wer") == paar[0].n:
		for f in paar:
			f.blase.visible = false
		return
	_reden(s, ph)


func _ding(s: float, ph: String, t: float, delta: float) -> void:
	var a: Node3D = paar[0].n
	var p := ORT + Vector3(0, 0.27, 0)
	var dreh := 0.0
	match ph:
		"kommen", "gehen":
			p = a.global_position + a.global_basis * Vector3(0, 1.15, -0.55)
			paar[0].arm_l.rotation.x = 1.35
			if ph == "kommen":
				paar[0].arm_r.rotation.x = 1.35
		"ziehen":
			p = (paar[0].n.position + paar[1].n.position) * 0.5 + Vector3(0, 1.2, 0)
			dreh = sin(t * 9.0) * 0.16
		"schmollen":
			var u := s - SCHMOLLEN
			p.y += 1.0 * (1.0 - clampf(u * 1.4, 0.0, 1.0)) + 1.4 * sin(clampf(u * 1.4, 0.0, 1.0) * PI)
			dreh = (1.0 - clampf(u * 1.4, 0.0, 1.0)) * 6.0
		"vertragen":
			if s - VERTRAGEN > 9.0:                        # beim Tanzen fliegt es immer wieder hoch
				p.y += 0.6 + absf(sin(t * 3.0)) * 1.3
				dreh = t * 5.0
	ding.position = p if ph != "ziehen" and ding.position.distance_to(p) > 4.0 else ding.position.lerp(p, minf(1.0, delta * 14.0))
	ding.rotation = Vector3(0, a.rotation.y if ph in ["kommen", "gehen"] else 0.0, dreh)


func _reden(s: float, ph: String) -> void:
	var z := zank()
	var i := -1
	var text := ""
	var wer_redet := 0
	match ph:
		"ziehen":
			i = int((s - ZIEHEN) / SATZ)
			wer_redet = i % 2
			var saetze: Array = z[1]
			text = tr(saetze[i]) if i < saetze.size() else tr(["Meins!", "Nein, meins!", "Lass los!", "Lass du doch los!", "Ich lasse gleich los!", "Trau dich doch!"][i % 6])
		"schmollen":
			i = int((s - SCHMOLLEN) / SATZ)
			wer_redet = i % 2
			text = tr(["Aua! Das war deine Schuld!", "Hmpf!", "Mit dir rede ich nie wieder!", "Gut! Ich mit dir auch nicht!", "Redest du noch nicht mit mir?", "Doch. Aber nur heute."][mini(i, 5)])
		"vertragen":
			i = int((s - VERTRAGEN) / SATZ)
			wer_redet = 0 if i in [0, 2] else 1
			text = tr("Hihihi! Entschuldigung.") if i == 0 else (tr(z[2][0]) if i == 2 else (tr(z[2][1]) if i == 3 else (tr("Mir tut es auch leid.") if i == 1 else "")))
		"kommen":
			if s > 9.0:
				i = int(s / 4.0)
				wer_redet = 1 if i % 2 == 0 else 0
				text = tr(["Halt! Stehen bleiben!", "Niemals! Ich habe die längeren Beine!"][i % 2])
	if i == satz_i:
		return
	satz_i = i
	for k in 2:
		paar[k].blase.visible = text != "" and k == wer_redet
	if text != "":
		paar[wer_redet].blase.text = text
		if ph == "vertragen" and i == 1:
			_herzen(ORT + Vector3(0, 1.9, 0))


func _herzen(p: Vector3) -> void:
	for i in 5:
		var h: MeshInstance3D = fk.teil(main, "welt6", "Herz", p + Vector3(randf_range(-0.8, 0.8), 0, randf_range(-0.4, 0.4)), 0.0, 1.3)
		var tw := h.create_tween().set_parallel()
		tw.tween_property(h, "position", h.position + Vector3(randf_range(-0.6, 0.6), 1.8, 0), 1.8).set_ease(Tween.EASE_OUT)
		tw.tween_property(h, "rotation:y", randf_range(-3, 3), 1.8)
		tw.chain().tween_callback(h.queue_free)
	main.play_sfx("herz", p, -6.0)


# ---------------------------------------------------------------- [E] kitzeln

func kitzelbar() -> bool:
	return welche(sek()) in ["ziehen", "schmollen"]


func target(_pos: Vector3) -> Array:
	return ["zank"] if not paar.is_empty() and kitzelbar() and fk.schaut(ORT + Vector3(0, 1.2, 0), 4.5, 0.8) else []


func prompt(_t: Array) -> String:
	return "[E] Beide kitzeln, bis sie sich vertragen"


func use(_t: Array) -> void:
	req_kitzeln.rpc_id(1)


@rpc("any_peer", "call_local", "reliable")
func req_kitzeln() -> void:
	if not host() or not kitzelbar():
		return
	var id: int = main._sender()
	var p: Node3D = main._player(id)
	if p == null or main._flat(p.global_position).distance_to(ORT) > 6.5:
		return
	main.prog["zank"] = {"tag": tag(), "s": (main.day_time - AB) * TAG_S, "wer": main._pname(id)}
	main._give(id, "banane", 1)
	main._tell(id, "Sie haben sich wieder vertragen. Zum Dank bekommst du eine Banane.")
	main.sync_prog.rpc(main.prog)


# ---------------------------------------------------------------- Alle feiern mit

## Ihr habt etwas geschafft (main.play_fanfare): Leute in der Nähe hüpfen, einer ruft etwas
func feiern(ruf := "") -> void:
	var lp = main.local_player
	if headless or lp == null or ruf == "" and Time.get_ticks_msec() - feier_ms < 40000 or main._dist_c(lp.global_position) > 80.0:
		return
	feier_ms = Time.get_ticks_msec()
	var l: Array = fk.gerede.leute().filter(func(n): return n is Node3D and n.is_visible_in_tree() and fk.nah(n, 26.0)).slice(0, 10)
	for n in l:
		huepfen(n)
	if l.is_empty():
		return
	l.sort_custom(func(a, b): return a.global_position.distance_to(lp.global_position) < b.global_position.distance_to(lp.global_position))
	var j: String = tr(JUBEL.pick_random() if ruf == "" else ruf)
	fk.gerede.sagt(l[0], j % fk.ich() if "%s" in j else j, 3.5)
	main.play_sfx("applaus", l[0].global_position, -9.0)


## Drei Hüpfer über die Größe und Höhe, danach steht er genau wie vorher
func huepfen(n: Node3D) -> void:
	if n.has_meta("hopst"):
		return
	n.set_meta("hopst", true)
	var tw := n.create_tween()
	var y := n.position.y
	tw.tween_interval(randf() * 0.35)
	for i in 4:
		tw.tween_property(n, "position:y", y + 0.32, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(n, "position:y", y, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): n.remove_meta("hopst"))
	main.chips(n.global_position + Vector3(0, 2.1, 0), Color.from_hsv(randf(), 0.6, 1.0), 6)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var gesehen := {}
	for t in 30:
		var p := wer(t)
		gesehen[str(p)] = true
		if p[0] == p[1]:
			f.append("campstreit zankt mit sich selbst")
	if gesehen.size() < 20:
		f.append("campstreit immer dieselben %d" % gesehen.size())
	for z in ZANK:
		if main.glb_mesh(DATEI, z[0]) == null or z[1].size() != 6 or z[2].size() != 2:
			f.append("campstreit %s" % z[0])
	if weg_s() > ZIEHEN - 2.0:
		f.append("campstreit kommt zu spät %.1f" % weg_s())
	for i in 40:
		var fl: String = main.lplan.flaeche(auf(i * 1.5, 0.0)[0])
		if fl != "":
			f.append("campstreit läuft durch %s" % fl)
			break
	var alt := [main.day_time, main.prog.get("zank", {}), main.local_player.global_position]
	main.prog.erase("zank")
	main.day_time = AB + (ZIEHEN + 10.0) / TAG_S
	var ban := int(main.inv.get(1, {}).get("banane", 0))
	req_kitzeln()
	if main.prog.has("zank"):
		f.append("campstreit kitzelt aus der Ferne")
	main.local_player.global_position = ORT + Vector3(0, 0, 3)
	req_kitzeln()
	req_kitzeln()
	if welche(sek()) != "vertragen" or int(main.inv.get(1, {}).get("banane", 0)) != ban + 1:
		f.append("campstreit kitzeln %s" % welche(sek()))
	main.inv[1]["banane"] = ban
	main.day_time = alt[0]
	main.local_player.global_position = alt[2]
	main.prog.erase("zank")
	if not alt[1].is_empty():
		main.prog["zank"] = alt[1]
	return f


func posen() -> void:
	for e in [["kommen", 16.0], ["ziehen", ZIEHEN + 8.0], ["schmollen", SCHMOLLEN + 6.0], ["druecken", VERTRAGEN + 7.0]]:
		main.shot_posen.append(["campstreit_" + e[0], func():
			main.unlocked_zone = maxi(main.unlocked_zone, 5)
			main.prog.erase("zank")
			var ort: Vector3 = auf(e[1] * TEMPO, 0.0)[0] if e[0] == "kommen" else ORT
			main._pose(ort + (Vector3(1.4, 0.1, 4.2) if e[0] != "kommen" else Vector3(2.0, 0.1, 5.0)), ort + Vector3(0, 1.1, 0), -0.02)
			for i in 5:
				main.day_time = AB + e[1] / TAG_S
				await get_tree().create_timer(0.3).timeout])
