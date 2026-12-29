extends "res://ort7.gd"
## Runde 219 Leute, ab Zone 2: der Quatschplatz. Eine kleine Bühne mit sechs Nummern (Texte: quatsch_texte.gd), jeden Camp-Tag eine andere, am Brett kann man umstellen:
## Beschwerde-Stelle, Dschungel-Gericht, Wahrsagerin (trifft immer den Falschen), Talentshow, Zauberer Zappalott, Verkäufer Luftikus.
## Alle in der Nähe sehen dieselbe Nummer, geantwortet wird mit den Knöpfen aus antwort.gd: Wer zuerst drückt, entscheidet.
## Was man gesagt hat, merken sich die Leute im Camp (antwort.gd, Schlüssel "q_...") und kommen Tage später darauf zurück.
## Host: prog.quatsch = {tag, akt: umgestellt am Tag, n: {Akt: Nummer}, ges: [gesehene], aus: [Aushänge], stag, strafe: was der Affe heute muss, star: letzter Sieger}

const T := preload("res://quatsch_texte.gd")
const GL := "res://models/leute219.glb"
const FIG := preload("res://figuren.gd")
const BAU := preload("res://figurbau.gd")
const BASIS := preload("res://leute215.gd")
const B := 0.24               # Höhe vom Bühnenboden
const DACH := 2.99
const LEITER := Vector3(3.0, 0, 1.1)    # links, wenn man davorsteht (vorn ist -Z)
const TRAMPOLIN := Vector3(-1.2, 0, -1.8)
const GLOCKE := Vector3(1.3, DACH, 1.6)
const KUNST_S := 6.5
const FRAGE_S := 45.0
const FOLGE_S := 9.0
const LEITER_S := 150.0
const HUND_S := 180.0
const SUCHT_S := 24.0         # so lange findet der Zauberer dich nicht
const PUNKTE := [0, 5, 10]
const AM_TAG := 8             # so oft am Tag gibt es Geld
const RUF := {"beschwerde": "[E] Der Nächste bitte!", "gericht": "[E] Ruhe im Gericht!", "wahrsagerin": "[E] Zeig mir die Zukunft!", "talentshow": "[E] Vorhang auf!", "zauberer": "[E] Zauber mal was!", "verkaeufer": "[E] Was gibt es denn heute?"}
## Wer steht da: [Aussehen, Haut] oder "affe"
const LEUTE := {
	"beschwerde": [[{"ob": 6, "ho": 1, "sc": 3, "ha": 0, "bf": 5, "bs": 2, "bl": 5, "br": 3, "kb": 80, "kg": 40}, 0], [{"ob": 3, "ob_a": 11, "ho": 6, "sc": 6, "ha": 5, "bf": 4, "hl": 1, "kb": 40, "kg": 65}, 1], [{"ob": 10, "ho": 9, "sc": 10, "ha": 3, "bf": 3, "bl": 2, "kb": 55, "kg": 30}, 2],
		[{"ob": 0, "ob_a": 15, "ob_m": 1, "ja": 1, "ho": 0, "sc": 0, "ha": 2, "bf": 5, "br": 1, "hl": 2, "bl": 6, "kb": 30, "kg": 55}, 0]],
	"gericht": [[{"ob": 0, "ob_a": 8, "ob_m": 1, "ja": 5, "ho": 0, "sc": 0, "ha": 1, "bf": 5, "bs": 3, "br": 2, "hl": 5, "kb": 85, "kg": 60}, 0], "affe", [{"ob": 3, "ob_a": 11, "ho": 5, "sc": 3, "ha": 6, "bf": 6, "um": 0, "hl": 4, "kb": 60, "kg": 35}, 1]],
	"wahrsagerin": [[{"ob": 3, "ob_a": 10, "ob_m": 11, "um": 5, "um_a": 10, "ho": 7, "sc": 3, "ha": 6, "bf": 2, "hl": 4, "kb": 50, "kg": 45}, 1], [{"ob": 0, "ob_a": 16, "ob_m": 1, "ho": 0, "ho_a": 16, "sc": 5, "ha": 0, "bf": 5, "bl": 5, "br": 3, "hl": 7, "kb": 35, "kg": 50}, 0]],
	"talentshow": [[{"ob": 0, "ob_a": 1, "ob_m": 1, "ja": 5, "ja_a": 1, "ho": 0, "ho_a": 18, "sc": 0, "ha": 4, "bf": 4, "hl": 2, "kb": 40, "kg": 55}, 1], [{"ob": 2, "ho": 2, "sc": 10, "ha": 7, "bf": 3, "bs": 1, "kb": 75, "kg": 40}, 0], [{"ob": 6, "ho": 8, "sc": 7, "ha": 5, "bf": 10, "bl": 4, "kb": 55, "kg": 45}, 1], [{"ob": 11, "ho": 9, "sc": 8, "ha": 1, "bf": 2, "bs": 4, "bl": 6, "kb": 30, "kg": 75}, 2]],
	"zauberer": [[{"ob": 0, "ob_a": 15, "ob_m": 1, "ja": 5, "um": 1, "um_a": 10, "um_b": 3, "um_m": 10, "ho": 0, "ho_a": 18, "sc": 0, "ha": 3, "bf": 6, "bs": 5, "bl": 5, "br": 3, "hl": 2, "kb": 35, "kg": 65}, 0]],
	"verkaeufer": [[{"ob": 6, "ja": 1, "ho": 7, "sc": 10, "ha": 2, "bf": 2, "bs": 3, "br": 2, "hl": 7, "kb": 60, "kg": 45}, 0]],
}
## Wo sie stehen: [Ort, Blickrichtung]
const STEHEN := {
	"beschwerde": [[Vector3(0, 0, -0.75), PI], [Vector3(1.5, 0, -0.9), 1.9], [Vector3(2.7, 0, -1.35), 1.9], [Vector3(0, B, 1.85), 0.0]],
	"gericht": [[Vector3(-0.1, B, 1.95), 0.0], [Vector3(-1.45, B, 1.3), -0.35], [Vector3(1.5, B, 1.3), 0.45]],
	"wahrsagerin": [[Vector3(0, B, 1.9), 0.0], [Vector3(2.1, 0, -0.7), 0.5]],
	"talentshow": [[Vector3(-1.5, B, 0.95), -0.3], [Vector3(1.55, B, 1.2), 0.5], [Vector3(1.0, B, 1.95), 0.3], [Vector3(-0.7, B, 2.0), -0.1]],
	"zauberer": [[Vector3(-0.75, B, 1.0), -0.1]],
	"verkaeufer": [[Vector3(0.1, B, 1.9), 0.0]],
}
const VORN := Vector3(0.1, B, 0.95)   # hier tritt auf, wer dran ist (Talentshow)
const KISTE := Vector3(1.0, B, 1.5)
## Wer im Gericht antwortet, je Nummer und Antwort
const ANTWORTET := {"bananen": [1, 1, 0], "hut": [1, 1, 0], "schnarch": [1, 1, 1], "ei": [1, 1, 2], "du": [0, 0, 0]}

