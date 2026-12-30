extends "res://ort7.gd"
## Update 217: Ronnys Bude. Hier wohnt der Waschbär, der in der Band den Bass spielt, zwischen lauter Sachen, die ihm "zugelaufen" sind.
## - Anziehen: Hut, Brille, Hemd, Jacke, Hose oder Rock, Schuhe, Hals und Tasche. Alle sehen es, hier, auf der Bühne und im Wald.
## - Sein Haus wird mit jedem Fund voller (prog.wasch.funde, acht Stufen).
## - Waschsalon: er wäscht deine Axt, dein Geld und einmal auch Opa.
## Wo er gerade ist: hier (wenn jemand in der Nähe ist), unterwegs (waschtour.gd, waschraub.gd nehmen ihn mit nimm()) oder auf der Bühne.
## Steht er nicht auf der Bühne, steht dort sein Bild aus Pappe.
## Host: prog.wasch = {look, funde, leine (Camp-Tag), feier (Camp-Tag), kerzen, raub, ...}

const FIGUR := preload("res://waschfigur.gd")
const L := preload("res://lookliste.gd")
const GL := "res://models/wasch217.glb"
const DAHEIM := Vector3(0.62, 0, -0.62)
const ZUBER := Vector3(1.25, 0, 0.75)
const TAFEL := Vector3(2.35, 0, -0.9)
const TAFEL_RY := 0.9
const LEINE := Vector3(1.55, 1.93, 1.59)
const STUFEN := [1, 3, 6, 10, 15, 21, 28, 36]
## Schlüssel: [Name, Bild, kleinster Wert]
const FAECHER := {"hut": ["Hut", "zk_hut", -1], "bl": ["Brille", "kn_lupe", 0], "ob": ["Hemd", "kl_ob9", 0], "ja": ["Jacke", "kl_ja8", 0],
	"ho": ["Hose oder Rock", "kl_ho8", 0], "sc": ["Schuhe", "kl_sc10", 0], "ta": ["Tasche", "f_rucksack", 0], "hl": ["Hals", "kl_ha7", 0]}
const FUNDE := ["Bertas Nudelholz", "Opas linke Socke", "Lumis zweite Lampe", "ein Pömpel mit Geschichte", "Fritz' Kissen (mit Fritz-Abdruck)", "ein Löffel, der Musik kann",
	"Bongos Reserve-Banane", "das Schild 'Bitte nichts klauen'", "eine halbe Leiter", "Quakis Badehose", "eine Dose ohne Boden", "der Schlüssel zu nichts",
	"eine Gans aus Gummi", "Kasimirs Kamm", "ein Pokal für den dritten Platz", "Opas Zähne (nur geliehen)", "ein Stuhl mit drei Meinungen", "die Einladung zu seinem Geburtstag",
	"ein sehr müder Besen", "zwei linke Handschuhe", "ein Brief an jemand anderen", "ein Topf, der alles gesehen hat", "Rosis Notizbuch", "ein Stück vom Regenbogen (Handtuch)"]
const DAHEIM_S := ["Nicht anfassen. Hab ich ehrlich geklaut.", "Das ist kein Müll. Das ist Sammlung.", "Ich habe nichts gemacht. Was fehlt denn?", "Anklopfen! Ach so. Keine Tür.", "Schöne Axt. Wäre schade drum.",
	"Heute im Angebot: deine Socken.", "Ich räume auf. Nächstes Jahr.", "Du riechst nach Arbeit. Ekelhaft.", "Bass ist Leben. Klauen ist Hobby.", "Ich rede nicht. Ich habe Schilder."]
const SCHICK := ["Steht mir. Mir steht alles.", "Jetzt bin ich fast ein Mensch. Igitt.", "Dreh dich um. Ich ziehe mich um.", "Das zwickt. Ich nehme es.", "Damit erkennt mich keine Polizei.", "Schöner als du. War nicht schwer.", "Hat das Taschen? Für fremde Sachen?"]

