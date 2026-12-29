extends "res://zielmodul.gd"
## Runde 215: Detektiv Dackel. Inspektor Wurst hat im Camp eine Detektei mit Gegenüberstellung. Jeden Camp-Tag verschwindet etwas, und jeden Tag war es
## jemand anderes (Baukasten: Diebesgut, Täter, Spuren, Ausreden, Beweggründe). Der Dackel schnüffelt voraus zu den Spuren, drei Hühner sagen aus
## (Erna sagt immer das Gegenteil), die vier Verdächtigen haben Ausreden. Wer den Richtigen nennt, löst den Fall. Falsch geraten ist lustig, kostet nur etwas Belohnung.
## Der Fall folgt aus dem Camp-Tag, darum ist er überall gleich. Alle ermitteln zusammen. Spielstand: main.prog.dackel {tag, sp: Spuren, hu: Hühner, raus: Entlastete, gel: 0/1, n: gelöste Fälle}

const FIGUREN := preload("res://figuren.gd")
const GLB := "fest215"
const RINGE := [30.0, 34.0, 38.0, 43.0, 48.0, 54.0, 60.0, 66.0]
const SICHT := 38.0
const LAUF := 3.4
const SPUR_WEIT := [8.0, 12.0, 16.0, 10.0, 14.0, 6.5, 19.0]
const REIHE_ORT := [Vector3(-2.2, 0, 1.3), Vector3(-0.75, 0, 1.3), Vector3(0.75, 0, 1.3), Vector3(2.2, 0, 1.3)]
const HUHN_ORT := [Vector3(1.0, 0, -1.7), Vector3(1.75, 0, -1.45), Vector3(2.5, 0, -1.7)]
const HUND_ORT := Vector3(-1.5, 0, -1.35)
const HUEHNER := ["Gerda", "Erna", "Frau Doktor Gack"]
## [Figur, Name, Fußspur, zweite Spur, groß?, Aussehen, Hut]. Fußspur und zweite Spur zusammen gibt es nur einmal
const TAETER := [
	["affe", "Affe Momo", "SpPfoten", "SpKruemel", false, 0, "Hut_spaeher"], ["tukan", "Tukan Kuno", "SpKrallen", "SpFeder", false, 0, "Hut_traeger"],
	["waschbaer", "Waschbär Rudi", "SpPfoten", "SpFell", true, 0, ""], ["huhn", "Huhn Berta", "SpKrallen", "SpKruemel", false, 0, ""],
	["holz", "Tilda", "SpStiefel", "SpKruemel", false, 4, "Hut_pflanzer"], ["holz", "Ole", "SpStiefel", "SpKnopf", true, 9, "Hut_saeger"],
	["holz", "Martha", "SpStiefel", "SpFaden", false, 6, "Hut_koehler"], ["holz", "Jupp", "SpStiefel", "SpHonig", true, 7, "Hut_traeger"],
	["affe", "Äffin Lola", "SpPfoten", "SpHonig", false, 0, ""], ["tukan", "Tukan Pablo", "SpKrallen", "SpFaden", true, 0, "Hut_saeger"]]
const WURST := ["dackel", "Inspektor Wurst", "SpPfoten", "SpFaden", false, 0, ""]
const SPUR := {"SpPfoten": ["Pfoten-Abdrücke", "Pfoten! Also jemand mit Pfoten. Ich bin gut."], "SpStiefel": ["Stiefel-Abdrücke", "Stiefel! Größe: ja."], "SpKrallen": ["Krallen-Abdrücke", "Drei Zehen vorn. Der Täter hat Vogelfüße!"],
	"SpFeder": ["eine Feder", "Eine Feder. Sie kitzelt. Ha ... hatschi!"], "SpKruemel": ["Krümel", "Krümel! Ich habe sie gesichert. In meinem Bauch."], "SpKnopf": ["ein blauer Knopf", "Ein Knopf! Irgendwo rutscht jetzt eine Hose."],
	"SpFaden": ["ein roter Faden", "Ein roter Faden! Endlich hat dieser Fall einen."], "SpFell": ["graues Fell", "Ein Büschel Fell. Grau. Riecht nach Seife."], "SpHonig": ["Honig-Tropfen", "Honig! Ich klebe fest. Bitte ziehen."]}
## Diebesgut: [Modell in camp213, Name, wem es gehört]
const DING := [["MarEnte", "die Gummi-Ente", "Rüdiger, der Ente"], ["MarKissen", "das Mittagsschlaf-Kissen", "dem Nachtwächter"], ["MarSchirm", "der Regenschirm", "dem Wetterfrosch"], ["MarTrommel", "die Trommel", "der Band"],
	["MarWecker", "der Wecker", "allen Frühaufstehern"], ["MarBuch", "das Kochbuch", "der Bäckerin"], ["MarKanne", "die Gießkanne", "dem Zimmerbaum"], ["MarTopf", "die Sonnenblume", "Opa Ewald"]]