var akt := ""                # was gerade aufgebaut ist
var leute: Array = []        # [{n, k, kopf, arm_l, arm_r, g, von, ry, tun, t, soll}]
var requisit: Node3D
var stempel: Node3D
var tuer: Node3D
var kugel: Node3D
var kokos: Array = []
var kopfding: Node3D         # Huhn, Mütze oder Eimer bei jemandem
var kopfding_wer := -1
var lauf := {}               # {nr, z, ph, t, i, wahl, wer, sid, m}
var los: Array = []          # [Knoten, Tempo, Leben, rennt]
var gast_punkte := []        # Host: Punkte der laufenden Show
var leiter_bis := -1.0
var tramp_bis := -1.0
var hund := {}               # {id, bis, t, i, fuss}
var pfoten: Array = []
var hinweise: Array = []
var brett: Label3D
var name_l: Label3D
var pokal: Node3D
var glocke: Node3D
var glocke_t := 9.0
var gezeigt := ""
var klopf_t := 0.0
var weg := {}                # nur bei mir: {t, ort}


func _init() -> void:
	ab = 2
	titel = "Quatschplatz"
	neu_text = "Beschwerden, Gericht, Zauberei! Und du hast das letzte Wort."
	icon = "f_sprechen"
	PLATZ = AABB(Vector3(-3.35, 0.1, -2.0), Vector3(6.7, 3.4, 4.75))


## Läuft hier eine Nummer, und ich sehe zu? (meldungen.gd)
func nummer_hier() -> bool:
	return node != null and not lauf.is_empty() and fk.nah(node, 12.0)


func tag() -> int:
	return int(main.draussen.klima.tage())


func st() -> Dictionary:
	return main.prog.get("quatsch", {})


func heute() -> String:
	var q := st()
	return q.akt if int(q.get("tag", -1)) == tag() and T.AKTE.has(q.get("akt", "")) else T.AKTE.keys()[posmod(tag(), T.AKTE.size())]


func strafe() -> String:
	return str(st().get("strafe", "")) if int(st().get("stag", -1)) == tag() else ""


func nummer(a: String) -> int:
	return posmod(int(st().get("n", {}).get(a, 0)), T.NUMMERN[a].size())


func host() -> bool:
	return multiplayer.multiplayer_peer != null and multiplayer.is_server()


func _ort() -> void:
	teil("QuBuehne", Vector3.ZERO, 0.0, null, GL).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # sonst steht man drinnen im Dunkeln
	teil("QuSchild", Vector3(0, 3.22, 0.05), 0.0, null, GL)
	name_l = schild("", Vector3(0, 3.22, -0.03), 40, Color(0.35, 0.14, 0.42))
	teil("QuTafel", Vector3(-2.75, 0, -1.25), -0.35, null, GL)
	brett = fk.schild(node, "", Vector3(-2.72, 1.22, -1.36), 19, Color(1.0, 0.95, 0.78), PI - 0.35)
	brett.width = 215.0
	brett.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	brett.visibility_range_end = 16.0
	pokal = teil("QuPokal", Vector3(-1.9, DACH, 0.6), 0.0, null, GL)
	teil("QuGestell", GLOCKE, 0.0, null, GL)
	glocke = teil("QuGlocke", GLOCKE + Vector3(0, 0.8, 0), 0.0, null, GL)
	for e in [[LEITER + Vector3(0, 0, -0.85), "Unsichtbare Leiter.\nBitte nicht dagegenlaufen!"], [TRAMPOLIN + Vector3(0.9, 0, 0.5), "Hier liegt ein Trampolin.\nEhrlich!"]]:
		var h := teil("QuHinweis", e[0], 0.0, null, GL)
		var l: Label3D = fk.schild(h, e[1], Vector3(0, 0.86, -0.06), 13, Color(0.28, 0.16, 0.07))
		l.visibility_range_end = 14.0
		h.visible = false
		hinweise.append(h)
	fk.kollision(node, [[Vector3(5.1, B, 2.4), Vector3(0, B * 0.5, 1.4)], [Vector3(5.1, 2.5, 0.2), Vector3(0, 1.5, 2.5)], [Vector3(5.5, 0.12, 2.75), Vector3(0, DACH - 0.06, 1.4)],
		[Vector3(0.75, 2.5, 0.3), Vector3(-2.1, 1.5, 0.45)], [Vector3(0.75, 2.5, 0.3), Vector3(2.1, 1.5, 0.45)], [Vector3(1.2, 1.9, 0.2), Vector3(-2.75, 0.95, -1.25)]])
	figur = {"blase": fk.blase(node, 2.5)}


# ---------------------------------------------------------------- Aufbauen

func _aufbauen(a: String) -> void:
	akt = a
	for f in leute:
		f.n.queue_free()
	leute = []
	if requisit:
		requisit.queue_free()
	kopfding = null
	kopfding_wer = -1
	kokos = []
	stempel = null
	tuer = null
	kugel = null
	requisit = Node3D.new()
	node.add_child(requisit)
	name_l.text = tr(T.AKTE[a][0])
	if headless:
		return
	for i in LEUTE[a].size():
		var l = LEUTE[a][i]
		var wo: Array = STEHEN[a][i]
		var f: Dictionary = FIG.bauen(main, node, "affe", wo[0], wo[1]) if l is String else BAU.bauen(main, node, BASIS.anziehen(main, l[0], l[1]), wo[0], wo[1])
		f.merge({"g": f.k.scale.x, "von": wo[0], "ry": wo[1], "tun": "", "t": 0.0, "soll": wo[0]})
		leute.append(f)
	match a:
		"beschwerde":
			teil("QuPult", Vector3(0, B, 1.05), 0.0, requisit, GL)
			teil("QuPapier", Vector3(-0.6, B + 0.96, 1.05), 0.0, requisit, GL)
			teil("QuPapier", Vector3(-1.4, B, 1.4), 1.0, requisit, GL).scale = Vector3(1.5, 2.6, 1.5)
			stempel = teil("QuStempel", Vector3(0.4, B + 0.96, 1.0), 0.0, requisit, GL)
		"gericht":
			teil("QuPult", Vector3(0, B, 1.1), 0.0, requisit, GL)
			teil("QuAnklage", Vector3(-1.45, B, 1.3), -0.35, requisit, GL)
			stempel = teil("Hammer", Vector3(0.35, B + 0.96, 1.05), 0.0, requisit, "res://models/leute215.glb")
			stempel.scale = Vector3.ONE * 1.5
			fk.teil(requisit, "items", "banane", Vector3(-0.45, B + 1.06, 1.0), 0.4, 0.35)
			if strafe() == "muetze":
				_auf_kopf(1, "muetze")
			elif strafe() == "fegen":
				_fegen()
		"wahrsagerin":
			teil("QuPult", Vector3(0, B, 1.1), 0.0, requisit, GL)
			kugel = teil("QuKugel", Vector3(0, B + 0.96, 1.05), 0.0, requisit, GL)
			var z := teil("QuZeitung", Vector3(0, 1.12, -0.42), 0.0, leute[1].n, GL)
			z.name = "Zeitung"
		"talentshow":
			fk.teil(requisit, "spass169", "MikroPodest", VORN + Vector3(0, 0, 0), 0.0, 0.8)
		"zauberer":
			teil("QuKiste", KISTE, 0.0, requisit, GL)
			tuer = teil("QuTuer", KISTE + Vector3(-0.49, 0.06, -0.46), 0.0, requisit, GL)
		"verkaeufer":
			teil("QuPult", Vector3(0, B, 1.1), 0.0, requisit, GL)
			for x in [-1.55, 1.45]:
				teil("QuSockel", Vector3(x, B, 1.1), 0.0, requisit, GL)
			for e in [[Vector3(-1.55, B + 0.66, 0.84), "Neu!\nDrei Stück"], [Vector3(1.45, B + 0.66, 0.84), "Letztes\nStück!"]]:
				_zettel(e[1], e[0])


