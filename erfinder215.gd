extends "res://ort7.gd"
## Die Erfinder-Bühne, ab Zone 3: Professor Murks bringt dir seinen Beruf bei. Du sagst, was deine Maschine können soll und womit sie läuft,
## dann legst du den Hebel um. Fast immer macht sie etwas ganz anderes: Bananenregen, Schnee, Hühner aus dem Trichter ...
## Jede neue Wirkung wird ein Patent und hängt an der Tafel hinter der Bühne. Alle zehn Patente = Großer Erfinder, ab dann laufen zwei Wirkungen auf einmal.
## Beruf "Erfinder" (main.ROLES): Jede Maschine bringt Erfahrung, höhere Stufen bringen neue Maschinen und Antriebe.
## Jeden Camp-Tag bestellt jemand eine bestimmte Maschine und zahlt, egal was dabei herauskommt.
## Host: prog.erfinder = {p: {Wirkung: wer sie entdeckt hat}, n: gebaute Maschinen, tag: Tag der letzten Bestellung}

const GL := "res://models/leute215.glb"
const BASIS := preload("res://leute215.gd")
const BAU := preload("res://figurbau.gd")
const MASCHINE := Vector3(0.45, 0.12, 0.1)
const PROF := Vector3(-1.35, 0.12, -0.55)
const T_LOS := 5.0            # so lange rattert sie, dann passiert es
const T_ENDE := 15.0
const KLAPPT := 0.07          # so selten macht sie, was sie soll
## Schlüssel: [Name, Bild, was sie tun soll, Wirkung, die das wäre, ab Stufe]
const ZWECK := {
	"schaeler": ["Bananen-Schäler", "item_banane", "Schält hundert Bananen in einer Minute.", "banane", 0],
	"wecker": ["Wecker", "u_zeit", "Weckt sogar Faultiere. Ganz sanft.", "musik", 0],
	"foen": ["Haartrockner", "wetter_wind", "Trocknet Bärte in drei Sekunden.", "wind", 0],
	"eier": ["Eierkocher", "rh_huhn", "Kocht Frühstückseier genau richtig.", "huhn", 0],
	"kuehl": ["Kühlschrank", "item_eiskristall", "Hält Limo im Dschungel kalt.", "schnee", 1],
	"tanz": ["Tanzlehrer", "f_stern", "Zeigt dir die Schritte zur Polka.", "tanz", 2],
	"heber": ["Fahrstuhl", "kn_springen", "Bringt dich nach oben. Auch ohne Haus.", "sprung", 3],
	"presse": ["Münzpresse", "t_gold", "Macht aus Blättern richtiges Geld.", "geld", 4],
	"dieb": ["Affen-Verscheucher", "affe", "Affen sehen ihn und gehen nach Hause.", "affe", 5],
	"feuer": ["Kerzen-Anzünder", "item_feuerwerk", "Zündet eine einzige kleine Kerze an.", "rakete", 6],
}
## Schlüssel: [Name, Bild, Text, Klang, ab Stufe]
const ANTRIEB := {
	"dampf": ["Dampf", "wetter_nebel", "Pfeift, zischt und beschlägt die Brille.", "zisch", 0],
	"feder": ["Sprungfeder", "zk_seil", "Einmal aufziehen, dann in Deckung gehen.", "boing", 0],
	"limo": ["Bananen-Limo", "torte", "Blubbert. Klebt. Läuft erstaunlich gut.", "blubber", 1],
	"affe": ["Affe im Laufrad", "affenkoenig", "Er macht Pause, wann er will.", "kicher", 3],
}
## Wirkung: [Patent-Name, was der Professor dazu sagt]
const WIRKUNG := {
	"banane": ["Bananen-Regen", "Es regnet Bananen! Genau das hatte ich nicht geplant!"],
	"musik": ["Dosen-Orchester", "Sie singt! Warum singt sie? Egal, weitersingen!"],
	"wind": ["Professor-Hebebühne", "Ich fliege! Ich wollte nie fliegen! Hiiilfe, ist das schön!"],
	"huhn": ["Hühner-Trichter", "Hühner! Wo kommen die Hühner her? Wo wollen sie hin?"],
	"schnee": ["Schnee von gestern", "Schnee! Mitten im Dschungel! Zieht euch warm an!"],
	"tanz": ["Zappel-Strahl", "Meine Beine! Eure Beine! Alle Beine tanzen!"],
	"sprung": ["Hüpf-Bühne", "Alles, was nicht festgeschraubt ist, hüpft! Also wir!"],
	"geld": ["Kleingeld-Husten", "Sie hustet Münzen! Schnell, haltet ihr ein Taschentuch hin!"],
	"affe": ["Echo mit Meinung", "Sie redet! Und sie ist nicht einmal höflich!"],
	"rakete": ["Kerze, sehr groß", "Das war die kleine Stufe! Es gibt noch eine große!"],
}
const FRECH := ["Du drückst wie ein Faultier.", "Ich war früher ein Eimer. Ich war glücklich.", "Der mit dem Bart sieht nett aus. Der andere auch, aber weniger."]
const PROF_SAGT := ["Ein Plan ist nur ein Fehler, der noch nicht passiert ist!", "Meine letzte Maschine hat sich selbst verkauft.", "Ich habe das Rad neu erfunden. Es ist eckig, aber neu.", "Willst du auch Erfinder werden? Du brauchst nur zwei Hände. Am Anfang."]
const KUNDEN := ["Berta", "Kasimir", "Alwin", "Direktor Zick", "Frosti"]