var er: Node3D               # Ronny, wenn er nicht auf der Bühne steht
var wer_hat := ""            # "": frei, sonst wer ihn gerade führt
var funde_n: Array = []
var schaum: CPUParticles3D
var scheine: Node3D
var socken: Node3D
var opa_n: Node3D
var waesche := {}            # {id, t}: wessen Axt gerade im Zuber steckt
var axt_n: MeshInstance3D
var spruch_t := 4.0
var look_key := ""
var tab := 0


func _init() -> void:
	ab = 1
	titel = "Ronnys Bude"
	neu_text = "Hier wohnt der Waschbär mit allem, was dir fehlt."
	icon = "wb_haus"
	PLATZ = AABB(Vector3(-3.15, 0.1, -1.9), Vector3(6.2, 3.2, 3.8))


func daten_() -> Dictionary:
	return main.prog.get("wasch", {})


func look() -> Dictionary:
	return FIGUR.RONNY.merged(daten_().get("look", {}), true)


func tag() -> int:
	return int(main.draussen.klima.tage())


func funde() -> int:
	return int(daten_().get("funde", 0))


func ruhig() -> bool:   # Lumi erklärt noch: er meldet sich nicht von allein
	return main.tutor != null and int(main.cfg.get("tut", 0)) < main.tutor.basis


func _ort() -> void:
	teil("WbHaus", Vector3.ZERO, 0.0, null, GL)
	teil("WbLeine", Vector3.ZERO, 0.0, null, GL)
	teil("WbZuber", ZUBER, 0.4, null, GL)
	schild("RONNYS BUDE", Vector3(-1.5, 2.72, -1.04), 34)
	for i in 8:
		var f := teil("WbFund%d" % (i + 1), Vector3.ZERO, 0.0, null, GL)
		f.visible = false
		funde_n.append(f)
	teil("WbTafel", TAFEL, TAFEL_RY, null, GL)
	fk.kollision(node, [[Vector3(3.0, 2.8, 2.5), Vector3(-1.5, 1.4, 0.62)], [Vector3(1.0, 0.7, 1.0), ZUBER + Vector3(0, 0.35, 0)], [Vector3(0.9, 1.9, 0.9), TAFEL + Vector3(0, 0.95, 0)]])
	scheine = teil("WbScheine", LEINE, 0.0, null, GL)
	socken = teil("WbSocken", LEINE, 0.0, null, GL)
	opa_n = Node3D.new()
	opa_n.position = LEINE + Vector3(0.1, -0.06, 0)
	node.add_child(opa_n)
	if headless:
		return
	var o: MeshInstance3D = fk.teil(opa_n, "dorf", "Lampenopa", Vector3(0, -1.72, 0), PI)
	o.rotation.z = 0.06
	schaum = partikel(ZUBER + Vector3(0, 0.75, 0), Color(0.95, 0.98, 1.0), 14, 1.1, Vector3(0, 1.1, 0), 0.35, 0.09, 1.2)
	axt_n = MeshInstance3D.new()
	axt_n.position = ZUBER + Vector3(0, 0.75, 0)
	axt_n.visible = false
	node.add_child(axt_n)
	er = FIGUR.neu(main, node, look(), DAHEIM, 0.0)
	main.laufregel.dazu(er, 1.1, {"aus": func(): return wer_hat != "tour" or fk.waschtour.ev.get("art", "") == "laster"})


# ---------------------------------------------------------------- Wo ist er?

## Ein anderes Modul führt ihn. "" gibt ihn zurück
func nimm(wer: String) -> void:
	wer_hat = wer
	if er == null:
		return
	if wer == "":
		er.position = DAHEIM
		er.rotation.y = 0.0
		er.still()


func daheim() -> bool:
	return wer_hat == ""


