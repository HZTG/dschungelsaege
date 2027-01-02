extends "res://wald216.gd"
## Runde 217: Wander-Riesen. Immer einer steht irgendwo neben einem Waldweg in den Zonen, die offen sind (ab Zone 1), reihum vier verschiedene:
## Herr Morgenpost liest Zeitung, Bammel-Bernd hat Höhenangst, Haus Wackelzahn ist bewohnt (erst klingeln), Ritter Rostfrei trägt Rüstung.
## Jeder Hieb zählt nach Zeit, nicht nach Axt-Stärke. Wie lange er hält, richtet sich danach, wie viele gerade mithacken: allein rund 3 Minuten, zu viert rund 5.
## Gefallen bleibt er bis zum nächsten Camp-Tag liegen: man läuft auf ihm herum, und winzige Leute ziehen ein (riesendorf217.gd).
## Host: prog.riesen217 {n: gefällt, art, zone, x, z, ry, ph: 0 weg / 1 steht / 2 liegt, an: 0..1, tag, alter: s im Liegen, k: Klingeln (Bits), z: wie oft zugehalten, d: Dorf}

const BAU := preload("res://riese217_bau.gd")
const WF := preload("res://wegfrei.gd")
const FLAECHE := AABB(Vector3(-4.8, 0.1, -11.0), Vector3(17.0, 6.0, 13.2))   # hier stehen so lange keine Bäume: 6 m tief braucht er im Liegen, davor ist freie Sicht
const KREISE := [-1.2, 3.7, 8.6]   # drei Kreise entlang der Fläche müssen frei sein
const KREIS_R := 3.1
const ARBEIT := 105.0          # Sekunden Hacken, bis er fällt
const JE_FREUND := 250.0       # so viel mehr für jeden, der mithackt
const ERST_S := 120.0          # Spielzeit nach den ersten Schritten bis zum ersten
const RUHE_S := 540.0         # und nach jedem, der weg ist
const LIEGT_S := 600.0         # so lange liegt er mindestens, auch wenn der Tag gleich um ist
const STREICHE := ["schnipp", "niest", "regnet", "stampft"]
const STREICH_S := 2.6
const ZU_S := 16.0
const NAMEN := ["Herr Morgenpost", "Bammel-Bernd", "Haus Wackelzahn", "Ritter Rostfrei"]
const FARBE := [Color(1.0, 0.75, 0.35), Color(0.7, 0.8, 1.0), Color(1.0, 0.6, 0.35), Color(0.8, 0.88, 0.95)]
const DING := ["die Riesentasse", "sein Riesenteddy", "eine besetzte Badewanne", "sein Riesenhelm"]
const GROESSE := [1.0, 1.0, 1.0, 0.85]

const SAGT := [
	{"da": ["Pst. Ich lese.", "Hm? Stell es einfach da hin.", "Schau an, morgen soll es Holz regnen."],
		"hieb": ["Irgendwer klopft. Machst du mal auf?", "Hier steht: Riese gefällt. Der Arme.", "Zieht es hier?", "Kreuzworträtsel. Lästiges Insekt, sieben Buchstaben.", "Oh, Kochlöffel im Angebot!", "Interessant. Sehr interessant. Meinte ich nicht dich.", "Könntest du leiser hacken? Danke."],
		"zu": ["Moment! Jetzt kommt der Sportteil!"], "frei": ["Hihi! Nicht an den Pantoffeln!"],
		"fall": ["Moment mal. Hackst du etwa?"], "liegt": ["Im Liegen liest es sich viel besser.", "Kann jemand umblättern?", "Wetter: heiter bis waagerecht."],
		"frag": ["Neuigkeiten? Ja. Du stehst auf meiner Zeitung.", "Wer bist du? Ach, egal. Seite vier."], "tu": "Am Fuß kitzeln", "hin": "Er versteckt sich hinter dem Sportteil! Kitzle ihn am Fuß."},
	{"da": ["Hallo da unten! Bitte hack mich um! Es ist so hoch hier!", "Ich bin gewachsen und habe nicht aufgepasst!", "Bitte! Ich will nach unten! Aber sanft!"],
		"hieb": ["Ja! Gut so! Nein! Doch! Ja!", "Nicht nach unten schauen. Nicht nach unten schauen.", "Kam da gerade ein Vogel? Von UNTEN?", "Danke! Das ist so nett von dir!", "Ist es noch weit?", "Mir wird schwindelig, und ich stehe nur!"],
		"zu": ["Halt! Ich habe nach unten geschaut! HILFE!"], "frei": ["Danke. Ich atme. Mach weiter. Aber schnell."],
		"fall": ["Huiiii! Ich will wieder hoch! Nein! Doch nicht!"], "liegt": ["Oh. Hier unten ist es ja schön!", "Ich gehe nie wieder nach oben.", "So sieht also Gras aus. Hallo, Gras."],
		"frag": ["Kannst du mich umhacken? Bitte? Ich zahle in Blättern.", "Halt mal meine Hand. Oh. Zu klein."], "tu": "Trösten", "hin": "Er hat nach unten geschaut und klammert sich fest! Tröste ihn."},
	{"da": ["Hier wohnen Leute. Benimm dich.", "Bitte klingeln. Vier Türen. Alle sind schlecht gelaunt."],
		"hieb": ["Im zweiten Stock fällt gerade die Suppe um.", "Vorsicht, die Treppe!", "Frau Knirps sagt, du sollst die Schuhe ausziehen.", "Mein Dach juckt.", "Das war eine tragende Wand.", "Oben ist noch jemand in der Badewanne. Egal."],
		"zu": ["Halt! Da ist noch jemand auf dem Klo!"], "frei": ["Er ist fertig. Hände gewaschen hat er nicht."],
		"fall": ["Achtung! Das Erdgeschoss kommt!"], "liegt": ["Jetzt bin ich ein Bungalow.", "Alle Türen klemmen. Außer die am Boden.", "Endlich wohnen alle im Erdgeschoss."],
		"frag": ["Zimmer frei? Nein. Aber der Schornstein ist gemütlich.", "Post für mich? Hoffentlich keine Säge."], "tu": "Anklopfen", "hin": "Da ist noch jemand auf dem Klo! Klopf an."},
	{"da": ["Halt, Holzfäller! Meine Rüstung ist aus echtem Topf!", "Niemand kommt durch dieses Blech!"],
		"hieb": ["Klong! Ha! Nichts gespürt! Fast nichts.", "Das war nur ein Kratzer. Ein großer.", "Diese Platte war von meiner Oma!", "Ein Ritter weint nicht. Er rostet.", "Ist das kalt da unten!", "Nicht gucken! Das ist privat!"],
		"zu": ["Umdrehen! Alle! Man sieht meine Unterhose!"], "frei": ["Hat jemand die Herzchen gesehen? Nein? Gut."],
		"fall": ["Ich ergebe mich! Aber mit Würde!"], "liegt": ["Es zieht. Überall.", "Die Herzchen waren ein Geschenk. Von mir.", "Ein Ritter fällt nicht. Er legt sich hin."],
		"frag": ["Wer da? Freund oder Dosenöffner?", "Unter dieser Rüstung ist NICHTS Peinliches. Frag nicht."], "tu": "Wegschauen", "hin": "Er schämt sich und hält sich zu! Schau kurz weg."},
]
const OBEN := {"schnipp": ["Schnipp!", "Weg da, Krümel!", "Fliege!"], "niest": ["Ha ... ha ... HATSCHI!"], "regnet": ["Hier, halt mal!", "Das wollte ich eh loswerden!"], "stampft": ["Mein Bein ist eingeschlafen!", "Uuund tanzen!"]}
## Tür -> wie oft klingeln, was sie sagen
const TUEREN := [["Wer da? Ach, Abriss. Moment, ich hole meinen Hut!"], ["Wir kaufen nichts!", "Abriss? Sag das doch gleich! Ich dachte, Staubsauger."],
	["Endlich! Ich wollte sowieso ausziehen. Der Nachbar singt."], ["Ich bin nicht da!", "Immer noch nicht da!", "Na gut. Aber ich nehme die Tapete mit!"]]
