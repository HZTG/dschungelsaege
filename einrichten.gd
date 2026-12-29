extends "res://zielmodul.gd"
## Update 182 Haus frei einrichten: ab der Hütte darf jeder seine Möbel nehmen, drehen, hinstellen und in die Möbelkiste räumen.
## Angeschaut und [E]: das Möbel hängt als grüner oder roter Schatten vor dir. [E] oder Klick stellt hin, [R] dreht, [Esc] lässt alles, wie es war.
## Die Möbelkiste vorn rechts im Haus öffnet das Fenster mit allen Möbeln: bauen, umstellen, wegräumen.
## Der Platz ändert sich erst beim Hinstellen, und der Host prüft alles noch einmal (_req_stellen): so geht nie ein Möbel verloren.
## Daten im Haus (haus.gd): m {key: 1} = gehört dir. p {key: [x, z, r]} auf dem Boden (r = Vierteldrehungen), [t, wand] an der Wand
## (0 hinten, 1 vorn, 2 rechts, 3 links), [] = liegt in der Kiste. Fehlt p, steht ein altes Möbel am alten festen Platz (haus.moebel_platz).
## Modelle: art/einrichtung.py. Sitzen, Klingel und Tür: hausbesuch.gd.

const GLB := "einrichtung"
const RASTER := 0.1
const LUFT := 0.02            # so viel dürfen sich Möbel höchstens berühren
const WAND_LUFT := 0.05
const TUER_B := 0.62          # halbe Breite und Tiefe vom freien Weg hinter der Tür (dort schwingt sie auf)
const TUER_T := 1.2
const FENSTER := AABB(Vector3(-0.13, 1.08, -0.62), Vector3(1.2, 0.95, 1.24))  # vor der rechten Wand, links gespiegelt (art/wohnhaus.py)
const REICHWEITE := 9.0
const FUND_HOLZ := 5
const FUND_ORT := Vector3(0, 1.32, -0.17)
## key: [Name, Holz, Art (b Boden, t Teppich, w Wand), Satz]
const SACHEN := {
	"hocker": ["Hocker", 4, "b", "Drei Sekunden Bauzeit, dreißig Jahre Freude."],
	"stuhl": ["Stuhl", 6, "b", "Wackelt nicht. Fast nicht."],
	"bank": ["Baumstamm-Bank", 8, "b", "Hier passen zwei hin. Oder einer quer."],
	"sessel": ["Baumstumpf-Sessel", 12, "b", "Der Baum wollte nie weg. Jetzt bleibt er."],
	"schaukelstuhl": ["Schaukelstuhl", 14, "b", "Opa sagt: Das ist Sport."],
	"sofa": ["Sofa", 18, "b", "In der Ritze liegen bestimmt noch Nüsse."],
	"pferd": ["Schaukelpferd", 12, "b", "Es heißt Hansi und kennt keine Müdigkeit."],
	"nachttisch": ["Nachttisch", 5, "b", "Für Kerze, Buch und halben Keks."],
	"esstisch": ["Esstisch", 12, "b", "Ellbogen sind hier erlaubt."],
	"schreibtisch": ["Schreibtisch", 12, "b", "Hier entstehen große Pläne und kleine Kleckse."],
	"kommode": ["Kommode", 10, "b", "Drei Schubladen, eine davon klemmt."],
	"truhe": ["Truhe", 8, "b", "Darin liegt eine kleinere Truhe."],
	"buecher": ["Bücherregal", 14, "b", "Alle Bücher handeln von Bäumen."],
	"schrank": ["Kleiderschrank", 16, "b", "Voller Holzfällerhemden. Alle rot."],
	"lampe": ["Stehlampe", 8, "b", "Aus einem Ast, der gern aufrecht steht."],
	"farn": ["Topffarn", 4, "b", "Er wächst nur, wenn keiner guckt."],
	"globus": ["Globus", 9, "b", "Euer Dschungel ist der grüne Fleck."],
	"standuhr": ["Standuhr", 16, "b", "Zeigt die Zeit im Camp."],
	"grammophon": ["Grammophon", 14, "b", "Kennt genau ein Lied. Dafür auswendig."],
	"zuber": ["Waschzuber", 9, "b", "Die Ente war zuerst da."],
	"fass": ["Apfelfass", 6, "b", "Der unterste Apfel ist immer der beste."],
	"kopfbaum": ["Kopfüber-Baum", 0, "b", "Aus der Kopfüber-Höhle. Er findet, dein Haus steht falsch herum."],
	"laeufer": ["Läufer", 5, "t", "Er läuft nicht weg."],
	"blumen": ["Blumenteppich", 6, "t", "Muss man nie gießen."],
	"spiegel": ["Spiegel", 7, "w", "Zeigt den besten Holzfäller im Haus."],
	"laterne": ["Wandlaterne", 6, "w", "Macht warmes Licht."],
	"bild": ["Waldbild", 6, "w", "Vier Bäume. Einer fehlt schon."],
	"garderobe": ["Garderobe", 5, "w", "Der Hut hängt hier, seit es ihn gibt."],
	"wanduhr": ["Wanduhr", 8, "w", "Der Kuckuck ist im Museum gesucht."],
	"goldwand": ["Plattenwand", 0, "w", "Deine Goldenen Schallplatten. Leg eine auf!"],  # nicht zu bauen, goldplatten.gd schenkt sie
	# Runde 215: vom Affen-Flohmarkt (KAUF), geliefert wird in die Möbelkiste
	"bananenlampe": ["Bananenlampe", 0, "b", "Leuchtet reif. Bitte nicht schälen."],
	"kaesetisch": ["Käsetisch", 0, "b", "In einem Loch wohnt eine Maus. Sie zahlt keine Miete."],
	"wolkensofa": ["Wolkensofa", 0, "b", "Weich wie eine Wolke. Regnet nur dienstags."],
	"kaktus": ["Kaktus-Garderobe", 0, "b", "Er heißt Señor Autsch. Jacken hält er gern, Hände nicht."],
	"donut": ["Donut-Sessel", 0, "b", "Mit echten Streuseln. Man klebt ein wenig."],
	"frosch": ["Frosch-Hocker", 0, "b", "Beim Hinsetzen macht er fast kein Quak."],
	"spiegelei": ["Spiegelei-Teppich", 0, "t", "Nicht umrühren!"],
	"pizza": ["Pizza-Teppich", 0, "t", "Ein Stück fehlt. Niemand war es."],
	"singfisch": ["Singender Fisch", 0, "w", "Kennt ein Lied und viele schiefe Töne."],
	"verstaerker": ["Verstärker mit Hörnern", 0, "b", "Geht bis elf. Der Nachbar zieht gerade um."],
	"discokugel": ["Discokugel", 0, "b", "Aus Scherben von mindestens drei Spiegeln."],
	"waschbaer": ["Waschbär-Kissen", 0, "b", "Es klaut nichts. Es guckt nur so."],
	# Geschenke: stubenwerk.gd, sockenland.gd, hochzeit.gd
	"zimmerbaum": ["Zacharias, der Zimmerbaum", 0, "b", "Einmal am Tag gießen. Er redet dann auch weniger."],
	"murkelbank": ["Murkels Werkbank", 0, "b", "Hier entsteht jede Nacht ein Stuhl. Sagt Murkel."],
	"murkelstuhl": ["Murkels Meisterwerk", 0, "b", "Es ist wirklich ein Stuhl! Drei Beine reichen."],
	"sockenthron": ["Sockenthron", 0, "b", "Vom König persönlich eingesessen."],
	"hochzeitsbild": ["Hochzeitsbild", 0, "w", "Alle haben gelacht. Einer hat Torte im Bart."],
}
## Kaufen statt bauen: [Preis in Stämmen, Farbe 1, Farbe 2] (Nummern in lookliste.FARBEN)
const KAUF := {"bananenlampe": [8, 3, 5], "kaesetisch": [10, 3, 2], "wolkensofa": [14, 15, 7], "kaktus": [7, 5, 2], "donut": [12, 11, 15], "frosch": [7, 4, 5], "spiegelei": [5, 3, 15], "pizza": [6, 1, 3],
	"singfisch": [9, 7, 2], "verstaerker": [14, 18, 1], "discokugel": [12, 17, 11], "waschbaer": [8, 16, 15]}
