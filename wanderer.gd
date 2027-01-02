extends "res://wald216.gd"
## Update 216: komische Wanderer. Sie laufen auf den Waldwegen an euch vorbei, bleiben stehen, wenn jemand kommt, und erzählen mit [E] ein Stück
## ihrer Geschichte. Jeder hat drei Kapitel, bei jedem Treffen kommt das nächste. Dazu jeden Camp-Tag ein seltener Besucher (SELTEN).
## Der Host schickt sie los (waldregie.gd ruft komm()), sagt, wo sie sind, und zählt die Kapitel: prog.wald216.wander {Name: Kapitel},
## prog.wald216.besuch {tag: heute, art, Name: wie oft da}. Die Figuren bestehen aus figuren.gd und art/wald216.py.

const WF := preload("res://wegfrei.gd")
const TIER := preload("res://tierfigur.gd")
const NAH := 5.5
const TEMPO := 1.15
const GEHT_S := 150.0          # so lange ist er höchstens unterwegs
const WER := {
	"rolf": {"n": "Rolf Rückwärts", "k": [
		["Hallo! Nein, ich gehe nicht weg. Ich komme gerade.", "Ich laufe seit neun Jahren rückwärts. So sehe ich immer, wo ich schon war.", "Nur wo ich hingehe, das ist jedes Mal eine Überraschung.", "Oh. Ein Baum. Den kannte ich noch nicht."],
		["Da bist du ja schon! Für mich warst du gestern noch gar nicht da.", "Ich war einmal in einem See. Fast den ganzen Dienstag.", "Der Fisch hat gegrüßt. Ein sehr höflicher Fisch.", "Seitdem laufe ich mit Schwimmflügeln. Heute sind sie leider in der Wäsche."],
		["Weißt du was? Ich habe mich heute umgedreht!", "Vorne ist ja ALLES! Bäume! Wolken! Du!", "Dann bin ich gestolpert. Vorwärts ist gefährlich.", "Ich bleibe bei rückwärts. Aber für dich drehe ich mich kurz um. Danke fürs Zuhören!"]]},
	"blume": {"n": "Frau Blumentopf", "k": [
		["Psst! Günther schläft gerade. Günther ist meine Pflanze.", "Er mag keine Sonne, kein Wasser und keine Erde.", "Günther ist sehr schwierig. Aber er hat schöne Augen.", "Winke ihm mal. Siehst du? Er hat nicht zurückgewinkt. Typisch."],
		["Günther redet seit gestern! Sein erstes Wort war Käsebrot.", "Seitdem sagt er nichts anderes mehr.", "Beim Arzt: Käsebrot. Im Bett: Käsebrot.", "Ich glaube, er hat Hunger. Oder er ist sehr klug."],
		["Günther ist weg! Ach nein, da ist er ja. In meiner Hand.", "Er hat gestern Mama zu mir gesagt.", "Na gut. Er sagte Mamakäsebrot. Aber es zählt!", "Er möchte dir etwas schenken. Es ist Erde. Und ein Glas Honig von mir."]]},
	"baron": {"n": "Baron von Matratze", "k": [
		["Gestatten, Baron von Matratze. Ich reise mit Bett.", "Andere suchen ein Hotel. Ich suche einen flachen Boden.", "Einmal habe ich auf einem Igel geschlafen.", "Er war empört. Ich war sehr wach."],
		["Ich habe heute Nacht von dir geträumt!", "Du warst ein Butterbrot. Ein sehr nettes.", "Dann bin ich aufgewacht und hatte in die Matratze gebissen.", "Schmeckt nach Montag."],
		["Ich bin so müde. Die Matratze ist schwer.", "Warum trage ich sie eigentlich? Ich könnte ja auf ihr ...", "Moment. Man kann sich DRAUFLEGEN, statt sie zu tragen?", "Du hast mein Leben verändert. Gute Nacht!"]]},
	"sigi": {"n": "Sigi Suchtwas", "k": [
		["Hast du meine Brille gesehen? Ich suche sie seit gestern.", "Sie ist rund, schwarz und sitzt meistens auf meinem Kopf.", "Da habe ich zuerst nachgesehen. Aber ohne Brille sehe ich ja nichts.", "Wenn du sie findest, sag einfach: Sigi, Stirn!"],
		["Ich habe sie gefunden! Nein, das war ein Fahrrad.", "Dann dachte ich, ich hätte sie. Das war eine Brezel.", "Die Brezel hatte ich eine Stunde auf der Nase.", "Ich sah alles sehr salzig."],
		["Stirn? Was meinst du mit Stirn?", "Moment. Da ist etwas. Rund. Schwarz.", "MEINE BRILLE! Du bist ja gar kein Bär!", "Zwei Tage habe ich dich mit Herr Bär angesprochen. Entschuldigung!"]]},
	"mueller": {"n": "Herr Müller", "k": [
		["Guten Tag. Ich bin ein ganz normaler Mensch.", "Ich heiße Herr Müller und habe ein Büro.", "Dort mache ich Papier. Und Banane. Ich meine: Pause.", "Uh uh! Ich meine: Auf Wiedersehen."],
		["Guten Tag, Mitmensch. Schönes Wetter für uns Menschen.", "Mein Bauch hat gerade gesagt, er hat Hunger.", "Das machen Bäuche. Dass sie reden. Oder nicht?", "Sei leise, Bauch! Ich meine: Schönen Feierabend."],
		["Na gut. Wir müssen dir etwas sagen.", "Wir sind gar nicht Herr Müller. Wir sind ZWEI Affen!", "Du hast nichts gemerkt? Ha! Drei Monate habe ich im Büro gearbeitet!", "Wir sind sogar Chef geworden. Aber sag es keinem."]]},
	"tilli": {"n": "Tilli Tür", "k": [
		["Türen! Frische Türen! Diese hier führt nach drüben!", "Wo drüben ist? Na, auf der anderen Seite.", "Vorne hinein, hinten heraus. Funktioniert jedes Mal.", "Vorsicht, sie quietscht. Das kostet nichts extra."],
		["Diese Tür habe ich schon dreimal verkauft.", "Die Leute gehen durch und kommen nie zurück.", "Sie laufen nämlich hinten einfach weiter.", "Dann nehme ich die Tür wieder mit. Gutes Geschäft!"],
		["Heute hat jemand angeklopft. Von der ANDEREN Seite!", "Ich habe aufgemacht. Da stand ich!", "Wir haben uns gut unterhalten. Ich bin sehr nett.", "Komm, ich halte sie dir auf. Bitte nach dir!"]]},
	"enno": {"n": "Enno Trainer", "k": [
		["Und eins! Und zwei! Und schneller, Blitz!", "Das ist Blitz, die schnellste Schnecke der Welt.", "Gestern hat sie einen Stein überholt!", "Der Stein war beleidigt."],
		["Blitz hat heute verschlafen. Sie sagt, sie hat trainiert.", "Drei Meter! Das ist wie ein Marathon mit Haus auf dem Rücken.", "Ich trage ihr Wasser. Und die Hoffnung.", "Nicht hinsehen, sie wird sonst rot."],
		["Blitz hat GEWONNEN! Gegen den Baum da hinten!", "Er hat sich den ganzen Tag nicht bewegt. Überhaupt kein Ehrgeiz.", "Jetzt will sie einen Pokal. Und Salat.", "Du warst unser bester Zuschauer. Und der einzige."]]},
	"kasper": {"n": "Kasper Karte", "k": [
		["Ich zeichne Karten. Diese hier zeigt genau, wo ich bin.", "Leider bin ich inzwischen woanders.", "Eine Karte ist immer von gestern. Traurig, oder?", "Hier, nimm eine. Das Kreuz ist ein Schatz oder ein Fettfleck."],
		["Warst du beim Kreuz? War es ein Fettfleck?", "Ich habe gestern den ganzen Wald gezeichnet.", "Mit allen Blättern! Dann kam der Herbst.", "Ich fange noch einmal an. Eins, zwei, drei ... halt, es ist eins gefallen."],
		["Ich habe dich gezeichnet! Du bist der Punkt da.", "Ein schöner Punkt. Mit Bart.", "Auf meiner Karte steht jetzt: Hier wohnt ein Freund.", "Und das ist KEIN Fettfleck. Nimm sie, das ist meine beste!"]]}}