const WARTET := ["Hack ruhig. Ich habe nur Miete bezahlt.", "Mein Sofa ist noch da drin!", "Schneller! Ich will sehen, wie der Nachbar herausfällt.", "Vorsicht mit dem Klavier!"]

var takt := 0.0
var fig: Node3D               # das Bild, nur in der Nähe
var bild_nr := -1             # welcher Riese gebaut ist
var koerper: StaticBody3D
var gross: Node3D
var bl: Label3D
var bl_t := 0.0
var bl2: Label3D
var spruch := 4.0
var letzter := ""
var dorf: Node
var gemeldet := 0
# Host
var naechst := ERST_S
var darf_ := false
var such := {}                 # läuft die Suche nach einem Platz: {z, v: Versuche, m: Meide-Kreise}
var last_ms := {}
var hackt := {}               # Spieler -> ms des letzten Hiebs
var streich_in := 14.0
var sperr := 0.0
var zu_bis := 0.0
var klopf := {}
var sagte := 0
var baeume := PackedInt32Array()
var alt_streich := ""
var netz_ms := 0
var prueft := false          # Selbsttest: kein Holz, keine Meldung
# Alle
var zu := false
var streich_t := 9.0


func bauen() -> void:
	node = Node3D.new()
	node.name = "WanderRiese"
	node.visible = false
	main.add_child(node)
	titel = "Wanderriese"
	dorf = load("res://riesendorf217.gd").new()
	dorf.name = "RiesenDorf"
	dorf.r = self
	add_child(dorf)


func host() -> bool:
	return multiplayer.multiplayer_peer != null and multiplayer.is_server()


func st() -> Dictionary:
	var d = main.prog.get("riesen217", {})
	return d if d is Dictionary else {}


func ph() -> int:
	return int(st().get("ph", 0))


func art() -> int:
	return posmod(int(st().get("art", 0)), NAMEN.size())


func ort_() -> Vector3:
	return Vector3(float(st().get("x", 0.0)), 0, float(st().get("z", 0.0)))


## Punkt im Raum des Riesen -> Welt
func w(p: Vector3) -> Vector3:
	return ort_() + Basis(Vector3.UP, float(st().get("ry", 0.0))) * p


## Für den Kompass (main.gd): [Ort, Name, Farbe] oder leer
# ---------------------------------------------------------------- Host: Platz und Ablauf

## Host: ein Versuch, eine Fläche neben einem Weg zu finden, auf der er auch liegen kann. {p, ry, n: Bäume} oder leer
func _versuch(z: int, meiden: Array, weit: float) -> Dictionary:
	var k: int = randi() % main.TRAILS
	var q: float = lerpf(main.ZR[z - 1], main.ZR[z], randf_range(0.12, 0.88))
	var a: float = main.trail_angle(k, main._eucl_c(main._at_q(main.trail_angle(k, q), q)))
	var quer := Vector3(-sin(a), 0, cos(a)) * (1.0 if randf() < 0.5 else -1.0)   # vom Weg weg
	var ry := atan2(quer.x, quer.z) + randf_range(-1.3, 1.3)   # ungefähr Gesicht zum Weg (-Z)
	var b := Basis(Vector3.UP, ry)
	var p: Vector3 = main._at_q(a, q) + quer * (6.4 + randf() * weit + 3.0 * absf(sin(ry - atan2(quer.x, quer.z)))) - b * Vector3(4.5, 0, 0)
	var n := 0
	for x in KREISE:
		var o: Vector3 = p + b * Vector3(x, 0, -0.95)
		if not _platz_frei(o, KREIS_R, z, meiden) or _besetzt(o, KREIS_R):
			return {}
		n += main._trees_near(o, KREIS_R + 1.0).size()
	return {"p": p, "ry": ry, "n": n}


## Alles auf einmal suchen (Prüfung und Bilder). Im Spiel sucht weiter_suchen() verteilt über viele Bilder
func platz_suchen(z: int, versuche := 2500) -> Dictionary:
	var meiden := _meiden_kurz(z)
	for v in versuche:
		var f := _versuch(z, meiden, 8.0 + 19.0 * v / versuche)
		if not f.is_empty():
			return f
	return {}


## Der Riese bleibt nicht lange, darum darf er näher an andere Wald-Orte heran als etwas Bleibendes
func _meiden_kurz(z: int) -> Array:
	return _meide(z).map(func(m): return [m[0], minf(float(m[1]), 9.0 if z > 1 else 6.0) if float(m[1]) == 14.0 else m[1]])


## Host, jedes Bild ein paar Versuche: {} = noch nichts
func weiter_suchen() -> Dictionary:
	if such.is_empty() or int(such.v) >= 2500:
		var u: int = maxi(1, int(main.unlocked_zone))
		var z := randi_range(maxi(1, u - 1), u)
		such = {"z": z, "v": 0, "m": _meiden_kurz(z)}
	for i in 3:
		such["v"] = int(such.v) + 1
		var f := _versuch(int(such.z), such.m, 8.0 + 19.0 * int(such.v) / 2500.0)
		if not f.is_empty():
			f["z"] = int(such.z)
			such = {}
			return f
	return {}


func kommen(z: int, welcher := -1, f := {}) -> bool:
	if f.is_empty():
		f = platz_suchen(z)
	if f.is_empty():
		return false
	var d := st()
	main.prog["riesen217"] = {"n": int(d.get("n", 0)), "art": posmod(int(d.get("art", -1)) + 1, NAMEN.size()) if welcher < 0 else welcher, "zone": z, "x": snappedf(f.p.x, 0.01), "z": snappedf(f.p.z, 0.01), "ry": snappedf(f.ry, 0.0001),
		"ph": 1, "an": 0.0, "tag": 0, "alter": 0.0, "k": 0, "zz": 0, "d": {}}
	baeume = PackedInt32Array()
	klopf = {}
	hackt = {}
	streich_in = 14.0
	zu_bis = 0.0
	main.prog.get_or_add("fk_platz", {})[str(node.name)] = [w(Vector3(4.6, 0, 0)).x, w(Vector3(4.6, 0, 0)).z, float(f.ry), 217]   # damit andere Orte ausweichen
	_freimachen()
	_schicken()
	return true


## Bäume auf der Fläche weg. Ist er fort, wachsen sie wieder
func _freimachen() -> void:
	var n := Node3D.new()
	main.add_child(n)
	n.global_transform = Transform3D(Basis(Vector3.UP, float(st().ry)), ort_())
	var ids: PackedInt32Array = fk.baeume_auf(n, FLAECHE)
	baeume.append_array(ids)
	fk._roden(n, FLAECHE)
	n.queue_free()


func _schicken() -> void:
	stand_da.rpc(st())


@rpc("authority", "call_local", "reliable")
func stand_da(d: Dictionary) -> void:
	main.prog["riesen217"] = d
	_abgleich()


