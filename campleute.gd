extends Node
## Update 159 Leute im Camp:
## - Opa Ewald erzählt abends von allein ein kurzes Stück (drei Sätze). Es stimmt immer: er zeigt auf ein Geheimnis, das ihr noch nicht habt.
## - Jeden Abend sitzt ein anderer Gast auf dem Stamm am Feuer. [E] plaudern, einmal am Abend hat er eine Kleinigkeit dabei.
## - Jeden dritten Tag spaziert der feine Herr von Zapfenstein aus der Stadt ins Camp und stolpert über alles. [E] hilft ihm hoch.
##   Sein Weg hängt nur an der Tageszeit, darum sehen ihn alle Rechner an derselben Stelle.
## - Zettel-Brett am Platz, das einzige Brett im Camp (Update 194): oben eure Zettel (team.gd), unten der Klatsch von gestern. Den schreibt der Host am Morgen.
## - Post: Leute, denen ihr geholfen habt, schreiben Briefe (dorf.req_brief fragt brief()).
## - Habt ihr mit der Band ein ganzes Lied gut gespielt, summen die Leute im Camp es am nächsten Tag vor sich hin.
## Daten: main.prog.summen {Tag als Text: Titel} (gespielt an dem Tag), main.prog.klatsch {tag, alt {Name: Zahlen}, zeilen [..], opa}, main.prog.briefe {Name: [[Absender, Text], ..]}

const LP := preload("res://lagerplan.gd")
const GLB := "campleben159"
const PLATZ := AABB(Vector3(-1.25, 0, -0.5), Vector3(2.5, 2.7, 1.0))
const GAST_BOX := AABB(Vector3(-0.8, 0, -0.75), Vector3(1.6, 1.9, 1.3))
const TAG_S := 720.0
const OPA_SATZ := 6.0
## [Modell, Name, drei Sprüche, Geschenk]
const GAESTE := [
	["GastKlara", "Kapitänin Klara", ["Mein Schiff ist gesunken. Zum Glück direkt am Strand.", "Auf dem Meer gibt es keine Bäume. Schrecklich langweilig!", "Hinter dem Mega-Baum soll man das Meer riechen. Wirklich!"], "fisch"],
	["GastKuno", "Koch Kuno", ["Ich koche alles. Sogar Suppe aus Stiefeln.", "Das Geheimnis ist Salz. Und nicht verraten, was drin ist.", "Euer Fritz isst für drei. Und schläft für sieben."], "melone"],
	["GastGitti", "Bergsteigerin Gitti", ["Oben auf dem Berg ist es schön. Aber der Weg! Der Weg!", "Ich habe einmal drei Tage gejodelt. Keiner kam.", "Klettert mal irgendwo hoch und schaut euch um. Da unten liegt mehr, als ihr denkt."], "kokos"],
	["GastFred", "Forscher Fred", ["Ich zähle Käfer. Gestern waren es 4012. Einer ist weggelaufen.", "Alte Bäume erzählen viel. Man muss nur lange still sein.", "Habt ihr die Bilder auf den Felsen gesehen? Die sind uralt!"], "pilz"],
	["GastOma", "Oma Frieda", ["Früher haben wir Bäume mit bloßen Händen gefällt. Na ja, Büsche.", "Ewald? Den kenne ich, da hatte er noch Haare.", "Zieht euch warm an. Und esst was!"], "banane"],
]
const HERR_VON := 0.3
const HERR_BIS := 0.68
const HERR_TEMPO := 1.5
const HERR_TAKT := 13.0      # alle so viele Sekunden stolpert er
const HERR_GEH := 8.0
const HERR_WEG := [Vector3(-66, 0, 1.6), Vector3(-15.5, 0, 1.6), Vector3(-15.5, 0, -1.6), Vector3(-66, 0, -1.6)]
const STOLPER := ["Huch! Wer legt denn hier einen Stein hin?", "Uff! Das war Absicht vom Boden!", "Meine Hose! Die war aus Paris!", "Hoppla! Bei uns in der Stadt ist alles flach.", "Autsch! War das eine Wurzel oder ein Tier?", "Nanu! Ich bin über meinen eigenen Stock gestolpert.", "Es ist nichts passiert! Fast nichts!"]
const GEHT := ["Guten Tag! Wo geht es hier zum Fahrstuhl?", "Herrlich, diese Luft! Hatschi!", "Und das macht ihr alles mit der Hand?", "Kann man den Dschungel auch leiser stellen?", "Ich nehme zwei Bäume. Bitte einpacken!"]

const SUMM_TAKT := 38.0      # Sekunden von einem Summen zum nächsten, jeder fängt zu einer anderen Zeit an
const SUMM_LANG := 9000      # so viele Millisekunden vom Anfang des Lieds
const SUMM_WEIT := 16.0

var main: Node
var fk: Node
var node: Node3D = null      # Zettel-Brett
var headless := DisplayServer.get_name() == "headless"
var zettel: Array = []
var zettel_key := ""
var gast_n: Node3D
var gast := {}               # {n, kopf, arm_l, arm_r, blase, i}
var gast_satz := 0
var gast_t := 0.0
var opa_blase: Label3D
var opa_text: Array = []
var opa_ort := Vector3.INF
var opa_t := 0.0
var opa_nacht := -1
var opa_i := -1
var herr := {}
var herr_i := -1
var acc := 0.0
var fenster := "brett"
var brief_jetzt: Array = []
var summ_p: AudioStreamPlayer3D
var summ_titel := ""
var summ_noten: Array = []   # [[ms, Dauer, Ton]]
var summ_i := -1


# ---------------------------------------------------------------- Zeit

func tag() -> int:
	return main.draussen.klima.tage() if main.draussen else 0


## Nummer der Nacht: Abend und der Morgen danach haben dieselbe
func nacht() -> int:
	return tag() + (1 if main.day_time > 0.5 else 0)