const SELTEN := {
	"eis": {"n": "Eisfrau Elfriede", "s": ["Eis! Erdbeere, Vanille und Tannennadel!", "Im Dschungel schmilzt es schnell. Darum renne ich sonst immer.", "Nimm eine Tüte. Tannennadel mag sowieso keiner."]},
	"kroete": {"n": "Königin Unke", "s": ["Quak! Knie nieder! Oder hock dich hin, das zählt auch.", "Ich bin die Königin. Ja, wirklich. Nein, bitte NICHT küssen.", "Der Letzte, der mich geküsst hat, ist jetzt ein Frosch.", "Hiermit bist du Ritter vom feuchten Stein. Quak."]},
	"baer": {"n": "Bärta, die Tanzbärin", "s": ["Eins, zwei, drei, und Drehung!", "Ich tanze Ballett. Die anderen Bären angeln. Langweilig.", "Tanz mit! Hüpf einfach, das sieht schon richtig aus.", "Bravo! Verbeugung! Und Abgang!"]},
	"gerold": {"n": "Gerold, das ängstliche Gespenst", "s": ["AAAH! Ein Mensch! Tu mir nichts!", "Ich soll eigentlich spuken. Aber im Dunkeln fürchte ich mich.", "Kannst du mal buh sagen? Ganz leise? Zum Üben?", "HUCH! Das war gut. Zu gut. Ich gehe jetzt nach Hause."]},
	"taxi": {"n": "Das Schneckentaxi", "s": ["Taxi! Wohin darf es gehen? Bitte nicht so weit.", "Zum Camp? Das sind ... Moment ... elf Tage.", "Mit Stau zwölf. Ich bin nämlich der Stau.", "Endstation! Wir sind einen halben Meter gefahren. Trinkgeld bekommst DU."]}}

