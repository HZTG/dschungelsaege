extends Node
## Update 217: Ronnys Familie kommt zu Besuch. Fünf Waschbären, jeder mit eigenem Kopf:
## - Mama Gisela räumt auf und schickt alle Hände waschen (du bist danach schneller)
## - Cousin Klemm plant alles und hat für alles ein Formular (du bekommst eine Banane, mit Antrag)
## - Cousin Klau klaut aus Versehen, sogar deinen Hut, und bringt ihn zurück ("Reflex.")
## - Cousin Dieter hat Hunger, versteht nichts und hält sein Schild verkehrt herum (halber Keks: doppelt so stark)
## - Baby Flitzi will auf deinem Rücken reiten
## Sie sind jeden dritten Camp-Tag da und immer, wenn Ronny Geburtstag feiert. Das ist jeden vierten Tag, "zum fünften Mal in diesem Monat".
## Geburtstag: fünf Kerzen, jeder bläst eine aus. Danach Kuchen für alle, und Ronny packt ein Geschenk aus, das er sich selbst geklaut hat.
## Host: prog.wasch.kerzen (noch an), prog.wasch.feier (Camp-Tag, an dem fertig gefeiert ist). Alles andere rechnet jeder Rechner selbst.

const FIGUR := preload("res://waschfigur.gd")
const GL := "res://models/wasch217.glb"
const TORTE := Vector3(1.0, 0, -1.35)
const KERZEN := 5
const RITT_S := 45.0
## Schlüssel: [Name, Aussehen, Platz vor der Bude, Blick, Größe, was er so macht, [E], Sprüche]
const LEUTE := {
	"gisela": ["Mama Gisela", {"ob": 2, "ob_a": 11, "ja": 0, "ho": 5, "ho_a": 10, "sc": 5, "hl": 4, "hut": 10, "ta": 4, "tr": 2, "kb": 72}, Vector3(-3.0, 0, -2.0), 0.5, 1.0, "", "[E] Mama Gisela die Hände zeigen",
		["Hier sieht es aus wie bei Waschbären!", "Ronny! Hast du gegessen? Hast du BEZAHLT?", "Wer hat dir den Hut erlaubt?", "Bei uns zu Hause klauen wir ordentlich. Nach Farben."]],
	"klemm": ["Cousin Klemm", {"ob": 7, "ob_a": 15, "ja": 5, "ho": 0, "ho_a": 18, "sc": 0, "bl": 2, "hl": 7, "tr": 2, "ta": 0, "kl": 90, "kg": 70}, Vector3(1.75, 0, -1.95), 0.9, 1.0, "malt", "[E] Bei Klemm einen Antrag stellen",
		["Der Plan ist gut. Die Ausführenden nicht.", "Schritt 1: Nichts sagen. Mist.", "Ich habe eine Liste. Und eine Liste der Listen.", "Dieter! Das ist mein Stift. Man isst ihn nicht."]],
	"klau": ["Cousin Klau", {"ob": 2, "ho": 0, "sc": 1, "bl": 7, "ta": 3, "hut": -1, "tr": 2, "ja": 0, "kb": 25, "kg": 25}, Vector3(-1.2, 0, -2.3), -0.2, 1.0, "", "[E] Klau die Hand geben",
		["Schöne Taschen hast du. Offen, oder?", "Ich war es nicht. Was war es denn?", "Halt mal kurz. Danke. Meins.", "Ich kann jederzeit aufhören. Deine Uhr?"]],
	"dieter": ["Cousin Dieter", {"ob": 9, "ho": 9, "sc": 10, "hut": 8, "tr": 2, "ja": 0, "kb": 100, "ta": 0}, Vector3(0.1, 0, -2.4), 0.1, 1.08, "isst", "[E] Mit Dieter teilen",
		["HUNGER", "Was steht auf meinem Schild?", "Ich bin der Plan, oder?", "Kann man das essen? Zu spät."]],
	"kruemel": ["Baby Flitzi", {"ob": 1, "ho": 8, "sc": 6, "hut": 9, "tr": 2, "ja": 0, "ta": 0}, Vector3(1.0, 0, -3.3), 0.0, 0.52, "", "[E] Flitzi huckepack nehmen",
		["HOCH! HOCH! HOCH!", "Nochmal!", "Ich bin schon fast zwei!", "Hab Pipi."]],
}
const GESCHENKE := ["Ein Pömpel! Den hatte ich mir selbst geklaut!", "Socken. Meine eigenen. Von gestern.", "Leeres Papier! Das Beste kommt zum Schluss!", "Ein Stein. Er sieht aus wie Dieter. Danke, Dieter.", "Ein Gutschein: Einmal nicht geklaut werden."]