func _zettel(text: String, wo: Vector3) -> void:
	var l: Label3D = fk.schild(requisit, tr(text), wo, 11, Color(0.4, 0.12, 0.1))
	l.visibility_range_end = 9.0


func _fegen() -> void:
	leute[1].soll = Vector3(-1.9, 0, -0.9)
	leute[1].tun = "fegen"
	if leute[1].n.has_node("Besen"):
		return
	var b: MeshInstance3D = fk.teil(leute[1].n, "freunde217", "WoBuerste", Vector3(0.12, 0.0, -0.42))
	b.name = "Besen"


func _auf_kopf(i: int, was: String) -> void:
	if kopfding and is_instance_valid(kopfding):
		kopfding.queue_free()
	kopfding_wer = i
	match was:
		"muetze": kopfding = fk.teil(leute[i].kopf, "freunde217", "Nachtmuetze", Vector3(0, 0.34, 0), 0.0, 1.3)
		"huhn":
			kopfding = Node3D.new()
			leute[i].kopf.add_child(kopfding)
			kopfding.position = Vector3(0, 0.38, 0)
			fk.teil(kopfding, "campdeko", "HuhnWeiss", Vector3.ZERO, 0.0, 1.5)
			fk.teil(kopfding, "campdeko", "HuhnWeissKopf", Vector3(0, 0.27, -0.2), 0.0, 1.5)
		"eimer": kopfding = teil("QuEimer", Vector3(0, 2.95, 0), 0.0, leute[i].n, GL)


# ---------------------------------------------------------------- Ablauf (bei allen gleich)

func _dauer(text: String) -> float:
	return 1.7 + text.length() * 0.05


func _takt(delta: float) -> void:
	if akt != heute() and lauf.is_empty():
		_aufbauen(heute())
	_dinge(delta)
	if lauf.is_empty():
		return
	lauf.t += delta
	var z: Dictionary = lauf.z
	match lauf.ph:
		"vor":
			var v: Array = z.get("v", [])
			if lauf.t < lauf.bis:
				return
			lauf.i += 1
			if lauf.i < v.size():
				lauf.bis = lauf.t + _dauer(tr(v[lauf.i][1]))
				_sagt(int(v[lauf.i][0]), v[lauf.i][1], lauf.bis - lauf.t)
			elif z.has("k"):
				_phase("kunst")
				_tun(_fragt(), z.k)
				if not headless:
					_kunst(z.k)
			else:
				_fragen()
		"kunst":
			if lauf.t > KUNST_S:
				_fragen()
		"frage":
			if host() and lauf.t > FRAGE_S:
				ende_fx.rpc(true)
		"folge":
			if lauf.t > FOLGE_S:
				_schluss()


func _phase(ph: String) -> void:
	lauf.ph = ph
	lauf.t = 0.0


## Wer stellt die Frage
func _fragt() -> int:
	return lauf.nr % 3 if akt == "beschwerde" else int(lauf.z.get("w", 0))


func _fragen() -> void:
	_phase("frage")
	_sagt(_fragt(), lauf.z.f, FRAGE_S)
	if not headless and fk.nah(node, 8.0) and main.tutor.fertig():
		_knoepfe()


func _knoepfe() -> void:
	if fk.antwort.offen():
		fk.antwort.zu()
	fk.antwort.g = {}
	ruf = maxf(ruf, FRAGE_S - lauf.t)
	fk.antwort.zeigen(lauf.z.a.map(func(x): return tr(x[0])), func(i): req_wahl.rpc_id(1, i), node)


func _schluss() -> void:
	lauf = {}
	for f in leute:
		f.soll = f.von
		f.tun = ""
	if kopfding and not (akt == "gericht" and strafe() == "muetze"):
		kopfding.queue_free()
		kopfding = null
	if akt == "gericht" and strafe() == "fegen" and not leute.is_empty():
		leute[1].soll = Vector3(-1.9, 0, -0.9)
		leute[1].tun = "fegen"


func _sagt(i: int, text: String, sek: float) -> void:
	if headless or i >= leute.size():
		return
	var b: Label3D = figur.blase
	var f: Dictionary = leute[i]
	b.set_meta("wer", f.n)
	b.position = Vector3(f.soll.x, 2.5 if akt != "beschwerde" else 3.0, minf(f.soll.z, -0.35))
	sagen(tr(text), sek)
	f["redet"] = sek


func _tun(i: int, was: String) -> void:
	if i < leute.size():
		leute[i].tun = was
		leute[i].t = 0.0
		if akt == "talentshow" and was in ["singen", "jonglieren", "stehen", "bauch", "schlafen", "tanzen"]:
			leute[i].soll = VORN + Vector3(0, 0.12, 0)


# ---------------------------------------------------------------- Bewegung in der Nähe

func _nah(delta: float) -> void:
	_tafel()
	var x := t()
	for i in leute.size():
		_person(i, leute[i], delta, x)
	if kugel:
		kugel.rotation.y = x * (3.0 if not lauf.is_empty() else 0.5)
	if tuer:
		var auf_: bool = lauf.is_empty() or lauf.ph != "folge" or lauf.t > 3.6 or lauf.t < 0.6
		tuer.rotation.y = lerp_angle(tuer.rotation.y, 1.9 if auf_ else 0.0, minf(1.0, delta * 7.0))
	if stempel:
		var u: float = lauf.t if not lauf.is_empty() and lauf.ph == "folge" else 9.0
		stempel.position.y = B + 0.96 + maxf(0.0, sin(clampf(u / 0.7, 0.0, 1.0) * PI)) * 0.55
		if u < 0.9 and u + delta >= 0.7 and not lauf.get("bumm", false):
			lauf["bumm"] = true
			main.play_sfx("hammer" if akt == "gericht" else "bumm", welt(stempel.position), 0.0, 0.8)
			main.chips(welt(stempel.position), Color(0.85, 0.25, 0.2), 8)
	glocke_t += delta
	glocke.rotation.x = sin(glocke_t * 7.0) * 0.6 * exp(-glocke_t * 0.7)
	for k in kokos.size():
		var c: Node3D = kokos[k]
		var u: float = leute[2].t * 1.5 + k * 0.4
		var fiel: bool = leute[2].t > 3.2 + k * 0.35 or lauf.is_empty() or lauf.ph != "kunst"
		if fiel:
			c.position = c.position.move_toward(VORN + Vector3(-0.9 + k * 0.45, -0.02, -0.5 - (k % 2) * 0.3), delta * 5.0)
		else:
			c.position = VORN + Vector3(cos(u * TAU * 0.5) * 0.55, 1.5 + absf(sin(u * PI)) * 0.8, -0.35)
	if lauf.is_empty():
		uhr_spruch(delta)


## Wenn nichts läuft, ruft ab und zu jemand
func uhr_spruch(delta: float) -> void:
	klopf_t += delta
	if klopf_t > 20.0:
		klopf_t = randf_range(0.0, 8.0)
		if ruf <= 0.0 and not leute.is_empty() and fk.nah(node, 10.0) and not fk.antwort.offen():
			_sagt(0, {"beschwerde": "Ich stehe hier seit gestern! Wann bin ich dran?", "gericht": "Wo bleibt der Richter? Der Affe isst schon die Akten!", "wahrsagerin": "Ich wusste, dass du kommst! Oder jemand anders.",
				"talentshow": "Die Jury fehlt! Und das Talent! Aber vor allem die Jury!", "zauberer": "Freiwillige gesucht! Die letzten suche ich auch noch!", "verkaeufer": "Alles muss raus! Ich finde nur nichts davon!"}[akt], 4.5)