var maschine: Node3D
var trichter: Node3D
var rad: Node3D
var hebel: Node3D
var patente: Dictionary = {}
var lauf := {}               # {t, z, a, w: [Wirkungen], wer, s: schon gezeigt}
var w_zweck := ""
var w_antrieb := ""
var spruch_t := 8.0
var teile_los: Array = []    # [Knoten, Tempo, Leben, Art]
var rauch: CPUParticles3D
var gezeigt := ""


func _init() -> void:
	ab = 3
	titel = "Erfinder-Bühne"
	neu_text = "Professor Murks sucht Nachwuchs. Bau deine erste Maschine!"
	icon = "f_zahnrad"
	PLATZ = AABB(Vector3(-2.5, 0.1, -1.65), Vector3(5.0, 3.0, 3.3))


func tag() -> int:
	return int(main.draussen.klima.tage())


func st() -> Dictionary:
	return main.prog.get("erfinder", {})


func patent() -> Dictionary:
	return st().get("p", {})


func meister() -> bool:
	return patent().size() >= WIRKUNG.size()


func stufe(id: int) -> int:
	return main.role_lvl(id, "erfinder")


func bestellt() -> Array:
	return [KUNDEN[posmod(tag() * 3, KUNDEN.size())], ZWECK.keys()[posmod(tag(), 4)]]


func bestell_frei() -> bool:
	return int(st().get("tag", -1)) != tag()


func _ort() -> void:
	teil("ErfBuehne", Vector3.ZERO, 0.0, null, GL)
	maschine = Node3D.new()
	maschine.position = MASCHINE
	node.add_child(maschine)
	teil("ErfMaschine", Vector3.ZERO, 0.0, maschine, GL)
	trichter = teil("ErfTrichter", Vector3(0, 1.08, 0), 0.0, maschine, GL)
	rad = teil("ErfRad", Vector3(-0.42, 0.62, -0.62), 0.45, maschine, GL)
	hebel = teil("ErfHebel", Vector3(0.95, 0.17, -0.1), 0.0, maschine, GL)
	fk.kollision(node, [[Vector3(4.9, 0.12, 3.2), Vector3(0, 0.06, 0)], [Vector3(1.5, 1.4, 1.4), MASCHINE + Vector3(0, 0.7, 0)], [Vector3(0.5, 0.8, 0.5), MASCHINE + Vector3(0.95, 0.4, -0.1)],
		[Vector3(4.8, 2.6, 0.2), Vector3(0, 1.3, 1.5)], [Vector3(1.0, 0.7, 0.65), Vector3(-1.75, 0.45, 0.75)], [Vector3(0.5, 1.7, 0.5), PROF + Vector3(0, 0.85, 0)]])
	schild("DER GROSSE ERFINDER", Vector3(0, 2.45, 1.34), 40, Color(1.0, 0.88, 0.5))
	var f: Dictionary = BAU.bauen(main, node, BASIS.anziehen(main, {"ha": 2, "bf": 6, "bs": 2, "bl": 6, "hl": 2, "hl_a": 4, "ob": 0, "ob_a": 15, "ob_b": 7, "ho": 3, "kb": 30, "kg": 45, "br": 1}, 1), PROF, 0.25)
	figur = {"n": f.n, "k": f.k, "blase": fk.blase(f.n, 2.75), "f": f}
	rauch = partikel(MASCHINE + Vector3(-0.35, 1.8, 0.1), Color(0.9, 0.9, 0.92, 0.7), 14, 1.6, Vector3(0, 1.4, 0), 0.1, 0.22, -0.4)


