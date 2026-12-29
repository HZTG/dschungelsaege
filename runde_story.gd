extends "res://runde_basis.gd"
## Update 181: kleine Geschichten in vier Teilen, jede Runde eine andere (runde_orte.gd verteilt, Modelle art/runden.py).
## Jeder Ort: dreimal [E], dann ist er gefunden und der bunte Vogel zeigt zum nächsten. Der letzte wartet, bis die drei davor geschafft sind.
## Stand je Ort: x() 0 bis 3, beim letzten Ort danach der Camp-Tag des Geschenks + 10.

## Art -> [Modell, was man tut, wo man hinschaut, wo die Sprechblase steht, drei Sätze, Satz danach]
const ORTE := {
	"zapf1": ["Zapf1", "[E] Anklopfen", Vector3(0, 0.6, -0.9), Vector3(0, 2.8, -0.4), ["Niemand zu Hause! Herr Zapf ist weg.", "Ich bin nur die Tür. Bitte nicht so fest klopfen.", "Na gut: Er ist mit der Schnecke und allen Koffern in den Wald gezogen!"], "Immer noch niemand da. Ich bin immer noch die Tür."],
	"zapf2": ["Zapf2", "[E] Koffer gerade rücken", Vector3(0, 1.4, -0.4), Vector3(2.7, 2.2, -0.2), ["Vorsicht! Da ist sein Porzellan drin.", "Das war auch Porzellan. Klang aber wie Socken.", "Hoppla! Waren doch nur Socken. Herr Zapf ist schon vorausgerannt."], "Ich mache Pause. Seit gestern früh. Ich bin eine Schnecke."],
	"zapf3": ["Zapf3", "[E] An den Füßen ziehen", Vector3(0, 1.6, 0), Vector3(0, 3.0, -0.4), ["Hmpf! Hier drin riecht es nach Fuß. Nach meinem Fuß.", "Fester! Ich bin ein Zapfen und kein Korken!", "Plopp! Danke! Hier war es mir zu eng. Ich suche ein Haus mit Pool."], "Hier wohnt niemand mehr. Es riecht noch nach Fuß."],
	"zapf4": ["Zapf4", "[E] Klingeln", Vector3(0, 1.4, -1.2), Vector3(-1.2, 3.1, -2.8), ["Moment! Ich suche noch meine Badehose.", "Gefunden! Sie war unter meinem Hut.", "Willkommen in meinem Stiefel! Heute feiern wir. Und morgen auch!"], "Komm ins Wasser! Es ist fast kein Schneckenschleim drin."],
	"suppe1": ["Suppe1", "[E] Den Löffel herausziehen", Vector3(0, 1.8, 0), Vector3(0, 3.0, -1.0), ["Autsch! Das ist mein Löffel. Er steckt hier seit hundert Jahren.", "Na gut. Er gehört dem Bären Bodo. Aber ich mochte ihn.", "Weg ist er! Bodo braucht ihn für seine Suppe. Folge den Tatzen!"], "Ohne Löffel zieht es hier oben ganz schön rein."],
	"suppe2": ["SuppeBeet", "[E] An der Zwiebel ziehen", Vector3(0, 1.0, -0.4), Vector3(0, 3.2, -0.4), ["Nicht ziehen! Ich muss sonst weinen!", "Siehst du? Jetzt weinst du auch. Alle weinen!", "Buhuu! Na gut, ich komme in die Suppe. Da ist es wenigstens warm."], "Schnief. Ich habe hier nur noch mein Taschentuch vergessen."],
	"suppe3": ["SuppeBeet", "[E] An der Rübe ziehen", Vector3(0, 0.9, -0.3), Vector3(1.0, 3.2, 0.5), ["Finger weg! Die Rübe gehört mir!", "Hau ruck! Ach so, wir ziehen ja in verschiedene Richtungen.", "Plopp! Gut, nimm sie. Aber ich bekomme den ersten Teller!"], "Ich ziehe jetzt an der Luft. Das ist viel leichter."],
	"suppe4": ["SuppeTopf", "[E] Eine Zutat hineinwerfen", Vector3(0, 1.7, -0.9), Vector3(-2.2, 3.5, -1.3), ["Mein Löffel! Damit rühre ich seit hundert Jahren.", "Die Zwiebel! Jetzt weint sogar der Topf.", "Und die Rübe! Fertig! Schmeckt nach Wald und ein bisschen nach Hase."], "Noch einen Teller? Der dritte schmeckt nach nassem Bären."],
	"loch1": ["Loch1", "[E] Am schiefen Brett wackeln", Vector3(0.65, 1.0, 0), Vector3(0.65, 2.7, -0.3), ["Hihi! Hier ist kein Loch. Geh weiter.", "Wirklich nicht! Ich bin ein ganz normales Brett.", "Erwischt! Das Loch ist weggerannt! Seit wann haben Löcher Füße?"], "Hier war ein Loch. Jetzt ist es weg. Ist das jetzt ein neues Loch?"],
	"loch2": ["Loch2", "[E] Das Loch kitzeln", Vector3(0, 1.75, -1.3), Vector3(0, 3.0, -1.9), ["Hihihi! Nicht am Rand! Da bin ich kitzlig!", "Hör auf! Sonst fällt dir noch was in mich rein!", "Du kriegst mich nicht! Ich bin das schnellste Loch im Wald!"], "Hier sitzt kein Loch mehr. Nur noch ein Baum ohne Loch."],
	"loch3": ["Loch3", "[E] Den Tisch anheben", Vector3(0, 0.7, -0.4), Vector3(0, 2.4, -0.4), ["Besetzt! Ich esse gerade eine Tasse.", "Die Gabel war auch gut. Der Teller war trocken.", "Na gut, ich gehe! Löcher haben immer Hunger, weißt du?"], "Der Tisch steht wieder gerade. Unter ihm fehlt nichts. Nicht einmal das Nichts."],
	"loch4": ["Loch4", "[E] Etwas hineinwerfen", Vector3(0, 1.8, -0.3), Vector3(0, 3.7, -0.5), ["Endlich ein Zuhause! Hier schauen mich alle an.", "Danke! Das war lecker. Hast du noch was?", "Achtung, das kommt wieder raus. Aber von oben!"], "Wirf noch was rein! Ich verrate nicht, wo es rauskommt."],
}
const SCHILDER := {"zapf1": ["Umgezogen!\nZu eng, zu laut,\nzu viel Holz.", Vector3(1.35, 0.95, -1.22), 34], "suppe1": ["BODOS SUPPE\n1 Zwiebel, die weint\n1 Rübe, die nicht will\n1 Löffel (wo ist er?)", Vector3(-1.7, 1.4, -0.56), 32], "loch1": ["GESUCHT!\nMein Loch ist weg.\nEs war hier drin.", Vector3(-2.0, 1.35, -1.57), 38], "loch4": ["Loch auf Leinwand", Vector3(0, 0.2, -0.49), 34]}
const GESCHENK := {"zapf4": ["kokos", 3, "Herr Zapf hat dir 3 Kokosnüsse mit Strohhalm geschenkt."], "suppe4": ["melone", 2, "Der Bär Bodo hat dir 2 Melonen eingepackt. Suppe tropft so in der Tasche."], "loch4": ["kohle", 3, "Das Loch hat dir 3 Kohle zurückgegeben. Woher es die hat, sagt es nicht."]}