func _host(delta: float) -> void:
	match ph():
		0:
			if main.tutor.fertig() and not main.anfangs_ruhe():
				naechst -= delta
			if naechst <= 0.0 and (darf_ or main.ereignisse.darf("riese:%d" % posmod(int(st().get("art", -1)) + 1, NAMEN.size()), true)):
				darf_ = true   # die Platzsuche dauert, die Ereignis-Uhr hat aber schon ja gesagt
				var f := weiter_suchen()
				if not f.is_empty() and kommen(int(f.z), -1, f):
					darf_ = false
					print("RIESEN217 steht in Zone %d" % int(st().zone))
					main._send_team(0, main.tr("In Zone %d steht ein Riese am Weg: %s! Die Weltkarte zeigt ihn.") % [int(st().zone), main.tr(NAMEN[art()])])
		1:
			if gerodet != int(main.season):
				gerodet = int(main.season)
				_freimachen()
			if int(st().zone) < int(main.unlocked_zone) - 2 and float(st().an) <= 0.0 and im_wald().all(func(p): return p.global_position.distance_to(ort_()) > 60.0):
				st()["ph"] = 0   # alle sind schon viel weiter: er zieht um
				naechst = 20.0
				_verschwinden()
				return
			_wehren(delta)
		2:
			st()["alter"] = float(st().alter) + delta
			dorf.host(delta)
			if float(st().alter) > LIEGT_S and tag() > int(st().tag):
				aufraeumen()


func aufraeumen() -> void:
	st()["ph"] = 0
	naechst = RUHE_S
	weg_fx.rpc()
	_verschwinden()


func _verschwinden() -> void:
	main.prog.get("fk_platz", {}).erase(str(node.name))
	_schicken()
	var ids := baeume
	baeume = PackedInt32Array()
	in_sek(3.0, func():
		for i in ids:
			if i < main.t_state.size() and main.t_state[i] == 2:
				main.regrow.rpc(i))


## Wer hat in der letzten halben Minute mitgehackt?
func helfer() -> int:
	var jetzt := Time.get_ticks_msec()
	for s in hackt.keys():
		if jetzt - int(hackt[s]) > 30000 or main._player(s) == null:
			hackt.erase(s)
	return maxi(1, hackt.size())


func _wehren(delta: float) -> void:
	sperr = maxf(0.0, sperr - delta)
	if zu_bis > 0.0:
		zu_bis -= delta
		if zu_bis <= 0.0:
			zu_fx.rpc(false, 0)
		return
	var jetzt := Time.get_ticks_msec()
	if not hackt.values().any(func(t): return jetzt - int(t) < 4000):
		return
	if float(st().an) > 0.35 * (int(st().zz) + 1) and int(st().zz) < 2:
		st()["zz"] = int(st().zz) + 1
		zu_bis = ZU_S
		zu_fx.rpc(true, 0)
		return
	streich_in -= delta
	if streich_in > 0.0:
		return
	streich_in = randf_range(17.0, 27.0)
	sperr = STREICH_S
	var l := STREICHE.filter(func(x): return x != alt_streich)
	alt_streich = l.pick_random()
	var nah_: Array = main.players_node.get_children().filter(func(p): return p.global_position.distance_to(ort_()) < 9.0)
	streich_fx.rpc(alt_streich, nah_.pick_random().peer_id if not nah_.is_empty() else 0, randi() % 90)
	if alt_streich == "regnet":
		in_sek(1.4, func(): main._server_spawn_drop(w(Vector3(randf_range(-2.5, 2.5), 0, -3.6)), "banane", 0.0))


# ---------------------------------------------------------------- Hacken

## player.gd: was zeigt das Fadenkreuz am Stamm?
func info(_i: int) -> Dictionary:
	if ph() != 1:
		return {}
	var gesperrt := art() == 2 and int(st().k) != 15
	return {"name": tr(NAMEN[art()]), "pos": ort_(), "r": BAU.RU, "h": 6.0, "hp": 100.0 * (1.0 - float(st().an)), "max": 100.0, "alive": true, "locked": gesperrt,
		"msg": tr("Hier wohnen Leute! Klingle erst an allen vier Türen.") if gesperrt else "", "color": BAU.BK.f(BAU.RINDE[art()]).linear_to_srgb()}


@rpc("any_peer", "call_local", "reliable")
func req_hack(crit: bool) -> void:
	var s: int = main._sender()
	var p = main._player(s)
	var jetzt := Time.get_ticks_msec()
	var cd: float = main.tool_cd_fuer(s)
	if not multiplayer.is_server() or ph() != 1 or p == null or main._flat(p.global_position).distance_to(ort_()) > BAU.RU + 5.0 or jetzt - int(last_ms.get(s, -9999)) < cd * 700.0:
		return
	last_ms[s] = jetzt
	if art() == 2 and int(st().k) != 15:
		if jetzt - sagte > 6000:
			sagte = jetzt
			sag_fx.rpc("da", 1)
		return
	hackt[s] = jetzt
	if sperr > 0.0 or zu_bis > 0.0:
		return
	hieb(minf(cd, 1.2) * (1.3 if crit else 1.0))


## Host: so viele Sekunden Arbeit stecken in diesem Hieb
func hieb(sek: float) -> void:
	st()["an"] = float(st().an) + sek / (ARBEIT + JE_FREUND * (helfer() - 1))
	if float(st().an) >= 1.0:
		_faellt()
	elif Time.get_ticks_msec() - netz_ms > 150:
		netz_ms = Time.get_ticks_msec()
		hieb_fx.rpc(float(st().an))


@rpc("authority", "call_local", "unreliable_ordered")
func hieb_fx(an: float) -> void:
	if ph() != 1:
		return
	st()["an"] = an
	if fig == null:
		return
	fig.hieb_t = 0.0
	if art() == 3:
		main.play_sfx("scheppern" if an < 0.62 else "slap", w(Vector3(0, 2, -1.5)), -9.0, randf_range(1.2, 1.5))
		_platten(false)


func _faellt() -> void:
	var leute: int = helfer()
	st()["ph"] = 2
	st()["an"] = 1.0
	st()["n"] = int(st().get("n", 0)) + 1
	st()["tag"] = tag()
	st()["alter"] = 0.0
	st()["d"] = {"h": [], "s": -1, "f": 0}
	fall_fx.rpc(st())
	if prueft:
		return
	var z: int = int(st().zone)
	in_sek(BAU.FALL_S + 1.6, func():
		if ph() != 2:
			return
		for i in 6 + 3 * leute:   # weniger, als man in der Zeit an Bäumen verdient hätte
			main._server_spawn_drop(w(Vector3(randf_range(1.0, 7.5), 0, -randf_range(2.6, 3.8))), "holz", main.zone_value(z), z)
		main._send_team(0, main.tr("%s liegt! Heraus fiel %s. Bis morgen könnt ihr auf ihm herumlaufen.") % [main.tr(NAMEN[art()]), main.tr(DING[art()])]))


# ---------------------------------------------------------------- [E]

func target(p: Vector3) -> Array:
	if fig == null or main._flat(p).distance_to(ort_()) > 16.0:
		return []
	if ph() == 1:
		if art() == 2 and int(st().k) != 15:
			var best := -1
			var ab_ := 3.0
			for i in 4:
				var o := w(_vor_tuer(i, 0.3))
				var d: float = main._flat(p).distance_to(main._flat(o))
				if not int(st().k) & (1 << i) and d < ab_ and fk.schaut(o + Vector3(0, 1.0, 0), 3.0, 0.6):
					ab_ = d
					best = i
			return ["tuer", best] if best >= 0 else []
		if zu and fk.schaut(w(Vector3(0, 1.4, -1.6)), 4.6, 0.5):
			return ["zu"]
		if fig.hieb_t > 5.0 and fk.schaut(w(Vector3(0, 1.6, -1.6)), 4.0, 0.75):
			return ["frag"]
		return []
	if ph() == 2 and fig.liegt:
		var t: Array = dorf.target(p)
		if not t.is_empty():
			return t
		if gross and fk.schaut(w(GROSS_ORT) + Vector3(0, 1.0, 0), 3.8, 0.7):
			return ["ding"]
	return []


