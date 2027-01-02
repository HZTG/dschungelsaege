extends "res://zielmodul.gd"
## Update 182 Besuch aus dem Camp: jeden Camp-Tag klingelt eine Camp-Figur, wenn der Besitzer im oder am Haus ist.
## Wer sie mit [E] hereinbittet, sieht sie zu einem freien Sitzplatz laufen, etwas über ein Möbel sagen, das wirklich dasteht, und wieder gehen.
## Beim ersten Besuch bringt jede Figur eine Kleinigkeit mit. Sie steht auf dem Bänkchen neben der Haustür. Kein Geld.
## Der Host rechnet (prog.hausgast {Name: {tag, wer, mit: [Figur, ...]}}) und schickt den laufenden Besuch b bei jedem neuen Abschnitt herum:
## b {i Haus, wer, ph anlauf/wartet/kommt/sitzt/geht, weg [Punkte im Haus], s Sitzplatz, k Möbel, neu, dauer, alter}. Modelle: art/hausgast.py.

const GLB := "hausgast"
const ALLE_TAGE := 1            # Runde 215: jeden Tag kann jemand klingeln, wenn man da ist
const DAHEIM_S := 8.0        # so lange ist der Besitzer schon da, bevor es klingelt
const WARTET_S := 45.0
const SITZT_S := 26.0
const NAH := 9.0
const TEMPO := 1.15
const HOPP_S := 0.6           # der Hüpfer auf den Sitz und wieder herunter
const RAND := 0.3             # so viel Abstand hält der Weg von Möbeln und Wänden
const RASTER := 0.1
const VON := Vector3(0.25, 0, -5.6)       # zwischen Holzstapel und Schild hindurch
const PEER := -1              # so heißt der Besuch in hausbesuch.sitzt
const BANK := Vector3(1.135, 0, -0.56)    # Bänkchen vor der Vorderwand, zwischen Türrahmen und Geländer
const AUF_BANK := {"Opa": Vector3(-0.16, 0.318, -0.07), "Lotte": Vector3(0, 0.318, -0.07), "Frieda": Vector3(0.16, 0.318, -0.07), "Kuno": Vector3(-0.1, 0.488, 0.08), "Fritz": Vector3(0.1, 0.488, 0.08)}
## Figur: [Name, Datei, an der Tür, Mitbringsel, ohne Mitbringsel, zum Abschied]
const GAESTE := {
	"Opa": ["Opa Ewald", "anfang", "Ich war gerade in der Nähe. Darf ich rein?", "Ich hab dir eine Ente geschnitzt. Sie steht draußen auf dem Bänkchen.", "Heute hab ich nur mich mitgebracht.", "So, ich muss. Das Feuer sitzt sonst allein da."],
	"Lotte": ["Schnitzerin Lotte", GLB, "Klopf, klopf! Ach nein, ihr habt ja eine Klingel.", "Draußen steht ein kleiner Holzaffe für dich. Er beißt nicht.", "Mein Messer ist stumpf. Heute gibt es keinen Affen.", "Ich geh wieder schnitzen. Tschüss!"],
	"Frieda": ["Oma Frieda", GLB, "Kind, hast du auch genug gegessen?", "Die Keksdose auf dem Bänkchen ist für dich. Leer ist sie auch schön.", "Die Kekse sind alle. Das war ich.", "Zieh dich warm an! Bis bald."],
	"Kuno": ["Koch Kuno", GLB, "Hier riecht es nach Besuch. Ach, das bin ja ich.", "Ich hab dir meinen kleinsten Topf hingestellt. Für kleinen Hunger.", "Die Suppe ist mir unterwegs umgekippt.", "Mein Topf kocht über! Ich muss los."],
	"Fritz": ["Faultier Fritz", "faultier", "Ich bin gestern losgegangen. Jetzt bin ich da.", "Draußen steht eine Blume. Beim Losgehen war sie noch ein Samen.", "Ich wollte was mitbringen. Dann bin ich eingeschlafen.", "Ich geh dann mal. Bis übermorgen bin ich zu Hause."],
}
## Update 224: wer klingelt, will etwas Kleines. Wunsch -> [Hinweis bei [E], Fragen an der Tür, was du dabei sagst, Danke, zum Abschied].
## Der Dank liegt am nächsten Morgen vor der Tür (hausmorgen.gd).
const WILL := {
	"zucker": ["[E] Zucker geben", ["Hast du ein Schälchen Zucker? Ich kriege es bestimmt wieder nicht zurück.", "Mein Kuchen ist sauer auf mich. Hast du Zucker?", "Zucker leer, Laune leer. Hilfst du mir?"],
		"Hier, mein letzter Zucker.", "Oh, danke! Den Löffel esse ich gleich so.", "Ich bring dir was vorbei! Irgendwann!"],
	"mitleid": ["[E] Ooooch sagen", ["Ich hab mir den Zeh gestoßen. Sag mal Ooooch.", "Heute war keiner nett zu mir. Nur ganz kurz Mitleid, ja?", "Mein Brot ist runtergefallen. Auf die gute Seite. Sag was!"],
		"Ooooch, du Armes!", "Ah, das tut gut! Gleich noch mal? Nein, reicht.", "Du machst das toll. Bis zum nächsten Zeh!"],
	"sofa": ["[E] Schlafplatz geben", ["Mein Bett quietscht. Darf ich eine Nacht auf dein Sofa?", "In meinem Zelt wohnt ein Frosch. Hast du einen Platz für mich?", "Nur eine Nacht! Ich schnarche auch nur ein bisschen."],
		"Na gut. Eine Nacht!", "Danke! Ich mache mich ganz klein.", "Gut geschlafen! Dein Kissen hab ich ein bisschen vollgesabbert."]}
