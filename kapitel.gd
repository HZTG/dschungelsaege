extends "res://zielmodul.gd"
## Update 162 Kapitel, Camp-Entscheidungen und Ruhm.
## - Fünf Kapitel über die 25 Zonen. Ein Kapitel endet, wenn der große Wächter vor der nächsten Zone fällt (Kapitel 5: der Mega-Baum).
##   Die Kamera zeigt den fallenden Riesen, danach wächst am Kapitel-Pfahl im Camp ein neuer geschnitzter Kopf, und es gibt ein großes Fest.
## - Nach Kapitel 1 bis 4 entscheidet das ganze Camp zwischen zwei Dingen. Beide stehen als kleine Modelle auf dem Baumstumpf,
##   gebaut wird, wofür alle stimmen, die gerade da sind, spätestens nach FRIST wofür die meisten gestimmt haben. Die ersten drei kann man gegen Geld umbauen, die vierte gilt für immer.
## - Ruhm: Erfolge, Quatsch-Medaillen und Kapitel geben bis zu fünf Fahnen am Platz. Je Fahne +5 % Lohn für Aufträge, und ab der ersten
##   kommt jeden Tag ein Besucher, der euch bewundert.
## Daten: main.prog.kap {n: fertige Kapitel, wahl: {"0": 0 oder 1}, gast: {Name: Tag}}

const FIGUREN := preload("res://figuren.gd")
const GLB := "ziele"
const NAMEN := ["Die erste Axt", "Der Affen-König", "Der wandernde Baum", "Das goldene Blatt", "Der Mega-Baum"]
const NEU := [
	"Neu ab jetzt: Affen verkaufen Sachen auf ihrem Flohmarkt.",
	"Neu ab jetzt: Eure Rekorde bekommen eine eigene Halle.",
	"Neu ab jetzt: Der Wald wird wild. Jede Zone hat ein Wunder, das ihr wecken könnt.",
	"Neu ab jetzt: Die letzten fünf Zonen. Ganz hinten wartet der Mega-Baum.",
	"Neu ab jetzt: Das Floß bringt euch zu den Inseln."]
## Die vier Entscheidungen: [Frage, [Name, Satz, Modell], [Name, Satz, Modell]]
const WAHL := [
	["Was bauen wir ins Camp?", ["Windmühle", "Sie mahlt den ganzen Tag. Ihr bekommt 3 % mehr Geld.", "Windmuehle"], ["Glockenturm", "Er läutet jeden Morgen alle wach. Alle laufen 4 % schneller.", "Glockenturm"]],
	["Was machen wir mit den Affen?", ["Affen-Schaukel", "Wir werden Freunde. Jeden Morgen schenkt ein Affe jedem zwei Früchte.", "AffenSchaukel"], ["Affen-Schreck", "Buh! Ihr habt mehr Ruhe und hackt 3 % stärker.", "AffenSchreck"]],
	["Was leuchtet nachts?", ["Laternen-Baum", "Das Camp wird hell und bunt. Nachts bekommt ihr 6 % mehr Geld.", "LaternenBaum"], ["Sternrohr", "Ihr schaut den Sternen zu. Nachts hackt ihr 6 % stärker.", "Sternrohr"]],
	["Wofür soll man euch kennen?", ["Goldene Säge", "Für euren Fleiß. Ihr bekommt für immer 4 % mehr Geld.", "RiesenSaege"], ["Holz-Eule", "Für eure Klugheit. Ihr hackt für immer 4 % stärker.", "HolzEule"]]]
const IMMER := 3             # diese Entscheidung gilt für immer
const UMBAU_S := 900.0       # Umbauen kostet so viel wie viele kleine Verkäufe (mal geld_s)
const PFAHL := Vector3(0, 0, 1.7)
const BRETT := Vector3(0, -0.72, 0.28)
const ORTE := [Vector3(2.35, 0, 1.7), Vector3(-2.35, 0, 1.7), Vector3(2.35, 0, -1.45), Vector3(-2.35, 0, -1.45)]
const FAHNEN := [Vector3(1.25, 0, -2.75), Vector3(-1.25, 0, -2.75), Vector3(3.25, 0, 0.12), Vector3(-3.25, 0, 0.12), Vector3(1.15, 0, 0.3)]
const TEIL_H := 0.85
const FUSS_H := 0.5
const RUHM_AB := [6, 16, 30, 50, 75]
const GAST_ORT := Vector3(3.1, 0, -2.9)  # neben dem Brett, nicht davor
const GAESTE := [["Fan Benno", "holz", 3, "Seid ihr das wirklich? Darf ich eure Axt mal anschauen? Nur anschauen!", "banane"],
	["Reporterin Rita", "holz", 4, "Ein paar Worte für die Zeitung! Wie fällt man so viele Bäume, ohne umzufallen?", "feuerwerk"],
	["Sammler Siggi", "holz", 1, "Ich sammle alles, was berühmte Leute angefasst haben. Habt ihr einen alten Stiefel?", "kiste"],
	["Professor Tukan", "tukan", 0, "Kra! Ich habe ein Buch über euch geschrieben. Es ist sehr dünn. Noch!", "karte"],
	["Affen-Botschafter", "affe", 0, "Uh uh! Der König lässt grüßen. Er will wissen, wer hier so laut hackt.", "melone"]]