var g := {}                    # wer gerade da ist: {art, selten, k: Weg, q: Abstand, ri, steht, n, f, kap, zeile, bis}
var host_t := 0.0
var schritt := 0.0
var rede_t := 0.0
var boden_t := 0.0
var fertig_ := false           # Host: Geschichte zu Ende erzählt, er geht


# ---------------------------------------------------------------- Host

func tages_art() -> String:
	return str(SELTEN.keys()[posmod(hash("besuch%d" % (tag() / SELTEN.size())) + tag() * 2, SELTEN.size())])


func heute_da() -> bool:
	return int(stand("besuch").get("tag", -1)) == tag()


func da() -> bool:
	return not g.is_empty()


## waldregie.gd: schick jemanden an Spieler p vorbei. Erst der seltene Besucher von heute, sonst ein Wanderer
func komm(p: Node, art := "") -> bool:
	if da():
		return false
	var o: Vector3 = main._flat(p.global_position)
	var z: int = main.zone_at(o)
	if z < 1 or z > int(main.unlocked_zone):
		return false
	var beste := []
	for k in main.TRAILS:
		var q0: float = main._dist_c(o)
		var ab_: float = o.distance_to(WF.auf_pfad(main, k, q0))
		if beste.is_empty() or ab_ < beste[0]:
			beste = [ab_, k, q0]
	if beste[0] > 40.0:
		return false
	var ri := 1.0 if randf() < 0.5 else -1.0
	for v in 2:
		var ab_q: float = beste[2] - ri * 30.0
		if ab_q > main.ZR[0] + 8.0 and ab_q < main.ZR[int(main.unlocked_zone)] - 8.0:
			var selten := false
			if art == "":
				selten = not heute_da() and main.ereignisse.reif("wanderer:" + tages_art())  # Update 224: der seltene war vor kurzem da, dann kommt ein anderer. Vorher kam an solchen Tagen niemand
				art = tages_art() if selten else naechster_wanderer()
				if art == "":
					return false
			else:
				selten = SELTEN.has(art)
			if not main.ereignisse.darf("wanderer:" + art):
				return false
			if selten:
				merke("besuch", "tag", tag())
			fertig_ = false
			var kap: int = mini(int(stand("wander").get(art, 0)), 2)
			los.rpc(art, int(beste[1]), ab_q, ri, kap)
			return true
		ri = -ri
	return false


func naechster_wanderer() -> String:
	var d := stand("wander")
	var letzt := int(d.get("letzt", -1))
	var l: Array = WER.keys()
	var reif_ := l.filter(func(a): return l.find(a) != letzt and main.ereignisse.reif("wanderer:" + a))
	if reif_.is_empty():
		return ""
	var offen_ := reif_.filter(func(a): return int(d.get(a, 0)) < 3)
	if offen_.is_empty():
		offen_ = reif_
	# wer schon angefangen hat zu erzählen, kommt eher wieder
	offen_.sort_custom(func(a, b): return int(d.get(a, 0)) > int(d.get(b, 0)))
	var a: String = offen_[0] if randf() < 0.5 else offen_.pick_random()
	merke("wander", "letzt", l.find(a))
	return a