const ABEND := 0.62            # ab dieser Tageszeit fragt jemand nach dem Sofa
const FREUT_S := 5.0
const HAND := Vector3(0, -0.5, -0.12)
## Was der Besuch über ein Möbel sagt, das im Haus steht
const SPRUCH := {
	"hocker": "Ein Hocker! Der Stuhl hat wohl seine Lehne verloren.", "stuhl": "Der Stuhl wackelt gar nicht. Bist du sicher, dass du ihn gebaut hast?",
	"bank": "Die Bank war mal ein Baum. Jetzt sitzen alle auf ihm herum.", "sessel": "Der Sessel sieht so weich aus. Ist er aber nicht, oder?",
	"kopfbaum": "Der Baum hängt ja falsch herum. Oder hänge ich falsch herum?",
	"schaukelstuhl": "Im Schaukelstuhl werde ich seekrank. Ich liebe ihn!", "sofa": "Das Sofa hat gerade gegrummelt. Oder war das mein Bauch?",
	"pferd": "Das Schaukelpferd hat mir zugezwinkert. Ich schwöre!", "nachttisch": "Ein Nachttisch! Und wo steht der Tagtisch?",
	"esstisch": "Der Esstisch ist ja leer! Ich hab extra nichts gegessen.", "schreibtisch": "Am Schreibtisch kann man bestimmt prima schlafen.",
	"kommode": "In der Kommode wohnt doch jemand. Die unterste Schublade hat geniest.", "truhe": "Was ist in der Truhe? Nein, sag nichts. Socken!",
	"buecher": "So viele Bücher! Hast du auch eins mit nur Bildern?", "schrank": "Der Schrank ist so groß. Ich hab darin mal zwei Tage den Ausgang gesucht.",
	"lampe": "Die Lampe steht da, als hätte sie auf mich gewartet.", "farn": "Der Farn ist seit eben gewachsen. Ich hab es genau gesehen!",
	"globus": "Auf dem Globus fehlt mein Bett. Schlechter Globus.", "standuhr": "Die Standuhr geht richtig. Verdächtig.",
	"grammophon": "Das Grammophon kann nur ein Lied? Ich kann keins. Eins zu null.", "zuber": "Die Ente im Zuber schaut mich an. Sie weiß etwas.",
	"fass": "Ich zähle die Äpfel im Fass. Einer fehlt gleich.", "laeufer": "Der Läufer liegt nur herum. Ein Lieger ist das!",
	"blumen": "Ich hab die Blumen auf dem Teppich gegossen. Gern geschehen.", "spiegel": "Wer ist denn die hübsche Gestalt da im Spiegel?",
	"laterne": "Die Laterne ist schön warm. Die Motten sagen das auch.", "bild": "Auf dem Waldbild fehlt ein Baum. Warst du das?",
	"garderobe": "Der Hut an der Garderobe passt mir. Ich frage nur so.", "wanduhr": "Der Kuckuck in der Uhr hat mich Tante genannt!",
	"bett": "Darf ich kurz ins Bett? Nur bis Donnerstag.", "ofen": "Der Ofen macht eine Hitze! Gleich bin ich gar.",
	"axtwand": "So viele Äxte an der Wand. Ich bin ganz brav, ja?", "trophaeen": "Hast du die Trophäen gewonnen oder nur geputzt?",
	"andenken": "Auf dem Regal ist noch Platz. Für ein Bild von mir!", "zaehl": "So viele Bäume hast du gezählt? Ich komme immer nur bis sieben.",
	"tisch": "Der Tisch ist klein. Da passt genau ein Keks drauf.", "teppich": "Unter dem Teppich ist eine Beule. Sie hat sich gerade bewegt.",
	"goldwand": "Die goldenen Teller sind viel zu schade zum Essen. Ach, die machen Musik?",
	"bananenlampe": "Die Banane leuchtet! Ist sie reif oder schlau?", "kaesetisch": "Der Tisch riecht. Ich setze mich trotzdem ganz nah dran.", "wolkensofa": "Auf der Wolke wird mir ganz leicht. Oder ich habe nichts gegessen.",
	"kaktus": "Ich habe den Kaktus umarmt. Einmal.", "donut": "Wer hat in den Sessel gebissen? Ich frage für mich.", "frosch": "Der Hocker hat mich angequakt. Wir sind jetzt per Du.", "spiegelei": "Auf dem Boden liegt ein Ei. Ich sage ja nur.",
	"pizza": "Von der Pizza fehlt ein Stück. Es schmeckt nach Teppich.", "singfisch": "Der Fisch an der Wand kennt meinen Namen!", "verstaerker": "Dreh mal auf elf! Ich halte mir die Ohren zu und tanze.", "discokugel": "Glitzer! Ich gehe nie wieder nach Hause.",
	"waschbaer": "Das Kissen hat mir den Keks geklaut. Ich habe es genau gesehen.", "zimmerbaum": "Der Baum hat mir gerade einen Witz erzählt. Er war hölzern.", "murkelbank": "Ein Maulwurf mit Hammer! Sind meine Zehen versichert?",
	"murkelstuhl": "Drei Beine! So viele hat nicht einmal mein Onkel.", "sockenthron": "Auf dem Thron riecht es königlich. Nach Füßen.", "hochzeitsbild": "Auf dem Bild bin ich der mit der Torte im Bart.",
	"fund": "Das Ding da an der Wand hab ich seit Jahren gesucht!"}