var teile: Array = []          # Köpfe des Pfahls
var spitze: MeshInstance3D
var orte: Array = []           # je Entscheidung {n, was: "zu"/"offen"/"0"/"1", dreh: Node3D, schild: Label3D, affe}
var fahnen: Array = []
var medaillen: MultiMeshInstance3D
var ruhm_schild: Label3D
var gast: Dictionary = {}
var gast_art := -1
const FRIST := 120.0           # Sekunden nach der ersten Stimme, dann zählt die Mehrheit der abgegebenen Stimmen
const ERINNERN := 30.0         # so lange vorher noch einmal Bescheid sagen
var frist := {}                # Host: Entscheidung -> Sekunden, die noch bleiben
var stimmen := {}              # Entscheidung -> {Spieler: Seite}, der Host zählt
var sig := ""
var acc := 0.0
var platz_t := 0.0
var platziert := 0
var tag_alt := -1
var fall_t := -1.0             # der neue Kopf kommt von oben
var glocke_t := 0.0
var licht: OmniLight3D


func bauen() -> void:
	PLATZ = AABB(Vector3(-3.5, 0.1, -3.05), Vector3(7.0, 6.0, 6.1))
	node = Node3D.new()
	node.name = "KapitelPlatz"
	main.add_child(node)
	fk.teil(node, GLB, "PfahlFuss", PFAHL)
	for i in 5:
		teile.append(fk.teil(node, GLB, "PfahlTeil%d" % i, _kopf_ort(i)))
	spitze = fk.teil(node, GLB, "PfahlSpitze", PFAHL + Vector3(0, FUSS_H, 0))
	fk.teil(node, GLB, "MedaillenBrett", BRETT, 0.0, 0.85)
	fk.kiste(node, Vector3(2.24, 0.27, 0.05), Vector3(0, 1.08, BRETT.z - 0.03), Color(0.36, 0.22, 0.12))  # eigenes Brett zwischen den Pfosten
	for l in [["KAPITEL-PFAHL", 1.08, 34], ["", 0.1, 24]]:
		var s: Label3D = fk.schild(node, l[0], Vector3(0, 0.44, BRETT.z - 0.09), l[2], Color(1, 0.92, 0.7))
		s.position.y = l[1]
		ruhm_schild = s
	medaillen = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = main.glb_mesh("res://models/%s.glb" % GLB, "Medaille")
	mm.instance_count = 40
	for i in 40:
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(0.95 - (i % 10) * 0.211, 0.79 - (i / 10) * 0.195, BRETT.z - 0.075)))
	mm.visible_instance_count = 0
	medaillen.multimesh = mm
	medaillen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	medaillen.visibility_range_end = 45.0
	node.add_child(medaillen)
	for o in FAHNEN:
		var f: MeshInstance3D = fk.teil(node, GLB, "RuhmFahne", o)
		f.visible = false
		fahnen.append(f)
	for i in WAHL.size():
		var n := Node3D.new()
		n.position = ORTE[i]
		node.add_child(n)
		orte.append({"n": n, "was": "", "dreh": null, "schild": null, "affe": {}})
	licht = OmniLight3D.new()
	licht.light_color = Color(1, 0.78, 0.45)
	licht.light_energy = 2.0
	licht.omni_range = 9.0
	licht.position = ORTE[2] + Vector3(0, 2.4, 0)
	licht.visible = false
	node.add_child(licht)
	var boxen := [[Vector3(1.9, 5.2, 1.7), PFAHL + Vector3(0, 2.6, 0.05)], [Vector3(2.4, 1.0, 0.2), Vector3(0, 0.5, BRETT.z)]]
	for o in ORTE:
		boxen.append([Vector3(1.5, 2.2, 1.5), o + Vector3(0, 1.1, 0)])
	fk.kollision(node, boxen)
	_platz()


func _platz() -> void:
	fk.platz(node, PLATZ, [20.0, 24.0, 28.0, 32.0, 37.0, 43.0, 50.0, 58.0], platziert >= 2)
	platziert += 1


func _kopf_ort(i: int) -> Vector3:
	return PFAHL + Vector3(0, FUSS_H + TEIL_H * i, 0)


# ---------------------------------------------------------------- Stand

func fertig() -> int:
	return int(main.prog.get("kap", {}).get("n", 0))


## In welchem Kapitel steckt man gerade (0 bis 4)?
func jetzt() -> int:
	return clampi((int(main.unlocked_zone) - 1) / 5, 0, 4)


## So viele Kapitel wären nach dem Spielstand geschafft
func rechnen() -> int:
	var n := 0
	for k in 4:
		if main.unlocked_zone > 5 * (k + 1) or (main.unlocked_zone == 5 * (k + 1) and not main.waechter.blockiert(5 * (k + 1) + 1)):
			n = k + 1
	return 5 if main.won else n


func gewaehlt(w: int) -> int:
	return int(main.prog.get("kap", {}).get("wahl", {}).get(str(w), -1))


## Nummer der Entscheidung, die noch offen ist, oder -1
func offen() -> int:
	for w in mini(fertig(), WAHL.size()):
		if gewaehlt(w) < 0:
			return w
	return -1


func ruhm_punkte() -> int:
	return main.prog.get("erf", []).size() + main.prog.get("lustig", []).size() + fertig() * 4 + (int(main.unlocked_zone) if main.season < 2 else int(main.MAX_ZONE)) / 3  # in der neuen Runde verliert man keinen Ruhm


func ruhm() -> int:
	var p := ruhm_punkte()
	return RUHM_AB.filter(func(a): return p >= a).size()


## Lohn für Aufträge (main.auftrag_lohn)
func ruhm_lohn() -> float:
	return 1.0 + 0.05 * ruhm()


## Zusatz zum Geld (funktionen.bonus)
func bonus() -> float:
	return (0.03 if gewaehlt(0) == 0 else 0.0) + (0.06 if gewaehlt(2) == 0 and main.is_night() else 0.0) + (0.04 if gewaehlt(3) == 0 else 0.0)