func _person(i: int, f: Dictionary, delta: float, x: float) -> void:
	var n: Node3D = f.n
	f.t += delta
	f["redet"] = maxf(0.0, float(f.get("redet", 0.0)) - delta)
	var hin: Vector3 = f.soll - n.position
	var geht: bool = Vector2(hin.x, hin.z).length() > 0.06
	var ry: float = f.ry
	if geht:
		n.position += hin.limit_length(delta * (3.4 if f.tun == "weg" else 1.8))
		ry = atan2(-hin.x, -hin.z)
	else:
		n.position = f.soll
		if f.redet > 0.0 and f.tun == "" and akt == "beschwerde" and i < 3:
			ry = 0.0 if fk.nah(node, 9.0) else PI
	n.rotation.y = lerp_angle(n.rotation.y, ry, minf(1.0, delta * 8.0))
	var schritt := sin(x * 11.0 + i) * 0.6 if geht else 0.0
	f.bein_l.rotation.x = schritt
	f.bein_r.rotation.x = -schritt
	var k: Node3D = f.k
	var p := Vector3.ZERO
	var r := Vector3.ZERO
	var g := 1.0
	var al := 0.05 + schritt * 0.7
	var ar := 0.05 - schritt * 0.7
	var kz := sin(x * 1.1 + i * 2.0) * 0.05
	if f.redet > 0.0:
		ar = 0.7 + sin(x * 7.0) * 0.5
		al = 0.3 + sin(x * 5.0 + 1.0) * 0.3
		p.y = absf(sin(x * 6.0)) * 0.03
	if n.has_node("Zeitung"):
		al = 1.15
		ar = 1.15
	var u: float = f.t
	match f.tun:
		"huepfen": p.y = absf(sin(u * 7.0)) * 0.45 if u < 3.6 else 0.0
		"tanzen":
			if u < KUNST_S:
				var tempo := 13.0 if i == 3 else 9.0
				p.y = absf(sin(u * tempo)) * 0.22
				r = Vector3(0, u * 4.0 if u > 2.0 and u < 4.5 else sin(u * tempo * 0.5) * 0.7, sin(u * tempo) * 0.18)
				al = 2.4 + sin(u * tempo) * 0.7
				ar = 2.4 - sin(u * tempo) * 0.7
				f.bein_l.rotation.x = sin(u * tempo) * 0.9
				f.bein_r.rotation.x = -sin(u * tempo) * 0.9
		"umfallen":
			var liegt := smoothstep(0.5, 0.9, u) * (1.0 - smoothstep(4.5, 5.4, u))
			r.x = 1.45 * liegt
			p.y = 0.2 * liegt + maxf(0.0, sin(clampf(u / 0.9, 0.0, 1.0) * PI)) * 0.5
			al += 2.2 * liegt
			ar += 2.2 * liegt
		"schlafen":
			var liegt := smoothstep(0.4, 1.4, u) * (1.0 - smoothstep(KUNST_S - 0.8, KUNST_S, u))
			r.x = -1.45 * liegt
			p.y = 0.24 * liegt
			g = 1.0 + sin(u * 2.4) * 0.04 * liegt
		"singen":
			kz = sin(u * 9.0) * 0.12
			r.x = -0.12
			al = 1.0 + sin(u * 3.0) * 0.5
			ar = 1.8 + sin(u * 2.3) * 0.4
		"jonglieren":
			al = 1.5 + sin(u * 14.0) * 0.35
			ar = 1.5 - sin(u * 14.0) * 0.35
		"stehen":
			al = 2.7
			ar = 2.7
			kz = 0.0
		"bauch":
			p.y = absf(sin(u * 10.0)) * 0.03
			r.x = -0.2
			al = 0.6 + sin(u * 10.0) * 0.2
			ar = 0.6 + sin(u * 10.0) * 0.2
		"fliegen":
			if u < 4.2:
				p.y = sin(clampf(u / 3.4, 0.0, 1.0) * PI) * 2.6
				r.y = u * 9.0
				al = 2.6 + sin(u * 20.0) * 0.4
				ar = 2.6 - sin(u * 20.0) * 0.4
		"wachsen": g = lerpf(1.0, 1.75, smoothstep(0.0, 0.7, u) * (1.0 - smoothstep(4.8, 5.5, u))) * (1.0 + sin(u * 16.0) * 0.05 * (1.0 - smoothstep(0.7, 1.6, u)))
		"weg": al += sin(x * 14.0) * 0.3
		"unsichtbar": g = 0.001 if u > 0.4 and u < 6.5 else 1.0
		"suchen":
			r.y = sin(u * 1.7) * 1.2
			r.x = -0.25 - absf(sin(u * 2.3)) * 0.3
			ar = 1.9
		"fegen":
			if not geht:
				r.y = sin(x * 2.6) * 0.45
				al = 0.9 + sin(x * 5.2) * 0.25
				ar = 1.1 + sin(x * 5.2) * 0.25
	k.position = k.position.lerp(p, minf(1.0, delta * 16.0))
	k.rotation = k.rotation.lerp(r, minf(1.0, delta * 14.0))
	k.scale = Vector3.ONE * f.g * g
	f.arm_l.rotation.x = lerpf(f.arm_l.rotation.x, al, minf(1.0, delta * 12.0))
	f.arm_r.rotation.x = lerpf(f.arm_r.rotation.x, ar, minf(1.0, delta * 12.0))
	f.kopf.rotation.z = kz


## Brett: Programm und Aushänge
func _tafel() -> void:
	var soll := "%s%s%s%s" % [heute(), st().get("aus", []), st().get("star", ""), st().get("ges", []).size()]
	if soll == gezeigt:
		return
	gezeigt = soll
	var text := tr("HEUTE") + "\n" + tr(T.AKTE[heute()][0]) + "\n\n"
	for a in st().get("aus", []).slice(-2):
		text += "§ " + tr(_aushang(a)) + "\n"
	if str(st().get("star", "")) != "":
		text += tr("Star der Woche: %s") % st().star
	brett.text = text
	pokal.visible = alles_gesehen()


## Gespeichert ist nur der Schlüssel der Nummer, der Satz kommt aus den Texten
func _aushang(schluessel: String) -> String:
	for z in T.NUMMERN.beschwerde:
		for a in z.a:
			if a.size() > 4 and schluessel == z.id:
				return a[4]
	return ""


func alle_ids() -> Array:
	var l := []
	for a in T.NUMMERN:
		l.append_array(T.NUMMERN[a].map(func(z): return z.id))
	return l


func alles_gesehen() -> bool:
	return st().get("ges", []).size() >= alle_ids().size()


# ---------------------------------------------------------------- Lose Dinge, Leiter, Trampolin, Hund

func _wirf(glb: String, mesh: String, pos: Vector3, tempo: Vector3, sek: float, rennt := false, gr := 1.0) -> void:
	if los.size() > 20 or headless:
		return
	var m: MeshInstance3D = fk.teil(node, glb, mesh, pos, randf() * TAU, gr)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	los.append([m, tempo, sek, rennt])