const GESCHENK := ["goldwand", "zimmerbaum", "murkelbank", "murkelstuhl", "sockenthron", "hochzeitsbild"]
const FARBEN := preload("res://lookliste.gd")

var hand := ""                # dieses Möbel hängt gerade vor mir
var dreh := 0
var lage: Array = []          # Platz unter dem Schatten, "" in grund_ heißt: passt
var grund_ := ""
var geist: Node3D
var _kasten := {}


# ---------------------------------------------------------------- Was es gibt

## [Name, Holz, ab Stufe, Mesh, Art] für alte und neue Möbel und für Funde ("f_schuh"), [] = gibt es nicht
func info(k: String) -> Array:
	var h: Node = main.haus
	if h.MOEBEL.has(k):
		return h.MOEBEL[k] + ["w" if k in h.AN_WAND else "t" if k == "teppich" else "b"]
	if SACHEN.has(k):
		return [SACHEN[k][0], SACHEN[k][1], 2, "Ein_" + k, SACHEN[k][2]]
	var fund: Array = fk.museum.FUNDE.get(k.trim_prefix("f_"), []) if k.begins_with("f_") else []
	return [fund[0], FUND_HOLZ, 2, "FundBrett", "w"] if not fund.is_empty() else []


func satz(k: String) -> String:
	return str(SACHEN[k][3]) if SACHEN.has(k) else str(fk.museum.FUNDE[k.trim_prefix("f_")][1]) if k.begins_with("f_") else ""


## Funde gibt es erst, wenn sie im Museum stehen, den Kopfüber-Baum nur, wenn wer ihn aus der Höhle geholt hat ("" = ich)
func gibt_es(k: String, wer := "") -> bool:
	if k == "kopfbaum":
		return fk.kopfhoehle.hat_baum(wer if wer != "" else fk.ich())
	return not k in GESCHENK and not KAUF.has(k) and not info(k).is_empty() and (not k.begins_with("f_") or fk.museum.hat_fund(k.trim_prefix("f_")))


func icon(k: String) -> String:
	return "ein_" + k if not k.begins_with("f_") else "fund_" + k.trim_prefix("f_")


func _mesh(k: String) -> Mesh:
	return main.haus._moebel_mesh(k) if main.haus.MOEBEL.has(k) else main.glb_mesh("res://models/%s.glb" % ("hoehle" if k == "kopfbaum" else "haus215" if KAUF.has(k) or k in GESCHENK and k != "goldwand" else GLB), info(k)[3])


func kasten(k: String) -> AABB:
	if not _kasten.has(k):
		_kasten[k] = Transform3D(Basis().scaled(main.haus.SKALA.get(k, Vector3.ONE)), Vector3.ZERO) * _mesh(k).get_aabb()
	return _kasten[k]