func prompt(t: Array) -> String:
	match t[0]:
		"tuer": return "[E] Klingeln"
		"zu": return "[E] " + main.tr(SAGT[art()].tu)
		"frag": return "[E] Ansprechen"
		"ding": return "[E] " + main.tr(["Einen Schluck nehmen", "Den Teddy drücken", "Das Handtuch reichen", "In den Helm rufen"][art()])
	return dorf.prompt(t)


func use(t: Array) -> void:
	match t[0]:
		"tuer": req_klingeln.rpc_id(1, t[1])
		"zu": req_auf.rpc_id(1)
		"frag": req_frag.rpc_id(1)
		"ding": req_ding.rpc_id(1)
		_: dorf.use(t)


func _vor_tuer(i: int, ab_: float) -> Vector3:
	return Vector3(sin(BAU.TUER[i]), 0, -cos(BAU.TUER[i])) * (BAU.RU + ab_)


@rpc("any_peer", "call_local", "reliable")
func req_klingeln(i: int) -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or ph() != 1 or art() != 2 or i < 0 or i > 3 or int(st().k) & (1 << i) or not darf(s, w(_vor_tuer(i, 0.3)), 5.0, 500):
		return
	klopf[i] = int(klopf.get(i, 0)) + 1
	var auf_: bool = klopf[i] >= TUEREN[i].size()
	if auf_:
		st()["k"] = int(st().k) | (1 << i)
	tuer_fx.rpc(i, klopf[i] - 1, int(st().k))


@rpc("any_peer", "call_local", "reliable")
func req_auf() -> void:
	var s: int = main._sender()
	if ph() != 1 or zu_bis <= 0.0 or not darf(s, ort_(), 7.0):
		return
	zu_bis = 0.0
	hackt[s] = Time.get_ticks_msec()
	hieb(3.0)
	if ph() == 1:
		zu_fx.rpc(false, s)


@rpc("any_peer", "call_local", "reliable")
func req_frag() -> void:
	if ph() == 1 and darf(main._sender(), ort_(), 7.0, 1500):
		sag_fx.rpc("frag", randi() % 2)


@rpc("any_peer", "call_local", "reliable")
func req_ding() -> void:
	var s: int = main._sender()
	if ph() != 2 or not darf(s, w(GROSS_ORT), 6.0, 900):
		return
	ding_fx.rpc(s)
	fk.buff(s, ["speed", "hopser", "speed", "power"][art()], 90.0)
	lohn(s, "riese217", 1, 8.0, ["honig", "ente", "goldpilz", "karte"][art()], 1, ["Der Kaffee ist stark. Du läufst schneller!", "So weich! Du hüpfst höher!", "Zum Dank bist du blitzsauber und schnell!", "Der Helm macht dich mutig. Du haust stärker zu!"][art()])


# ---------------------------------------------------------------- Alle: was man sieht und hört

const GROSS_ORT := Vector3(9.4, 0, -2.75)

func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or main.local_player == null:
		return
	uhr += delta
	if multiplayer.is_server():
		_host(delta)
	takt -= delta
	if takt <= 0.0:
		takt = 0.5
		_abgleich()
	if fig == null or headless:
		return
	bl_t -= delta
	bl.visible = bl_t > 0.0
	streich_t += delta
	var ab_ := ich_ab(ort_())
	if ab_ > 48.0:
		return
	var lp: Node3D = main.local_player
	if fig.fall_t >= 0.0 and not fig.liegt:
		var war: float = fig.fall_t
		fig.faellt(delta)
		if war < BAU.FALL_S and fig.fall_t >= BAU.FALL_S:
			_aufschlag()
	fig.zu = zu
	fig.ruhig = 0.0 if zu else 1.0
	fig.bewegen(delta, node.to_local(lp.global_position + Vector3(0, 1.5, 0)))
	dorf.nah(delta)
	spruch -= delta
	if spruch < 0.0 and bl_t <= 0.0 and ab_ < 17.0:
		spruch = randf_range(9.0, 16.0)
		if fig.liegt:
			_sagen("liegt", randi())
		elif fig.fall_t < 0.0:
			if art() == 2 and int(st().k) == 15 and randf() < 0.4:
				_leute_sagen(randi() % 4, WARTET.pick_random())
			else:
				_sagen("hieb" if fig.hieb_t < 5.0 else "da", randi())


## Bauen, wenn man in die Nähe kommt, abbauen, wenn er weg ist
func _abgleich() -> void:
	var da: bool = ph() > 0
	node.visible = da
	wild = int(st().get("zone", 0)) if da else 0
	var soll: bool = da and ich_ab(ort_()) < 120.0
	var nr_ := int(st().get("n", 0)) * 10 + art() + (int(st().get("zone", 0)) * 1000)
	if ph() == 2:
		nr_ -= 10                 # n zählt beim Umfallen weiter, es ist aber derselbe
	if fig and (not soll or bild_nr != nr_):
		_abbau()
	if not soll or fig:
		return
	node.position = ort_()
	node.rotation.y = float(st().get("ry", 0.0))
	titel = NAMEN[art()]
	bild_nr = nr_
	fig = BAU.new()
	node.add_child(fig)
	fig.bauen(main, art())
	bl = fk.blase(node, 0.0)
	bl.position = Vector3(2.9, 3.9, -2.0)   # neben ihm: oben in der Mitte steht seine Lebensleiste
	bl.set_meta("gesicht", [fig, Vector3(0, BAU.GES, -1.4), 1.5])
	bl.set_meta("stimme", [["opa", 0.8], ["hektisch", 0.75], ["brummig", 0.8], ["tief", 0.85]][art()])
	bl2 = fk.blase(node, 1.6)
	zu = false
	if ph() == 2:
		fig.liegen()
		_liegt_bereit()
	else:
		_koerper_steht()
		_platten(true)
		for i in 4:
			if art() == 2 and int(st().k) & (1 << i):
				_ausgezogen(i, true)
	if not headless and ich_ab(ort_()) < 60.0 and ph() == 1 and float(st().an) <= 0.0:
		plopp(fig, 1.0, 1.4)


func _abbau() -> void:
	dorf.abbau()
	for n in [fig, koerper, gross, bl, bl2]:
		if n != null and is_instance_valid(n):
			n.queue_free()
	fig = null
	koerper = null
	gross = null
	bl = null
	bl2 = null
	bild_nr = -1


func _koerper_steht() -> void:
	koerper = StaticBody3D.new()
	koerper.set_meta("riese_id", 0)
	var cs := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = BAU.RU + 0.1
	cy.height = 8.0
	cs.shape = cy
	cs.position.y = 4.0
	koerper.add_child(cs)
	node.add_child(koerper)


