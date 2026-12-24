extends Node
## Wunschbrunnen mit Walzen (ab Zone 8): unter dem Brunnendach drehen sich drei Holz-Walzen mit geschnitzten Bildern.
## Münze rein (sie fliegt und platscht), die Kurbel dreht, die Walzen rattern und bleiben nacheinander stehen, dann kommt der Eimer hoch.
## - Drei gleiche: ein kleiner Schatz (Früchte, Splitter, Goldene Frucht). Zwei gleiche: 1 Frucht. Nichts gleich: etwas Lustiges.
## - Jeder darf WURF_MAX-mal am Tag, der erste Wurf ist frei. Es gibt nie Geld zurück, nur Kleinkram.
## Daten: main.prog.brunnen {wuerfe, drilling [n, letzter Name]}, Tages-Zähler in funktionen.gd

var main: Node
var fk: Node
var headless := DisplayServer.get_name() == "headless"

const AB_ZONE := 8
const PLATZ := AABB(Vector3(-1.7, 0.1, -2.8), Vector3(3.4, 3.7, 4.2))
const RINGE := [31.0, 35.0, 40.0, 46.0, 52.0, 58.0]
const GLB := "spass"
const BILDER := ["banane", "kokos", "melone", "blatt", "axt", "stern"]   # Reihenfolge wie art/spass.py bild(k)
const BILD_NAME := ["Banane", "Kokos", "Melone", "Blatt", "Axt", "Stern"]
const DREI := {"banane": ["banane", 5], "kokos": ["kokos", 4], "melone": ["melone", 4], "blatt": ["samen", 3], "axt": ["splitter", 6], "stern": ["gold", 1]}
const ZWEI := {"banane": ["banane", 1], "kokos": ["kokos", 1], "melone": ["melone", 1], "blatt": ["samen", 1], "axt": ["splitter", 1], "stern": ["melone", 1]}
const WURF_MAX := 5
const PREIS := 2.0
const DREH_S := [1.7, 2.5, 3.4]     # wann welche Walze steht
const ENDE_S := 5.6
const WALZE_H := 2.12
const SPASS := ["Der Eimer bringt einen alten Stiefel hoch. Er riecht nach Frosch.", "Der Brunnen rülpst. Sonst nichts.",
	"Der Brunnenfrosch spuckt dich nass und kichert.", "Im Eimer liegt ein Zettel: \"Nächstes Mal vielleicht!\"", "Blubb. Der Brunnen sagt: \"Danke für die Münze!\""]
const ITEM_MESH := {"banane": ["fruechte", "Banane", 0.7], "kokos": ["fruechte", "Kokos", 0.6], "melone": ["fruechte", "Melone", 0.55], "gold": ["fruechte", "GoldFrucht", 0.6],
	"samen": ["berufe", "Setzling", 0.6], "splitter": ["aexte", "SAxt0", 0.7], "": ["kunden", "M_boot", 0.35]}

var node: Node3D
var walzen: Array = []
var kurbel: Node3D
var eimer: Node3D
var seil: MeshInstance3D
var frosch: Node3D
var frei_ab := 0.0              # Host: Brunnen belegt bis
var dreht := false
var lauf := {}                  # {t, ziel [3], start [3], fest [3], peer, txt, item, n, art}
var letzte := ""                # Ergebnis-Satz fürs Fenster


func offen() -> bool:
	return main.unlocked_zone >= AB_ZONE


func preis(peer: int) -> float:
	return 0.0 if fk.heute_n(peer, "brunnen") == 0 or main.halle.gratis() else fk.preis(PREIS)


## ohne Einsatz (halle.gratis): ein Wunsch am Tag, der kostet nichts
func wuerfe() -> int:
	return 1 if main.halle.gratis() else WURF_MAX


## Ergebnis [Gegenstand, Anzahl, Art] für drei Bilder
func gewinn(w: Array) -> Array:
	if w[0] == w[1] and w[1] == w[2]:
		return DREI[BILDER[w[0]]] + ["drei"]
	for p in [[0, 1], [0, 2], [1, 2]]:
		if w[p[0]] == w[p[1]]:
			return ZWEI[BILDER[w[p[0]]]] + ["zwei"]
	return ["", 0, "nichts"]