func _takt(delta: float) -> void:
	if er == null:
		return
	var key := str(daten_().get("look", {}))
	if key != look_key:
		look_key = key
		er.anziehen(look())
	var zu_hause: bool = wer_hat == "" and fk.nah(node, 32.0)
	er.visible = wer_hat != "" or zu_hause
	main.dorf.ronny_da(not er.visible, look())
	if zu_hause:
		_daheim(delta)
	if waesche.has("t"):
		_waschen(delta)


func _daheim(delta: float) -> void:
	var lp: Node3D = main.local_player
	var waescht: bool = waesche.has("t")
	if waescht:
		er.geh(welt(ZUBER + Vector3(0, 0, -0.85)), 2.0, delta)
	elif er.position.distance_to(DAHEIM) > 0.2:
		er.geh(welt(DAHEIM), 2.0, delta)
	elif fk.nah(node, 12.0):
		er.schau(lp.global_position, delta)
	er.bewegen(delta, "waescht" if waescht else "")
	spruch_t -= delta
	if spruch_t < 0.0 and not waescht:
		spruch_t = randf_range(9.0, 16.0)
		if fk.nah(node, 11.0) and main.overlay_kind == "" and not ruhig():
			er.sagen(tr(DAHEIM_S.pick_random()), 5.0)


func _nah(_delta: float) -> void:
	var n := funde()
	for i in 8:
		funde_n[i].visible = n >= STUFEN[i]
	var w := leine()
	scheine.visible = w == "geld"
	opa_n.visible = w == "opa"
	socken.visible = w == ""
	var wi := sin(t() * 1.6) * 0.12
	scheine.rotation.x = wi
	socken.rotation.x = wi
	opa_n.rotation.x = wi * 0.7


# ---------------------------------------------------------------- Waschsalon

## Was hängt heute an der Leine? Geld, alle paar Tage Opa. Einmal am Tag abzunehmen
func leine() -> String:
	if int(daten_().get("leine", -1)) == tag():
		return ""
	match posmod(tag(), 5):
		0, 2:
			return "geld"
		3:
			return "opa"
	return ""


func _waschen(delta: float) -> void:
	waesche.t += delta
	var p: Node3D = main._player(int(waesche.id))
	axt_n.visible = true
	axt_n.position.y = 0.95 + 0.12 * sin(waesche.t * 9.0)
	axt_n.rotation = Vector3(0.5 * sin(waesche.t * 7.0), waesche.t * 2.0, 0.6)
	an(schaum, fk.nah(node, 30.0))
	if fmod(waesche.t, 0.7) < delta:
		main.play_sfx(["blubber", "platsch"].pick_random(), welt(ZUBER), -8.0, randf_range(0.9, 1.3))
	if waesche.t > 5.0:
		an(schaum, false)
		axt_n.visible = false
		waesche = {}
		main.confetti_at(welt(ZUBER + Vector3(0, 1.2, 0)))
		if p:
			er.sagen(tr(["Sauber. Riecht jetzt nach Veilchen und Sieg.", "Der Rost war das Beste daran.", "Fertig. Ich habe eine Socke darin gefunden. Meine jetzt.", "Nächstes Mal wasche ich dich."].pick_random()), 5.0)


@rpc("any_peer", "call_local", "reliable")
func req_axt() -> void:
	var id: int = main._sender()
	if not multiplayer.is_server() or not da(id) or waesche.has("t"):
		return
	if not fk.heute_frei(id, "waschaxt", 2):
		main._tell(id, "Ronnys Schild: \"Zweimal am Tag reicht. Sie wird sonst schüchtern.\"")
		return
	fk.heute_plus(id, "waschaxt")
	axt_fx.rpc(id)
	get_tree().create_timer(5.0).timeout.connect(func():
		if main._player(id):
			fk.buff(id, "griff", 240.0)
			main._tell(id, "Deine Axt ist blitzblank. Du hackst 4 Minuten lang stärker."))