## Er liegt: Stamm und Moosweg tragen, eine Rampe führt an den Wurzeln hinauf, daneben das große Ding
func _liegt_bereit() -> void:
	if koerper:
		koerper.queue_free()
	koerper = StaticBody3D.new()
	node.add_child(koerper)
	var xf: Transform3D = Transform3D(Basis(Vector3.BACK, -(PI / 2 + BAU.neig())), Vector3(0, BAU.lage_y(), 0))
	var schief := Basis(Vector3.BACK, -BAU.neig())     # die Achse der Wölbung läuft auf der -X-Seite schräg
	for k in BAU.kisten():
		_form(koerper, _box(k[0]), xf * Transform3D(schief, k[1]))
	var cy := CylinderShape3D.new()
	cy.radius = 1.27
	cy.height = BAU.H - 1.0
	_form(koerper, cy, xf * Transform3D(Basis(), Vector3(0, BAU.H / 2 + 0.5, 0)))
	var rand: Vector3 = xf * Vector3(-(BAU.r(BAU.DECK[0]) + 0.14), BAU.DECK[0], 0)
	var oben := Vector3(-0.5, rand.y, 0)      # erst hinter den Wurzeln geht es hinunter, davor liegt ein Brett
	_form(koerper, _box(Vector3(rand.x + 0.7, 0.2, 1.7)), Transform3D(Basis(), Vector3((rand.x + 0.1) / 2 - 0.2, rand.y - 0.1, 0)))
	var unten := Vector3(oben.x - oben.y / tan(deg_to_rad(36.0)), 0, 0)
	var lang := oben.distance_to(unten)
	var ra := Transform3D(Basis(Vector3.BACK, atan2(oben.y, oben.x - unten.x)), (oben + unten) / 2)
	_form(koerper, _box(Vector3(lang + 0.3, 0.2, 1.7)), ra.translated_local(Vector3(0, -0.1, 0)))
	if not headless and fig.get_node_or_null("Rampe") == null:
		var n := BAU.BK.new(4)
		n.kiste(Vector3(0, -0.12, 0), Vector3(lang + 0.3, 0.16, 1.7), BAU.BK.f("b9824a"))
		for i in 11:
			n.kiste(Vector3(-lang / 2 + (i + 0.5) * lang / 11.0, 0.0, 0), Vector3(0.12, 0.09, 1.7), BAU.BK.f("8a5a30"))
		for s in [-1.0, 1.0]:
			n.kiste(Vector3(0, -0.02, s * 0.86), Vector3(lang + 0.3, 0.2, 0.1), BAU.BK.f("8a5a30"))
			n.rohr([Vector3(lang * 0.2, -0.1, s * 0.6), ra.affine_inverse() * (ra * Vector3(lang * 0.2, -0.1, s * 0.6) * Vector3(1, 0, 1))], [0.1, 0.12], 6, BAU.BK.f("7a4e2a"))
		var mi := MeshInstance3D.new()
		mi.name = "Rampe"
		mi.mesh = n.mesh("riesenrampe", main.zonen.blick_stoff)
		mi.transform = ra
		n = BAU.BK.new(5)
		for i in 6:
			n.kiste(Vector3(-0.42 + i * (rand.x + 0.5) / 6.0, rand.y - 0.06, 0), Vector3((rand.x + 0.5) / 6.0 - 0.03, 0.12, 1.75), BAU.BK.f("b9824a" if i % 2 else "a87440"))
		var brett := MeshInstance3D.new()
		brett.mesh = n.mesh("riesenbrett", main.zonen.blick_stoff)
		brett.visibility_range_end = 110.0
		fig.add_child(brett)
		mi.visibility_range_end = 110.0
		fig.add_child(mi)
	_gross_hin()
	bl.position = Vector3(BAU.GES + 0.4, 3.5, -1.9)


func _form(b: StaticBody3D, s: Shape3D, xf: Transform3D) -> void:
	var cs := CollisionShape3D.new()
	cs.shape = s
	cs.transform = xf
	b.add_child(cs)


func _box(g: Vector3) -> BoxShape3D:
	var b := BoxShape3D.new()
	b.size = g
	return b


func _gross_hin() -> void:
	if gross:
		return
	gross = Node3D.new()
	node.add_child(gross)
	gross.position = GROSS_ORT
	gross.rotation.y = 0.35
	var mi := MeshInstance3D.new()
	mi.mesh = fig.gross()
	mi.scale = Vector3.ONE * GROESSE[art()]
	mi.position.y = -0.55 if art() == 3 else 0.0
	mi.visibility_range_end = 110.0
	gross.add_child(mi)
	_form(koerper, _box(Vector3(2.0, 1.5, 1.7)), Transform3D(Basis(Vector3.UP, 0.35), GROSS_ORT + Vector3(0, 0.75, 0)))


## Ritter: bei jedem Zehntel löst sich eine Platte. still = schon vorher ab
func _platten(still: bool) -> void:
	if fig == null or art() != 3:
		return
	for i in 6:
		var p: Node3D = fig.platten[i]
		if p == null or not is_instance_valid(p) or p.has_meta("ab") or float(st().an) < 0.1 * (i + 1):
			continue
		p.set_meta("ab", true)
		if still or headless:
			p.visible = false
			continue
		var s := -1.0 if i % 2 else 1.0
		var tw := p.create_tween().set_parallel()
		tw.tween_property(p, "position", Vector3(s * 2.6, -1.2 - i * 0.25, -0.8 + 0.5 * (i / 2)), 0.9).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tw.tween_property(p, "rotation", Vector3(0.3, s * 0.4, -s * 1.3), 0.9).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tw.chain().tween_interval(2.5)
		tw.chain().tween_property(p, "scale", Vector3.ONE * 0.01, 0.4)
		tw.chain().tween_callback(p.hide)
		var o := w(Vector3(s * 2.0, 2.0, -0.8))
		main.play_sfx("scheppern", o, 2.0, 0.8 + 0.06 * i)
		main.chips(o, Color(0.8, 0.86, 0.92), 18)
		main._shake_near(o, 0.12, 14.0)
		if i == 5:
			_sagen("hieb", 5)
			main.float_text(w(Vector3(0, 5.0, -2.5)), tr("Rote Herzchen!"), Color(1, 0.4, 0.5), 70)


func _sagen(was: String, i: int) -> void:
	if headless or bl == null:
		return
	var l: Array = SAGT[art()][was]
	var s: String = l[posmod(i, l.size())]
	if s == letzter and l.size() > 1:
		s = l[posmod(i + 1, l.size())]
	_text(s, 4.2)


func _text(s: String, sek: float) -> void:
	if headless or bl == null:
		return
	letzter = s
	bl.text = tr(s)
	bl_t = sek
	bl.visible = true
	fig.red = minf(sek, 0.6 + s.length() * 0.05)


@rpc("authority", "call_local", "reliable")
func sag_fx(was: String, i: int) -> void:
	if fig:
		_sagen(was, i)


@rpc("authority", "call_local", "reliable")
func zu_fx(an: bool, wer: int) -> void:
	zu = an
	if fig == null or headless:
		return
	_sagen("zu" if an else "frei", 0)
	if ich_ab(ort_()) < 14.0 and an:
		main.notify_local(SAGT[art()].hin)
	main.play_sfx("st_ohh" if an else "st_kicher", w(Vector3(0, 5, -1.5)), 0.0, 0.8)
	if not an and wer != 0:
		main.chips(w(Vector3(0, 3.5, -2.0)), Color(1, 0.6, 0.75), 16)
		fig.hieb_t = 0.0