func dmg_mult() -> float:
	return 1.0 + (0.03 if gewaehlt(1) == 1 else 0.0) + (0.06 if gewaehlt(2) == 1 and main.is_night() else 0.0) + (0.04 if gewaehlt(3) == 1 else 0.0)


func tempo_mult() -> float:
	return 1.04 if gewaehlt(0) == 1 else 1.0


func umbau_preis() -> float:
	return main.preis_heute(UMBAU_S)


# ---------------------------------------------------------------- Host

func _host(d: float) -> void:
	var k := daten("kap")
	if not k.has("n"):  # alter Spielstand: Kapitel sind schon geschafft, entscheiden darf man trotzdem noch
		k["n"] = rechnen()
		k["wahl"] = {}
		main.sync_prog.rpc(main.prog)
	elif main.season >= 2:
		if not k.has("r"):  # Spielstand aus der Zeit davor
			k["r"] = rechnen()
		elif rechnen() > int(k.r):
			_nochmal(int(k.r))
	elif rechnen() > int(k.n):
		_schaffen(int(k.n))
	for w in stimmen.keys():  # wer geht, hält die anderen nicht auf
		if _nur_da(w):
			stand.rpc(stimmen)
		_frist(w, d)
		_auszaehlen(w)
	var tag: int = main.draussen.klima.tage()
	if tag_alt >= 0 and tag != tag_alt:
		if gewaehlt(1) == 0:  # Affen-Schaukel
			for p in main.players_node.get_children():
				var frucht: String = ["banane", "kokos", "melone"][randi() % 3]
				main._give(p.peer_id, frucht, 2)
				main._tell(p.peer_id, "Der Affe von der Schaukel schenkt dir 2 x %s." % main.sache(frucht, 2))
		if gewaehlt(0) == 1:
			laeuten.rpc()
	tag_alt = tag


## Host: Kapitel k (0 bis 4) ist zu Ende
func _schaffen(k: int) -> void:
	main.prog.kap["n"] = k + 1
	var g: float = main.zone_value(clampi(5 * (k + 1), main.unlocked_zone, main.MAX_ZONE)) * 40.0 * main.lohn_mult()
	main.money += g
	main._send_team(0, "KAPITEL %d GESCHAFFT: %s! +%s Geld" % [k + 1, NAMEN[k], main.fmt(g)])
	kapitel_ende.rpc(k)
	fk.momente.merken("Kapitel %d geschafft" % (k + 1), 9.0)
	get_tree().create_timer(16.0).timeout.connect(func():
		if k < main.look.KAPITEL.size():  # Update 168: Erinnerungs-Stück für die Kleidung (look.gd)
			main._send_team(0, "Das bleibt für immer dran: %s, dein Stück aus Kapitel %d. Ablegen kannst du es am Kleiderschrank." % [main.look.KAPITEL[k], k + 1]))
	get_tree().create_timer(8.0).timeout.connect(func():
		if fk.get("campfest"):
			fk.campfest.feiern("Kapitel %d ist geschafft!" % (k + 1), true)
		else:
			main.feste.show.rpc(8))


## Host, main.req_prestige: der Pfahl und alles, was man entschieden hat, bleibt. Gefeiert wird trotzdem wieder nach jedem Kapitel
func neue_runde() -> void:
	daten("kap").merge({"n": 5, "r": 0}, true)


## Host: Kapitel k in einer späteren Runde. Es schaltet nichts mehr frei, aber es gibt wieder Geld und ein Fest
func _nochmal(k: int) -> void:
	main.prog.kap["r"] = k + 1
	var g: float = main.zone_value(clampi(5 * (k + 1), main.unlocked_zone, main.MAX_ZONE)) * 40.0 * main.lohn_mult()
	main.money += g
	main._send_team(0, "KAPITEL %d GESCHAFFT: %s! +%s Geld" % [k + 1, NAMEN[k], main.fmt(g)])
	nochmal_fx.rpc(k)
	get_tree().create_timer(8.0).timeout.connect(func(): fk.campfest.feiern("Kapitel %d ist geschafft!" % (k + 1), true))


@rpc("authority", "call_local", "reliable")
func nochmal_fx(k: int) -> void:
	if not headless and k >= 0 and k < NAMEN.size():
		main.meld.gross("KAPITEL %d GESCHAFFT!" % (k + 1), NAMEN[k], "Schon wieder! Ihr kennt den Weg inzwischen besser als die Affen.", Color(1, 0.84, 0.35), "f_buch", "fanfare")


## waechter.on_fell: der Riese am Ende eines Kapitels fällt, alle in der Nähe sehen es groß
func riese_faellt(pos: Vector3, nz: int) -> void:
	if nz % 5 == 1:
		riese_film.rpc(pos)
		fk.momente.merken("Der Riese vor Zone %d fällt" % nz, 2.4)


@rpc("authority", "call_local", "reliable")
func riese_film(pos: Vector3) -> void:
	var lp = main.local_player
	if headless or lp == null or lp.global_position.distance_to(pos) > 70.0 or not main.film.kann():
		return
	var a := atan2(lp.global_position.x - pos.x, lp.global_position.z - pos.z)
	main.film.szene(4.6, func(t: float) -> Array:
		var w := a + 0.5 + t * 0.09
		return [pos + Vector3(sin(w) * (21.0 + t), 3.0 + t * 0.9, cos(w) * (21.0 + t)), pos + Vector3(0, lerpf(9.0, 3.5, smoothstep(0.6, 3.0, t)), 0)],
		"", "", 99.0, func(_t: float): pass, func(): pass)