const AUSREDE_A := ["Zur Tatzeit habe ich mit offenen Augen geschlafen.", "Ich war den ganzen Tag im Baum. Im selben. Er war im Weg.", "Ich habe Kartoffeln gezählt. Es waren vier. Dann noch einmal vier.", "Ich habe meinem Schatten das Tanzen beigebracht.",
	"Ich stand Schlange. Da war aber niemand vor mir.", "Ich habe mich versteckt. Vor mir selbst. Ich habe verloren!", "Ich war beim Friseur. Man sieht es nicht, ich weiß.", "Ich habe einen Pilz bewacht. Er ist nicht geflohen.",
	"Ich habe geangelt. Im Suppentopf.", "Ich habe rückwärts gefrühstückt. Das dauert!"]
const AUSREDE_B := ["Zeuge ist mein linker Schuh!", "Fragt den Mond, der war auch da!", "Außerdem habe ich kurze Arme!", "Und ich schwöre es auf diese Wurst!", "Und überhaupt mag ich gar keine Sachen!",
	"Warum ich schwitze? Das ist Tau!", "Das kann mein Bauchnabel bestätigen!", "Und jetzt guck nicht so, sonst muss ich lachen!"]
const GRUND := ["Ich wollte es nur kurz ausleihen. Für immer!", "Es hat mich so lieb angeguckt!", "Ich dachte, es ist ein Keks!", "Mein Kissen brauchte einen Freund!", "Ich wollte es putzen. Mit Honig.",
	"Es lag da so allein herum. Neben seinem Besitzer.", "Ich wollte sehen, ob jemand ermittelt. Und ihr seid so gut!", "Ich sammle Sachen, die mit einem Buchstaben anfangen!"]
const FALSCH := ["%s ist empört! Und unschuldig. Und jetzt beleidigt.", "%s lacht so laut, dass ein Vogel umfällt. Das war der Falsche.", "%s hat wirklich geschlafen. Man sieht noch den Abdruck vom Löffel auf der Backe.",
	"%s möchte eine Entschuldigung. Und einen Keks. Den Keks zuerst."]
const RANG := [[0, "Schnüffel-Lehrling"], [2, "Hilfs-Schnüffler"], [5, "Spürnase"], [10, "Ober-Spürnase"], [18, "Kommissar Bauchgefühl"], [30, "Legende mit Lupe"]]
const RUHE := ["Der Fall ist gelöst. Ich esse jetzt die Beweise.", "Morgen verschwindet bestimmt wieder etwas. Hoffentlich nicht meine Wurst.", "Ich heiße Wurst. Nein, ich bin keine. Bitte nicht nachprüfen.", "Ein guter Detektiv schläft nie. Ich bin ein sehr guter ... chrrr."]
const GESCHICHTE := "%s ist weg! Gestohlen von: noch unbekannt. Gehört: %s. Ich habe schon eine Spur. Ich sitze darauf."

var hund := {}                       # {n, k, kopf, schwanz, beine, blase}
var hund_t := 0.0
var hund_ziel := -1
var leute: Array = []                # vier Verdächtige {n, blase, kopf?, k}
var huehner: Array = []
var spuren: Array = []               # je Spur [Node3D, ...]
var buehne: Node3D
var sig := ""
var fall_ := {}
var fall_tag := -99
var schild_: Label3D
var rede_n: Node3D
var ding_n: Node3D


func _init() -> void:
	PLATZ = AABB(Vector3(-3.0, 0.02, -2.4), Vector3(6.0, 3.2, 4.8))


func offen() -> bool:
	return node != null and node.visible


func tag() -> int:
	return int(main.draussen.klima.tage())


## Der Fall eines Tages. t % 6 == 5: der Inspektor war es selbst (er schlafwandelt)
static func fall(t: int) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = t * 7919 + 215
	var selbst := posmod(t, 6) == 5
	var c := posmod(t * 7 + 3, TAETER.size())
	var wer: Array = WURST if selbst else TAETER[c]
	var fuss := range(TAETER.size()).filter(func(i): return i != c and TAETER[i][2] == wer[2])
	var zwei := range(TAETER.size()).filter(func(i): return i != c and TAETER[i][3] == wer[3] and not i in fuss)
	var rest := range(TAETER.size()).filter(func(i): return i != c)
	var l: Array = [] if selbst else [c]
	for q in [fuss, zwei, rest, rest, rest]:   # einer mit gleichen Füßen, einer mit der gleichen zweiten Spur, der Rest irgendwer
		var frei: Array = q.filter(func(i): return not i in l)
		if l.size() < 4 and not frei.is_empty():
			l.append(frei[r.randi() % frei.size()])
	for i in range(l.size() - 1, 0, -1):   # mischen
		var j := r.randi() % (i + 1)
		var h = l[i]
		l[i] = l[j]
		l[j] = h
	var unschuldig := l.filter(func(i): return selbst or i != c)
	return {"tag": t, "ding": r.randi() % DING.size(), "leute": l, "wer": -1 if selbst else l.find(c), "taeter": wer, "frei": unschuldig[r.randi() % unschuldig.size()], "a": r.randi() % AUSREDE_A.size(), "b": r.randi() % AUSREDE_B.size(), "g": r.randi() % GRUND.size(),
		"dreh": r.randf() * TAU}