# ---------------------------------------------------------------- Bild

func _takt(delta: float) -> void:
	if lauf.is_empty():
		return
	lauf.t += delta
	if lauf.t > T_ENDE:
		lauf = {}
		_aufraeumen()


func _nah(delta: float) -> void:
	_tafel()
	var x := t()
	var f: Dictionary = figur.f
	var kopf_: Node3D = f.kopf
	var zu: Vector3 = node.to_local(main.local_player.global_position) - PROF
	(f.n as Node3D).rotation.y = lerp_angle((f.n as Node3D).rotation.y, clampf(atan2(-zu.x, -zu.z), -1.2, 1.0) if fk.nah(node, 12.0) else 0.25, minf(1.0, delta * 3.0))
	kopf_.rotation.z = sin(x * 1.3) * 0.06
	f.arm_r.rotation.x = 0.3 + absf(sin(x * 3.0)) * 0.9 if ruf > 0.0 else 0.15
	f.arm_l.rotation.x = 0.4 + absf(sin(x * 2.3)) * 0.5 if ruf > 0.0 else 0.1
	_losteile(delta)
	if lauf.is_empty():
		rad.rotation.z += delta * 0.5
		hebel.rotation.z = lerpf(hebel.rotation.z, -0.55, minf(1.0, delta * 4.0))
		maschine.scale = maschine.scale.lerp(Vector3.ONE, minf(1.0, delta * 5.0))
		maschine.rotation.z = 0.0
		an(rauch, false)
		f.n.position = PROF
		spruch_t -= delta
		if spruch_t < 0.0:
			spruch_t = randf_range(16.0, 28.0)
			if ruf <= 0.0 and fk.nah(node, 9.0):
				sagen(tr(PROF_SAGT.pick_random()), 5.0)
		return
	var s: float = lauf.t
	hebel.rotation.z = lerpf(-0.55, 0.75, smoothstep(0.1, 0.5, s))
	var ruckelt := smoothstep(0.4, T_LOS, s) * (1.0 - smoothstep(T_LOS + 1.0, T_LOS + 5.0, s))
	maschine.rotation.z = sin(x * 34.0) * 0.045 * ruckelt
	maschine.scale = Vector3(1.0 + sin(x * 13.0) * 0.05 * ruckelt, 1.0 - sin(x * 13.0) * 0.07 * ruckelt, 1.0 + sin(x * 13.0) * 0.05 * ruckelt)
	rad.rotation.z += delta * (2.0 + ruckelt * 22.0)
	an(rauch, s > 0.6 and s < T_LOS + 3.0)
	var takt := int(s / 0.55)
	if takt != int(lauf.get("k", -1)) and s < T_LOS:
		lauf["k"] = takt
		main.play_sfx(ANTRIEB[lauf.a][3] if takt % 3 == 0 else "ratter", welt(MASCHINE + Vector3(0, 1, 0)), -10.0, 0.7 + s * 0.12)
	for i in lauf.w.size():
		if s >= T_LOS + i * 3.2 and i not in lauf.s:
			lauf.s.append(i)
			_wirkt(lauf.w[i])
	if "wind" in lauf.w and s > T_LOS:
		var u := clampf((s - T_LOS) / 7.0, 0.0, 1.0)
		f.n.position = PROF + Vector3(0, sin(u * PI) * 2.4, 0)
		f.n.rotation.y = x * 7.0 * sin(u * PI) if u < 1.0 else f.n.rotation.y