func _host(delta: float) -> void:
	host_t -= delta
	if host_t > 0.0:
		return
	host_t = 0.3
	g.zeit += 0.3
	var o: Vector3 = main._flat(g.ort)
	var naechst := INF
	for p in main.players_node.get_children():
		naechst = minf(naechst, main._flat(p.global_position).distance_to(o))
	var rand_: bool = g.q < main.ZR[0] + 6.0 or g.q > main.ZR[int(main.unlocked_zone)] - 6.0   # offene Zonentore darf er durch, das Camp und gesperrte Zonen nicht
	if g.zeit > GEHT_S and naechst > NAH + 2.0 or rand_ and naechst > 12.0 or naechst > 75.0:
		weg_fx.rpc()
		return
	var steht: bool = rand_ or naechst < NAH and not fertig_ or g.zeit < float(g.warte)
	if steht != g.steht:
		halt.rpc(steht, g.q)


@rpc("authority", "call_local", "reliable")
func los(art: String, k: int, q: float, ri: float, kap: int) -> void:
	_abbau()
	g = {"art": art, "selten": SELTEN.has(art), "k": k, "q": q, "ri": ri, "steht": false, "kap": kap, "zeile": -1, "n": null, "f": {}, "zeit": 0.0, "warte": 0.0, "y": 0.0, "ort": WF.auf_pfad(main, k, q)}


@rpc("authority", "call_local", "reliable")
func halt(steht: bool, q: float) -> void:
	if g:
		g.steht = steht
		g.q = q


@rpc("authority", "call_local", "reliable")
func weg_fx() -> void:
	if g and is_instance_valid(g.n):
		main.chips(g.n.global_position + Vector3(0, 1, 0), Color(1, 1, 0.8), 16)
		main.play_sfx("pop", g.n.global_position, 0.0)
	_abbau()


func _abbau() -> void:
	if g and is_instance_valid(g.n):
		g.n.queue_free()
	g = {}


func fuer_neue(id: int) -> void:
	if g:
		los.rpc_id(id, g.art, g.k, g.q, g.ri, g.kap)


@rpc("any_peer", "call_local", "reliable")
func req_reden() -> void:
	var s: int = main._sender()
	if g.is_empty() or fertig_ or not darf(s, g.ort, NAH + 2.0, 500):
		return
	var saetze: Array = _saetze()
	var i: int = int(g.zeile) + 1
	g.warte = g.zeit + 7.0
	sagt_fx.rpc(i, s)
	if i >= saetze.size() - 1:
		fertig_ = true
		g.warte = g.zeit + 6.5
		_schluss_host(s)


func _saetze() -> Array:
	return SELTEN[g.art].s if g.selten else WER[g.art].k[g.kap]


func _schluss_host(s: int) -> void:
	if g.selten:
		merke("besuch", g.art, int(stand("besuch").get(g.art, 0)) + 1)
		var gabe: Array = {"eis": ["honig", 1, "Ein Eis mit Tannennadeln. Und ein Glas Honig zum Drüberkippen."], "kroete": ["goldpilz", 1, "Ritter vom feuchten Stein bekommen einen Goldpilz."], "baer": ["honig", 2, "Bärta schenkt dir zwei Gläser Honig. Sie muss auf ihre Figur achten."],
			"gerold": ["glaterne", 1, "Gerold schenkt dir seine Laterne. Er hat noch neun."], "taxi": ["sandale", 1, "Das Taxi schenkt dir Sandalen. Damit bist du schneller als das Taxi."]}[g.art]
		for p in main.players_node.get_children():
			if main._flat(p.global_position).distance_to(g.ort) < 12.0:
				lohn(p.peer_id, "besuch", 1, 5.0, gabe[0], gabe[1], gabe[2])
		if SELTEN.keys().all(func(a): return int(stand("besuch").get(a, 0)) > 0) and int(stand("besuch").get("alle", 0)) == 0:
			merke("besuch", "alle", 1)
			main._send_team(0, "Ihr habt jetzt alle seltenen Besucher getroffen. Sie erzählen überall von euch!")
		return
	merke("wander", g.art, mini(3, int(stand("wander").get(g.art, 0)) + 1))
	lohn(s, "wander", 3, 3.0, "karte" if g.art == "kasper" and g.kap != 1 else ["banane", "kokos", "honig"][g.kap], 1, "Danke fürs Zuhören!")
	if WER.keys().all(func(a): return int(stand("wander").get(a, 0)) >= 3) and int(stand("wander").get("alle", 0)) == 0:
		merke("wander", "alle", 1)
		main.money += fk.preis(40.0)
		main._send_team(0, "Ihr kennt jetzt alle acht Geschichten der Wanderer. +%s Geld" % main.fmt(fk.preis(40.0)))


# ---------------------------------------------------------------- Bild

