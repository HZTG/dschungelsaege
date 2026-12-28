extends Node
## Update 161: Der Tag im Rückblick (Kind von team.gd).
## - Vor dem Aufhören (Hauptmenü, Spiel beenden, Knopf im Team-Fenster): lustige Titel für jeden, dazu die echten Zahlen und ein Zeitraffer.
## - Erinnerungsbuch am Freundes-Platz: je gemeinsamem Tag eine Seite mit Gruppenfoto, Titeln und Zahlen (prog.erinnerung, höchstens 40).
## Der Host rechnet aus main.stats: Stand jetzt minus Stand beim Dazukommen. Den Zeitraffer sammelt jeder Rechner selbst im Speicher.

const AB_MINUTEN := 10
const BILD_ALLE := 80.0
const BILDER_MAX := 45
const SEITEN_MAX := 40
## [Zahl, ab, Titel, Satz]. Je Zahl darf es mehrere geben, die größte passende zählt.
const TITEL := [
	["baeume", 5, "Holzlehrling", "%d Bäume gefällt"], ["baeume", 40, "Waldfriseur", "%d Bäume gefällt"], ["baeume", 120, "Baumschreck", "%d Bäume gefällt"], ["baeume", 300, "Kettensäge auf Beinen", "%d Bäume gefällt"],
	["holz", 10, "Stapelkünstler", "%d Stämme verkauft"], ["holz", 80, "Holzbaron", "%d Stämme verkauft"], ["holz", 300, "Wandelndes Sägewerk", "%d Stämme verkauft"],
	["boss", 5, "Mutiger Klopfer", "%d Treffer an Bossbäumen"], ["boss", 60, "Boss-Kitzler", "%d Treffer an Bossbäumen"], ["boss", 200, "Schrecken der Riesen", "%d Treffer an Bossbäumen"],
	["spezial", 1, "Raritätenjäger", "%d-mal einen besonderen Baum gefällt"], ["spezial", 5, "Der mit den Riesen tanzt", "%d-mal einen besonderen Baum gefällt"],
	["laufen", 500, "Spaziergänger", "%d Meter gelaufen"], ["laufen", 3000, "Dschungel-Express", "%d Meter gelaufen"], ["laufen", 9000, "Hat Kilometergeld verdient", "%d Meter gelaufen"],
	["geschenke", 1, "Goldenes Herz", "%d-mal etwas verschenkt"], ["geschenke", 5, "Weihnachtsmann mit Axt", "%d-mal etwas verschenkt"],
	["rettungen", 1, "Retter in der Not", "%d-mal Freunde gerettet"], ["rettungen", 4, "Fliegender Sanitäter", "%d-mal Freunde gerettet"],
	["schubser", 1, "Ups, das war ich", "%d-mal geschubst"], ["schubser", 10, "Rempel-Rakete", "%d-mal geschubst"],
	["teich", 1, "Bademeister", "%d-mal Freunde in den Teich geschubst"], ["teich", 4, "Schrecken der Enten", "%d-mal Freunde in den Teich geschubst"],
	["huete", 1, "Hut-Dieb", "%d-mal einen Hut geklaut"], ["huete", 5, "Meisterdieb der Mützen", "%d-mal einen Hut geklaut"],
	["wuerfe", 1, "Obst-Kanone", "%d-mal mit Obst geworfen"], ["wuerfe", 8, "Der wandelnde Obstsalat", "%d-mal mit Obst geworfen"],
	["getroffen", 1, "Lebende Zielscheibe", "%d-mal Obst im Gesicht"], ["getroffen", 6, "Trägt Melone im Bart", "%d-mal Obst im Gesicht"],
	["huckepack", 1, "Passagier erster Klasse", "%d-mal tragen lassen"], ["getragen", 1, "Menschliches Taxi", "%d-mal Freunde getragen"], ["getragen", 5, "Hat jetzt Rücken", "%d-mal Freunde getragen"],
	["handschlag", 1, "Handschlag-Profi", "%d-mal Hand drauf"], ["handschlag", 6, "Klatscht sogar im Schlaf", "%d-mal Hand drauf"],
	["zusammen", 600, "Klebt wie Harz", "%s zusammen unterwegs"], ["zusammen", 3000, "Unzertrennlich", "%s zusammen unterwegs"],
	["tanz", 1, "Tanzbär", "%d-mal vor Freude getanzt"], ["tanz", 5, "Star vom Dschungel-Ballett", "%d-mal vor Freude getanzt"],
	["gezeigt", 5, "Schau-mal-da-Zeiger", "%d-mal auf etwas gezeigt"], ["gezeigt", 40, "Lebender Wegweiser", "%d-mal auf etwas gezeigt"],
	["pfiffe", 3, "Trillerpfeife", "%d-mal gepfiffen"], ["pfiffe", 20, "Schreck aller Vögel", "%d-mal gepfiffen"],
	["staub", 1, "Wandelnde Sägemehlwolke", "%d-mal Sägemehl abgeschüttelt"], ["staub", 5, "Paniertes Schnitzel", "%d-mal Sägemehl abgeschüttelt"],
	["beutel", 1, "Turm aus zwei Leuten", "%d Beutel von hohen Pfählen geholt"], ["wippe", 10, "Wippen-König", "%d-mal kräftig abgestoßen"], ["wippe", 60, "Fast ins All gewippt", "%d-mal kräftig abgestoßen"],
	["kisten", 1, "Kisten-Schelm", "%d-mal eine Überraschung versteckt"], ["zettel", 1, "Zettel-Held", "%d Zettel erledigt"], ["zettel", 5, "Erledigt alles sofort", "%d Zettel erledigt"],
	["gruppenfoto", 1, "Knipst alle", "%d-mal ein Gruppenfoto gemacht"], ["friseur", 1, "Frisch vom Barbier", "%d-mal beim Barbier"], ["schnitzer", 1, "Griff-Künstler", "%d-mal einen Griff geschnitzt"],
	["rufe", 3, "Rudelführer", "%d-mal Helfer gerufen"], ["wuensche", 1, "Lieblingschef", "%d-mal einem Helfer einen Wunsch erfüllt"], ["wuensche", 6, "Gute Fee mit Bart", "%d-mal einem Helfer einen Wunsch erfüllt"],
]
const TROST := ["Meister im Rumstehen", "Hat gut ausgesehen", "Heimlicher Bewacher vom Lagerfeuer", "Sehr überzeugender Baum"]
const ZAHLEN := [["baeume", "Bäume"], ["holz", "Stämme"], ["boss", "Boss-Treffer"], ["laufen", "Meter"]]