@rpc("authority", "call_local", "reliable")
func kapitel_ende(k: int) -> void:
	if headless or k < 0 or k > 4:
		return
	fall_t = 0.0
	main.meld.gross("KAPITEL %d GESCHAFFT!" % (k + 1), NAMEN[k], NEU[k], Color(1, 0.84, 0.35), "f_buch", "fanfare")
	await get_tree().create_timer(5.4).timeout
	if not is_instance_valid(node):
		return
	fall_t = 0.0
	if not main.film.kann():
		return
	main.film.starten(node.global_transform * AABB(Vector3(-2, 0, -1), Vector3(4, 4.6, 3.6)), node.global_basis * Vector3(0.25, 0, -1), tr("Kapitel %d: %s" % [k + 1, tr(NAMEN[k])]),
		"Am Kapitel-Pfahl entscheidet ihr jetzt etwas fürs ganze Camp." if k < WAHL.size() else "Ihr habt alle fünf Kapitel geschafft.",
		func(t: float): fall_t = maxf(0.0, t - 1.4), func(): pass)


@rpc("authority", "call_local", "unreliable")
func laeuten() -> void:
	glocke_t = 9.0
	if not headless and node:
		for i in 5:
			get_tree().create_timer(i * 1.6).timeout.connect(func(): main.play_sfx("glocke", node.global_position + Vector3(0, 3, 0), 2.0, 0.6))


## Stimme abgeben. Gebaut wird erst, wenn alle, die da sind, dasselbe wollen.
@rpc("any_peer", "call_local", "reliable")
func req_stimme(w: int, seite: int) -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	if w < 0 or w >= WAHL.size() or w >= fertig() or not seite in [0, 1] or (gewaehlt(w) == seite and not stimmen.has(w)):  # läuft eine Abstimmung, darf man auch für "so lassen" sein
		return
	if gewaehlt(w) >= 0 and w == IMMER:
		main._tell(s, "Diese Entscheidung gilt für immer.")
		return
	var umbau: bool = gewaehlt(w) >= 0 and gewaehlt(w) != seite
	if umbau and main.money < umbau_preis():
		main._tell(s, "Der Umbau kostet %s Geld. So viel habt ihr noch nicht." % main.fmt(umbau_preis()))
		return
	var da: Dictionary = stimmen.get(w, {})
	da[s] = seite
	stimmen[w] = da
	_nur_da(w)
	stand.rpc(stimmen)
	if not _auszaehlen(w):
		main._send_team(0, "%s ist für: %s. (%d von %d Stimmen)" % [main._pname(s), WAHL[w][seite + 1][0], da.values().count(seite), main.players_node.get_child_count()])
		if not frist.has(w):
			frist[w] = FRIST
			for p in main.players_node.get_children():
				if not da.has(p.peer_id):
					main._tell(p.peer_id, "Am Kapitel-Pfahl läuft eine Abstimmung. Stimm mit ab! In 2 Minuten zählt, was die meisten wollen.")


## Host: Die Frist läuft. Kurz vorher eine Erinnerung an alle, die noch fehlen
func _frist(w: int, d: float) -> void:
	if not frist.has(w):
		return
	var vor: float = frist[w]
	frist[w] = vor - d
	if vor > ERINNERN and frist[w] <= ERINNERN:
		for p in main.players_node.get_children():
			if not stimmen[w].has(p.peer_id):
				main._tell(p.peer_id, "Deine Stimme fehlt noch! In einer halben Minute wird am Kapitel-Pfahl ausgezählt.")


## Host: Stimmen von Leuten, die gegangen sind, zählen nicht mehr. true = es ist eine weggefallen
func _nur_da(w: int) -> bool:
	var weg: Array = stimmen[w].keys().filter(func(p): return main._player(p) == null)
	for p in weg:
		stimmen[w].erase(p)
	return not weg.is_empty()


## Host: wollen alle, die da sind, dasselbe? Oder ist die Zeit um? Dann wird gebaut.
func _auszaehlen(w: int) -> bool:
	var da: Array = stimmen[w].values()
	if da.is_empty():
		stimmen.erase(w)
		frist.erase(w)
		return false
	var um: bool = float(frist.get(w, FRIST)) <= 0.0
	if not um and (da.size() < main.players_node.get_child_count() or da.count(da[0]) != da.size()):
		return false
	var fuer := [da.count(0), da.count(1)]
	var seite := 0 if fuer[0] > fuer[1] else 1
	if fuer[0] == fuer[1]:   # sonst käme man nie zu einem Ende
		seite = gewaehlt(w) if gewaehlt(w) >= 0 else randi() % 2
		if gewaehlt(w) < 0:
			main._send_team(0, "Gleich viele Stimmen! Der Zufall entscheidet.")
	var umbau: bool = gewaehlt(w) >= 0
	stimmen.erase(w)
	frist.erase(w)
	if umbau and seite == gewaehlt(w):
		stand.rpc(stimmen)
		main._send_team(0, "Es bleibt, wie es ist: %s." % WAHL[w][seite + 1][0])
		return true
	if umbau and main.money < umbau_preis():  # inzwischen ausgegeben
		stand.rpc(stimmen)
		main._send_team(0, "Der Umbau kostet %s Geld. So viel habt ihr noch nicht." % main.fmt(umbau_preis()))
		return true
	if umbau:
		main.money -= umbau_preis()
		daten("kap")["umbau"] = int(main.prog.kap.get("umbau", 0)) + 1
	var wahl: Dictionary = daten("kap").get("wahl", {})
	wahl[str(w)] = seite
	main.prog.kap["wahl"] = wahl
	main._send_team(0, "Entschieden! Ins Camp kommt: %s." % WAHL[w][seite + 1][0])
	stand.rpc(stimmen)
	gebaut.rpc(w, seite)
	fk.momente.merken("Entschieden: %s" % WAHL[w][seite + 1][0], 3.6)
	return true