## Host: ein Wurf. w nur für den Selbsttest vorgegeben
func wurf(s: int, w := []) -> Array:
	var p := preis(s)
	if not fk.heute_frei(s, "brunnen", wuerfe()):
		main._tell(s, "Der Brunnen ist müde. Nach der Nacht im Camp hört er wieder auf deine Wünsche.")
		return []
	if main.money < p:
		main._tell(s, "Dafür braucht ihr %s Team-Geld." % main.fmt(p))
		return []
	if w.is_empty():
		w = [randi() % 6, randi() % 6, randi() % 6]
	main.money -= p
	fk.heute_plus(s, "brunnen")
	var g := gewinn(w)
	var b: Dictionary = main.prog.get("brunnen", {"wuerfe": 0, "drilling": [0, ""]})
	b.wuerfe = int(b.wuerfe) + 1
	if g[2] == "drei":
		b.drilling = [int(b.drilling[0]) + 1, main._pname(s)]
	main.prog["brunnen"] = b
	return [w, g]


@rpc("any_peer", "call_local", "reliable")
func req_wurf() -> void:
	if not multiplayer.is_server() or not offen():
		return
	var s: int = main._sender()
	var jetzt := Time.get_ticks_msec() / 1000.0
	if jetzt < frei_ab or not fk.steht_bei(s, node, 6.0):
		return
	var e := wurf(s)
	if e.is_empty():
		return
	frei_ab = jetzt + ENDE_S + 0.4
	main._send_team(0, "")
	var g: Array = e[1]
	var spass := randi() % SPASS.size()
	wurf_fx.rpc(s, PackedByteArray(e[0]), g[0], int(g[1]), g[2], spass)
	await get_tree().create_timer(ENDE_S - 0.6).timeout
	if g[0] != "" and main.in_game and main._player(s):
		main._give(s, g[0], int(g[1]))


@rpc("authority", "call_local", "reliable")
func wurf_fx(peer: int, w: PackedByteArray, item: String, n: int, art: String, spass: int) -> void:
	letzte = ""
	if headless or node == null or w.size() != 3:
		return
	var txt: String = SPASS[clampi(spass, 0, SPASS.size() - 1)]
	if art == "drei":
		txt = "DREIMAL %s! %d × %s für %s." % [BILD_NAME[w[0]].to_upper(), n, main.sache(item, n), main._pname(peer)]
	elif art == "zwei":
		txt = "Zwei gleiche: 1 × %s aus dem Eimer." % main.ITEMS[item].name
	if main.PLATTFORM.harmlos() and item != "":
		txt = "Der Eimer bringt %d × %s für %s." % [n, main.sache(item, n), main._pname(peer)]
	var start := []
	var ziel := []
	for i in 3:
		start.append(fposmod((walzen[i] as Node3D).rotation.x, TAU))
		var z := winkel(w[i])
		ziel.append(z + TAU * (5.0 + i * 2.0))
	lauf = {"t": -0.7, "start": start, "ziel": ziel, "fest": [false, false, false], "peer": peer, "txt": txt, "item": item, "art": art, "eimer": false}
	dreht = true
	if not main.PLATTFORM.harmlos():
		_muenze(peer)
	main.overlay_auffrischen()


## Drehung, bei der Bild k vorn (Richtung -Z) steht
func winkel(k: int) -> float:
	return -k * PI / 3.0


func _muenze(peer: int) -> void:
	var p = main._player(peer)
	var von: Vector3 = p.global_position + Vector3(0, 1.5, 0) if p else node.global_transform * Vector3(0, 1.5, -2.5)
	var nach: Vector3 = node.global_transform * Vector3(0, 0.6, -0.35)
	var m: MeshInstance3D = fk.teil(main, "welt6", "Muenze", von, 0.0, 1.4)
	main.play_sfx("pling", von, -8.0)
	var tw := m.create_tween()
	tw.tween_method(func(t: float):
		m.global_position = von.lerp(nach, t) + Vector3(0, sin(t * PI) * 1.0, 0)
		m.rotation = Vector3(t * 14.0, t * 5.0, 0), 0.0, 1.0, 0.7)
	tw.tween_callback(func():
		main.play_sfx("platsch", nach, -4.0, 1.3)
		main.chips(nach, Color(0.5, 0.8, 1.0), 12)
		m.queue_free())


