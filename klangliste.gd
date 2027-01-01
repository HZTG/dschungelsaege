extends RefCounted
## Update 168 (w_17 "Keiner hat bisher alles angehört"): Einstellungen > Klang > "Alle Klänge anhören".
## Karte oben zum Durchklicken: anhören, dann gut, zu laut oder weg. Danach kommt von selbst der nächste Klang.
## Das Urteil liegt auf dem Gerät (main.cfg.toene {Klang: "gut" | "laut" | "weg"}) und gilt sofort, nur für diesen Spieler:
## main.play_sfx, hackton.gd (Säge, Umgebung) fragen db(). "zu laut" = 8 dB leiser, "weg" = stumm.
## Varianten vom selben Klang (hk_holz_0_1, hk_holz_2_0 ...) stehen als ein Eintrag da.

const LEISER := -8.0
const STUMM := -100.0
const URTEIL := [["gut", "Gut"], ["laut", "Zu laut"], ["weg", "Weg damit"]]
const NAMEN := {
	"chop": "Axt trifft Holz", "crit": "Volltreffer", "fall": "Baum fällt", "creak": "Baum knarzt", "hk_holz": "Hieb: das Holz", "hk_axt": "Hieb: die Axt", "hk_kern": "Volltreffer im Kern", "pf": "Perfekter Treffer (jeder Baum anders)",
	"br_mann": "Stimme: Mann", "br_frau": "Stimme: Frau", "br_hell": "Stimme: hell und fröhlich", "br_kind": "Stimme: Kind", "br_opa": "Stimme: Opa", "br_oma": "Stimme: Oma", "br_tief": "Stimme: tief", "br_brummig": "Stimme: brummig",
	"br_hektisch": "Stimme: hektisch", "br_verschlafen": "Stimme: verschlafen", "br_affe": "Stimme: Affe", "br_tier": "Stimme: kleines Tier", "br_waschbaer": "Stimme: Waschbär",
	"hk_krach": "Holz kracht", "hk_aechz": "Baum ächzt", "hk_sturz": "Baum stürzt", "hk_rumms": "Baum schlägt auf", "fa_bambus": "Bambus klappert hin", "fa_glas": "Kristallbaum zerspringt", "fa_blech": "Goldbaum scheppert", "fa_matsch": "Baum fällt in den Matsch", "fa_bruch": "Sprödes Holz bricht", "hk_auf": "Stamm aufheben", "hk_punkt": "Schwachstelle getroffen", "l_saege_leer": "Kettensäge im Leerlauf", "l_saege_voll": "Kettensäge gibt Gas", "l_saege_holz": "Kettensäge im Holz", "saege_an": "Kettensäge springt an",
	"st_hng": "Sturer Baum strengt sich an", "st_hmpf": "Sturer Baum ist beleidigt", "st_ohh": "Sturer Baum fällt um", "st_gaehn": "Sturer Baum gähnt", "st_kicher": "Sturer Baum kichert", "st_wusch": "Sturer Baum weicht aus", "st_patsch": "Sturer Baum fängt die Axt",
	"coin": "Münze", "buy": "Gekauft", "kasse": "Verkauft", "ping": "Hinweis", "pling": "Heller Hinweis", "perfekt": "Perfekt", "klingel": "Gewonnen", "funkeln": "Etwas Besonderes ist da", "fanfare": "Fanfare", "warnung": "Säge ist heiß", "ausruf": "Ausrufer", "bell": "Glocke", "glocke": "Große Glocke",
	"pop": "Fenster geht auf", "klack": "Klick auf Holz", "klopf": "Klopfen", "ratter": "Rattern", "rumpel": "Rumpeln", "ritsch": "Säge ritscht", "bumm": "Bumm", "knack": "Knacken", "raschel": "Laub raschelt", "wusch": "Wusch", "zisch": "Zischen", "dampf": "Dampf", "balg": "Blasebalg", "amboss": "Amboss", "scheppern": "Scheppern",
	"platsch": "Platsch", "plumps": "Plumps", "spritz": "Wasser spritzt", "biss": "Reinbeißen", "boing": "Boing", "klatsch": "Klatschen", "slap": "Klaps", "herz": "Streicheln",
	"step_gras": "Schritt im Gras", "step_erde": "Schritt auf Erde", "step_holz": "Schritt auf Holz", "saege_zug": "Säge anziehen", "saege_stotter": "Säge stottert", "saege_heult": "Säge heult auf", "bw_saege": "Säge auf der Baustelle",
	"bird": "Vogel", "quak": "Frosch", "huhu": "Eule", "kicher": "Affe kichert", "schnatter": "Affe schnattert", "huiii": "Affe ruft Huiii", "quiek": "Ferkel quiekt", "grunz": "Ferkel grunzt", "schnurr": "Katze schnurrt", "wuff": "Schattenhund bellt", "pfiff": "Pfiff",
	"bongo": "Bongo", "conga": "Conga", "holzblock": "Holzblock", "becken": "Becken", "rassel": "Rassel", "schelle": "Schelle", "pluck": "Gitarre zupft", "marimba": "Marimba", "kontrabass": "Kontrabass",
	"feuerzeug": "Feuerzeug", "ziehen": "Pfeife ziehen", "pusten": "Pusten", "husten": "Husten",
	"z_wind": "Windstoß", "z_tropf": "Tropfen", "z_summ": "Summen im Wald", "z_laub": "Blätter wehen", "z_kling": "Kristall klingt", "z_grollen": "Fernes Grollen", "z_grille": "Grille", "sz_horn": "Tiefes Horn", "sz_wal": "Wolkenwal singt", "sz_schnarch": "Riese schnarcht", "gast_schnarch": "Gast schnarcht", "schief": "Schiefer Ton", "sz_stern": "Sterne klingen",
	"bett_blaetter": "Umgebung: Blätter", "bett_wasser": "Umgebung: Wasser", "bett_wind": "Umgebung: Wind", "bett_glut": "Umgebung: Glut", "bett_nacht": "Umgebung: Nacht",
	"ei_trompete": "Affe übt Trompete", "ei_wehwah": "Pechposaune", "ei_mond": "Mondklang",
	"donner": "Donner", "huhn": "Huhn gackert", "kueken": "Küken piept", "ente": "Ente schnattert", "tapir": "Tapir pfeift", "kapi": "Kapi grummelt", "biber": "Biber nagt", "fledermaus": "Fledermäuse flattern",
	"summ": "Biene summt", "specht": "Specht klopft", "kuckuck": "Kuckuck ruft", "hammer": "Hammer auf Nagel", "kiste": "Kiste wird abgestellt", "tuer": "Tür geht auf", "fass": "Leeres Fass", "wuerfel": "Würfel rollen",
	"stein": "Spitzhacke auf Stein", "erz": "Erz klingt", "erde": "Spaten in der Erde", "schnee": "Schnee knirscht", "kette": "Kette rasselt", "step_schnee": "Schritt im Schnee", "step_sand": "Schritt im Sand", "step_stein": "Schritt auf Stein",
	"blubber": "Topf blubbert", "schluck": "Trinken", "angel": "Angel auswerfen", "schwung": "Großer Schwung", "papier": "Papier raschelt", "stoff": "Stoff und Leder", "schere": "Schere schneidet", "geldregen": "Beutel voller Münzen",
	"kamera": "Kamera macht ein Foto", "prost": "Krüge stoßen an", "ticktack": "Uhr tickt", "spieluhr": "Spieluhr", "trillerpfeife": "Trillerpfeife", "applaus": "Applaus", "rakete": "Rakete steigt", "feuerwerk": "Feuerwerk platzt",
	"hupe": "Hupe vom Laster", "bahn_puff": "Zug schnauft", "bahn_zisch": "Zug lässt Dampf ab", "bahn_pfiff": "Zug pfeift", "l_motor": "Laster brummt", "l_feuer": "Lagerfeuer knistert", "l_bach": "Bach plätschert", "l_fall": "Wasserfall rauscht",
	"l_rad": "Wasserrad dreht sich", "l_werk": "Sägewerk läuft", "l_regen": "Regen", "l_bienen": "Bienenstock", "thema": "Lied der Dschungelsäge", "thema_gross": "Großer Moment", "thema_kurz": "Neue Zone", "waldmusik": "Waldmusik",
}
static var auf := false
static var nr := 0
static var spieler: AudioStreamPlayer