var b: Node3D                 # was sich bewegt
var b2: Node3D
var b3: Node3D
var ruhe := 0.0               # so lange läuft gerade eine Bewegung
var feier := 0.0


func nummer() -> int:
	return int(art.right(1))


func geschafft() -> bool:
	return x() >= 3


func bauen() -> void:
	var o: Array = ORTE[art]
	teil(o[0])
	if SCHILDER.has(art):
		var e: Array = SCHILDER[art]
		var l: Label3D = main.draussen.schild(e[0], node, e[1], e[2], Color(0.16, 0.1, 0.06), PI)
		l.visibility_range_end = 22.0
	b = null
	b2 = null
	b3 = null
	match art:
		"zapf1":
			rohr(0.85, 2.0, Vector3.ZERO)
			b = teil("Zapf1Dach", Vector3(0, 1.15, 0))
		"zapf2":
			kiste(Vector3(1.8, 1.2, 1.6), Vector3(0, 0.6, 0))
			b = teil("Zapf2Turm", Vector3(0, 0.6, 0))
		"zapf3":
			rohr(0.7, 1.2, Vector3.ZERO)
			b = gelenk(Vector3(0, 1.95, 0))
			teil("Zapf", Vector3.ZERO, PI, b)
			b.rotation.x = PI
		"zapf4":
			rohr(1.0, 3.2, Vector3(0, 0, 0.3))
			kiste(Vector3(1.4, 1.1, 1.8), Vector3(0, 0.5, -0.9))
			rohr(1.0, 0.35, Vector3(2.3, 0, -0.6))
			b = teil("Zapf", Vector3(-1.2, 0, -1.9))
			licht(Vector3(0, 2.6, -2.4), Color(1.0, 0.75, 0.45), 8.0, 2.2)
		"suppe1":
			rohr(0.8, 1.0, Vector3.ZERO)
			b = teil("SuppeLoeffel", Vector3(0, 1.0, 0))
		"suppe2":
			rohr(0.9, 1.5, Vector3.ZERO)
			b = teil("SuppeZwiebel", Vector3(0, 0.35, 0))
		"suppe3":
			rohr(0.6, 1.2, Vector3.ZERO)
			b = teil("SuppeRuebe", Vector3(0, 0.35, 0))
			b2 = teil("Hase", Vector3(1.0, 0.2, 0.7), 0.4)
			b2.scale = Vector3.ONE * 1.25
		"suppe4":
			rohr(1.3, 1.8, Vector3.ZERO)
			rohr(0.7, 2.6, Vector3(-2.4, 0, 0.8))
			teil("Baer", Vector3(-2.4, 0, 0.8), -0.5)
			b = gelenk(Vector3(0, 1.4, 0))
			var l := teil("SuppeLoeffel", Vector3(0, 2.5, 0), 0.0, b)
			l.rotation.x = PI
			b.rotation.x = 0.22
			var dampf := staub(Vector3(0, 1.9, 0), Color(1, 1, 1, 0.7), 16, 2.4, Vector3(0, 0.9, 0), 0.6, 0.2, -0.2)
			dampf.visibility_range_end = 60.0
			licht(Vector3(0, 0.6, -0.6), Color(1.0, 0.55, 0.2), 7.0, 2.4, true)
		"loch1":
			kiste(Vector3(5.9, 1.9, 0.3), Vector3(0, 0.95, 0))
			b = teil("Loch1Brett", Vector3(0.65, 1.6, -0.02))
		"loch2":
			rohr(1.15, 3.4, Vector3.ZERO)
			b = gelenk(Vector3.ZERO)
			teil("Loch", Vector3(0, 0.9, -1.2), 0.0, b)
		"loch3":
			kiste(Vector3(2.2, 0.9, 1.3), Vector3(0, 0.45, 0))
			b = teil("Loch3Tisch", Vector3.ZERO)
			b2 = teil("Loch")
			b2.rotation.x = PI / 2.0
			b2.position = Vector3(0, 0.02, -0.85)
		"loch4":
			kiste(Vector3(2.8, 3.2, 0.5), Vector3(0, 1.6, -0.2))
			kiste(Vector3(3.8, 0.9, 0.16), Vector3(0, 0.45, -1.45))
			b = teil("Loch", Vector3(0, 0.95, -0.22))
	ruhe = 0.0