var main: Node
var fk: Node
var headless := DisplayServer.get_name() == "headless"
var da := {}                  # Schlüssel -> Figur
var torte: Node3D
var kerzen_n: MeshInstance3D
var act := {}                 # Schlüssel -> {was, t, id}: was eine Figur gerade tut
var ritt := {}                # Flitzi sitzt auf: {id, t}
var spruch_t := 3.0
var probe := ""               # Kontrollbild und Prüfung: "besuch" oder "feier"


func haus() -> Node:
	return fk.waschhaus


func tag() -> int:
	return haus().tag()


func geburtstag() -> bool:
	return probe == "feier" or probe == "" and posmod(tag(), 4) == 1


func besuch() -> bool:
	return probe != "" or posmod(tag(), 3) == 2 or posmod(tag(), 4) == 1


func gefeiert() -> bool:
	return int(haus().daten_().get("feier", -1)) == tag()


func kerzen() -> int:
	var d: Dictionary = haus().daten_()
	return 0 if gefeiert() else (int(d.get("kerzen", KERZEN)) if int(d.get("ktag", -1)) == tag() else KERZEN)


func bauen() -> void:
	pass


func _process(delta: float) -> void:
	if not main.in_game or haus() == null or haus().node == null:
		return
	if ritt.has("t"):
		_reiten(delta)
	for k in act.keys():
		act[k].t += delta
	if headless:
		return
	var nah: bool = besuch() and fk.nah(haus().node, 38.0) and not fk.waschraub.laeuft()
	if not nah:
		if not da.is_empty() and not ritt.has("t"):
			for k in da:
				da[k].queue_free()
			da = {}
			act = {}
		if torte:
			torte.visible = false
		return
	_torte()
	if da.size() < LEUTE.size():       # je Bild einer, dann ruckelt nichts
		var k: String = LEUTE.keys()[da.size()]
		var e: Array = LEUTE[k]
		da[k] = FIGUR.neu(main, haus().node, FIGUR.RONNY.merged({"sc_a": 0, "ja_a": 0}, true).merged(e[1], true), e[2], e[3], e[4])
		da[k].schild.kopfueber = k == "dieter"
		if k in ["klau", "kruemel", "gisela"]:   # die drei laufen vor dem Haus umher
			main.laufregel.dazu(da[k], 1.0, {"aus": func(): return act.has(k) or k == "kruemel" and ritt.has("t")})
		return
	spruch_t -= delta
	if spruch_t < 0.0:
		spruch_t = randf_range(4.5, 8.0)
		var k: String = LEUTE.keys().pick_random()
		if da[k].rede <= 0.0 and not act.has(k) and fk.nah(haus().node, 14.0) and main.overlay_kind == "" and not haus().ruhig():
			da[k].sagen(tr(LEUTE[k][7].pick_random()), 4.5)
	for k in da:
		if not (k == "kruemel" and ritt.has("t")):
			_figur(k, da[k], delta)