@rpc("authority", "call_local", "reliable")
func axt_fx(id: int) -> void:
	waesche = {"id": id, "t": 0.0}
	if er == null:
		waesche = {}
		return
	var p: Node3D = main._player(id)
	axt_n.mesh = main.glb_mesh("res://models/holzfaeller.glb", "Axe") if main.glb_mesh("res://models/holzfaeller.glb", "Axe") else null
	if p and p.get("axe_mesh") is MeshInstance3D:
		axt_n.mesh = p.axe_mesh.mesh
	if daheim():
		er.sagen(tr(["Gib her. Die ist ja lebendig!", "Einmal mit Schleudern, bitte sehr."].pick_random()), 3.0)


@rpc("any_peer", "call_local", "reliable")
func req_leine() -> void:
	var id: int = main._sender()
	var was := leine()
	if not multiplayer.is_server() or not da(id) or was == "":
		return
	daten("wasch")["leine"] = tag()
	main.sync_prog.rpc(main.prog)
	if was == "geld":
		main.money += fk.preis(3.0)
		main._send_team(0, tr("%s nimmt euer Geld von der Leine. Es fehlt nichts, es ist sogar mehr geworden. Es riecht nach Lavendel.") % main._pname(id))
	else:
		main.money += fk.preis(4.0)
		main._send_team(0, tr("%s nimmt Opa von der Leine. Opa: \"Fünf Minuten noch! So gut habe ich lange nicht geschlafen.\"") % main._pname(id))
	leine_fx.rpc(was)


@rpc("authority", "call_local", "reliable")
func leine_fx(was: String) -> void:
	if headless or node == null:
		return
	main.play_sfx("stoff", welt(LEINE), -4.0)
	main.play_sfx("kicher" if was == "opa" else "klingel", welt(LEINE), -6.0)
	main.confetti_at(welt(LEINE))
	if daheim() and er:
		er.sagen(tr("Er hat im Regen gestanden und nach Käse gerochen. Ich musste handeln." if was == "opa" else "Geldwäsche? Nein. Geld-WÄSCHE. Mit Seife."), 6.0)


# ---------------------------------------------------------------- Diebesgut

## Host: ein Fund mehr (waschtour, waschraub, Geburtstag). Es fehlt nie wirklich jemandem etwas
func fund(n := 1) -> void:
	var d := daten("wasch")
	var vor := STUFEN.filter(func(s): return int(d.get("funde", 0)) >= s).size()
	d["funde"] = int(d.get("funde", 0)) + n
	main.sync_prog.rpc(main.prog)
	if STUFEN.filter(func(s): return int(d.funde) >= s).size() > vor:
		main._send_team(0, "In Ronnys Bude ist schon wieder kein Platz mehr. Schau mal, was da jetzt herumsteht!")


func fund_name(i: int) -> String:
	return FUNDE[posmod(i, FUNDE.size())]


# ---------------------------------------------------------------- Anziehen

@rpc("any_peer", "call_local", "reliable")
func req_look(k: String, wert: int) -> void:
	var id: int = main._sender()
	if not multiplayer.is_server() or not da(id) or not wert_ok(k, wert):
		return
	var d := daten("wasch")
	var l: Dictionary = d.get("look", {}).duplicate()
	l[k] = wert
	d["look"] = l
	main.sync_prog.rpc(main.prog)
	look_fx.rpc()


static func wert_ok(k: String, wert: int) -> bool:
	var basis := k.trim_suffix("_a")
	if not FAECHER.has(basis):
		return false
	if k == "hut":
		return wert >= -1 and wert <= 10
	if k == "ta":
		return wert >= 0 and wert < FIGUR.TASCHEN.size()
	return L.WERTE.has(k) and wert >= 0 and wert <= int(L.WERTE[k][0])