func heute() -> Dictionary:
	if fall_tag != tag():
		fall_tag = tag()
		fall_ = fall(fall_tag)
	return fall_


## Stand von heute (ein alter Tag zählt nicht mehr)
func stand_() -> Dictionary:
	var d: Dictionary = main.prog.get("dackel", {})
	var s := {"tag": tag(), "sp": 0, "hu": 0, "raus": 0, "gel": 0, "n": int(d.get("n", 0))}
	if int(d.get("tag", -1)) == tag():
		s.merge(d, true)
	return s


func rang(n: int) -> String:
	var t := ""
	for r in RANG:
		if n >= int(r[0]):
			t = r[1]
	return t


func spur_name(i: int) -> String:
	return heute().taeter[2 + i]


func aussage(i: int) -> String:
	var f := heute()
	var gross: bool = f.taeter[4]
	match i:
		0:
			return tr("Gack! %s war es nicht. Wir haben zusammen auf einem Ei gesessen. Es war ein Stein.") % tr(TAETER[f.frei][1])
		1:
			return tr("Ich bin Erna. Ich sage immer das Gegenteil! Der Dieb war riesig. Ganz bestimmt riesengroß!") if not gross else tr("Ich bin Erna. Ich sage immer das Gegenteil! Der Dieb war winzig. Ganz bestimmt winzig klein!")
	return tr("Ich habe alles gesehen! Es war dunkel, ich schlief, und meine Augen waren zu. Gern geschehen.")


func ausrede(i: int) -> String:
	var f := heute()
	return tr(AUSREDE_A[(int(f.a) + i * 3) % AUSREDE_A.size()]) + " " + tr(AUSREDE_B[(int(f.b) + i * 3) % AUSREDE_B.size()])


## Wo liegen die zwei Spuren heute?
func spur_ort(i: int) -> Vector3:
	var p: Vector3 = main._flat(node.global_position)
	var w: float = float(heute().dreh) + i * 2.4
	for k in 24:
		var d := Vector3(cos(w + k * 0.41), 0, sin(w + k * 0.41))
		var q: Vector3 = p + d * SPUR_WEIT[(k + i * 2) % SPUR_WEIT.size()]
		if main.lplan.gruen(q) and main.lplan.gruen(q + Vector3(0, 0, 1.6)):
			return q
	return p + Vector3(cos(w), 0, sin(w)) * 6.0


# ---------------------------------------------------------------- Bauen

func bauen() -> void:
	node = Node3D.new()
	node.name = "Detektei"
	main.add_child(node)
	# Wand für die Gegenüberstellung, mit Strichen für die Größe
	fk.kiste(node, Vector3(6.0, 2.5, 0.12), Vector3(0, 1.3, 2.2), Color(0.55, 0.36, 0.2))
	for i in 5:
		fk.kiste(node, Vector3(5.8, 0.05, 0.02), Vector3(0, 0.45 + i * 0.45, 2.13), Color(0.95, 0.9, 0.78))
	for x in [-2.95, 2.95]:
		fk.kiste(node, Vector3(0.2, 2.75, 0.24), Vector3(x, 1.37, 2.2), Color(0.36, 0.22, 0.12))
	fk.kiste(node, Vector3(6.3, 0.16, 0.5), Vector3(0, 2.7, 2.15), Color(0.62, 0.2, 0.18), Vector3(0.14, 0, 0))
	schild_ = fk.schild(node, "DETEKTEI WURST", Vector3(0, 2.36, 2.1), 46, Color(1, 0.93, 0.76))
	fk.teil(node, "haus215", "UTisch", Vector3(-2.35, 0, -0.55), 0.2)
	fk.teil(node, "camp213", "MarKissen", HUND_ORT + Vector3(0, 0.06, 0.1), 0.0, 1.5).rotation.x = PI * 0.5
	fk.kollision(node, [[Vector3(6.1, 2.6, 0.3), Vector3(0, 1.3, 2.2)]])
	fk.verstecken(self)


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or node == null:
		return
	fk.setzen(self, 18.1)
	if not node.visible or headless or main.local_player == null:
		return
	if not fk.nah(node, SICHT):
		_weg()
		return
	_bauen_fall()
	_hund(delta)
	_bild()


func _figur(e: Array, p: Vector3) -> Dictionary:
	var f := {}
	match e[0]:
		"waschbaer":
			var n: MeshInstance3D = fk.teil(buehne, "dorf", "Waschbaer", p, 0.0, 0.95)
			f = {"n": n, "k": n, "kopf": null, "arm_l": null, "arm_r": null}
		"huhn":
			f = _huhn(p, 0.0, 1.9)
		_:
			f = FIGUREN.bauen(main, buehne, e[0], p, 0.0, e[5], e[6])
			if e[4] and e[0] == "tukan":
				f.k.scale = Vector3.ONE * 1.35
	f["blase"] = fk.blase(f.n, {"holz": 2.55, "waschbaer": 2.4, "huhn": 1.0}.get(e[0], 1.9))
	return f