var b := {}                   # laufender Besuch, {} = keiner
var t0 := 0                   # ms, da begann der Abschnitt
var fig := {}                 # {n, rumpf, kopf, arm_l, arm_r, bein_l, bein_r, blase, wer}
var daheim := {}              # Host: Name -> Sekunden im oder am Haus
var acc := 0.0
var schnarch := -1
var baenke := {}              # Haus -> [Knoten, Inhalt]


func _tag() -> int:
	return main.draussen.klima.tage()


func _d(nm: String) -> Dictionary:
	var alle := daten("hausgast")
	if not alle.has(nm):
		alle[nm] = {"tag": _tag() - ALLE_TAGE + 1, "wer": "", "mit": []}  # der erste Besuch kommt morgen
	return alle[nm]


func _alter() -> float:
	return (Time.get_ticks_msec() - t0) / 1000.0


# ---------------------------------------------------------------- Der Weg durch die Stube

func _steht(i: int) -> Array:
	var m: Dictionary = main.haus.grund[i].moebel
	return m.keys().filter(func(k): return is_instance_valid(m[k]) and not str(m[k].get_meta("art", "u")).begins_with("u"))


func _gitter(i: int) -> AStarGrid2D:
	var h: Node = main.haus
	var st := int(h.grund[i].st)
	var inn: float = h.INNEN[st]
	var kiste: Vector3 = fk.einrichten.kiste_ort(st)
	var zu: Array = [AABB(kiste - Vector3(0.4, 0, 0.27), Vector3(0.8, 1, 0.54))]
	for k in _steht(i):
		if fk.einrichten.info(k)[4] == "b":
			var n: Node3D = h.grund[i].moebel[k]
			zu.append(fk.einrichten._box(k, [n.position, n.rotation.y]))
	var g := AStarGrid2D.new()
	var r := int(inn / RASTER)
	g.region = Rect2i(-r, -r, 2 * r + 1, 2 * r + 1)
	g.cell_size = Vector2(RASTER, RASTER)
	g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	g.update()
	for x in range(-r, r + 1):
		for z in range(-r, r + 1):
			var p := Vector2(x, z) * RASTER
			var tuer := absf(p.x) < 0.2 and p.y < 0.0  # vor der Tür ist immer frei, dort darf er bis an die Schwelle
			var voll := absf(p.x) > inn - RAND or absf(p.y) > inn - RAND and not tuer
			for a in zu:
				voll = voll or p.x > a.position.x - RAND and p.x < a.end.x + RAND and p.y > a.position.z - RAND and p.y < a.end.z + RAND
			g.set_point_solid(Vector2i(x, z), voll)
	return g


## Freier Sitzplatz, zu dem man laufen kann: [Platz, Weg ab der Tür], [] = keiner
func platz_suchen(i: int) -> Array:
	var h: Node = main.haus
	var st := int(h.grund[i].st)
	if st < 2:
		return []
	var g := _gitter(i)
	var tuer := Vector2i(0, int(-h.INNEN[st] / RASTER) + 1)
	var plaetze := []
	for k in fk.hausbesuch.SITZ:
		var nr: int = fk.hausbesuch._frei(i, k)
		if nr >= 0 and fk.hausbesuch.sitz_ort([i, k, nr]) != null:
			plaetze.append([i, k, nr])
	plaetze.shuffle()
	for s in plaetze:
		var o: Transform3D = _im_haus(i, s)
		for v in [Vector3(0, 0, -0.75), Vector3(0, 0, -0.95), Vector3(0.7, 0, -0.1), Vector3(-0.7, 0, -0.1)]:
			var p: Vector3 = o * v
			var c := Vector2i(roundi(p.x / RASTER), roundi(p.z / RASTER))
			if not g.is_in_boundsv(c) or g.is_point_solid(c):
				continue
			var weg := g.get_point_path(tuer, c)
			if weg.is_empty():
				continue
			var l := []
			for q in weg:
				l.append(Vector3(q.x, h.BODEN[st], q.y))
			return [s, l]
	return []


func _im_haus(i: int, s: Array) -> Transform3D:
	return (main.haus.grund[i].haus as Node3D).global_transform.affine_inverse() * (fk.hausbesuch.sitz_ort(s) as Transform3D)


func _tuer(i: int) -> Vector3:
	var st := int(main.haus.grund[i].st)
	return Vector3(-0.95 if st == 2 else -0.3, 0, -fk.hausbesuch.WAND[st] - 0.8)  # am Blockhaus steht vor der Klingel ein Blumentopf


## Boden vor dem Haus: Trittstein der Hütte, Veranda vom Blockhaus (art/wohnhaus.py)
func _hoch(p: Vector3, st: int) -> float:
	if st == 2 and absf(p.x) > 0.85:
		return 0.0
	return main.haus.BODEN[st] * smoothstep(-0.12, 0.12, p.z + (2.68 if st == 2 else 3.4))