func _process(delta: float) -> void:
	if main == null or not main.in_game or main.local_player == null or g.is_empty():
		return
	uhr += delta
	var tempo: float = 0.0 if g.steht else TEMPO * (0.3 if g.art in ["enno", "taxi"] else 1.0)
	g.q += g.ri * tempo * delta
	var alt: Vector3 = g.ort
	g.ort = WF.auf_pfad(main, g.k, g.q) if tempo > 0.0 else alt
	if multiplayer.is_server():
		_host(delta)
		if g.is_empty():
			return
	if headless:
		return
	if g.n == null:
		if ich_ab(g.ort) > 80.0:
			return
		_bauen()
	var n: Node3D = g.n
	boden_t -= delta
	if boden_t < 0.0:   # Brücken und Stege: Höhe unter den Füßen
		boden_t = 0.25
		var ray := PhysicsRayQueryParameters3D.create(g.ort + Vector3(0, 2.0, 0), g.ort + Vector3(0, -1.0, 0), 1)
		var r: Dictionary = main.get_world_3d().direct_space_state.intersect_ray(ray)
		g.y = r.position.y if r else 0.0
	n.global_position = g.ort + Vector3(0, lerpf(n.global_position.y - g.ort.y, g.y, minf(1.0, delta * 8.0)), 0)
	var hin: Vector3 = g.ort - alt
	if tempo > 0.0 and hin.length() > 0.0005:
		n.rotation.y = lerp_angle(n.rotation.y, atan2(-hin.x, -hin.z) + (PI if g.art == "rolf" else 0.0), minf(1.0, delta * 5.0))
	elif g.steht:
		var zu: Vector3 = main._flat(main.local_player.global_position) - g.ort
		if zu.length() < 9.0:
			n.rotation.y = lerp_angle(n.rotation.y, atan2(-zu.x, -zu.z), minf(1.0, delta * 5.0))
	schritt += delta * tempo * 4.6
	rede_t = maxf(0.0, rede_t - delta)
	_bewegen(delta, tempo)