func _huhn(p: Vector3, ry: float, sk: float) -> Dictionary:
	var n: MeshInstance3D = fk.teil(buehne, "campdeko", "HuhnWeiss" if sk > 1.5 else "Huhn", p, ry, sk)
	var ko: MeshInstance3D = fk.teil(n, "campdeko", "HuhnWeissKopf" if sk > 1.5 else "HuhnKopf", main.glb_pos("res://models/campdeko.glb", "HuhnKopf"))
	return {"n": n, "k": n, "kopf": ko, "arm_l": null, "arm_r": null}


func _bauen_fall() -> void:
	var s := stand_()
	var soll := "%d%s" % [tag(), s.gel]
	if soll == sig:
		return
	_weg()
	sig = soll
	buehne = Node3D.new()
	node.add_child(buehne)
	hund = _dackel()
	for i in HUEHNER.size():
		var h := _huhn(HUHN_ORT[i], PI + (0.3 - i * 0.3), 1.35)
		h["blase"] = fk.blase(h.n, 0.75)
		huehner.append(h)
	schild_.text = tr("DETEKTEI WURST")
	if int(s.gel) == 1:   # der Fall ist zu: das Diebesgut steht wieder auf dem Tisch
		ding_n = fk.teil(buehne, "camp213", DING[heute().ding][0], Vector3(-2.35, 0.62, -0.55), 0.4)
		return
	for i in 4:
		leute.append(_figur(TAETER[heute().leute[i]], REIHE_ORT[i]))
		fk.schild(buehne, str(i + 1), REIHE_ORT[i] + Vector3(0, 0.12, -0.62), 60, Color(1, 0.93, 0.76), PI)
	for i in 2:
		var l := []
		var o := spur_ort(i)
		var w := float(heute().dreh) + i
		for k in (3 if i == 0 else 1):
			var m: MeshInstance3D = fk.teil(main, GLB, spur_name(i), o + Vector3(sin(w), 0, cos(w)) * k * 1.15 + Vector3(0, 0.03, 0), w + PI, 1.7)
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.visibility_range_end = 40.0
			l.append(m)
		spuren.append(l)


func _dackel() -> Dictionary:
	var n := Node3D.new()
	buehne.add_child(n)
	n.position = HUND_ORT
	n.scale = Vector3.ONE * 1.55
	var k := Node3D.new()
	n.add_child(k)
	fk.teil(k, GLB, "DkKoerper", Vector3.ZERO)
	var ko: MeshInstance3D = fk.teil(k, GLB, "DkKopf", Vector3(0, 0.45, -0.36))
	fk.teil(ko, GLB, "DkLupe", Vector3(0.2, -0.02, -0.3), 0.0, 0.62)
	var be := []
	for q in [[-0.09, -0.3], [0.09, -0.3], [-0.09, 0.3], [0.09, 0.3]]:
		be.append(fk.teil(k, GLB, "DkBein", Vector3(q[0], 0.22, q[1])))
	return {"n": n, "k": k, "kopf": ko, "beine": be, "schwanz": fk.teil(k, GLB, "DkSchwanz", Vector3(0, 0.4, 0.38)), "blase": fk.blase(n, 1.0), "p": Vector3.ZERO, "t": 0.0}


func _weg() -> void:
	if buehne:
		buehne.queue_free()
	for l in spuren:
		for m in l:
			m.queue_free()
	buehne = null
	ding_n = null
	hund = {}
	leute = []
	huehner = []
	spuren = []
	sig = ""


## Der Dackel läuft voraus zur nächsten Spur, wartet dort und bellt. Sind alle gefunden, sitzt er wieder auf seinem Kissen
func _hund(delta: float) -> void:
	var s := stand_()
	var zu := -1
	if int(s.gel) == 0 and int(s.sp) > 0 or int(s.gel) == 0 and hund.has("los"):
		for i in 2:
			if zu < 0 and int(s.sp) >> i & 1 == 0:
				zu = i
	var ziel: Vector3 = node.global_transform * HUND_ORT
	if zu >= 0:
		ziel = spur_ort_merk(zu) + Vector3(0.9, 0, 0.5)
	var n: Node3D = hund.n
	var hier: Vector3 = main._flat(n.global_position)
	var weg: Vector3 = main._flat(ziel) - hier
	hund_t += delta
	var geht := weg.length() > 0.15
	var mein: float = main._flat(main.local_player.global_position).distance_to(hier)
	if geht and (zu < 0 or mein < 9.0):   # er wartet, wenn man trödelt
		n.global_position = hier + weg.normalized() * minf(weg.length(), LAUF * delta)
		n.global_rotation.y = lerp_angle(n.global_rotation.y, atan2(-weg.x, -weg.z), minf(1.0, delta * 8.0))
		for i in 4:
			hund.beine[i].rotation.x = sin(hund_t * 17.0 + (PI if i in [1, 2] else 0.0)) * 0.7
		hund.k.position.y = absf(sin(hund_t * 17.0)) * 0.03
		hund.kopf.rotation.x = -0.45 + sin(hund_t * 6.0) * 0.12   # Nase am Boden
	else:
		for b in hund.beine:
			b.rotation.x = 0.0
		hund.k.position.y = 0.0
		hund.kopf.rotation.x = lerpf(hund.kopf.rotation.x, 0.12 if int(s.gel) == 0 else -0.35, minf(1.0, delta * 4.0))
		var hin: Vector3 = main._flat(main.local_player.global_position) - hier
		if mein < 10.0 and hin.length() > 0.5:
			n.global_rotation.y = lerp_angle(n.global_rotation.y, atan2(-hin.x, -hin.z), minf(1.0, delta * 3.0))
		if geht and hund_t > float(hund.t):
			hund.t = hund_t + 7.0
			main.play_sfx("wuff", n.global_position, -6.0, 1.3)
	hund.schwanz.rotation.y = sin(hund_t * (14.0 if mein < 7.0 else 4.0)) * 0.7
	if rede_n and is_instance_valid(rede_n) and rede_n == hund.n and zu < 0 and not geht:
		hund.kopf.rotation.x = sin(hund_t * 9.0) * 0.1