var main: Node
var team: Node
var fk: Node
var headless := DisplayServer.get_name() == "headless"
var anfang := {}               # Host: Name -> Kopie der Zahlen beim Dazukommen
var beginn := 0                # Host: Unix-Zeit, seit wann heute gespielt wird
var geld0 := 0.0
var seit := 0.0                # Sekunden im Spiel (jeder für sich)
var bilder: Array = []         # Zeitraffer: [Textur, Uhrzeit]
var bild_t := 25.0
var bild_alle := BILD_ALLE
var stand := {}                # der letzte Rückblick vom Host
var danach := Callable()       # was nach dem Fenster passiert (Hauptmenü, Beenden)
var gezeigt := false
var tick := 0.0
var film: TextureRect
var film_t := 0.0


# ================================================================ Host: rechnen

func _merken() -> void:
	if beginn == 0:
		beginn = int(Time.get_unix_time_from_system())
		geld0 = float(main.prog.get("earned", 0.0))
	for p in main.players_node.get_children():
		if p.player_name != "" and not anfang.has(p.player_name):
			anfang[p.player_name] = main.stats.get(p.player_name, {}).duplicate()


func seither(name: String) -> Dictionary:
	var a: Dictionary = anfang.get(name, {})
	var j: Dictionary = main.stats.get(name, {})
	var out := {}
	for k in j:
		var d := float(j[k]) - float(a.get(k, 0.0))
		if d > 0.0:
			out[k] = d
	return out


## Zahlen aller -> Name -> [[Titel-Nummer, Zahl], ...]. Jeder Titel nur einmal, zuerst an den, der es am meisten getan hat.
func titel(z: Dictionary, hoechstens := 3) -> Dictionary:
	var wahl := []
	for i in TITEL.size():
		var e: Array = TITEL[i]
		for n in z:
			var v := float(z[n].get(e[0], 0.0))
			if v < float(e[1]):
				continue
			var besser := false  # gibt es für dieselbe Zahl einen größeren Titel?
			for e2 in TITEL:
				besser = besser or (e2[0] == e[0] and float(e2[1]) > float(e[1]) and v >= float(e2[1]))
			if besser:
				continue
			var summe := 0.0
			for n2 in z:
				summe += float(z[n2].get(e[0], 0.0))
			wahl.append([v / summe + 0.12 * minf(3.0, v / float(e[1])) + 0.15 * float(e[0] in ["teich", "huete", "getroffen", "getragen", "rettungen", "beutel", "staub", "wuensche"]), i, n, v])
	wahl.sort_custom(func(a, b): return a[0] > b[0])
	var out := {}
	var weg := {}
	for n in z:
		out[n] = []
	for runde in hoechstens:  # reihum, damit jeder etwas bekommt
		for w in wahl:
			if not weg.has(TITEL[w[1]][0]) and out[w[2]].size() == runde:
				out[w[2]].append([w[1], w[3]])
				weg[TITEL[w[1]][0]] = true
	return out