func _draussen(i: int) -> Array:
	var z := _tuer(i).z
	return [Vector3(0, 0, z), Vector3(VON.x, 0, z - 0.8), VON]


func _laenge(weg: Array) -> float:
	var l := 0.0
	for k in range(1, weg.size()):
		l += weg[k].distance_to(weg[k - 1])
	return l


func _auf(weg: Array, l: float) -> Vector3:
	for k in range(1, weg.size()):
		var d: float = weg[k].distance_to(weg[k - 1])
		if l <= d and d > 0.0:
			return weg[k - 1].lerp(weg[k], l / d)
		l -= d
	return weg[-1]


# ---------------------------------------------------------------- Host: wann, wer, was

func faellig(d: Dictionary, tag: int) -> bool:
	return tag - int(d.tag) >= ALLE_TAGE or tag < int(d.tag)


## Wer kommen kann: nicht der vom letzten Mal und niemand, der gerade woanders im Camp zu sehen ist
func _wer(d: Dictionary) -> String:
	var l: Array = GAESTE.keys().filter(func(w): return w != d.wer)
	if main.prog.get("sk", {}).get("da", "") == "lotte":
		l.erase("Lotte")
	if fk.campleute.abend() or fk.gasthuette.unterwegs():
		l.erase({"GastKuno": "Kuno", "GastOma": "Frieda"}.get(fk.campleute.GAESTE[fk.campleute.gast_nr()][0], ""))
	return l.pick_random()


func _suchen() -> void:
	for p in main.players_node.get_children():
		var nm := str(p.player_name)
		var i: int = main.haus.index_von(nm)
		if i < 0 or i >= main.haus.grund.size() or int(main.haus.grund[i].st) < 2 or main._flat(p.global_position).distance_to(main._flat(main.haus._welt(i, main.haus.HAUS_POS))) > NAH:
			daheim.erase(nm)
			continue
		daheim[nm] = float(daheim.get(nm, 0.0)) + 1.0
		var d := _d(nm)
		if daheim[nm] >= DAHEIM_S and faellig(d, _tag()) and not main.is_night() and not platz_suchen(i).is_empty() and main.ereignisse.darf("hausgast"):
			var wer := _wer(d)
			anfangen(i, nm, wer, "sofa" if main.day_time > ABEND else (["zucker", "mitleid"] if d.mit.has(wer) else ["zucker", "mitleid", "besuch", "besuch"]).pick_random())
			return


func anfangen(i: int, nm: String, wer: String, will := "besuch") -> void:
	var d := _d(nm)
	d["tag"] = _tag()
	d["wer"] = wer
	var weg := _draussen(i)
	weg.reverse()
	_neu({"i": i, "nm": nm, "wer": wer, "will": will, "gut": false, "ph": "anlauf", "weg": weg + [_tuer(i)], "s": [], "k": "", "neu": false})


func _neu(d: Dictionary) -> void:
	if not d.is_empty():
		d["dauer"] = {"wartet": WARTET_S, "freut": FREUT_S, "sitzt": SITZT_S}.get(d.ph, _laenge(d.weg) / TEMPO + (HOPP_S if d.ph == "kommt" or d.ph == "geht" and d.s.size() == 3 else 0.0))
		d["alter"] = 0.0
	stand.rpc(d)


## Hereinbitten: Platz und Möbel aussuchen, das Mitbringsel aufschreiben
func herein() -> void:
	if b.will != "besuch":
		_d(b.nm)["dank"] = b.wer  # er vergisst dir das nicht
		main.sync_prog.rpc(main.prog)
	if b.will in ["zucker", "mitleid"]:
		_neu(b.merged({"ph": "freut", "gut": true}, true))
		return
	var platz := platz_suchen(b.i)
	if platz.is_empty():
		_gehen()
		return
	var l := _steht(b.i).filter(func(k): return SPRUCH.has(k) or k.begins_with("f_"))
	if l.size() > 1:
		l.erase(platz[0][1])
	var d := b.duplicate(true)
	var h := _d(b.nm)
	d["neu"] = not h.mit.has(b.wer)
	if d.neu:
		h.mit.append(b.wer)
		main.sync_prog.rpc(main.prog)
	d["ph"] = "kommt"
	d["gut"] = true
	d["weg"] = [_tuer(b.i), Vector3(0, 0, _tuer(b.i).z)] + platz[1]
	d["s"] = platz[0]
	d["k"] = l.pick_random()
	_neu(d)


func _gehen() -> void:
	var d := b.duplicate(true)
	var weg: Array = [_tuer(b.i)]
	if b.ph in ["kommt", "sitzt"]:
		weg = b.weg.slice(2)
		weg.reverse()
	else:
		d["s"] = []
	d["ph"] = "geht"
	d["weg"] = weg + _draussen(b.i)
	_neu(d)