var _orte := {}
func spur_ort_merk(i: int) -> Vector3:
	var k := "%d_%d" % [tag(), i]
	if not _orte.has(k):
		_orte[k] = spur_ort(i)
	return _orte[k]


func _bild() -> void:
	var t := Time.get_ticks_msec() * 0.001
	var s := stand_()
	for i in leute.size():
		var f: Dictionary = leute[i]
		var raus: bool = int(s.raus) >> i & 1 == 1
		f.k.position.y = (absf(sin(t * 1.6 + i)) * 0.03) + (REIHE_ORT[i].y if f.k == f.n else 0.0)
		f.n.rotation.y = PI * 0.92 if raus else sin(t * 0.9 + i * 2.1) * 0.22   # wer entlastet ist, dreht sich beleidigt weg
		if f.kopf:
			f.kopf.rotation.y = sin(t * 1.3 + i) * 0.35
		if f.arm_l:
			f.arm_l.rotation.x = 0.15 + sin(t * 2.0 + i) * 0.12
			f.arm_r.rotation.x = 0.15 - sin(t * 2.2 + i) * 0.12
	for i in huehner.size():
		if huehner[i].kopf:
			huehner[i].kopf.rotation.x = -maxf(0.0, sin(t * 2.4 + i * 2.0)) * 0.7
	for i in spuren.size():
		var gefunden: bool = int(s.sp) >> i & 1 == 1
		for m in spuren[i]:
			if not gefunden:
				m.position.y = 0.05 + (absf(sin(t * 2.5)) * 0.05 if i == 1 else 0.0)


func _sagt(f: Dictionary, text: String, sek: float) -> void:
	if f.is_empty():
		return
	for q in leute + huehner + [hund]:
		if q.has("blase"):
			q.blase.visible = false
	f.blase.text = text
	f.blase.visible = true
	rede_n = f.n
	get_tree().create_timer(sek).timeout.connect(func():
		if is_instance_valid(f.n) and f.blase.text == text:
			f.blase.visible = false)


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_spur(i: int) -> void:
	var p: Node3D = main._player(main._sender())
	if not host() or p == null or i < 0 or i > 1 or main._flat(p.global_position).distance_to(spur_ort_merk(i)) > 7.0:
		return
	_merken("sp", i)


@rpc("any_peer", "call_local", "reliable")
func req_huhn(i: int) -> void:
	if host() and i >= 0 and i < HUEHNER.size() and fk.steht_bei(main._sender(), node, 10.0):
		_merken("hu", i)


func _merken(k: String, i: int) -> void:
	var s := stand_()
	if int(s.gel) == 1 or int(s[k]) >> i & 1:
		return
	s[k] = int(s[k]) | 1 << i
	main.prog["dackel"] = s
	main.sync_prog.rpc(main.prog)
	if k == "sp":
		spur_fx.rpc(i, main._pname(main._sender()), int(s.sp) == 3)


@rpc("authority", "call_local", "reliable")
func spur_fx(i: int, wer: String, alle: bool) -> void:
	if headless:
		return
	main.play_sfx("wuff", spur_ort_merk(i), -2.0, 1.2)
	main.notify_local(tr("%s hat eine Spur gefunden: %s!") % [wer, tr(SPUR[spur_name(i)][0])])
	if fk.nah(node, SICHT):
		_sagt(hund, tr(SPUR[spur_name(i)][1]) + (" " + tr("Das reicht mir. Zurück zur Detektei, dort stehen vier Verdächtige!") if alle else " " + tr("Weiter! Mir nach!")), 7.0)