func rechnen() -> Dictionary:
	_merken()
	var z := {}
	for p in main.players_node.get_children():
		z[p.player_name] = seither(p.player_name)
	var t := titel(z)
	var leute := []
	for n in z:
		var zahlen := {}
		for k in ZAHLEN:
			zahlen[k[0]] = int(z[n].get(k[0], 0.0))
		leute.append({"n": n, "t": t[n], "z": zahlen})
	return {"min": int((Time.get_unix_time_from_system() - beginn) / 60.0), "geld": maxf(0.0, float(main.prog.get("earned", 0.0)) - geld0), "leute": leute, "zone": main.unlocked_zone}


func satz(e: Array) -> String:
	var t: Array = TITEL[clampi(int(e[0]), 0, TITEL.size() - 1)]
	return tr(t[3] % (_dauer(float(e[1]) / 60.0) if t[0] == "zusammen" else int(e[1])))


func titel_name(e: Array) -> String:
	return tr(TITEL[clampi(int(e[0]), 0, TITEL.size() - 1)][2])


func _dauer(minuten: float) -> String:
	var m := int(minuten)
	return tr("%d Minuten" % m if m < 60 else ("1 Stunde %d Minuten" % (m % 60) if m < 120 else "%d Stunden %d Minuten" % [m / 60, m % 60]))


@rpc("any_peer", "call_local", "reliable")
func req_rueckblick(fuer_alle: bool) -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	if main._player(s) == null:
		return
	var d := rechnen()
	erinnern(d)
	if fuer_alle and s == 1:
		zeigen.rpc(d)
	else:
		zeigen.rpc_id(s, d)


@rpc("authority", "call_local", "reliable")
func zeigen(d: Dictionary) -> void:
	stand = d
	gezeigt = true
	team.zeig("ende")


## Knopf "Zum Hauptmenü" / "Spiel beenden": erst der Rückblick, dann erst Schluss. Nach kurzer Zeit im Spiel geht es sofort.
func vorher(cb: Callable) -> void:
	if seit < AB_MINUTEN * 60.0 or gezeigt or not main.in_game:
		cb.call()
		return
	danach = cb
	req_rueckblick.rpc_id(1, multiplayer.is_server())


# ---------------------------------------------------------------- Erinnerungsbuch

## Host: die Seite von heute anlegen oder auffrischen
func erinnern(d: Dictionary) -> void:
	if int(d.min) < AB_MINUTEN and foto_heute == 0:
		return
	var l: Array = main.prog.get("erinnerung", []).duplicate()
	var e := {"s": beginn, "min": int(d.min), "zone": int(d.zone), "leute": d.leute, "foto": foto_heute, "wer": foto_wer}
	if not l.is_empty() and int(l[-1].get("s", 0)) == beginn:
		l[-1] = e
	else:
		l.append(e)
	main.prog["erinnerung"] = l.slice(-SEITEN_MAX)


var foto_heute := 0
var foto_wer: Array = []


## Host, fotos.req_foto: ein Gruppenfoto ist angekommen
func foto_da(id: int, wer: Array) -> void:
	foto_heute = id
	foto_wer = wer
	erinnern(rechnen())


## fotos.req_foto löscht keine Datei, die noch im Erinnerungsbuch klebt
func braucht(id: int) -> bool:
	return main.prog.get("erinnerung", []).any(func(e): return int(e.get("foto", 0)) == id)


func buch_auf() -> void:
	var n: int = 1 + maxi(1, main.prog.get("erinnerung", []).size())
	fk.natur.buch.zeigen(Color(0.24, 0.42, 0.5), n, _seite, [["Neueste", 1], ["Älteste", n - 1]])