func _weiter() -> void:
	if b.i >= main.haus.grund.size() or main.haus.grund[b.i].name != b.nm or int(main.haus.grund[b.i].st) < 2:
		_neu({})  # das Grundstück hat gewechselt
	elif b.ph in ["kommt", "sitzt"] and fk.hausbesuch.sitz_ort(b.s) == null:
		_gehen()  # der Sitz ist weg
	elif b.ph == "sitzt" and b.will == "sofa":
		if _alter() > 15.0 and main.day_time > 0.27 and main.day_time < ABEND - 0.02:
			_gehen()  # ausgeschlafen
	elif _alter() >= b.dauer:
		match b.ph:
			"anlauf", "kommt":
				var d := b.duplicate(true)
				d["ph"] = "wartet" if b.ph == "anlauf" else "sitzt"
				_neu(d)
			"wartet", "freut", "sitzt": _gehen()
			_: _neu({})


@rpc("any_peer", "call_local", "reliable")
func req_herein() -> void:
	if not host() or b.get("ph", "") != "wartet":
		return
	var s: int = main._sender()
	var p = main._player(s)
	if p != null and main._pname(s) == b.nm and main._flat(p.global_position).distance_to(main._flat(main.haus._welt(b.i, main.haus.HAUS_POS))) < NAH:
		herein()


@rpc("authority", "call_local", "reliable")
func stand(d: Dictionary) -> void:
	b = d
	t0 = Time.get_ticks_msec() - int(float(d.get("alter", 0.0)) * 1000)
	var hb: Node = fk.hausbesuch
	hb.sitzt.erase(PEER)
	if d.is_empty():
		_weg()
		return
	if d.ph in ["kommt", "sitzt"]:
		hb.sitzt[PEER] = d.s
	var jetzt := Time.get_ticks_msec()
	if d.ph == "freut" and _alter() < 1.0 and not headless:
		_geben()
	if d.ph == "wartet" and _alter() < 2.0:
		hb.klingel_fx(d.i, GAESTE[d.wer][0], false)
	elif d.ph == "kommt" or d.ph == "geht" and d.s.size() == 3:
		hb.ab[d.i] = [jetzt, t0 + int(d.dauer * 1000) - (0 if d.ph == "kommt" else 3500)]


func fuer_neue(id: int) -> void:
	if not b.is_empty():
		var d := b.duplicate(true)
		d["alter"] = _alter()
		stand.rpc_id(id, d)


# ---------------------------------------------------------------- Zu sehen

func _original(wer: String, da: bool) -> void:
	var o = main.geschichten.opa if wer == "Opa" else main.sloth if wer == "Fritz" else null
	if is_instance_valid(o):
		o.visible = da  # am Feuer sitzt er so lange nicht


func _weg() -> void:
	if fig.is_empty():
		return
	_original(fig.wer, true)
	if is_instance_valid(fig.n):
		fig.n.queue_free()
	fig = {}


func _figur(i: int, wer: String) -> void:
	_weg()
	var n := Node3D.new()
	n.name = "HausGastFigur"
	main.haus.grund[i].node.add_child(n)
	n.position = main.haus.HAUS_POS + VON
	n.rotation.y = PI
	fig = {"n": n, "wer": wer}
	var glb: String = GAESTE[wer][1]
	var teile := {"kopf": "Kopf", "arm_l": "ArmL", "arm_r": "ArmR", "bein_l": "BeinL", "bein_r": "BeinR"}
	if wer == "Fritz":
		fk.teil(n, GLB, "FritzRumpfOhne", Vector3.ZERO)
		teile = {"kopf": "Kopf", "arm_l": "Arm", "arm_r": "Arm"}
	else:
		fk.teil(n, glb, wer + "Rumpf", Vector3.ZERO)
	for t in teile:
		var nm: String = wer + teile[t]
		fig[t] = fk.teil(n, glb, nm, main.glb_pos("res://models/%s.glb" % glb, nm))
	if wer == "Fritz":  # er hat nur einen Arm im Modell, der andere ist gespiegelt
		fig.arm_l.position.x *= -1.0
		fig.arm_l.scale.x = -1.0
	fig["blase"] = fk.blase(n, 2.35)
	fig.blase.no_depth_test = true  # Dach und Türrahmen schneiden sonst den Satz ab
	fig.blase.visibility_range_end = 9.0
	_original(wer, false)


## Du gibst ihm, was er will: das Schälchen fliegt ihm in die Hand, oder du sagst Ooooch
func _geben() -> void:
	var p: Node3D = null
	for q in main.players_node.get_children():
		if str(q.player_name) == b.nm:
			p = q
	if p == null or fig.is_empty():
		return
	fk.team.quatsch.sagen(p.peer_id, tr(WILL[b.will][2]), 2.6)
	if b.will != "zucker":
		return
	var z: MeshInstance3D = fk.teil(fig.arm_r, "leben224", "Zucker", HAND)
	var von: Vector3 = fig.arm_r.to_local(p.global_position + Vector3(0, 1.2, 0))
	z.create_tween().tween_method(func(t: float): z.position = von.lerp(HAND, t) + Vector3(0, sin(t * PI) * 0.35, 0), 0.0, 1.0, 0.7)
	main.play_sfx("pop", p.global_position, -6.0, 1.3)