## Patente an der Tafel: Metallschild mit Namen
func _tafel() -> void:
	var soll := str(patent())
	if soll == gezeigt:
		return
	gezeigt = soll
	for i in WIRKUNG.size():
		var k: String = WIRKUNG.keys()[i]
		if patent().has(k) and not patente.has(k):
			var wo := Vector3(-1.8 + (i % 5) * 0.9, 1.95 - (i / 5) * 0.75, 1.42)
			var p := teil("ErfPatent", wo, 0.0, null, GL)
			var l := schild(tr(WIRKUNG[k][0]) + "\n" + tr("von %s") % str(patent()[k]), wo + Vector3(0, 0, -0.07), 13, Color(0.28, 0.16, 0.07))
			l.width = 150.0
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.visibility_range_end = 12.0
			patente[k] = p


## Ein loses Ding, das fällt, rennt oder schwebt. Höchstens 24, sie räumen sich selbst weg
func _los(glb: String, mesh: String, pos: Vector3, tempo: Vector3, sek: float, art: String, gr := 1.0) -> void:
	if teile_los.size() > 24:
		return
	var m: MeshInstance3D = fk.teil(node, glb, mesh, pos, randf() * TAU, gr)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	teile_los.append([m, tempo, sek, art])


func _losteile(delta: float) -> void:
	for e in teile_los.duplicate():
		var m: MeshInstance3D = e[0]
		e[2] -= delta
		if e[2] <= 0.0:
			m.queue_free()
			teile_los.erase(e)
			continue
		m.position += (e[1] as Vector3) * delta
		if e[3] == "faellt":
			e[1].y -= 9.0 * delta
			m.rotation += Vector3(3.0, 2.0, 1.0) * delta
			if m.position.y < 0.12 and e[1].y < 0.0:
				m.position.y = 0.12
				e[1] = Vector3(e[1].x * 0.5, absf(e[1].y) * 0.35, e[1].z * 0.5)
		else:   # rennt weg
			if m.position.y > 0.05:
				e[1].y -= 9.0 * delta
			else:
				m.position.y = 0.0
				e[1].y = 1.4
			m.rotation.y = atan2(-e[1].x, -e[1].z)
		m.scale = m.scale.lerp(Vector3.ZERO, delta * 5.0) if e[2] < 0.4 else m.scale


func _aufraeumen() -> void:
	for e in teile_los:
		if is_instance_valid(e[0]):
			e[0].queue_free()
	teile_los = []


func _wirkt(was: String) -> void:
	var oben := MASCHINE + Vector3(0, 1.6, 0)
	var o := welt(oben)
	main.play_sfx("bumm", o, -10.0, 1.3)
	main.chips(o, Color.from_hsv(randf(), 0.6, 1.0), 16)
	sagen(tr(WIRKUNG[was][1]), 5.5)
	var nah_: bool = fk.nah(node, 11.0)
	var lp = main.local_player
	match was:
		"banane":
			for i in 16:
				_los("items", "banane", oben + Vector3(0, i * 0.05, 0), Vector3(randf_range(-2.6, 2.6), randf_range(4.0, 8.5), randf_range(-4.0, -0.4)), randf_range(4.0, 7.0), "faellt", 0.55)
		"huhn":
			for i in 7:
				_los("campdeko", "HuhnWeiss" if i % 2 else "Huhn", oben, Vector3(randf_range(-2.5, 2.5), randf_range(2.0, 5.0), randf_range(-3.6, -1.6)), randf_range(4.5, 7.0), "rennt")
			main.play_sfx("huhn", o, -2.0, 1.2)
			main.play_sfx("huhn", o, -4.0, 0.9)
		"geld":
			for i in 5:
				get_tree().create_timer(i * 0.6).timeout.connect(func():
					main.play_sfx("husten", o, -4.0, 0.8)
					main.play_sfx("coin", o, -6.0)
					main.chips(o, Color(1.0, 0.82, 0.2), 12))
		"schnee":
			_streu(Color(0.96, 0.98, 1.0), 9.0)
			main.play_sfx("z_wind", o, -6.0, 1.2)
		"musik":
			var ton := [1.0, 1.25, 1.5, 1.25, 1.0, 1.33, 1.67, 2.0, 1.5, 1.0]
			for i in ton.size():
				get_tree().create_timer(i * 0.32).timeout.connect(func(): main.play_sfx(["marimba", "holzblock", "pluck"][i % 3], o, -2.0, ton[i], true))
			fk.campstreit.feiern("Zugabe! Das Blech soll weitersingen!")
		"sprung":
			for i in 3:
				get_tree().create_timer(i * 1.5).timeout.connect(func():
					main.play_sfx("boing", o, -2.0, 0.8 + i * 0.2)
					if nah_ and is_instance_valid(lp) and lp.global_position.distance_to(o) < 13.0:
						lp.velocity.y = 9.5)
			fk.campstreit.feiern("Hui! Noch einmal!")
		"tanz":
			main.play_sfx("spieluhr", o, -4.0, 1.2)
			fk.campstreit.feiern("Ich kann nicht aufhören! Will ich auch nicht!")
		"wind":
			main.play_sfx("huiii", o, -2.0)
			main.play_sfx("z_wind", o, -4.0)
			_streu(Color(0.5, 0.75, 0.3), 7.0)
		"affe":
			for i in FRECH.size():
				get_tree().create_timer(i * 2.6).timeout.connect(func():
					main.float_text(o + Vector3(0, 0.5, 0), tr(FRECH[i]), Color(0.7, 0.95, 1.0), 42)
					main.play_sfx("br_tief", o, -4.0, 1.4))
		"rakete":
			main.play_sfx("rakete", o)
			for i in 4:
				get_tree().create_timer(0.8 + i * 0.7).timeout.connect(func():
					main.confetti_at(o + Vector3(randf_range(-3, 3), 4.0 + i, randf_range(-3, 1)))
					main.play_sfx("feuerwerk", o + Vector3(0, 5, 0), -4.0))