## Host, main._on_peer_connected: wer dazukommt, sieht die laufende Abstimmung
func an_neuen(id: int) -> void:
	stand.rpc_id(id, stimmen)


@rpc("authority", "call_local", "reliable")
func stand(st: Dictionary) -> void:
	stimmen = st
	if main.overlay_kind in ["fk_Kapitel", "tagebuch"]:
		main.overlay_auffrischen()


## Neu gebaut: das Camp bekommt sein Stück mit einer kleinen Kamerafahrt
@rpc("authority", "call_local", "reliable")
func gebaut(w: int, seite: int) -> void:
	sig = ""
	if headless:
		return
	if main.overlay_kind in ["fk_Kapitel", "tagebuch"]:
		main.open_overlay("")
	await get_tree().process_frame
	_zeigen()
	var n: Node3D = orte[w].n
	n.scale = Vector3.ONE * 0.05
	var tw := create_tween()
	tw.tween_interval(1.0)
	tw.tween_property(n, "scale", Vector3.ONE, 1.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		main.confetti_at(n.global_position + Vector3(0, 3, 0))
		main.play_sfx("buy", n.global_position, 0.0))
	if main.film.kann() and fk.nah(node, 60.0):
		main.film.starten(AABB(n.global_position - Vector3(0.7, 0, 0.7), Vector3(1.4, 2.6, 1.4)), node.global_basis * Vector3(0, 0, -1), tr(WAHL[w][seite + 1][0]), WAHL[w][seite + 1][1], func(_t: float): pass, func(): pass)


@rpc("any_peer", "call_local", "reliable")
func req_gast() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	if not await main.netzwelt.war_bei(s, node.to_global(GAST_ORT) if node else Vector3.ZERO, 7.0):
		return
	if ruhm() < 1 or not _gast_da():
		return
	var g: Array = GAESTE[_gast_nr()]
	var tag := int(main.draussen.klima.tage())
	var buch: Dictionary = daten("kap").get("gast", {})
	if int(buch.get(main._pname(s), -1)) == tag:
		main._tell(s, "%s: \"Ich schaue noch ein bisschen. Lasst euch nicht stören!\"" % g[0])
		return
	buch[main._pname(s)] = tag
	main.prog.kap["gast"] = buch
	main._give(s, g[4], 1)
	main._tell(s, "%s schenkt dir: %s." % [g[0], main.ITEMS[g[4]].name])
	if _gast_nr() == 1:
		fk.zeitung.ereignis("%s hat der Zeitung ein Interview gegeben" % main._pname(s))
	main.sync_prog.rpc(main.prog)


# ---------------------------------------------------------------- Bild

func _gast_nr() -> int:
	return int(main.draussen.klima.tage()) % GAESTE.size()


func _gast_da() -> bool:
	return ruhm() > 0 and main.day_time > 0.3 and main.day_time < 0.78


func _process(delta: float) -> void:
	if main == null or not main.in_game or node == null or main.prog.is_empty():
		return
	acc += delta
	if acc > 0.6:
		acc = 0.0
		if platziert < 3:
			platz_t += 0.6
			if platz_t > 5.0 * platziert:
				_platz()
		if multiplayer.is_server():
			_host(0.6)
		if not headless and fk.nah(node, 120.0):
			var s := "%s|%d|%d|%d|%s" % [main.prog.get("kap", {}), ruhm(), main.prog.get("lustig", []).size(), int(_gast_da()) * (1 + _gast_nr()), main.is_night()]
			if s != sig:
				sig = s
				_zeigen()
	if fall_t >= 0.0:
		_fallen(delta)
	if headless or not fk.nah(node, 45.0):
		return
	_bewegen(delta)


func _fallen(delta: float) -> void:
	if not main.film.an:
		fall_t += delta
	var i := clampi(fertig() - 1, 0, 4)
	var f := clampf(fall_t / 1.1, 0.0, 1.0)
	teile[i].position = _kopf_ort(i) + Vector3(0, (1.0 - ease(f, 2.4)) * 5.0, 0)
	teile[i].rotation.y = (1.0 - f) * 5.0
	spitze.position = PFAHL + Vector3(0, FUSS_H + TEIL_H * fertig() + (1.0 - ease(f, 2.4)) * 5.0, 0)
	if fall_t > 1.1:
		fall_t = -1.0
		if fk.nah(node, 90.0) or main.film.an:
			main.play_sfx("fall", node.global_position, -4.0, 1.3)
			main.confetti_at(node.to_global(_kopf_ort(i) + Vector3(0, 1, 0)))


func _zeigen() -> void:
	var n := fertig()
	for i in 5:
		teile[i].visible = i < n
		teile[i].position = _kopf_ort(i)
	spitze.position = PFAHL + Vector3(0, FUSS_H + TEIL_H * n, 0)
	medaillen.multimesh.visible_instance_count = mini(40, main.prog.get("lustig", []).size())
	for i in fahnen.size():
		fahnen[i].visible = i < ruhm()
	ruhm_schild.text = "RUHM  " + "★".repeat(ruhm()) + "☆".repeat(5 - ruhm())
	for w in WAHL.size():
		var g := gewaehlt(w)
		var was := "zu" if w >= n else ("offen" if g < 0 else str(g))
		if was != orte[w].was:
			_ort(w, was)
	licht.visible = gewaehlt(2) == 0 and main.is_night()
	_gast_bild()