func _sagen() -> String:
	var g: Array = GAESTE[b.wer]
	var a := _alter()
	if b.will != "besuch":
		var w: Array = WILL[b.will]
		match b.ph:
			"wartet": return w[1][GAESTE.keys().find(b.wer) % w[1].size()] if a > 1.0 else ""
			"freut": return w[3] if a > 0.9 else ""
			"sitzt": return w[3] if a > 0.8 and a < 6.0 else "Zzz ..." if a > 9.0 and fmod(a, 7.0) < 2.4 else ""
			"geht":
				if b.gut:
					return w[4] if a > 0.5 and a < 6.0 else ""
	match b.ph:
		"wartet": return g[2] if a > 1.0 else ""
		"sitzt":
			if a > 1.0 and a < 10.0:
				return SPRUCH["fund" if str(b.k).begins_with("f_") else b.k]
			if a > 11.5 and a < 18.5:
				return g[3] if b.neu else g[4]
			return g[5] if a > 20.0 else ""
		"geht": return "Keiner macht auf. Dann komme ich ein andermal." if b.s.is_empty() and a < 5.0 else ""
	return ""


func _zeigen(delta: float) -> void:
	if fig.get("wer", "") != b.wer or not is_instance_valid(fig.n):
		_figur(b.i, b.wer)
	var n: Node3D = fig.n
	var a := _alter()
	var hp: Vector3 = main.haus.HAUS_POS
	var ziel_y := n.rotation.y
	var laeuft := false
	var sitz := 0.0            # 0 steht, 1 sitzt
	var gr := 1.0
	var p := n.position - hp
	match b.ph:
		"wartet":
			p = _tuer(b.i)
			ziel_y = PI if a < 2.0 else ziel_y
			if a >= 2.0:
				var lp = main.local_player
				var v: Vector3 = n.get_parent().to_local(lp.global_position) - n.position if lp else Vector3.FORWARD
				ziel_y = atan2(-v.x, -v.z)
		"freut":
			p = _tuer(b.i)
		"sitzt": sitz = 1.0
		_:
			var los := HOPP_S if b.ph == "geht" and b.s.size() == 3 else 0.0
			var l := (a - los) * TEMPO
			var ganz := _laenge(b.weg)
			p = _auf(b.weg, clampf(l, 0.0, ganz))
			var v: Vector3 = _auf(b.weg, clampf(l + 0.15, 0.0, ganz)) - p
			laeuft = l > 0.0 and l < ganz
			if Vector2(v.x, v.z).length() > 0.02:
				ziel_y = atan2(-v.x, -v.z)
			if b.ph == "kommt":
				sitz = clampf((l - ganz) / TEMPO / HOPP_S, 0.0, 1.0)
			elif b.s.size() == 3:
				sitz = clampf(1.0 - a / HOPP_S, 0.0, 1.0)
			if b.ph == "anlauf":
				gr = clampf(a * 2.5, 0.01, 1.0)
			elif b.ph == "geht":
				gr = clampf((b.dauer - a) * 2.5, 0.01, 1.0)
	n.rotation.y = lerp_angle(n.rotation.y, ziel_y, minf(1.0, delta * 8.0))
	var t := Time.get_ticks_msec() * 0.001
	var y := absf(sin(t * 8.0)) * (0.09 if b.wer == "Fritz" else 0.03) if laeuft else 0.0  # Fritz hüpft, seine Beine sind immer krumm
	n.transform.basis = Basis.from_euler(Vector3(0, n.rotation.y, 0)).scaled(Vector3.ONE * gr)
	p.y = _hoch(p, int(main.haus.grund[b.i].st))
	n.position = hp + p + Vector3(0, y, 0)
	if sitz > 0.0 and fk.hausbesuch.sitz_ort(b.s) != null:
		var huefte: float = 0.5 if b.wer == "Fritz" else fig.bein_l.position.y * 0.95
		var o: Transform3D = (n.get_parent() as Node3D).global_transform.affine_inverse() * (fk.hausbesuch.sitz_ort(b.s) as Transform3D) * Transform3D(Basis(), Vector3(0, fk.hausbesuch.HUEFTE - huefte, 0))
		n.transform = n.transform.interpolate_with(o, sitz)
		n.position.y += sin(sitz * PI) * 0.2
	# Glieder
	var takt := sin(t * 8.0) if laeuft else 0.0
	if fig.has("bein_l"):
		fig.bein_l.rotation.x = lerpf(takt * 0.6, 1.25, sitz)
		fig.bein_r.rotation.x = lerpf(-takt * 0.6, 1.25, sitz)
	var text := _sagen()
	var redet := text != ""
	fig.arm_l.rotation.x = lerpf(-takt * 0.5, 0.35, sitz)
	fig.arm_r.rotation.x = 2.5 + sin(t * 9.0) * 0.3 if b.ph == "wartet" and a < 4.0 else lerpf(takt * 0.5, 0.35 + (absf(sin(t * 3.0)) * 0.7 if redet else 0.0), sitz)
	var kopf := Vector3(sin(t * 6.0) * 0.05 if redet else 0.0, 0, 0)
	if b.ph == "freut":  # er hüpft vor Freude und zeigt das Schälchen
		n.position.y += absf(sin(a * 7.0)) * 0.14 * smoothstep(0.7, 1.0, a)
		fig.arm_r.rotation.x = 1.5
		fig.arm_l.rotation.x = 2.4 + sin(a * 12.0) * 0.4 if a > 0.9 else 0.0
	elif b.ph == "sitzt" and b.will == "sofa" and a > 7.0:  # er schläft im Sitzen: Kinn auf der Brust, der Atem geht langsam
		var atem := sin(t * 1.7)
		kopf = Vector3(-0.5 + atem * 0.06, 0, 0.28)
		n.rotate_object_local(Vector3.RIGHT, atem * 0.02)
		if int(t / 3.7) != schnarch and fk.nah(n, 9.0):
			schnarch = int(t / 3.7)
			main.play_sfx("gast_schnarch", n.global_position, -12.0, 1.1)
	var m = main.haus.grund[b.i].moebel.get(b.k) if b.ph == "sitzt" and a < 10.0 else null
	if is_instance_valid(m):  # er schaut hin, wovon er redet
		var v: Vector3 = n.to_local(m.global_position)
		kopf.y = clampf(atan2(-v.x, -v.z), -1.1, 1.1)
	fig.kopf.rotation = fig.kopf.rotation.lerp(kopf, minf(1.0, delta * 5.0))
	if fig.blase.text != text:
		fig.blase.text = text
	fig.blase.visible = redet