@rpc("authority", "call_local", "reliable")
func look_fx() -> void:
	if er == null or not daheim() or not er.visible:
		return
	main.play_sfx("stoff", er.global_position, -5.0, randf_range(0.9, 1.2))
	main.chips(er.global_position + Vector3(0, 1.0, 0), Color(1.0, 0.9, 0.6), 8)
	if er.rede <= 0.0 or randf() < 0.3:
		er.sagen(tr(SCHICK.pick_random()), 3.5)


func _namen(k: String) -> Array:
	match k:
		"hut":
			return ["Kein Hut"] + main.look.HUETE
		"bl":
			return L.GESICHT.bl
		"ta":
			return FIGUR.TASCHEN
	return L.STUECKE[k].map(func(s): return s[0])


# ---------------------------------------------------------------- [E]

func target(_pos: Vector3) -> Array:
	if node == null:
		return []
	if leine() != "" and fk.schaut(welt(LEINE + Vector3(0, -0.4, 0)), 4.0, 0.93):
		return ["wb_leine"]
	if fk.schaut(welt(ZUBER + Vector3(0, 0.6, 0)), 3.4, 0.9):
		return ["wb_zuber"]
	if fk.schaut(welt(Vector3(-0.6, 1.3, -0.7)), 4.2, 0.75):
		return ["wb_haus"]
	return []


func prompt(z: Array) -> String:
	match z[0]:
		"wb_leine":
			return "[E] Opa abnehmen" if leine() == "opa" else "[E] Dein Geld abnehmen"
		"wb_zuber":
			return "" if waesche.has("t") else "[E] Axt waschen lassen"
	return "[E] Ronny anziehen"


func use(z: Array) -> void:
	match z[0]:
		"wb_leine":
			req_leine.rpc_id(1)
		"wb_zuber":
			req_axt.rpc_id(1)
		_:
			auf()


func fuellen() -> void:
	var g: Node = main.guistil
	kopf("RONNYS BUDE", icon, "Er zieht alles an, was du aussuchst. Alle sehen es.")
	g.reiter(main.overlay_body, ["Anziehen", "Diebesgut"], tab, func(i): tab = i; main._fill_overlay())
	if tab == 1:
		_diebesgut(g)
		return
	var ra: GridContainer = g.raster(main.overlay_body, 2)
	var l := look()
	for k in FAECHER:
		var na := _namen(k)
		var i: int = int(l.get(k, 0)) + (1 if k == "hut" else 0)
		var dreh := func(r: int): _setz(k, posmod(i + r, na.size()) - (1 if k == "hut" else 0))
		var kn: Array = [["◀", true, dreh.bind(-1)], ["▶", true, dreh.bind(1)]]
		var farbe: Color = Color(1.0, 0.85, 0.5)
		if L.WERTE.has(k + "_a") and (i > 0 or not k in ["ja", "hl"]):
			var f: int = int(l.get(k + "_a", 0))
			farbe = L.FARBEN[f][1] if f > 0 else L.STUECKE[k][i][2]
			kn.append(["Farbe", true, func(): _setz(k + "_a", posmod(f + 1, L.FARBEN.size()))])
		g.kachel(ra, FAECHER[k][1], farbe, FAECHER[k][0], na[clampi(i, 0, na.size() - 1)], kn)


func _setz(k: String, wert: int) -> void:
	req_look.rpc_id(1, k, wert)
	if not multiplayer.is_server():
		var d := daten("wasch")      # sofort zeigen, der Host schickt gleich dasselbe
		d["look"] = d.get("look", {}).merged({k: wert}, true)
	main._fill_overlay()


