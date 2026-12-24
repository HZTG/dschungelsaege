extends "res://ort7.gd"
## Gäste-Hütte (ab Zone 2, südlich an der Hauptstraße): der Gast vom Lagerfeuer (campleute.gd GAESTE) bleibt über Nacht.
## Spät am Abend steht er vom Stamm auf, läuft zur Hütte und legt sich hin: Licht im Fenster, die Mütze auf dem Dach atmet, er schnarcht
## leise und kleine Z fliegen aus dem Ofenrohr. [E] anklopfen: er schaut kurz heraus. Morgens streckt er sich, sagt Tschüss und geht zum Südtor.
## An manchen Morgen liegt ein Säckchen auf der Stufe: ein Stück von dem, was er sonst am Feuer verschenkt. Wer es zuerst nimmt, hat es.
## Wo der Gast gerade ist, hängt nur an der Tageszeit (lage()): alle Rechner und Nachzügler sehen dasselbe. Modelle: art/gasthuette.py
## Daten: main.prog.gastgruss = Nummer der Nacht, deren Säckchen schon weg ist

const G := "gasthuette"
const LOS := 0.86            # Tageszeit: er steht vom Feuer auf
const RAUS := 0.252          # er kommt morgens heraus
const TEMPO := 1.35
const STRECKT_S := 7.0
const TUER_S := 1.1          # so lange vor ihm geht die Tür auf und nach ihm wieder zu
const DA_BIS := 0.5          # so lange liegt das Säckchen da
const SCHNARCH_S := 3.4
const SCHAUT_S := 5.0
const OFENROHR := Vector3(-1.344, 4.75, 0.9)
const TUER := Vector3(0, 1.3, -1.8)
const STUFE := Vector3(0.3, 0.18, -2.42)
const DRIN := Vector3(0, 0, -0.75)
const DAVOR := Vector3(0, 0, -3.9)
const HOCH := 1.8            # so hoch ist die Tür: wer größer ist, zieht den Kopf ein
## Vom Stamm um das Feuer herum auf die Südstraße
const HIN := [Vector3(-3.7, 0, 271.2), Vector3(-2.6, 0, 272.4), Vector3(-0.4, 0, 273.6), Vector3(0.3, 0, 277.0), Vector3(-0.8, 0, 300.0), Vector3(-0.4, 0, 327.0), Vector3(0.8, 0, 330.6)]
const WEG := [Vector3(0.8, 0, 332.4), Vector3(0.0, 0, 336.0), Vector3(0.0, 0, 350.0)]
const AUSBAU := {5: "GastExtra1", 9: "GastExtra2"}  # ab Zone: Blumen, dann Bänkchen und Wimpel
const GUTE_NACHT := "Gute Nacht! Weckt mich nicht vor dem Frühstück."
const LEER := "Keiner da. Nur das Kissen schnarcht noch ein bisschen."
const KLOPF := ["Besetzt! Ich träume gerade von Suppe.", "Herein! Nein, halt, ich hab nur Socken an.", "Wer da? Bist du ein Traum?", "Fünf Minuten noch, Mama.", "Ich schlafe! Das hörst du doch am Schnarchen."]
## je Gast (Reihenfolge wie campleute.GAESTE): [beim Anklopfen, morgens]
const EIGEN := [
	["Alle Mann an Deck! Ach so. Gute Nacht.", "Tschüss! Das Bett hat gar nicht geschaukelt. Komisch."],
	["Die Küche ist zu. Nimm dir einen Stiefel.", "Tschüss! Ich habe das Kissen fast aufgegessen."],
	["Leise! Sonst kommt eine Lawine.", "So gut habe ich noch nie geschlafen. Tschüss!"],
	["Pst! Ich war gerade bei Schaf 4013.", "Tschüss! Zwei Käfer wohnen jetzt bei euch."],
	["Um diese Zeit? Hast du wenigstens eine Mütze auf?", "Tschüss, ihr Lieben! Und Zähne putzen!"],
]

