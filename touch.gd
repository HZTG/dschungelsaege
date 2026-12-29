extends Control
## Handy-Steuerung (Update 151, Adrian: "Mach das Spiel komplett Handy kompatibel ... das man wechseln kann zwischen so oben und normal").
## Links entsteht der Joystick, wo der Daumen hinkommt. Rechts wischen dreht den Blick, die Knöpfe zeigt die Lage (Spiel, Bauen, Foto, Fenster).
## Jeder Knopf schickt dieselbe Aktion, Taste oder Maustaste wie am PC, deshalb funktioniert alles Neue ohne eigenen Handy-Code.
## Jeder Finger zählt einzeln: laufen, umschauen und hacken gehen gleichzeitig.

const GERAET := 77          # Kennung unserer eigenen Maus-Ereignisse
const TIPP := 78            # Tippen des zweiten Fingers auf die Anzeige: kein Knopf, darf nicht bauen oder knipsen
const JOY_R := 82.0
const RENNEN := 1.3         # so weit über den Rand gezogen (mal JOY_R) heißt rennen
const MIT := 1.6            # ab hier (mal JOY_R) wandert der Kreis mit dem Daumen mit
const WISCH := 1.7          # Blick-Tempo gegenüber der Maus
const WISCH_TEMPO := Vector2(120, 1500)  # Punkte pro Sekunde: so langsam wischen zielt genau, so schnell dreht weit
const WISCH_KRAFT := Vector2(0.55, 1.45) # so viel vom Blick-Tempo gilt dann
const DAUMEN_RUHT := 14.0   # auf einem Knopf: erst so weit gewischt dreht den Blick, der Daumen liegt nie ganz still
const TIPPEN_MS := 450      # kürzer auf der Axt = getippt: sie hackt von allein weiter. Runde 214: 300 war zu knapp, bei wenig Bildern zählt ein Tipp länger
const TIPPEN_WEIT := 70.0   # der Daumen darf dabei verrutschen
const JOY_LEER := 0.1       # so nah an der Mitte passiert nichts
const JOY_VOLL := 0.7       # ab hier (mal JOY_R) läuft man mit vollem Tempo
const NEBEN := Vector2(-9, -9)  # Klick ohne Ort: trifft keinen Knopf der Anzeige
const HOLZ := Color(0.24, 0.15, 0.07, 0.62)
const RAND := Color(0.86, 0.64, 0.3, 0.9)
const AN := Color(1.0, 0.78, 0.25, 0.92)
const UNTER_KNOEPFEN := 94.0 # hier hören die Knöpfe oben rechts auf: erst darunter liegen Tafeln und Meldungen
const TISCH_Y := -108.0      # Knöpfe in der Glücks-Halle: gleich über der Leiste, der Tisch bleibt frei
const REIHE := 88.0          # Abstand der Knöpfe oben rechts
const WAFFE := Vector2(-160, -284)
const BENUTZEN := Vector2(-258, -180)
const RUCKSACK := Vector2(304, -70)  # Runde 214 (Adrian: "Auf dem Handy find ich den Rucksack Garnicht"): links neben der Leiste, rechts vom Lauf-Daumen
const KACHEL := Vector2(168, 136)
const HILFE := [["Links ziehen", "laufen, ganz weit ziehen heißt rennen"], ["Rechts wischen", "umschauen"], ["Axt", "einmal antippen, dann hackst du weiter, auch am nächsten Baum. Aufhören: weggehen, oder den Knopf lange halten und loslassen"], ["Benutzen", "reden, kaufen, aufheben. Er wird groß und hell, wenn vor dir etwas ist"],
	["Ansicht", "der Knopf oben rechts wechselt: von hinten, durch deine Augen, von oben. Er zeigt, was als Nächstes kommt"], ["Tafel", "Helfer, Preise, Kurier und Heimweg"], ["Rucksack", "links neben der Leiste. Ein roter Punkt heißt: Da ist etwas Neues drin"], ["Mehr", "Bauen, Kamera, Werte und alles andere"], ["Leiste", "antippen nimmt es in die Hand, noch mal antippen benutzt es"]]
const TIPPS := ["Tipp: Oben rechts wechselst du die Ansicht: [Ich-Sicht], [Von oben] und [Von hinten]. Von oben hackt deine Axt von allein, sobald du vor einem Baum stehst.",
	"Tipp: Tipp einmal auf die Axt, dann hackt sie von allein weiter. Du kannst dich dabei umschauen, und am nächsten Baum geht es gleich weiter.",
	"Tipp: Dreht sich der Blick zu schnell oder zu langsam? In den Einstellungen gibt es Wisch-Tempo und Knopf-Größe.",
	"Tipp: Zieh den Joystick weit über den Rand, dann rennst du.",
	"Tipp: Der Rucksack ist unten links neben der Leiste. Unter [Mehr] liegen Bauen, Kamera, Werte, Team und alles andere."]
const TUT := ["act", "maus", "taste", "tu", "bleibt"]  # was ein Knopf tun kann
const SICHTEN := [["Von hinten", "helfer0"], ["Ich-Sicht", "t_krit"], ["Von oben", "pc_ausguck"]]  # der Reihe nach
const RUHIG := ["rucksack", "axtwurf", "haken", "helfer", "stamm", "waffe"]
## Was auf dem Benutzen-Knopf steht: das Tuwort aus dem Hinweis ("Mit Opa reden" -> Reden). Jedes braucht seinen Eintrag in en.json
const WORTE := ["Kaufen", "Verkaufen", "Reden", "Aufheben", "Einsteigen", "Aussteigen", "Öffnen", "Lesen", "Ansehen", "Streicheln", "Hinsetzen", "Nehmen", "Einlagern", "Abladen", "Hochklettern", "Klettern", "Runterklettern", "Läuten", "Drehen",
	"Bauen", "Ausbauen", "Weiterbauen", "Mithämmern", "Hämmern", "Pflanzen", "Ernten", "Gießen", "Füttern", "Spielen", "Mitspielen", "Schieben", "Absetzen", "Abstellen", "Anpacken", "Ziehen", "Packen", "Laden", "Wecken", "Schnitzen", "Schmieden",
	"Pflegen", "Verbessern", "Anzünden", "Handeln", "Plaudern", "Zuhören", "Anklopfen", "Klingeln", "Winken", "Zurückwinken", "Tanzen", "Klatschen", "Schauen", "Rutschen", "Werfen", "Fangen", "Pumpen", "Kurbeln", "Mitkurbeln", "Reisen",
	"Verwandeln", "Aufsetzen", "Aufstehen", "Weglegen", "Loslassen", "Sägen", "Ansetzen", "Sprengen", "Ritzen", "Aussuchen", "Wechseln", "Versteigern", "Hinstellen", "Legen", "Trommeln", "Umrühren", "Auspacken", "Ausruhen", "Knacken", "Springen", "Weiter", "Mitfahren", "Schießen",
	"Absteigen", "Mitsingen", "Mitziehen", "Mittanzen", "Mitschnitzen", "Weiterschnitzen", "Bowlen", "Mitbowlen", "Setzen", "Steigen", "Aufsteigen", "Reiten", "Raten", "Graben", "Duschen", "Annehmen", "Abholen", "Mitnehmen", "Pflücken", "Schütteln", "Drücken",
	"Klopfen", "Kitzeln", "Kraulen", "Anstupsen", "Antippen", "Anschieben", "Anfeuern", "Anschauen", "Hochheben", "Aufschlagen", "Aufdecken", "Ablesen", "Angeln", "Schlagen", "Zuschlagen", "Stampfen", "Schleifen", "Veredeln", "Einbauen", "Einstellen",
	"Einpacken", "Aufstellen", "Umstellen", "Auswerfen", "Trinken", "Essen", "Probieren", "Lernen", "Starten", "Spenden", "Tauschen", "Rufen", "Suchen", "Liefern", "Freischlagen"]
const LAUFEN := ["move_left", "move_right", "move_forward", "move_back"]

var main: Node
var finger := {}            # Finger -> {"art": "joy"|"knopf"|"blick", "b": Knopf}
var knoepfe: Array = []     # was gerade zu sehen ist
var gehalten := {}          # Knöpfe, die an bleiben (Schleichen, Lupe, Namen)
var rufen := false          # Update 216: dort stehen gerade die Sprüche (zeigen.gd)
var mehr := false           # das Feld mit allen übrigen Knöpfen ist offen
var erklaert := false       # [Mehr > Was ist das?]: Antippen erklärt, statt zu benutzen (am PC [Alt] halten)
var erklaer_ort := Vector2.INF
const FINGER_R := 48.0         # 9 mm: auch kleine Knöpfe hören auf so eine große Fläche (main.FINGER)
const AXT_RAND := 26.0         # die Axt trifft man auch blind: so weit daneben zählt noch
const LANG_MS := 500           # w_15: so lange still halten, dann wird das Ding unter dem Finger erklärt
const LANG_BLEIBT_MS := 2500   # so lange bleibt das Kärtchen nach dem Loslassen stehen
const LANG_WACKELN := 14.0     # weiter gewischt = umschauen
var lang := false
var lang_bis := 0
var letzte_lage := ""
var maus_weg := false       # die nachgemachte Maus gehört zu einem unserer Finger
var joy := Vector2.ZERO
var joy_mitte := Vector2.ZERO
var joy_ort := Vector2.ZERO
var acc := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR  # sonst Striche an den Buchstaben
	draw.connect(_malen)


# ================================================================ Lage und Knöpfe

func lage() -> String:
	var m = main
	if not m.in_game or m.local_player == null or (m.film and m.film.an) or (m.anfang and m.anfang.aktiv()) or (m.menues and is_instance_valid(m.menues.lade_ebene)):
		return ""
	if m.overlay_kind != "":
		return "karte" if m.karte and m.karte.offen else "fenster"
	if m.build_mode:
		return "bauen"
	if m.funktionen and m.funktionen.fotos.oben:
		return "foto"
	if m.funktionen and m.funktionen.bandheld.spiele:
		return "band"
	if m.funktionen and m.funktionen.schattentheater.spiele:
		return "schatten"
	if m.funktionen and m.funktionen.viersaiten.wer:
		return "vier"
	if m.funktionen and m.funktionen.feld.wer:
		return "feld"
	return "spiel" if m.local_player._playing() and m.finale.flug_t < 0.0 else "warten"


## Knopf: Ecke ("ru" rechts unten ...), Abstand von ihr, Radius, Aufschrift, Bild, was er tut (act, maus, taste, tu)
func _k(id: String, ecke: String, ort: Vector2, r: float, text: String, bild: String, was: Dictionary) -> Dictionary:
	var ab := Vector2(size.x if ecke[0] == "r" else (size.x * 0.5 if ecke[0] == "m" else 0.0), size.y if ecke[1] == "u" else 0.0)
	var b := {"id": id, "p": ab + ort, "r": r, "text": text, "bild": bild}
	b.merge(was)
	if ecke in ["ru", "lu"]:
		b["daumen"] = true
	return b


func _saiten() -> Array:
	return range(4).map(func(i): return _k("band%d" % i, "lu" if i < 2 else "ru", Vector2([92, 262, -262, -92][i], [-196, -104, -104, -196][i]), 82, "", "", {"taste": [KEY_D, KEY_F, KEY_J, KEY_K][i], "farbe": main.funktionen.bandheld.BAHN.FARBEN[i]}))


func _liste(wo: String) -> Array:
	match wo:
		"spiel":
			return _spiel() if mehr else _daumen(_spiel())
		"bauen":
			return _daumen(_bauen())
		"foto":
			return _foto()
		"band":  # Update 184: vier große bunte Felder, für jeden Daumen zwei
			var l := [_k("zurueck", "lo", Vector2(58, 56), 42, "Aufhören", "kn_zurueck", {"taste": KEY_ESCAPE})]
			if main.funktionen.bandwahl.da():  # Runde 207: zwischen zwei Liedern drei große Tasten statt der Felder
				if main.funktionen.bandwahl.bereit_zum_druecken():
					for i in 3:
						var kn: Array = main.funktionen.bandwahl.KNOPF[i]
						l.append(_k("wahl%d" % i, "mu", Vector2((i - 1) * 236, -92), 80, kn[0], kn[1], {"tu": main.funktionen.bandwahl.druecken.bind(i), "kachel": Vector2(222, 132), "hell": true}))
					l.append(_k("wahl3", "mu", Vector2(0, -212), 60, main.funktionen.bandwahl.um_text(), "f_pokal", {"tu": main.funktionen.bandwahl.umschalten, "kachel": Vector2(458, 92)}))
				if main.funktionen.bandzettel.da():   # Runde 219
					l.append(_k("zettel", "ru", Vector2(-112, -262), 60, "Spielen wir!", "f_brief", {"tu": main.funktionen.bandzettel.druecken, "kachel": Vector2(190, 104), "hell": true}))
				if main.funktionen.bandsprung.da():
					l.append(_k("sprung", "lu", Vector2(112, -262), 60, "Ins Publikum springen", "kn_springen", {"tu": main.funktionen.bandsprung.druecken, "kachel": Vector2(190, 104), "hell": true}))
				return l
			l.append_array(_saiten())
			if main.funktionen.bandheld.harz_da():
				l.append(_k("harz", "ru", Vector2(-92, -346) if main.funktionen.bandheld.wer.size() < 4 else Vector2(-262, -256), 52, "Harz", "", {"tu": main.funktionen.bandheld.harz, "hell": true}))
			if main.funktionen.bandhaare.da():   # Runde 219
				l.append(_k("haare", "lu", Vector2(92, -346) if main.funktionen.bandheld.wer.size() < 4 else Vector2(262, -256), 52, "Haare", "", {"tu": main.funktionen.bandhaare.schuetteln, "hell": true}))
			return l
		"schatten":  # Update 213: zehn Figuren unten, rechts die große Taste für Maul, Flügel und Ohren. Wischen bewegt die Hände
			var th: Node = main.funktionen.schattentheater
			var i: int = maxi(th.platz(main._my_id()), 0)
			var mein: int = int(th.hand[i].f)
			var l := [_k("zurueck", "lo", Vector2(58, 56), 42, "Aufhören", "kn_zurueck", {"taste": KEY_ESCAPE}),
				_k("bewegen", "ru", Vector2(-104, -236), 84, th.FIGUR[th.REIHE[mein]][3], "sh_" + th.REIHE[mein], {"taste": KEY_SPACE, "hell": true}),
				_k("umdrehen", "ru", Vector2(-254, -196), 48, "Umdrehen", "kn_drehen", {"tu": th.umdrehen}),
				_k("groesser", "lu", Vector2(76, -290), 48, "Größer", "", {"tu": th.naeher.bind(1.0)}),
				_k("kleiner", "lu", Vector2(76, -178), 48, "Kleiner", "", {"tu": th.naeher.bind(-1.0)})]
			if th.st.m == "frei":
				l.append(_k("stueck", "ro", Vector2(-70, 62), 50, "Stück", "f_buch", {"tu": th.stueck_los, "hell": true}))
			var weit := minf(104.0, (size.x - 40.0) / th.REIHE.size())
			for k in th.REIHE.size():
				l.append(_k("figur%d" % k, "mu", Vector2((k - 4.5) * weit, -62), weit * 0.45, "", "sh_" + th.REIHE[k], {"tu": th.figur_waehlen.bind(k), "hell": k == mein}))
			return l
		"vier":  # Runde 215: dieselben vier Felder bei Straßenmusik und Vogelband
			return [_k("zurueck", "lo", Vector2(58, 56), 42, "Aufhören", "kn_zurueck", {"taste": KEY_ESCAPE})] + _saiten()
		"feld":  # Runde 215: Seifenkiste, Malen, Stille Post, Riesen-Kostüm
			return [_k("zurueck", "lo", Vector2(58, 56), 42, "Aufhören", "kn_zurueck", {"taste": KEY_ESCAPE})] + main.funktionen.feld.wer.finger(self)
		"karte":
			return [_zurueck(), _k("plus", "ru", Vector2(-74, -290), 44, "+", "", {"maus": MOUSE_BUTTON_WHEEL_UP, "mitte": true}),
				_k("minus", "ru", Vector2(-74, -184), 44, "-", "", {"maus": MOUSE_BUTTON_WHEEL_DOWN, "mitte": true}),
				_k("zumir", "ru", Vector2(-74, -74), 44, "Zu mir", "u_ziel", {"taste": KEY_SPACE})]
		"fenster":
			return [_zurueck()]
		"warten":
			var l := [_zurueck()]
			if main.finale.flug_t >= 0.0 or (main.freunde and main.freunde.spec_pid != 0):
				l = [_k("weiter", "ru", Vector2(-80, -80), 48, "Weiter", "kn_fertig", {"taste": KEY_SPACE})]
			elif main.schmiede2 and main.schmiede2.aktiv() and main.schmiede2.phase in ["esse", "amboss"]:  # Tippen irgendwohin geht auch
				l.append(_axt("Hämmern" if main.schmiede2.phase == "amboss" else "Blasebalg", "hammer", {"maus": MOUSE_BUTTON_LEFT}))
			return l
	return []