func _diebesgut(g: Node) -> void:
	var n := funde()
	var naechste: Array = STUFEN.filter(func(s): return s > n)
	g.kachel(main.overlay_body, "wb_haus", g.GOLD, tr("%d Sachen sind ihm zugelaufen") % n, tr("Noch %d, dann wird die Bude wieder voller.") % (int(naechste[0]) - n) if not naechste.is_empty() else tr("Voller geht nicht. Er versucht es trotzdem."), [])
	if n == 0:
		g.hinweis(main.overlay_body, "Noch ist alles ordentlich. Das bleibt nicht so.")
	var zeilen := []
	for i in range(n - 1, maxi(-1, n - 13), -1):
		zeilen.append("• " + tr(fund_name(i)))
	if not zeilen.is_empty():
		absatz("\n".join(zeilen))


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	if node == null:
		return ["waschhaus fehlt"]
	var p: Node3D = main.local_player
	var wo: Vector3 = p.global_position
	var alt: Dictionary = main.prog.get("wasch", {}).duplicate(true)
	var bu: Dictionary = main.buffs.get(1, {}).duplicate()
	var geld: float = main.money
	p.global_position = welt(Vector3(0.6, 0.2, -1.6))
	main.prog["wasch"] = {}
	req_look("ho", 5)
	req_look("ho", 77)
	req_look("ta", 9)
	req_look("hf", 1)
	req_look("hut", 3)
	if daten_().get("look", {}) != {"ho": 5, "hut": 3}:
		f.append("waschhaus look %s" % daten_())
	for k in FAECHER:
		if not ResourceLoader.exists("res://icons/%s.png" % FAECHER[k][1]):
			f.append("waschhaus bild " + FAECHER[k][1])
		if _namen(k).size() < 5:
			f.append("waschhaus namen " + k)
	fund(3)
	if funde() != 3:
		f.append("waschhaus funde")
	var kl: Dictionary = main.prog.get("klima", {}).duplicate()
	main.prog["klima"] = kl.merged({"tage": 5}, true)
	var w := leine()
	req_leine()
	if w != "geld" or main.money <= geld or leine() != "":
		f.append("waschhaus leine %s" % w)
	main.prog["klima"] = kl
	# jedes Kleid passt als ein Netz auf ihn
	for d in [{"hut": 0, "bl": 3, "ob": 6, "ja": 4, "ho": 5, "sc": 1, "ta": 2, "hl": 7}, {"hut": 10, "ho": 8, "ta": 4}]:
		var fi: Node3D = FIGUR.neu(main, node, FIGUR.RONNY.merged(d, true))
		if fi.teile.size() != 6 or fi.teile.Head.mesh.get_surface_count() != 1:
			f.append("waschfigur netz")
		fi.queue_free()
	p.global_position = wo
	main.prog["wasch"] = alt
	main.buffs[1] = bu
	main.money = geld
	return f


func posen() -> void:
	if node == null:
		errichten(false)
	pose("waschhaus_leine", Vector3(2.6, 0.2, 5.6), Vector3(1.6, 1.4, 1.5), 0.0, func():
		main.day_time = 0.45
		main.prog["klima"] = main.prog.get("klima", {}).merged({"tage": 3}, true))
	pose("waschhaus", Vector3(0.4, 0.2, -6.5), Vector3(-0.2, 1.6, 0), 0.0, func():
		main.day_time = 0.45
		daten("wasch")["funde"] = 40)
	pose("waschhaus_nah", Vector3(0.7, 0.2, -3.6), Vector3(0.6, 1.4, -0.6), 0.0, func():
		daten("wasch")["look"] = {"hut": 0, "bl": 1, "ob": 6, "ho": 5, "sc": 10, "ta": 4}
		er.sagen(tr(DAHEIM_S[0]), 30.0))
	main.shot_posen.append(["waschhaus_fenster", func():
		main._pose(welt(Vector3(0.4, 0.2, -3.8)), welt(Vector3(0.4, 1.4, -0.4)), 0.0)
		er.still()
		daten("wasch")["look"] = {"hut": 1, "bl": 3, "ob": 2, "ja": 4, "ho": 8, "sc": 1, "ta": 2}
		auf()
		main.overlay_layer.visible = true
		main.overlay.visible = true
		await get_tree().create_timer(1.0).timeout])