# ---------------------------------------------------------------- Bauen, Bewegung

func bauen() -> void:
	node = Node3D.new()
	node.name = "Wunschbrunnen"
	main.add_child(node)
	fk.teil(node, "spassviertel", "Brunnen", Vector3.ZERO)
	for i in 3:
		var w: MeshInstance3D = fk.teil(node, GLB, "Walze", Vector3(-0.58 + i * 0.58, WALZE_H, 0))
		w.rotation.x = winkel([0, 4, 5][i])
		w.visible = not main.PLATTFORM.harmlos()   # dort dreht nur die Kurbel, und der Eimer kommt hoch
		walzen.append(w)
	kurbel = fk.teil(node, GLB, "BrunnenKurbel", Vector3(1.2, WALZE_H, 0))
	eimer = fk.teil(node, GLB, "Eimer", Vector3(0, 0.3, 0))
	seil = fk.kiste(node, Vector3(0.03, 1.0, 0.03), Vector3(0, 1.3, 0), Color(0.78, 0.65, 0.42))
	frosch = fk.teil(node, "zonen", "UferFrosch", Vector3(0.72, 0.91, -0.72), -0.5, 1.0)
	fk.schild(node, "WUNSCHBRUNNEN", Vector3(0, 2.62, -0.59), 30, Color(0.3, 0.18, 0.08))
	fk.kollision(node, [[Vector3(2.3, 0.95, 2.3), Vector3(0, 0.47, 0)], [Vector3(0.25, 3.0, 0.3), Vector3(-1.06, 1.5, 0)], [Vector3(0.25, 3.0, 0.3), Vector3(1.06, 1.5, 0)]])
	_eimer(0.0)
	fk.verstecken(self)


## Eimer: h 0 = unten im Wasser, 1 = oben am Rand
func _eimer(h: float) -> void:
	eimer.position.y = 0.3 + h * 0.72
	var oben := WALZE_H - 0.36
	var unten: float = eimer.position.y + 0.55
	seil.position.y = (oben + unten) * 0.5
	seil.scale.y = maxf(0.02, oben - unten)


func _process(delta: float) -> void:
	if node == null or not main.in_game:
		return
	fk.setzen(self, 15.9)
	if headless or not node.visible:
		return
	if dreht:
		_drehen(delta)
		return
	if not fk.nah(node, 40.0):
		return
	var t := Time.get_ticks_msec() * 0.001
	frosch.scale = Vector3(1, 1.0 + 0.06 * sin(t * 2.6), 1)
	_eimer(0.03 + 0.03 * sin(t * 1.2))


func _drehen(delta: float) -> void:
	var vor: float = lauf.t
	lauf.t += delta
	var t: float = lauf.t
	if t < 0.0:
		return
	kurbel.rotation.x = -minf(t, DREH_S[2]) * 9.0
	for i in 3:
		var k := clampf(t / DREH_S[i], 0.0, 1.0)
		var weich := 1.0 - pow(1.0 - k, 2.2)
		var w: Node3D = walzen[i]
		var alt := int(w.rotation.x / (PI / 3.0))
		w.rotation.x = lerpf(lauf.start[i], lauf.ziel[i], weich)
		if k < 1.0 and int(w.rotation.x / (PI / 3.0)) != alt and i == (0 if t < DREH_S[0] else (1 if t < DREH_S[1] else 2)):
			main.play_sfx("kette", w.global_position, -13.0, 1.0)
		if k >= 1.0 and not lauf.fest[i]:
			lauf.fest[i] = true
			main.play_sfx("holzblock", w.global_position, -2.0, 0.9 + i * 0.12)
			main.chips(w.global_position + Vector3(0, -0.3, 0), Color(0.8, 0.6, 0.35), 4)
	var h := smoothstep(DREH_S[2] + 0.2, DREH_S[2] + 1.1, t) * (1.0 - smoothstep(ENDE_S - 0.5, ENDE_S, t))
	_eimer(h)
	if vor < DREH_S[2] + 1.1 and t >= DREH_S[2] + 1.1:
		_zeigen()
	if t >= ENDE_S:
		dreht = false
		main.overlay_auffrischen()