func _figur(k: String, f: Node3D, delta: float) -> void:
	var e: Array = LEUTE[k]
	var was: String = e[5]
	var platz: Vector3 = haus().welt(e[2])
	var a: Dictionary = act.get(k, {})
	var p: Node3D = main._player(int(a.id)) if a.has("id") else null
	if a.has("id") and (p == null or a.t > float(a.s)):
		act.erase(k)
		a = {}
	if not a.is_empty():
		match k:
			"klau":      # mit deinem Hut einmal ums Haus und zurück
				var w: float = a.t * 1.5
				var ziel: Vector3 = haus().welt(Vector3(cos(w) * 4.0, 0, -4.2 + sin(w) * 1.6)) if a.t < 5.0 else p.global_position + (f.global_position - p.global_position).normalized() * 1.1
				f.geh(ziel, 5.5, delta)
				was = "traegt"
				if a.t > 6.2 and not a.has("ab"):
					a["ab"] = true
					f.sagen(tr("Hier, dein Hut. War ein Reflex."), 3.0)
			"gisela":
				f.geh(p.global_position + (f.global_position - p.global_position).normalized() * 0.95, 4.0, delta)
				f.schau(p.global_position, delta)
				was = "waescht"
				if fmod(a.t, 0.45) < delta:
					main.chips(p.global_position + Vector3(0, 1.2, 0), Color(0.93, 0.97, 1.0), 9)
					main.play_sfx("blubber", p.global_position, -9.0, randf_range(1.0, 1.4))
			"dieter":
				f.schau(p.global_position, delta)
				was = "isst"
			"klemm":
				f.schau(p.global_position, delta)
				was = "malt"
		f.bewegen(delta, was)
		return
	if k == "kruemel":     # rennt im Kreis, bis ihm schwindlig ist
		var w := Time.get_ticks_msec() * 0.0011
		if fmod(w, 9.0) < 6.0 and f.rede <= 0.0:
			f.geh(platz + Vector3(cos(w * 2.0), 0, sin(w * 2.0)) * 1.0, 2.6, delta)
		f.bewegen(delta, "tanzt" if f.rede <= 0.0 and fmod(w, 9.0) >= 6.0 else "")
		return
	if not f.geh(platz, 2.4, delta):
		f.bewegen(delta, "")
		return
	if fk.nah(f, 7.0) and k != "klemm":
		f.schau(main.local_player.global_position, delta)
	else:
		f.rotation.y = lerp_angle(f.rotation.y, PI + e[3] if k == "klemm" else e[3], minf(1.0, delta * 3.0))
	f.bewegen(delta, "tanzt" if geburtstag() and gefeiert() and k != "dieter" else was)


# ---------------------------------------------------------------- Flitzi reitet

func _reiten(delta: float) -> void:
	ritt.t += delta
	var p: Node3D = main._player(int(ritt.id))
	if p == null or ritt.t > RITT_S or haus().node == null:
		if p and p == main.local_player:
			main.notify_local(tr("Flitzis Schild: \"NOCHMAL! NOCHMAL! NOCHMAL!\""))
		if da.has("kruemel") and is_instance_valid(da.kruemel):
			da.kruemel.position = LEUTE.kruemel[2]
			da.kruemel.rotation = Vector3.ZERO
		ritt = {}
		return
	if headless or not da.has("kruemel"):
		return
	var f: Node3D = da.kruemel
	f.visible = not (p == main.local_player and p.first_person)
	f.global_position = p.global_position + Vector3(0, 0.55, 0) + Basis(Vector3.UP, p.yaw) * Vector3(0, 0, 0.42)
	f.rotation.y = p.yaw - (haus().node as Node3D).rotation.y
	f.bewegen(delta, "winkt")
	f.teile.LegL.rotation.x = 1.4
	f.teile.LegR.rotation.x = 1.4
	if fmod(ritt.t, 9.0) < delta:
		var satz: String = tr(["SCHNELLER!", "Hü, Holzpferd!", "Von hier oben bist du kahl.", "Ich bin der König der Bäume!", "Links! Nein, das andere Links!"][int(ritt.t / 9.0) % 5])
		main.play_sfx("quiek", f.global_position, -7.0, 1.4)
		f.still()
		if p == main.local_player:   # als Meldung: über dem Spieler soll nichts schweben
			main.notify_local(tr("Flitzi auf deinem Rücken hält dir ein Schild vor die Nase: \"%s\"") % satz)


# ---------------------------------------------------------------- Geburtstag

func _torte() -> void:
	if not geburtstag():
		if torte:
			torte.visible = false
		return
	if torte == null:
		torte = Node3D.new()
		torte.position = TORTE
		haus().node.add_child(torte)
		fk.teil(torte, "wasch217", "WbTorte", Vector3.ZERO)
		kerzen_n = fk.teil(torte, "wasch217", "WbKerzen", Vector3.ZERO)
	torte.visible = true
	kerzen_n.visible = kerzen() > 0
	kerzen_n.scale = Vector3(1, 1.0 + 0.012 * sin(Time.get_ticks_msec() * 0.02), 1)