var haus: Node3D
var muetze: Node3D
var tuer: Node3D
var licht: Node3D
var lampe: OmniLight3D
var gruss: Node3D
var extra := {}              # Zone -> Knoten
var zs: Array = []
var gast := {}               # {i, n, rumpf, kopf, arm_l, arm_r, bein_l, bein_r, blase, klein}
var klopf_t := 0.0           # so lange schaut er noch heraus
var klopf_nr := 0
var klopf_ms := 0
var tuer_blase: Label3D
var leer_t := 0.0
var auf_k := 0.0             # Tür 0 zu, 1 offen
var schnarch := -1
var hin: Array = []          # Weg vom Feuer bis ins Bett, raus: der vom Morgen
var raus: Array = []


func _init() -> void:
	ab = 2
	titel = "Gäste-Hütte"
	neu_text = "Der Gast vom Lagerfeuer bleibt jetzt über Nacht."
	icon = "ein_bett"
	PLATZ = AABB(Vector3(-2.4, 0.1, -3.5), Vector3(4.8, 4.6, 5.9))


func _ort() -> void:
	haus = fk.teil(node, G, "GastHuette", Vector3.ZERO)
	muetze = fk.teil(node, G, "GastMuetze", Vector3(0, 2.364, 0))
	tuer = fk.teil(node, G, "GastTuer", Vector3(-0.504, 0, -1.752))
	licht = fk.teil(node, G, "GastLicht", Vector3.ZERO)
	gruss = Node3D.new()  # eigener Knoten: der Umriss beim Ansehen liegt nur um das Säckchen
	gruss.position = STUFE
	node.add_child(gruss)
	fk.teil(gruss, G, "GastGruss", Vector3.ZERO).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for z in AUSBAU:
		extra[z] = fk.teil(node, G, AUSBAU[z], Vector3.ZERO)
		extra[z].visible = false
		extra[z].set_meta("umriss", true)  # beim Anklopfen leuchtet die Tür, nicht die Blumen
	for i in 3:
		zs.append(fk.teil(node, G, "GastZ", OFENROHR))
		zs[i].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	licht.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lampe = OmniLight3D.new()
	lampe.light_color = Color(1, 0.76, 0.45)
	lampe.omni_range = 6.0
	lampe.position = Vector3(0.9, 1.75, -2.6)
	lampe.distance_fade_enabled = true
	lampe.distance_fade_begin = 30.0
	node.add_child(lampe)
	tuer_blase = fk.blase(node, 2.9)
	tuer_blase.position.z = -1.9
	fk.kollision(node, [[Vector3(3.7, 2.4, 2.1), Vector3(0, 1.2, 0)], [Vector3(2.1, 2.4, 3.7), Vector3(0, 1.2, 0)], [Vector3(3.0, 2.4, 3.0), Vector3(0, 1.2, 0)], [Vector3(1.0, 0.18, 0.8), Vector3(0, 0.09, -2.3)]])


# ---------------------------------------------------------------- Wo ist der Gast?

## Hat die Hütte den Gast? Dann sitzt er nicht mehr am Feuer (campleute.gd)
func unterwegs() -> bool:
	return node != null and lage(main.day_time)[0] != ""


func _wege() -> void:
	if hin.is_empty():
		var hier := Transform3D(Basis(Vector3.UP, node.rotation.y), node.position)  # frisch gebaut wächst sie noch, darum ohne Größe
		hin = [main._flat(fk.campleute.gast_n.global_position)] + HIN + [hier * DAVOR, hier * DRIN]
		raus = [hier * DAVOR] + WEG


static func laenge(w: Array) -> float:
	var l := 0.0
	for k in range(1, w.size()):
		l += w[k].distance_to(w[k - 1])
	return l