func abend() -> bool:
	return main.day_time > 0.72 or main.day_time < 0.2


# ---------------------------------------------------------------- Bauen

func bauen() -> void:
	node = Node3D.new()
	node.name = "ZettelBrett"
	main.add_child(node)
	main.lager_platz(node, PLATZ)
	fk.teil(node, GLB, "KlatschBrett", Vector3.ZERO)
	fk.teil(node, "tafeln", "BrettTitel", Vector3(0, 2.17, -0.13))
	fk.schild(node, "ZETTEL-BRETT", Vector3(0, 2.17, -0.175), 30, Color(0.25, 0.14, 0.05))
	fk.kollision(node, [[Vector3(2.2, 2.3, 0.25), Vector3(0, 1.15, 0)]])
	for i in 6:
		var x: float = [-0.62, 0.0, 0.62][i % 3]
		var l: Label3D = fk.schild(node, "", Vector3(-x, 1.6 if i < 3 else 1.03, -0.075), 15, Color(0.25, 0.14, 0.05))
		l.width = 105
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.visibility_range_end = 14.0
		zettel.append(l)
	gast_n = Node3D.new()
	gast_n.name = "GastPlatz"
	main.add_child(gast_n)
	main.lager_platz(gast_n, GAST_BOX)
	fk.teil(gast_n, GLB, "GastStamm", Vector3(0, 0, 0.12))
	fk.kollision(gast_n, [[Vector3(1.5, 0.5, 0.5), Vector3(0, 0.25, 0.12)]])


# ---------------------------------------------------------------- Ablauf

func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or node == null:
		return
	acc += delta
	if acc > 1.0:
		acc = 0.0
		if multiplayer.is_server():
			_host_tag()
		if not headless:
			_zettel()
	if headless or main.local_player == null:
		return
	var lp: Vector3 = main.local_player.global_position
	_gast(delta, lp)
	_opa(delta, lp)
	_herr(lp)
	_summen(lp)


# ---------------------------------------------------------------- Opa erzählt

## Alle Hinweise, die gerade stimmen: [Text, Ort (INF = keiner)]. Nur Dinge, die es gibt und die noch keiner gefunden hat
func hinweise() -> Array:
	var h := []
	var g: Node = main.geschichten
	for k in g.BILD_ZONES.size():
		if g.BILD_ZONES[k] <= main.unlocked_zone and not k in main.prog.get("bilder", []):
			h.append(["Tief im Wald hat jemand an einen Felsen gemalt. Ich war es nicht.", g.bild_pos(k)])
	for k in main.prog.get("bilder", []):
		if not k in main.prog.get("schaetze", []):
			h.append(["Neben einem gemalten Felsen liegt etwas in der Erde. Schaut euch das Bild genau an.", g.bild_pos(int(k))])
	for z in range(1, mini(main.unlocked_zone, fk.zonenleute.LEUTE.size() - 1) + 1):
		if not fk.zonenleute.zu_ende(z):
			h.append(["In der Zone %s wartet %s. Geht mal hin, bevor der noch Moos ansetzt." % [main.ZONES[z].name, fk.zonenleute.LEUTE[z].n], fk.zonenleute.ort(z).p])
	for z in range(1, mini(main.unlocked_zone, 25) + 1):
		if not z in fk.musikanten.lieder():
			h.append(["In der Zone %s spielt einer ganz allein Musik. Hört ihm doch mal zu." % main.ZONES[z].name, Vector3.INF])
	if fk.camptiere.tapir_wartet():
		h.append(["Im Wald quiekt etwas unter einem Baumstamm. Ich hab ja Rücken, geht ihr!", fk.camptiere.tapir_ort()])
	if fk.tierhof.nest_ort() != Vector3.INF:  # Update 170
		h.append(["Im Wald piept etwas in einem Nest. Ich komme da mit dem Rücken nicht runter.", fk.tierhof.nest_ort()])
	if main.unlocked_zone >= 5 and main.leben.enten_found().size() < main.leben.ENTEN_N:
		h.append(["Beim alten Tempel hat neulich etwas gequakt. Es war gelb und ganz aus Gummi.", Vector3.INF])
	return h


const OPA_AN := ["Setzt euch hin und kaut leise.", "Ihr schon wieder. Na gut, einmal noch.", "Früher war das Feuer größer. Egal. Hört zu.", "Ich erzähl das nur, weil mir langweilig ist.", "Wer schnarcht, fliegt raus. Also:"]
const OPA_AUS := ["So. Und jetzt ab ins Bett.", "Mehr sag ich nicht. Ich bin müde.", "Und zieht euch was Warmes an, ihr Holzköpfe.", "Aber passt auf euch auf. Sonst muss ich euch suchen.", "Grins nicht so. Das war ernst."]

## [Anfang, Hinweis, Schluss, Ort zum Hinweis]
func opa_stueck(n: int) -> Array:
	var h := hinweise()
	var wahl: Array = h[n * 7 % h.size()] if not h.is_empty() else ["Ihr habt alles gefunden, was ich kenne. Das hätte ich nie gedacht. Ich bin stolz auf euch.", Vector3.INF]
	var alt: String = preload("res://runde_gedaechtnis.gd").opa(main, n)
	if alt != "":
		wahl = [alt, Vector3.INF]
	return [OPA_AN[n % OPA_AN.size()], wahl[0], OPA_AUS[n * 3 % OPA_AUS.size()], wahl[1]]