func _ort(w: int, was: String) -> void:
	var o: Dictionary = orte[w]
	var n: Node3D = o.n
	for c in n.get_children():
		c.queue_free()
	o.was = was
	o.dreh = null
	o.affe = {}
	if was in ["zu", "offen"]:
		fk.teil(n, GLB, "WahlSockel", Vector3.ZERO)
		fk.teil(n, GLB, "WahlSchild", Vector3(0, 0, -0.82))
		var s: Label3D = fk.schild(n, "" , Vector3(0, 1.05, -0.92), 26, Color(0.28, 0.16, 0.07))
		s.width = 150
		s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		s.text = "Nach Kapitel %d" % (w + 1) if was == "zu" else "Was wollt ihr?"
		if was == "offen":
			var d := Node3D.new()
			d.position.y = 0.46
			n.add_child(d)
			for i in 2:
				_stueck(d, w, i, Vector3(0.36 - 0.72 * i, 0, 0), 0.3)
			o.dreh = d
		return
	o.dreh = _stueck(n, w, int(was), Vector3.ZERO, 1.0)
	if w == 1 and was == "0":
		var a: Dictionary = FIGUREN.bauen(main, o.dreh, "affe", Vector3(0, -1.6, 0), 0.0, 0, "Hut_spaeher")
		o.affe = a


## Ein Ding aus WAHL aufstellen. Gibt das bewegliche Teil zurück (Rad, Glocke, Sitz, Arme, Rohr, Augenlid)
func _stueck(wo: Node3D, w: int, seite: int, pos: Vector3, gr: float) -> Node3D:
	var name: String = WAHL[w][seite + 1][2]
	var m: MeshInstance3D = fk.teil(wo, GLB, name, pos, 0.0, gr)
	var b: Array = {"Windmuehle": ["WindmuehleRad", Vector3(0, 2.24, -0.98)], "Glockenturm": ["Glocke", Vector3(0, 2.78, 0)], "AffenSchaukel": ["SchaukelSitz", Vector3(0, 2.42, 0)],
		"AffenSchreck": ["SchreckArme", Vector3(0, 1.62, 0)], "Sternrohr": ["SternrohrRohr", Vector3(0, 1.62, 0)], "HolzEule": ["EuleLid", Vector3.ZERO]}.get(name, [])
	return fk.teil(m, GLB, b[0], b[1]) if not b.is_empty() else m