## [Punkt, Richtung] nach l Metern
static func punkt(w: Array, l: float) -> Array:
	for k in range(1, w.size()):
		var d: float = w[k].distance_to(w[k - 1])
		if l <= d or k == w.size() - 1:
			return [w[k - 1].lerp(w[k], clampf(l / d, 0.0, 1.0)), (w[k] - w[k - 1]).normalized()]
		l -= d
	return [w[0], Vector3.FORWARD]


## [Abschnitt "" | hin | schlaeft | streckt | geht, Sekunden im Abschnitt, Sekunden bis zum Ende]
func lage(dz: float) -> Array:
	_wege()
	var tag_s: float = main.DAY_SECONDS
	if dz >= LOS:
		var s := (dz - LOS) * tag_s
		var l := laenge(hin) / TEMPO
		return ["hin", s, l - s] if s < l else ["schlaeft", s - l, INF]
	var m := (dz - RAUS) * tag_s
	if m < 0.0:
		return ["schlaeft", INF, -m]
	if m < STRECKT_S:
		return ["streckt", m, STRECKT_S - m]
	var g := laenge(raus) / TEMPO
	return ["geht", m - STRECKT_S, g - (m - STRECKT_S)] if m - STRECKT_S < g else ["", 0.0, 0.0]


## An zwei von fünf Morgen liegt etwas auf der Stufe
static func schenkt(nacht: int) -> bool:
	return posmod(nacht * 7, 5) < 2


func gruss_da() -> bool:
	var dz: float = main.day_time
	var n: int = fk.campleute.nacht()
	return node != null and dz > RAUS and dz < DA_BIS and schenkt(n) and int(main.prog.get("gastgruss", -1)) != n and lage(dz)[0] in ["geht", ""]


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_klopf() -> void:
	if not multiplayer.is_server() or not da(main._sender(), 7.0) or Time.get_ticks_msec() - klopf_ms < 1200:
		return
	klopf_ms = Time.get_ticks_msec()
	klopf_fx.rpc(randi() % (KLOPF.size() + 2))


@rpc("authority", "call_local", "reliable")
func klopf_fx(nr: int) -> void:
	if node == null or headless:
		return
	main.play_sfx("klopf", welt(TUER), 0.0, 1.0)
	if lage(main.day_time)[0] == "schlaeft":
		klopf_nr = nr
		klopf_t = SCHAUT_S
	else:
		tuer_blase.text = LEER
		leer_t = 3.5


@rpc("any_peer", "call_local", "reliable")
func req_gruss() -> void:
	if multiplayer.is_server() and da(main._sender(), 7.0):
		nehmen(main._sender())


func nehmen(s: int) -> bool:
	if not gruss_da():
		return false
	main.prog["gastgruss"] = fk.campleute.nacht()
	var g: Array = fk.campleute.GAESTE[fk.campleute.gast_nr()]
	main._give(s, g[3], 1)
	main.sync_prog.rpc(main.prog)
	main._send_team(0, "%s hat etwas auf der Stufe liegen lassen: 1 x %s. Danke fürs Bett!" % [g[1], main.ITEMS[g[3]].name])
	return true


# ---------------------------------------------------------------- Bewegung