@rpc("any_peer", "call_local", "reliable")
func req_kerze() -> void:
	var id: int = main._sender()
	if not multiplayer.is_server() or not haus().da(id) or not geburtstag() or gefeiert():
		return
	var d: Dictionary = haus().daten("wasch")
	var n := kerzen() - 1
	d["ktag"] = tag()
	d["kerzen"] = n
	if n > 0:
		main.sync_prog.rpc(main.prog)
		kerze_fx.rpc(id, n, 0)
		return
	d["feier"] = tag()
	d["feste"] = int(d.get("feste", 0)) + 1
	haus().fund(1)
	for p in main.players_node.get_children():     # Kuchen für alle, die da sind
		if haus().da(p.peer_id, 16.0):
			fk.buff(p.peer_id, "sauber", 180.0)
			fk.buff(p.peer_id, "power", 120.0)
	main._send_team(0, tr("Ronny ist wieder ein Jahr älter, zum %d. Mal in diesem Monat. Kuchen macht euch stärker und schneller!") % (4 + int(d.feste)))
	kerze_fx.rpc(id, 0, randi() % GESCHENKE.size())


@rpc("authority", "call_local", "reliable")
func kerze_fx(id: int, n: int, nr: int) -> void:
	if headless or torte == null:
		return
	var wo: Vector3 = torte.global_position + Vector3(0, 1.5, 0)
	main.play_sfx("pusten", wo, -3.0, 1.2)
	main.chips(wo, Color(0.85, 0.85, 0.9), 8)
	var er: Node3D = haus().er
	if n > 0:
		if er and haus().daheim():
			er.sagen(tr(["Noch %d. Und bitte ohne Spucke.", "Noch %d! Wer spuckt, isst den Rand.", "%d Kerzen noch. Ich werde ja so alt."].pick_random()) % n, 4.0)
		return
	main.play_sfx("fanfare", wo, -4.0)
	main.play_sfx("applaus", wo, -6.0)
	main.confetti_at(wo + Vector3(0, 1.0, 0))
	if er and haus().daheim():
		er.sagen(tr(GESCHENKE[nr]), 7.0)
	for k in da:
		if k != "kruemel":
			da[k].sagen(tr({"gisela": "Mein Kleiner! Schon wieder groß!", "klemm": "Geburtstag Nummer fünf. Abgehakt.", "klau": "Ich habe die Schleife genommen.", "dieter": "KUCHEN"}[k]), 6.0)


# ---------------------------------------------------------------- [E]

func target(_pos: Vector3) -> Array:
	if da.is_empty() or haus().node == null or ritt.get("id", 0) == main._my_id():
		return []
	if geburtstag() and not gefeiert() and fk.schaut(haus().welt(TORTE + Vector3(0, 1.3, 0)), 3.6, 0.88):
		return ["wb_torte"]
	for k in da:
		if not act.has(k) and not (k == "kruemel" and ritt.has("t")) and is_instance_valid(da[k]) and fk.schaut(da[k].global_position + Vector3(0, 1.2 * LEUTE[k][4], 0), 3.2, 0.9):
			return ["wb_fam", k]
	return []


func prompt(z: Array) -> String:
	return "[E] Kerze auspusten" if z[0] == "wb_torte" else LEUTE[z[1]][6]


func use(z: Array) -> void:
	if z[0] == "wb_torte":
		req_kerze.rpc_id(1)
	else:
		req_fam.rpc_id(1, z[1])


@rpc("any_peer", "call_local", "reliable")
func req_fam(k: String) -> void:
	var id: int = main._sender()
	if not multiplayer.is_server() or not LEUTE.has(k) or not besuch() or not haus().da(id) or act.has(k) or k == "kruemel" and ritt.has("t"):
		return
	var frei: bool = fk.heute_frei(id, "wasch_" + k, 1)
	fam_fx.rpc(id, k, frei)
	if not frei:
		return
	fk.heute_plus(id, "wasch_" + k)
	match k:
		"gisela":
			fk.buff(id, "sauber", 240.0)
		"klemm":
			main._give(id, "banane", 2)
		"dieter":
			fk.buff(id, "power", 90.0)
		"klau":
			main._give(id, ["kokos", "melone", "honig"].pick_random(), 1)
		"kruemel":
			fk.buff(id, "bonbon", 120.0)