func _bauen() -> void:
	var n := Node3D.new()
	n.name = "Wanderer"
	main.add_child(n)
	g.n = n
	n.global_position = g.ort
	main.laufregel.dazu(n, 1.6, {"fest": true})
	plopp(n, 1.0, 0.4)
	var f := {}
	match str(g.art):
		"rolf":
			f = FIG.bauen(main, n, "holz", Vector3.ZERO, 0.0, 7, "Hut_traeger")
		"blume":
			f = FIG.bauen(main, n, "holz", Vector3.ZERO, 0.0, 4, "Hut_pflanzer")
			var gu := ding("Guenther", n, Vector3(0, 0.78, -0.55), 0.85)
			f.dabei = gu
			f.arme = 1.15
		"baron":
			f = FIG.bauen(main, n, "holz", Vector3.ZERO, 0.0, 1, "Hut_fahrer")
			var ma := ding("Matratze", f.k, Vector3(0, 1.15, 0.36), 0.85)
			ma.rotation = Vector3(-PI / 2, 0, PI)
			f.dabei = ma
		"sigi":
			f = FIG.bauen(main, n, "holz", Vector3.ZERO, 0.0, 6)
			f.dabei = ding("Brille", f.kopf, Vector3(0, 0.33, -0.27), 1.0)
			f.dabei.rotation.x = 0.5
			f.arme = 1.2
		"mueller":
			f = FIG.bauen(main, n, "affe", Vector3(0, 0, 0), 0.0)
			f.oben = FIG.bauen(main, f.k, "affe", Vector3(0, 0.95, 0.05), 0.0, 0, "Hut_koehler")
			var mantel := CylinderMesh.new()
			mantel.top_radius = 0.3
			mantel.bottom_radius = 0.52
			mantel.height = 1.35
			mantel.radial_segments = 9
			var mm := MeshInstance3D.new()
			mm.mesh = mantel
			mm.material_override = fk.mat(Color(0.62, 0.5, 0.32))
			mm.position = Vector3(0, 0.95, 0)
			f.k.add_child(mm)
			for y in 3:
				fk.kiste(f.k, Vector3(0.07, 0.07, 0.04), Vector3(0, 0.65 + 0.3 * y, -0.5 + 0.055 * y), Color(0.25, 0.18, 0.1))
			f.mantel = mm
		"tilli":
			f = FIG.bauen(main, n, "holz", Vector3.ZERO, 0.0, 5, "Hut_saeger")
			var t := Node3D.new()
			f.k.add_child(t)
			t.position = Vector3(0, 0.25, 0.42)
			ding("TuerRahmen", t, Vector3.ZERO, 0.85)
			f.blatt = ding("TuerBlatt", t, Vector3(-0.39, 0, 0), 0.85)
			f.dabei = t
		"enno":
			f = FIG.bauen(main, n, "holz", Vector3(0.55, 0, 0), 0.0, 3, "Hut_spaeher")
			f.dabei = ding("SchneckeLeib", n, Vector3(-0.55, 0, -0.5), 0.55, GW)
			ding("SchneckeHaus", f.dabei, Vector3.ZERO, 1.0, GW)
		"kasper":
			f = FIG.bauen(main, n, "holz", Vector3.ZERO, 0.0, 2, "Hut_spaeher")
			var ka := MeshInstance3D.new()
			main.item_modell(ka, "karte", 1.5)
			n.add_child(ka)
			ka.position = Vector3(0, 1.1, -0.55)
			ka.rotation.x = 0.9
			f.dabei = ka
			f.arme = 1.25
		"eis":
			f = FIG.bauen(main, n, "holz", Vector3(0, 0, 0.75), 0.0, 4, "Hut_faeller")
			f.dabei = ding("Eiswagen", n, Vector3(0, 0, -0.5), 1.0)
			f.arme = 0.85
		"kroete":
			f = {"n": n, "k": Node3D.new()}
			n.add_child(f.k)
			fk.teil(f.k, "tiere", "Frosch", Vector3.ZERO, 0.0, 6.0)
			f.dabei = ding("Krone", f.k, Vector3(0, 1.12, -0.35), 1.2)
		"baer":
			f = {"n": n, "k": Node3D.new()}
			n.add_child(f.k)
			ding("TanzBaer", f.k)
		"gerold":
			f = {"n": n, "k": Node3D.new()}
			n.add_child(f.k)
			ding("FinGeist", f.k, Vector3(0, 0.35, 0), 1.25, GO)
			f.dabei = ding("BaumLaterne", f.k, Vector3(0.75, 1.5, -0.3), 0.7)
		"taxi":
			f = {"n": n, "k": Node3D.new()}
			n.add_child(f.k)
			ding("SchneckeLeib", f.k, Vector3.ZERO, 1.6, GW)
			ding("SchneckeHaus", f.k, Vector3.ZERO, 1.6, GW)
			fk.kiste(f.k, Vector3(0.9, 0.34, 0.14), Vector3(0, 2.35, 0.1), Color(1.0, 0.82, 0.2))
			fk.schild(f.k, "TAXI", Vector3(0, 2.35, 0.02), 90, Color(0.12, 0.1, 0.1))
	f.red = {"n": n}
	g.f = f


func _hoehe() -> float:
	return {"mueller": 2.95, "eis": 2.7, "kroete": 2.0, "baer": 3.0, "gerold": 2.5, "taxi": 3.1}.get(g.art, 2.45)