func _streu(farbe: Color, sek: float) -> void:
	var p := partikel(Vector3(0, 5.5, -2.0), farbe, 60 if main.mobile else 110, 3.4, Vector3(0.6, -1.5, 0), 4.5, 0.09, 0.4)
	p.emitting = true
	get_tree().create_timer(sek).timeout.connect(func():
		if is_instance_valid(p):
			p.emitting = false)
	get_tree().create_timer(sek + 4.0).timeout.connect(func():
		if is_instance_valid(p):
			p.queue_free())


# ---------------------------------------------------------------- Fenster

func target(_pos: Vector3) -> Array:
	if node == null or not lauf.is_empty() or not fk.schaut(welt(MASCHINE + Vector3(0.2, 0.8, -0.4)), 4.4, 0.8):
		return []
	return ["bau"]


func prompt(_t: Array) -> String:
	return "[E] Eine Maschine erfinden"


func use(_t: Array) -> void:
	auf()
	sagen(tr("Ein neuer Erfinder! Was soll sie können? Ich meine, theoretisch."), 5.0)


func fuellen() -> void:
	var g: Node = main.guistil
	var id: int = main._my_id()
	var s := stufe(id)
	kopf("ERFINDER-BÜHNE", icon, "Sag, was deine Maschine können soll und womit sie läuft. Dann leg den Hebel um.")
	var fertig := w_zweck != "" and w_antrieb != ""
	var beruf: String = tr("Großer Erfinder, Stufe %d") % s if meister() else tr("Erfinder, Stufe %d") % s
	var text: String = tr("Patente an der Tafel: %d von %d") % [patent().size(), WIRKUNG.size()]
	if fertig:
		text += "\n" + tr("Dein Plan: %s, läuft mit: %s") % [tr(ZWECK[w_zweck][0]), tr(ANTRIEB[w_antrieb][0])]
	g.kachel(main.overlay_body, icon, g.GOLD, beruf, text, [["Hebel umlegen!", fertig and lauf.is_empty(), func():
		req_bau.rpc_id(1, w_zweck, w_antrieb)
		main.open_overlay("")]])
	if bestell_frei():
		var b := bestellt()
		g.kachel(main.overlay_body, "f_brief", Color(0.95, 0.85, 0.6), "Bestellung von heute", tr("%s braucht dringend: %s. Bezahlt wird, egal was herauskommt.") % [tr(b[0]), tr(ZWECK[b[1]][0])], [])
	g.leiste(main.overlay_body, "Was soll sie können?")
	var ra: GridContainer = g.raster(main.overlay_body)
	for k in ZWECK:
		_wahl_kachel(ra, k, ZWECK[k], int(ZWECK[k][4]), s, k == w_zweck, func(): w_zweck = k)
	g.leiste(main.overlay_body, "Womit läuft sie?")
	var rb: GridContainer = g.raster(main.overlay_body)
	for k in ANTRIEB:
		_wahl_kachel(rb, k, ANTRIEB[k], int(ANTRIEB[k][4]), s, k == w_antrieb, func(): w_antrieb = k)