func _huhn(pos: Vector3) -> void:
	_wirf("campdeko", "HuhnWeiss", pos, Vector3(randf_range(-0.8, 0.8), 3.0, -2.6), 5.5, true, 1.3)
	main.play_sfx("huhn", welt(pos), -2.0, 1.1)


func _dinge(delta: float) -> void:
	for e in los.duplicate():
		var m: Node3D = e[0]
		e[2] -= delta
		if e[2] <= 0.0 or not is_instance_valid(m):
			if is_instance_valid(m):
				m.queue_free()
			los.erase(e)
			continue
		e[1].y -= 9.0 * delta
		m.position += (e[1] as Vector3) * delta
		var boden := B if m.position.z > 0.2 else 0.0
		if m.position.y < boden + 0.05 and e[1].y < 0.0:
			m.position.y = boden + 0.05
			e[1] = Vector3(e[1].x, 1.5, e[1].z) if e[3] else Vector3(e[1].x * 0.5, absf(e[1].y) * 0.35, e[1].z * 0.5)
		if e[3]:
			m.rotation.y = atan2(-e[1].x, -e[1].z)
		elif e[1].length() > 0.6:
			m.rotation += Vector3(3, 2, 1) * delta
	if not weg.is_empty():
		_verzaubert(delta)
	if headless:
		return
	var x := t()
	hinweise[0].visible = x < leiter_bis
	hinweise[1].visible = x < tramp_bis
	var lp = main.local_player
	if x < tramp_bis and is_instance_valid(lp) and lp.velocity.y <= 0.1:
		var o: Vector3 = node.to_local(lp.global_position)
		if Vector2(o.x - TRAMPOLIN.x, o.z - TRAMPOLIN.z).length() < 1.0 and o.y < 0.35:
			lp.velocity.y = 9.5
			main.play_sfx("boing", lp.global_position, 0.0, randf_range(0.8, 1.2))
			main.chips(lp.global_position, Color(0.8, 0.75, 0.6), 6)
	if not hund.is_empty():
		_hund_laeuft(delta, x)


## player.gd fragt beim Springen: Steht hier die unsichtbare Leiter?
func leiter_da(p: Vector3) -> bool:
	if t() > leiter_bis or node == null:
		return false
	var o: Vector3 = node.to_local(p)
	var ja := absf(o.x - LEITER.x) < 0.6 and absf(o.z - LEITER.z) < 0.7 and o.y < DACH + 0.7
	if ja and int(o.y / 0.5) != int(klopf_t):
		klopf_t = float(int(o.y / 0.5))
		main.play_sfx("klack", p, -8.0, 0.9 + o.y * 0.12)
		main.chips(p, Color(0.8, 0.9, 1.0), 3)
	return ja


## Man sieht nur seine Spuren
func _hund_laeuft(delta: float, x: float) -> void:
	var p: Node3D = main._player(hund.id)
	if p == null or x > hund.bis:
		for q in pfoten:
			q.visible = false
		hund = {}
		return
	hund.t -= delta
	if hund.t > 0.0:
		return
	hund.t = 0.22
	var hinter: Vector3 = p.global_basis.z if p != main.local_player else Basis(Vector3.UP, p.yaw).z
	var ziel: Vector3 = p.global_position + hinter * 1.3 + hinter.cross(Vector3.UP) * sin(x * 0.7) * 1.4
	var da_: Vector3 = hund.get("wo", ziel)
	if randf() < 0.012:
		main.play_sfx("wuff", da_, -4.0, 1.5)
	if da_.distance_to(ziel) < 0.35 or absf(p.velocity.y) > 1.0:
		return
	var neu: Vector3 = da_.move_toward(ziel, maxf(0.34, da_.distance_to(ziel) * 0.25))
	neu.y = p.global_position.y
	if pfoten.size() < 16:
		pfoten.append(teil("QuPfote", Vector3.ZERO, 0.0, node, GL))
	hund.i = (hund.i + 1) % 16
	var q: Node3D = pfoten[mini(hund.i, pfoten.size() - 1)]
	var v := neu - da_
	q.visible = true
	q.scale = Vector3.ONE * 0.8
	q.global_rotation = Vector3(0, atan2(-v.x, -v.z), 0)
	q.global_position = neu + Vector3(0, 0.03, 0) + v.normalized().cross(Vector3.UP) * (0.09 if hund.i % 2 else -0.09)
	hund["wo"] = neu


# ---------------------------------------------------------------- Weggezaubert

func _hinzaubern() -> void:
	var lp = main.local_player
	var l: Array = T.WOHIN.filter(func(e): return fk.get(e[0]) != null and fk.get(e[0]).get("node") != null and fk.get(e[0]).node.visible)
	var e: Array = l.pick_random() if not l.is_empty() else ["", "Ich habe dich ein Stück verschoben! Oder das Camp! Eins von beiden!"]
	var wo: Vector3 = fk.get(e[0]).node.to_global(Vector3(0, 0.2, -3.4)) if e[0] != "" else welt(Vector3(0, 0.2, -9.0))
	main.confetti_at(lp.global_position + Vector3(0, 1.5, 0))
	main.teleport_to(wo)
	weg = {"t": 0.0, "i": 0, "ort": wo, "text": e[1]}


## Er ruft quer durchs Camp, dann holt er dich zurück. Wer schon weitergezogen ist, bleibt, wo er ist
func _verzaubert(delta: float) -> void:
	weg.t += delta
	var rufe := [[1.5, "Zappalott ruft: Hallo? Wo bist du? Sag mal Piep!"], [7.0, tr("Zappalott ruft: %s") % tr(weg.text)], [15.0, "Zappalott ruft: Ich hab den Zettel! Da steht: Eier, Mehl, Milch. Falscher Zettel!"], [SUCHT_S - 3.0, "Zappalott ruft: Festhalten! Hokus, Pokus, Dings!"]]
	if weg.i < rufe.size() and weg.t > rufe[weg.i][0]:
		main.notify_local(tr(rufe[weg.i][1]))
		weg.i += 1
	var lp = main.local_player
	if weg.t < SUCHT_S or lp == null:
		return
	var bleibt: bool = main._flat(lp.global_position).distance_to(main._flat(weg.ort)) < 25.0 and main.overlay_kind == "" and not lp.riding
	weg = {}
	if not bleibt:
		main.notify_local(tr("Zappalott ruft: Du bist ja gar nicht mehr da! Das war Absicht!"))
		return
	main.teleport_to(welt(Vector3(0.6, 0.1, -3.0)))
	main.confetti_at(welt(Vector3(0.6, 1.8, -3.0)))
	main.play_sfx("applaus", null, -6.0)
	if not leute.is_empty() and akt == "zauberer":
		_sagt(0, "TADAAA! Das war Absicht! Alles! Von Anfang an!", 6.0)


# ---------------------------------------------------------------- Die Wirkung einer Antwort