func _zurueck() -> Dictionary:
	return _k("zurueck", "lo", Vector2(58, 56), 42, "Zurück", "kn_zurueck", {"taste": KEY_ESCAPE})


func _axt(text: String, bild: String, was: Dictionary) -> Dictionary:
	was["blick"] = true
	return _k("axt", "ru", Vector2(-110, -120), 72, text, bild, was)


## Knöpfe am Daumen, so groß wie eingestellt. Oben und in der Mitte bleibt alles gleich, dort liegen Kompass und Leiste daneben
func _daumen(l: Array) -> Array:
	var k := clampf(float(main.cfg.knopf) / 100.0, 0.8, 1.3)
	var weit := 1.0 + (k - 1.0) * 0.6  # Abstände wachsen weniger mit, sonst rutscht alles vom Daumen weg
	for b in l:
		var ecke := Vector2(size.x if b.p.x > size.x * 0.5 else 0.0, size.y)
		if b.get("daumen", false):
			b.p = ecke + (b.p - ecke) * (maxf(1.0, weit) if ecke.x == 0.0 else weit)  # links liegt der Joystick daneben
			b.r *= k
	return l


## Tuwort aus dem Hinweis zum Ding vor einem
func wort(hinweis: String) -> String:
	var t := hinweis.get_slice("[E]", 1) if "[E]" in hinweis else ""
	for ende in [":", "(", "[", "!", ".", ",", "   "]:
		t = t.get_slice(ende, 0)
	for w in Array(t.strip_edges().split(" ", false)):
		var gross: String = str(w).substr(0, 1).to_upper() + str(w).substr(1)
		if gross in WORTE:
			return gross
	return "Benutzen"


func ansicht() -> int:
	return 2 if main.cfg.oben else int(main.cfg.ich)


## In der Glücks-Halle ist es für die Kamera hinter der Figur zu eng: dort gibt es nur Ich-Sicht und von oben
func _naechste() -> int:
	var n := (ansicht() + 1) % SICHTEN.size()
	return 1 if n == 0 and halle_ich else n


func ansicht_weiter() -> void:
	ansicht_setzen(_naechste())


func ansicht_setzen(n: int) -> void:
	if n == 2:  # von oben hackt sie sowieso von allein
		main.local_player.weiter = false
	main.cfg.ich = n == 1
	main.sicht_oben(n == 2)  # speichert auch
	_sicht_folgen()
	acc = 0.0


## Kurz vibrieren. Runde 212: nur noch beim Kaufen und nur, wenn man es einschaltet, beim Hacken und Fällen nie
const SPUERE := {"kauf": [35, 0.5]}  # Millisekunden, Stärke
var gespuert := ""         # für die Prüfung
func spueren(was: String) -> void:
	if not main.cfg.vibr_kauf:
		return
	gespuert = was
	Input.vibrate_handheld(SPUERE[was][0], SPUERE[was][1])


func _oben(platz: int) -> Vector2:
	return Vector2(-50 - platz * REIHE, 46)


func _spiel() -> Array:
	var m = main
	var w: int = m.hotbar.wahl
	var kn_mehr := _k("mehr", "ro", _oben(1), 36, "Mehr", "kn_mehr", {"tu": func():
		mehr = not mehr
		rufen = false, "hell": mehr})
	if mehr:
		return _mehr() + [kn_mehr]
	var z: Array = m.interact.ziel
	var da: bool = not z.is_empty()
	var gross: bool = da and m.interact.geht and not "ritzen" in z  # hell nur, wenn Drücken auch etwas tut.  Namen ritzen geht an jedem Baum: da soll die Axt vorne sein
	var affe := _affe_nah()
	var naechste: Array = SICHTEN[_naechste()]
	var l := [_axt("Axt" if w == 0 else ("Waffe" if w == 1 else "Benutzen"), ("tool%d" % m.tool_m(m.tool_tier())) if w == 0 else ("wurfbeil" if w == 1 else "item_" + m.hotbar.item_dran()), {"act": "chop", "maus": MOUSE_BUTTON_LEFT}),
		_k("springen", "ru", Vector2(-240, -62), 42, "Springen", "kn_springen", {"act": "jump"}),
		_k("benutzen", "ru", BENUTZEN, 58 if gross else 42, wort(m.interact.text), "kn_benutzen", {"act": "interact", "hell": gross, "blass": not da}),
		_k("schleichen", "lu", Vector2(306, -234), 34, "Schleichen", "kn_schleichen", {"act": "schleichen", "bleibt": true, "blass": not affe}),
		_k("menue", "ro", _oben(0), 36, "Menü", "f_zahnrad", {"taste": KEY_ESCAPE}), kn_mehr,
		_k("tafel", "ro", _oben(2), 36, "Tafel", "ht_tafel", {"act": "holztafel"}),
		_k("karte", "ro", _oben(3), 36, "Karte", "ht_karte", {"act": "weltkarte"}),
		_k("sicht", "ro", _oben(4), 36, naechste[0], naechste[1], {"tu": ansicht_weiter})]
	if _eigene_kamera():  # am Steuer rutschte die Kamera damit in die eigene Figur
		l.pop_back()
	if m.players_node.get_child_count() > 1 or m.funktionen.zeigen.alle:  # Update 216 (alle: Prüfbilder): zeigen und kurze Sprüche, sobald Freunde da sind
		l.append(_k("rufen", "ro", _oben(5), 36, "Rufen", "f_sprechen", {"tu": rufen_auf}))
	if m.funktionen and m.funktionen.antwort.offen():   # Runde 219: die Antworten stehen gleich über dem Joystick, dort braucht der Daumen Platz
		l = l.filter(func(b): return b.id != "schleichen")
	l[0]["hell"] = m.local_player.weiter
	var bag := _k("rucksack", "lu", RUCKSACK, 46, "Rucksack", "f_rucksack", {"act": "inventory", "punkt": m.funktionen.gepaeck.neues(), "hell": rucksack_zeigen})
	bag.erase("daumen")  # bleibt neben der Leiste, die auch nicht mitwächst
	l.append(bag)
	if (m.hotbar.hat_waffe() and (affe or (m.affen and m.affen.hand != ""))) or (m.bauwerk and m.bauwerk.park.schnitzt):
		l.append(_k("waffe", "ru", WAFFE, 36, "Waffe", "wurfbeil", {"act": "shoot", "maus": MOUSE_BUTTON_RIGHT, "blick": true}))
	if int(m.carry.get(m._my_id(), 0)) > 0:
		l.append(_k("stamm", "ru", Vector2(-58, -252), 36, "Stamm", "st_holzlager", {"act": "stamm"}))
	if not m.aim_info.is_empty() and not m.prog.get("hw", []).is_empty():
		l.append(_k("helfer", "ru", Vector2(-262, -308), 34, "Helfer", "helfer0", {"act": "ping"}))
	if m.unlocked_zone >= 2:
		l.append(_k("axtwurf", "ru", Vector2(-374, -160), 34, "Axtwurf", "ab_abprall", {"act": "werfen", "blass": m.aim_text == "" and m.aim_info.is_empty() and not affe}))
	if m.has_gear("haken"):
		l.append(_k("haken", "ru", Vector2(-354, -252), 34, "Haken", "st_haken", {"act": "haken", "blass": true}))
	if m.funktionen and m.funktionen.gitarre.frei:
		var i := 0
		for a in ["C", "G", "Am", "F", "Dm", "Em"]:
			l.append(_k("akkord%d" % i, "mu", Vector2(-225 + i * 90, -240), 38, a, "", {"act": "item%d" % (i + 1)}))
			i += 1
	return _mit_sonder(l)


## Waffe und Schleichen braucht man nur für Affen
const AFFE_NAH := 26.0
func _affe_nah() -> bool:
	var ort: Vector3 = main.local_player.global_position
	return main.monkeys.any(func(a): return a.state != "ko" and ort.distance_squared_to(a.pos) < AFFE_NAH * AFFE_NAH)


func _mit_sonder(l: Array) -> Array:
	for s in _sonder():
		if s.has("weg"):
			l = l.filter(func(b): return not b.id in s.weg)
		elif s.has("statt"):
			l = l.map(func(b): return _tauschen(b, s))
		else:
			l.append(s)
	return l


func _tauschen(b: Dictionary, s: Dictionary) -> Dictionary:
	if b.id != s.statt:
		return b
	var neu := b.duplicate()
	if TUT.any(func(t): return s.has(t)):
		for t in TUT:
			neu.erase(t)
	neu.merge(s, true)
	if s.statt == "benutzen":  # steht dort etwas Eigenes, braucht man ihn auch
		neu.merge({"r": 52.0, "blass": false}, true)
	return neu


## Eine Reihe großer Knöpfe unten in der Mitte: [id, Aufschrift, was er tut]
func _reihe(was: Array, hoch := -240.0, abstand := 96.0) -> Array:
	var l := []
	for i in was.size():
		l.append(_k(was[i][0], "mu", Vector2((i - (was.size() - 1) * 0.5) * abstand, hoch), 42, was[i][1], "", was[i][2]))
	return l


## Kleine Spiele und besondere Lagen: {"statt": id} macht aus einem Knopf etwas anderes (gleicher Platz), {"weg": [ids]} räumt Knöpfe weg,
## alles andere kommt dazu. Was auf dem Knopf steht, steht auch in den Hinweisen des Spiels.
func _sonder() -> Array:
	var m = main
	var lp = m.local_player
	var ich: int = m._my_id()
	var ruhe := {"weg": RUHIG}
	var l := []
	if erklaert:
		return [_k("erklaer_aus", "ru", Vector2(-108, -118), 52, "Fertig", "kn_fertig", {"tu": _erklaeren_aus}), ruhe, {"weg": ["axt", "benutzen", "springen", "schleichen"]}]
	if m.fish_state != "":
		return [{"statt": "axt", "text": "Ziehen", "bild": "item_fisch", "hell": m.fish_state == "bite"}, ruhe]
	if m.funktionen and m.funktionen.einrichten.hand != "":  # Update 182: Möbel hinstellen
		var ein: Node = m.funktionen.einrichten
		return [{"statt": "axt", "text": "Hinstellen", "bild": "kn_fertig", "tu": ein.hinstellen}, {"statt": "benutzen", "text": "Umdrehen", "bild": "kn_drehen", "tu": ein.drehen}, {"statt": "springen", "text": "Zurück", "bild": "kn_weg", "tu": ein.loslassen}, {"weg": ["schleichen"]}, ruhe]
	if m.funktionen and not m.funktionen.hausbesuch.mein.is_empty():
		return [{"statt": "benutzen", "text": "Winken"}, {"statt": "springen", "text": "Aufstehen"}, {"weg": ["axt", "schleichen"]}, ruhe]
	if m.wz2 and m.wz2.saegt >= 0:
		return [{"statt": "axt", "text": "Sägen", "bild": "wz_zms", "maus": MOUSE_BUTTON_LEFT}, {"statt": "benutzen", "text": "Loslassen", "tu": m.wz2.stop}, ruhe]
	if m.bauwerk and m.bauwerk.park.schnitzt:
		return [{"statt": "axt", "text": "Säge", "bild": "tool3", "act": "chop"}, {"statt": "waffe", "text": "Messer", "bild": "item_messer", "act": "shoot"}, {"weg": ["axtwurf", "haken", "helfer", "stamm"]}]
	if m.schleichen.haelt(ich):
		if lp.mob:
			return [{"statt": "axt", "text": "Werfen", "bild": "affe", "act": "interact"}, {"weg": ["benutzen"]}, ruhe]
		return [{"statt": "axt", "text": "Schleudern", "bild": "affe", "act": "chop"}, {"statt": "benutzen", "text": "Laufen lassen"}, ruhe]
	if m.feste and m.feste.wurf_aktiv:
		return [{"statt": "axt", "text": "Werfen", "act": "interact"}, {"weg": ["benutzen"]}, ruhe]
	if m.funktionen and m.funktionen.duell and m.funktionen.duell.phase == "lauf" and m.funktionen.duell.meine_seite() >= 0:
		return [{"statt": "axt", "text": "Zug!", "bild": "wz_zms", "act": "interact"}, {"weg": ["benutzen"]}, ruhe]
	var sp: Node = m.funktionen.spiel() if m.funktionen else null  # Update 169
	if sp:
		return [{"statt": "axt", "text": sp.taste(), "bild": "kn_benutzen", "act": "interact"}, {"weg": ["benutzen", "schleichen"]}, ruhe]
	if m.laster and m.laster.platz_von(ich) >= 0:
		return [{"statt": "benutzen", "text": "Aussteigen"}, {"statt": "springen", "text": "Hupe"}, {"weg": ["axt", "schleichen"]}, ruhe]
	if m.funktionen and m.funktionen.sofa.platz_von(ich) >= 0:  # Runde 219
		return [{"statt": "benutzen", "text": "Abspringen"}, {"statt": "springen", "text": "Hupe"}, {"weg": ["axt", "schleichen"]}, ruhe]
	if m.draussen and m.draussen.bahn.platz_von(ich) >= 0:  # Update 172: Waldbahn
		var heizt: bool = m.draussen.bahn.platz_von(ich) < 3
		return [{"statt": "benutzen", "text": "Aussteigen"}, {"statt": "springen", "text": "Pfeife"}, {"statt": "axt", "text": "Kohle", "bild": "", "act": "chop"} if heizt else {"weg": ["axt"]}, {"weg": ["schleichen"]}, ruhe]
	if gehalten.has("m_Lupe") or gehalten.has("m_Namen"):
		var aus := func(id: String): return {"tu": func():
			_druck(gehalten[id], false)
			gehalten.erase(id)}
		var was := [["lupe_weg", "-", {"maus": MOUSE_BUTTON_WHEEL_DOWN}], ["lupe_aus", "Lupe aus", aus.call("m_Lupe")], ["lupe_ran", "+", {"maus": MOUSE_BUTTON_WHEEL_UP}]] if gehalten.has("m_Lupe") else []
		if gehalten.has("m_Namen"):
			was.append(["namen_aus", "Namen aus", aus.call("m_Namen")])
		return _reihe(was)
	var funk: Node = m.funktionen
	if funk and funk.bandtour.faehrt_mit():
		return [{"statt": "benutzen", "text": "Absteigen", "hell": true}, {"weg": ["axt", "springen", "schleichen"]}, ruhe]
	if funk and m.draussen and m.draussen.spaet.fahrt_z == funk.burg.z and funk.burg.gaeste.get(ich, 9) < 4:  # Riesen-Schleuder: auf dem großen Knopf schießen und dabei zielen
		return [{"statt": "axt", "text": "Schießen", "bild": "schleuder", "act": "interact"}, {"statt": "springen", "text": "Absteigen"}, {"weg": ["benutzen", "schleichen"]}, ruhe]
	if funk and funk.campmusik.ich >= 0:  # Instrument in der Hand: die bunten Felder brauchen den Platz
		return [{"weg": ["axt", "benutzen", "springen", "schleichen"]}, ruhe]  # Weglegen steht auf der Tafel mit den Feldern, hier lag es auf dem hohen C
	if funk and funk.team:
		var qu: Node = funk.team.quatsch
		if qu.traegt.has(ich):
			return [{"statt": "springen", "text": "Absteigen"}, {"weg": ["schleichen"]}, ruhe]
		if ich in funk.team.wippe:
			return [{"statt": "springen", "text": "Abstoßen"}, {"statt": "benutzen", "text": "Absteigen"}, {"weg": ["axt", "schleichen"]}, ruhe]
		if m.ride_kind == "floss" and lp.ride_t >= 0.0:
			return [{"statt": "springen", "text": "Paddeln", "hell": true}, {"weg": ["axt", "schleichen"]}, ruhe]
		if lp.ride_t >= 0.0 and m.draussen:  # Karussell, Wippe, Rakete ... und der Korb am Mega-Baum: Springen steigt aus. Seilbahn, Lore, Blatt halten von selbst
			var fahrt: Node = m.draussen.spaet
			var raus: bool = fahrt.gaeste_dinge.has(fahrt.fahrt_z) or (fahrt.fahrt_z == fahrt.dinge[25].z and fahrt.dinge[25].fahrt_art == "korb")
			return [{"statt": "springen", "text": "Absteigen", "hell": true} if raus else {"weg": ["springen"]}, {"weg": ["axt", "schleichen"]}, ruhe]
		if qu.ist_traeger(ich):
			l.append({"statt": "schleichen", "text": "Absetzen", "act": "schleichen"})
	if m.draussen and m.draussen.insel and m.draussen.insel.wrack and m.draussen.insel.wrack.taucht:
		return [{"statt": "springen", "text": "Auftauchen", "hell": true}, {"weg": ["axt", "schleichen"]}, ruhe]
	if m.grossmomente and m.grossmomente.form(ich) != "":
		return [{"statt": "springen", "text": "Loslassen" if m.grossmomente.klettert else "Springen"}, {"weg": ["axt", "schleichen"]}, ruhe]
	var z: Array = m.interact.ziel
	if z.size() > 2 and str(z[0]) == "halle":
		l = _halle(int(z[1]), int(z[2]))
		if not l.is_empty():
			return l + [ruhe]
	if lp.riding:
		l.append({"statt": "schleichen", "id": "absteigen", "text": "Absteigen", "bild": "st_kapi", "act": "mount"})
	if m.affen and m.affen.hand != "":
		l.append({"statt": "waffe", "bild": "af_" + m.affen.hand})
	var k: String = m.hotbar.item_dran()
	if k == "gitarre":
		l.append({"statt": "axt", "text": "Aufhören" if m.funktionen.gitarre.spieler.has(ich) else "Lieder"})
		if m.funktionen.gitarre.frei:
			l.append(ruhe)
	elif k != "":
		l.append({"statt": "axt", "text": m.hotbar.verb(k)})
	return l