func _wahl_kachel(eltern: Node, _k: String, d: Array, ab_stufe: int, s: int, gewaehlt: bool, tun: Callable) -> void:
	var geht := s >= ab_stufe
	main.guistil.kachel(eltern, d[1], Color(0.95, 0.78, 0.4) if gewaehlt else Color(0.7, 0.8, 0.85), d[0], d[2] if geht else tr("Das lernst du als Erfinder ab Stufe %d.") % ab_stufe, [["Gewählt" if gewaehlt else "Nehmen", geht and not gewaehlt, func():
		tun.call()
		main.play_sfx("klack", null, -10.0, 1.2)
		main._fill_overlay()]], "card" if geht else "card_off")


# ---------------------------------------------------------------- Host

## Was wirklich passiert. Neue Wirkungen kommen lieber zuerst, das Geplante fast nie
func ergebnis(zweck: String, wurf: float) -> Array:
	var plan: String = ZWECK[zweck][3]
	var andere: Array = WIRKUNG.keys().filter(func(k): return k != plan)
	var neue: Array = andere.filter(func(k): return not patent().has(k))
	if neue.is_empty() and not patent().has(plan):
		return [plan]
	var erste: String = plan if wurf < KLAPPT else (neue if not neue.is_empty() and wurf < 0.75 else andere).pick_random()
	if not meister():
		return [erste]
	return [erste, andere.filter(func(k): return k != erste).pick_random()]


@rpc("any_peer", "call_local", "reliable")
func req_bau(zweck: String, antrieb: String) -> void:
	var id: int = main._sender()
	if not multiplayer.is_server() or not lauf.is_empty() or not da(id) or not ZWECK.has(zweck) or not ANTRIEB.has(antrieb) or stufe(id) < int(ZWECK[zweck][4]) or stufe(id) < int(ANTRIEB[antrieb][4]):
		return
	var wer: String = main._pname(id)
	var w := ergebnis(zweck, randf())
	los_fx.rpc(zweck, antrieb, w, wer)
	var d := daten("erfinder")
	d["n"] = int(d.get("n", 0)) + 1
	var pat: Dictionary = d.get_or_add("p", {})
	var war := meister()
	var neu: Array = w.filter(func(k): return not pat.has(k))
	for k in neu:
		pat[k] = wer
	main._role_xp(id, "erfinder", 5.0 + neu.size() * 5.0)
	var zahlt: bool = bestell_frei() and bestellt()[1] == zweck
	if zahlt:
		d["tag"] = tag()
	get_tree().create_timer(T_LOS + 5.0).timeout.connect(_nachher.bind(id, wer, zweck, w, neu, zahlt, meister() and not war))


## Host: erst wenn alle gesehen haben, was passiert ist
func _nachher(id: int, wer: String, zweck: String, w: Array, neu: Array, zahlt: bool, jetzt_meister: bool) -> void:
	main.sync_prog.rpc(main.prog)
	for k in w:
		match k:
			"banane": main._give(id, "banane", 2)
			"geld": main.money += fk.preis(1.0)
			"tanz":
				for p in main.players_node.get_children():
					if da(p.peer_id, 12.0):
						main.emote_fx.rpc(p.peer_id, 6)
	if w[0] == ZWECK[zweck][3]:
		main._send_team(0, tr("Unfassbar: Die Maschine von %s hat genau das getan, was sie sollte! Professor Murks musste sich setzen.") % wer)
	for k in neu:
		main._send_team(0, tr("Neues Patent für %s: %s. Es hängt jetzt an der Tafel.") % [wer, tr(WIRKUNG[k][0])])
	if zahlt:
		var g: float = fk.preis(3.0)
		main.money += g
		main._send_team(0, tr("%s sagt: Das ist nicht, was ich bestellt habe. Aber ich nehme es! %s Geld für euch.") % [tr(bestellt()[0]), main.fmt(g)])
	if jetzt_meister:
		meister_fx.rpc()