## "hk_holz_0_2" -> "hk_holz", "kontrabass2" -> "kontrabass"
static func stamm(k: String) -> String:
	while k.length() > 1 and (k[-1].is_valid_int() or k[-1] == "_"):
		k = k.left(-1)
	return k


## Zuschlag in dB nach dem Urteil dieses Spielers
static func db(main: Node, k: String) -> float:
	var t: Dictionary = main.cfg.toene
	if t.is_empty():
		return 0.0
	return {"laut": LEISER, "weg": STUMM}.get(t.get(stamm(k), ""), 0.0)


static func liste(main: Node) -> Array:
	var out := []
	for k in main.sfx.keys() + (main.hg.ton.betten.keys() if main.hg.ton else []).filter(func(b): return not b.begins_with("pad_")).map(func(b): return "bett_" + b) + ["waldmusik"]:
		var s := stamm(k)
		if not s in out:
			out.append(s)
	out.sort_custom(func(a, b): return reihe(a) < reihe(b))
	return out


static func reihe(k: String) -> int:
	var i := NAMEN.keys().find(k)
	return i if i >= 0 else 999


static func anhoeren(main: Node, k: String) -> void:
	var wahl: Array = main.sfx.keys().filter(func(x): return stamm(x) == k)
	var st: AudioStream = main.sfx[wahl.pick_random()] if not wahl.is_empty() else main.hg.ton.betten.get(k.trim_prefix("bett_"))
	if k == "waldmusik":
		st = preload("res://waldmusik.gd").buendel("sonnig")
	if st == null:
		return
	if spieler == null or not is_instance_valid(spieler):
		spieler = AudioStreamPlayer.new()
		spieler.process_mode = Node.PROCESS_MODE_ALWAYS  # das Fenster liegt oft über der Pause
		main.add_child(spieler)
	spieler.stream = st
	spieler.volume_db = -4.0 + linear_to_db(maxf(0.001, main.klang_regler(k))) + float(main.MELDE_LEISE.get(k, 0.0)) + maxf(LEISER, db(main, k))
	var satz := k.begins_with("br_")  # eine Datei mit vielen Sätzen: irgendwo anfangen
	spieler.play(preload("res://brabbeln.gd").STELLEN[k][randi_range(2, 9)][0] if satz else 0.0)
	if satz or st is AudioStreamWAV and st.loop_mode != AudioStreamWAV.LOOP_DISABLED or st is AudioStreamOggVorbis and st.loop or st is AudioStreamSynchronized:  # Dauer-Klang: vier Sekunden reichen
		var p := spieler
		main.get_tree().create_timer(4.0, true, false, true).timeout.connect(func():
			if is_instance_valid(p) and p.stream == st:
				p.stop())