func _wirkung(was: String, wen: int) -> void:
	var p: Vector3 = leute[wen].soll if wen < leute.size() else Vector3.ZERO
	var o := welt(p + Vector3(0, 1.4, 0))
	var opfer := int(lauf.m.get("opfer", 0))
	var fremd: Node3D = main._player(opfer) if opfer > 0 else null
	if fremd:   # diesmal trifft es einen Freund
		o = fremd.global_position + Vector3(0, 1.6, 0)
	match was:
		"konfetti":
			main.confetti_at(welt(Vector3(0, 2.4, -0.4)))
			main.play_sfx("applaus", o, -6.0)
			_tun(wen, "huepfen")
		"huepfen", "tanzen", "umfallen", "wachsen", "fliegen":
			if fremd:
				if fremd == main.local_player and was != "tanzen":
					fremd.velocity.y = 9.0
				elif opfer == main._my_id():
					main.req_emote.rpc_id(1, 6)
			else:
				_tun(wen, was)
			if was == "umfallen":
				_wirf("items", "banane", p + Vector3(0.1, 0.9, -0.3), Vector3(0.6, 1.5, -0.6), 6.0, false, 0.4)
				get_tree().create_timer(0.7).timeout.connect(func(): main.play_sfx("plumps", o, 0.0, 0.8))
			main.play_sfx({"huepfen": "boing", "tanzen": "spieluhr", "umfallen": "huiii", "wachsen": "boing", "fliegen": "huiii"}[was], o, -3.0, 0.7 if was == "wachsen" else 1.1)
		"nass":
			if not fremd:
				_auf_kopf(wen, "eimer")
				create_tween().tween_property(kopfding, "rotation:z", 2.6, 0.5)
				_tun(wen, "huepfen")
			main.play_sfx("platsch", o)
			for i in 3:
				get_tree().create_timer(0.25 + i * 0.12).timeout.connect(func(): main.chips(o + Vector3(0, 0.6 - i * 0.3, 0), Color(0.45, 0.72, 0.95), 14))
		"geld":
			main.play_sfx("geldregen", o, -3.0)
			for i in 6:
				get_tree().create_timer(i * 0.3).timeout.connect(func():
					main.chips(o + Vector3(0, 0.5, 0), Color(1.0, 0.82, 0.2), 8)
					main.play_sfx("coin", o, -6.0, 0.9 + i * 0.05))
			if not fremd:
				_tun(wen, "huepfen")
		"huhnkopf":
			_auf_kopf(wen, "huhn")
			main.play_sfx("huhn", o, 0.0, 1.2)
			main.play_sfx("herz", o, -4.0)
			main.chips(o + Vector3(0, 0.8, 0), Color(1.0, 0.45, 0.6), 12)
		"herz":
			main.play_sfx("herz", o, 0.0)
			for i in 3:
				get_tree().create_timer(i * 0.4).timeout.connect(func(): main.chips(o + Vector3(0, 0.5, 0), Color(1.0, 0.45, 0.6), 10))
			_tun(wen, "huepfen")
		"huhn":
			_huhn(p + Vector3(0.4, 1.0, -0.4))
			_tun(wen, "huepfen")
		"huhnkiste":
			for i in 3:
				get_tree().create_timer(2.2 + i * 0.5).timeout.connect(_huhn.bind(KISTE + Vector3(0, 0.6, -0.7)))
			_tun(wen, "suchen")
		"banane":
			for i in 9:
				_wirf("items", "banane", p + Vector3(0, 0.9 + i * 0.06, -0.2), Vector3(randf_range(-1.4, 1.4), randf_range(1.5, 3.5), randf_range(-1.6, -0.2)), 6.5, false, 0.4)
			main.play_sfx("ei_wehwah", o, -4.0)
			_tun(wen, "huepfen")
		"weg":
			leute[wen].soll = Vector3(4.6, 0, -2.6) if p.z < 0.2 else Vector3(p.x, B, 2.15)
			_tun(wen, "weg")
			main.play_sfx("ei_wehwah", o, -4.0)
		"fegen":
			main.play_sfx("schnatter", o)
			_fegen()
		"muetze":
			_auf_kopf(wen, "muetze")
			_tun(wen, "tanzen")
			main.play_sfx("kicher", o)
		"selbstweg":
			main.chips(o, Color(0.65, 0.45, 0.95), 24)
			main.play_sfx("zisch", o)
			_tun(wen, "unsichtbar")
		"zauberweg":
			main.chips(welt(KISTE + Vector3(0, 1.2, -0.3)), Color(0.65, 0.45, 0.95), 24)
			main.play_sfx("zisch", welt(KISTE), 0.0, 0.8)
			_tun(wen, "suchen")
			if lauf.sid == main._my_id():
				_hinzaubern()
		"leiter":
			leiter_bis = t() + LEITER_S
			main.play_sfx("klack", welt(LEITER), 0.0, 0.7)
			main.chips(welt(LEITER + Vector3(0, 1.5, 0)), Color(0.8, 0.9, 1.0), 14)
		"trampolin":
			tramp_bis = t() + LEITER_S
			main.play_sfx("boing", welt(TRAMPOLIN), -2.0, 0.6)
			main.chips(welt(TRAMPOLIN), Color(0.8, 0.9, 1.0), 14)
		"hund":
			hund = {"id": lauf.sid, "bis": t() + HUND_S, "t": 0.0, "i": 0}
			main.play_sfx("wuff", o, 0.0, 1.5)
		"kuchen":
			main.play_sfx("biss", o)
			main.chips(o + Vector3(0, 0, -1.0), Color(0.95, 0.85, 0.6), 10)


## Kleine Kunststücke, die Klang brauchen
func _kunst(was: String) -> void:
	var o := welt(VORN + Vector3(0, 1.6, 0))
	match was:
		"singen":
			for i in 7:
				get_tree().create_timer(0.4 + i * 0.75).timeout.connect(func(): main.play_sfx("schief" if i % 2 else "br_tief", o, 0.0, [0.8, 1.3, 0.9, 1.6, 0.7, 1.8, 1.1][i]))
		"jonglieren":
			for i in 5:
				var c: MeshInstance3D = fk.teil(requisit, "items", "kokos", VORN, i, 0.3)
				kokos.append(c)
				get_tree().create_timer(3.3 + i * 0.35).timeout.connect(func(): main.play_sfx("klopf", o, 0.0, 0.8 + i * 0.1))
		"schlafen": main.play_sfx("gast_schnarch", o, 2.0)
		"tanzen": main.play_sfx("spieluhr", o, 0.0, 1.8)
		"bauch":
			for i in 4:
				get_tree().create_timer(0.6 + i * 1.4).timeout.connect(func(): main.play_sfx("blubber" if i % 2 else "br_brummig", o, 0.0, 0.8))
		"stehen": main.play_sfx("ticktack", o, -4.0)


# ---------------------------------------------------------------- Netz

@rpc("any_peer", "call_local", "reliable")
func req_los() -> void:
	var s: int = main._sender()
	if host() and lauf.is_empty() and da(s, 10.0):
		los_fx.rpc(heute(), nummer(heute()))


@rpc("any_peer", "call_local", "reliable")
func req_akt(a: String) -> void:
	var s: int = main._sender()
	if not host() or not lauf.is_empty() or not da(s, 10.0) or not T.AKTE.has(a):
		return
	var q := daten("quatsch")
	q["tag"] = tag()
	q["akt"] = a
	gast_punkte = []
	main.sync_prog.rpc(main.prog)