@rpc("authority", "call_local", "reliable")
func meister_fx() -> void:
	if headless or node == null:
		return
	main.show_banner("GROSSER ERFINDER", "Alle zehn Patente hängen! Ab jetzt macht jede Maschine zwei Sachen auf einmal.")
	main.play_sfx("fanfare")
	main.confetti_at(welt(Vector3(0, 3, 0)))


@rpc("authority", "call_local", "reliable")
func los_fx(zweck: String, antrieb: String, w: Array, wer: String) -> void:
	lauf = {"t": 0.0, "z": zweck, "a": antrieb, "w": w, "wer": wer, "s": []}
	if headless or node == null:
		return
	sagen(tr("Achtung! %s startet: %s mit %s!") % [wer, tr(ZWECK[zweck][0]), tr(ANTRIEB[antrieb][0])], 4.6)
	main.play_sfx("klack", welt(MASCHINE), 0.0, 0.8)
	main.play_sfx(ANTRIEB[antrieb][3], welt(MASCHINE), -4.0)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt: Dictionary = main.prog.get("erfinder", {}).duplicate(true)
	var rol: Dictionary = main.prog.get("rol", {}).duplicate(true)
	var p: Node3D = main.local_player
	var wo: Vector3 = p.global_position
	p.global_position = welt(MASCHINE + Vector3(0, 0.2, -2.0))
	main.prog["erfinder"] = {}
	main.prog["rol"] = {}
	for k in ZWECK:
		if not WIRKUNG.has(ZWECK[k][3]) or not ResourceLoader.exists("res://icons/%s.png" % ZWECK[k][1]):
			f.append("erfinder zweck %s" % k)
	for k in ANTRIEB:
		if not ResourceLoader.exists("res://icons/%s.png" % ANTRIEB[k][1]):
			f.append("erfinder antrieb %s" % k)
	req_bau("presse", "dampf")
	if not lauf.is_empty():
		f.append("erfinder baut ohne Stufe")
	for i in 80:
		if meister():
			break
		var w := ergebnis("schaeler", 0.5)
		if w[0] == "banane" and patent().size() < WIRKUNG.size() - 1:
			f.append("erfinder klappt zu oft")
		daten("erfinder").get_or_add("p", {})[w[0]] = "Test"
	if not meister() or ergebnis("wecker", 0.5).size() != 2 or ergebnis("wecker", 0.01)[0] != "musik":
		f.append("erfinder wird kein Meister %s" % [patent().keys()])
	main.prog["erfinder"] = {}
	req_bau("schaeler", "dampf")
	if lauf.is_empty() or patent().size() != 1 or main._role_xp_of(1, "erfinder") < 5.0:
		f.append("erfinder baut nicht")
	lauf = {}
	p.global_position = wo
	main.prog["erfinder"] = alt
	main.prog["rol"] = rol
	return f


func posen() -> void:
	if node == null:
		errichten(false)
	pose("erfinder_buehne", Vector3(-1.6, 0.2, -5.0), Vector3(0, 1.4, 0), 0.0, func():
		main.day_time = 0.45
		main.prog["erfinder"] = {"p": {"banane": "Adrian", "huhn": "Tom", "schnee": "Adrian", "affe": "Mia"}, "n": 4})
	main.shot_posen.append(["erfinder_fenster", func():
		main._pose(welt(Vector3(0.2, 0.2, -4.4)), welt(Vector3(0, 1.3, 0)), 0.0)
		w_zweck = "schaeler"
		w_antrieb = "dampf"
		auf()
		main.overlay_layer.visible = true
		main.overlay.visible = true
		await get_tree().create_timer(1.0).timeout])
	for k in ["banane", "huhn", "wind"]:
		main.shot_posen.append(["erfinder_" + k, func():
			main._pose(welt(Vector3(0.6, 0.2, -5.6)), welt(Vector3(0, 1.7, 0)), 0.0)
			await get_tree().create_timer(0.6).timeout
			_aufraeumen()
			los_fx("wecker", "dampf", [k], "Adrian")
			lauf.t = T_LOS - 0.2
			while not lauf.is_empty() and lauf.t < T_LOS + (2.6 if k == "wind" else 0.8):
				await get_tree().process_frame])