## Ruhelage nach dem Stand (auch für alle, die später kommen)
func zeigen() -> void:
	if b == null or ruhe > 0.0:
		return
	var da := not geschafft()
	match art:
		"zapf3", "loch2":
			b.visible = da
		"suppe1", "suppe2":
			b.visible = da
		"suppe3":
			b.visible = da
		"loch1":
			b.rotation = Vector3(0, 0, 0.13) if da else Vector3(-PI / 2.0, 0.3, 0)
			b.position = Vector3(0.65, 1.6, -0.02) if da else Vector3(0.65, 0.1, -1.7)
		"loch3":
			b.rotation.z = 0.12 if da else 0.0
			b.position.y = -0.16 if da else 0.0
			b2.visible = da


func nah(delta: float) -> void:
	ruhe = maxf(0.0, ruhe - delta)
	feier = maxf(0.0, feier - delta)
	match art:
		"zapf4":
			b.position.y = absf(sin(uhr * (8.0 if feier > 0.0 else 2.2))) * (0.5 if feier > 0.0 else 0.05)
			b.rotation.y = uhr * 5.0 if feier > 0.0 else 0.3 * sin(uhr * 0.7)
		"suppe4":
			b.rotation.y += delta * (3.4 if feier > 0.0 else 0.8)
		"suppe3":
			if b2 and not geschafft():
				b2.rotation.x = 0.12 * sin(uhr * 5.0)
		"loch4":
			b.position.y = 0.95 + 0.04 * sin(uhr * 2.0)
			b.scale = Vector3.ONE * (1.0 + 0.12 * absf(sin(uhr * 9.0)) if feier > 0.0 else 1.0)
		"zapf3":
			if ruhe <= 0.0 and b.visible:
				b.rotation.z = 0.1 * sin(uhr * 6.0) * float(fmod(uhr, 4.0) < 1.2)