## Anklagen: i = 0 bis 3 in der Reihe, 4 = der Inspektor selbst
@rpc("any_peer", "call_local", "reliable")
func req_anklage(i: int) -> void:
	var id: int = main._sender()
	var s := stand_()
	if not host() or i < 0 or i > 4 or int(s.gel) == 1 or int(s.sp) != 3 or int(s.raus) >> i & 1 or not fk.steht_bei(id, node, 10.0):
		return
	var f := heute()
	var richtig := i == int(f.wer) or i == 4 and int(f.wer) < 0
	if not richtig:
		s.raus = int(s.raus) | 1 << i
		main.prog["dackel"] = s
		main.sync_prog.rpc(main.prog)
		urteil_fx.rpc(i, false, main._pname(id), 0.0)
		return
	var geld: float = main.zone_value(main.unlocked_zone) * maxf(3.0, 8.0 - 2.0 * range(5).filter(func(k): return int(s.raus) >> k & 1).size())
	s.gel = 1
	s.n = int(s.n) + 1
	main.prog["dackel"] = s
	main.money += geld
	main._send_team(0, "")
	main.sync_prog.rpc(main.prog)
	urteil_fx.rpc(i, true, main._pname(id), geld)
	if RANG.any(func(r): return int(r[0]) == int(s.n)):
		fk.campfest.feiern(tr("Neuer Dienstgrad bei der Detektei Wurst: %s!") % tr(rang(int(s.n))), false)


@rpc("authority", "call_local", "reliable")
func urteil_fx(i: int, richtig: bool, wer: String, geld: float) -> void:
	if headless:
		return
	if main.overlay_kind == "fk_Dackel":
		main.open_overlay("")
	var f := heute()
	var nm: String = tr(WURST[1]) if i == 4 else tr(TAETER[f.leute[i]][1])
	if not richtig:
		main.play_sfx("fail" if main.sfx.has("fail") else "boing", node.global_position, -4.0)
		main.notify_local(tr(FALSCH[(tag() + i) % FALSCH.size()]) % nm)
		return
	main.play_sfx("fanfare", node.global_position, -4.0)
	main.show_banner(tr("Fall gelöst!"), tr("%s war es! Überführt von %s.") % [nm, wer])
	main.notify_local(tr("%s ist wieder da. Belohnung: %s Geld.") % [_gross(tr(DING[f.ding][1])), main.fmt(geld)])
	if not fk.nah(node, SICHT):
		return
	for x in [-1.5, 1.5]:
		main.confetti_at(node.global_transform * Vector3(x, 2.0, 0.6))
	await get_tree().create_timer(0.4).timeout   # die Bühne ist jetzt neu, der Täter gesteht noch am Tisch
	if buehne == null:
		return
	if i == 4:
		_sagt(hund, tr("Ich?! Oh. Ich schlafwandle wieder. Ich nehme mich fest! Und lasse mich laufen, wegen guter Führung."), 9.0)
	else:
		var t := _figur(TAETER[f.leute[i]], Vector3(0.2, 0, 0.2))
		_sagt(t, tr("Na gut, ich war es!") + " " + tr(GRUND[f.g]), 9.0)
		var weg: Node3D = t.n
		get_tree().create_timer(9.5).timeout.connect(func():
			if is_instance_valid(weg):
				weg.queue_free())


static func _gross(t: String) -> String:
	return t.left(1).to_upper() + t.substr(1)


# ---------------------------------------------------------------- [E]

func target(_pos: Vector3) -> Array:
	if not offen() or buehne == null:
		return []
	var s := stand_()
	if int(s.gel) == 0:
		for i in spuren.size():
			if int(s.sp) >> i & 1 == 0 and main._flat(main.local_player.global_position).distance_to(spur_ort_merk(i)) < 4.2 and fk.schaut(spuren[i][0].global_position + Vector3(0, 0.3, 0), 4.2, 0.6):
				return ["spur", i]
	if fk.schaut(hund.n.global_position + Vector3(0, 0.6, 0), 3.2, 0.85):
		return ["hund"]
	if not fk.nah(node, 9.0):
		return []
	for i in huehner.size():
		if fk.schaut(huehner[i].n.global_position + Vector3(0, 0.35, 0), 3.0, 0.93):
			return ["huhn", i]
	for i in leute.size():
		if fk.schaut(leute[i].n.global_position + Vector3(0, 1.0, 0), 4.2, 0.93):
			return ["wer", i]
	return []


func prompt(t: Array) -> String:
	match t[0]:
		"spur":
			return "[E] Spur untersuchen"
		"huhn":
			return tr("[E] Huhn %s verhören") % HUEHNER[int(t[1])]
		"wer":
			return tr("[E] Verhören: %s") % tr(TAETER[heute().leute[int(t[1])]][1])
	return "[E] Inspektor Wurst: der Fall von heute"


func use(t: Array) -> void:
	match t[0]:
		"spur":
			req_spur.rpc_id(1, int(t[1]))
		"huhn":
			main.play_sfx("huhn", huehner[int(t[1])].n.global_position, -4.0, 1.0 + int(t[1]) * 0.12)
			_sagt(huehner[int(t[1])], aussage(int(t[1])) if int(stand_().gel) == 0 else tr("Gack! Ich habe von Anfang an gewusst, wer es war. Ich habe nur nichts gesagt."), 8.0)
			req_huhn.rpc_id(1, int(t[1]))
		"wer":
			var i := int(t[1])
			_sagt(leute[i], tr("Pfff! Mit dir rede ich heute nicht mehr. Höchstens morgen.") if int(stand_().raus) >> i & 1 else ausrede(i), 8.0)
		"hund":
			var s := stand_()
			hund["los"] = true
			if int(s.gel) == 1:
				_sagt(hund, tr(RUHE[(tag() + int(hund_t)) % RUHE.size()]), 6.0)
			fk.oeffnen(self)