func _seite(s: Control, i: int) -> void:
	var b: Node = fk.natur.buch
	var l: Array = main.prog.get("erinnerung", [])
	var braun := Color(0.34, 0.22, 0.1)
	if i == 0:
		b.text(s, "Unser Erinnerungsbuch", Rect2(40, 180, 520, 150), 58, Color(0.2, 0.36, 0.45), true)
		b.text(s, ("1 Tag im Dschungel" if l.size() == 1 else "%d Tage im Dschungel" % l.size()), Rect2(40, 350, 520, 40), 28, braun)
		b.text(s, "Jeder Tag, an dem ihr länger als 10 Minuten spielt, bekommt eine Seite.\nMacht am Stativ ein Gruppenfoto, dann klebt es hier.", Rect2(50, 460, 500, 180), 26)
		return
	if l.is_empty():
		b.text(s, "Noch ist alles leer. Heute wird euer erster Tag!", Rect2(60, 330, 480, 100), 30, braun)
		return
	var nr := l.size() - i
	if nr < 0:
		return
	var e: Dictionary = l[nr]
	var dt := Time.get_datetime_dict_from_unix_time(int(e.s) + int(Time.get_time_zone_from_system().get("bias", 0)) * 60)
	b.text(s, "%02d.%02d.%d" % [dt.day, dt.month, dt.year], Rect2(40, 26, 520, 46), 38, Color(0.2, 0.36, 0.45), true)
	b.text(s, "%s, bis Zone %d" % [_dauer(float(e.min)), int(e.zone)], Rect2(40, 74, 520, 32), 22, braun)
	var y := 124.0
	var id := int(e.get("foto", 0))
	if id != 0:
		var pap := ColorRect.new()
		pap.color = Color(1, 1, 0.98)
		pap.position = Vector2(58, y)
		pap.size = Vector2(484, 306)
		pap.rotation = 0.02 if nr % 2 == 0 else -0.018
		s.add_child(pap)
		if fk.fotos.bilder.has(id):
			b.bild(pap, fk.fotos.bilder[id], Rect2(14, 14, 456, 256), Color.WHITE, 0.0, true)
		else:
			b.text(pap, "Bild kommt ...", Rect2(14, 110, 456, 40), 24, Color(0.6, 0.55, 0.45))
			if not fk.fotos.angefragt.has(id):
				fk.fotos.angefragt[id] = true
				fk.fotos.req_bild.rpc_id(1, id)
		b.text(pap, ", ".join(PackedStringArray(e.get("wer", []))), Rect2(10, 272, 464, 30), 20)
		y += 326.0
	for p in (e.leute as Array).slice(0, 4):
		b.text(s, "%s: %s" % [p.n, titel_name(p.t[0]) if not p.t.is_empty() else tr(TROST[absi(str(p.n).hash()) % TROST.size()])], Rect2(40, y, 520, 34), 26, Color(0.45, 0.2, 0.08), true)
		b.text(s, ", ".join(PackedStringArray((p.t as Array).slice(0, 2).map(satz))) if not p.t.is_empty() else "%d %s" % [int(p.z.get("baeume", 0)), tr("Bäume")], Rect2(40, y + 32, 520, 40), 21, braun)
		y += 74.0 if id != 0 else 84.0  # mit Foto passen sonst keine vier über die Seitenzahl


# ================================================================ Zeitraffer

func _process(delta: float) -> void:
	if main == null or not main.in_game:
		return
	seit += delta
	tick += delta
	if tick >= 5.0:
		tick = 0.0
		if multiplayer.is_server():
			_merken()
	if headless:
		return
	bild_t -= delta
	if bild_t <= 0.0 and main.overlay_kind == "" and DisplayServer.window_is_focused():
		bild_t = bild_alle
		_knipsen()
	if film and is_instance_valid(film) and not bilder.is_empty():
		film_t += delta
		var i := int(film_t * 5.0) % (bilder.size() + 4)  # am Ende kurz stehen bleiben
		film.texture = bilder[mini(i, bilder.size() - 1)][0]


## Ein kleines Bild vom Bildschirm. shortcut: get_image hält das Bild 2 bis 5 ms an, bei 80 Sekunden Abstand fällt das nicht auf.
func _knipsen() -> void:
	await RenderingServer.frame_post_draw
	var t := main.get_viewport().get_texture() as ViewportTexture
	var img: Image = t.get_image() if t else null
	if img == null or img.is_empty():
		return
	img.resize(288, 162, Image.INTERPOLATE_NEAREST)
	bilder.append([ImageTexture.create_from_image(img), main._clock()])
	if bilder.size() > BILDER_MAX:  # voll: jedes zweite raus, ab jetzt seltener
		bilder = range(0, bilder.size(), 2).map(func(i): return bilder[i])
		bild_alle *= 2.0