# ---------------------------------------------------------------- Netz

func bitte(s: int, was: String, _i: int) -> void:
	if was != "tipp" or not darf(s, 7.0, 500):
		return
	var v := x()
	if v >= 3:
		alle("nochmal", [])
		if nummer() == 4:
			_gabe(s)
		return
	var fehlt := _fehlt() if nummer() == 4 else -1
	if fehlt >= 0:
		main._tell(s, "Das ist das Ende einer Geschichte. Vorne fehlt noch etwas. Folge den Pfeilen am Boden!")
		alle("vogel", [fehlt, s])
		return
	merke(v + 1)
	alle("tipp", [v + 1])
	if v + 1 < 3:
		return
	sp.fertig(z, s, 3.4)
	if nummer() == 4:
		_gabe(s)
		return
	var weiter := _platz(nummer() + 1)
	if weiter >= 0 and int(sp.ort(weiter).z) <= int(main.unlocked_zone):
		alle("vogel", [weiter, s])
		main._tell(s, "Die Geschichte geht im Wald weiter. Folge den Pfeilen am Boden!")
	else:
		main._tell(s, "Die Geschichte geht tiefer im Wald weiter. Schau dich um, wenn ihr neue Zonen öffnet.")


## Host: der letzte Ort schenkt einmal je Camp-Tag etwas
func _gabe(s: int) -> void:
	var heute: int = main.draussen.klima.tage() + 10
	if x() == heute:
		return
	merke(heute)
	var g: Array = GESCHENK[art]
	main._give(s, g[0], g[1])
	main._tell(s, g[2])


func _platz(n: int) -> int:
	for d in sp.dinge:
		if d.art == art.left(-1) + str(n):
			return d.z
	return -1


func _fehlt() -> int:
	for n in [1, 2, 3]:
		var i := _platz(n)
		if i >= 0 and sp.stand_von(i) != 2:
			return i
	return -1


func fx(was: String, d: Array) -> void:
	if was == "vogel":
		if not headless and int(d[1]) == main._my_id():
			main.funktionen.wegvogel.zeig(sp.ort(int(d[0])).p)
		return
	if not hoert():
		return
	var o: Array = ORTE[art]
	if was == "nochmal":
		sagen(o[5], o[3], 4.0)
		ton("kicher", welt(o[2]), -6.0)
		feier = 2.0
		return
	var v := int(d[0])
	sagen(o[4][v - 1], o[3], 4.6)
	ruhe = 0.7
	if v == 3:
		ruhe = 2.6
		feier = 7.0
		ton("perfekt", welt(o[2]), -4.0)
		funken(o[2], Color(1.0, 0.85, 0.35), 18)
	call("_tut_" + art.left(-1), nummer(), v)


func _wackel(k: Node3D, achse: String, stark: float) -> void:
	var von: float = k.get_indexed("rotation:" + achse)
	var tw := k.create_tween()
	for i in 4:
		tw.tween_property(k, "rotation:" + achse, von + stark * (1.0 if i % 2 == 0 else -1.0) * (1.0 - i * 0.22), 0.09)
	tw.tween_property(k, "rotation:" + achse, von, 0.1)