@rpc("authority", "call_local", "reliable")
func streich_fx(was: String, wer: int, zufall: int) -> void:
	streich_t = 0.0
	if fig == null or fig.fall_t >= 0.0:
		return
	var p = main._player(wer)
	fig.streich = was
	fig.streich_t = 0.0
	fig.opfer = node.to_local(p.global_position) if p else Vector3(0, 0, -3)
	if headless:
		return
	_text(OBEN[was][zufall % OBEN[was].size()], 2.6)
	var lp: Node3D = main.local_player
	var o := w(Vector3(0, 4.5, -1.6))
	match was:
		"schnipp":
			in_sek(0.8, func():
				if p == null or not is_instance_valid(p) or p.global_position.distance_to(ort_()) > 10.0:
					return
				main.play_sfx("st_patsch", p.global_position, 1.0, 1.1)
				main.play_sfx("huiii", p.global_position, -6.0, 1.2)
				main.chips(p.global_position + Vector3(0, 1.2, 0), Color(1, 0.95, 0.7), 12)
				if p == lp:
					_stups(9.5, 6.5))
		"niest":
			main.play_sfx("st_gaehn", o, 0.0, 1.3)
			in_sek(0.95, func():
				main.play_sfx("pusten", o, 5.0, 0.7)
				main.hg.laub(w(Vector3(0, 5.0, -2.5)), Color(0.75, 0.9, 0.5), 2.2)
				if ich_ab(ort_()) < 9.0:
					_stups(8.0, 4.0))
		"regnet":
			main.play_sfx("schnatter", o, -2.0, 0.8)
			for k in 7:
				_wurf(k, zufall)
		"stampft":
			for k in 4:
				in_sek(0.6 * (k + 1), func():
					main.play_sfx("plumps", ort_(), 3.0, 0.7)
					main._shake_near(ort_(), 0.25, 18.0)
					main.chips(w(Vector3(1.8 * (1 if k % 2 else -1), 0.3, -1.4)), Color(0.6, 0.48, 0.32), 10)
					if ich_ab(ort_()) < 11.0 and lp.is_on_floor():
						lp.velocity.y = 5.5)


## Mich sanft wegschieben
func _stups(weit: float, hoch: float) -> void:
	var lp: Node3D = main.local_player
	var d: Vector3 = main._flat(lp.global_position) - ort_()
	d = d.normalized() if d.length() > 0.1 else Vector3.FORWARD
	lp.push = d * weit
	lp.velocity.y = hoch
	main.play_sfx("boing", null, -8.0, 1.2)