func _erklaeren_an() -> void:
	erklaert = true
	erklaer_ort = Vector2.INF
	main.notify_local("Tipp auf etwas: einen Baum, ein Haus, einen Affen oder ein Bild am Rand. Dann steht da, was es ist. Ohne Knopf geht es auch: Halte den Finger lange drauf.")


func _erklaeren_aus() -> void:
	erklaert = false
	lang = false
	erklaer_ort = Vector2.INF


## Finger liegt lange still auf der Welt: erklären, was darunter ist
func _lang_pruefen(ms: int) -> void:
	if erklaert:
		return
	for f in finger.values():
		if f.has("seit") and f.weg < LANG_WACKELN and ms - f.seit >= LANG_MS:
			lang = true
			erklaer_ort = f.ort
			lang_bis = ms + LANG_BLEIBT_MS
	if lang and ms > lang_bis:
		_erklaeren_aus()


## Glücks-Halle: jedes Teil des Automaten oder Tisches auch als Knopf, in der Reihenfolge, in der sie vor einem stehen. Hebel und Mischen stehen rechts
func _halle(spiel: int, k: int) -> Array:
	var h = main.halle
	var i := k if spiel == 0 else 3 + spiel
	if spiel == 0 and h.spins.has(k):
		return []
	var teile: Array = h.teile(spiel, k)
	var ort := func(t: Array) -> float: return -99.0 if int(t[0]) == 0 else t[1].x
	teile.sort_custom(func(a, b): return ort.call(a) > ort.call(b))
	var was := []
	for t in teile:
		var n := int(t[0])
		if n == 99 or (n == 12 and int(h.hl_local.get("streak", 0)) <= 0) or was.any(func(w): return w[0] == "halle%d" % n):
			continue
		var text: String = {0: ["Hebel", "Mischen", "Karte ziehen"][spiel], 1: "Klein", 2: "Mittel", 3: "Groß", 10: "Höher", 11: "Tiefer", 12: "Geld nehmen"}.get(n, ["Links", "Mitte", "Rechts"][was.size() % 3])
		was.append(["halle%d" % n, text, {"tu": func(): h.use(["halle", spiel, k, n]), "hell": n == h.lvl[i] + 1}])
	return _reihe(was, TISCH_Y, 96.0 if was.size() > 3 else 150.0)  # unter Schalen, Karte und Walzen


## Die Tastatur vom Handy verdeckt oft das Feld, in das man schreibt: dann steht der Text oben noch einmal
func _schreibfeld() -> String:
	var c := main.get_viewport().gui_get_focus_owner() as LineEdit
	return "" if c == null or DisplayServer.virtual_keyboard_get_height() <= 0 else (c.text if c.text != "" else c.placeholder_text) + "|"


func lp_reittiere() -> Array:
	return main.local_player.meine_reittiere() if main.local_player else []


## Alles, was man seltener braucht, als große Kacheln auf einem Brett in der Mitte
func rufen_auf() -> void:
	set_deferred("mehr", true)  # die Kachel im Feld "Mehr" macht es gleich zu
	set_deferred("rufen", true)


func _mehr() -> Array:
	var m = main
	var k := [["Bauen", "hammer", {"act": "build"}], ["Kamera", "ht_foto", {"act": "photo"}],
		["Lupe", "kn_lupe", {"act": "lupe", "bleibt": true}], ["Namen", "f_sprechen", {"act": "namen", "bleibt": true}],
		["Werte", "f_stern", {"act": "werte"}], ["Aufgaben", "auftrag", {"act": "aufgaben"}], ["Team", "helfer0", {"act": "team"}], ["Pfeifen", "mu_floete", {"tu": func(): m.funktionen.team.quatsch.req_pfiff.rpc_id(1)}],
		["Notizbuch", "f_buch", {"act": "tagebuch"}], ["Runen", "rune_blitz", {"act": "juwelen"}]]
	k.append(["Rufen", "f_sprechen", {"tu": rufen_auf}])
	k.append(["Was ist das?", "eck_unbekannt", {"tu": _erklaeren_an}])
	if not m.prog.get("hw", []).is_empty():
		k.append(["Helfer rufen", "helfer0", {"tu": m.funktionen.team.helfer.naechster_ruf}])
	if not lp_reittiere().is_empty():
		k.append(["Reiten", "st_kapi", {"act": "mount"}])
	if m.affen and m.affen.REIHE.any(func(t): return m.affen.hat(t)):
		k.append(["Affen-Sache", "af_topf", {"taste": KEY_N}])
	if multiplayer.is_server():
		k.append(["Speichern", "f_wappen", {"act": "save"}])
		k.append(["Code", "f_brief", {"act": "copy_ip"}])
	if m.tutor and not m.tutor.fertig():
		k.append(["Überspringen", "fee", {"act": "tut_skip"}])
	if rufen:
		k = m.funktionen.zeigen.kacheln()
	var l := []
	var spalten := 6
	var brett := _mehr_brett(k.size())
	for i in k.size():
		var b := {"id": "m_" + str(k[i][0]), "p": brett.position + Vector2(30, 30) + KACHEL * (Vector2(i % spalten, i / spalten) + Vector2(0.5, 0.5)), "kachel": KACHEL - Vector2(12, 12), "r": 0.0, "text": k[i][0], "bild": k[i][1], "zu": true}
		b.merge(k[i][2])
		l.append(b)
	return l


func _mehr_brett(n: int) -> Rect2:
	var gr := KACHEL * Vector2(6, ceili(n / 6.0)) + Vector2(60, 60)
	return Rect2(Vector2((size.x - gr.x) * 0.5, 100.0 + (size.y - 100.0 - gr.y) * 0.5), gr)


func _bauen() -> Array:
	var ding: bool = main.build_ding != ""  # Update 194: ein Möbelstück aus dem Rucksack
	var l := [_axt("Aufstellen" if ding else "Bauen", "hammer", {"maus": MOUSE_BUTTON_LEFT}),
		_k("weg", "ru", BENUTZEN, 44, "Abbrechen" if main.foerder and main.foerder.start != Vector3.INF else "Mitnehmen" if ding else "Abreißen", "kn_weg", {"maus": MOUSE_BUTTON_RIGHT}),
		_k("drehen", "ru", Vector2(-76, -250), 44, "Umdrehen", "kn_drehen", {"taste": KEY_R}),
		_k("springen", "ru", Vector2(-240, -62), 42, "Springen", "kn_springen", {"act": "jump"})]
	if not ding:
		l.append_array([_k("vor", "mu", Vector2(-60, -58), 42, "◀", "", {"maus": MOUSE_BUTTON_WHEEL_UP}), _k("nach", "mu", Vector2(60, -58), 42, "▶", "", {"maus": MOUSE_BUTTON_WHEEL_DOWN})])
	l.append_array([_k("fertig", "ro", Vector2(-62, 56), 42, "Fertig", "kn_fertig", {"act": "build"})])
	return l


func _foto() -> Array:
	var f = main.funktionen.fotos
	var l := [_zurueck(), _axt("Klick!", "ht_foto", {"act": "photo"}), _k("modus", "ru", Vector2(-248, -72), 44, "Modus", "t_krit", {"taste": KEY_1}),
		_k("look", "ru", Vector2(-76, -250), 44, "Look", "f_karten", {"taste": KEY_R})]
	if f.modus == 1:
		l.append_array([_k("pose1", "ru", Vector2(-360, -190), 42, "◀ Pose", "", {"taste": KEY_Q}), _k("pose2", "ru", Vector2(-252, -190), 42, "Pose ▶", "", {"taste": KEY_E})])
	if f.modus > 0:
		l.append_array([_k("nah", "ru", Vector2(-76, -360), 42, "+", "", {"maus": MOUSE_BUTTON_WHEEL_UP}), _k("weit", "ru", Vector2(-180, -300), 42, "-", "", {"maus": MOUSE_BUTTON_WHEEL_DOWN})])
	return l


## Welche Anzeigen zu welcher Lage gehören: hinter Fenstern, Karte und Sucher stört alles andere, dort liegen auch die Knöpfe.
## Durchsichtig statt unsichtbar, weil andere Module .visible selbst schalten.
func _anzeigen(wo: String) -> void:
	var m = main
	if m.hud2 == null or m.hud2.root == null:
		return
	var spiel := wo in ["spiel", ""]
	var bauen := wo == "bauen"
	m.stats_panel.modulate.a = float(spiel or bauen)
	var darauf: bool = (mehr or am_tisch()) and m.meld.karte != null and m.meld.karte.visible  # dort liegt die Meldung auf dem Kompass
	m.compass.modulate.a = float((spiel or bauen) and not darauf)
	m.info_label.modulate.a = 0.85 * float(spiel and not (m.tutor and m.tutor.tafel and m.tutor.tafel.visible))  # Lumis Tafel läge halb darauf
	m.hud2.quests.modulate.a = float(spiel and not am_tisch() and (m.funktionen == null or m.funktionen.campmusik.ich < 0) and not (m.rangtafel and m.rangtafel.liest()))  # Schilder mit den Gewinnen, bunte Felder, Rand der Rangliste
	m.hud2.root.modulate.a = float(spiel or bauen)
	m.hotbar.bar.modulate.a = float(spiel and (m.funktionen == null or m.funktionen.spiel() == null))
	if m.faehig.bar:
		var schau: bool = get_tree().get_nodes_in_group("schau").any(func(c): return c.is_visible_in_tree())  # Konzert und Spiele zeigen dort ihre Tafel
		m.faehig.bar.modulate.a = float(spiel and not schau and (m.funktionen == null or m.funktionen.campmusik.ich < 0))
	var halb := minf(310.0 * clampf(float(m.cfg.get("kompass", 0.9)), 0.8, 2.0), size.x * 0.5 - 50.0 - (4.0 + float(knoepfe.any(func(b): return b.id == "rufen"))) * REIHE - 60.0)  # neben der Knopf-Reihe
	if m.compass.offset_right != halb:
		m.compass.offset_left = -halb
		m.compass.offset_right = halb
	m.hotbar.anpassen()
	m.aim_label.offset_top = 70.0 if m.local_player and m.local_player.mob else 26.0  # von oben steht in der Mitte die Figur


# ================================================================ Finger

func _input(e: InputEvent) -> void:
	if eingabe(e):
		get_viewport().set_input_as_handled()


## Gewählte Ansicht wieder herstellen, wenn ein Laster, ein Foto, ein Fernrohr oder ein Spiel sie verstellt hat.
## In der Glücks-Halle ist es für die Kamera hinter der Figur zu eng (Säulen und Schilder davor): drinnen immer Ich-Sicht
var halle_ich := false
var folgt: bool = not "--shot" in OS.get_cmdline_user_args()  # Kontrollbilder der anderen stellen die Kamera selbst
func _sicht_folgen() -> void:
	var m = main
	var lp = m.local_player
	if not folgt or lp.mob or _eigene_kamera():
		return
	var h = m.halle
	halle_ich = false
	if h and h.hall and not lp.riding:
		var p: Vector3 = h.hall.to_local(lp.global_position)
		var platz: Array = m.LP.PLAN.Halle
		halle_ich = absf(p.x) < float(platz[3]) * 0.5 and absf(p.z) < float(platz[4]) * 0.5
	if lp.first_person != (halle_ich or m.cfg.ich):
		lp.toggle_view()


## Am Steuer steht die Kamera hinter dem Laster, am Fernrohr im Rohr
func _eigene_kamera() -> bool:
	var m = main
	return (m.laster and m.laster.platz_von(m._my_id()) >= 0) or (m.funktionen and m.funktionen.sofa.platz_von(m._my_id()) >= 0) or (m.bauwerk and m.bauwerk.rohr_an) or (m.funktionen and m.funktionen.garten.fernrohr_an)


## Vor einem Automaten oder Tisch: dort hängen Schilder, die nichts verdecken darf (meldungen.gd, tutorial.gd)
func am_tisch() -> bool:
	return halle_ich and not main.halle.target(main.local_player.global_position).is_empty()


func _process(delta: float) -> void:
	if main == null:
		return
	if main.local_player and main.in_game:
		main.local_player.weich()
	var neu := lage()
	if neu != letzte_lage:
		letzte_lage = neu
		loslassen()
		acc = 0.0
	visible = neu != ""
	if not visible:
		return
	_lang_pruefen(Time.get_ticks_msec())
	acc -= delta
	if acc <= 0.0:  # genügt achtmal pro Sekunde
		acc = 0.12
		_anzeigen(neu)
		if neu in ["spiel", "bauen"]:
			_sicht_folgen()
		knoepfe = _liste(neu)
		_schleichen_pruefen(neu)
		_rucksack_zeigen(neu)
		queue_redraw()


## Einmal für jeden: Der Rucksack-Knopf leuchtet und eine Zeile sagt, wo er ist, bis man ihn zum ersten Mal aufmacht
var rucksack_zeigen := false
func _rucksack_zeigen(wo: String) -> void:
	if main.cfg.get("rucksack_da", false):
		return
	if main.overlay_kind == "inventar":
		rucksack_zeigen = false
		main._set_cfg("rucksack_da", true)
	elif wo == "spiel" and not rucksack_zeigen and not mehr and not main.my_inv.is_empty() and (main.tutor == null or int(main.cfg.get("tut", 0)) >= main.tutor.basis):
		rucksack_zeigen = true
		main.notify_local("Dein Rucksack hat jetzt einen eigenen Knopf. Er leuchtet unten links neben der Leiste.")


## Schleichen bleibt an, bis man noch einmal tippt. Ist sein Knopf weg (Laster, Boot, Huckepack), käme man nicht mehr heraus
func _schleichen_pruefen(wo: String) -> void:
	if wo == "spiel" and not mehr and gehalten.has("schleichen") and not knoepfe.any(func(b): return b.id == "schleichen" and b.has("bleibt")):
		_druck(gehalten.schleichen, false)
		gehalten.erase("schleichen")