func _bewegen(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	glocke_t = maxf(0.0, glocke_t - delta)
	for w in orte.size():
		var o: Dictionary = orte[w]
		var d: Node3D = o.dreh
		if d == null or not is_instance_valid(d):
			continue
		if o.was == "offen":
			d.rotation.y = sin(t * 0.7) * 0.45
			continue
		match w * 2 + int(o.was):
			0:
				d.rotation.z += delta * 0.7
			1:
				d.rotation.x = sin(t * 3.9) * 0.55 * minf(1.0, glocke_t * 0.4) + sin(t * 0.8) * 0.03
			2:
				d.rotation.x = sin(t * 1.9) * 0.42
				if not o.affe.is_empty():
					o.affe.arm_l.rotation.x = 2.6
					o.affe.arm_r.rotation.x = 2.6
					o.affe.kopf.rotation.z = sin(t * 1.9) * 0.2
			3:
				d.rotation.z = sin(t * 1.3) * 0.12
				d.rotation.y = sin(t * 0.5) * 0.25
			5:
				d.rotation.y = sin(t * 0.13) * 1.4
			7:
				d.visible = fposmod(t, 4.3) < 0.16 or (not main.is_night() and fposmod(t, 17.0) < 2.5)
	for i in ruhm():
		fahnen[i].rotation.y = sin(t * 1.7 + i) * 0.22
	if not gast.is_empty():
		var p: float = absf(sin(t * 2.2))
		gast.k.position.y = p * 0.05
		gast.kopf.rotation.x = -0.18 + 0.12 * sin(t * 0.9)
		gast.arm_r.rotation.x = 1.9 + 0.5 * sin(t * 6.0) if fposmod(t, 9.0) < 2.0 else 0.1


func _gast_bild() -> void:
	var soll := _gast_nr() if _gast_da() else -1
	if soll == gast_art:
		return
	gast_art = soll
	if not gast.is_empty():
		gast.n.queue_free()
		gast = {}
	if soll < 0:
		return
	var g: Array = GAESTE[soll]
	gast = FIGUREN.bauen(main, node, g[1], GAST_ORT, PI + 0.35, g[2], "Hut_spaeher" if g[1] == "affe" else "")


# ---------------------------------------------------------------- Ziel und Fenster

func _punkte() -> Array:
	var p := [["pfahl", PFAHL + Vector3(0, 2.2, 0)], ["brett", Vector3(0, 0.6, BRETT.z)]]
	for w in WAHL.size():
		p.append(["wahl", ORTE[w] + Vector3(0, 1.2, 0), w])
	if not gast.is_empty():
		p.append(["gast", GAST_ORT + Vector3(0, 1.3, 0)])
	return p


func target(_pos: Vector3) -> Array:
	if node == null or not fk.nah(node, 11.0):
		return []
	var best := []
	var bw := 0.0
	for e in _punkte():
		var z: Vector3 = node.to_global(e[1])
		if fk.schaut(z, 7.0, 0.86):
			var b: float = main.interact.blick(z, self)
			if b > bw:
				bw = b
				best = [e[0]] + e.slice(2)
	return best


func prompt(t: Array) -> String:
	match t[0]:
		"brett":
			return "[E] Quatsch-Medaillen ansehen"
		"gast":
			return "[E] Mit %s reden" % GAESTE[maxi(0, gast_art)][0]
		"wahl":
			var w := int(t[1])
			if w >= fertig():
				return "Hier entscheidet ihr nach Kapitel %d etwas." % (w + 1)
			return "[E] Gemeinsam entscheiden" if gewaehlt(w) < 0 else "[E] %s ansehen" % WAHL[w][gewaehlt(w) + 1][0]
	return "[E] Eure Kapitel ansehen"


func use(t: Array) -> void:
	match t[0]:
		"gast":
			if gast_art >= 0:
				var g: Array = GAESTE[gast_art]
				fk.gerede.sagt(gast.n, tr(g[0]) + ":\n" + tr(g[3]), 6.0)
				req_gast.rpc_id(1)
		"brett":
			main.tb_tab = 2
			main.open_overlay("tagebuch")
		_:
			if t[0] == "wahl" and int(t[1]) >= fertig():
				return
			main.open_overlay("fk_Kapitel")


func fill() -> void:
	kopf("KAPITEL", "Fünf Kapitel bis zum Mega-Baum. Nach jedem entscheidet ihr etwas fürs ganze Camp.")
	var zuletzt: bool = main.guistil.breitbild()  # Update 207: am Handy sieht man sonst nur den Knopf und muss zur Entscheidung rollen
	if not zuletzt:
		fk.rueckspulen.knopf(main.overlay_body)  # Update 168
	inhalt(main.overlay_body)
	if zuletzt:
		fk.rueckspulen.knopf(main.overlay_body)


func inhalt(ob: Control) -> void:
	var g: Node = main.guistil
	var einig := func() -> void:
		if main.players_node.get_child_count() > 1 and fertig() > 0:
			g.hinweis(ob, "Seid ihr euch einig, wird sofort gebaut. Sonst zählt 2 Minuten nach der ersten Stimme, was die meisten wollen.")
	if not g.breitbild():
		einig.call()
	var off := offen()
	var reihe := range(WAHL.size()).filter(func(w): return w < fertig())
	if off >= 0:
		reihe.erase(off)
		reihe.push_front(off)
	for w in reihe:
		g.leiste(ob, WAHL[w][0] if gewaehlt(w) < 0 else tr("Entschieden: %s") % tr(WAHL[w][gewaehlt(w) + 1][0]))
		var r: GridContainer = g.raster(ob, 2)
		for i in 2:
			_wahl_kachel(r, w, i)
		if g.breitbild() and w == reihe[0]:
			einig.call()
	g.leiste(ob, "Eure fünf Kapitel")
	var stapel: Node = g.raster(ob) if g.breitbild() else ob
	for k in 5:
		var da: bool = k < fertig()
		var dran: bool = k == fertig()
		var von := 5 * k + 1
		var txt := "Geschafft!" if da else ("Kommt später." if not dran else ("Geht den Waldweg bis zum Mega-Baum." if k == 4 else "Fällt den großen Wächter vor Zone %d." % (5 * k + 6)))
		var ka: PanelContainer = g.kachel(stapel, "f_pokal" if da else "f_buch", g.GOLD, "%d.  %s" % [k + 1, tr(NAMEN[k])], tr("Zone %d bis %d." % [von, von + 4]) + " " + tr(txt), [], "card_max" if da else ("card" if dran else "card_off"))
		if dran:
			var z := clampi(int(main.unlocked_zone) - von + 1, 0, 5)
			g.balken(g.spalte(ka), z, 5, tr("Zone %d von %d" % [z, 5]))
	g.leiste(ob, "Euer Ruhm")
	var st := ruhm()
	var naechster: int = RUHM_AB[mini(st, 4)]
	var kr: PanelContainer = g.kachel(ob, "f_stern", g.GOLD, "★".repeat(st) + "☆".repeat(5 - st), tr("Jeder Stern: eine Fahne am Kapitel-Pfahl und 5 % mehr Lohn für Aufträge. Berühmte Camps bekommen Besuch."), [])
	g.balken(g.spalte(kr), mini(ruhm_punkte(), naechster), naechster, "%d / %d" % [ruhm_punkte(), naechster])


func _wahl_kachel(r: Node, w: int, i: int) -> void:
	var g: Node = main.guistil
	var e: Array = WAHL[w][i + 1]
	var war := gewaehlt(w)
	var v := []
	for p in stimmen.get(w, {}):
		if int(stimmen[w][p]) == i:
			v.append(g.roh(main._pname(p)))
	var txt := tr(e[1]) + ("\n" + tr("Dafür: %s") % ", ".join(v) if not v.is_empty() else "")
	var kn := []
	if war < 0:
		kn = [["Das will ich", true, func(): req_stimme.rpc_id(1, w, i)]]
	elif war == i and stimmen.has(w):
		kn = [["So lassen", true, func(): req_stimme.rpc_id(1, w, i)]]
	elif war != i and w != IMMER:
		kn = [["Umbauen", true, func(): req_stimme.rpc_id(1, w, i), umbau_preis()]]
	elif w == IMMER:
		txt += "\n" + tr("Diese Entscheidung gilt für immer.") if war == i else ""
	var k: PanelContainer = g.kachel(r, "", g.GOLD, ("✓ " if war == i else "") + tr(e[0]), txt, kn, "card_max" if war == i else ("card" if war < 0 or w != IMMER else "card_off"))
	var b := TextureRect.new()
	b.texture = main.icon_tex("wahl_%d_%d" % [w, i])
	b.custom_minimum_size = Vector2(300, 130 if g.breitbild() else 170)
	b.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	b.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	b.set_meta("med", true)
	var sp: VBoxContainer = g.spalte(k)
	sp.add_child(b)
	sp.move_child(b, 0)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("kap", null)
	var uz: int = main.unlocked_zone
	var won: bool = main.won
	var wae = main.prog.get("waechter", null)
	var geld: float = main.money
	main.won = false
	main.unlocked_zone = 5
	main.prog["waechter"] = 5
	main.prog["kap"] = {"n": 0, "wahl": {}}
	if rechnen() != 0:
		f.append("kapitel zu früh")
	main.prog["waechter"] = 6
	if rechnen() != 1:
		f.append("kapitel 1 fehlt")
	_host(1.0)
	if fertig() != 1 or offen() != 0 or main.money <= geld:
		f.append("kapitel ende %s" % [main.prog.kap])
	var b0 := bonus()
	req_stimme(1, 0)  # noch nicht dran
	req_stimme(0, 5)
	if gewaehlt(1) != -1 or gewaehlt(0) != -1:
		f.append("wahl zu früh")
	req_stimme(0, 0)
	if main.players_node.get_child_count() == 1 and (gewaehlt(0) != 0 or bonus() - b0 < 0.029):
		f.append("wahl nicht gebaut")
	stimmen[1] = {987654: 1, 1: 0}  # einer ist mitten in der Abstimmung gegangen
	if main.players_node.get_child_count() == 1:
		var n0: int = main.prog.kap.n
		main.prog.kap.n = 5
		main.won = true
		_host(1.0)
		if gewaehlt(1) != 0 or not stimmen.is_empty():
			f.append("abstimmung hängt, wenn einer geht")
		main.prog.kap.wahl.erase("1")
		var gast: Node3D = main._spawn_player(79)  # einer steht nur herum: erst abwarten, dann zählt die Mehrheit
		stimmen[1] = {1: 1}
		frist[1] = FRIST
		_host(FRIST - ERINNERN + 1.0)
		if gewaehlt(1) != -1:
			f.append("abstimmung zu früh")
		_host(ERINNERN)
		if gewaehlt(1) != 1 or not stimmen.is_empty() or not frist.is_empty():
			f.append("abstimmung hängt, wenn einer nicht mitmacht")
		stimmen[1] = {1: 0, 79: 1}  # unentschieden beim Umbau: es bleibt
		frist[1] = 0.5
		_host(1.0)
		if gewaehlt(1) != 1 or not stimmen.is_empty():
			f.append("abstimmung unentschieden")
		gast.free()
		main.won = false
		main.prog.kap.n = n0
		main.prog.kap.wahl.erase("1")
	main.money = 0.0
	req_stimme(0, 1)
	if gewaehlt(0) == 1:
		f.append("umbau ohne geld")
	main.prog.kap = {"n": 4, "wahl": {"0": 1, "1": 1, "2": 1, "3": 0}}
	main.money = 1.0e30
	req_stimme(3, 1)
	if gewaehlt(3) != 0 or tempo_mult() < 1.03 or dmg_mult() < 1.02 or dmg_mult() > 1.14:
		f.append("wahl für immer")
	main.won = true
	if rechnen() != 5:
		f.append("kapitel 5")
	var saison: int = main.season
	main.season = 2
	neue_runde()
	main.won = false
	main.unlocked_zone = 1
	main.prog.erase("waechter")
	_host(1.0)
	if fertig() != 5 or rechnen() != 0 or gewaehlt(3) != 0 or not main.waechter.blockiert(3):
		f.append("neue runde %s" % [main.prog.kap])
	main.unlocked_zone = 5
	main.prog["waechter"] = 6
	_host(1.0)
	if fertig() != 5 or int(main.prog.kap.r) != 1:
		f.append("neue runde kapitel 1 %s" % [main.prog.kap])
	main.season = saison
	main.won = won
	main.unlocked_zone = uz
	main.money = geld
	stimmen.clear()
	for e in [["kap", alt], ["waechter", wae]]:
		if e[1] == null:
			main.prog.erase(e[0])
		else:
			main.prog[e[0]] = e[1]
	return f


func posen() -> void:
	var los := func(nm: String, von: Vector3, zu: Vector3, neig: float, tun: Callable) -> void:
		main.shot_posen.append([nm, func():
			main.open_overlay("")
			tun.call()
			sig = ""
			main._pose(node.to_global(von), node.to_global(zu), neig)])
	los.call("kapitel_anfang", Vector3(0.6, 0.1, -8.5), Vector3(0, 1.6, 0), 0.05, func():
		main.day_time = 0.45
		main.prog["kap"] = {"n": 1, "wahl": {}}
		main.prog["lustig"] = range(6))
	los.call("kapitel_voll", Vector3(-1.0, 0.1, -9.5), Vector3(0, 2.0, 0), 0.08, func():
		main.prog["kap"] = {"n": 5, "wahl": {"0": 0, "1": 0, "2": 1, "3": 1}}
		main.prog["lustig"] = range(31)
		main.prog["erf"] = range(18))
	los.call("kapitel_andere", Vector3(1.5, 0.1, -9.0), Vector3(0, 2.0, 0), 0.08, func():
		main.prog["kap"] = {"n": 4, "wahl": {"0": 1, "1": 1, "2": 0, "3": 0}})
	los.call("kapitel_nacht", Vector3(2.4, 0.1, -7.5), Vector3(1.4, 1.6, 0), 0.08, func(): main.day_time = 0.95)
	main.shot_posen.append(["kapitel_fenster", func():
		main.day_time = 0.45
		main.prog["kap"] = {"n": 1, "wahl": {}}
		main.open_overlay("fk_Kapitel")])
	main.shot_posen.append(["kapitel_film", func():
		main.open_overlay("")
		main.prog["kap"] = {"n": 2, "wahl": {"0": 0}}
		main.cfg.filme = true
		kapitel_ende(1)
		await get_tree().create_timer(7.6).timeout])