@rpc("authority", "call_local", "reliable")
func fam_fx(id: int, k: String, frei: bool) -> void:
	var ich: bool = id == main._my_id()
	if k == "kruemel":
		ritt = {"id": id, "t": 0.0}
		if ich and frei:
			main.notify_local("Flitzi lenkt an deinen Ohren. Du läufst schneller.")
		return
	act[k] = {"id": id, "t": 0.0, "s": {"klau": 8.0, "gisela": 4.0}.get(k, 4.0)}
	if headless or not da.has(k):
		return
	var f: Node3D = da[k]
	var satz: String = {"gisela": "Hände! Ohren! Und DAS nennst du sauber?", "klemm": "Antrag auf Banane, dreifach. Genehmigt.", "klau": "Freut mich! Äh. Tschüss!", "dieter": "Halber Keks für dich. Die andere Hälfte auch. Mist."}[k] if frei else {"gisela": "Du glänzt schon. Geh dich schmutzig machen.", "klemm": "Der Schalter öffnet morgen wieder.", "klau": "Deine Taschen sind schon leer. Peinlich.", "dieter": "Ich habe dich vergessen. Hallo!"}[k]
	f.sagen(tr(satz), 4.0)
	main.play_sfx({"gisela": "stoff", "klemm": "papier", "klau": "huiii", "dieter": "schluck"}[k], f.global_position, -5.0)
	if ich and frei:
		main.notify_local({"gisela": "Frisch geschrubbt! Du läufst schneller.", "klemm": "Klemm gibt dir zwei Bananen und eine Quittung.", "klau": "Klau hat dir etwas in die Tasche gesteckt. Es gehört vielleicht jemandem.", "dieter": "Dieter teilt seinen Keks. Du haust jetzt doppelt so stark zu."}[k])


# ---------------------------------------------------------------- Prüfen

func innen_check() -> Array:
	return []


func selbsttest() -> Array:
	var f := []
	var p: Node3D = main.local_player
	var wo: Vector3 = p.global_position
	var alt: Dictionary = main.prog.get("wasch", {}).duplicate(true)
	var bu: Dictionary = main.buffs.get(1, {}).duplicate()
	var iv: Dictionary = main.inv.get(1, {}).duplicate()
	var tl: Dictionary = main.prog.get("tag_limit", {}).duplicate(true)
	p.global_position = haus().welt(Vector3(0.6, 0.2, -2.6))
	main.prog["wasch"] = {}
	probe = "feier"
	for i in KERZEN:
		if gefeiert():
			f.append("waschbande zu früh fertig")
		req_kerze()
	if not gefeiert() or haus().funde() != 1 or not main._srv_buff(1, "power"):
		f.append("waschbande geburtstag %s" % haus().daten_())
	req_kerze()
	if haus().funde() != 1:
		f.append("waschbande feiert doppelt")
	main.prog.erase("tag_limit")
	var ba := int(main.inv.get(1, {}).get("banane", 0))
	req_fam("klemm")
	act = {}
	req_fam("klemm")
	req_fam("niemand")
	if int(main.inv.get(1, {}).get("banane", 0)) != ba + 2:
		f.append("waschbande banane")
	act = {}
	req_fam("kruemel")
	if int(ritt.get("id", 0)) != 1:
		f.append("waschbande ritt")
	ritt = {}
	probe = ""
	p.global_position = wo
	main.prog["wasch"] = alt
	main.prog["tag_limit"] = tl
	main.buffs[1] = bu
	main.inv[1] = iv
	return f


func posen() -> void:
	var h: Node = haus()
	h.pose("waschbande", Vector3(0.3, 0.2, -7.2), Vector3(0.0, 1.5, 0), 0.0, func():
		probe = "feier"
		main.day_time = 0.45
		h.daten("wasch")["funde"] = 40)
	h.pose("waschbande_schilder", Vector3(0.4, 0.2, -5.6), Vector3(0.0, 1.8, 0), 0.0, func():
		for k in da:
			da[k].sagen(tr(LEUTE[k][7][0]), 60.0))