func _bewegen(delta: float, tempo: float) -> void:
	var f: Dictionary = g.f
	var geht: float = minf(1.0, tempo * 2.0)
	var redet := rede_t > 0.6
	for b in [["bein_l", 1.0], ["bein_r", -1.0]]:
		if f.get(b[0]):
			(f[b[0]] as Node3D).rotation.x = sin(schritt) * 0.55 * geht * b[1]
	if f.get("arm_l"):
		var arme: float = f.get("arme", 0.0)
		f.arm_l.rotation.x = arme if arme > 0.0 else -sin(schritt) * 0.4 * geht + (0.9 + 0.5 * sin(uhr * 7.0) if redet else 0.0)
		f.arm_r.rotation.x = arme if arme > 0.0 else sin(schritt) * 0.4 * geht
		f.kopf.rotation = Vector3(0.05 * sin(uhr * 9.0) if redet else 0.0, 0.25 * sin(uhr * 0.8) * geht, 0.0)
	(f.k as Node3D).position.y = absf(sin(schritt)) * 0.05 * geht + (0.03 * absf(sin(uhr * 8.0)) if redet else 0.0)
	match str(g.art):
		"rolf":
			f.kopf.rotation.y = 0.9 * sin(uhr * 0.7) * geht
		"blume":
			f.dabei.rotation.z = 0.1 * sin(uhr * 2.0)
			if g.zeile == 3:
				f.dabei.rotation.y = 0.4 * sin(uhr * 3.0)
		"mueller":
			f.k.rotation.z = 0.06 * sin(uhr * 2.3)
			f.oben.arm_l.rotation.x = 0.5 + 0.4 * sin(uhr * 4.0) if redet else 0.2
			f.oben.arm_r.rotation.x = 0.2
			var auf: bool = g.kap == 2 and g.zeile >= 1
			f.mantel.visible = not auf
			if auf:
				f.oben.n.position = Vector3(0, 0.95 + absf(sin(uhr * 6.0)) * 0.25, 0.05)
		"tilli":
			if g.zeile >= 3:   # sie stellt die Tür hin und macht auf
				f.dabei.position = f.dabei.position.lerp(Vector3(-1.2, 0, -0.2), minf(1.0, delta * 3.0))
				f.blatt.rotation.y = lerpf(f.blatt.rotation.y, 1.9, minf(1.0, delta * 2.0))
		"baron":
			if g.kap == 2 and g.zeile >= 3:
				f.k.rotation.x = lerpf(f.k.rotation.x, 1.45, minf(1.0, delta * 2.5))
				f.k.position.y = lerpf(f.k.position.y, 0.42, minf(1.0, delta * 2.5))
		"sigi":
			f.arm_l.rotation.x = 1.0 + 0.35 * sin(uhr * 1.7)
			f.arm_r.rotation.x = 1.0 - 0.35 * sin(uhr * 1.3)
			if g.kap == 2 and g.zeile >= 2:
				f.dabei.position = Vector3(0, 0.1, -0.31)
				f.dabei.rotation.x = 0.0
		"enno", "taxi":
			var s: Node3D = f.dabei if g.art == "enno" else f.k
			s.scale.z = (0.55 if g.art == "enno" else 1.0) * (1.0 + 0.07 * sin(uhr * 3.0))
		"kroete":
			var hops := absf(sin(schritt * 0.7))
			f.k.position.y = hops * 0.55 * geht
			f.k.scale = Vector3(1, 1.0 + 0.05 * sin(uhr * 2.4), 1)
		"baer":
			f.k.position.y = absf(sin(uhr * 4.0)) * 0.16
			f.k.rotation.y = (fposmod(uhr * 2.2, TAU) if fposmod(uhr, 5.0) < 2.85 and (geht > 0.0 or redet) else 0.0)
			f.k.rotation.z = 0.12 * sin(uhr * 4.0)
		"gerold":
			f.k.position.y = 0.25 + 0.14 * sin(uhr * 1.8)
			var angst: float = 1.0 if g.zeile in [0, 3] and redet else 0.0
			f.k.position.x = 0.07 * sin(uhr * 45.0) * angst
			f.k.position.z = lerpf(f.k.position.z, 1.1 * angst, minf(1.0, delta * 6.0))


@rpc("authority", "call_local", "reliable")
func sagt_fx(i: int, s: int) -> void:
	if g.is_empty():
		return
	g.zeile = i
	rede_t = 5.0
	if headless or g.n == null:
		return
	var saetze := _saetze()
	var o: Vector3 = g.n.global_position
	if i == 0:
		main.float_text(o + Vector3(0, _hoehe() + 0.9, 0), WER[g.art].n if not g.selten else SELTEN[g.art].n, Color(1, 0.88, 0.45), 56)
	sagt(g.f.red, _hoehe(), saetze[clampi(i, 0, saetze.size() - 1)], 5.6)
	var stimme: Array = {"mueller": ["schnatter", 0.7], "kroete": ["quak", 0.7], "baer": ["grunz", 0.8], "gerold": ["huhu", 1.4], "taxi": ["blubber", 0.6], "enno": ["trillerpfeife", 1.0]}.get(g.art, ["grunz", {"blume": 1.6, "eis": 1.7, "tilli": 1.5}.get(g.art, 1.1)])
	main.play_sfx(stimme[0], o + Vector3(0, 1.4, 0), -3.0, stimme[1] * randf_range(0.94, 1.06))
	if i == saetze.size() - 1:
		_finale(o, s)