func _zeigen() -> void:
	var oben: Vector3 = eimer.global_position + Vector3(0, 0.45, 0)
	var p = main._player(lauf.peer)
	letzte = lauf.txt
	if lauf.peer == main._my_id():
		main.notify_local("Wunschbrunnen: " + lauf.txt)
	main.overlay_auffrischen()
	main.play_sfx("platsch", oben, -8.0, 1.1)
	if lauf.item == "" and p:  # nichts gewonnen: Frosch spuckt Wasser
		main.play_sfx("quak", frosch.global_position, 0.0)
		main.play_sfx("spritz", frosch.global_position, -4.0)
		var ziel: Vector3 = p.global_position + Vector3(0, 1.5, 0)
		for i in 7:
			var tr: MeshInstance3D = fk.kiste(main, Vector3.ONE * 0.08, frosch.global_position, Color(0.4, 0.7, 1.0))
			var tw := tr.create_tween()
			var von: Vector3 = frosch.global_position + Vector3(0, 0.25, 0)
			tw.tween_interval(i * 0.05)
			tw.tween_method(func(t: float): tr.global_position = von.lerp(ziel, t) + Vector3(0, sin(t * PI) * 0.6, 0), 0.0, 1.0, 0.45)
			tw.tween_callback(func():
				main.chips(tr.global_position, Color(0.5, 0.8, 1.0), 3)
				tr.queue_free())
	var im: Array = ITEM_MESH.get(lauf.item, ITEM_MESH[""])
	var it: MeshInstance3D = fk.teil(main, im[0], im[1], oben, 0.0, im[2])
	var nach: Vector3 = p.global_position + Vector3(0, 1.1, 0) if p and lauf.item != "" else node.global_transform * Vector3(-1.9, 0.0, -1.2)
	var tw2 := it.create_tween()
	tw2.tween_property(it, "global_position", oben + Vector3(0, 0.35, 0), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw2.parallel().tween_property(it, "rotation:y", 5.0, 0.8)
	var ab := oben + Vector3(0, 0.35, 0)
	tw2.tween_method(func(t: float): it.global_position = ab.lerp(nach, t) + Vector3(0, sin(t * PI) * 0.7, 0), 0.0, 1.0, 0.5)
	tw2.tween_property(it, "scale", Vector3.ONE * 0.02, 0.2)
	tw2.tween_callback(it.queue_free)
	if lauf.art == "drei":
		main.confetti_at(node.global_position + Vector3(0, 3.2, 0))
		main.play_sfx("fanfare", oben, -2.0)
		if p:
			p.cheer()
	elif lauf.art == "zwei":
		main.play_sfx("pling", oben, -3.0)


# ---------------------------------------------------------------- Ziel, Fenster

func target(_pos: Vector3) -> Array:
	if node and node.visible and (fk.schaut(node.global_transform * Vector3(0, 0.8, 0), 4.2, 0.85) or fk.schaut(node.global_transform * Vector3(0, WALZE_H, 0), 4.2, 0.88)):
		return ["brunnen"]
	return []


func prompt(_t: Array) -> String:
	if not offen():
		return "Wunschbrunnen: ab Zone %d" % AB_ZONE
	return "[E] Wunschbrunnen%s" % (": heute ein Wurf frei!" if fk.heute_n(main._my_id(), "brunnen") == 0 else "")


func use(_t: Array) -> void:
	if offen():
		fk.oeffnen(self)


func fill() -> void:
	var g: Node = main.guistil
	var body: VBoxContainer = main.overlay_body
	var me: int = main._my_id()
	main.overlay_title.text = "WUNSCHBRUNNEN"
	var rest: int = maxi(0, wuerfe() - fk.heute_n(me, "brunnen"))
	var p := preis(me)
	var kn := []
	if rest > 0:
		kn = [["Es dreht sich ..." if dreht else "Münze werfen", not dreht, func(): req_wurf.rpc_id(1)] + ([p] if p > 0.0 else [])]
	g.kachel(body, "x_lichtung", Color(0.5, 0.75, 1.0), letzte if letzte != "" else ("Der erste Wurf ist frei!" if p <= 0.0 else "Noch ein Wunsch?"), "Noch %d Würfe heute." % rest if rest > 0 else "Nach der Nacht im Camp darfst du wieder werfen.", kn, "card_max" if letzte != "" else "card", -1, true)
	if main.PLATTFORM.harmlos():
		g.hinweis(body, "Sag dem Brunnen einmal am Tag deinen Wunsch. Der Eimer bringt Früchte, Samen oder etwas ganz anderes.")
		return
	g.leiste(body, "Dreimal das gleiche Bild")
	var ra: GridContainer = g.raster(body)
	for i in BILDER.size():
		var d: Array = DREI[BILDER[i]]
		g.kachel(ra, "item_" + str(d[0]) if main.icon_tex("item_" + str(d[0])) else "st_gbaum", main.guistil.GOLD, "3 x %s" % BILD_NAME[i], "Du bekommst [b]%d x %s[/b]" % [d[1], main.sache(d[0], int(d[1]))], [])
	var br: Dictionary = main.prog.get("brunnen", {})
	g.hinweis(body, "Zwei gleiche Bilder: 1 Stück davon. Kein gleiches: der Frosch lacht." + ("\nDrillinge bisher: %d, zuletzt %s." % [int(br.drilling[0]), br.drilling[1]] if int(br.get("drilling", [0, ""])[0]) > 0 else ""))


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var harm: bool = main.halle.harm
	main.halle.harm = false   # hier gelten die Regeln mit Einsatz
	var alt_b = main.prog.get("brunnen")
	var alt_l = main.prog.get("tag_limit")
	var geld: float = main.money
	main.prog.erase("tag_limit")
	main.prog.erase("brunnen")
	print("MP brunnen.gd:322 ", main.money)
	main.money = fk.preis(100.0)
	var m0: float = main.money
	var a := wurf(1, [0, 0, 0])
	if a.is_empty() or a[1] != ["banane", 5, "drei"] or main.money != m0:
		f.append("brunnen gratis %s" % str(a))
	var b := wurf(1, [5, 1, 5])
	if b.is_empty() or b[1][2] != "zwei" or absf(main.money - (m0 - fk.preis(PREIS))) > 0.01:
		f.append("brunnen zwei %s" % str(b))
	if gewinn([0, 1, 2])[2] != "nichts":
		f.append("brunnen nichts")
	for i in WURF_MAX - 2:
		wurf(1)
	if not wurf(1).is_empty() or fk.heute_n(1, "brunnen") != WURF_MAX or main.money > m0:
		f.append("brunnen grenze")
	for k in 6:  # Bild k zeigt bei winkel(k) nach vorn (-Z): Modell-Richtung von Bild k ist (0, sin, -cos) von k*60 Grad
		var r := Basis(Vector3.RIGHT, winkel(k)) * Vector3(0, sin(k * PI / 3.0), -cos(k * PI / 3.0))
		if r.distance_to(Vector3(0, 0, -1)) > 0.01:
			f.append("brunnen winkel %d %s" % [k, str(r)])
	print("MP brunnen.gd:340 ", main.money)
	main.money = geld
	for z in [["brunnen", alt_b], ["tag_limit", alt_l]]:
		if z[1] == null:
			main.prog.erase(z[0])
		else:
			main.prog[z[0]] = z[1]
	main.halle.harm = harm
	return f


func innen_check() -> Array:
	return []


func posen() -> void:
	var ma = main
	var n: Node3D = node
	ma.shot_posen.append(["brunnen", func():
		ma.day_time = 0.5
		ma._pose(n.global_transform * Vector3(1.2, 0.3, -4.6), n.global_transform * Vector3(0, 1.7, 0), 0.06)])
	ma.shot_posen.append(["brunnen_dreht", func():
		ma._pose(n.global_transform * Vector3(0.0, 0.6, -2.7), n.global_transform * Vector3(0, 1.9, 0), 0.02)
		wurf_fx(1, PackedByteArray([5, 5, 5]), "gold", 1, "drei", 0)
		await get_tree().create_timer(0.9).timeout])
	ma.shot_posen.append(["brunnen_ende", func():
		await get_tree().create_timer(2.6).timeout])
	ma.shot_posen.append(["brunnen_fenster", func():
		await get_tree().create_timer(2.0).timeout
		fk.zeig_fenster(self)])