## Er schüttelt Kram aus der Krone: alles prallt lustig ab
func _wurf(k: int, zufall: int) -> void:
	var n := BAU.BK.new(k)
	match (k + zufall) % 4:
		0:
			n.kugel(Vector3.ZERO, 0.17, BAU.BK.f("7a4e2a"), 7, 5)
		1:   # Ente
			n.kugel(Vector3.ZERO, 0.16, BAU.BK.f("ffd83a"), 7, 5, Vector3(0.9, 0.8, 1.2))
			n.kugel(Vector3(0, 0.17, -0.12), 0.1, BAU.BK.f("ffd83a"), 6, 4)
			n.kiste(Vector3(0, 0.16, -0.24), Vector3(0.08, 0.04, 0.09), BAU.BK.f("ff8a2a"))
		2:   # Socke
			n.rohr([Vector3(0, 0.2, 0), Vector3(0, 0, 0), Vector3(0, -0.06, -0.2)], [0.08, 0.08, 0.05], 6, [BAU.BK.f("e84a5a"), BAU.BK.f("fff4e0")])
		3:   # Kissen
			n.kugel(Vector3.ZERO, 0.24, BAU.BK.f("8ac0f0"), 7, 5, Vector3(1.2, 0.5, 0.9))
	var mi := MeshInstance3D.new()
	mi.mesh = n.mesh("riesenkram", main.zonen.blick_stoff)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	main.add_child(mi)
	var a := (k + 0.5) / 7.0 * TAU + zufall
	var ziel := w(Vector3(cos(a) * randf_range(2.4, 4.4), 0.15, sin(a) * randf_range(2.4, 4.2)))
	var von := w(Vector3(cos(a) * 1.8, 9.5, sin(a) * 1.8))
	mi.global_position = von
	mi.visible = false
	var tw := mi.create_tween()
	tw.tween_interval(0.7 + k * 0.17)
	tw.tween_callback(mi.show)
	tw.tween_property(mi, "global_position", ziel, 0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(mi, "rotation", Vector3(5, 3, 2), 0.85)
	tw.tween_callback(func():
		main.play_sfx("plumps", ziel, -8.0, randf_range(1.3, 1.7))
		var lp: Node3D = main.local_player
		if main._flat(lp.global_position).distance_to(main._flat(ziel)) < 1.1:
			main.float_text(ziel + Vector3(0, 0.6, 0), tr("Plonk!"), Color(1, 0.9, 0.5), 60)
			lp.shake(0.2))
	tw.tween_property(mi, "global_position:y", 1.1, 0.2).set_ease(Tween.EASE_OUT)
	tw.tween_property(mi, "global_position:y", 0.15, 0.2).set_ease(Tween.EASE_IN)
	tw.tween_interval(2.0)
	tw.tween_property(mi, "scale", Vector3.ONE * 0.01, 0.3)
	tw.tween_callback(mi.queue_free)


@rpc("authority", "call_local", "reliable")
func tuer_fx(i: int, n: int, k: int) -> void:
	st()["k"] = k
	if fig == null or headless:
		return
	var o := w(_vor_tuer(i, 0.3))
	main.play_sfx("klingel", o, 0.0, 0.8 + 0.12 * i)
	var auf_: bool = n >= TUEREN[i].size() - 1
	bl2.position = _vor_tuer(i, 1.0) + Vector3(0, 2.2, 0)
	bl2.set_meta("stimme", [["hell", 1.2], ["brummig", 1.4], ["oma", 1.2], ["hektisch", 1.3]][i])
	_zweite(TUEREN[i][mini(n, TUEREN[i].size() - 1)], 4.0)
	if auf_:
		_ausgezogen(i, false)
		if k == 15:
			in_sek(3.0, func():
				if fig:
					_text("Alle draußen? Dann los. Aber nicht am Klavier kratzen!", 4.5)
					main.confetti_at(w(Vector3(0, 4, -2))))


func _zweite(s: String, sek: float) -> void:
	bl2.text = tr(s)
	bl2.visible = true
	var b := bl2
	in_sek(sek, func():
		if is_instance_valid(b) and b.text == tr(s):
			b.visible = false)


func _leute_sagen(i: int, s: String) -> void:
	bl2.position = _wartet(i) + Vector3(0, 1.6, 0)
	bl2.set_meta("stimme", [["hell", 1.2], ["brummig", 1.4], ["oma", 1.2], ["hektisch", 1.3]][i])
	_zweite(s, 4.0)


## Hier stehen die Bewohner mit ihren Koffern und schauen zu
func _wartet(i: int) -> Vector3:
	return Vector3(-3.4 + i * 0.75, 0, -4.6 - 0.3 * (i % 2))


func _ausgezogen(i: int, still: bool) -> void:
	(fig.klingel[i] as Node3D).visible = false
	var l: Node3D = fig.leute[i]
	l.visible = true
	if still or headless:
		l.position = _wartet(i)
		return
	fig.tueren[i].set_meta("auf", true)
	main.play_sfx("tuer", w(_vor_tuer(i, 0.3)), -2.0, 1.2)
	l.position = _vor_tuer(i, 0.1)
	var tw := l.create_tween()
	tw.tween_property(l, "position", _vor_tuer(i, 1.0), 0.7)
	tw.tween_interval(1.6)
	tw.tween_property(l, "position", _wartet(i), 1.8)
	in_sek(3.0, func():
		if fig and i < fig.tueren.size():
			fig.tueren[i].set_meta("auf", false)
			main.play_sfx("tuer", w(_vor_tuer(i, 0.3)), -4.0, 0.9))


@rpc("authority", "call_local", "reliable")
func fall_fx(d: Dictionary) -> void:
	main.prog["riesen217"] = d
	zu = false
	if fig == null:
		return
	if headless:
		fig.liegen()
		_liegt_bereit()
		return
	fig.fall_t = 0.0
	_sagen("fall", 0)
	main.play_sfx("hk_krach", w(Vector3(0, 1, 0)), 2.0, 0.7)
	main.play_sfx("st_ohh", w(Vector3(0, 5, -1)), 2.0, 0.7)
	for l in fig.leute:
		if l.visible:
			main.chips(l.global_position + Vector3(0, 0.8, 0), Color(1, 0.9, 0.5), 5)
	if fig.helm:   # der Helm fliegt hoch und landet als großes Ding
		var h: Node3D = fig.helm
		var tw := h.create_tween()
		tw.tween_interval(BAU.FALL_S * 0.6)
		tw.tween_callback(h.hide)


func _aufschlag() -> void:
	main.play_sfx("hk_rumms", w(Vector3(5, 0, 0)), 6.0, 0.7)
	main.play_sfx("donner", w(Vector3(5, 0, 0)), -4.0, 0.8)
	main._shake_near(w(Vector3(5, 0, 0)), 0.9, 40.0)
	var c: Color = BAU.BK.f(BAU.LAUB[art()][0]).linear_to_srgb()
	for x in [3.0, 6.0, 9.0, 11.0]:
		main.chips(w(Vector3(x, 0.4, -1.6)), Color(0.62, 0.5, 0.34), 14)
		main.hg.laub(w(Vector3(x, 1.5, 0)), c, 2.4)
	main.confetti_at(w(Vector3(6, 3.5, -1)))
	var lp: Node3D = main.local_player
	var q: Vector3 = node.to_local(lp.global_position)
	if q.x > -0.5 and q.x < 12.0 and absf(q.z) < 2.1 and q.y < 3.2:   # keiner wird plattgedrückt: er wirft dich obendrauf
		lp.global_position = node.to_global(Vector3(clampf(q.x, 2.0, 10.0), 4.2, 0))
		lp.velocity.y = 6.0
		main.notify_local("Hopp! Der Riese hat dich obendrauf geworfen.")
		main.play_sfx("huiii", null, -4.0)
	fig.liegen()
	_liegt_bereit()
	# das große Ding springt aus der Krone
	var ziel := gross.position
	var g: Node3D = gross      # wer jetzt weggeht, baut "gross" ab, während es noch fliegt
	g.position = Vector3(10.0, 2.0, 0)
	var tw := gross.create_tween()
	tw.tween_method(func(t: float): g.position = Vector3(10.0, 2.0, 0).lerp(ziel, t) + Vector3(0, sin(t * PI) * 4.0, 0), 0.0, 1.0, 1.1)
	tw.parallel().tween_property(gross, "rotation:y", 0.35 + TAU * 2.0, 1.1)
	tw.tween_callback(func():
		main.play_sfx(["klingel", "st_kicher", "quiek", "scheppern"][art()], w(ziel), 2.0, 0.7)
		main.play_sfx("plumps", w(ziel), 3.0, 0.7)
		main.chips(w(ziel) + Vector3(0, 0.4, 0), FARBE[art()], 24)
		main._shake_near(w(ziel), 0.3, 20.0))
	in_sek(2.2, func():
		if ich_ab(ort_()) < 45.0:
			main.show_banner(tr("%s LIEGT!") % tr(NAMEN[art()]).to_upper(), "Lauf auf ihm herum! Hier zieht bald jemand ein."))


@rpc("authority", "call_local", "reliable")
func ding_fx(s: int) -> void:
	if gross == null or headless:
		return
	var o := w(GROSS_ORT)
	var tw := gross.create_tween()
	tw.tween_property(gross, "scale", Vector3(1.18, 0.75, 1.18), 0.12)
	tw.tween_property(gross, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	main.chips(o + Vector3(0, 1.8, 0), FARBE[art()], 14)
	var p = main._player(s)
	match art():
		0:
			main.play_sfx("schluck", o, 0.0, 0.7)
			main.float_text(o + Vector3(0, 2.6, 0), tr("Schlürf!"), Color(0.9, 0.75, 0.55), 64)
		1:
			main.play_sfx("quiek", o, 0.0, 0.8)
			main.float_text(o + Vector3(0, 3.2, 0), tr("Quietsch!"), Color(1, 0.7, 0.8), 64)
			if p == main.local_player:
				_hopp(o)
		2:
			main.play_sfx("quiek", o, 0.0, 1.4)
			main.float_text(o + Vector3(0, 2.6, 0), tr(["Besetzt! Ach, ein Handtuch? Danke!", "Augen zu! ALLE!", "Das Wasser ist schon kalt. Danke auch."].pick_random()), Color(0.7, 0.92, 1.0), 52)
		3:
			main.play_sfx("huhu", o, 2.0, 0.6)
			in_sek(0.7, func(): main.play_sfx("huhu", o, -5.0, 0.55))
			in_sek(1.4, func(): main.play_sfx("huhu", o, -11.0, 0.5))
			main.float_text(o + Vector3(0, 2.8, 0), tr("HALLO ... allo ... lo ..."), Color(0.85, 0.92, 1.0), 60)


func _hopp(o: Vector3) -> void:
	var lp: Node3D = main.local_player
	lp.push = (main._flat(lp.global_position) - main._flat(o)).normalized() * 5.0
	lp.velocity.y = 8.0


## Der Tag ist um: er schnarcht noch einmal und versinkt
@rpc("authority", "call_local", "reliable")
func weg_fx() -> void:
	if fig == null or headless:
		return
	var alt: Node3D = Node3D.new()   # das Bild gleitet noch weg, der Rest ist sofort frei
	main.add_child(alt)
	alt.global_transform = node.global_transform
	fig.reparent(alt)
	if gross:
		gross.reparent(alt)
	dorf.auszug(alt)
	fig = null
	gross = null
	_abbau()
	main.play_sfx("sz_schnarch", ort_(), 2.0, 0.7)
	for x in [0.0, 4.0, 8.0]:
		main.chips(w(Vector3(x, 0.4, -1.4)), Color(0.5, 0.75, 0.35), 14)
	var tw := alt.create_tween()
	tw.tween_interval(2.5)
	tw.tween_property(alt, "position:y", -4.0, 4.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(alt.queue_free)


# ---------------------------------------------------------------- Prüfen

## Host, für Prüfung und Bilder: sofort Riese a in Zone z hinstellen
func probe(a: int, z: int) -> bool:
	return kommen(z, a)


## Bild-Zustand: er liegt schon, mit so vielen Häusern
func probe_liegt(haeuser: Array, streit := -1, fest := 0) -> void:
	st()["ph"] = 2
	st()["an"] = 1.0
	st()["n"] = int(st().n) + 1
	st()["tag"] = tag()
	st()["alter"] = 60.0
	st()["d"] = {"h": haeuser, "s": streit, "f": fest}
	dorf.warte = 999.0
	_abbau()
	_abgleich()


func selbsttest() -> Array:
	var f := []
	var lp: Node3D = main.local_player
	var alt := [main.prog.get("riesen217", {}).duplicate(true), main.money, main.inv.duplicate(true), lp.global_position, main.unlocked_zone, main.prog.get("tag_limit", {}).duplicate(true), main.buffs.get(1, {}).duplicate(), main.prog.get("fk_platz", {}).duplicate(true), main.drops.keys()]
	var weg := PackedInt32Array()
	var t0 := Time.get_ticks_msec()
	prueft = true
	main.prog["riesen217"] = {}
	var fehlt := []
	for z in range(1, main.MAX_ZONE + 1):   # in jeder Zone gibt es Platz, abseits vom Weg und ohne etwas Gebautes
		var pf := platz_suchen(z)
		if pf.is_empty():
			fehlt.append(z)
			continue
		for e in [Vector3(-3.0, 0, 0), Vector3(12.0, 0, 0), Vector3(9.4, 0, -4.0), Vector3(4.6, 0, 1.6)]:
			if main._on_trail(pf.p + Basis(Vector3.UP, pf.ry) * e, 1.6):
				f.append("riesen217 Zone %d liegt auf dem Weg" % z)
	print("RIESEN217 ohne Platz: ", fehlt, ", Suche je Zone %d ms" % ((Time.get_ticks_msec() - t0) / main.MAX_ZONE))
	if fehlt.size() > 3 or 1 in fehlt or 2 in fehlt or 3 in fehlt:
		f.append("riesen217 kein Platz in Zonen %s" % [fehlt])
	main.unlocked_zone = maxi(3, alt[4])
	for a in 4:
		if not probe(a, 1 + a % 3):
			f.append("riesen217 %d kommt nicht" % a)
			continue
		weg.append_array(baeume)
		lp.global_position = w(Vector3(0, 0.2, -3.6))
		_abgleich()
		if fig == null or koerper == null or info(0).is_empty():
			f.append("riesen217 %d nicht gebaut" % a)
			continue
		if a == 2:
			last_ms.clear()
			req_hack(false)
			if float(st().an) > 0.0:
				f.append("riesen217 hackt ohne Klingeln")
			for i in 4:
				lp.global_position = w(_vor_tuer(i, 1.2)) + Vector3(0, 0.2, 0)
				for k in TUEREN[i].size():
					ms.clear()
					req_klingeln(i)
			if int(st().k) != 15:
				f.append("riesen217 Klingeln %d" % int(st().k))
		streich_in = 99999.0
		var schlaege := 0
		while ph() == 1 and schlaege < 3000:
			schlaege += 1
			last_ms.clear()
			sperr = 0.0
			zu_bis = 0.0
			req_hack(false)
			_platten(true)
		var sek: float = schlaege * minf(main.tool_cd_fuer(1), 1.2)
		if ph() != 2 or absf(sek - ARBEIT) > 3.0:
			f.append("riesen217 %d fällt nach %.0f s Arbeit" % [a, sek])
		if fig == null or not headless:
			continue
		if koerper == null or gross == null:
			f.append("riesen217 %d liegt nicht" % a)
		for i in 6:   # Häuser: vier geschlichtet, zwei nicht
			dorf.d()["s"] = i
			lp.global_position = w(dorf.ort(dorf.PLAETZE[i][0], 0.0)) + Vector3(0, 0.2, 0)
			ms.clear()
			if i < 4:
				dorf.req_dorf(i)
			else:
				dorf._haus(2, 0)
			dorf.nah(0.1)
		if dorf.h() != [1, 1, 1, 1, 2, 2] or dorf.haeuser.size() != 6:
			f.append("riesen217 Dorf %s" % [dorf.h()])
		dorf.d()["f"] = 1
		dorf.nah(0.1)
		ms.clear()
		lp.global_position = w(GROSS_ORT + Vector3(0, 0.2, -2.0))
		req_ding()
		aufraeumen()
		if ph() != 0 or fig != null or koerper != null or main.prog.fk_platz.has("WanderRiese"):
			f.append("riesen217 %d räumt nicht auf" % a)
	# zu viert dauert es länger, aber nicht viermal so lang für jeden
	hackt = {}
	var vier: float = (ARBEIT + JE_FREUND * 3) / 4.0
	print("RIESEN217 reine Hackzeit: allein %.0f s, zu zweit %.0f s, zu viert %.0f s" % [ARBEIT, (ARBEIT + JE_FREUND) / 2.0, vier])
	main.prog["riesen217"] = alt[0]
	main.money = alt[1]
	main.inv = alt[2]
	lp.global_position = alt[3]
	main.unlocked_zone = alt[4]
	main.prog["tag_limit"] = alt[5]
	main.buffs[1] = alt[6]
	main.prog["fk_platz"] = alt[7]
	for i in main.drops.keys():
		if not i in alt[8]:
			main.remove_drop(i)
	for i in weg:
		main.regrow(i)
	naechst = ERST_S
	prueft = false
	_abgleich()
	return f


func posen() -> void:
	var hin := func(a: int, z: int) -> void:
		main.unlocked_zone = maxi(4, main.unlocked_zone)
		main.day_time = 0.45
		main.draussen.klima.force = "trocken"
		if ph() == 0 or art() != a or ph() == 2:
			st()["ph"] = 0
			_abbau()
			probe(a, z)
		main._pose(w(Vector3(3.2, 0.2, -8.5)), w(Vector3(0, 4.6, 0)), 0.18)
		await get_tree().create_timer(1.5).timeout
		_abgleich()
		streich_in = 9999.0
	for a in 4:
		main.shot_posen.append(["riese%d" % a, func():
			await hin.call(a, 1 + a)
			await get_tree().create_timer(1.6).timeout
			if a == 2:
				for i in 4:
					tuer_fx(i, 2, 15 if i == 3 else (1 << (i + 1)) - 1)
				await get_tree().create_timer(5.5).timeout
			_sagen("hieb", [3, 1, 0, 0][a])
			fig.hieb_t = 0.0
			await get_tree().create_timer(0.3).timeout])
		if a == 3:
			main.shot_posen.append(["riese3_hose", func():
				await hin.call(3, 4)
				st()["an"] = 0.7
				_platten(false)
				fig.helm.hide()
				await get_tree().create_timer(1.4).timeout
				_sagen("hieb", 5)
				await get_tree().create_timer(0.3).timeout])
		if a == 0:
			main.shot_posen.append(["riese0_schnipp", func():
				await hin.call(0, 1)
				streich_fx("schnipp", 1, 1)
				fig.opfer = Vector3(2.6, 0, -4.0)
				await get_tree().create_timer(0.75).timeout])
		main.shot_posen.append(["riese%d_liegt" % a, func():
			await hin.call(a, 1 + a)
			probe_liegt([1, 2, 1, 1] if a % 2 == 0 else [1, 1, 1, 1, 1, 1], 4 if a % 2 == 0 else -1, a % 2)
			main._pose(w(Vector3(-1.5, 0.2, -9.0)), w(Vector3(4.2, 1.4, 0)), 0.0)
			await get_tree().create_timer(2.5).timeout
			_sagen("liegt", 0)
			await get_tree().create_timer(0.4).timeout])
		if a == 1 or a == 2:
			main.shot_posen.append(["riese%d_oben" % a, func():
				var o: Vector3 = w(dorf.ort(2.0, -0.1))
				main._pose(o + Vector3(0, 0.1, 0), w(dorf.ort(7.0, 0.0)), -0.12)
				if a == 2:
					dorf.d()["s"] = 4
					dorf._blasen(4, dorf.STREIT[4][1], dorf.STREIT[4][2])
				await get_tree().create_timer(1.0).timeout])
	main.shot_posen.append(["riese_faellt", func():
		await hin.call(1, 2)
		_faellt()
		await get_tree().create_timer(3.6).timeout])