func _finale(o: Vector3, s: int) -> void:
	main.chips(o + Vector3(0, 1.6, 0), Color(1, 0.85, 0.35), 14)
	match str(g.art):
		"rolf":
			main.play_sfx("huiii", o, -2.0)
			if g.kap == 2:
				g.n.create_tween().tween_property(g.f.k, "rotation:y", TAU, 0.9).from(0.0)
		"tilli":
			main.play_sfx("tuer", o, 2.0, 0.8)
			main.play_sfx("creak", o, 2.0, 1.2)
		"mueller", "kasper":
			main.play_sfx("kicher", o, 0.0)
		"baer":
			main.play_sfx("applaus", o, 0.0)
			main.confetti_at(o + Vector3(0, 2.4, 0))
		"kroete":
			main.play_sfx("fanfare", o, -2.0, 1.2)
			main.confetti_at(o + Vector3(0, 2.0, 0))
		"eis":
			main.play_sfx("klingel", o, 0.0)
			var p = main._player(s)
			if p:   # die Tüte hält man eine Weile in der Hand
				var e := ding("Eistuete", p.arm_l, Vector3(0, -0.62, -0.05), 1.0)
				e.rotation.x = -PI / 2
				in_sek(25.0, func():
					if is_instance_valid(e):
						fort(e))
		"gerold":
			main.play_sfx("huiii", o, 0.0, 1.6)
		"taxi":
			main.play_sfx("klingel", o, 0.0, 0.8)
		_:
			main.play_sfx("funkeln", o, -4.0)


# ---------------------------------------------------------------- Benutzen

func target(_p: Vector3) -> Array:
	if g.is_empty() or g.n == null or int(g.zeile) >= _saetze().size() - 1 or not fk.schaut(g.ort + Vector3(0, 1.3, 0), NAH, 0.8):
		return []
	return ["reden"]


func prompt(_t: Array) -> String:
	return "[E] Ansprechen" if int(g.get("zeile", -1)) < 0 else "[E] Weiter zuhören"


func use(_t: Array) -> void:
	req_reden.rpc_id(1)


func selbsttest() -> Array:
	var f := []
	var alt := [main.prog.get("wald216", {}).duplicate(true), main.money, main.inv.duplicate(true), main.prog.get("tag_limit"), main.local_player.global_position, main.unlocked_zone]
	main.unlocked_zone = maxi(2, main.unlocked_zone)
	main.prog["wald216"] = {}
	_abbau()
	for a in WER:
		if WER[a].k.size() != 3 or WER[a].k.any(func(k): return k.size() != 4):
			f.append("wanderer %s: Geschichte unvollständig" % a)
	var o := wegstelle()
	main.local_player.global_position = o + Vector3(0, 0.3, 0)
	for a in [""] + WER.keys() + SELTEN.keys():
		_abbau()
		if not komm(main.local_player, a) or g.is_empty():
			f.append("wanderer %s kommt nicht" % a)
			continue
		if a == "" and not g.selten:
			f.append("wanderer: der erste am Tag ist nicht der seltene Besucher")
		_bauen()
		_bewegen(0.1, 1.0)
		main.local_player.global_position = g.ort + Vector3(1, 0.2, 0)
		host_t = 0.0
		_host(0.1)
		if g.is_empty() or not g.steht:
			f.append("wanderer %s bleibt nicht stehen" % a)
			continue
		var n := _saetze().size()
		for i in n:
			ms.clear()
			req_reden()
			_bewegen(0.1, 0.0)
		if not fertig_:
			f.append("wanderer %s hört nicht auf" % a)
		main.local_player.global_position = o + Vector3(0, 0.3, 0)
	if int(stand("wander").get("rolf", 0)) != 1 or not heute_da():
		f.append("wanderer: Kapitel nicht gezählt %s" % main.prog.wald216)
	_abbau()
	main.prog["wald216"] = alt[0]
	main.money = alt[1]
	main.inv = alt[2]
	main.prog.erase("tag_limit")
	if alt[3] != null:
		main.prog["tag_limit"] = alt[3]
	main.local_player.global_position = alt[4]
	main.unlocked_zone = alt[5]
	return f


func posen() -> void:
	for a in WER.keys() + SELTEN.keys():
		main.shot_posen.append(["wanderer_" + a, func():
			main.unlocked_zone = maxi(2, main.unlocked_zone)
			main.day_time = 0.45
			main.draussen.klima.force = "trocken"
			var o := wegstelle()
			main.local_player.global_position = o + Vector3(0, 0.3, 0)
			_abbau()
			komm(main.local_player, a)
			await get_tree().create_timer(0.3).timeout
			g.q = main._dist_c(o)
			g.ort = WF.auf_pfad(main, g.k, g.q)
			var vorn: Vector3 = WF.auf_pfad(main, g.k, g.q + 4.4)
			main._pose(vorn, g.ort, 0.02)
			halt(true, g.q)
			g.kap = 2 if not g.selten else 0
			for i in _saetze().size() if a in ["mueller", "tilli", "baron", "eis"] else 1:
				sagt_fx(i, main._my_id())
				await get_tree().create_timer(0.2).timeout
			await get_tree().create_timer(1.3).timeout])