## Anruf, Zurück-Geste, andere App: das Loslassen kommt dann nie an
func _notification(was: int) -> void:
	if was == NOTIFICATION_APPLICATION_FOCUS_OUT or was == NOTIFICATION_APPLICATION_PAUSED or was == NOTIFICATION_WM_GO_BACK_REQUEST:
		if main and is_inside_tree():
			loslassen()
			maus_weg = false


## Verbindung weg oder zurück ins Menü: sonst läuft die Figur im nächsten Spiel von allein los
func _exit_tree() -> void:
	for a in InputMap.get_actions():
		Input.action_release(a)


## Fenster geht auf, Film startet ...: nichts darf gedrückt hängen bleiben
func loslassen() -> void:
	for f in finger.values():
		if f.art == "knopf":
			_druck(f.b, false)
	finger.clear()
	main.hotbar.finger = -1
	for id in gehalten:
		_druck(gehalten[id], false)
	gehalten.clear()
	mehr = false
	if main.local_player:
		main.local_player.weiter = false
	_erklaeren_aus()
	_joy_setzen(Vector2.ZERO)


func _darf_laufen() -> bool:
	return letzte_lage in ["spiel", "bauen", "foto"]


func _knopf_bei(p: Vector2) -> Dictionary:
	var best := {}
	var nah := INF
	for b in knoepfe:
		if b.has("kachel"):
			if Rect2(b.p - b.kachel * 0.5, b.kachel).has_point(p):
				return b
			continue
		var rand: float = b.p.distance_to(p) - b.r
		if rand <= (AXT_RAND if b.id == "axt" else maxf(8.0, FINGER_R - b.r)) and rand < nah:  # zwischen zwei Knöpfen gilt der nähere
			best = b
			nah = rand
	return best if not best.is_empty() else _pille_bei(p)


## Der Hinweis "Benutzen ..." über dem Ding sieht aus wie ein Knopf (Adrian: "Kann ich nicht drücken"), also ist er auch einer
func _pille_bei(p: Vector2) -> Dictionary:
	var pille: Control = main.hud2.pill if main.hud2 else null
	if letzte_lage != "spiel" or mehr or pille == null or not pille.is_visible_in_tree() or not pille.get_global_rect().grow(14.0).has_point(p + position) or _anzeige_bei(p + position):  # hinter den Noten verdeckt: [Aufnehmen] legte das Instrument weg
		return {}
	for b in knoepfe:
		if b.id == "benutzen" or b.get("act", "") == "interact":  # in kleinen Spielen liegt es auf dem großen Knopf
			return b.merged({"blick": true})  # wischen dreht trotzdem den Blick
	return {}


## Voll belegte Leiste: die Axt ganz links muss reagieren, auch knapp daneben, und darf keine Figur loslaufen lassen
func _leiste_pruefen() -> Array:
	var f := []
	var hb: Node = main.hotbar
	var alt := [hb.wahl, hb.plaetze, hb.bar.visible, hb.bar.modulate.a, letzte_lage]
	letzte_lage = "spiel"
	hb.plaetze = range(hb.FELDER)
	hb.finger = 99  # so bleibt sie voll
	hb.anpassen()
	hb.bar.visible = true
	hb.bar.modulate.a = 1.0
	var r: Rect2 = hb.bar.get_global_rect()
	for wo in [r.position + Vector2(20, 20), r.position + Vector2(-8, 20), Vector2(r.position.x + 20, r.end.y + 8)]:
		hb.wahl = 2
		_tipp(0, wo, true)
		if hb.wahl != 0 or joy != Vector2.ZERO or finger.get(0, {}).get("art", "") != "leiste":
			f.append("touch: Axt in der Leiste reagiert nicht %s in %s (%d, %s)" % [wo, r, hb.wahl, finger.get(0, {}).get("art", "")])
		_wisch(0, wo, Vector2(4, 0))
		_tipp(0, wo, false)
	if not _joy_feld(r.position + Vector2(20, 20) - position):
		print("LEISTE: die Axt lag hier gar nicht im Joystick-Feld ", size)
	loslassen()
	hb.wahl = alt[0]
	hb.plaetze = alt[1]
	hb.bar.visible = alt[2]
	hb.bar.modulate.a = alt[3]
	letzte_lage = alt[4]
	hb.anpassen()
	return f


## Alles zum Antippen, das gerade zu sehen ist, reagiert auf den Finger: kein Joystick, kein Knopf darauf, groß genug, ganz im Bild
func _tippbare_messen(wo: String) -> Array:
	var f := []
	var alle := []
	_tippbar(main.ui_root, func(c: Control):
		alle.append(c)
		return false)
	var bild := Rect2(position, size)
	knoepfe = _liste(letzte_lage)
	for c: Control in alle:
		var r := c.get_global_rect()
		var rollt: Node = c.get_parent()
		while rollt and not rollt is ScrollContainer:
			rollt = rollt.get_parent()
		if rollt and not (rollt as Control).get_global_rect().encloses(r):
			continue  # gerade weggerollt
		var name_c := "%s: %s %s" % [wo, str(c.get("text")) if c is Button else str(c.name), r]
		if minf(r.size.x, r.size.y) < 48.0:
			f.append("touch %s zu klein" % name_c)
		if not bild.grow(1.0).encloses(r):
			f.append("touch %s ragt aus dem Bild" % name_c)
		for p: Vector2 in [r.get_center(), r.position + r.size * 0.2, r.position + r.size * 0.8]:
			var b := _knopf_bei(p - position)
			var oben := _anzeige_bei(p)
			if not b.is_empty():
				f.append("touch %s liegt unter dem Knopf %s" % [name_c, b.id])
			elif oben != c and not c.is_ancestor_of(oben):
				f.append("touch %s liegt unter %s" % [name_c, oben])
			elif c != main.hotbar.bar and _darf_laufen() and not _finger_kommt_an(p):
				f.append("touch %s: der Finger kommt nicht an" % name_c)
	return f


## Aufsetzen und etwas wackeln: der Finger bleibt bei der Anzeige
func _finger_kommt_an(p: Vector2) -> bool:
	var e := InputEventScreenTouch.new()
	e.position = p
	e.pressed = true
	var weg := eingabe(e)
	var z := InputEventScreenDrag.new()
	z.position = p + Vector2(3, 0)
	z.relative = Vector2(3, 0)
	eingabe(z)
	weg = weg or finger.get(0, {}).get("art", "") == "joy"
	e.pressed = false
	eingabe(e)
	return not weg


## Adrian konnte die Axt nicht antippen, weil der Joystick den Finger nahm: dasselbe für Noten, Fähigkeiten und Karten am Rand
func _anzeigen_pruefen() -> Array:
	var f := []
	var musik: Node = main.funktionen.campmusik
	var fa: Node = main.faehig
	var alt := [letzte_lage, musik.ich, main.prog.duplicate()]
	letzte_lage = "spiel"
	if fa.bar == null:  # ohne Bildschirm baut sie sich nicht
		fa._leiste_bauen()
	for k in fa.LISTE.keys():
		main.prog[k] = 1
	for mit in [false, true]:
		musik.ich = 0 if mit else -1
		if mit:
			musik._leiste_zeigen()
		_anzeigen("spiel")
		fa._leiste()
		await get_tree().process_frame
		await get_tree().process_frame
		var hinten: Control = main.hud2.pill  # der Hinweis steht oft hinter den Noten
		var war := [hinten.visible, hinten.global_position]
		if mit:
			hinten.visible = true
			hinten.global_position = musik.tasten[4].global_position
		f.append_array(_tippbare_messen("Instrument" if mit else "Fähigkeiten"))
		hinten.visible = war[0]
		hinten.global_position = war[1]
	for an in [true, false]:  # ganzer Weg wie am Handy: das tiefe C ganz links klingt
		var e := InputEventScreenTouch.new()
		e.position = musik.tasten[0].get_global_rect().get_center() * main.get_window().content_scale_factor
		e.pressed = an
		Input.parse_input_event(e)
		await get_tree().create_timer(0.1).timeout
		if musik.an.has(0) != an:
			f.append("touch Instrument: Note C antippen, klingt %s" % musik.an.has(0))
	musik.leiste.visible = false
	musik.ich = alt[1]
	main.prog = alt[2]
	fa._leiste()
	letzte_lage = alt[0]
	_anzeigen(letzte_lage)
	return f


## Voll belegt ragt die Leiste links ins Feld des Joysticks, genau dort liegt die Axt (Adrian: "nicht ordentlich auf die Axt drücken")
func _leiste_bei(p: Vector2) -> bool:
	return letzte_lage == "spiel" and not mehr and main.hotbar.trifft(p + position) and _anzeige_bei(p + position) in [null, main.hotbar.bar]


func _joy_feld(p: Vector2) -> bool:
	return _darf_laufen() and p.x < size.x * 0.4 and p.y > size.y * 0.25


## Was zum Antippen liegt unter diesem Punkt? Knöpfe und alles, was auf gui_input hört (Fähigkeiten, Noten, Karten am Rand)
func _anzeige_bei(p: Vector2) -> Control:
	return _tippbar(main.ui_root, func(c: Control): return c.get_global_rect().has_point(p))


## Das oberste sichtbare Ding zum Antippen, das passt
func _tippbar(c: Node, passt: Callable) -> Control:
	if c is CanvasItem and (not c.visible or c.modulate.a < 0.05):
		return null
	for i in range(c.get_child_count() - 1, -1, -1):
		var g := _tippbar(c.get_child(i), passt)
		if g:
			return g
	var hoert: bool = c is Control and c.mouse_filter != Control.MOUSE_FILTER_IGNORE and ((c is BaseButton and not c.disabled) or c.gui_input.has_connections())
	return c if hoert and passt.call(c) else null


## true = gehört uns. Unsere Ebene liegt im Baum hinter dem Spiel, deshalb kommt jeder Finger zuerst hier an
func eingabe(e: InputEvent) -> bool:
	if e is InputEventScreenTouch and main.hotbar.bar:
		main.hotbar.beruehrt(e)
	if not visible:
		return false
	if e is InputEventMouse and e.device == TIPP:
		return letzte_lage == "foto"
	if e is InputEventMouse and e.device != GERAET:
		if letzte_lage == "foto" or (e is InputEventMouseMotion and _darf_laufen()):
			return true  # beim Umschauen darf die nachgemachte Maus nicht auch noch drehen oder knipsen
		if e is InputEventMouseButton:
			if e.pressed:
				maus_weg = not _knopf_bei(e.position - position).is_empty() or _leiste_bei(e.position - position) or (_joy_feld(e.position - position) and _anzeige_bei(e.position) == null)
				return maus_weg
			var war := maus_weg
			maus_weg = false
			return war
		return maus_weg
	if e is InputEventScreenTouch:
		return _an(e.index, e.position - position) if e.pressed else _aus(e.index)
	if e is InputEventScreenDrag and not finger.has(e.index) and _joy_feld(e.position - position):
		_joy_start(e.index, e.position - position)  # der Daumen lag schon da (Fenster zu, Film vorbei): er lenkt sofort weiter
	if e is InputEventScreenDrag and finger.has(e.index):
		var f: Dictionary = finger[e.index]
		if f.art == "joy":
			joy_ort = e.position - position
			var weg := joy_ort - joy_mitte
			if weg.length() > JOY_R * MIT:  # der Kreis kommt mit, sonst müsste man für die Gegenrichtung weit zurück
				joy_mitte = joy_ort - weg.normalized() * JOY_R * MIT
			_joy_setzen((joy_ort - joy_mitte) / JOY_R)
		elif f.art == "blick" or f.get("b", {}).has("blick"):
			_blick(_wisch_weg(f, e.relative, Time.get_ticks_usec()))
			if f.has("weg"):
				f.weg += e.relative.length()
			if erklaert:
				erklaer_ort = e.position
		return true
	return false


func _an(i: int, p: Vector2) -> bool:
	_aus(i)
	if lang:
		_erklaeren_aus()
	var b := _knopf_bei(p)
	if not b.is_empty():
		finger[i] = {"art": "knopf", "b": b, "ab": Time.get_ticks_msec(), "ruht": Vector2.ZERO, "weg": 0.0, "us": Time.get_ticks_usec()}
		if b.has("bleibt"):
			finger.erase(i)
			if gehalten.has(b.id):
				_druck(gehalten[b.id], false)
				gehalten.erase(b.id)
			else:
				gehalten[b.id] = b
				_druck(b, true)
		else:
			_druck(b, true)
		if b.has("zu"):
			mehr = false
		acc = 0.0
		return true
	if _leiste_bei(p):
		finger[i] = {"art": "leiste"}
		main.hotbar.tippen(p + position)
		return true
	if mehr:
		mehr = false
		acc = 0.0
	if _joy_feld(p) and _anzeige_bei(p + position):  # Note, Fähigkeit: gehört der Anzeige, auch wenn der Finger wackelt
		finger[i] = {"art": "anzeige"}
	elif _joy_start(i, p):
		return true
	if erklaert and letzte_lage == "spiel":
		erklaer_ort = p + position
		finger[i] = {"art": "blick", "us": Time.get_ticks_usec()}  # wischen dreht weiter den Blick
		return true
	if i > 0:  # nur der erste Finger macht eine Maus nach: die anderen tippen die Anzeige selbst an
		for an in [true, false]:
			_maus.call_deferred(MOUSE_BUTTON_LEFT, an, p + position, TIPP)  # später: ein Ereignis im Ereignis gälte sonst als erledigt und der Finger dürfte nicht mehr umschauen
	return false


func _joy_start(i: int, p: Vector2) -> bool:
	if not _joy_feld(p) or finger.values().any(func(f): return f.art == "joy"):
		return false
	finger[i] = {"art": "joy"}
	joy_mitte = p
	joy_ort = p
	return true


func _aus(i: int) -> bool:
	if not finger.has(i):
		return false
	var f: Dictionary = finger[i]
	finger.erase(i)
	if f.art == "knopf":
		_druck(f.b, false)
		if f.b.id == "axt" and f.b.text == "Axt" and letzte_lage == "spiel":
			if Time.get_ticks_msec() - f.ab < TIPPEN_MS and f.weg < TIPPEN_WEIT:
				main.local_player.weiter_hacken()
			else:
				main.local_player.weiter = false
			acc = 0.0
	elif f.art == "joy":
		_joy_setzen(Vector2.ZERO)
	return true


## Was kein Knopf und keine Anzeige wollte, dreht den Blick
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch and e.pressed and visible and _darf_laufen() and not finger.has(e.index):
		finger[e.index] = {"art": "blick", "seit": Time.get_ticks_msec(), "weg": 0.0, "ort": e.position, "us": Time.get_ticks_usec()}


func _druck(b: Dictionary, an: bool) -> void:
	if b.has("tu"):
		if an:
			b.tu.call()
	if b.has("act"):
		var ev := InputEventAction.new()
		ev.action = b.act
		ev.pressed = an
		Input.parse_input_event(ev)
	if b.has("maus"):
		_maus(b.maus, an, size * 0.5 if b.has("mitte") else NEBEN)
	if b.has("taste"):
		var t := InputEventKey.new()
		t.physical_keycode = b.taste
		t.keycode = b.taste
		t.pressed = an
		Input.parse_input_event(t)


func _maus(knopf: int, an: bool, wo: Vector2, geraet := GERAET) -> void:
	var ev := InputEventMouseButton.new()
	ev.device = geraet
	ev.button_index = knopf
	ev.pressed = an
	ev.position = wo
	ev.global_position = wo
	get_viewport().push_input(ev, true)