# ================================================================ Fenster

func fuellen() -> void:
	var g: Node = main.guistil
	var body: VBoxContainer = main.overlay_body
	main.overlay_title.text = "DAS WAR HEUTE"
	if stand.is_empty():
		g.hinweis(body, "Einen Moment ...")
		return
	var solo: bool = stand.leute.size() < 2
	var kopf: VBoxContainer = g.blatt(body, "card_max")
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	kopf.add_child(h)
	film = null
	if not bilder.is_empty():
		film = TextureRect.new()
		film.texture = bilder[-1][0]
		film.custom_minimum_size = Vector2(384, 216) if not main.mobile else Vector2(277, 156)  # am Handy lagen die Knöpfe sonst halb unter dem Rand
		film.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		film.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		film.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		film_t = 0.0
		h.add_child(film)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var summe := {}
	for p in stand.leute:
		for k in p.z:
			summe[k] = int(summe.get(k, 0)) + int(p.z[k])
	g._label(v, "Euer Tag im Dschungel" if not solo else "Dein Tag im Dschungel", 26, g.INK, true)
	g.absatz(v, "Gespielt: [b]%s[/b]\nBäume gefällt: [b]%d[/b]\nStämme verkauft: [b]%d[/b]\nGeld verdient: [b]%s[/b]\nGelaufen: [b]%d m[/b]" % [_dauer(float(stand.min)), summe.get("baeume", 0), summe.get("holz", 0), main.fmt(float(stand.geld)), summe.get("laufen", 0)], 20)
	var ra: GridContainer = g.raster(body, 2 if not solo else 1)
	for p in stand.leute:
		var z := []
		for e in p.t:
			z.append("[b]%s[/b]: %s" % [titel_name(e), satz(e)])
		if z.is_empty():
			z.append("[b]%s[/b]" % tr(TROST[absi(str(p.n).hash()) % TROST.size()]))
		z.append("[color=#7a5a2a]%s[/color]" % "  ·  ".join(PackedStringArray(ZAHLEN.map(func(k): return "%d %s" % [int(p.z.get(k[0], 0)), tr(k[1])]))))
		g.kachel(ra, "helfer%d" % (absi(str(p.n).hash()) % 8), g.GOLD, g.roh(str(p.n)), "\n".join(PackedStringArray(z)), [])
	var r: GridContainer = g.raster(body, 3)
	g.knopf(r, "Weiterspielen", true, func():
		danach = Callable()
		main.open_overlay("")).theme_type_variation = "LosKnopf"
	g.knopf(r, "Erinnerungsbuch", true, func():
		main.open_overlay("")
		buch_auf())
	if danach.is_valid():
		g.knopf(r, "Bis bald!", true, func(): danach.call())
	for b in r.get_children():
		(b as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL


# ================================================================ Prüfen

func selbsttest() -> Array:
	var f := []
	var z := {"Anna": {"baeume": 130.0, "teich": 2.0, "laufen": 900.0}, "Ben": {"baeume": 20.0, "holz": 90.0, "getroffen": 3.0}, "Cem": {}}
	var t := titel(z)
	if t.Cem.size() != 0 or t.Anna.is_empty() or t.Ben.is_empty():
		f.append("rueckblick: Titel fehlen %s" % str(t))
	var schon := {}
	for n in t:
		for e in t[n]:
			var k: String = TITEL[e[0]][0]
			if schon.has(k) or float(z[n].get(k, 0.0)) < float(TITEL[e[0]][1]) or satz(e) == "":
				f.append("rueckblick: Titel doppelt oder falsch: " + k)
			schon[k] = true
	if t.Anna.any(func(e): return TITEL[e[0]][0] == "baeume" and TITEL[e[0]][2] != "Baumschreck"):
		f.append("rueckblick: nicht der größte Titel")
	if TITEL.size() < 45:
		f.append("rueckblick: zu wenige Titel")
	var alt = main.prog.get("erinnerung")
	var a0 := foto_heute
	var w0 := foto_wer
	main.prog.erase("erinnerung")
	foto_da(4711, ["Anna"])
	foto_da(4712, ["Anna", "Ben"])
	if main.prog.get("erinnerung", []).size() != 1 or not braucht(4712) or braucht(4711):
		f.append("rueckblick: Erinnerungsbuch")
	foto_heute = a0
	foto_wer = w0
	if alt == null:
		main.prog.erase("erinnerung")
	else:
		main.prog["erinnerung"] = alt
	return f