# ---------------------------------------------------------------- Fenster: die Fallakte

func fill() -> void:
	var g: Node = main.guistil
	var body: VBoxContainer = main.overlay_body
	var s := stand_()
	var f := heute()
	var d: Array = DING[f.ding]
	kopf("DETEKTEI WURST", tr("Dienstgrad: %s. Gelöste Fälle: %d.") % [tr(rang(int(s.n))), int(s.n)])
	if int(s.gel) == 1:
		var nm: String = tr(f.taeter[1])
		g.hinweis(body, tr("Fall gelöst: %s war es. %s ist wieder da.") % [nm, _gross(tr(d[1]))])
		g.hinweis(body, "Morgen gibt es einen neuen Fall. Irgendwas verschwindet hier immer.")
		return
	g.hinweis(body, tr(GESCHICHTE) % [_gross(tr(d[1])), tr(d[2])])
	var spur := []
	for i in 2:
		spur.append(tr(SPUR[spur_name(i)][0]) if int(s.sp) >> i & 1 else tr("noch nicht gefunden"))
	var r: GridContainer = g.raster(body)
	g.kachel(r, "kn_lupe", g.GOLD, "Spuren", tr("Erste Spur: %s.\nZweite Spur: %s.") % spur + ("\n" + tr("Lauf dem Dackel hinterher, er riecht sie schon.") if int(s.sp) != 3 else ""), [], "card_max" if int(s.sp) == 3 else "card")
	var hu := []
	for i in HUEHNER.size():
		if int(s.hu) >> i & 1:
			hu.append("%s: %s" % [HUEHNER[i], aussage(i)])
	g.kachel(r, "f_sprechen", g.GOLD, "Hühner", "\n".join(hu) if not hu.is_empty() else tr("Vorn sitzen drei Zeuginnen. Frag sie!"), [], "card_max" if hu.size() == 3 else "card")
	g.leiste(body, "Wer war es?")
	if int(s.sp) != 3:
		g.hinweis(body, "Der Inspektor will erst beide Spuren sehen. Danach dürft ihr jemanden anklagen.")
	r = g.raster(body)
	for i in 5:
		var e: Array = WURST if i == 4 else TAETER[f.leute[i]]
		var raus: bool = int(s.raus) >> i & 1 == 1
		var t := tr("Füße: %s. Hat oft dabei: %s. Eher %s.") % [tr(SPUR[e[2]][0]), tr(SPUR[e[3]][0]), tr("groß") if e[4] else tr("klein")]
		g.kachel(r, "f_sprechen", g.GOLD, str(e[1]) if i == 4 else "%d. %s" % [i + 1, tr(e[1])], tr("War es nicht. Ist jetzt beleidigt.") if raus else t, [] if raus else [["Du warst es!", int(s.sp) == 3, func(): req_anklage.rpc_id(1, i)]], "card_off" if raus else "card")


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var war := {}
	for t in 60:   # jeder Fall ist eindeutig lösbar
		var x := fall(t)
		var l: Array = x.leute
		var kand := (l.map(func(i): return TAETER[i]) + [WURST]).filter(func(e): return e[2] == x.taeter[2] and e[3] == x.taeter[3])
		if l.size() != 4 or kand.size() != 1 or kand[0] != x.taeter or (int(x.wer) >= 0 and l[x.wer] == x.frei) or range(4).any(func(i): return l.count(l[i]) > 1):
			f.append("dackel: Fall %d %s" % [t, x])
			break
		war["%s%s" % [x.taeter[1], x.ding]] = 1
		if fall(t).hash() != x.hash():
			f.append("dackel: Fall %d ist jedes Mal anders" % t)
	if war.size() < 25:
		f.append("dackel: zu wenig Abwechslung %d" % war.size())
	for e in TAETER + [WURST]:
		if not SPUR.has(e[2]) or not SPUR.has(e[3]):
			f.append("dackel: Spur %s" % e[1])
	if not node.visible:
		return f + ["dackel: die Detektei steht nicht"]
	var alt := [main.prog.get("dackel", {}).duplicate(true), main.money, main.local_player.global_position]
	main.prog["dackel"] = {"tag": tag() - 1, "sp": 3, "n": 4, "gel": 1, "hu": 0, "raus": 0}
	if int(stand_().sp) != 0 or int(stand_().gel) != 0 or int(stand_().n) != 4:
		f.append("dackel: neuer Tag %s" % stand_())
	main.local_player.global_position = node.global_transform * Vector3(0, 0.2, -1.0)
	req_anklage(maxi(int(heute().wer), 0))
	if int(stand_().gel) == 1:
		f.append("dackel: ohne Spuren angeklagt")
	for i in 2:
		if not main.lplan.gruen(spur_ort(i)):
			f.append("dackel: Spur %d liegt im Weg" % i)
		main.local_player.global_position = spur_ort_merk(i) + Vector3(0, 0.2, 0)
		req_spur(i)
	main.local_player.global_position = node.global_transform * Vector3(0, 0.2, -1.0)
	req_huhn(1)
	var richtig: int = int(heute().wer) if int(heute().wer) >= 0 else 4
	var falsch_ := (richtig + 1) % 5
	req_anklage(falsch_)
	if int(stand_().sp) != 3 or int(stand_().hu) != 2 or int(stand_().raus) != 1 << falsch_ or int(stand_().gel) != 0:
		f.append("dackel: falsch angeklagt %s" % stand_())
	main.money = 0.0
	req_anklage(richtig)
	if int(stand_().gel) != 1 or int(stand_().n) != 5 or main.money <= 0.0 or rang(5) != "Spürnase":
		f.append("dackel: gelöst %s" % stand_())
	main.prog["dackel"] = alt[0]
	if alt[0].is_empty():
		main.prog.erase("dackel")
	main.money = alt[1]
	main.local_player.global_position = alt[2]
	return f