@rpc("authority", "call_local", "reliable")
func los_fx(a: String, nr: int) -> void:
	if node == null:
		return
	if akt != a:
		_aufbauen(a)
	for c in kokos:
		c.queue_free()
	kokos = []
	lauf = {"nr": nr, "z": T.NUMMERN[a][nr], "ph": "vor", "t": 0.0, "i": -1, "bis": 0.5, "m": {}}
	if headless or leute.is_empty():
		return
	if a == "beschwerde":   # die Schlange rückt auf
		for i in 3:
			leute[i].von = STEHEN.beschwerde[posmod(i - nr, 3)][0]
			leute[i].ry = STEHEN.beschwerde[posmod(i - nr, 3)][1]
			leute[i].soll = leute[i].von
	main.play_sfx({"gericht": "hammer", "talentshow": "fanfare", "beschwerde": "bell", "zauberer": "trillerpfeife"}.get(a, "pling"), welt(Vector3(0, 1.5, 0)), -6.0)


@rpc("any_peer", "call_local", "reliable")
func req_wahl(i: int) -> void:
	var s: int = main._sender()
	if not host() or lauf.is_empty() or lauf.ph != "frage" or not da(s, 13.0) or i < 0 or i >= lauf.z.a.size():
		return
	var wer: String = main._pname(s)
	var z: Dictionary = lauf.z
	var a: Array = z.a[i]
	var q := daten("quatsch")
	q.get_or_add("n", {})[akt] = nummer(akt) + 1
	var ges: Array = q.get_or_add("ges", [])
	var fertig := false
	if not z.id in ges:
		ges.append(z.id)
		fertig = alles_gesehen()
	if a.size() > 4:
		q["aus"] = (q.get("aus", []).filter(func(x): return x != z.id) + [z.id]).slice(-4)
	if a[3] in ["fegen", "muetze"]:
		q["strafe"] = a[3]
		q["stag"] = tag()
	var m := {}
	if akt == "wahrsagerin" and a[3] in ["nass", "geld", "fliegen", "tanzen"]:
		var andere: Array = main.players_node.get_children().filter(func(p): return p.peer_id != s and da(p.peer_id, 9.0))
		if not andere.is_empty() and randf() < 0.5:
			m["opfer"] = andere.pick_random().peer_id
	elif akt == "talentshow":
		gast_punkte.append([int(z.w), PUNKTE[i]])
		if int(z.w) == 3:
			gast_punkte.sort_custom(func(x, y): return x[1] > y[1])
			m["sieger"] = gast_punkte[0][0]
			q["star"] = ["Siggi", "Trude", "Bernd"][m.sieger - 1]
			gast_punkte = []
	if a[3] == "kuchen":
		fk.buff(s, "speed", 90.0)
	elif i == 0 and akt == "verkaeufer" and main.money >= fk.preis(0.3):
		main.money -= fk.preis(0.3)
	if akt != "verkaeufer" and fk.heute_frei(s, "quatsch", AM_TAG):
		fk.heute_plus(s, "quatsch")
		main.money += fk.preis(0.8)
	if fertig:
		main.money += fk.preis(12.0)
	fk.antwort.merken(wer, "q_" + z.id, i)
	main.sync_prog.rpc(main.prog)
	folge_fx.rpc(i, wer, s, m)
	if fertig:
		main._send_team(0, tr("Ihr habt jede Nummer vom Quatschplatz gesehen! Auf dem Dach steht jetzt der Goldene Quatschkopf."))


@rpc("authority", "call_local", "reliable")
func folge_fx(i: int, wer: String, sid: int, m: Dictionary) -> void:
	if lauf.is_empty() or node == null:
		return
	if lauf.ph == "frage" and fk.antwort.offen() and fk.antwort.ort == node:
		fk.antwort.zu()
	_phase("folge")
	lauf.merge({"wahl": i, "wer": wer, "sid": sid, "m": m}, true)
	if headless or leute.is_empty():
		if lauf.z.a[i][3] == "leiter":
			leiter_bis = t() + LEITER_S
		elif lauf.z.a[i][3] == "zauberweg" and sid == main._my_id():
			_hinzaubern()
		return
	_folge(i, wer)


func _folge(i: int, wer: String) -> void:
	var z: Dictionary = lauf.z
	var a: Array = z.a[i]
	var redner: int = ANTWORTET[z.id][i] if akt == "gericht" else _fragt()
	if sid_fremd() and fk.nah(node, 12.0):
		main.notify_local(tr("%s sagt: %s") % [wer, tr(a[0])])
	if akt == "talentshow":
		_punkte(PUNKTE[i])
	await get_tree().create_timer(0.8).timeout
	if lauf.is_empty() or lauf.z != z:
		return
	_sagt(redner, a[1], _dauer(tr(a[1])) + 0.8)
	await get_tree().create_timer(2.4 if akt == "wahrsagerin" else 1.2).timeout
	if lauf.is_empty() or lauf.z != z:
		return
	_wirkung(a[3], 1 if akt == "wahrsagerin" else redner)
	if akt == "wahrsagerin":
		await get_tree().create_timer(1.6).timeout
		if not lauf.is_empty() and lauf.z == z:
			if int(lauf.m.get("opfer", 0)) > 0:
				_sagt(0, "Huch! Diesmal war es jemand ganz anderes! Ich werde besser!", 4.5)
			else:
				_sagt(1, z.n[1], 4.5)
	elif lauf.m.has("sieger"):
		await get_tree().create_timer(2.6).timeout
		if not lauf.is_empty() and lauf.z == z:
			_siegerehrung(int(lauf.m.sieger))


func sid_fremd() -> bool:
	return int(lauf.get("sid", 0)) != main._my_id()


func _punkte(n: int) -> void:
	var k: MeshInstance3D = fk.teil(requisit, "spass169", "NotenKelle", Vector3(1.9, 0.9, -0.3), 0.3, 1.5)
	var l: Label3D = fk.schild(k, str(n), Vector3(0, 0.12, -0.05), 40, Color(0.75, 0.15, 0.12))
	l.double_sided = false
	main.play_sfx("fanfare" if n == 10 else ("pling" if n == 5 else "ei_wehwah"), welt(Vector3(0, 1.5, 0)), -5.0)
	get_tree().create_timer(FOLGE_S - 1.0).timeout.connect(func():
		if is_instance_valid(k):
			k.queue_free())


func _siegerehrung(i: int) -> void:
	for f in leute:
		f.soll = f.von
	leute[i].soll = VORN + Vector3(0, 0.12, 0)
	_tun(i, "huepfen")
	var p := teil("QuPokal", Vector3(0, 2.0, -0.1), 0.0, leute[i].n, GL)
	get_tree().create_timer(FOLGE_S).timeout.connect(func():
		if is_instance_valid(p):
			p.queue_free())
	_sagt(0, tr("Und der Pokal geht an %s! Ausgerechnet!") % ["Siggi", "Trude", "Bernd"][i - 1], 5.0)
	main.confetti_at(welt(Vector3(0, 2.2, -0.3)))
	main.play_sfx("applaus", welt(Vector3(0, 1.5, 0)))
	lauf.t = 3.0   # damit man den Jubel noch sieht


@rpc("authority", "call_local", "reliable")
func ende_fx(stumm: bool) -> void:
	if lauf.is_empty():
		return
	if fk.antwort.offen() and fk.antwort.ort == node:
		fk.antwort.zu()
	if stumm and not headless:
		_sagt(_fragt(), "Keine Antwort ist auch eine Antwort. Eine sehr faule.", 4.0)
	_schluss()