## Neues Möbel in n bauen (die alten baut haus.gd). einfach = nur die Form, für den Schatten
func baue(k: String, n: Node3D, einfach := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh(k)
	mi.scale = main.haus.SKALA.get(k, Vector3.ONE)
	n.add_child(mi)
	if k.begins_with("f_"):
		var id := k.trim_prefix("f_")
		var b: AABB = main.glb_mesh("res://models/funde.glb", "Fund_" + id).get_aabb()
		var quer: bool = b.size.z > b.size.x * 1.3  # der lange Schuh steht seitlich
		var breit := b.size.z if quer else b.size.x
		var tief := b.size.x if quer else b.size.z
		var sk := minf(minf(0.56 / breit, 0.46 / b.size.y), 0.28 / tief)
		var f: Node3D = fk.teil(n, "funde", "Fund_" + id, Vector3.ZERO, PI / 2 if quer else 0.0, sk)
		var m: Vector3 = f.basis * b.get_center()
		f.position = FUND_ORT - Vector3(m.x, b.position.y * sk, m.z)
	if einfach or headless:
		return mi
	match k:
		"lampe", "laterne", "bananenlampe":
			var l := OmniLight3D.new()
			l.position = Vector3(0, 1.5, -0.35) if k == "laterne" else Vector3(0, 1.5, 0)
			l.light_color = Color(1.0, 0.8, 0.5)
			l.light_energy = 0.9
			l.omni_range = 3.2
			l.distance_fade_enabled = true
			l.distance_fade_begin = 18.0
			l.distance_fade_length = 6.0
			n.add_child(l)
		"standuhr", "wanduhr":
			for z in [[0.1, 0.022], [0.145, 0.014]]:
				var dreher := Node3D.new()
				dreher.position = Vector3(0, 1.7, -0.21) if k == "standuhr" else Vector3(0, 1.62, -0.095)
				var zeiger := MeshInstance3D.new()
				var bx := BoxMesh.new()
				bx.size = Vector3(z[1], z[0], 0.006)
				zeiger.mesh = bx
				zeiger.material_override = fk.mat(Color(0.12, 0.09, 0.08))
				zeiger.position.y = z[0] * 0.5
				dreher.add_child(zeiger)
				n.add_child(dreher)
				dreher.add_to_group("haus_zeiger_%s" % ("h" if z[0] < 0.12 else "m"))
	return mi


# ---------------------------------------------------------------- Kaufen und Farben (Runde 215)

func farben(d: Dictionary, k: String) -> Array:
	return d.get("f", {}).get(k, KAUF[k].slice(1))


## Die Flächen F1 und F2 im Modell bekommen die gewählten Farben
func faerben(mi: MeshInstance3D, k: String, d: Dictionary) -> void:
	if not KAUF.has(k) or headless:
		return
	var f := farben(d, k)
	for i in mi.mesh.get_surface_count():
		var nm := str(mi.mesh.surface_get_material(i).resource_name)
		if nm.begins_with("F1") or nm.begins_with("F2"):
			mi.set_surface_override_material(i, fk.mat(FARBEN.FARBEN[clampi(int(f[0 if nm.begins_with("F1") else 1]), 1, FARBEN.FARBEN.size() - 1)][1]))


func preis(k: String) -> float:
	return float(KAUF[k][0]) * main.zone_value(main.unlocked_zone)


## Kaufen geht am Affen-Flohmarkt und an der eigenen Möbelkiste (die Affen liefern)
@rpc("any_peer", "call_local", "reliable")
func req_kauf(k: String) -> void:
	if not host() or not KAUF.has(k):
		return
	var s: int = main._sender()
	var nm: String = main._pname(s)
	var i: int = main.haus.index_von(nm)
	if i < 0 or not (fk.steht_bei(s, main.haus.grund[i].node, REICHWEITE + 3.0) or fk.flohmarkt.offen() and fk.steht_bei(s, fk.flohmarkt.node, 8.0)):
		return
	var d: Dictionary = main.haus.daten(nm).duplicate(true)
	if int(d.get("st", 0)) < 2:
		main._tell(s, "Dafür brauchst du erst eine Hütte. Bring Stämme zu deinem Bauplatz!")
		return
	if d.get("m", {}).has(k):
		return
	if main.money < preis(k):
		main._tell(s, "Dafür fehlt noch etwas Geld.")
		return
	main.money -= preis(k)
	d["m"][k] = 1
	var p: Dictionary = d.get("p", {})
	p[k] = []
	d["p"] = p
	main.haus._setzen(nm, d)
	main._send_team(0, "")
	main.sync_prog.rpc(main.prog)
	main._tell(s, tr("Gekauft: %s! Es wartet in deiner Möbelkiste.") % tr(SACHEN[k][0]))
	neu_fx.rpc_id(s)


@rpc("any_peer", "call_local", "reliable")
func req_farbe(k: String, welche: int, farbe: int) -> void:
	var nm: String = main._pname(main._sender())
	var d: Dictionary = main.haus.daten(nm).duplicate(true)
	if not host() or not KAUF.has(k) or not d.get("m", {}).has(k) or not welche in [0, 1] or farbe < 1 or farbe >= FARBEN.FARBEN.size():
		return
	var f: Array = farben(d, k).duplicate()
	f[welche] = farbe
	if not d.has("f"):
		d["f"] = {}
	d.f[k] = f
	main.haus._setzen(nm, d)
	main.sync_prog.rpc(main.prog)
	neu_fx.rpc_id(main._sender())


@rpc("authority", "call_local", "reliable")
func neu_fx() -> void:
	main.haus.sig = ""
	main.overlay_auffrischen()


## Zwei Knöpfe zum Durchblättern der Farben
func farb_knoepfe(d: Dictionary, k: String) -> Array:
	var a := []
	for w in 2:
		var f := int(farben(d, k)[w])
		a.append([tr("Farbe %d: %s") % [w + 1, tr(FARBEN.FARBEN[f][0])], true, func(): req_farbe.rpc_id(1, k, w, f % (FARBEN.FARBEN.size() - 1) + 1)])
	return a


## Alle Möbel zum Kaufen als Kacheln (hier und im Flohmarkt)
func laden(body: Node) -> void:
	var g: Node = main.guistil
	var d: Dictionary = main.haus.daten(fk.ich())
	var r: GridContainer = g.raster(body)
	for k in KAUF:
		var da: bool = d.get("m", {}).has(k)
		g.kachel(r, icon(k), g.GOLD, SACHEN[k][0], tr(SACHEN[k][3]) + ("\n[color=#2f7a1f][b]%s[/b][/color]" % tr("Gehört dir") if da else ""), farb_knoepfe(d, k) if da else [["Kaufen", int(d.get("st", 0)) >= 2, func(): req_kauf.rpc_id(1, k), preis(k)]], "card_max" if da else "card")


# ---------------------------------------------------------------- Plätze

## [Position, Drehung] im Haus, [] = liegt in der Kiste
func ort(d: Dictionary, k: String, st: int) -> Array:
	var p: Dictionary = d.get("p", {})
	if st >= 2 and p.has(k):
		var l: Array = p[k]
		if k == "andenken" and l.size() == 2 and int(l[1]) == 2 and is_equal_approx(l[0], -0.4) and passt(d, k, _alt(k, st), st) == "":
			l = _alt(k, st)  # Update 196: der feste Platz von früher war quer vor dem Fenster
		return ort_von(l, st)
	return main.haus.moebel_platz(k, st) if main.haus.MOEBEL.has(k) else []


func ort_von(l: Array, st: int) -> Array:
	var y: float = main.haus.BODEN[st]
	if l.size() == 3:
		return [Vector3(l[0], y, l[1]), int(l[2]) * PI / 2]
	if l.size() != 2:
		return []
	var a: float = main.haus.INNEN[st] - WAND_LUFT
	match int(l[1]):
		0: return [Vector3(l[0], y, a), 0.0]
		1: return [Vector3(l[0], y, -a), PI]
		2: return [Vector3(a, y, l[0]), PI / 2]
	return [Vector3(-a, y, l[0]), -PI / 2]


## Alter fester Platz als Daten
func _alt(k: String, st: int) -> Array:
	var o: Array = main.haus.moebel_platz(k, st)
	if info(k)[4] != "w":
		return [snappedf(o[0].x, 0.01), snappedf(o[0].z, 0.01), 0]
	var wand: int = {"axtwand": 0, "trophaeen": 1, "andenken": 1, "zaehl": 3}[k]
	return [snappedf(o[0].x if wand < 2 else o[0].z, 0.01), wand]


func kiste_ort(st: int) -> Vector3:
	return Vector3(main.haus.INNEN[st] - 0.43, main.haus.BODEN[st], -main.haus.INNEN[st] + 0.3)


func _box(k: String, o: Array) -> AABB:
	return Transform3D(Basis(Vector3.UP, o[1]), o[0]) * kasten(k)


func _eng(b: AABB) -> AABB:
	return AABB(b.position + Vector3(LUFT, 0, LUFT), b.size - Vector3(LUFT, 0, LUFT) * 2.0)


## Passt Möbel k an den Platz l? "" = ja, sonst der Grund. Die alten festen Plätze gelten immer, solange dort nichts anderes steht
func passt(d: Dictionary, k: String, l: Array, st: int) -> String:
	var i := info(k)
	var o := ort_von(l, st)
	if st < 2 or i.is_empty() or o.is_empty() or (l.size() == 2) != (i[4] == "w"):
		return "Hier geht das nicht."
	var b := _eng(_box(k, o))
	var inn: float = main.haus.INNEN[st]
	if not main.haus.MOEBEL.has(k) or l != _alt(k, st):
		if b.position.x < -inn or b.position.z < -inn or b.end.x > inn or b.end.z > inn:
			return "Das ragt aus dem Haus."
		if i[4] != "t":
			if b.intersects(AABB(Vector3(-TUER_B, 0, -inn - 1.0), Vector3(TUER_B * 2, 2.4, TUER_T + 1.0))):
				return "Der Weg zur Tür bleibt frei."
			var f := AABB(FENSTER.position + Vector3(inn, 0, 0), FENSTER.size)
			if b.intersects(f) or b.intersects(AABB(Vector3(-f.end.x, f.position.y, f.position.z), f.size)):
				return "Da ist das Fenster."
			if b.intersects(AABB(kiste_ort(st) + Vector3(-0.39, 0, -0.27), Vector3(0.78, 0.78, 0.54))):
				return "Da steht die Möbelkiste."
	for q in d.get("m", {}):
		var iq := info(q)
		if q == k or iq.is_empty() or (iq[4] == "t") != (i[4] == "t"):
			continue
		var oq := ort(d, q, st)
		if not oq.is_empty() and b.intersects(_eng(_box(q, oq))):
			return "Hier steht schon: %s." % iq[0]
	return ""


## Ist der alte feste Platz noch frei? (Kreide-Umriss in haus.gd, neu gebaute alte Möbel)
func alter_platz_frei(d: Dictionary, k: String, st: int) -> bool:
	return main.haus.MOEBEL.has(k) and (st < 2 or passt(d, k, _alt(k, st), st) == "")


## Host: gerade gebaut. Hat es keinen freien festen Platz, liegt es in der Kiste und springt dem Besitzer in die Hand (haus.bau_fx)
func neu_gebaut(d: Dictionary, k: String) -> void:
	var st := int(d.get("st", 0))
	if st >= 2 and not alter_platz_frei(d, k, st):
		var p: Dictionary = d.get("p", {})
		p[k] = []
		d["p"] = p


## Host: hinstellen (l) oder in die Kiste räumen ([]). Gibt den Grund zurück, wenn es nicht geht
func stellen_logik(nm: String, k: String, l: Array) -> String:
	var d: Dictionary = main.haus.daten(nm).duplicate(true)
	var st := int(d.get("st", 0))
	if st < 2 or not d.get("m", {}).has(k) or not l.size() in [0, 2, 3]:
		return "Hier geht das nicht."
	for z in l:
		if not (z is float or z is int) or not is_finite(z) or absf(z) > 4.0:
			return "Hier geht das nicht."
	if not l.is_empty():
		l = [snappedf(l[0], 0.01), snappedf(l[1], 0.01), posmod(int(l[2]), 4)] if l.size() == 3 else [snappedf(l[0], 0.01), clampi(int(l[1]), 0, 3)]
		var f := passt(d, k, l, st)
		if f != "":
			return f
	var p: Dictionary = d.get("p", {})
	for q in d.m:  # ab jetzt hat jedes Möbel seinen eigenen Platz, auch nach dem Ausbauen
		if not p.has(q):
			p[q] = _alt(q, st) if main.haus.MOEBEL.has(q) else []
	p[k] = l
	d["p"] = p
	main.haus._setzen(nm, d)
	return ""


@rpc("any_peer", "call_local", "reliable")
func req_stellen(k: String, l: Array) -> void:
	if not host():
		return
	var s: int = main._sender()
	var nm: String = main._pname(s)
	var i: int = main.haus.index_von(nm)
	var p = main._player(s)
	if p == null or i < 0 or i >= main.haus.grund.size() or main._flat(p.global_position).distance_to(main._flat(main.haus._welt(i, main.haus.HAUS_POS))) > REICHWEITE:
		return
	var f := stellen_logik(nm, k, l)
	if f != "":
		main._tell(s, f)
		return
	main.sync_prog.rpc(main.prog)
	stell_fx.rpc(i, k, l)


@rpc("authority", "call_local", "reliable")
func stell_fx(i: int, k: String, l: Array) -> void:
	main.haus.sig = ""
	if headless or i < 0 or i >= main.haus.grund.size():
		return
	var o := ort_von(l, 2)
	var wo: Vector3 = main.haus._welt(i, main.haus.HAUS_POS + (o[0] if not o.is_empty() else kiste_ort(2)))
	main.play_sfx("holzblock" if not o.is_empty() else "creak", wo, -4.0, randf_range(0.95, 1.1))
	main.haus.auffrischen()
	if main.overlay_kind == "fk_" + str(name):
		main._fill_overlay()


# ---------------------------------------------------------------- In der Hand

func mein_i() -> int:
	return main.haus.index_von(fk.ich()) if main.haus else -1


func aufnehmen(k: String) -> void:
	var i := mein_i()
	if headless or i < 0 or not main.haus.daten(fk.ich()).get("m", {}).has(k):
		return
	loslassen()
	if main.overlay_kind != "":
		main.open_overlay("")
	hand = k
	var l = main.haus.daten(fk.ich()).get("p", {}).get(k, [])
	dreh = int(l[2]) if l.size() == 3 else 0
	geist = Node3D.new()
	main.haus.grund[i].node.add_child(geist)
	baue(k, geist, true)
	lage = []
	grund_ = "?"
	_verstecken()
	_zielen()
	main.play_sfx("pop", null, -8.0, 0.9)


func loslassen() -> void:
	if geist and is_instance_valid(geist):
		geist.queue_free()
	geist = null
	if hand == "":
		return
	hand = ""
	_verstecken()


## Das echte Möbel ist weg, solange der Schatten vor mir hängt
func _verstecken() -> void:
	var i := mein_i()
	if i < 0:
		return
	var alle: Dictionary = main.haus.grund[i].moebel
	for k in alle:
		if is_instance_valid(alle[k]):
			alle[k].visible = k != hand


func drehen() -> void:
	if hand != "" and info(hand)[4] != "w":
		dreh = (dreh + 1) % 4
		main.play_sfx("holzblock", null, -12.0, 0.8)


func hinstellen() -> void:
	if hand == "":
		return
	if grund_ != "":
		main.play_sfx("holzblock", null, 0.0, 0.6)
		main.notify_local(grund_)
		return
	var k := hand
	loslassen()
	req_stellen.rpc_id(1, k, lage)


func _input(e: InputEvent) -> void:
	if hand == "" or main.overlay_kind != "" or not main.steuert() or not main.local_player._playing() or (main.mobile and e is InputEventMouse and e.device != main.touch.GERAET):
		return
	if e.is_action_pressed("drehen"):
		drehen()
	elif e.is_action_pressed("chop"):
		hinstellen()
	elif e.is_action_pressed("shoot") or e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT or e is InputEventKey and e.pressed and e.physical_keycode == KEY_ESCAPE:
		loslassen()
		main.play_sfx("pop", null, -8.0, 0.7)
	else:
		return
	get_viewport().set_input_as_handled()


## Wo der Blick hinzeigt, dort hängt der Schatten: am Boden im Raster, an der Wand entlang der Wand
func _zielen() -> void:
	var g: Dictionary = main.haus.grund[mein_i()]
	var st := int(g.st)
	var inv: Transform3D = (g.haus as Node3D).global_transform.affine_inverse()
	var von: Vector3 = inv * main.interact.auge()
	var r: Vector3 = inv.basis * main.interact.richtung()
	var l := platz_im_blick(hand, von, r, st, dreh)
	var f := passt(main.haus.daten(fk.ich()), hand, l, st)
	if l == lage and f == grund_:
		return
	lage = l
	grund_ = f
	var o := ort_von(l, st)
	geist.position = main.haus.HAUS_POS + o[0] + Vector3(0, 0.01, 0)
	geist.rotation.y = o[1]
	main._paint_ghost(geist, main._ghost_mat(f == ""))


func platz_im_blick(k: String, von: Vector3, r: Vector3, st: int, dr: int) -> Array:
	var inn: float = main.haus.INNEN[st] - 0.01
	var b := kasten(k)
	if info(k)[4] == "w":
		var best := 1e9
		var l := [0.0, 0]
		var halb := maxf(absf(b.position.x), absf(b.end.x))
		for w in 4:
			var achse := 2 if w < 2 else 0
			var s := 1.0 if w in [0, 2] else -1.0
			var v := r[achse] * s
			var weg := (inn - von[achse] * s) / v if v > 0.01 else -1.0
			if weg >= 0.0 and weg < best:
				best = weg
				var t: float = (von + r * weg)[0 if achse == 2 else 2]
				l = [clampf(snappedf(t, RASTER), -inn + halb, inn - halb), w]
		return l
	var weit: float = 1.4 if absf(r.y) < 0.05 else (main.haus.BODEN[st] - von.y) / r.y
	var p: Vector3 = von + r * (weit if weit > 0.0 else 3.5)
	var q := Transform3D(Basis(Vector3.UP, dr * PI / 2), Vector3.ZERO) * b
	return [clampf(snappedf(p.x, RASTER), -inn - q.position.x, inn - q.end.x), clampf(snappedf(p.z, RASTER), -inn - q.position.z, inn - q.end.z), dr]


func _process(_delta: float) -> void:
	if headless or main == null or not main.in_game or main.haus == null:
		return
	if hand != "":
		var i := mein_i()
		if i < 0 or not is_instance_valid(geist) or int(main.haus.grund[i].st) < 2 or not main.haus.daten(fk.ich()).get("m", {}).has(hand) \
				or main._flat(main.local_player.global_position).distance_to(main._flat(main.haus._welt(i, main.haus.HAUS_POS))) > REICHWEITE - 1.5:
			loslassen()  # weggelaufen: alles bleibt, wie es war
		else:
			_zielen()
	for z in get_tree().get_nodes_in_group("haus_zeiger_h"):
		z.rotation.z = main.day_time * TAU * 2.0
	for z in get_tree().get_nodes_in_group("haus_zeiger_m"):
		z.rotation.z = main.day_time * TAU * 24.0


# ---------------------------------------------------------------- Hinweis, [E]

## Die Möbelkiste im eigenen Haus
func target(_p: Vector3) -> Array:
	var i := mein_i()
	if headless or i < 0 or int(main.haus.grund[i].st) < 2:
		return []
	return ["kiste"] if fk.schaut(main.haus._welt(i, main.haus.HAUS_POS + kiste_ort(int(main.haus.grund[i].st)) + Vector3(0, 0.35, 0)), 3.0, 0.9) else []


func prompt(t: Array) -> String:
	if t[0] == "kiste":
		return "[E] Möbelkiste öffnen"
	if grund_ != "":
		return grund_
	if main.mobile:
		return "[E] Hinstellen"
	return "[E] Hinstellen   [Esc] Zurück" if info(hand)[4] == "w" else "[E] Hinstellen   [R] Drehen   [Esc] Zurück"


func use(t: Array) -> void:
	if t[0] == "hand":
		hinstellen()
		return
	var i := mein_i()
	if i >= 0:
		fk.oeffnen(self, main.haus._welt(i, main.haus.HAUS_POS + kiste_ort(int(main.haus.grund[i].st))))


# ---------------------------------------------------------------- Fenster

func fill() -> void:
	var g: Node = main.guistil
	var body: VBoxContainer = main.overlay_body
	var nm: String = fk.ich()
	var d: Dictionary = main.haus.daten(nm)
	var st := int(d.get("st", 0))
	var holz: int = int(main.haus.holz(nm))
	kopf("MÖBELKISTE", "Alles aus deinem eigenen Holz. Umstellen kostet nichts.")
	var kiste := []
	var steht := []
	var neu := []
	for k in main.haus.MOEBEL.keys() + SACHEN.keys() + fk.museum.FUNDE.keys().map(func(x): return "f_" + str(x)):
		var i := info(k)
		if not d.get("m", {}).has(k):
			if gibt_es(k) and st >= int(i[2]):
				neu.append(k)
		elif ort(d, k, st).is_empty():
			kiste.append(k)
		else:
			steht.append(k)
	neu.sort_custom(func(a, b): return info(a)[1] < info(b)[1])
	for teil in [["Liegt in der Kiste", kiste], ["Neu bauen, auf deinem Stapel liegen %d Holz" % holz, neu], ["Steht im Haus", steht]]:
		if teil[1].is_empty():
			continue
		g.leiste(body, teil[0])
		var r: GridContainer = g.raster(body)
		for k in teil[1]:
			var i := info(k)
			var kn := []
			if teil[1] == neu:
				kn = [["Bauen (%d Holz)" % int(i[1]), holz >= int(i[1]), func(): main.haus.req_bauen.rpc_id(1, k)]]
			elif teil[1] == kiste:
				kn = [["Hinstellen", true, aufnehmen.bind(k)]]
			else:
				kn = [["Umstellen", true, aufnehmen.bind(k)], ["Wegräumen", true, func(): req_stellen.rpc_id(1, k, [])]]
			if KAUF.has(k):
				kn.append_array(farb_knoepfe(d, k))
			g.kachel(r, icon(k), g.GOLD, i[0], satz(k), kn, "card" if teil[1] != neu or holz >= int(i[1]) else "card_off")
	if st >= 2:
		g.leiste(body, "Lustige Möbel, die Affen vom Flohmarkt liefern")
		laden(body)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var h: Node = main.haus
	var alt = main.prog.get("haus")
	var nm: String = main._pname(1)
	for k in SACHEN.keys() + fk.museum.FUNDE.keys().map(func(x): return "f_" + str(x)):
		if _mesh(k) == null:
			f.append("einrichten Modell " + k)
	main.prog["haus"] = {nm: {"st": 2, "holz": 200.0, "m": {"bett": 1, "ofen": 1, "tisch": 1}}}
	var d := func() -> Dictionary: return h.daten(nm)
	# bauen: ohne festen Platz liegt es in der Kiste, danach hinstellen
	if h.bauen_logik(nm, "stuhl") != "" or not ort(d.call(), "stuhl", 2).is_empty():
		f.append("einrichten Stuhl nicht in der Kiste")
	if h.bauen_logik(nm, "f_gibtsnicht") == "":
		f.append("einrichten erfundener Fund")
	for fall in [["stuhl", [0.8, 0.2, 1], ""], ["stuhl", [0.0, -1.3, 0], "Der Weg"], ["stuhl", [-1.2, 0.6, 0], "Hier steht"], ["stuhl", [1.8, 0.0, 0], "Das ragt"], ["stuhl", [0.5, 1], "Hier geht"],
			["stuhl", [NAN, 0.0, 0], "Hier geht"], ["sofa", [0.0, 0.0, 0], "Hier geht"], ["bett", [1.2, 0.6, 2], "Hier steht"], ["stuhl", [1.4, -1.5, 0], "Da steht"]]:
		var erg := stellen_logik(nm, fall[0], fall[1])
		if not erg.begins_with(fall[2]) or (fall[2] == "") != (erg == ""):
			f.append("einrichten %s %s: '%s'" % [fall[0], fall[1], erg])
	if ort(d.call(), "stuhl", 2).is_empty() or absf(ort(d.call(), "stuhl", 2)[1] - PI / 2) > 0.01 or not d.call().p.has("bett"):
		f.append("einrichten steht falsch %s" % [d.call()])
	# speichern und laden: JSON macht aus Zahlen Kommazahlen, der Platz bleibt
	var vorher := str(ort(d.call(), "stuhl", 2))
	main.prog["haus"] = JSON.parse_string(JSON.stringify(main.prog["haus"]))
	if str(ort(d.call(), "stuhl", 2)) != vorher or stellen_logik(nm, "stuhl", [0.8, 0.3, 3]) != "" or int(d.call().p.stuhl[2]) != 3:
		f.append("einrichten nach dem Laden %s" % [d.call()])
	if stellen_logik(nm, "tisch", []) != "" or not ort(d.call(), "tisch", 2).is_empty() or not d.call().m.has("tisch"):
		f.append("einrichten wegräumen")
	if h.bauen_logik(nm, "spiegel") != "" or stellen_logik(nm, "spiegel", [0.0, 2]) != "Da ist das Fenster." or stellen_logik(nm, "spiegel", [-0.2, 0]) != "":
		f.append("einrichten Spiegel %s" % [d.call()])
	# beim Ausbauen bleibt alles heil
	h.bauen_logik(nm, "haus")
	for k in d.call().m:
		var o := ort(d.call(), k, 3)
		var ohne: Dictionary = d.call().duplicate(true)
		if h.stufe(nm) != 3 or not o.is_empty() and k != "ofen" and k != "bett" and passt(ohne, k, ohne.p[k], 3) != "":
			f.append("einrichten Blockhaus %s: %s" % [k, passt(ohne, k, ohne.p[k], 3)])
	# Update 196: das Andenken-Regal hing früher vor dem Fenster und zieht neben die Tür um, wenn dort Platz ist
	for st in [2, 3]:
		var voll := {}
		for k in main.haus.MOEBEL:
			if st >= int(main.haus.MOEBEL[k][2]):
				voll[k] = 1
		if passt({"m": voll}, "andenken", _alt("andenken", st), st) != "":
			f.append("einrichten Regal %d: %s" % [st, passt({"m": voll}, "andenken", _alt("andenken", st), st)])
		var umzug: Dictionary = {"m": {"andenken": 1, "stuhl": 1}, "p": {"andenken": [-0.4, 2.0]}}
		var neu: bool = ort(umzug, "andenken", st) == ort_von(_alt("andenken", st), st)
		umzug.p["stuhl"] = [-1.3, 0.3 - main.haus.INNEN[st], 0]
		if not neu or ort(umzug, "andenken", st) != ort_von([-0.4, 2], st):
			f.append("einrichten Regal zieht nicht richtig um (Stufe %d)" % st)
	# jedes Möbel passt irgendwo ins leere Haus, und der Blick findet immer einen Platz im Raum
	for k in SACHEN:
		var frei := false
		for x in 16:
			for z in 16:
				frei = frei or passt({}, k, [snappedf(-1.6 + x * 0.2, 0.01), snappedf(-1.6 + z * 0.2, 0.01), 0] if SACHEN[k][2] != "w" else [snappedf(-1.6 + x * 0.2, 0.01), z % 4], 2) == ""
		if not frei:
			f.append("einrichten %s passt nirgends" % k)
		for w in 12:
			var l := platz_im_blick(k, Vector3(0.3, 1.7, -0.2), Vector3(sin(w * 0.52), -0.4, cos(w * 0.52)).normalized(), 2, w % 4)
			var b := _eng(_box(k, ort_von(l, 2)))
			if absf(b.get_center().x) + b.size.x * 0.5 > h.INNEN[2] or absf(b.get_center().z) + b.size.z * 0.5 > h.INNEN[2]:
				f.append("einrichten Blick %s %s" % [k, l])
	for i in PROBE.size():
		var voll := probe(i)
		for k in voll.p:
			if passt(voll, k, voll.p[k], 3) != "":
				f.append("einrichten Probe %d %s: %s" % [i, k, passt(voll, k, voll.p[k], 3)])
	if alt == null:
		main.prog.erase("haus")
	else:
		main.prog["haus"] = alt
	h.sig = ""
	return f


## Zwei fertig eingerichtete Stuben für die Kontrollbilder
const PROBE := [{"bett": [-1.52, 1.02, 0], "ofen": [1.63, 1.66, 0], "sofa": [0.36, 1.62, 0], "esstisch": [1.6, 0.15, 1], "stuhl": [0.9, 0.15, 3], "lampe": [-0.72, 1.73, 0], "nachttisch": [-1.76, -0.25, 3],
	"blumen": [-0.1, 0.35, 0], "globus": [1.65, -0.95, 0], "schaukelstuhl": [-1.25, -1.05, 3], "f_kuckuck": [0.4, 0], "f_schuh": [1.4, 3], "spiegel": [-1.5, 1], "bild": [-1.3, 3], "wanduhr": [1.07, 2]},
	{"schrank": [-1.4, 1.72, 0], "buecher": [-0.3, 1.82, 0], "standuhr": [0.6, 1.8, 0], "kommode": [1.45, 1.73, 0], "laeufer": [0.0, 0.3, 0], "sessel": [-1.5, 0.75, 3], "globus": [-1.55, -0.75, 0], "grammophon": [1.6, 1.0, 1],
	"zuber": [1.45, -0.2, 1], "pferd": [-0.75, 0.75, 0], "fass": [1.6, -1.0, 0], "truhe": [-1.5, -1.7, 2], "hocker": [0.7, 0.7, 0], "laterne": [1.4, 0], "garderobe": [-1.3, 1]}]


func probe(i := 0) -> Dictionary:
	var d := {"st": 3, "holz": 60.0, "m": {}, "p": PROBE[i].duplicate(true)}
	for k in d.p:
		d.m[k] = 1
	return d


func posen() -> void:
	var ma = main
	var h: Node = ma.haus
	var innen := func(von: Vector3, zu: Vector3, i := 0):
		var t: Transform3D = h.grund[i].node.global_transform
		ma._pose(t * (h.HAUS_POS + von), t * (h.HAUS_POS + zu), -0.12)
	ma.shot_posen.append(["ein_stube", func():
		ma.prog["haus"] = {fk.ich(): probe()}
		await get_tree().create_timer(1.2).timeout
		innen.call(Vector3(0.9, 0.16, -1.5), Vector3(-0.5, 1.0, 1.6))])
	ma.shot_posen.append(["ein_links", func(): innen.call(Vector3(1.6, 0.16, 0.9), Vector3(-1.6, 0.9, -0.9))])
	ma.shot_posen.append(["ein_rechts", func(): innen.call(Vector3(-1.2, 0.16, -0.6), Vector3(1.6, 0.9, 0.4))])
	ma.shot_posen.append(["ein_schatten", func():
		var d := probe()
		for k in ["esstisch", "globus"]:
			d.p[k] = []
		ma.prog["haus"] = {fk.ich(): d}
		await get_tree().create_timer(1.2).timeout
		var t: Transform3D = h.grund[0].node.global_transform
		ma._pose(t * (h.HAUS_POS + Vector3(-0.9, 0.16, -0.9)), t * (h.HAUS_POS + Vector3(1.2, 0.0, 0.1)), -0.55)
		await get_tree().create_timer(0.4).timeout
		aufnehmen("stuhl")])
	ma.shot_posen.append(["ein_fenster", func():
		loslassen()
		innen.call(Vector3(0.4, 0.16, 0.6), Vector3(1.5, 0.5, -1.7))
		await get_tree().create_timer(0.4).timeout
		await fk.zeig_fenster(self, h._welt(0, h.HAUS_POS + kiste_ort(3)))])
	ma.shot_posen.append(["ein_neu", func():
		ma.open_overlay("")
		ma.prog["haus"] = {fk.ich(): probe(1)}
		await get_tree().create_timer(1.2).timeout
		innen.call(Vector3(0.5, 0.16, -1.6), Vector3(-0.1, 0.9, 1.6))])