func _baenkchen() -> void:
	for i in main.haus.grund.size():
		var g: Dictionary = main.haus.grund[i]
		var mit: Array = main.prog.get("hausgast", {}).get(g.name, {}).get("mit", []) if int(g.st) >= 2 else []
		if not b.is_empty() and b.i == i and b.neu and not b.ph == "sitzt" and not b.ph == "geht":
			mit = mit.filter(func(w): return w != b.wer)  # erst wenn er drinnen ist und davon erzählt
		var was := "%d %s" % [int(g.st), mit]
		var alt: Array = baenke.get(i, [null, ""])
		if alt[1] == was:
			continue
		if is_instance_valid(alt[0]):
			alt[0].queue_free()
		var n: Node3D = null
		if not mit.is_empty():
			n = Node3D.new()
			n.name = "Mitbringsel"
			g.node.add_child(n)
			n.position = main.haus.HAUS_POS + BANK + Vector3(0, main.haus.BODEN[3] if int(g.st) == 3 else 0.0, -fk.hausbesuch.WAND[int(g.st)])
			fk.teil(n, GLB, "Baenkchen", Vector3.ZERO)
			fk.kollision(n, [[Vector3(0.5, 0.6, 0.34), Vector3(0, 0.3, 0)]])
			for w in mit:
				if AUF_BANK.has(w):
					fk.teil(n, GLB, "Mit" + str(w), AUF_BANK[w], 0.0, 0.85)
		baenke[i] = [n, was]


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.haus == null or main.haus.grund.is_empty():
		return
	acc += delta
	if acc >= 1.0:
		acc = 0.0
		if host() and b.is_empty():
			_suchen()
		if not headless:
			_baenkchen()
	if b.is_empty():
		return
	if host():
		_weiter()
	if not b.is_empty() and not headless:
		_zeigen(delta)


# ---------------------------------------------------------------- Hinweis, [E]

func target(_p: Vector3) -> Array:
	if headless or b.get("ph", "") != "wartet" or b.nm != fk.ich() or fig.is_empty() or not fk.schaut(fig.n.global_position + Vector3(0, 1.2, 0), 4.0, 0.8):
		return []
	return ["herein"]


func prompt(_t: Array) -> String:
	if b.is_empty():
		return ""
	return WILL[b.will][0] if b.will != "besuch" else "[E] %s hereinbitten" % GAESTE[b.wer][0]