func _takt(delta: float) -> void:
	if headless or main.local_player == null:
		return
	klopf_t = maxf(0.0, klopf_t - delta)
	leer_t = maxf(0.0, leer_t - delta)
	tuer_blase.visible = leer_t > 0.0
	var zone := maxi(int(main.unlocked_zone), int(main.prog.get("orte7", 1)))
	for z in extra:
		extra[z].visible = zone >= z or fk.orte_alle
	var l := lage(main.day_time)
	var schlaeft: bool = l[0] == "schlaeft"
	var s: float = l[1]
	licht.visible = schlaeft or l[0] == "streckt" or l[0] == "hin" and l[2] < TUER_S * 2.0
	lampe.visible = licht.visible
	gruss.visible = gruss_da()
	var offen_soll: bool = klopf_t > 0.4 or l[0] == "hin" and l[2] < 3.6 or schlaeft and s < TUER_S or schlaeft and l[2] < TUER_S or l[0] == "streckt" and s < STRECKT_S - 1.0
	if offen_soll != (auf_k > 0.5) and absf(auf_k - roundf(auf_k)) < 0.01:
		main.play_sfx("tuer", welt(TUER), -8.0, 1.25)
	auf_k = move_toward(auf_k, 1.0 if offen_soll else 0.0, delta * 2.2)
	tuer.rotation.y = smoothstep(0.0, 1.0, auf_k) * 1.9
	_gast(l)
	var ruhig := schlaeft and klopf_t <= 0.0 and s > 3.0
	var ph := fmod(t(), SCHNARCH_S) / SCHNARCH_S
	muetze.scale = Vector3.ONE * (1.0 + (0.018 * sin(ph * TAU) if ruhig else 0.0))
	for i in zs.size():
		var k := fposmod(ph - i / 3.0, 1.0)
		var z: Node3D = zs[i]
		z.visible = ruhig
		if ruhig:
			z.position = OFENROHR + Vector3(sin(k * 5.0 + i) * 0.22 - 0.5 * k, k * 2.6, 0.0)
			z.scale = Vector3.ONE * (0.5 + 1.7 * k) * smoothstep(1.0, 0.85, k)
			var hin_zu: Vector3 = main.local_player.global_position - z.global_position
			z.global_rotation = Vector3(0, atan2(-hin_zu.x, -hin_zu.z), sin(k * 6.0) * 0.18)
	var nr := int(t() / SCHNARCH_S)
	if ruhig and nr != schnarch and fk.nah(node, 22.0):
		main.play_sfx("gast_schnarch", welt(Vector3(0, 1.4, 0)), -9.0, [1.1, 0.8, 1.2, 0.95, 1.3][fk.campleute.gast_nr()])
	schnarch = nr