static func urteilen(main: Node, k: String, u: String) -> void:
	var t: Dictionary = main.cfg.toene.duplicate()
	t[k] = u
	main.cfg.toene = t
	main._save_settings()


## Zum Weitergeben: die drei Listen als Text
static func bericht(main: Node) -> String:
	var z := PackedStringArray(["Klang-Liste"])
	for u in URTEIL + [["", "Noch nicht angehört"]]:
		var l: Array = liste(main).filter(func(k): return str(main.cfg.toene.get(k, "")) == u[0])
		z.append("%s (%d): %s" % [u[1], l.size(), ", ".join(PackedStringArray(l.map(func(k): return "%s [%s]" % [NAMEN.get(k, k), k])))])
	return "\n".join(z)


static func fuellen(main: Node, body: Node) -> void:
	var g: Node = main.guistil
	if not auf:
		g.kachel(body, "radio", g.GOLD, "Alle Klänge anhören", "Hör dir jeden Klang einmal an und sag nur: gut, zu laut oder weg damit. Es gilt sofort und nur für dich.", [["Los geht's", true, func():
			auf = true
			main._fill_overlay()]], "card", -1, true)
		return
	var l := liste(main)
	if l.is_empty():
		g.hinweis(body, "Hier gibt es gerade keine Klänge.")
		return
	nr = posmod(nr, l.size())
	var k: String = l[nr]
	var neu := func(i: int):
		nr = posmod(i, l.size())
		main._fill_overlay()
		anhoeren(main, l[nr])
	var v: VBoxContainer = g.blatt(body, "card_max")
	g.absatz(v, "[center][b]%s[/b]\nKlang %d von %d[/center]" % [main.tr(NAMEN.get(k, k)), nr + 1, l.size()], 24)
	var r := HBoxContainer.new()
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	r.add_theme_constant_override("separation", 8)
	v.add_child(r)
	g.knopf(r, "Zurück", true, neu.bind(nr - 1))
	g.knopf(r, "Anhören", true, func(): anhoeren(main, k))
	g.knopf(r, "Weiter", true, neu.bind(nr + 1))
	var r2 := HBoxContainer.new()
	r2.alignment = BoxContainer.ALIGNMENT_CENTER
	r2.add_theme_constant_override("separation", 8)
	v.add_child(r2)
	for u in URTEIL:
		var b: Button = g.knopf(r2, u[1], true, func():
			urteilen(main, k, u[0])
			neu.call(nr + 1))
		b.custom_minimum_size.x = 170.0
		b.theme_type_variation = "AnKnopf" if str(main.cfg.toene.get(k, "")) == u[0] else ""
	var fertig: int = l.filter(func(x): return main.cfg.toene.has(x)).size()
	g.balken(body, fertig, l.size(), "%d von %d gehört" % [fertig, l.size()])
	var r3 := HBoxContainer.new()
	r3.add_theme_constant_override("separation", 8)
	body.add_child(r3)
	var kb: Button = g.knopf(r3, "Liste kopieren", true, func(): pass)
	kb.pressed.connect(func():
		DisplayServer.clipboard_set(bericht(main))
		kb.text = "Kopiert!")
	g.knopf(r3, "Alle Urteile löschen", fertig > 0, func():
		main.cfg.toene = {}
		main._save_settings()
		main._fill_overlay())
	g.knopf(r3, "Liste zu", true, func():
		auf = false
		main._fill_overlay())
	var ra: GridContainer = g.raster(body, 3)
	for i in l.size():
		var u := str(main.cfg.toene.get(l[i], ""))
		var b: Button = main._btn(ra, "%s%s" % [{"gut": "✓ ", "laut": "▼ ", "weg": "✕ "}.get(u, ""), main.tr(NAMEN.get(l[i], l[i]))], true, neu.bind(i))
		b.theme_type_variation = "SmallButton"
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.clip_text = true