func use(_t: Array) -> void:
	req_herein.rpc_id(1)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var h: Node = main.haus
	var ein: Node = fk.einrichten
	for k in ein.SACHEN.keys() + h.MOEBEL.keys():
		if not SPRUCH.has(k):
			f.append("hausgast Spruch " + k)
	if faellig({"tag": 4}, 4) or not faellig({"tag": 4}, 5) or not faellig({"tag": 9}, 2):
		f.append("hausgast Tage")
	var alt_p := [main.prog.get("haus"), main.prog.get("hausgast")]
	var geld: float = main.money
	var nm: String = main._pname(1)
	var alt_b := b
	main.prog["hausgast"] = {}
	# ohne Sitz kommt niemand, in beiden vollen Stuben findet er einen Weg, der nirgends anstößt
	main.prog["haus"] = {nm: {"st": 2, "holz": 0.0, "m": {"globus": 1}, "p": {"globus": [1.0, 0.0, 0]}}}
	h.auffrischen()
	var i: int = h.index_von(nm)
	if not platz_suchen(i).is_empty():
		f.append("hausgast Platz ohne Sitz")
	for v in 2:
		main.prog["haus"] = {nm: ein.probe(v)}
		h.auffrischen()
		var pl := platz_suchen(i)
		if pl.is_empty():
			f.append("hausgast kein Weg in Stube %d" % v)
			continue
		for k in _steht(i):
			if ein.info(k)[4] == "b":
				var n: Node3D = h.grund[i].moebel[k]
				var box: AABB = ein._box(k, [n.position, n.rotation.y]).grow(RAND - 0.05)
				if pl[1].any(func(q): return q.x > box.position.x and q.x < box.end.x and q.z > box.position.z and q.z < box.end.z):
					f.append("hausgast läuft durch " + k)
	# ein ganzer Besuch: keiner macht auf, dann hereinbitten, er redet über etwas, das dasteht, und das Mitbringsel bleibt genau einmal
	anfangen(i, nm, "Lotte")
	_neu(b.merged({"ph": "wartet"}, true))
	t0 -= int(WARTET_S * 1000) + 10
	_weiter()
	if b.ph != "geht" or not b.s.is_empty() or faellig(_d(nm), _tag()) or not _d(nm).mit.is_empty():
		f.append("hausgast Abfuhr %s" % [b.ph])
	for runde in 2:
		anfangen(i, nm, "Lotte")
		_neu(b.merged({"ph": "wartet"}, true))
		herein()
		if b.ph != "kommt" or not b.k in _steht(i) or b.neu != (runde == 0) or fk.hausbesuch._frei(i, b.s[1]) == b.s[2] or _d(nm).mit != ["Lotte"]:
			f.append("hausgast herein %d %s" % [runde, b])
		t0 -= int(b.dauer * 1000) + 10
		_weiter()
		if b.ph != "sitzt":
			f.append("hausgast sitzt")
	var vor := b
	# Update 224: Zucker und Mitleid gibt es an der Tür, aufs Sofa kommt er herein und bleibt bis zum Morgen
	var zeit: float = main.day_time
	for w in WILL:
		anfangen(i, nm, "Opa", w)
		_neu(b.merged({"ph": "wartet"}, true))
		herein()
		if b.ph != ("kommt" if w == "sofa" else "freut") or _d(nm).get("dank", "") != "Opa":
			f.append("hausgast will %s %s" % [w, b.ph])
	_neu(b.merged({"ph": "sitzt"}, true))
	t0 -= 60000
	main.day_time = 0.95
	_weiter()
	if b.ph != "sitzt":
		f.append("hausgast schläft nicht durch")
	main.day_time = 0.3
	_weiter()
	if b.ph != "geht":
		f.append("hausgast steht nicht auf")
	main.day_time = zeit
	stand(vor)
	main.prog.haus[nm].p[b.s[1]] = []  # der Sitz kommt in die Kiste: er geht
	h.auffrischen()
	_weiter()
	if b.ph != "geht" or fk.hausbesuch.sitzt.has(PEER) or main.money != geld:
		f.append("hausgast ohne Sitz")
	stand(alt_b)
	for k in 2:
		if alt_p[k] == null:
			main.prog.erase(["haus", "hausgast"][k])
		else:
			main.prog[["haus", "hausgast"][k]] = alt_p[k]
	h.auffrischen()
	h.sig = ""
	return f


func posen() -> void:
	var ma = main
	var h: Node = ma.haus
	var nm: String = fk.ich()
	var schau := func(von: Vector3, nach: Vector3):
		var t: Transform3D = h.grund[h.index_von(nm)].node.global_transform
		ma._pose(t * (h.HAUS_POS + von), t * (h.HAUS_POS + nach), -0.1)
	ma.shot_posen.append(["gast_tuer", func():
		ma.open_overlay("")
		ma.prog["haus"] = {nm: fk.einrichten.probe()}
		ma.prog["hausgast"] = {nm: {"tag": 0, "wer": "", "mit": ["Lotte", "Frieda", "Kuno", "Fritz"]}}
		await get_tree().create_timer(1.0).timeout
		anfangen(h.index_von(nm), nm, "Opa")
		_neu(b.merged({"ph": "wartet"}, true))
		schau.call(Vector3(0.6, 0.1, -4.9), Vector3(0.2, 1.2, -2))])
	for w in WILL:
		ma.shot_posen.append(["gast_will_" + w, func():
			anfangen(h.index_von(nm), nm, "Frieda", w)
			_neu(b.merged({"ph": "wartet"}, true))
			schau.call(Vector3(-0.9, 0.1, -4.5), Vector3(0.0, 1.1, -2))
			await get_tree().create_timer(2.2).timeout
			if w != "sofa":
				herein()
				b["dauer"] = 99.0
				await get_tree().create_timer(2.0).timeout])
	ma.shot_posen.append(["gast_schlaeft", func():
		herein()
		_neu(b.merged({"ph": "sitzt"}, true))
		t0 -= 10500
		ma.day_time = 0.9
		var o: Transform3D = _im_haus(b.i, b.s)
		schau.call(o * Vector3(0.5, 0, -1.7) * Vector3(1, 0, 1) + Vector3(0, 0.2, 0), o.origin)
		await get_tree().create_timer(0.6).timeout])
	ma.shot_posen.append(["gast_tuer2", func():
		ma.day_time = 0.45
		anfangen(h.index_von(nm), nm, "Opa")
		_neu(b.merged({"ph": "wartet"}, true))])
	ma.shot_posen.append(["gast_kommt", func():
		herein()
		schau.call(Vector3(1.0, 0.2, 0.6), Vector3(0, 1.0, -2))])
	for w in GAESTE:
		ma.shot_posen.append(["gast_" + w.to_lower(), func():
			ma.prog["haus"] = {nm: fk.einrichten.probe(1 if w in ["Lotte", "Kuno"] else 0)}
			h.auffrischen()
			anfangen(h.index_von(nm), nm, w)
			herein()
			_neu(b.merged({"ph": "sitzt"}, true))
			t0 -= 3000
			var o: Transform3D = _im_haus(b.i, b.s)
			var g: float = h.INNEN[3] - 0.35
			var von: Vector3 = o * Vector3(0.5, 0, -1.9)
			schau.call(Vector3(clampf(von.x, -g, g), 0.2, clampf(von.z, -g, g)), o.origin)])