## Langsam wischen = genau, schnell = weit. Gemessen wird über die Zeit, damit es bei 25 und bei 120 Bildern gleich weit dreht.
## Ein Daumen, der nur auf einem Knopf ruht, dreht nichts, und danach geht es ohne Sprung los.
func _wisch_weg(f: Dictionary, weg: Vector2, us: int) -> Vector2:
	var s := (us - int(f.get("us", us))) / 1000000.0
	f.strecke = f.get("strecke", 0.0) + weg.length()
	if s >= 0.004:  # mehrere Meldungen im selben Bild zählen zusammen
		f.tempo = lerpf(f.get("tempo", 0.0), f.strecke / minf(s, 0.12), 1.0 - exp(-s / 0.03))
		f.strecke = 0.0
		f.us = us
	if f.has("ruht") and not f.has("dreht"):
		f.ruht += weg
		if f.ruht.length() <= DAUMEN_RUHT:
			return Vector2.ZERO
		f.dreht = true
		weg = f.ruht - f.ruht.limit_length(DAUMEN_RUHT)
	return weg * lerpf(WISCH_KRAFT.x, WISCH_KRAFT.y, smoothstep(WISCH_TEMPO.x, WISCH_TEMPO.y, f.get("tempo", 0.0)))


func _blick(weg: Vector2) -> void:
	if weg == Vector2.ZERO:
		return
	var ev := InputEventMouseMotion.new()
	ev.device = GERAET
	ev.position = NEBEN
	ev.global_position = NEBEN
	ev.relative = weg * WISCH
	get_viewport().push_input(ev, true)


func _joy_setzen(v: Vector2) -> void:
	joy = Vector2.ZERO
	if v.length() > JOY_LEER:  # läuft sofort los und ist früh auf vollem Tempo. Was Godot bei kleinen Werten verschluckt, kommt vorne dazu
		joy = v.normalized() * lerpf(InputMap.action_get_deadzone("move_left") + 0.15, 1.0, clampf((v.length() - JOY_LEER) / (JOY_VOLL - JOY_LEER), 0.0, 1.0))
	var staerke := [-joy.x, joy.x, -joy.y, joy.y]
	for i in 4:
		if staerke[i] > 0.0:
			Input.action_press(LAUFEN[i], staerke[i])
		else:
			Input.action_release(LAUFEN[i])
	if v.length() > RENNEN:
		Input.action_press("sprint")
	else:
		Input.action_release("sprint")
	queue_redraw()


# ================================================================ Malen

func _malen() -> void:
	if main == null or not visible:
		return
	if mehr:
		draw_rect(get_global_transform().affine_inverse() * get_viewport_rect(), Color(0.02, 0.04, 0.02, 0.55))
		draw_style_box(main.guistil.brett(), _mehr_brett(knoepfe.size() - 1))
	elif _darf_laufen():
		var tippt := finger.values().any(func(f): return f.art == "joy")
		var c := joy_mitte if tippt else Vector2(170, size.y - 160)
		_scheibe(c, JOY_R, HOLZ, RAND, 3.0)
		var k := c + (joy_ort - joy_mitte).limit_length(JOY_R) if tippt else c
		_scheibe(k, 36, AN if Input.is_action_pressed("sprint") else Color(0.95, 0.88, 0.72, 0.8), Color.TRANSPARENT, 0.0)
	for b in knoepfe:
		var an: bool = gehalten.has(b.id) or b.get("hell", false) or finger.values().any(func(f): return f.art == "knopf" and f.b.id == b.id)
		var blass: bool = b.get("blass", false) and not an
		if b.has("kachel"):
			draw_style_box(main.guistil.leiste_sb(an), Rect2(b.p - b.kachel * 0.5, b.kachel))
			var pfeil: float = {"lenk_l": -1.0, "lenk_r": 1.0}.get(b.id, 0.0)   # Lenken: großer Pfeil statt leerer Kiste
			if pfeil != 0.0:
				draw_colored_polygon(PackedVector2Array([b.p + Vector2(38 * pfeil, -14), b.p + Vector2(-26 * pfeil, -56), b.p + Vector2(-26 * pfeil, 28)]), Color(1.0, 0.8, 0.25, 1.0 if an else 0.85))
		else:
			_scheibe(b.p, b.r, Color(HOLZ, HOLZ.a * (0.55 if blass else 1.0)), Color.TRANSPARENT, 0.0)
			if b.has("farbe"):
				_scheibe(b.p, b.r * (0.8 if an else 0.88), Color(b.farbe, 0.95 if an else 0.62), Color.TRANSPARENT, 0.0)
			_scheibe(b.p, b.r, Color.TRANSPARENT, AN if an else Color(RAND, 0.4 if blass else RAND.a), 5.0 if an else 3.0)
	if not ecken.is_empty():  # Runde 210: alle Kreise in einem Zeichen-Aufruf statt zwei je Knopf
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), range(ecken.size()), ecken, eckfarben)
		ecken = PackedVector2Array()
		eckfarben = PackedColorArray()
	for b in knoepfe:
		_inhalt(b, 0.55 if b.get("blass", false) and not (gehalten.has(b.id) or b.get("hell", false) or finger.values().any(func(f): return f.art == "knopf" and f.b.id == b.id)) else 1.0)
		if b.get("punkt", false):
			draw_circle(b.p + Vector2(b.r, -b.r) * 0.7, 11.0, Color(0.24, 0.05, 0.02))
			draw_circle(b.p + Vector2(b.r, -b.r) * 0.7, 9.0, Color(0.95, 0.22, 0.12))
	var schreibt := _schreibfeld()
	if schreibt != "":
		var brett := Rect2(size.x * 0.2, 8, size.x * 0.6, 56)
		draw_style_box(main.guistil.brett(), brett)
		draw_string(main.font_bold, brett.position + Vector2(16, 38), schreibt, HORIZONTAL_ALIGNMENT_CENTER, brett.size.x - 32, 26, Color(1, 0.96, 0.86))


var ecken := PackedVector2Array()
var eckfarben := PackedColorArray()
var ringe := {}          # [r, dick, Farbe] -> [Ecken um 0, Farben]

## Kreis mit Rand (durchsichtige Farbe = ohne) zum Sammeln, außen ein Bildpunkt weich wie bei draw_arc
func _scheibe(c: Vector2, r: float, innen: Color, rand: Color, dick: float) -> void:
	for k in [[r, 0.0, innen], [r, dick, rand]]:
		if k[2].a <= 0.0:
			continue
		if ringe.size() > 200:
			ringe.clear()
		if not ringe.has(k):
			ringe[k] = _ring(k[0], k[1], k[2])
		ecken.append_array(Transform2D(0.0, c) * (ringe[k][0] as PackedVector2Array))
		eckfarben.append_array(ringe[k][1])


func _ring(r: float, dick: float, f: Color) -> Array:
	const N := 40
	var leer := Color(f, 0.0)
	var a := r - dick * 0.5
	var z := r + dick * 0.5
	var p := PackedVector2Array()
	var farben := PackedColorArray()
	for g in [[0.0, r, f, f]] if dick <= 0.0 else [[a - 1.0, a, leer, f], [a, z, f, f], [z, z + 1.0, f, leer]]:
		for i in N:
			var u := Vector2.from_angle(TAU * i / N)
			var v := Vector2.from_angle(TAU * (i + 1) / N)
			p.append_array([u * g[0], u * g[1], v * g[1], u * g[0], v * g[1], v * g[0]])
			farben.append_array([g[2], g[3], g[3], g[2], g[3], g[2]])
	return [p, farben]


## Schildchen mit der Aufschrift: am Knopf unten auf dem Rand, auf der Kachel unten drin. Leer, wenn es keins gibt
func _schild(b: Dictionary) -> Dictionary:
	var t := tr(b.text)
	if t.length() <= 2:
		return {}
	var f: Font = main.font_bold
	var gr := 20 if b.has("kachel") else (18 if b.r >= 48 else 16)
	var platz: float = b.kachel.x - 12.0 if b.has("kachel") else b.r * 2.0 + 8.0
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, gr).x
	while w > platz - 8.0 and gr > 12:
		gr -= 1
		w = f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, gr).x
	var h := gr + 6.0
	var y: float = b.p.y + (b.kachel.y * 0.5 - h * 0.5 - 8.0 if b.has("kachel") else (b.r - h * 0.5 + 4.0 if b.bild != "" else 0.0))
	return {"t": t, "gr": gr, "w": w, "r": Rect2(b.p.x - w * 0.5 - 6.0, y - h * 0.5, w + 12.0, h)}


func _inhalt(b: Dictionary, deckt := 1.0) -> void:
	var f: Font = main.font_bold
	var bild: Texture2D = main.icon_tex(b.bild) if b.bild != "" else null
	if bild:
		var s: float = 84.0 if b.has("kachel") else b.r * 1.4
		var hoch: float = 14.0 if b.has("kachel") else b.r * 0.14
		draw_texture_rect(bild, Rect2(b.p - Vector2(s * 0.5, s * 0.5 + hoch), Vector2(s, s)), false, Color(1, 1, 1, deckt))
	var sch := _schild(b)
	if sch.is_empty():  # ein, zwei Zeichen: groß in die Mitte
		var t := tr(b.text)
		var gr := int(b.r * 0.9)
		var p: Vector2 = b.p + Vector2(-f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, gr).x * 0.5, gr * 0.36)
		draw_string_outline(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, gr, 7, Color(0.08, 0.04, 0.02, 0.95))
		draw_string(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, gr, Color(1, 0.96, 0.86))
		return
	if deckt < 1.0:  # blass: das Bild sagt genug
		return
	if bild and not b.has("kachel"):
		draw_style_box(_brettchen(), sch.r)
	draw_string(f, Vector2(sch.r.position.x + 6.0, sch.r.get_center().y + sch.gr * 0.35), sch.t, HORIZONTAL_ALIGNMENT_LEFT, -1, sch.gr, Color(1, 0.96, 0.86))


var _sb: StyleBoxFlat
func _brettchen() -> StyleBoxFlat:
	if _sb == null:
		_sb = StyleBoxFlat.new()
		_sb.bg_color = Color(0.24, 0.14, 0.06, 0.95)
		_sb.border_color = Color(0.6, 0.42, 0.18)
		_sb.set_border_width_all(1)
		_sb.set_corner_radius_all(6)
	return _sb


# ================================================================ Prüfen