func _zahl() -> Array:
	await get_tree().create_timer(3.0).timeout
	var a := 0
	var d := 0
	for i in 12:
		await get_tree().process_frame
		a += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		d += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	return [a / 12, d / 12]


func posen() -> void:
	main.shot_posen.append(["mess", func():
		var hz: Node = fk.hochzeit
		while not node.visible or not hz.node.visible:
			await get_tree().create_timer(0.5).timeout
		main.day_time = 0.45
		for e in [["camp_mitte", main.CENTER + Vector3(0, 1, 0), main.CENTER + Vector3(20, 1, 0), null], ["traubogen_nah", hz.node.global_transform * Vector3(0.7, 0.1, -6), hz.node.global_transform * Vector3(0, 1.3, 0.4), hz.node], ["detektei_nah", node.global_transform * Vector3(0.6, 0.1, -7), node.global_transform * Vector3(0, 1.2, 0.6), node], ["traubogen_45m", hz.node.global_transform * Vector3(0.7, 0.1, -45), hz.node.global_transform * Vector3(0, 1.3, 0.4), hz.node]]:
			main._pose(e[1], e[2], -0.05)
			var mit: Array = await _zahl()
			var ohne := []
			if e[3]:
				e[3].visible = false
				var pf: bool = (e[3] == node)
				(self if pf else hz).set_process(false)
				ohne = await _zahl()
				(self if pf else hz).set_process(true)
				e[3].visible = true
			print("GEWICHT ", e[0], " mit ", mit, " ohne ", ohne)])
	var ma = main
	main.shot_posen.append(["dackel_reihe", func():
		ma.day_time = 0.45
		while not node.visible:
			await get_tree().create_timer(0.5).timeout
		ma.prog["dackel"] = {"tag": tag(), "sp": 1, "hu": 2, "raus": 0, "gel": 0, "n": 3}
		ma._pose(node.global_transform * Vector3(0.6, 0.1, -5.2), node.global_transform * Vector3(0, 1.2, 0.6), -0.1)
		await get_tree().create_timer(1.6).timeout
		_sagt(leute[1], ausrede(1), 9.0)
		await get_tree().create_timer(0.6).timeout])
	main.shot_posen.append(["dackel_huehner", func():
		ma._pose(node.global_transform * Vector3(1.9, 0.1, -4.2), node.global_transform * Vector3(1.75, 0.4, -1.5), -0.35)
		_sagt(huehner[1], aussage(1), 9.0)
		await get_tree().create_timer(0.8).timeout])
	main.shot_posen.append(["dackel_hund", func():
		ma.prog["dackel"] = {"tag": tag(), "sp": 0, "hu": 0, "raus": 0, "gel": 0, "n": 3}
		var o := spur_ort_merk(0)
		ma._pose(o + Vector3(2.6, 0.1, 2.6), o + Vector3(0.4, 0.3, 0.2), -0.4)
		await get_tree().create_timer(0.6).timeout
		hund["los"] = true
		hund.n.global_position = o + Vector3(1.4, 0, 0.8)
		await get_tree().create_timer(1.6).timeout
		_sagt(hund, tr(SPUR[spur_name(0)][1]), 6.0)
		await get_tree().create_timer(0.5).timeout])
	main.shot_posen.append(["dackel_akte", func():
		ma.prog["dackel"] = {"tag": tag(), "sp": 3, "hu": 3, "raus": 1, "gel": 0, "n": 3}
		fk.oeffnen(self)
		await get_tree().create_timer(0.8).timeout])
	main.shot_posen.append(["dackel_fertig", func():
		ma.open_overlay("")
		ma._pose(node.global_transform * Vector3(-0.6, 0.1, -5.0), node.global_transform * Vector3(0, 1.0, 0.3), -0.1)
		ma.prog["dackel"] = {"tag": tag(), "sp": 3, "hu": 3, "raus": 1, "gel": 1, "n": 4}
		urteil_fx(maxi(int(heute().wer), 0) if int(heute().wer) >= 0 else 4, true, fk.ich(), 1234.0)
		await get_tree().create_timer(2.0).timeout])