@rpc("any_peer", "call_local", "reliable")
func req_glocke() -> void:
	var s: int = main._sender()
	var p = main._player(s)
	if not host() or not da(s, 6.0) or node.to_local(p.global_position).y < DACH - 0.8:
		return
	glocke_fx.rpc()
	if fk.heute_frei(s, "quatschglocke", 1):
		fk.heute_plus(s, "quatschglocke")
		main.money += fk.preis(3.0)
		main._send_team(0, tr("%s ist über eine Leiter aufs Dach geklettert, die es nicht gibt. Luftikus zahlt vor Schreck Geld zurück!") % main._pname(s))


@rpc("authority", "call_local", "reliable")
func glocke_fx() -> void:
	glocke_t = 0.0
	if headless or node == null:
		return
	main.play_sfx("glocke", welt(GLOCKE), 0.0, 1.2)
	main.confetti_at(welt(GLOCKE + Vector3(0, 1.0, 0)))


# ---------------------------------------------------------------- Ziel und Fenster

func target(_pos: Vector3) -> Array:
	if node == null or not node.visible or not main.tutor.fertig():
		return []
	if fk.schaut(welt(GLOCKE + Vector3(0, 0.6, 0)), 3.0, 0.7) and node.to_local(main.local_player.global_position).y > DACH - 0.8:
		return ["glocke"]
	if lauf.is_empty() and fk.schaut(welt(Vector3(-2.75, 1.3, -1.3)), 3.4, 0.86):
		return ["brett"]
	if (lauf.is_empty() or lauf.ph == "frage" and not fk.antwort.offen()) and fk.schaut(welt(Vector3(0, 1.3, 0.6)), 6.0, 0.8):
		return ["los"]
	return []


func prompt(z: Array) -> String:
	match z[0]:
		"glocke": return "[E] Glocke läuten"
		"brett": return "[E] Programm ansehen"
	return RUF[akt] if lauf.is_empty() else "[E] Antworten"


func use(z: Array) -> void:
	match z[0]:
		"glocke": req_glocke.rpc_id(1)
		"brett": auf()
		_:
			if lauf.is_empty():
				req_los.rpc_id(1)
			else:
				_knoepfe()


func fuellen() -> void:
	var g: Node = main.guistil
	kopf("QUATSCHPLATZ", icon, "Jeden Tag ist eine andere Nummer dran. Du darfst das Programm auch umwerfen.")
	g.leiste(main.overlay_body, tr("Gesehen: %d von %d Nummern") % [st().get("ges", []).size(), alle_ids().size()])
	var ra: GridContainer = g.raster(main.overlay_body)
	for a in T.AKTE:
		var d: Array = T.AKTE[a]
		var hier: bool = a == heute()
		g.kachel(ra, d[1], Color(0.95, 0.78, 0.4) if hier else Color(0.78, 0.7, 0.9), d[0], d[2], [["Läuft gerade" if hier else "Das will ich sehen!", not hier and lauf.is_empty(), func():
			req_akt.rpc_id(1, a)
			main.open_overlay("")]])


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	for a in T.AKTE:
		if not ResourceLoader.exists("res://icons/%s.png" % T.AKTE[a][1]) or LEUTE[a].size() != STEHEN[a].size():
			f.append("quatsch %s: Bild oder Plätze" % a)
		for z in T.NUMMERN[a]:
			for x in z.a:
				if x.size() < 4 or z.a.size() != 3 or x[2] == "":
					f.append("quatsch %s: Antwort %s" % [z.id, x[0]])
	if alle_ids().size() != T.spaeter().size():
		f.append("quatsch: Schlüssel doppelt")
	var alt: Dictionary = main.prog.duplicate(true)
	var p: Node3D = main.local_player
	var wo: Vector3 = p.global_position
	var geld: float = main.money
	var war_weg := false
	main.prog["quatsch"] = {}
	main.prog["antwort"] = {}
	req_los()
	if not lauf.is_empty():
		f.append("quatsch startet von weit weg")
	p.global_position = welt(Vector3(0, 0.2, -2.4))
	for a in T.AKTE:
		req_akt(a)
		_takt(0.01)
		if heute() != a or akt != a:
			f.append("quatsch stellt nicht um auf %s" % a)
		for nr in T.NUMMERN[a].size():
			p.global_position = welt(Vector3(0, 0.2, -2.4))
			req_los()
			req_wahl(0)   # noch keine Frage: zählt nicht
			for i in 400:
				if lauf.is_empty() or lauf.ph == "frage":
					break
				_takt(0.1)
			if lauf.is_empty() or lauf.nr != nr:
				f.append("quatsch %s Nummer %d fragt nicht" % [a, nr])
				lauf = {}
				continue
			req_wahl(9)
			req_wahl(nr % 3)
			war_weg = war_weg or not weg.is_empty()
			if lauf.is_empty() or lauf.ph != "folge":
				f.append("quatsch %s Nummer %d: Antwort geht nicht" % [a, nr])
			for i in 200:
				if lauf.is_empty():
					break
				_takt(0.1)
	if not alles_gesehen() or st().get("star", "") == "" or fk.antwort.gemerkt(fk.ich()).size() != alle_ids().size():
		f.append("quatsch: nicht alles gemerkt %s" % [st()])
	leiter_bis = t() + 9.0
	if not leiter_da(welt(LEITER + Vector3(0, 1.0, 0))) or leiter_da(welt(Vector3(0, 1.0, -2.0))) or leiter_da(welt(LEITER + Vector3(0, 6.0, 0))):
		f.append("quatsch: Leiter")
	leiter_bis = -1.0
	tramp_bis = -1.0
	hund = {}
	lauf = {}
	if not war_weg:
		f.append("quatsch: niemand weggezaubert")
	weg = {}
	p.global_position = wo
	main.money = geld
	main.prog = alt
	return f


func posen() -> void:
	if node == null:
		errichten(false)
	var stell := func(a: String, nr: int, ph: String, i := 0):
		main.day_time = 0.42
		fk.antwort.zu()
		lauf = {}
		var q := daten("quatsch")
		q["tag"] = tag()
		q["akt"] = a
		q["aus"] = ["mond", "krumm"]
		_aufbauen(a)
		main._pose(welt(Vector3(-0.3, 0.1, -4.6)), welt(Vector3(0.1, 1.5, 0)), 0.0)
		los_fx(a, nr)
		lauf.i = 9
		lauf.bis = 0.0
		if ph == "frage":
			_fragen()
		elif ph == "kunst":
			_phase("kunst")
			_tun(_fragt(), lauf.z.k)
			_kunst(lauf.z.k)
			await get_tree().create_timer(2.4).timeout
		else:
			_phase("frage")
			folge_fx(i, "Tom", main._my_id() if a != "zauberer" else 99, {})
			await get_tree().create_timer(4.6 if a == "wahrsagerin" else 3.4).timeout
	for e in [["beschwerde", 0, "frage"], ["gericht", 0, "frage"], ["wahrsagerin", 0, "folge"], ["talentshow", 1, "kunst"], ["zauberer", 1, "folge"], ["verkaeufer", 0, "folge"]]:
		main.shot_posen.append(["quatsch_" + e[0], func(): await stell.call(e[0], e[1], e[2])])
	main.shot_posen.append(["quatsch_brett", func():
		lauf = {}
		auf()
		main.overlay_layer.visible = true
		main.overlay.visible = true
		await get_tree().create_timer(1.0).timeout])
	pose("quatsch_dach", Vector3(3.6, 0.2, -5.4), Vector3(0.6, 2.4, 1.0), 0.0, func():
		main.open_overlay("")
		var q := daten("quatsch")
		q["ges"] = alle_ids()
		leiter_bis = t() + 30.0)