func _gast(l: Array) -> void:
	var nr: int = fk.campleute.gast_nr()
	var zu_sehen: bool = l[0] != "" and (l[0] != "schlaeft" or klopf_t > 0.0 or l[1] < 0.6)
	if not gast.is_empty() and (gast.i != nr or l[0] == ""):
		gast.n.queue_free()
		gast = {}
	if not zu_sehen:
		if not gast.is_empty():
			gast.n.visible = false
			gast.blase.visible = false
		return
	if gast.is_empty():
		_gast_bauen(nr)
	var n: Node3D = gast.n
	var p := welt(DRIN)
	var ri: Vector3 = (welt(DAVOR) - p).normalized()
	var lauf := 0.0
	var arme := Vector2.ZERO
	var text := ""
	match l[0]:
		"hin":
			var e := punkt(hin, l[1] * TEMPO)
			p = e[0]
			ri = e[1]
			lauf = 1.0
			if l[2] < 6.0:
				text = GUTE_NACHT
		"schlaeft":
			if klopf_t > 0.0:
				p = welt(Vector3(0, 0, -1.25))
				text = KLOPF[klopf_nr] if klopf_nr < KLOPF.size() else EIGEN[nr][0]
				arme.x = 2.6 + sin(t() * 9.0) * 0.25  # er reibt sich die Augen oder winkt
		"streckt":
			var s: float = l[1]
			var weit := clampf(s * TEMPO / DRIN.distance_to(DAVOR), 0.0, 1.0)
			p = p.lerp(welt(DAVOR), weit)
			lauf = float(weit < 1.0)
			var st := smoothstep(2.4, 3.0, s) * smoothstep(5.0, 4.4, s)
			arme = Vector2(2.95, 2.95) * st
			if s > 4.6:
				arme.x = 2.6 + sin(t() * 8.0) * 0.35
				text = EIGEN[nr][1]
		"geht":
			var e := punkt(raus, l[1] * TEMPO)
			p = e[0]
			ri = e[1]
			lauf = 1.0
			if l[1] < 3.0:
				text = EIGEN[nr][1]
				arme.x = 2.6 + sin(t() * 8.0) * 0.35
	var lo: Vector3 = node.global_transform.affine_inverse() * p
	var vor := -lo.z if absf(lo.x) < 1.0 else 9.0
	var klein: float = lerpf(gast.klein, 1.0, smoothstep(2.0, 2.9, vor))
	p.y = 0.288 if vor < 1.75 else 0.18 if vor < 2.9 else 0.096 if vor < 3.4 else 0.0
	n.visible = main._flat(main.local_player.global_position).distance_to(main._flat(p)) < 90.0
	if not n.visible:
		return
	if l[0] == "hin" and l[1] < 0.7:  # er hüpft vom Stamm
		p.y += 0.45 * (1.0 - l[1] / 0.7)
	if l[0] == "geht":
		klein *= smoothstep(0.0, 0.7, l[2])
	n.global_position = Vector3(p.x, lerpf(n.global_position.y, p.y, 0.3), p.z)
	n.rotation.y = lerp_angle(n.rotation.y, atan2(-ri.x, -ri.z), 0.15)
	n.scale = Vector3.ONE * maxf(klein, 0.01)
	var g: float = l[1] * 6.4
	gast.bein_l.rotation.x = sin(g) * 0.5 * lauf
	gast.bein_r.rotation.x = -sin(g) * 0.5 * lauf
	gast.arm_l.rotation.x = arme.y if arme.y > 0.0 else -sin(g) * 0.4 * lauf
	gast.arm_r.rotation.x = arme.x if arme.x > 0.0 else sin(g) * 0.4 * lauf
	gast.kopf.rotation = Vector3(0.25 * minf(arme.y, 1.0), 0, sin(t() * 1.3) * 0.05)
	gast.blase.visible = text != ""
	if text != "":
		gast.blase.text = text


func _gast_bauen(i: int) -> void:
	var n := Node3D.new()
	n.name = "NachtGast"
	n.set_meta("darf_rein", true)
	main.add_child(n)
	var m: String = fk.campleute.GAESTE[i][0]
	gast = {"i": i, "n": n}
	var oben := 0.0
	for e in [["rumpf", "Rumpf"], ["kopf", "Kopf"], ["arm_l", "ArmL"], ["arm_r", "ArmR"], ["bein_l", "BeinL"], ["bein_r", "BeinR"]]:
		var ort: Vector3 = main.glb_pos("res://models/%s.glb" % G, m + e[1])
		gast[e[0]] = fk.teil(n, G, m + e[1], ort)
		oben = maxf(oben, ort.y + gast[e[0]].mesh.get_aabb().end.y)
	gast["klein"] = minf(1.0, HOCH / oben)
	gast["blase"] = fk.blase(n, oben + 0.45)
	n.global_position = welt(DRIN)
	if lage(main.day_time)[0] == "hin":
		n.global_position = hin[0]


# ---------------------------------------------------------------- [E]

func target(_pos: Vector3) -> Array:
	if node == null or not fk.nah(node, 9.0):
		return []
	if gruss_da() and fk.schaut(welt(STUFE + Vector3(0, 0.15, 0)), 3.4, 0.86):
		return ["gruss"]
	return ["klopf"] if fk.schaut(welt(TUER), 4.2, 0.84) and not lage(main.day_time)[0] in ["streckt", "hin"] else []


func prompt(w: Array) -> String:
	return "[E] Säckchen aufheben" if w[0] == "gruss" else "[E] Anklopfen"