static func selbsttest(main: Node) -> Array:
	var f := []
	var alt: Dictionary = main.cfg.toene
	main.cfg.toene = {"chop": "weg", "hk_holz": "laut", "bird": "gut"}
	if db(main, "chop") > -50.0 or db(main, "hk_holz_0_2") != LEISER or db(main, "bird") != 0.0 or db(main, "coin") != 0.0 or stamm("kontrabass2") != "kontrabass":
		f.append("klangliste urteil")
	if not "Weg damit" in bericht(main):
		f.append("klangliste bericht")
	main.cfg.toene = alt
	return f + namen_pruefen()


## Runde 201: fünf Klänge hießen so, wie es gar keinen gibt, und blieben still. Sucht in den Quelltexten (im fertigen Spiel gibt es keine)
static func namen_pruefen() -> Array:
	var f := []
	var gibt := {"ei_trompete": 1, "chop": 1, "crit": 1, "creak": 1}
	gibt.merge(preload("res://klaenge/liste.gd").LISTE)
	var ruf := RegEx.create_from_string("(play_sfx|\\bton)\\((\"[a-z0-9_]+\"(?: if [^,]+ else \"[a-z0-9_]+\")?)[,)]")
	var wort := RegEx.create_from_string("^\"([a-z0-9_]+)\"(?:.* else \"([a-z0-9_]+)\")?$")
	for datei in DirAccess.get_files_at("res://"):
		if not datei.ends_with(".gd"):
			continue
		for r in ruf.search_all(FileAccess.get_file_as_string("res://" + datei)):
			var w := wort.search(r.get_string(2))
			for n in [w.get_string(1), w.get_string(2)] if w else []:
				if n != "" and not gibt.has(n) and not stamm(n) in NAMEN and not "sfx.has(\"%s\")" % n in r.get_string(2):
					f.append("klangliste: %s spielt %s, das gibt es nicht" % [datei, n])
	return f