func _opa(delta: float, lp: Vector3) -> void:
	var opa: Node3D = main.geschichten.opa
	if opa == null:
		return
	if opa_blase == null:
		opa_blase = fk.blase(opa, 2.75)
	if opa_text.is_empty():
		if abend() and opa_nacht != nacht() and lp.distance_to(opa.global_position) < 9.0 and main.overlay_kind == "" and not fk.bandheld.spiele:
			opa_nacht = nacht()
			opa_text = opa_stueck(nacht())
			opa_ort = opa_text.pop_back()
			opa_t = 0.0
			opa_i = -1
		return
	opa_t += delta
	var i := int(opa_t / OPA_SATZ)
	if i != opa_i:
		opa_i = i
		if i >= opa_text.size() or lp.distance_to(opa.global_position) > 20.0:
			opa_blase.visible = false
			main.geschichten.opa_lbl.visible = true
			opa_text = []
			opa.rotation.z = 0.0
			return
		opa_blase.text = opa_text[i]
		opa_blase.visible = true
		main.geschichten.opa_lbl.visible = false
		main.play_sfx("ausruf", opa.global_position, -5.0, 0.8)
		if i == 1 and lp.distance_to(opa.global_position) > 9.0:  # nah dran steht es schon in der Blase
			main.notify_local(tr("Opa Ewald: ") + opa_text[1])
		if i == 2 and opa_ort != Vector3.INF:
			fk.wegvogel.danach(opa_ort)
	opa.rotation.z = sin(opa_t * 5.0) * 0.03 * maxf(0.0, 1.0 - fposmod(opa_t, OPA_SATZ) / 3.0)  # wackelt beim Reden


# ---------------------------------------------------------------- Gast am Feuer

func gast_nr() -> int:
	return posmod(nacht() * 2 + nacht() / 5, GAESTE.size())


func _gast(delta: float, lp: Vector3) -> void:
	var da: bool = abend() and not fk.gasthuette.unterwegs() and lp.distance_to(gast_n.global_position) < 90.0
	if not gast.is_empty() and (not da or gast.i != gast_nr()):
		(gast.n as Node3D).queue_free()
		gast = {}
		if lp.distance_to(gast_n.global_position) < 40.0 and not fk.gasthuette.unterwegs():  # sonst ist er aufgestanden
			main.chips(gast_n.global_position + Vector3(0, 0.7, 0), Color(0.75, 0.7, 0.6), 12)
	if not da:
		return
	if gast.is_empty():
		_gast_bauen(gast_nr())
	gast_t += delta
	var t := Time.get_ticks_msec() * 0.001
	var redet: bool = (gast.blase as Label3D).visible
	gast.kopf.rotation = Vector3(sin(t * 1.1) * 0.05, sin(t * 0.43) * 0.35 if not redet else 0.0, sin(t * 6.0) * 0.05 if redet else 0.0)
	gast.arm_l.rotation.x = 0.7 + (sin(t * 5.0) * 0.4 if redet else sin(t * 0.9) * 0.05)
	gast.arm_r.rotation.x = 0.75 + sin(t * 0.8 + 1.0) * 0.06
	if redet and gast_t > 6.0:
		gast.blase.visible = false