func use(w: Array) -> void:
	if w[0] == "gruss":
		req_gruss.rpc_id(1)
	else:
		req_klopf.rpc_id(1)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt := [main.day_time, main.prog.get("gastgruss"), main.inv.get(1, {}).duplicate(), main.prog.get("klima")]
	_wege()
	for w in [hin, raus]:  # frei von Gebäuden und Dingen, außer Stamm und eigener Hütte
		for k in int(laenge(w) / 0.25):
			var p: Vector3 = punkt(w, k * 0.25)[0]
			var fl: String = main.lplan.flaeche(p, "", 0.2)
			if not fl in ["", "GastPlatz", "GastHuette"]:
				f.append("gasthuette Weg durch %s bei %s" % [fl, p])
				break
	var folge := []
	for k in range(0, 720):  # ein Tag ab Mittag: jeder Abschnitt genau einmal
		var a: String = lage(fposmod(0.5 + k / 720.0, 1.0))[0]
		if folge.is_empty() or folge[-1] != a:
			folge.append(a)
	if folge != ["", "hin", "schlaeft", "streckt", "geht", ""]:
		f.append("gasthuette Ablauf %s" % str(folge))
	main.day_time = 0.4
	main.prog.erase("gastgruss")
	for tg in 10:
		main.prog["klima"] = {"tage": tg}
		var soll := schenkt(fk.campleute.nacht())
		if nehmen(1) != soll or nehmen(1):
			f.append("gasthuette Säckchen Tag %d" % tg)
	main.day_time = 0.9
	if gruss_da() or EIGEN.size() != fk.campleute.GAESTE.size():
		f.append("gasthuette nachts ein Säckchen")
	main.day_time = alt[0]
	main.inv[1] = alt[2]
	for e in [["gastgruss", alt[1]], ["klima", alt[3]]]:
		if e[1] == null:
			main.prog.erase(e[0])
		else:
			main.prog[e[0]] = e[1]
	hin = []  # der Ort wird nach der Prüfung wieder abgebaut
	return f


func posen() -> void:
	fk.orte_alle = true  # alle Ausbauten stehen schon
	main.meld.set_process(false)  # keine Meldung vor dem Bild
	main.meld.karte.visible = false
	var um := func(dz: float, tg := 3): main.day_time = dz; main.prog["klima"] = {"tage": tg}; main.prog.erase("gastgruss")
	var bett := LOS + (laenge(hin if not hin.is_empty() else [Vector3.ZERO, Vector3(0, 0, 68)]) / TEMPO) / 720.0
	pose("gast_tag", Vector3(2.6, 0.7, -8.0), Vector3(0, 1.9, 0), 0.0, um.bind(0.42))
	pose("gast_feuer", Vector3(6.0, 1.2, -12.0), Vector3(0, 1.5, 0), 0.0, um.bind(LOS + 6.0 / 720.0))
	main.shot_posen[-1][1] = func():
		um.call(LOS + 5.0 / 720.0)
		main._pose(Vector3(5.0, 1.2, 281.0), Vector3(-0.5, 1.0, 274.0), 0.0)
	pose("gast_weg", Vector3(5.0, 0.6, -9.0), Vector3(-1, 1.4, -3.4), 0.0, um.bind(bett - 5.5 / 720.0))
	pose("gast_nacht", Vector3(2.8, 0.8, -8.6), Vector3(0, 2.6, 0), 0.0, um.bind(0.97))
	pose("gast_klopft", Vector3(0.7, 0.4, -5.6), Vector3(0, 1.3, -1.4), 0.0, func():
		um.call(0.97, 2)  # Koch Kuno, der Größte
		klopf_fx(5))
	pose("gast_streckt", Vector3(2.4, 0.5, -7.6), Vector3(0, 1.3, -2.8), 0.0, um.bind(RAUS + 2.4 / 720.0))
	pose("gast_gruss", Vector3(1.0, 0.3, -5.0), Vector3(0.2, 0.7, -2.0), -0.15, um.bind(0.4))
	pose("gast_hinten", Vector3(-7.0, 1.2, 4.5), Vector3(0, 1.9, 0), 0.0, um.bind(0.42))