func _hopp(k: Node3D, hoch: float, dauer := 0.5) -> void:
	var y := k.position.y
	var tw := k.create_tween()
	tw.tween_property(k, "position:y", y + hoch, dauer * 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(k, "position:y", y, dauer * 0.6).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _weg(k: Node3D) -> void:
	spaeter(2.4, func():
		if is_instance_valid(k):
			k.visible = false)


func _tut_zapf(n: int, v: int) -> void:
	match n:
		1:
			ton("hammer", welt(Vector3(0, 0.6, -0.9)), -5.0)
			_hopp(b, 0.35 if v < 3 else 1.1, 0.5 if v < 3 else 0.9)
			if v == 3:
				_wackel(b, "z", 0.4)
		2:
			ton("klack" if v == 1 else "scheppern", welt(Vector3(0, 1.4, 0)))
			_wackel(b, "z", 0.1 + 0.05 * v)
			if v == 3:
				var tw := b.create_tween()
				tw.tween_interval(0.5)
				tw.tween_property(b, "rotation:x", 0.42, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				tw.tween_property(b, "rotation:x", 0.0, 0.9).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
				funken(Vector3(0, 2.8, 0), Color(0.9, 0.4, 0.4), 16)
				funken(Vector3(0, 2.4, 0), Color(0.4, 0.6, 0.95), 16)
		3:
			ton("quiek", welt(Vector3(0, 1.6, 0)))
			if v < 3:
				_hopp(b, 0.3)
				return
			ton("fass", welt(Vector3(0, 1.6, 0)), 6.0, 1.2)
			var tw := b.create_tween().set_parallel()
			tw.tween_property(b, "position:y", 4.2, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(b, "rotation:x", PI * 4.0, 1.0)
			tw.tween_property(b, "rotation:y", PI, 1.0)
			tw.tween_property(b, "position:z", -2.6, 1.0)
			tw.tween_property(b, "position:y", 0.0, 0.55).set_delay(0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
			tw.chain().tween_property(b, "position", Vector3(-1.2, 0.0, -5.4), 1.2).set_delay(0.3)
			ruhe = 3.4
		4:
			ton("klingel", welt(Vector3(0, 1.4, -1.2)))
			if v == 3:
				ton("fanfare", welt(Vector3(0, 2.0, -2.0)), -2.0)
				for i in 5:
					spaeter(0.6 + i * 0.7, func(): funken(Vector3(-2.0 + i, 2.6, -2.4), [Color(1, 0.4, 0.4), Color(1, 0.85, 0.3), Color(0.4, 0.8, 1), Color(0.6, 0.9, 0.4), Color(0.8, 0.5, 0.9)][i], 14))


func _tut_suppe(n: int, v: int) -> void:
	match n:
		1:
			ton("creak", welt(Vector3(0, 1.2, 0)))
			_wackel(b, "z", 0.12)
			if v < 3:
				b.create_tween().tween_property(b, "position:y", 1.0 + 0.12 * v, 0.3)
				return
			ton("blubber", welt(Vector3(0, 1.4, 0)), 6.0, 1.0)
			var tw := b.create_tween()
			tw.tween_property(b, "position:y", 2.6, 0.4)
			tw.parallel().tween_property(b, "rotation:y", TAU, 1.4)
			tw.tween_property(b, "position", Vector3(0.6, 0.4, -3.0), 0.7)
			_weg(b)
		2:
			ton("quiek", welt(Vector3(0, 1, 0)), 0.0, 0.6)
			_wackel(b, "z", 0.18)
			for k in 3:
				spaeter(0.2 + k * 0.5, func():
					funken(Vector3(-0.35, 1.2, -1.1), Color(0.5, 0.8, 1.0), 8)
					funken(Vector3(0.35, 1.2, -1.1), Color(0.5, 0.8, 1.0), 8))
			if v >= 2:  # jetzt weinen alle, die danebenstehen
				for p in main.players_node.get_children():
					var kopf: Vector3 = hier(p.global_position) + Vector3(0, 1.7, 0)
					if kopf.length() < 9.0:
						for k in 4:
							spaeter(0.4 + k * 0.4, func(): funken(kopf, Color(0.5, 0.8, 1.0), 7))
						ton("z_tropf", p.global_position)
			if v == 3:
				b.create_tween().tween_property(b, "position:y", 3.2, 1.8).set_trans(Tween.TRANS_BACK)
				_weg(b)
		3:
			ton("grunz" if v < 3 else "blubber", welt(Vector3(0, 1, 0)))
			_wackel(b, "x", 0.16)
			_hopp(b2, 0.3)
			if v == 3:
				b.create_tween().tween_property(b, "position:y", 3.4, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				b2.create_tween().tween_property(b2, "position:x", 1.9, 0.4)
				_weg(b)
		4:
			ton("platsch", welt(Vector3(0, 1.6, 0)))
			for k in 2:
				funken(Vector3(0, 1.8, 0), [Color(0.95, 0.6, 0.25), Color(0.5, 0.75, 0.3)][k], 14)
			if v == 3:
				ton("fanfare", welt(Vector3(0, 2, 0)), -2.0)


func _tut_loch(n: int, v: int) -> void:
	ton("kicher", welt(Vector3(0, 1, 0)), 0.0, 1.2)
	match n:
		1:
			ton("kiste", welt(Vector3(0.6, 1, 0)), -4.0)
			_wackel(b, "z", 0.1)
			if v == 3:
				var tw := b.create_tween().set_parallel()
				tw.tween_property(b, "rotation", Vector3(-PI / 2.0, 0.3, 0), 0.7).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT).set_delay(0.5)
				tw.tween_property(b, "position", Vector3(0.65, 0.1, -1.7), 0.7).set_delay(0.5)
				_renner(Vector3(0.65, 0.0, -0.4), Vector3(3.4, 0.0, -7.0), 2.2)
		2:
			_wackel(b, "z", 0.05)
			if v == 3:   # einmal um den Baum und weg
				var tw := b.create_tween()
				tw.tween_property(b, "rotation:y", TAU * 1.5, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
				ton("huiii", welt(Vector3(0, 1.5, -1.5)))
				_weg(b)
		3:
			ton("klopf", welt(Vector3(0, 0.8, 0)))
			var tw := b.create_tween()
			tw.tween_property(b, "position:y", 0.7, 0.3)
			tw.tween_property(b, "position:y", -0.16 if v < 3 else 0.0, 0.4).set_delay(0.9)
			if v == 3:
				b2.visible = false
				b.create_tween().tween_property(b, "rotation:z", 0.0, 0.4)
				_renner(Vector3(0, 0, -0.9), Vector3(-3.2, 0, -7.0), 2.2)
		4:
			ton("wusch", welt(Vector3(0, 1.8, -1)))
			_wurf(v)


## Das Loch rennt auf seinen kleinen Füßen davon
func _renner(von: Vector3, nach: Vector3, dauer: float) -> void:
	var k := teil("Loch", von)
	k.rotation.y = atan2(-(nach.x - von.x), -(nach.z - von.z))
	var tw := k.create_tween()
	for i in 8:
		var p: Vector3 = von.lerp(nach, (i + 1) / 8.0)
		tw.tween_property(k, "position", p + Vector3(0, 0.35 if i % 2 == 0 else 0.0, 0), dauer / 8.0)
	tw.tween_property(k, "scale", Vector3.ONE * 0.05, 0.2)
	tw.tween_callback(k.queue_free)


## Beim dritten Mal fällt es dem eigenen Spieler auf den Kopf
func _wurf(v: int) -> void:
	var k := MeshInstance3D.new()
	k.mesh = main.glb_mesh(O.GLB, "NussNuss")
	k.material_override = main.zonen.blick_stoff
	k.scale = Vector3.ONE * 0.4
	k.position = Vector3(0, 1.4, -3.4)
	node.add_child(k)
	var tw := k.create_tween()
	tw.tween_property(k, "position", Vector3(0, 1.8, -0.3), 0.45)
	tw.parallel().tween_property(k, "scale", Vector3.ONE * 0.1, 0.45)
	if v < 3:
		tw.tween_callback(k.queue_free)
		return
	tw.tween_interval(1.2)
	tw.tween_callback(func():
		k.scale = Vector3.ONE * 0.45
		k.position = ich() + Vector3(0, 6.5, 0))
	tw.tween_property(k, "position:y", 1.9, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		ton("boing", k.global_position, 2.0)
		main.chips(k.global_position, Color(0.85, 0.65, 0.35), 14))
	tw.tween_property(k, "position:y", 2.7, 0.2)
	tw.tween_property(k, "position:y", 0.2, 0.4).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.5)
	tw.tween_callback(k.queue_free)
	ruhe = 5.0


# ---------------------------------------------------------------- [E]

func target() -> Array:
	return ["tipp"] if ruhe <= 0.0 and schaut(welt(ORTE[art][2]), 4.4, 0.78) else []


func prompt(_t: Array) -> String:
	return "[E] Hallo sagen" if geschafft() else ORTE[art][1]


func use(_t: Array) -> void:
	will("tipp")