func _gast_bauen(i: int) -> void:
	var n := Node3D.new()
	gast_n.add_child(n)
	n.position = Vector3(0, -0.02, 0.05)
	var m: String = GAESTE[i][0]
	fk.teil(n, GLB, m, Vector3.ZERO)
	gast = {"n": n, "i": i}
	for t in [["kopf", "Kopf"], ["arm_l", "ArmL"], ["arm_r", "ArmR"]]:
		gast[t[0]] = fk.teil(n, GLB, m + t[1], main.glb_pos("res://models/%s.glb" % GLB, m + t[1]))
	gast["blase"] = fk.blase(n, 2.45)
	n.scale = Vector3.ONE * 0.05
	n.create_tween().tween_property(n, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


@rpc("any_peer", "call_local", "reliable")
func req_gast() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	if fk.steht_bei(s, gast_n, 6.0) and gast_geschenk(s):
		main._send_team(0, "")


func gast_geschenk(s: int) -> bool:
	var k: Dictionary = main.prog.get("gast", {}).duplicate()
	var nm: String = main._pname(s)
	if not abend() or int(k.get(nm, -1)) == nacht():
		return false
	k[nm] = nacht()
	main.prog["gast"] = k
	var g: Array = GAESTE[gast_nr()]
	main._give(s, g[3], 2)
	main._tell(s, "%s gibt dir 2 x %s mit auf den Weg." % [g[1], main.ITEMS[g[3]].name])
	return true


# ---------------------------------------------------------------- Der feine Herr

func herr_da() -> bool:
	return tag() % 3 == 1 and main.day_time > HERR_VON and main.day_time < HERR_BIS


## [Ort, Richtung, Sekunden im Stolper-Takt, Nummer des Takts] aus der Tageszeit
func herr_lage(dz: float) -> Array:
	var t := (dz - HERR_VON) * TAG_S
	var takt := int(t / HERR_TAKT)
	var u := fmod(t, HERR_TAKT)
	var s := (takt * HERR_GEH + minf(u, HERR_GEH)) * HERR_TEMPO
	var lang := 0.0
	for i in 4:
		lang += (HERR_WEG[(i + 1) % 4] as Vector3).distance_to(HERR_WEG[i])
	s = fmod(s, lang)
	for i in 4:
		var a: Vector3 = HERR_WEG[i]
		var b: Vector3 = HERR_WEG[(i + 1) % 4]
		var l := a.distance_to(b)
		if s <= l:
			return [main._flat(main.FIRE_POS) + a.lerp(b, s / l), (b - a).normalized(), u, takt]
		s -= l
	return [main._flat(main.FIRE_POS) + HERR_WEG[0], Vector3.RIGHT, u, takt]


func _herr(lp: Vector3) -> void:
	if not herr_da():
		if not herr.is_empty():
			herr.n.queue_free()
			herr = {}
		return
	var la := herr_lage(main.day_time)
	var p: Vector3 = la[0]
	var ab := lp.distance_to(p)
	if ab > 80.0:
		if not herr.is_empty():
			herr.n.visible = false
		return
	if herr.is_empty():
		_herr_bauen()
	var n: Node3D = herr.n
	n.visible = true
	n.position = p
	n.rotation.y = lerp_angle(n.rotation.y, atan2(-la[1].x, -la[1].z) + main.wende, 0.15)
	var u: float = la[2]
	var liegt := 0.0                                                 # 0 steht, 1 liegt auf dem Bauch
	if u > HERR_GEH:
		liegt = smoothstep(HERR_GEH, HERR_GEH + 0.45, u) * (1.0 - smoothstep(HERR_TAKT - 1.3, HERR_TAKT - 0.2, u))
	var k: Node3D = herr.k
	k.rotation.x = -1.45 * liegt
	k.position.y = 0.2 * liegt + 0.25 * sin(clampf((u - HERR_GEH) / 0.45, 0.0, 1.0) * PI) * float(u > HERR_GEH)
	var g := u * 7.0
	var lauf := 1.0 if u < HERR_GEH else 0.0
	k.position.y += absf(sin(g)) * 0.04 * lauf
	k.rotation.z = sin(g) * 0.05 * lauf
	preload("res://figuren.gd").schritt(herr.beine, g if lauf > 0.0 else u * 12.0, 0.6 * lauf + 0.35 * liegt)  # liegt er, strampelt er
	herr.arm_l.rotation.x = sin(g) * 0.5 * lauf + 2.7 * liegt + sin(u * 14.0) * 0.25 * liegt
	herr.arm_r.rotation.x = (0.55 + absf(sin(g)) * 0.15) * lauf + 2.5 * liegt - sin(u * 14.0) * 0.25 * liegt
	herr.kopf.rotation.x = 0.7 * liegt
	var hut: Node3D = herr.hut                                       # der Hut fliegt nach vorn weg und landet, danach setzt er ihn wieder auf
	var fl := clampf((u - HERR_GEH - 0.1) / 0.9, 0.0, 1.0) if u > HERR_GEH else 0.0
	var auf := smoothstep(HERR_TAKT - 0.9, HERR_TAKT - 0.2, u)
	var kopf := Vector3(0, 1.94, 0)
	var boden := Vector3(0.7, 0.02, -2.9)
	hut.position = kopf.lerp(boden, fl) + Vector3(0, 1.1 * sin(fl * PI), 0)
	hut.rotation.x = -fl * TAU
	if auf > 0.0:
		hut.position = boden.lerp(kopf, auf) + Vector3(0, 0.6 * sin(auf * PI), 0)
		hut.rotation.x = 0.0
	var takt: int = la[3]
	var key := takt * 2 + int(u > HERR_GEH)
	if key != herr_i:
		herr_i = key
		var bl: Label3D = herr.blase
		bl.visible = ab < 22.0
		if u > HERR_GEH:
			bl.text = STOLPER[takt % STOLPER.size()]
			if ab < 30.0:
				main.chips(p + la[1] * 1.0 + Vector3(0, 0.2, 0), Color(0.62, 0.5, 0.36), 16)
				main.play_sfx("klack", p, -2.0, 0.6)
		else:
			bl.text = GEHT[takt % GEHT.size()]
			bl.visible = bl.visible and takt % 2 == 0


func _herr_bauen() -> void:
	var n := Node3D.new()
	n.name = "FeinerHerr"
	n.set_meta("darf_rein", true)
	main.add_child(n)
	var k := Node3D.new()
	n.add_child(k)
	herr = {"n": n, "k": k}
	herr["beine"] = preload("res://figuren.gd").mit_beinen(fk.teil(k, GLB, "Herr", Vector3.ZERO), "Herr")
	for t in [["kopf", "Kopf"], ["arm_l", "ArmL"], ["arm_r", "ArmR"]]:
		herr[t[0]] = fk.teil(k, GLB, "Herr" + t[1], main.glb_pos("res://models/%s.glb" % GLB, "Herr" + t[1]))
	var st: Node3D = fk.teil(herr.arm_r, GLB, "HerrStock", Vector3(0, -0.5, 0))
	st.rotation.x = PI - 0.5
	herr["hut"] = fk.teil(n, GLB, "HerrHut", Vector3(0, 1.94, 0))
	herr["blase"] = fk.blase(n, 2.75)


@rpc("any_peer", "call_local", "reliable")
func req_herr() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var p = main._player(s)
	if p and herr_da() and main._flat(p.global_position).distance_to(herr_lage(main.day_time)[0]) < 7.0:
		herr_helfen(s)


func herr_helfen(s: int) -> bool:
	if not fk.heute_frei(s, "herr%d" % tag(), 1):
		main._tell(s, "Herr von Zapfenstein: Danke, mein Bester! Sie sind mein Held.")
		return false
	fk.heute_plus(s, "herr%d" % tag())
	var g: float = fk.preis(12.0)
	main.money += g
	main._send_team(0, "%s hilft dem feinen Herrn wieder auf die Beine. Er gibt %s Trinkgeld." % [main._pname(s), main.fmt(g)])
	return true


# ---------------------------------------------------------------- Klatsch

## Morgens schreibt der Host auf, was gestern los war
func _host_tag() -> void:
	var k: Dictionary = main.prog.get("klatsch", {})
	var t := tag()
	if not k.has("alt"):
		main.prog["klatsch"] = {"tag": t, "alt": _zahlen(), "zeilen": []}
		return
	if int(k.get("tag", t)) == t or main.day_time < 0.24 or main.day_time > 0.6:
		return
	var z := klatsch(k.alt, _zahlen(), t)
	if ohrwurm() != "":
		z = (["Heute summen alle \"%s\". Das war gestern aber auch schön an der Bühne!" % ohrwurm()] + z).slice(0, 6)
	var letzte: Dictionary = preload("res://runde_gedaechtnis.gd").von(main)
	if not letzte.is_empty() and not letzte.has("zettel"):  # der erste Morgen der neuen Runde
		letzte["zettel"] = 1
		z = (["Runde %d fängt an! Berta hat alle Schilder geputzt. Und keiner hat vergessen, wer %s ist." % [main.season, letzte.w]] + z).slice(0, 6)
	main.prog["klatsch"] = {"tag": t, "alt": _zahlen(), "zeilen": z}
	main.sync_prog.rpc(main.prog)


# ---------------------------------------------------------------- Ohrwurm: das Lied der Band vom Tag davor

## Host: dieses Lied wurde heute ganz und gut gespielt. prog wird gleich danach von bandheld.gd verschickt oder am Morgen mit dem Klatsch
func ohrwurm_neu(titel: String) -> void:
	var d := {str(tag()): titel}
	if ohrwurm() != "":
		d[str(tag() - 1)] = ohrwurm()
	main.prog["summen"] = d


## Was heute gesummt wird
func ohrwurm() -> String:
	return str(main.prog.get("summen", {}).get(str(tag() - 1), ""))


## Anfang der Melodie, ab dem ersten Ton. Eigene Lieder der Spieler liegen nicht auf jedem Rechner, die summt keiner
func melodie(titel: String) -> Array:
	var i: int = fk.bandheld.lieder().find(titel)
	var out := []
	if i < 0:
		return out
	var d: PackedInt32Array = fk.bandheld._noten(i)
	var stimme := -1
	var erst := 0
	for k in range(0, d.size(), 3):
		if d[k] & main.juke.SATZ.META or d[k] & 128:
			continue
		if stimme < 0:
			stimme = d[k] >> 8 & 31
			erst = d[k + 1]
		if d[k] >> 8 & 31 == stimme and d[k + 1] - erst < SUMM_LANG:
			out.append([d[k + 1] - erst, d[k + 2], d[k] & 127])
	return out


## Wer im Camp summt, wenn er gerade da ist
func summer() -> Array:
	var l := [main.dorf.berta, main.dorf.opa]
	for f in [fk.garten.rosi, fk.zeitung.figur, fk.harzkueche.figur, fk.papier.figur, fk.bienen.figur]:
		l.append(f.get("n"))
	return l


## Jeder wiegt sich im Takt, solange er dran ist. Zu hören ist nur, wer am nächsten steht. Zeit kommt aus der Tageszeit: bei allen gleich
func _summen(lp: Vector3) -> void:
	var titel := ohrwurm()
	if titel != summ_titel:
		summ_titel = titel
		summ_noten = melodie(titel)
	var still: bool = summ_noten.is_empty() or main.is_night() or (main.juke.playing and lp.distance_to(main.FIRE_POS) < 40.0)  # nah an der Bühne hört man die Band
	var nah := SUMM_WEIT
	var wer: Node3D = null
	var u := 0.0
	var l := summer()
	for i in l.size():
		var n: Node3D = l[i]
		if n == null:
			continue
		var ms := fposmod(main.day_time * TAG_S + i * 11.0, SUMM_TAKT) * 1000.0
		var dran: bool = not still and ms < SUMM_LANG
		n.rotation.z = lerpf(n.rotation.z, sin(ms * 0.0042) * 0.07 if dran else 0.0, 0.1)
		var weit := lp.distance_to(n.global_position)
		if dran and weit < nah and n.is_visible_in_tree():
			nah = weit
			wer = n
			u = ms
	if wer == null:
		summ_i = -1
		return
	var j := -1
	while j + 1 < summ_noten.size() and summ_noten[j + 1][0] <= u:
		j += 1
	if j == summ_i or j < 0 or j == summ_i - 1:  # - 1: der Host stellt die Uhr der Gäste ab und zu ein wenig nach
		return
	summ_i = j
	if summ_p == null:
		summ_p = AudioStreamPlayer3D.new()
		summ_p.unit_size = 4.0
		summ_p.max_distance = SUMM_WEIT + 4.0
		summ_p.bus = main.juke.band_bus()
		main.add_child(summ_p)
	summ_p.global_position = wer.global_position + Vector3(0, 1.5, 0)
	var k: Array = main.juke.klang(main.juke.FLOETE + main.juke.SATZ.in_lage(int(summ_noten[j][2]), 63, 86))
	main.juke.halte(summ_p, k[0], k[1] * 0.5, -9.0, int(summ_noten[j][1]))  # die Flöte eine Oktave tiefer klingt wie Summen


func _zahlen() -> Dictionary:
	var z := {"_zone": main.unlocked_zone, "_lied": eigene_lieder()}
	for nm in main.stats:
		var s: Dictionary = main.stats[nm]
		z[nm] = [int(s.get("baeume", 0)), int(s.get("laufen", 0)), int(s.get("boss", 0)) + int(s.get("spezial", 0)), int(s.get("schubser", 0)), int(s.get("geschenke", 0)), int(s.get("rettungen", 0))]
	return z


func eigene_lieder() -> int:
	return main.prog.get("eigene_lieder", []).size()


const VIEL_BAUM := ["%s hat gestern %d Bäume gefällt. Der Wald hat sich beschwert.", "%s: %d Bäume an einem Tag! Die Axt braucht Urlaub.", "Unglaublich! %s und %d Bäume. Einer ist vor Schreck selbst umgefallen."]
const WENIG_BAUM := ["%s hat gestern nur %d Bäume gefällt. War wohl Pause.", "%s hat %d Bäume geschafft. Und sehr lange geguckt."]

func klatsch(alt: Dictionary, neu: Dictionary, t: int) -> Array:
	var z := []
	if int(neu._zone) > int(alt.get("_zone", neu._zone)):
		z.append("Jetzt ist %s offen! Alle reden davon. Sogar die Affen." % main.ZONES[mini(int(neu._zone), main.MAX_ZONE)].name)
	if int(neu._lied) > int(alt.get("_lied", 0)):
		z.append("Es gibt ein neues Lied im Camp. Fritz summt es schon im Schlaf.")
	var best := ""
	var best_n := 0
	for nm in neu:
		if str(nm).begins_with("_"):
			continue
		var a: Array = alt.get(nm, [0, 0, 0, 0, 0, 0])
		var d := []
		for i in 6:
			d.append(int(neu[nm][i]) - int(a[i]) if i < a.size() else 0)
		if d[0] > best_n:
			best_n = d[0]
			best = nm
		if d[0] > 0:
			var l: Array = VIEL_BAUM if d[0] >= 15 else WENIG_BAUM
			z.append(l[(t + hash(nm)) % l.size()] % [nm, d[0]])
		if d[2] > 0:
			z.append("%s hat etwas ganz Großes umgelegt. Der Boden wackelt noch." % nm)
		if d[3] > 0:
			z.append("%s hat Freunde geschubst. Mindestens %d mal. Frech!" % [nm, d[3]])
		if d[4] > 0:
			z.append("%s hat etwas verschenkt. Oma Frieda hat geweint. Vor Freude." % nm)
		if d[5] > 0:
			z.append("%s hat jemanden gerettet. Bitte einmal klatschen!" % nm)
		if d[1] > 2500:
			z.append("%s ist gestern %d Meter gelaufen. Die Stiefel qualmen." % [nm, d[1]])
	if best != "" and neu.size() > 3:
		z.append("Am fleißigsten war gestern %s. Fritz schläft vor Neid." % best)
	var fuell := ["Fritz hat gestern 14 Stunden geschlafen. Neuer Rekord.", "Gesucht: ein linker Stiefel. Er riecht nach Käse.", "Wer hat Opas Kissen angemalt? Er ist sehr böse.", "Ein Affe hat Berta gewinkt. Danach fehlte ein Brot.", "Gans Gerda hat eine Wolke angeschrien. Die Wolke ist weg.", "Ronny sucht jemanden, der seinen Bass trägt."]
	var i := 0
	while z.size() < 6:
		z.append(fuell[(t + i) % fuell.size()])
		i += 1
	return z.slice(0, 6)


func zeilen() -> Array:
	var z: Array = main.prog.get("klatsch", {}).get("zeilen", [])
	return z if not z.is_empty() else klatsch({"_zone": 99, "_lied": 99}, {"_zone": 0, "_lied": 0}, tag())


func _zettel() -> void:
	var z := []  # oben drei Zettel (offene zuerst), unten drei Zeilen Klatsch
	var l: Array = fk.team.zettel()
	for t in (l.filter(func(q): return not q.da) + l.filter(func(q): return q.da)).slice(0, 3):
		z.append(("✓ " if t.da else "") + fk.team.zettel_text(t) + ("" if str(t.key) == "" else "\n%d / %d" % [fk.team.stand_von(t), int(t.soll)]))
	if z.is_empty():
		z = ["", "Noch kein Zettel. Häng einen auf!"]
	z.resize(3)
	z = z.map(func(t): return t if t else "") + zeilen().slice(0, 3)
	var key := str(z)
	if key == zettel_key:
		return
	zettel_key = key
	for i in zettel.size():
		zettel[i].text = z[i] if i < z.size() else ""


# ---------------------------------------------------------------- Briefe

## Host (dorf.req_brief): Brief von jemandem, dem ihr geholfen habt. [Absender, Text] oder []
func brief(nm: String) -> Array:
	var b := []
	var zl: Node = fk.zonenleute
	for z in range(1, zl.LEUTE.size()):
		if zl.fertig(z):
			var wer: String = zl.LEUTE[z].n
			b.append([wer, ["Lieber %s, bei mir ist alles gut, dank dir. Die Laterne brennt noch jeden Abend. Komm doch mal wieder vorbei!", "Hallo %s! Ich erzähle hier allen von dir. Inzwischen bist du drei Meter groß und hast zwei Bärte.", "%s, ich wollte nur mal Danke sagen. Ich habe dir etwas in den Umschlag gesteckt. Nicht viel, aber von Herzen."][z % 3] % nm])
	var sk: Dictionary = main.prog.get("sk", {}).get("kunden", {})
	var post := {"mara": ["Bootsbauerin Mara", "Ahoi %s! Das Boot schwimmt! Meistens sogar richtig herum. Viele Grüße vom Wasser."], "bruno": ["Imker Moritz", "Summ, %s! Die Bienen fragen nach dir. Ich habe gesagt, du hast viel zu tun. Sie haben beleidigt gesummt."],
		"lotte": ["Schnitzerin Lotte", "Guten Tag %s! Ich habe dich geschnitzt. Die Nase ist etwas groß geworden. Der Rest stimmt."]}
	for k in post:
		if int(sk.get(k, 0)) > 0:
			b.append([post[k][0], post[k][1] % nm])
	for z in fk.musikanten.lieder():
		if int(z) % 4 == 0:
			var m: Array = fk.musikanten.LEUTE[int(z)]
			b.append([m[4], "%s, du hast mir zugehört! Das macht sonst nur ein Eichhörnchen. Seitdem spiele ich viel schöner." % nm])
	if main.prog.get("tapir", {}).get("frei", false):
		b.append(["Tapir Tupfi", "Quiek! (Darunter ist ein Pfoten-Abdruck, ein Matschfleck und ein angeknabbertes Blatt für %s.)" % nm])
	if b.is_empty():
		return []
	var alt: Array = main.prog.get("briefe", {}).get(nm, [])
	var neu := b.filter(func(x): return not alt.any(func(a): return a[0] == x[0]))
	return (neu if not neu.is_empty() else b).pick_random()


## Host: Brief zustellen, er bleibt in der Brief-Sammlung (höchstens acht)
func zustellen(s: int, b: Array, beilage: String) -> void:
	var nm: String = main._pname(s)
	var alle: Dictionary = main.prog.get("briefe", {}).duplicate()
	alle[nm] = ([b] + alle.get(nm, [])).slice(0, 8)
	main.prog["briefe"] = alle
	brief_da.rpc_id(s, b, beilage)


@rpc("authority", "call_local", "reliable")
func brief_da(b: Array, beilage: String) -> void:
	if headless or b.size() < 2:
		return
	brief_jetzt = [str(b[0]), str(b[1]), beilage]
	fenster = "brief"
	main.play_sfx("papier", null, 0.0, 1.0)
	fk.oeffnen(self, main.dorf.POST_POS)


# ---------------------------------------------------------------- Ziel, Fenster

func target(_p: Vector3) -> Array:
	if node == null:
		return []
	if not herr.is_empty() and herr.n.visible and main.day_time > 0.0:
		var u: float = herr_lage(main.day_time)[2]
		if fk.schaut(herr.n.position + Vector3(0, 0.5 if u > HERR_GEH else 1.2, 0), 4.2, 0.86):
			return ["herr", u > HERR_GEH]
	if not gast.is_empty() and fk.schaut(gast_n.global_position + Vector3(0, 1.1, 0), 4.0, 0.9):
		return ["gast"]
	if fk.schaut(node.global_position + Vector3(0, 1.4, 0), 4.6, 0.88):
		return ["brett"]
	return []


func prompt(t: Array) -> String:
	match t[0]:
		"herr":
			return "[E] Dem feinen Herrn aufhelfen" if t[1] else "[E] Guten Tag sagen"
		"gast":
			return "[E] Mit %s plaudern" % GAESTE[gast.i][1] if not gast.is_empty() else ""
	return "[E] Zettel-Brett: Zettel und Klatsch"


func use(t: Array) -> void:
	match t[0]:
		"herr":
			if t[1]:
				req_herr.rpc_id(1)
			elif not herr.is_empty():
				herr.blase.visible = false
				fk.antwort.ansprechen(herr.n, "Herr von Zapfenstein", 2.75, true)
		"gast":
			if gast.is_empty() or fk.antwort.offen():
				return
			gast_satz += 1
			if gast_satz % 2 == 1:   # Runde 219: jedes zweite Mal fragt er dich etwas
				gast.blase.visible = false
				fk.antwort.ansprechen(gast.n, GAESTE[gast.i][1], 2.45, true)
			else:
				gast.blase.text = GAESTE[gast.i][2][gast_satz / 2 % 3]
				gast.blase.visible = true
				gast_t = 0.0
			main.play_sfx("pop", gast_n.global_position, -8.0, 0.8)
			req_gast.rpc_id(1)
		_:
			fk.team.zeig("zettel", node.global_position)


func fill() -> void:
	var g: Node = main.guistil
	var body: VBoxContainer = main.overlay_body
	if fenster == "brief" and brief_jetzt.size() == 3:
		main.overlay_title.text = "POST FÜR DICH"
		g.kachel(body, "f_brief", g.GOLD, brief_jetzt[0], g.roh(brief_jetzt[1]), [], "card_max", -1, true)
		if brief_jetzt[2] != "":
			g.hinweis(body, brief_jetzt[2])
		var alt: Array = main.prog.get("briefe", {}).get(fk.ich(), []).slice(1)
		if not alt.is_empty():
			g.leiste(body, "Deine alten Briefe")
			for b in alt:
				g.kachel(body, "f_brief", g.GOLD, str(b[0]), g.roh(str(b[1])), [], "card_off", -1, true)
		return
	main.overlay_title.text = "ZETTEL-BRETT"
	fk.team.brett_reiter(1)
	g.hinweis(body, "Das erzählt man sich im Camp über gestern.")
	var ra: GridContainer = g.raster(body)
	for z in zeilen():
		var v: VBoxContainer = g.blatt(ra)
		(v.get_parent() as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.absatz(v, g.roh(z), 20)
	if opa_nacht >= 0:
		g.kachel(body, "f_sprechen", g.GOLD, "Opa hat am Feuer erzählt", opa_stueck(opa_nacht)[1], [], "card", -1, true)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var h := hinweise()
	if h.is_empty() or h.any(func(x): return "%" in x[0] or not x[1] is Vector3):
		f.append("campleute Opas Hinweise: %d" % h.size())
	for n in 12:
		if opa_stueck(n).size() != 4:
			f.append("campleute Opas Stück")
	var z := klatsch({"_zone": 1, "_lied": 0, "Ada": [5, 0, 0, 0, 0, 0]}, {"_zone": 2, "_lied": 1, "Ada": [45, 3000, 1, 2, 1, 1], "Bo": [3, 0, 0, 0, 0, 0]}, 3)
	if z.size() != 6 or not "Ada" in str(z) or not "40" in str(z) or "%" in str(z):
		f.append("campleute Klatsch %s" % str(z))
	for dz in [0.31, 0.4, 0.5, 0.6, 0.67]:
		var la := herr_lage(dz)
		if not LP.auf_strasse(la[0]) or main.lplan.flaeche(la[0]) != "":
			f.append("campleute Herr läuft bei %.2f durch %s" % [dz, main.lplan.flaeche(la[0])])
	var alt := {}
	for k in ["briefe", "gast", "tapir", "tag_limit", "summen", "klima"]:
		alt[k] = main.prog.get(k)
	var dt: float = main.day_time
	var inv: Dictionary = main.inv.get(1, {}).duplicate()
	var geld: float = main.money
	main.prog["tapir"] = {"frei": true}
	var b := brief("Ada")
	if b.size() != 2 or "%" in b[1]:
		f.append("campleute Brief %s" % str(b))
	zustellen(1, b, "")
	if main.prog.briefe.get(main._pname(1), []).size() < 1:
		f.append("campleute Brief-Sammlung")
	main.day_time = 0.9
	main.prog.erase("gast")
	if not gast_geschenk(1) or gast_geschenk(1):
		f.append("campleute Gast-Geschenk")
	main.day_time = dt
	main.prog.erase("tag_limit")
	if not herr_helfen(1) or herr_helfen(1):
		f.append("campleute Herr Trinkgeld")
	for titel in fk.bandheld.lieder():
		var m := melodie(titel)
		if m.size() < 5 or m[0][0] != 0 or m.any(func(x): return x[2] < 40 or x[2] > 96):
			f.append("campleute Summen %s: %d Töne" % [titel, m.size()])
	main.prog["klima"] = {"tage": 6}
	main.prog.erase("summen")
	ohrwurm_neu("A")
	var gleich := ohrwurm()
	main.prog["klima"] = {"tage": 7}
	ohrwurm_neu("B")
	var morgen := ohrwurm()
	main.prog["klima"] = {"tage": 8}
	if gleich != "" or morgen != "A" or ohrwurm() != "B":
		f.append("campleute Ohrwurm %s" % str(main.prog.summen))
	main.money = geld
	main.inv[1] = inv
	for k in alt:
		if alt[k] == null:
			main.prog.erase(k)
		else:
			main.prog[k] = alt[k]
	for g in GAESTE:
		if not main.ITEMS.has(g[3]):
			f.append("campleute Geschenk " + g[3])
	return f


func innen_check() -> Array:
	return []


func posen() -> void:
	var ma = main
	var feuer: Vector3 = ma._flat(ma.FIRE_POS)
	ma.shot_posen.append(["l_brett", func():
		ma.day_time = 0.5
		_zettel()
		ma._pose(node.global_transform * Vector3(0.5, 0, -2.7), node.global_position + Vector3(0, 1.4, 0), -0.03)
		await get_tree().create_timer(1.2).timeout])
	ma.shot_posen.append(["l_brettfenster", func():
		fenster = "brett"
		fk.zeig_fenster(self, node.global_position)
		await get_tree().create_timer(1.2).timeout])
	ma.shot_posen.append(["l_brief", func():
		brief_da(["Tapir Tupfi", "Quiek! (Darunter ist ein Pfoten-Abdruck, ein Matschfleck und ein angeknabbertes Blatt für dich.)"], "Im Umschlag: 120 Geld")
		ma.overlay_layer.visible = true
		await get_tree().create_timer(1.2).timeout])
	for i in 2:
		ma.shot_posen.append(["l_gast%d" % i, func():
			ma.open_overlay("")
			ma.day_time = 0.78 if i == 0 else 0.9
			ma.prog["klima"] = {"tage": 3 + i}
			ma._pose(gast_n.global_transform * Vector3(0.9, 0.1, -2.6), gast_n.global_position + Vector3(0, 0.9, 0), -0.08)
			await get_tree().create_timer(1.6).timeout
			use(["gast"])
			await get_tree().create_timer(0.4).timeout])
	ma.shot_posen.append(["l_summen", func():
		ma.open_overlay("")
		ma.day_time = 0.45
		await get_tree().create_timer(0.5).timeout
		ma.prog["klima"] = {"tage": 4}
		ma.prog["summen"] = {"3": fk.bandheld.lieder()[0]}
		while fposmod(ma.day_time * TAG_S, SUMM_TAKT) > 0.3:
			ma.day_time += 0.0003
		var b: Node3D = ma.dorf.berta
		var vor := (b.get_parent() as Node3D).global_basis * Vector3.FORWARD
		ma._pose(b.global_position + vor * 4.2, b.global_position + Vector3(0, 1.0, 0), -0.05)
		var klingt := 0
		var neigt := 0.0
		for n in 34:
			await get_tree().create_timer(0.1).timeout
			klingt += int(summ_p != null and summ_p.playing)
			neigt = maxf(neigt, absf(b.rotation.z))
		print("SUMMEN Ton %d von %d, klingt %d von 34 mal, neigt bis %.3f" % [summ_i, summ_noten.size(), klingt, neigt])])
	ma.shot_posen.append(["l_stammplatz", func():
		ma.day_time = 0.45
		ma.prog["stammplatz"] = {"0": {ma._pname(ma._my_id()): 500.0}, "1": {"Lena": 300.0}, "3": {"Maximilian": 300.0}}
		ma._pose(feuer + Vector3(2.5, 0.1, 1.9), feuer + Vector3(2.5, 0.3, 0.0), -0.75)
		await get_tree().create_timer(1.0).timeout])
	ma.shot_posen.append(["l_opa", func():
		opa_nacht = -1
		ma._pose(feuer + Vector3(1.4, 0, -0.6), ma.geschichten.opa_pos() + Vector3(0, 1.4, 0), 0.05)
		await get_tree().create_timer(8.0).timeout])
	for i in 2:
		ma.shot_posen.append(["l_herr%d" % i, func():
			ma.day_time = 0.4
			await get_tree().create_timer(0.5).timeout  # nach dem Nachtbild zählt klima.gd erst einen Tag weiter
			ma.prog["klima"] = {"tage": 4}
			while (herr_lage(ma.day_time)[2] < 2.0 or herr_lage(ma.day_time)[2] > 3.0) if i == 0 else (herr_lage(ma.day_time)[2] < 9.0 or herr_lage(ma.day_time)[2] > 9.6):
				ma.day_time += 0.0005
			var la := herr_lage(ma.day_time + 0.0012)
			ma._pose(la[0] + la[1] * 3.6 + la[1].cross(Vector3.UP) * 2.2, la[0] + Vector3(0, 0.8, 0), -0.12)
			await get_tree().create_timer(0.9).timeout
			if not herr.is_empty():
				var v: Vector3 = herr.n.global_basis * Vector3.FORWARD
				ma._pose(herr.n.position + v * 3.2 + v.cross(Vector3.UP) * 1.2, herr.n.position + Vector3(0, 0.9, 0), -0.1)
				await get_tree().create_timer(0.1).timeout])