func _tipp(i: int, p: Vector2, an: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = p
	e.pressed = an
	get_viewport().push_input(e, true)


func _wisch(i: int, p: Vector2, weg: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = p + weg
	e.relative = weg
	get_viewport().push_input(e, true)


func _finde(id: String) -> Vector2:
	knoepfe = _liste(lage())
	for b in knoepfe:
		if b.id == id:
			return b.p
	return Vector2.INF


## Kontrollbilder (--mobile --handybild), deutsch; mit --englisch englisch
func posen() -> void:
	var m = main
	m.get_window().size = Vector2i(1200, 540)
	if not "--englisch" in OS.get_cmdline_user_args():  # die Test-Rechner sind englisch
		m.cfg.sprache = 0
		m.SPRACHE.setzen(0)
	var sp: Array = m.shot_posen
	var lp = m.local_player
	m.weapon_level = 3
	m.unlocked_zone = 6
	m.my_inv = {"kokos": 3, "melone": 1, "juwel": 2, "banane": 4}
	m.prog.rune = {m.RUNES.keys()[0]: 1}  # sonst bleibt das Juwelen-Bild zu
	folgt = true
	var hin := func(ort: Vector3, yaw: float, oben: bool) -> void:
		mehr = false
		if m.build_mode:
			m.toggle_build()
		m.funktionen.fotos._hoch(false)
		m.open_overlay("")
		ansicht_setzen(2 if oben else 0)
		lp.position = ort
		lp.yaw = yaw
		lp.pitch = -0.12
	# am Baum: einer, hinter dem Platz für die Kamera ist
	var wald: Vector3 = m.SPAWN + Vector3(0, 0, -70)
	var baeume: Array = m._trees_near(wald, 60.0).filter(func(i): return m._trees_near(m.tree_pos(i) + Vector3(0, 0, 6.0), 4.5).is_empty())
	var bi: int = baeume[0] if not baeume.is_empty() else m._trees_near(wald, 80.0)[0]
	var am_baum: Vector3 = m.tree_pos(bi) + Vector3(0, 0.6, m.tree_r(bi) + 1.4)
	# am Weg im Camp: vor der Mühle
	var am_weg: Vector3 = m.station_pos.muehle + Vector3(4, 0.6, 8.5)
	_ich_posen(sp, hin, am_baum, am_weg)
	for o in [["", false], ["_oben", true]]:
		sp.append(["hb_weg" + o[0], hin.bind(am_weg, 0.5, o[1])])
		sp.append(["hb_baum" + o[0], hin.bind(am_baum, 0.0, o[1])])
	sp.append(["hb_mehr", func():
		hin.call(am_weg, 0.5, false)
		mehr = true])
	sp.append(["hb_bauen", func():
		hin.call(am_weg, 0.5, false)
		m.toggle_build()])
	for i in 3:
		sp.append(["hb_foto%d" % i, func():
			hin.call(am_weg, 0.5, false)
			m.funktionen.fotos.taste()
			await get_tree().create_timer(0.4).timeout
			m.funktionen.fotos._modus_setzen(i)])
	sp.append(["hb_voll", func():  # alles auf einmal: volle Tasche, Helfer, Haken, Fähigkeiten
		hin.call(am_baum, 0.0, false)
		m.carry[m._my_id()] = 3
		m.prog.haken = 1
		m.prog.kapi = 1
		for k in m.faehig.LISTE.keys().slice(0, 5):
			m.prog[k] = 1])
	for k in ["holztafel", "weltkarte", "inventar", "einstellungen", "juwel", "tippbuch", "team", "schmiede", "muehle", "schreinerei"]:
		sp.append(["hf_" + k, func():
			hin.call(m.station_pos[k] + Vector3(0, 0.6, 5) if m.station_pos.has(k) else am_weg, 0.0, false)
			if k == "holztafel":
				m.holztafel.umschalten()
			elif k == "juwel":
				m.juwelen.umschalten()
			elif k == "tippbuch":
				m.tutor.oeffnen()
			else:
				m.open_overlay(k)])
	sp.append(["h198_zeichen", func():
		hin.call(am_weg, 0.0, false)
		m.open_overlay("weltkarte")
		m.karte.leiste_auf = true
		m.karte.blatt.queue_redraw()])
	for auf in [false, true]:
		sp.append(["h198_rucksack%d" % int(auf), func():
			hin.call(am_weg, 0.0, false)
			m.my_inv = {"kokos": 4, "banane": 12, "juwel": 2, "kohle": 7, "stuhl": 1, "kupfer": 5, "trank_kraft": 1, "goldfisch": 1, "harz": 9, "feuerwerk": 2, "samen": 3, "keil": 1, "schrank": 2}
			m.funktionen.gepaeck.sucht = auf
			m.open_overlay("inventar")])
	sp.append(["hb_breit", func():  # kürzeres Handy, 16 zu 9
		m.get_window().size = Vector2i(1200, 675)
		hin.call(am_baum, 0.0, false)])

	# Update 195: Hinweise, die sich verdeckt haben, und Neues in den Einstellungen
	sp.append(["h195_laster", func():
		var ln: Node3D = m.laster.node
		hin.call(am_weg, 0.0, false)
		m._pose(ln.global_transform * Vector3(-4.6, 0.5, 1.0), ln.global_transform * Vector3(0, 1.0, 1.0), -0.1)])
	sp.append(["h198_laster", func():  # drei Zeilen Meldung schieben den Hinweis nach unten auf die Info-Karte zu
		m.meld.jetzt = {}
		m.meld.schlange = []
		m.meld.sofort("Ein uralter WÄCHTER-BAUM bewacht den Weg in Zone 7! Erst wenn er fällt, geht es weiter.")])
	sp.append(["h195_affenstand", func():
		var an: Node3D = m.affen.node
		hin.call(am_weg, 0.0, false)
		m._pose(an.global_transform * Vector3(1.2, 0.5, -4.0), an.global_transform * Vector3(0, 1.4, 0), -0.12)
		m.kurs.rufen(m.affen.verkaeufer, "Lärm-Topf! Affen hassen Krach!")])
	sp.append(["h195_komfort", func():
		hin.call(am_weg, 0.5, false)
		m.komfort.hund.bericht = "Test"
		m.einst_tab = 4
		m.open_overlay("einstellungen")])
	sp.append(["h195_ruckel", func():
		hin.call(am_weg, 0.5, false)
		m.komfort.ruckel.schalten(true)])
	# Update 167: was seit 157 neu ist, dazu ein Handy mit Kamera-Loch links
	sp.append(["hn_loch", func():
		m.get_window().size = Vector2i(1200, 540)
		m._ui_groesse()
		m.rand_setzen(Vector2(56, 0), Vector2(20, 0))
		hin.call(am_baum, 0.0, false)
		m.tutor.sagen("Unter [Mehr] liegt [Was ist das?]. Damit tippst du auf einen Baum und liest, was es ist.")])
	sp.append(["hn_erklaeren", func():
		m.rand_setzen(Vector2.ZERO, Vector2.ZERO)
		m.tutor.talk_t = 0.0
		hin.call(am_baum, 0.0, false)
		await get_tree().create_timer(0.6).timeout
		_erklaeren_an()
		erklaer_ort = lp.cam.unproject_position(m.tree_pos(bi) + Vector3(0, 2.5, 0))])
	sp.append(["hn_instrument", func():
		_erklaeren_aus()
		hin.call(am_weg, 0.5, false)
		m.funktionen.campmusik.nehmen(0)])
	for k in ["tagebuch", "inventar", "fk_Kapitel"]:
		sp.append(["hn_" + k, func():
			m.funktionen.campmusik.weglegen()
			m.my_inv = {"kokos": 3, "melone": 1, "juwel": 2, "banane": 4, "goldpilz": 1, "joint": 2, "pilz": 3}
			hin.call(am_weg, 0.5, false)
			m.open_overlay(k)])
	sp.append(["hn_breit_lumi", func():
		mehr = false
		m.get_window().size = Vector2i(1200, 675)
		m._ui_groesse()
		hin.call(am_baum, 0.0, false)
		m.tutor.sagen("Von oben hackt deine Axt von allein, sobald du vor einem Baum stehst.")])

	# kleine Spiele (_sonder)
	var h = m.halle
	var hin_halle := func(p: Vector3) -> void:
		m.open_overlay("")
		m.sicht_oben(false)
		m.money = 1000000.0
		lp.position = h.wpos(p) + Vector3(0, 0.4, 0)
		var v: Vector3 = h.hall.global_basis * Vector3(0, 0, 1)
		lp.yaw = atan2(-v.x, -v.z)
		lp.pitch = -0.1
	sp.append(["hs_automat", hin_halle.bind(Vector3(h.SLOT_X[1], 0, h.SLOT_Z - 1.6))])
	sp.append(["hs_huetchen", func():
		hin_halle.call(h.HUT_POS + Vector3(0, 0, -1.6))
		h.hut_wer = 1
		h.hut_phase = "waehlen"])
	sp.append(["hs_karten", func():
		h.hut_phase = ""
		h.hut_wer = 0
		hin_halle.call(h.HL_POS + Vector3(0, 0, -1.6))
		h.req_hl_start(1)])
	sp.append(["hs_laster", func():
		m.laster.besetzt.rpc(1, 0)])
	sp.append(["hs_schnitzen", func():
		m.laster.besetzt.rpc(0, 0)
		m.komfort.ruckel.schalten(false)
		m.tutor.talk_t = 0.0
		var park = m.bauwerk.park
		lp.position = park.node.global_transform * (park.BOCK + park.DREH) + Vector3(0, 0.3, 2.0)
		lp.yaw = 0.0
		m.wood_store = 1000.0
		park.req_start(park.wahl)])
	sp.append(["hs_amboss", func():
		m.bauwerk.park._ende(false)
		m.sicht_oben(false)
		lp.position = m.schmiede2.st.global_transform * Vector3(0, 0.3, -3.0)
		m.schmiede2.phase = ""
		m.money = 1e12
		m.tool_level = 3
		m.schmiede2.starten("tool")])
	sp.append(["h198_glut", func():
		m.schmiede2.frei = true
		m.schmiede2.hitze = 0.8])


## Update 201: Ich-Sicht am Handy in jeder Lage (--posen=hi_...)
func _ich_posen(sp: Array, hin: Callable, am_baum: Vector3, am_weg: Vector3) -> void:
	var m = main
	var lp = m.local_player
	var ich := func(ort: Vector3, yaw: float, pitch := -0.12) -> void:
		m.funktionen.campmusik.weglegen()
		lp.riding = false
		m.carry[m._my_id()] = 0
		hin.call(ort, yaw, false)
		ansicht_setzen(1)
		lp.pitch = pitch
	sp.append(["hi_weg", ich.bind(am_weg, 0.5)])
	sp.append(["hi_baum", func():
		ich.call(am_baum, 0.0)
		await get_tree().create_timer(0.8).timeout
		_tippe("axt")])
	sp.append(["hi_tragen", func():
		ich.call(am_weg, 0.5)
		m.carry[m._my_id()] = 3])
	sp.append(["hi_kaufen", func():
		var o: Vector3 = m.geschichten.opa_pos()
		var v := Vector3(-0.6, 0, 0.8)
		ich.call(o + v * 2.0 + Vector3(0, 0.4, 0), atan2(v.x, v.z))])
	sp.append(["hi_tragen2", func():
		ich.call(am_baum, 0.0)
		m.carry[m._my_id()] = 3
		await get_tree().create_timer(0.8).timeout
		_tippe("axt")])
	sp.append(["hi_bauen", func():
		ich.call(am_weg, 0.5)
		m.toggle_build()])
	sp.append(["hi_reiten", func():
		ich.call(am_weg, 0.5)
		m.prog.kapi = 1
		lp.aufsitzen("kapi")])
	sp.append(["hi_boot", func():
		ich.call(am_weg, 0.0)
		m._ride_start("floss", m.SEA_A, m.DOCK_END + Vector3(0, -0.05, 3.5), 60.0, 0.0)
		lp.ride_t = 0.3])
	sp.append(["hi_tauchen", func():
		lp.ride_t = -1.0
		if m.ride_vis:
			m.ride_vis.visible = false
		m.ride_kind = ""
		var w = m.draussen.insel.wrack
		await m.draussen.insel.ort._pose(w.WRACK + Vector3(-9, 5.6, 12), w.WRACK, -0.25)
		w.taucht = true
		w.luft = 11.0
		lp.global_position = w.ort() + Vector3(-9, 4.0, 12)])
	sp.append(["hi_instrument", func():
		m.draussen.insel.wrack._ende()
		ich.call(am_weg, 0.5)
		m.funktionen.campmusik.nehmen(0)])
	sp.append(["hi_waechter", func():
		var id: int = m._spawn_random_special("waechter", m._polar(1, 0.9, 0.55))
		var s: Dictionary = m.specials[id]
		var weg: Vector3 = (m._flat(m.CENTER) - m._flat(s.pos)).normalized()
		ich.call(m._flat(s.pos) + weg * (float(s.r) + 4.2) + Vector3(0, 0.5, 0), atan2(weg.x, weg.z), 0.12)
		await get_tree().create_timer(0.8).timeout
		_tippe("axt")])
	sp.append(["hi_laster", func():
		ich.call(am_weg, 0.5)
		m.laster.besetzt.rpc(1, 0)])
	for g in [80, 130]:
		sp.append(["hi_knopf%d" % g, func():
			m.laster.besetzt.rpc(0, 0)
			m.cfg.knopf = float(g)
			ich.call(am_baum, 0.0)
			m.carry[m._my_id()] = 3
			m.prog.haken = 1
			for k in m.faehig.LISTE.keys().slice(0, 5):
				m.prog[k] = 1])
	sp.append(["hi_breit", func():
		m.cfg.knopf = 100.0
		m.get_window().size = Vector2i(1200, 675)
		ich.call(am_baum, 0.0)
		await get_tree().create_timer(0.8).timeout
		_tippe("axt")])
	sp.append(["hi_breit_weg", ich.bind(am_weg, 0.5)])
	sp.append(["hi_breit_hinten", hin.bind(am_baum, 0.0, false)])
	sp.append(["hi_breit_oben", hin.bind(am_baum, 0.0, true)])
	sp.append(["hi_tablet", func():
		m.get_window().size = Vector2i(1200, 900)
		ich.call(am_baum, 0.0)])
	sp.append(["hi_einst", func():
		m.get_window().size = Vector2i(1200, 540)
		ich.call(am_weg, 0.5)
		m.einst_tab = 2
		m.open_overlay("einstellungen")])
	sp.append(["hi_zurueck", func(): m.get_window().size = Vector2i(1200, 540)])


## Update 201: Ansicht wechseln und merken, Weiterhacken, Wischen, langsame Bilder
func _steuer_test() -> Array:
	var f := []
	var m = main
	var lp = m.local_player
	var warte := func(s: float): await get_tree().create_timer(s).timeout
	ansicht_setzen(0)
	for n in [1, 2, 0]:
		if _liste("spiel").filter(func(b): return b.id == "sicht")[0].text != SICHTEN[n][0]:
			f.append("touch: Ansicht-Knopf sagt nicht, was kommt")
		await _tippe("sicht")
		var cf := ConfigFile.new()
		m.SPEICHER.cfg_lesen(cf, m.SETTINGS_PATH)
		var da := [lp.first_person, lp.mob, cf.get_value("einstellungen", "ich", null), cf.get_value("einstellungen", "oben", null)]
		if da != [n == 1, n == 2, n == 1, n == 2]:
			f.append("touch: Ansicht %d stimmt nicht %s" % [n, da])
	# Reiten, Laster und Foto geben die Ich-Sicht zurück
	ansicht_setzen(1)
	lp.toggle_view()
	await warte.call(0.3)
	if not lp.first_person:
		f.append("touch: Ich-Sicht kommt nicht wieder")
	m.laster.besetzt.rpc(1, 0)
	await warte.call(0.3)
	if lp.first_person:
		f.append("touch: am Steuer steht die Kamera nicht hinter dem Laster")
	m.laster.besetzt.rpc(0, 0)
	await warte.call(0.3)
	if not lp.first_person or lp.spring.spring_length > 0.1:
		f.append("touch: nach dem Laster keine Ich-Sicht")
	# Weiterhacken, dazu 25 Bilder pro Sekunde
	var fps := Engine.max_fps
	Engine.max_fps = 25
	var ort: Vector3 = lp.global_position
	var bi := -1   # einer, der allein steht
	for i in m._trees_near(ort, 120.0):
		if not m._tz_locked(i) and (bi < 0 or m._trees_near(m.tree_pos(i), 9.0).size() < m._trees_near(m.tree_pos(bi), 9.0).size()):
			bi = i
	var hp: float = m.t_hp[bi]
	m.t_hp[bi] = 1.0e6   # höher gehen kleine Treffer in der Rundung unter
	lp.velocity = Vector3.ZERO
	lp.global_position = m.tree_pos(bi) + Vector3(0, 0.3, m.tree_r(bi) + 1.6)
	lp.yaw = 0.0
	lp.pitch = -0.15
	await warte.call(0.5)
	for n in [0, 1]:
		ansicht_setzen(n)
		await warte.call(0.5)
		if not m.aim_info.get("near", false):
			f.append("touch: Zielmagnet findet den Baum nicht (Ansicht %d, Abstand %.1f, Ziel %s, lebt %s, Auto-Baum %d)" % [n, lp.global_position.distance_to(m.tree_pos(bi)), m.aim_info, m.t_hp[bi] > 0.0, bi])
		m.t_hp[bi] = 1.0e6   # noch einmal: ein angehauener Baum kann inzwischen geheilt sein, dann fällt er mitten in der Prüfung
		await _tippe("axt")
		var vor: float = m.t_hp[bi]
		await warte.call(1.2)
		if not lp.weiter or not lp.chopping or m.t_hp[bi] >= vor:
			f.append("touch: Antippen hackt nicht weiter (Ansicht %d, %s, %s)" % [n, lp.weiter, vor - m.t_hp[bi]])
		if n == 0:
			await _tippe("axt", 0.7)   # halten und loslassen hört auf
			if lp.weiter:
				f.append("touch: Loslassen hört nicht auf zu hacken")
	# Runde 214: jeder Weg, auf dem das Weiterhacken früher abbrach
	var hackt := func(was: String, soll: bool, will := true) -> void:
		if lp.chopping != soll or lp.weiter != will:
			f.append("touch: Axt, %s: hackt %s, macht weiter %s" % [was, lp.chopping, lp.weiter])
	lp.yaw = PI   # aus den eigenen Augen weggeschaut: Pause, zurückgeschaut: weiter
	lp.pitch = 0.9
	await warte.call(1.2)
	hackt.call("weggeschaut", false)
	lp.yaw = 0.0
	lp.pitch = -0.15
	await warte.call(0.4)
	hackt.call("wieder hingeschaut", true)
	ansicht_setzen(0)
	await warte.call(0.4)
	lp.yaw = 2.0   # von hinten: umschauen stört nicht
	await warte.call(1.2)
	hackt.call("umgeschaut", true)
	if lp.fest_key != "t%d" % bi:
		f.append("touch: die Axt springt auf ein anderes Ziel (%s)" % lp.fest_key)
	lp.yaw = 0.0
	await warte.call(0.3)
	for i in 3:   # noch mal tippen, auch mit verrutschtem Daumen und länger, hört nicht auf
		var ax := _finde("axt")
		_tipp(3, ax, true)
		_wisch(3, ax, Vector2(20, -15))
		await warte.call(0.1 * (i + 1))
		_tipp(3, ax, false)
		await warte.call(0.3)
		hackt.call("Tipp %d" % (i + 1), true)
	var vorn: Vector3 = m.tree_pos(bi) + Vector3(0, 0.3, m.tree_r(bi) + 1.6)
	lp.global_position = vorn + Vector3(0, 0, 4)   # weggegangen hört auf
	await warte.call(1.4)
	hackt.call("weggegangen", false, false)
	await _tippe("axt")   # schon beim Hinlaufen getippt, der andere Daumen läuft: am Baum geht es los
	_tipp(0, Vector2(size.x * 0.12, size.y * 0.75), true)
	await warte.call(0.5)
	hackt.call("vor dem Baum getippt", false)
	_tipp(0, Vector2(size.x * 0.12, size.y * 0.75), false)
	lp.global_position = vorn
	await warte.call(0.6)
	hackt.call("am Baum angekommen", true)
	m.t_state[bi] = 1   # gefallen: sie wartet auf den nächsten
	await warte.call(1.5)
	hackt.call("Baum gefallen", false)
	m.t_state[bi] = 0
	await warte.call(0.5)
	hackt.call("nächster Baum", true)
	await _tippe("axt", 0.7)
	hackt.call("lange gehalten", false, false)
	m.t_hp[bi] = hp
	# Springen und Hacken gehen auch, wenn Drücken und Loslassen im selben langsamen Bild liegen
	for id in ["springen", "axt"]:
		var p := _finde(id)
		_tipp(3, p, true)
		_tipp(3, p, false)
		var kam := false
		for k in 6:
			await get_tree().physics_frame
			kam = kam or (lp.velocity.y > 1.0 if id == "springen" else lp.chopping)
		if not kam:
			f.append("touch: kurzes Antippen von %s geht bei 25 Bildern verloren" % id)
	lp.weiter = false
	# losgelaufen wird im nächsten Takt mit vollem Tempo, angehalten auch
	await warte.call(0.8)
	var links := Vector2(size.x * 0.12, size.y * 0.75)
	_tipp(0, links, true)
	_wisch(0, links, Vector2(0, JOY_R * JOY_VOLL))
	for k in 2:
		await get_tree().physics_frame
	await get_tree().physics_frame
	if Vector2(lp.velocity.x, lp.velocity.z).length() < lp.WALK * 0.9:
		f.append("touch: läuft zu langsam los (%.1f)" % Vector2(lp.velocity.x, lp.velocity.z).length())
	_tipp(0, links, false)
	for k in 3:
		await get_tree().physics_frame
	if Vector2(lp.velocity.x, lp.velocity.z).length() > 0.1:
		f.append("touch: hält nicht sofort an")
	Engine.max_fps = fps
	# derselbe Wisch dreht bei 25 und bei 60 Bildern gleich weit, langsam gewischt deutlich weniger
	var dreht := func(bilder: float, s: float) -> float:
		var g := {"us": 0}
		var summe := 0.0
		var n := roundi(s * bilder)
		for i in n:
			summe += _wisch_weg(g, Vector2(300.0 / n, 0), roundi((i + 1) * 1000000.0 / bilder)).x
		return summe
	if absf(dreht.call(25.0, 0.2) / dreht.call(60.0, 0.2) - 1.0) > 0.12 or dreht.call(60.0, 0.2) < dreht.call(60.0, 2.0) * 1.8:
		f.append("touch: Wischen hängt an den Bildern (%.0f, %.0f, langsam %.0f)" % [dreht.call(25.0, 0.2), dreht.call(60.0, 0.2), dreht.call(60.0, 2.0)])
	# der Blick dreht im selben Bild, ein ruhender Daumen auf der Axt dreht nichts
	var mitte := size * Vector2(0.6, 0.35)
	var y0: float = lp.yaw
	_tipp(1, mitte, true)
	if lp.yaw != y0:
		f.append("touch: Blick springt beim Aufsetzen")
	_wisch(1, mitte, Vector2(60, 0))
	if lp.yaw == y0 or not is_equal_approx(lp.pivot.rotation.y, wrapf(lp.yaw, -PI, PI)) and absf(angle_difference(lp.pivot.rotation.y, lp.yaw)) > 0.001:
		f.append("touch: Blick kommt ein Bild zu spät")
	_tipp(1, mitte, false)
	y0 = lp.yaw
	var axt := _finde("axt")
	_tipp(2, axt, true)
	for i in 6:
		_wisch(2, axt, Vector2(3 if i % 2 else -3, 2 if i % 2 else -2))
	if lp.yaw != y0:
		f.append("touch: ruhender Daumen dreht den Blick")
	_wisch(2, axt, Vector2(60, 0))
	if lp.yaw == y0:
		f.append("touch: Wischen auf der Axt dreht nicht")
	_tipp(2, axt, false)
	# Aufschrift vom Benutzen-Knopf und Vibrieren
	for paar in [["[E] Mit Opa Ewald reden", "Reden"], ["[E] Rucksack verkaufen", "Verkaufen"], ["[E] Kaufen: 3 x Banane", "Kaufen"], ["[E] Aussteigen", "Aussteigen"], ["[E] Upgrades", "Benutzen"], ["", "Benutzen"]]:
		if wort(paar[0]) != paar[1]:
			f.append("touch: '%s' wird zu %s" % [paar[0], wort(paar[0])])
	var war: bool = m.cfg.vibr_kauf
	for an in [false, true]:
		gespuert = ""
		m.cfg.vibr_kauf = an
		spueren("kauf")
		if (gespuert == "kauf") != an:
			f.append("touch: Vibrieren an/aus stimmt nicht")
	m.cfg.vibr_kauf = war
	ansicht_setzen(0)
	lp.global_position = ort
	lp.velocity = Vector3.ZERO
	return f


func selbsttest() -> Array:
	var f := []
	var lp = main.local_player
	var warte := func(s: float): await get_tree().create_timer(s).timeout
	main.open_overlay("")
	main.sicht_oben(false)
	var fenster: Window = main.get_window()
	if fenster.size.x < 600:  # ohne Bildschirm ist das Fenster nur 64 Punkte groß, da liegt alles übereinander
		fenster.size = Vector2i(1200, 540)
		main._ui_groesse()
	await warte.call(0.6)  # die Kamera dreht sich nach dem Fenster eines Tests davor noch 0,45 s zur Station
	if lage() != "spiel":
		return ["touch: Lage %s statt spiel" % lage()]
	var reden: String = main.interact.mit_taste(tr("[E] Mit %s reden") % "Opa")
	if not reden.begins_with("[E]"):
		f.append("touch: übersetzter Hinweis gilt als gesperrt: " + reden)
	# laufen, umschauen und hacken gleichzeitig mit drei Fingern
	var ab: Vector3 = lp.global_position
	var y0: float = lp.yaw
	var links := Vector2(size.x * 0.12, size.y * 0.75)
	_tipp(0, links, true)
	_wisch(0, links, Vector2(0, -JOY_R * 1.5))
	_tipp(1, size * Vector2(0.6, 0.35), true)
	_wisch(1, size * Vector2(0.6, 0.35), Vector2(120, 0))
	var axt := _finde("axt")
	_tipp(2, axt, true)
	await warte.call(0.5)
	if lp.global_position.distance_to(ab) < 0.4:
		f.append("touch: Joystick bewegt nicht (%.2f m)" % lp.global_position.distance_to(ab))
	if not Input.is_action_pressed("sprint"):
		f.append("touch: weit ziehen rennt nicht")
	if absf(lp.yaw - y0) < 0.2:
		f.append("touch: Wischen dreht nicht")
	if not Input.is_action_pressed("chop") or not lp.chopping:
		f.append("touch: Axt-Knopf hackt nicht")
	for i in 3:
		_tipp(i, Vector2.ZERO, false)
	await warte.call(0.2)
	for a in ["chop", "sprint", "move_forward"]:
		if Input.is_action_pressed(a):
			f.append("touch: %s bleibt hängen" % a)
	# der Hinweis über dem Ding ist selbst ein Knopf, unsichtbar nicht
	var pille: Control = main.hud2.pill
	var war_da := pille.visible
	knoepfe = _liste("spiel")
	pille.visible = true
	var auf_pille := pille.get_global_rect().get_center() - position
	if _pille_bei(auf_pille).get("id", "") != "benutzen":
		f.append("touch: Hinweis über dem Ding lässt sich nicht antippen")
	pille.visible = false
	if not _pille_bei(auf_pille).is_empty():
		f.append("touch: unsichtbarer Hinweis fängt den Finger")
	pille.visible = war_da
	# Update 167: Erklären mit dem Finger, Instrument weglegen
	_erklaeren_an()
	_tipp(5, size * Vector2(0.55, 0.45), true)
	_tipp(5, size * Vector2(0.55, 0.45), false)
	if erklaer_ort == Vector2.INF or _finde("erklaer_aus") == Vector2.INF or _finde("axt") != Vector2.INF:
		f.append("touch: Erklären nimmt den Finger nicht")
	_erklaeren_aus()
	# w_15: lange drücken erklärt, wischen nicht
	finger[5] = {"art": "blick", "seit": 0, "weg": 99.0, "ort": Vector2(300, 200)}
	_lang_pruefen(LANG_MS)
	if lang:
		f.append("touch: Wischen erklärt etwas")
	finger[5].weg = 0.0
	_lang_pruefen(LANG_MS)
	if not lang or erklaer_ort != Vector2(300, 200):
		f.append("touch: langes Drücken erklärt nichts")
	finger.erase(5)
	_lang_pruefen(LANG_MS + LANG_BLEIBT_MS + 1)
	if lang or erklaer_ort != Vector2.INF:
		f.append("touch: Kärtchen vom langen Drücken bleibt hängen")
	var musik: Node = main.funktionen.campmusik
	var ich0: int = musik.ich
	musik.ich = 0
	if _finde("benutzen") != Vector2.INF or _finde("axt") != Vector2.INF:
		f.append("touch: Instrument hat keine eigenen Knöpfe")
	musik.ich = ich0
	# Joystick bei Handys mit Kamera-Loch (unsere Fläche fängt dann nicht bei 0 an), nach dem Mitwandern und wenn der Daumen schon lag
	var platz := position
	position = Vector2(90, 0)
	_tipp(0, links, true)
	_wisch(0, links, Vector2(0, -JOY_R * 0.6))
	if absf(joy.x) > 0.02 or joy.y > -0.5:
		f.append("touch: Joystick schief neben dem Kamera-Loch %s" % joy)
	_wisch(0, links, Vector2(0, -JOY_R * 4.0))
	_wisch(0, links, Vector2(0, -JOY_R * 1.9))
	if joy.y < 0.3:
		f.append("touch: Joystick dreht nicht schnell um %s" % joy)
	loslassen()
	_wisch(0, links, Vector2(JOY_R, 0))
	_wisch(0, links, Vector2(JOY_R * 1.8, 0))
	if joy.x < 0.5:
		f.append("touch: liegender Daumen lenkt nicht weiter %s" % joy)
	_tipp(0, links, false)
	position = platz
	if joy != Vector2.ZERO:
		f.append("touch: Joystick bleibt hängen")
	f.append_array(_leiste_pruefen())
	f.append_array(await _anzeigen_pruefen())
	await warte.call(0.1)
	# jeder Knopf öffnet, Zurück schließt
	for paar in [["tafel", "holztafel"], ["karte", "weltkarte"], ["menue", "einstellungen"], ["rucksack", "inventar"], ["m_Team", "team"], ["m_Runen", "juwel" if main.rune_glow() != "" else ""]]:  # ohne Runen-Stein kommt nur ein Hinweis
		if paar[0].begins_with("m_"):
			mehr = true
		var p := _finde(paar[0])
		_tipp(0, p, true)
		_tipp(0, p, false)
		await warte.call(0.6)
		if main.overlay_kind != paar[1]:
			f.append("touch: %s öffnet '%s'" % [paar[0], main.overlay_kind])
		var z := _finde("zurueck")
		_tipp(0, z, true)
		_tipp(0, z, false)
		await warte.call(0.6)
		if main.overlay_kind != "":
			f.append("touch: Zurück schließt %s nicht" % main.overlay_kind)
			main.open_overlay("")
			await warte.call(0.3)
	# bleibt gedrückt, bis man noch einmal tippt
	for soll in [true, false]:
		var p := _finde("schleichen")
		_tipp(0, p, true)
		_tipp(0, p, false)
		await warte.call(0.15)
		if Input.is_action_pressed("schleichen") != soll:
			f.append("touch: Schleichen ist %s" % str(not soll))
	# Knopf weg (Winken auf dem Sofa, Laster ...): Schleichen geht mit aus
	gehalten["schleichen"] = _liste("spiel").filter(func(b): return b.id == "schleichen")[0]
	_druck(gehalten.schleichen, true)
	knoepfe = _liste("spiel")
	_schleichen_pruefen("spiel")
	var blieb := gehalten.has("schleichen")
	knoepfe = []
	_schleichen_pruefen("spiel")
	await warte.call(0.1)
	if not blieb or gehalten.has("schleichen") or Input.is_action_pressed("schleichen"):
		f.append("touch: Schleichen hängt ohne Knopf (%s)" % blieb)
	# auch der kleinste Knopf hört auf 9 mm, und zwischen zweien gilt der nähere
	knoepfe = [_k("a", "lo", Vector2(200, 200), 34, "", "", {}), _k("b", "lo", Vector2(290, 200), 40, "", "", {})]
	if _knopf_bei(Vector2(200, 247)).get("id", "") != "a" or _knopf_bei(Vector2(240, 200)).get("id", "") != "a" or _knopf_bei(Vector2(246, 200)).get("id", "") != "b":
		f.append("touch: kleine Knöpfe treffen falsch")
	# Karussell und Bandwagen: ein heller Knopf zum Absteigen
	var fahrt: Node = main.draussen.spaet
	var war := [lp.ride_t, fahrt.fahrt_z]
	if not fahrt.gaeste_dinge.is_empty():
		lp.ride_t = 0.5
		for z in [fahrt.gaeste_dinge.keys()[0], 0]:
			fahrt.fahrt_z = z
			var l := _liste("spiel")
			if l.any(func(b): return b.id == "springen" and b.text == "Absteigen") != (z != 0) or l.any(func(b): return b.id == "axt") or (z == 0 and l.any(func(b): return b.id == "springen")):
				f.append("touch: Knöpfe beim Mitfahren (%d) falsch" % z)
		lp.ride_t = war[0]
		fahrt.fahrt_z = war[1]
	# Bauen hin und zurück, Kamera hoch und weg
	for paar in [["m_Bauen", "bauen", "fertig"], ["m_Kamera", "foto", "zurueck"]]:
		mehr = true
		for id in [paar[0], paar[2]]:
			var p := _finde(id)
			_tipp(0, p, true)
			_tipp(0, p, false)
			await warte.call(0.5)
			var soll: String = paar[1] if id == paar[0] else "spiel"
			if lage() != soll:
				f.append("touch: nach %s ist die Lage %s" % [id, lage()])
	# beim Bauen: der zweite Finger setzt nichts, der Bauen-Knopf schon
	main.toggle_build()
	await warte.call(0.3)
	for paar in [[TIPP, false], [GERAET, true]]:
		var e := InputEventMouseButton.new()
		e.device = paar[0]
		e.button_index = MOUSE_BUTTON_WHEEL_UP
		e.pressed = true
		if main._build_input(e) != paar[1]:
			f.append("touch: Bauen hört auf Gerät %d falsch" % paar[0])
	main.toggle_build()
	await warte.call(0.3)
	# Rand für das Kamera-Loch: Knöpfe rücken mit und treffen noch. Anruf: nichts bleibt gedrückt
	main.rand_setzen(Vector2(60, 0), Vector2(40, 0))
	await warte.call(0.3)
	_tipp(0, _finde("axt") + position, true)
	await warte.call(0.2)
	if position.x < 1.0 or not Input.is_action_pressed("chop"):
		f.append("touch: Axt mit Rand nicht getroffen (%.0f)" % position.x)
	for c: Control in get_tree().get_nodes_in_group("randlos"):
		if not c.get_global_rect().is_equal_approx(get_viewport_rect()):
			f.append("touch: %s deckt mit Rand nur %s" % [c.get_path(), c.get_global_rect()])
	_tipp(1, position + size * Vector2(0.12, 0.75), true)
	_wisch(1, position + size * Vector2(0.12, 0.75), Vector2(0, -JOY_R * 1.5))
	notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await warte.call(0.2)
	for a in ["chop", "sprint", "move_forward"]:
		if Input.is_action_pressed(a):
			f.append("touch: %s hängt nach Anruf" % a)
	main.rand_setzen(Vector2.ZERO, Vector2.ZERO)
	await warte.call(0.2)
	# Fenster: Knöpfe sind groß genug, und wer über einen wischt, drückt ihn nicht
	main.open_overlay("einstellungen")
	var gedrueckt := [0]
	var kn: Button = main._btn(main.overlay_body, "Test", true, func(): gedrueckt[0] += 1)
	main.overlay_body.move_child(kn, 0)
	await warte.call(0.5)
	var mal: float = fenster.content_scale_factor
	if kn.size.y < main.FINGER - 1.0:
		f.append("touch: Knopf im Fenster nur %.0f hoch" % kn.size.y)
	for weg in [0.0, -80.0]:
		var wo: Vector2 = kn.get_global_rect().get_center()
		for an in [true, false]:
			var e := InputEventScreenTouch.new()
			e.position = (wo + Vector2(0, 0.0 if an else weg)) * mal
			e.pressed = an
			Input.parse_input_event(e)
			await warte.call(0.1)
			if an and weg != 0.0:
				var z := InputEventScreenDrag.new()
				z.position = (wo + Vector2(0, weg)) * mal
				z.relative = Vector2(0, weg) * mal
				Input.parse_input_event(z)
				await warte.call(0.1)
		if gedrueckt[0] != 1:
			f.append("touch: Knopf im Fenster %d mal gedrückt (Wischen %.0f, Finger bei %s, Knopf %s, Bildschirm zum Tippen %s)" % [gedrueckt[0], weg, wo, kn.get_global_rect(), DisplayServer.is_touchscreen_available()])
	if main.overlay_scroll.scroll_vertical < 5:
		f.append("touch: Wischen über einen Knopf rollt das Fenster nicht")
	main.open_overlay("")
	await warte.call(0.2)
	# Ansicht von oben und zurück
	for an in [true, false]:
		main.sicht_oben(an)
		await warte.call(0.2)
		if lp.mob != an or lp.spring.spring_length < 1.0 or (absf(lp.pivot.rotation.x - lp.MOB_PITCH) < 0.01) != an:
			f.append("touch: Ansicht von oben = %s stimmt nicht" % str(an))
	# nichts überdeckt sich, auf langen und kurzen Handys, auf Deutsch und Englisch: Knöpfe, ihre Schilder und die Anzeigen
	var gr0 := size
	var knopf: float = main.cfg.knopf
	var prog0: Dictionary = main.prog.duplicate()
	var zone0: int = main.unlocked_zone
	main.prog.merge({"haken": 1, "hw": [{}]}, true)  # alles auf einmal
	main.unlocked_zone = 6
	main.carry[main._my_id()] = 3
	main.aim_info = {"hp": 1.0, "max": 1.0, "key": "t0", "near": true}
	var ziel0: Array = main.interact.ziel
	var geht0: bool = main.interact.geht
	main.interact.ziel = ["fritz"]
	main.interact.geht = true
	for g: Vector2 in [Vector2(1227, 690), Vector2(1533, 690), Vector2(1150, 862)]:
		size = g
		for gr in [80.0, 100.0, 130.0]:
			main.cfg.knopf = gr
			for wo in ["spiel", "mehr", "bauen", "foto", "karte"]:
				mehr = wo == "mehr"
				var l := _liste("spiel" if mehr else wo)
				_ueberdeckt("%s %d%%" % [wo, gr], l, f)
				if wo == "spiel":
					_ueberdeckt("affen %d%%" % gr, l.filter(func(b): return b.id != "waffe") + _daumen([_k("waffe", "ru", WAFFE, 36, "Waffe", "wurfbeil", {})]), f)
					for n in range(1, main.hotbar.FELDER + 1):  # die Leiste unten bleibt frei
						var mass: float = main.hotbar.mass(g.x, n)
						var breite: float = n * main.hotbar.BREIT * mass
						var hoch: float = main.hotbar.HOCH * mass + 12.0
						for b in l:
							if _flaeche(b).intersects(Rect2((g.x - breite) * 0.5, g.y - hoch, breite, hoch)):
								f.append("touch %d%% %d: %s liegt auf der Leiste (%d)" % [gr, g.x, b.id, n])
	main.cfg.knopf = knopf
	main.prog = prog0
	main.unlocked_zone = zone0
	main.carry[main._my_id()] = 0
	main.interact.ziel = ziel0
	main.interact.geht = geht0
	mehr = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	size = gr0
	# Punkt 152: der Hinweis weicht der Info-Karte aus, links wenn dort Platz ist, sonst nach unten
	for r in [Rect2(700, 200, 400, 150), Rect2(200, 200, 400, 150)]:
		var ort: Vector2 = main.hud2._neben_karte(r.get_center(), Vector2(330, 60), r)
		if r.intersects(Rect2(ort - Vector2(165, 30), Vector2(330, 60))) or ort.x < 181.0:
			f.append("touch: Hinweis liegt hinter der Info-Karte %s" % ort)
	# Der Hinweis rutscht unter den Titel auf dem Schild, dann unter das Fadenkreuz
	var titel := [Rect2(400, 200, 300, 60), Rect2(560, 300, 32, 44)]
	if main.hud2._unter_schrift(Vector2(576, 230), Vector2(300, 50), titel, 500.0) < 370.0 or main.hud2._unter_schrift(Vector2(576, 230), Vector2(300, 50), titel, 300.0) > 175.0 or main.hud2._unter_schrift(Vector2(576, 230), Vector2(300, 50), titel, 300.0, 200.0) != 230.0:
		f.append("touch: Hinweis liegt auf dem Titel vom Schild")
	# Punkt 150: Zeichen auf der Karte sind fingergroß und liegen auf keinem Knopf. Der Knopf klappt sie auf, ein Zeichen klappt sie zu
	var k = main.karte
	if k.blatt:
		var felder: Array = range(main.draussen.ecken.MARKEN.size() + 1).map(func(i): return k._marke_feld(i)) + [k._marke_knopf()]
		for b in _liste("karte"):
			felder.append(Rect2(_flaeche(b).position + position, _flaeche(b).size))
		for i in felder.size():
			if felder[i].size.x < 80.0 or range(i).any(func(j): return felder[j].intersects(felder[i])) or not Rect2(Vector2.ZERO, k.blatt.size).encloses(felder[i]):
				f.append("touch karte: Zeichen %d zu klein oder verdeckt %s" % [i, felder[i]])
		k.leiste_auf = false
		k._marke_klick(k._marke_feld(1).get_center(), MOUSE_BUTTON_RIGHT)
		k._marke_klick(k._marke_knopf().get_center(), MOUSE_BUTTON_LEFT)
		k._marke_klick(k._marke_feld(1).get_center(), MOUSE_BUTTON_LEFT)
		if k.stempel != main.draussen.ecken.MARKEN[1] or k.leiste_auf:
			f.append("touch karte: Zeichen wählen geht nicht (%s)" % k.stempel)
		k.stempel = ""
	f.append_array(await _spiele_test())
	f.append_array(await _steuer_test())
	return f


func _flaeche(b: Dictionary) -> Rect2:
	var halb: Vector2 = b.kachel * 0.5 if b.has("kachel") else Vector2(b.r, b.r)
	return Rect2(b.p - halb, halb * 2.0)


func _ueberdeckt(wo: String, l: Array, f: Array) -> void:
	for i in l.size():
		var a: Dictionary = l[i]
		var sa := _schild(a)
		var ganz := _flaeche(a) if sa.is_empty() else _flaeche(a).merge(sa.r)
		if not Rect2(Vector2.ZERO, size).encloses(ganz):
			f.append("touch %s %d: %s ragt aus dem Bild" % [wo, size.x, a.id])
		if not sa.is_empty() and sa.w > _flaeche(a).size.x + 8.0:
			f.append("touch %s: Schrift von %s zu breit" % [wo, a.id])
		for j in i:
			var b: Dictionary = l[j]
			var sb := _schild(b)
			var kreis: bool = not a.has("kachel") and not b.has("kachel")
			if (a.p.distance_to(b.p) < a.r + b.r if kreis else _flaeche(a).intersects(_flaeche(b))) or (not sa.is_empty() and not sb.is_empty() and sa.r.intersects(sb.r)):
				f.append("touch %s %d: %s liegt auf %s" % [wo, size.x, a.id, b.id])


func _tippe(id: String, halten := 0.0) -> bool:
	var p := _finde(id)
	if p == Vector2.INF:
		return false
	_tipp(3, p, true)
	if halten > 0.0:
		await get_tree().create_timer(halten).timeout
	_tipp(3, p, false)
	await get_tree().create_timer(0.15).timeout
	return true


## Kein Knopf der jetzigen Lage liegt auf einem anderen
func _frei_test(wo: String) -> Array:
	var f := []
	_ueberdeckt(wo, _liste(lage()), f)
	return f


## Jedes kleine Spiel mit dem Finger: starten, spielen, aufhören
func _spiele_test() -> Array:
	var f := []
	var m = main
	var lp = m.local_player
	var warte := func(s: float): await get_tree().create_timer(s).timeout
	var ort: Vector3 = lp.global_position
	var geld: float = m.money
	var prog0: Dictionary = m.prog.duplicate(true)
	var zone: int = m.unlocked_zone
	var wahl: int = m.hotbar.wahl
	m.hotbar.wahl = 0
	m.unlocked_zone = 6
	m.money = 1000000.0
	# Notenbahn der Band: vier große Felder und das volle Harz-Glas
	var bh: Node = m.funktionen.bandheld
	var harz: RefCounted = bh.BN.Lauf.new([[90000, 0, 0, false, -1, 60, 100, false]])
	harz.gold = harz.GOLD_VOLL
	bh.bahnen[m._my_id()] = {"l": harz}
	bh.spiele = true
	var lied_da: Array = bh.lied_da
	bh.lied_da = ["", 0]
	var band: Array = _liste(lage())
	if lage() != "band" or band.size() != (7 if m.funktionen.bandhaare.da() else 6) or band.filter(func(b): return b.has("farbe") and b.r >= 70).size() != 4:
		f.append("touch band: %s, %d Knöpfe" % [lage(), band.size()])
	f.append_array(_frei_test("band"))
	if not m.juke.playing and not bh.fremd():  # Runde 207: nach dem Lied drei große Tasten
		bh.lied_da = ["Prüfung", 1]
		m.funktionen.bandwahl.seit = 2.0
		if _liste(lage()).filter(func(b): return str(b.id).begins_with("wahl") and b.kachel.y >= 100).size() != 3:
			f.append("touch band: die drei Knöpfe nach dem Lied fehlen")
		f.append_array(_frei_test("bandwahl"))
	bh.lied_da = lied_da
	bh.spiele = false
	bh.bahnen.erase(m._my_id())
	# Glücks-Halle, in beiden Ansichten
	var h = m.halle
	for oben in [false, true]:
		m.sicht_oben(oben)
		var zu := func(p: Vector3):
			lp.global_position = h.wpos(p) + Vector3(0, 0.4, 0)
			lp.velocity = Vector3.ZERO
			var hin: Vector3 = h.hall.global_basis * Vector3(0, 0, 1)
			lp.yaw = atan2(-hin.x, -hin.z)
		zu.call(Vector3(h.SLOT_X[1], 0, h.SLOT_Z - 1.2))
		await warte.call(0.5)
		var au := int(m.interact.ziel[2]) if m.interact.ziel.size() > 2 else 1
		if h.harm:
			await _tippe("halle0")   # Kokos-Klopfer: der erste Druck holt aus, der zweite schlägt zu
		elif not await _tippe("halle3") or h.lvl[au] != 2:
			f.append("touch halle: Einsatz groß geht nicht (Ziel %s, steht %s)" % [str(m.interact.ziel), str(h.hall.to_local(lp.global_position))])
		f.append_array(_frei_test("automat"))
		if m.hotbar.bar.visible:
			f.append("touch halle: die Leiste liegt unter den Knöpfen")
		if not await _tippe("halle0") or not h.busy.has(au):
			f.append("touch halle: Hebel geht nicht")
		h.busy.clear()
		h.spins.clear()
		h.setze_einsatz(au, 0)
		zu.call(h.HUT_POS + Vector3(0, 0, -1.4))
		await warte.call(0.5)
		h.hut_sperre = 0
		if not await _tippe("halle0") or h.hut.is_empty():
			f.append("touch halle: Mischen geht nicht")
		h.hut_wer = 1
		h.hut_phase = "waehlen"
		var reihe := []
		for b in _liste("spiel"):
			if str(b.id).begins_with("halle"):
				reihe.append(b.text)
		if reihe != ["Links", "Mitte", "Rechts"]:
			f.append("touch halle: Schalen %s" % str(reihe))
		if not await _tippe("halle21") or not h.hut.is_empty():
			f.append("touch halle: Schale geht nicht")
		h.hut_phase = ""
		h.hut_wer = 0
		h.hut_sperre = 0
		zu.call(h.HL_POS + Vector3(0, 0, -1.4))
		await warte.call(0.5)
		if not await _tippe("halle0") or not h.hl_local.get("active", false):
			f.append("touch halle: Karte ziehen geht nicht")
		else:
			var hoch: bool = int(h.hl_local.card) < 8
			f.append_array(_frei_test("karten"))
			var vor := str(h.hl_local)
			if not await _tippe("halle10" if hoch else "halle11") or str(h.hl_local) == vor:
				f.append("touch halle: Höher oder Tiefer geht nicht")
		h.hl_cash_for(1)
		h.hl.clear()
		h.hl_local = {}
		h.hl_wer = 0
	m.sicht_oben(false)
	lp.global_position = ort
	# Säge zu zweit, Schnitzen, Band, Laster, Amboss: der große Knopf kommt im Spiel an
	var baum := -1
	for i in m._trees_near(ort, 400.0):
		if m.wz2._dick(i):
			baum = i
			break
	if baum >= 0:
		lp.global_position = m.tree_pos(baum) + Vector3(m.tree_r(baum) + 1.2, 0.4, 0)
		m.wz2.starte(baum)
		m.wz2.phase = PI * 0.5
		await warte.call(0.1)
		m.wz2.bar_txt = ""
		await _tippe("axt")
		if m.wz2.bar_txt == "":
			f.append("touch säge: Knopf zieht nicht")
		await _tippe("benutzen")
		if m.wz2.saegt >= 0:
			f.append("touch säge: Loslassen geht nicht")
			m.wz2.stop()
		lp.global_position = ort
	m.fish_start()
	m.fish_state = "wait"
	m.fish_t = 99.0
	m.fish_spot = lp.global_position
	await _tippe("axt")
	if m.fish_state != "":
		f.append("touch angel: Ziehen geht nicht")
		m.fish_stop("")
	# Kapi: aufsteigen über Mehr, absteigen über den eigenen Knopf
	m.prog.kapi = 1
	lp.riding = true
	if not await _tippe("absteigen") or lp.riding:
		f.append("touch: Absteigen geht nicht")
		lp.riding = false
	# Lupe an, näher, aus
	mehr = true
	await _tippe("m_Lupe")
	var nah: float = m.komfort.lupe_f
	await _tippe("lupe_ran")
	if not Input.is_action_pressed("lupe") or m.komfort.lupe_f <= nah:
		f.append("touch: Lupe geht nicht näher")
	await _tippe("lupe_aus")
	if Input.is_action_pressed("lupe"):
		f.append("touch: Lupe geht nicht aus")
	# Laster: einsteigen, hupen, aussteigen
	m.laster.besetzt.rpc(1, 0)
	await warte.call(0.2)
	var l0: Vector3 = m.laster.node.global_position
	_tipp(3, _finde("springen"), true)
	_tipp(3, Vector2.ZERO, false)
	var links := Vector2(size.x * 0.12, size.y * 0.75)
	_tipp(0, links, true)
	_wisch(0, links, Vector2(0, JOY_R))
	await warte.call(0.8)
	_tipp(0, links, false)
	if m.laster.node.global_position.distance_to(l0) < 0.1 and absf(m.laster.speed) < 0.1:
		f.append("touch laster: fährt nicht")
	await _tippe("benutzen")
	await warte.call(0.3)
	if m.laster.fahrer != 0:
		f.append("touch laster: Aussteigen geht nicht")
		m.laster.besetzt.rpc(0, 0)
	m.laster.node.global_position = l0
	m.laster.ziel_pos = l0
	m.laster.speed = 0.0
	lp.global_position = ort
	# Gitarre: Akkord-Knöpfe da und frei
	m.funktionen.gitarre.frei = true
	f.append_array(_frei_test("gitarre"))
	m.funktionen.gitarre.frei = false
	# Affe am Schwanz: Knopf halten schwingt, loslassen wirft
	var s = m.schleichen
	var a: Dictionary = m.monkeys[5]
	var alt := {"state": a.state, "pos": a.pos, "hold": a.hold, "target": a.target, "cd": a.cd, "zone": a.zone}
	s.griffe.clear()
	var bb: Vector2 = m._zone_band(a.zone)
	lp.global_position = m._flat(m._at_q(0.7, (bb.x + bb.y) * 0.5)) + Vector3(0, 0.3, 0)  # im Revier des Affen, sonst reißt er sich los
	a.pos = m._flat(lp.global_position) + Vector3(0, 0, 1.5)
	a.state = "wander"
	a.hold = false
	s.klau_ms.erase(5)
	s.ich_ms.erase(1)
	s.req_griff(5)
	if s.haelt(1):
		await warte.call(0.5)
		var p := _finde("axt")
		_tipp(3, p, true)
		await warte.call(0.6)
		if not s.griffe.has(5) or s.griffe[5].ph != "schwung":
			f.append("touch affe: Schleudern geht nicht (%s, %s, drückt %s)" % [str(s.griffe.get(5)), lage(), Input.is_action_pressed("chop")])
		_tipp(3, p, false)
		await warte.call(0.2)
		if s.haelt(1):
			f.append("touch affe: Werfen geht nicht")
	else:
		f.append("touch affe: nicht gepackt")
	if s.griffe.has(5):
		s.ende_fx(5)
	s._aufraeumen(a)
	for k in alt:
		a[k] = alt[k]
	# Wurfaxt, Haken und Waffe treffen von oben auch weiter weg als die Axt
	m.sicht_oben(true)
	lp.yaw = 0.0
	a.pos = m._flat(lp.global_position) + Vector3(0, 0, -9)
	a.state = "wander"
	if lp.affe_vorn(30.0) < 0 or lp.affe_vorn(5.0) == 5:
		f.append("touch: von oben zielt die Waffe nicht")
	for k in alt:
		a[k] = alt[k]
	m.sicht_oben(false)
	m.hotbar.wahl = wahl
	m.unlocked_zone = zone
	m.money = geld
	m.prog = prog0
	lp.global_position = ort
	lp.velocity = Vector3.ZERO
	return f
