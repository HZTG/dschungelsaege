extends Node
## Update 166: die neue Runde nach dem Mega-Baum. Ab Saison 2 geht alles schneller (Geld x1,5). Vor dem Start sucht das
## Team Sonderregeln aus (REGELN). Jede macht die Runde lustiger und bringt am Ende 5 goldene Sägeblätter extra.
## Bei 100 % (Mega-Baum, Winterinsel, Sammelbuch) gibt es den verrückten Modus: Riesenköpfe, winzige Äxte, Werfen ohne Ende und
## Affen, die das Camp führen. Man kann ihn jederzeit an- und ausschalten.
## Stand: main.prog.runde {"plan": [], "an": [], "ge": [geschaffte Regeln], "wild": 0}. Der Host entscheidet (req_*).

const REGELN := {
	"affen": ["Die Affen haben die Äxte", "Jeder Affe trägt eine Axt. Sie fällen Bäume in deiner Nähe, das Holz gehört euch.", "affe"],
	"gross": ["Alles doppelt so groß", "Ihr seid halb so groß. Jeder Baum ist plötzlich ein Riese.", "t_zone"],
	"nacht": ["Nur Nacht", "Die Sonne geht nicht mehr auf. Nachts bringt Holz mehr Geld, und die Affen schlafen. Die Helfer machen Nachtschicht.", "st_sternwarte"],
	"tausch": ["Tauschen statt Geld", "Die Sägemühle zahlt nur die Hälfte Geld. Dafür tauscht sie jeden achten Stamm gegen Sachen.", "st_truhe"],
}
const TEMPO := 1.5
const BONUS := 5
const TAUSCH := ["kokos", "melone", "banane", "kohle", "karte", "stuhl"]
const TAUSCH_JE := 8
const Orte := preload("res://runde_orte.gd")
const Gedaechtnis := preload("res://runde_gedaechtnis.gd")
const Orte_Story := preload("res://runde_story.gd")
const CHEFS := {"muehle": "Der Chef-Affe zählt das Geld", "schmiede": "Dieser Affe schärft Äxte. Glaubt er.", "holzlager": "Der Lager-Affe. Er isst das Holz.", "altar": "Der Affen-Weise", "werkstatt": "Er repariert alles. Kaputt."}

var main: Node
var insel: Node
var headless := DisplayServer.get_name() == "headless"
var takt := 0.0
var hieb_t := 0.0
var wurf_t := 0.0
var massen := {}               # peer -> Node3D (Figur und Kamera darin, damit beides kleiner wird)
var aexte: Array = []          # Äxte in den Affenhänden
var chefs: Array = []
var rest := {}                 # Host: peer -> Stämme, die noch zum Tauschen fehlen
var uhr := 0.0
var k_ist := false
var wuchs: Node               # runde_jahr.gd: jede Runde wächst etwas anderes
var chor: Node                # runde_chor.gd: ein Kopf je Runde und die Andenken


func _ready() -> void:
	chor = preload("res://runde_chor.gd").new()
	chor.name = "Chor"
	chor.main = main
	chor.runde = self
	add_child(chor)
	wuchs = preload("res://runde_jahr.gd").new()
	wuchs.name = "Jahr"
	wuchs.main = main
	wuchs.runde = self
	add_child(wuchs)


func bauen() -> void:
	pass


func d() -> Dictionary:
	if not main.prog.get("runde") is Dictionary:
		main.prog["runde"] = {}
	main.prog.runde.merge({"plan": [], "an": [], "ge": [], "wild": 0, "nr": 0, "alt": {}, "andenken": [], "v": 0})
	return main.prog.runde


func an(regel: String) -> bool:
	var r = main.prog.get("runde")
	return r is Dictionary and regel in r.get("an", [])


func wild() -> bool:
	var r = main.prog.get("runde")
	return r is Dictionary and int(r.get("wild", 0)) == 1


# ================================================================ Rechnen (main fragt)

func tempo() -> float:
	return TEMPO if main.season >= 2 else 1.0


## Host, aus verkauf_buchen: Tauschen statt Geld
func verkauf(s: int, n: int, geld: float) -> float:
	if not an("tausch") or n <= 0:
		return geld
	rest[s] = int(rest.get(s, 0)) + n
	var stk := int(rest[s]) / TAUSCH_JE
	rest[s] = int(rest[s]) % TAUSCH_JE
	if stk > 0:
		var was := {}
		for k in mini(stk, 12):
			var it: String = TAUSCH[randi() % TAUSCH.size()]
			was[it] = int(was.get(it, 0)) + 1
		var satz := []
		for it in was:
			main._give(s, it, was[it])
			satz.append("%d %s" % [was[it], tr(main.sache(it, int(was[it])))])
		main._tell(s, "Getauscht: %s" % ", ".join(satz))
	return geld * 0.5


func prozent() -> int:
	return int(main.funktionen.rueckkehr.prozent() + 0.0001)


# ================================================================ Host

@rpc("any_peer", "call_local", "reliable")
func req_plan(regel: String) -> void:
	if not multiplayer.is_server() or not REGELN.has(regel) or not (main.won or main.season >= 2):
		return
	var p: Array = d().plan
	if regel in p:
		p.erase(regel)
	else:
		p.append(regel)
	insel.sync()


@rpc("any_peer", "call_local", "reliable")
func req_wild() -> void:
	if not multiplayer.is_server() or (prozent() < 100 and not wild()):
		return
	d().wild = 0 if wild() else 1
	insel.sync()
	main._send_team(0, "Der verrückte Modus ist an. Haltet eure Köpfe fest!" if wild() else "Der verrückte Modus ist aus. Alles wieder normal. Schade.")


## main.req_prestige: die neue Runde beginnt
func neu() -> void:
	d().an = d().plan.duplicate()
	d().plan = []
	rest = {}
	if main.season >= 2:
		Gedaechtnis.merken(main, d())
		wuchs.wuerfeln()
	_wald_neu()
	insel.sync()
	if not d().an.is_empty():
		main._send_team(0, "In dieser Runde gilt: %s." % ", ".join(d().an.map(func(k): return REGELN[k][0])))


# ---------------------------------------------------------------- Update 181: jede Runde ein anderer Wald

func andenken() -> Array:
	var r = main.prog.get("runde")
	return r.get("andenken", []) if r is Dictionary else []


## Steht das in dieser Runde schon als gefunden im Wald?
func hier_gefunden(art: String) -> bool:
	var e: Node = main.draussen.ecken
	return e.dinge.any(func(n): return n.art == art and e.stand_von(n.z) == 2)


## Host, aus ecken.fertig: Großes und das Ende einer Geschichte bleiben für immer als Andenken
func gefunden(art: String) -> void:
	if Orte.ANDENKEN.has(art) and not art in d().andenken:
		d().andenken.append(art)


## Host: alles im Wald wird neu gemischt. Was gefunden wurde, steht im Runden-Chor. Eigene Zeichen bleiben auf der Karte
func _wald_neu() -> void:
	if main.season < 2:
		return
	var e: Node = main.draussen.ecken
	d().alt[str(main.season - 1)] = {"n": e.zahl_gefunden(), "was": Orte.plan(main.season - 1).map(func(p): return p[0]).filter(func(a): return Orte.ANDENKEN.has(a) and hier_gefunden(a))}
	main.prog["eck"] = {"s": randi() % 1000000000, "m": e.daten().m, "best": maxi(e.zahl_gefunden(), int(e.daten().get("best", 0)))}
	d().nr = main.season
	d().v = 2
	d().orte = Orte.plan(main.season)
	var saison: int = main.season
	await get_tree().create_timer(25.0).timeout
	if main.in_game and main.season == saison:
		main._send_team(0, "Der Wald hat sich verändert! Irgendwo steht etwas Großes, das es vorher nicht gab. Der Runden-Chor am Platz weiß mehr." if saison < 5 else "Der Wald hat sich verändert! Irgendwo steht wieder etwas Großes. Der Runden-Chor am Platz weiß mehr.")
	await get_tree().create_timer(14.0).timeout
	if main.in_game and main.season == saison:
		wuchs.ansagen()
	await get_tree().create_timer(16.0).timeout
	var freunde: int = range(1, main.MAX_ZONE + 1).filter(main.funktionen.zonenleute.ruft).size() if main.in_game and main.season == saison else 0
	if freunde == 1:
		main._send_team(0, "Post für euch! Ein alter Freund braucht euch noch einmal. Wer es ist, steht beim Runden-Chor am Platz.")
	elif freunde > 1:
		main._send_team(0, "Post für euch! %d alte Freunde brauchen euch noch einmal. Wer es ist, steht beim Runden-Chor am Platz." % freunde)


## Host: in Update 179 stand hier noch eine Kuckucksuhr. Wer sie gefunden hat, behält sein Andenken als Kaugummi-Gustav
func _uhr_tauschen() -> void:
	for liste in [d().andenken] + d().alt.values().map(func(a): return a.get("was", [])):
		var i: int = liste.find("uhr")
		if i >= 0:
			liste[i] = "kaugummi"


## Host: ein alter Spielstand mitten in Runde 2 oder später. Nur die neuen Dinge kommen dazu
func _nachholen() -> void:
	var e: Node = main.draussen.ecken
	var arten: PackedStringArray = e.mischen(int(e.daten().get("s", 0)), main.season, e.daten().get("n", []))
	var dazu: Array = Orte.SPAET + (Orte.ERINNERN if int(d().v) < 1 else [])
	for i in arten.size():
		if Orte.NAMEN.has(arten[i]) if int(d().nr) != main.season else arten[i] in dazu:
			e.daten().f.erase(str(i))
			e.daten().x.erase(str(i))
	d().nr = main.season
	d().v = 2
	d().erase("orte")
	insel.sync()


## finale.on_win: Mega-Baum gefällt
func gewonnen() -> void:
	var n := 0
	for r in d().an:
		n += BONUS
		if not r in d().ge:
			d().ge.append(r)
	if n > 0:
		main.blades += n
		main._send_team(0, "Mit Sonderregeln geschafft: %d goldene Sägeblätter extra!" % n)


# ================================================================ Alle

func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty():
		if not massen.is_empty():
			massen.clear()
		return
	uhr += delta
	if an("nacht") and main.day_time > 0.24 and main.day_time < 0.82:
		main.day_time = 0.82
	takt -= delta
	if takt <= 0.0:
		takt = 0.6
		if multiplayer.is_server() and "uhr" in andenken():
			_uhr_tauschen()
			insel.sync()
		if multiplayer.is_server() and main.season >= 2 and (int(d().nr) != main.season or int(d().v) < 2) and e_bereit():
			_nachholen()
		if multiplayer.is_server() and main.season >= 2 and not d().has("erinn"):  # Spielstand aus der Zeit davor
			Gedaechtnis.merken(main, d())
			insel.sync()
		if multiplayer.is_server() and an("affen"):
			_affen_hacken()
		if not headless:
			_aussehen()
	if headless:
		return
	if wild():
		_wild_werfen(delta)
		for i in chefs.size():
			var c: Dictionary = chefs[i]
			c.l.rotation.x = -1.2 + sin(uhr * 9.0 + i) * 0.7
			c.r.rotation.x = -1.2 - sin(uhr * 9.0 + i) * 0.7
			c.n.position.y = absf(sin(uhr * 5.0 + i * 1.3)) * 0.18


func e_bereit() -> bool:
	return main.prog.get("eck", {}).has("s")


func _aussehen() -> void:
	var gr := 0.5 if an("gross") else 1.0
	for p in main.players_node.get_children():
		if not p.model or not p.head:
			continue
		if not massen.has(p.peer_id) or not is_instance_valid(massen[p.peer_id]) or massen[p.peer_id].get_parent() != p:
			if gr == 1.0:
				massen.erase(p.peer_id)
			else:
				var m := Node3D.new()
				m.name = "Mass"
				p.add_child(m)
				p.model.reparent(m, false)
				if p.pivot:
					p.pivot.reparent(m, false)
				massen[p.peer_id] = m
		if massen.has(p.peer_id):
			massen[p.peer_id].scale = Vector3.ONE * gr
		var kopf := 2.3 if wild() else 1.0
		if absf(p.head.scale.x - kopf) > 0.01 and (wild() or k_ist):
			p.head.scale = Vector3.ONE * kopf
			p.tool_pivot.scale = Vector3.ONE * (0.4 if wild() else 1.0)
	k_ist = wild()
	_affen_aexte()
	_chefs()


func _affen_aexte() -> void:
	var soll := an("affen")
	if soll and aexte.is_empty():
		for i in main.monkeys.size():
			var m: Dictionary = main.monkeys[i]
			var a := MeshInstance3D.new()
			a.mesh = main.glb_mesh("res://models/werkzeug.glb", "Tool%d" % (1 + i % 3))
			a.position = Vector3(0, -0.42, 0)
			a.rotation.x = -PI / 2.0
			a.scale = Vector3.ONE * 0.75
			a.visibility_range_end = 60.0
			a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.parts.AffeArmR.add_child(a)
			aexte.append(a)
	elif not soll and not aexte.is_empty():
		for a in aexte:
			if is_instance_valid(a):
				a.queue_free()
		aexte = []


## Host: alle paar Sekunden schlägt der nächste freie Affe für jeden Spieler auf einen Baum
func _affen_hacken() -> void:
	hieb_t -= 0.6
	if hieb_t > 0.0:
		return
	hieb_t = 2.4
	for p in main.players_node.get_children():
		var pp: Vector3 = main._flat(p.global_position)
		var best := -1
		var weit := 26.0
		for i in main.monkeys.size():
			var m: Dictionary = main.monkeys[i]
			if m.state != "wander" or m.hold or bool(m.get("fern", false)):
				continue
			var ab: float = main._flat(m.pos).distance_to(pp)
			if ab < weit:
				weit = ab
				best = i
		if best < 0:
			continue
		var af: Dictionary = main.monkeys[best]
		var baum := -1
		var nah := 9.0
		for t in main._clear_ids(af.pos, 9.0):
			var ab: float = main.tree_pos(t).distance_to(main._flat(af.pos)) - main.tree_r(t)
			if main.t_state[t] == 0 and not main._tz_locked(t) and ab < nah:
				nah = ab
				baum = t
		if baum < 0:
			continue
		if nah > 2.2:
			af.target = main.tree_pos(baum) + (main._flat(af.pos) - main.tree_pos(baum)).normalized() * (main.tree_r(baum) + 1.0) + Vector3(0, af.pos.y, 0)
			af.timer = 5.0
			continue
		af.target = af.pos
		af.timer = 3.0
		affe_haut.rpc(best, baum)
		main._damage_tree(p.peer_id, baum, main.tree_max_hp(baum) * 0.34, af.pos)


@rpc("authority", "call_local", "unreliable")
func affe_haut(i: int, baum: int) -> void:
	if headless or i < 0 or i >= main.monkeys.size() or baum < 0 or baum >= main.t_pos.size():
		return
	var m: Dictionary = main.monkeys[i]
	var zu: Vector3 = main.tree_pos(baum) - main._flat(m.node.global_position)
	m.node.rotation.y = atan2(-zu.x, -zu.z)
	var arm: Node3D = m.parts.AffeArmR
	var tw := create_tween()
	tw.tween_property(arm, "rotation:x", 2.6, 0.18)
	tw.tween_property(arm, "rotation:x", 0.3, 0.1)
	tw.tween_callback(func():
		var wo: Vector3 = main._flat(m.node.global_position) + zu.normalized() * maxf(0.5, zu.length() - main.tree_r(baum)) + Vector3(0, 1.0, 0)
		main.chips(wo, Color(0.7, 0.5, 0.3), 8)
		main.play_sfx("chop", wo, -4.0, 1.3))
	tw.tween_property(arm, "rotation:x", 0.0, 0.3)


## Verrückt: [X] halten wirft die Axt immer wieder, sie kommt von selbst zurück
func _wild_werfen(delta: float) -> void:
	wurf_t -= delta
	if wurf_t > 0.0 or main.handwerk == null or main.local_player == null:
		return
	wurf_t = 0.22
	var h: Node = main.handwerk
	var me: int = main._my_id()
	h.axt_cd_ms = 0
	if multiplayer.is_server():
		h.srv_axt_cd.clear()
	if h.axt.has(me):
		if bool(h.axt[me].stuck):
			h.wurf_taste()
	elif Input.is_action_pressed("werfen") and main.steuert():
		var hit: Dictionary = main.local_player._aim(main.THROW_RANGE)
		if not hit.is_empty() and is_instance_valid(hit.collider) and hit.collider.has_meta("tree_index"):
			h.wurf_taste()


## Verrückt: an den Stationen stehen Affen mit Mütze und haben das Sagen
func _chefs() -> void:
	var lp = main.local_player
	var da: bool = wild() and lp != null and main._flat(lp.global_position).distance_to(main._flat(main.CENTER)) < 130.0
	if not da:
		for c in chefs:
			c.wurzel.queue_free()
		chefs = []
		return
	if not chefs.is_empty():
		return
	for k in CHEFS:
		if not main.station_pos.has(k):
			continue
		var w := Node3D.new()
		main.add_child(w)
		w.global_position = main._flat(main.st_ort(k, Vector3(2.6, 0, -3.0)))
		w.rotation.y = float(main.station_rot.get(k, 0.0))
		var n := Node3D.new()
		w.add_child(n)
		n.scale = Vector3.ONE * 1.35
		var c := {"wurzel": w, "n": n}
		for pn in ["AffeKoerper", "AffeKopf", "AffeArmL", "AffeArmR", "AffeBeinL", "AffeBeinR", "AffeSchwanz"]:
			var mi := MeshInstance3D.new()
			mi.mesh = main.glb_mesh("res://models/affe.glb", pn)
			mi.position = main.glb_pos("res://models/affe.glb", pn)
			n.add_child(mi)
			if pn == "AffeKopf":
				main._monkey_hat(mi).visible = true
				mi.scale = Vector3.ONE * 1.5
			elif pn == "AffeArmL":
				c.l = mi
			elif pn == "AffeArmR":
				c.r = mi
		var l: Label3D = insel.d.schild(CHEFS[k], w, Vector3(0, 2.9, 0), 60, Color(1, 0.9, 0.6))
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.outline_size = 14
		l.visibility_range_end = 16.0
		chefs.append(c)


# ================================================================ Fenster (Ur-Altar und Ende-Seite)

func wahl(body: Node) -> void:
	var g: Node = main.guistil
	var frei: bool = main.won or main.season >= 2
	if frei:
		g.leiste(body, "Sonderregeln für die nächste Runde")
		g.hinweis(body, "Die neue Runde geht schneller: Holz bringt das Anderthalbfache. Jede Regel bringt am Ende %d goldene Sägeblätter extra." % BONUS)
		var r: GridContainer = g.raster(body)
		for k in REGELN:
			var drin: bool = k in d().plan
			var e: Array = REGELN[k]
			g.kachel(r, e[2], g.GOLD if drin else Color(0.6, 0.55, 0.45), ("✓ " if drin else "") + tr(e[0]) + ("  ★" if k in d().ge else ""), e[1], [["Weglassen" if drin else "Aussuchen", true, func(): _druck(k)]], "card_max" if drin else "card")
		if not d().an.is_empty():
			g.hinweis(body, "Jetzt gilt: %s." % ", ".join(d().an.map(func(k): return tr(REGELN[k][0]))))
	g.leiste(body, "100 Prozent")
	var pz := prozent()
	var kv: VBoxContainer = g.spalte(g.kachel(body, "f_pokal", g.GOLD, "%d %% geschafft" % pz, "Bei 100 % geht der verrückte Modus auf: Riesenköpfe, winzige Äxte, Werfen ohne Ende, und die Affen führen das Camp. Was noch fehlt, steht in Opas Notizbuch [J].", [["Ausschalten" if wild() else "Verrückt werden!", pz >= 100 or wild(), func(): _druck("")]], "card_max" if pz >= 100 else "card"))
	g.balken(kv, pz, 100.0, "%d %%" % pz)


func _druck(k: String) -> void:
	if k == "":
		req_wild.rpc_id(1)
	else:
		req_plan.rpc_id(1, k)
	await get_tree().create_timer(0.12).timeout
	if main.overlay_kind in ["altar", "ende"]:
		main._fill_overlay()


# ================================================================ Prüfen

func selbsttest() -> Array:
	var f := []
	var won: bool = main.won
	var saison: int = main.season
	var bl: int = main.blades
	var inv: Dictionary = main.inv.duplicate(true)
	main.prog["runde"] = {}
	main.won = true
	req_plan("tausch")
	req_plan("affen")
	req_plan("affen")
	req_plan("quatsch")
	neu()
	if d().an != ["tausch"] or not d().plan.is_empty() or an("affen"):
		f.append("runde plan %s" % [d()])
	if verkauf(1, 20, 100.0) != 50.0 or int(rest.get(1, 0)) != 4:
		f.append("runde tausch")
	gewonnen()
	if main.blades != bl + BONUS or d().ge != ["tausch"]:
		f.append("runde bonus")
	f.append_array(_selbsttest_wald())
	f.append_array(_selbsttest_gedaechtnis())
	f.append_array(wuchs.selbsttest())
	main.season = 1
	var t1 := tempo()
	main.season = 2
	if t1 != 1.0 or tempo() != TEMPO:
		f.append("runde tempo")
	main.prog["denkmal"] = []
	req_wild()
	if wild() or prozent() >= 100:
		f.append("runde wild zu früh")
	main.prog["denkmal"] = [{}]
	insel.daten().ziel = insel.ort.ZIELE.size()
	req_wild()
	var offen: Array = main.funktionen.rueckkehr.alles().filter(func(e): return int(e[2]) < int(e[3])).map(func(e): return e[1])
	if wild() or not "Erfolge" in offen or "Mega-Baum" in offen or "Winterinsel" in offen or "Zonen" in offen:
		f.append("runde 100 Prozent %s" % [offen])
	var zeit: float = main.day_time
	d().an = ["nacht"]
	main.day_time = 0.5
	_process(0.01)
	if not main.is_night():
		f.append("runde nacht")
	var hw := {"task": "faellen", "mood": 100.0}
	if main._hw_wants_rest(hw):
		f.append("runde nacht: Helfer schlafen")
	d().an = []
	if not main._hw_wants_rest(hw):
		f.append("runde nacht: Helfer schlafen nie")
	main.day_time = zeit
	d().an = []
	main.won = won
	main.season = saison
	main.blades = bl
	main.inv = inv
	return f


func _selbsttest_gedaechtnis() -> Array:
	var stats: Dictionary = main.stats
	var dk = main.prog.get("denkmal")
	main.prog["denkmal"] = [{"s": 1, "w": "Ada", "n": "Ada, Bo", "h": 14.2}]
	main.stats = {"Ada": {"baeume": 40, "laufen": 9000, "schubser": 4, "hutklau": 2}, "Bo": {"baeume": 90}, "_t": {"baeume": 5}}
	main.season = 2
	var a := {}
	Gedaechtnis.merken(main, a)
	main.stats.Ada.baeume = 100
	main.season = 3
	d().merge(a, true)
	Gedaechtnis.merken(main, d())   # nur, was seit der letzten Runde dazukam
	var b: Dictionary = d().erinn
	var s := Gedaechtnis.saetze(main)
	var o := Gedaechtnis.opa(main, int(b.tag))
	main.season = 1
	var f := []
	if a.erinn.l[0][0] != "Bo" or int(a.erinn.b) != 130 or b.l.size() != 1 or b.l[0][1] != 60 or s.size() < 3 or o == "" or (s + [o]).any(func(t): return "%" in t) or not Gedaechtnis.von(main).is_empty():
		f.append("runde gedächtnis %s %s %s" % [a, b, s])
	d().erase("erinn")
	d().erase("stat0")
	main.stats = stats
	main.prog["denkmal"] = dk if dk is Array else []
	return f


func _selbsttest_wald() -> Array:
	var f := []
	var e: Node = main.draussen.ecken
	var eck = main.prog.get("eck")
	var zone: int = main.unlocked_zone
	main.unlocked_zone = main.MAX_ZONE
	var bisher := []
	for r in range(1, 12):
		var p := Orte.plan(r)
		if (r == 1) != p.is_empty() or r > 1 and (p == bisher or p.size() < 6 or Orte.gross(r).any(func(a): return Orte.gross(r).count(a) > 1)):
			f.append("runde plan %d" % r)
		bisher = p
		for saat in range(1, 60) + [160, 999]:
			var a: PackedStringArray = e.mischen(saat, r)
			if a.size() != 50 or a.count("gold") != 1 or a.count("unbekannt") != 1 or a.count("regenbogen") != 2 or p.any(func(q): return a.count(q[0]) != 1 or a.find(q[0]) / e.JE_ZONE != q[1] - 1):
				f.append("runde mischen %d %d" % [r, saat])
	if Orte.gross(2) + Orte.gross(3) + Orte.gross(4) != Orte.GROSS:
		f.append("runde: in drei Runden kommt nicht alles dran")
	f.append_array(_tempo_test())
	main.season = 1
	main.prog["eck"] = {"s": 160}
	e.daten().m.append([1.0, 2.0, "herz", "Test"])
	e.aufstellen(160)
	e.daten().f["3"] = 2
	main.season = 2
	neu()
	if Orte.jetzt(main) != Orte.plan(2) or Orte.zone_von("zapf4", Orte.jetzt(main)) != 20:
		f.append("runde orte aufgeschrieben")
	d().erase("orte")  # so sieht eine Runde aus, die vor dem Update angefangen hat: alles bleibt, wo es war
	if Orte.zone_von("zapf4", Orte.jetzt(main)) != 12 or Orte.plan(2, true).map(func(p): return p[0]) != Orte.plan(2).map(func(p): return p[0]):
		f.append("runde alte orte")
	d().orte = JSON.parse_string(JSON.stringify(Orte.plan(2)))
	if Orte.jetzt(main) != Orte.plan(2):
		f.append("runde orte geladen")
	if int(d().alt["1"].n) != 1 or e.zahl_gefunden() != 0 or e.marken().size() != 1 or int(d().nr) != 2:
		f.append("runde wald neu %s" % [d()])
	for r in [2, 3, 4]:
		main.season = r
		main.prog.eck["f"] = {}
		main.prog.eck["x"] = {}
		e.aufstellen(int(main.prog.eck.s))
		for n in e.dinge.filter(func(q): return Orte.NAMEN.has(q.art)):
			if main.icon_tex("eck_" + n.art) == null:
				f.append("runde bild " + n.art)
			f.append_array(_probe(e, n))
	if d().andenken.size() != Orte.ANDENKEN.size():
		f.append("runde andenken %s" % [d().andenken])
	e._abraeumen()
	main.prog["eck"] = {"s": 5, "f": {}, "x": {}, "m": []}
	d().nr = 0
	main.season = 2
	var i: int = Array(e.mischen(5, 2)).find("kaugummi")
	e.daten().f = {str(i): 2, "49": 2}
	_nachholen()
	d().andenken = ["rad", "uhr"]
	d().alt = {"1": {"n": 3}, "2": {"was": ["uhr"]}}
	_uhr_tauschen()
	if d().andenken != ["rad", "kaugummi"] or d().alt["2"].was != ["kaugummi"]:
		f.append("runde uhr tauschen")
	if e.stand_von(i) != 0 or e.stand_von(49) != 2 or int(d().nr) != 2:
		f.append("runde alter spielstand")
	var neu_i: int = Array(e.mischen(5, 2)).find("museum")
	e.daten().f = {str(i): 2, str(neu_i): 2}   # mitten in Runde 2 kamen die drei Orte dazu
	d().v = 0
	_nachholen()
	if e.stand_von(i) != 2 or e.stand_von(neu_i) != 0 or int(d().v) != 2:
		f.append("runde neue orte im alten stand")
	f.append_array(chor.selbsttest())
	main.unlocked_zone = zone
	main.prog["eck"] = eck if eck != null else {}
	d().nr = 0
	d().alt = {}
	d().andenken = []
	e._abraeumen()
	return f


## Einen Ort bauen und durchspielen, wie es ein Spieler tun würde
func _probe(e: Node, n: Node) -> Array:
	var f := []
	var lp: Node3D = main._player(1)
	if lp == null:
		return f
	var ort: Vector3 = lp.global_position
	lp.global_position = n.welt(Vector3(0, 0.2, -3.4))
	e.errichten(n.z)
	n.bild(0.1)
	n.physik(0.1)
	if n.node.get_child_count() < 3:
		f.append("runde bau " + n.art)
	if n.art in ["zapf4", "suppe4", "loch4"]:
		for q in e.dinge:  # das Ende geht erst, wenn vorne alles gefunden ist
			if q.art.left(-1) == n.art.left(-1) and q != n:
				e.daten().f.erase(str(q.z))
		n.ms = {}
		n.bitte(1, "tipp", 0)
		if n.x() != 0 or n._fehlt() < 0:
			f.append("runde ende zu früh " + n.art)
		for q in e.dinge:
			if q.art.left(-1) == n.art.left(-1) and q != n:
				e.daten().f[str(q.z)] = 2
	var was: Array = {"kaugummi": ["", 0], "rad": ["kurbel", 4], "rakete": ["holz", 3], "theater": ["vorhang", 1], "klang": ["glocke", 1], "nuss": ["hebel", 3], "museum": ["tipp", 4], "kenner": ["", 0]}.get(n.art, ["tipp", 3])
	if n.art == "klang":
		lp.global_position = n.welt(Vector3(0, 9.3, -1.9))
	if n.art == "kaugummi":
		for k in 4:  # einmal die falsche Farbe, dann drei richtige
			n.ms = {}
			n.bitte(1, "kugel", (n.wunsch + 1) % 3 if k == 0 else n.wunsch)
			for i in 6:
				n.lauf(0.5)
			if n.satt != k:
				f.append("runde gustav satt %d nach %d" % [n.satt, k + 1])
		if n.gut_von != [1]:
			f.append("runde gustav beschenkt %s" % [n.gut_von])
	if n.art == "kenner":
		for k in 4:  # einmal falsch, dann dreimal richtig
			n.ms = {}
			n.warte = 0.0
			var fr: Array = n.frage()
			if fr[1].size() != 3 or fr[1][0] == fr[1][1] or fr[1][1] == fr[1][2] or fr[1][0] == fr[1][2]:
				f.append("runde kenner %s" % [fr])
			n.bitte(1, "tipp", (int(fr[2]) + int(k == 0)) % 3)
			if n.nr_frage != k:
				f.append("runde kenner frage %d nach %d" % [n.nr_frage, k])
	for i in was[1]:
		n.ms = {}
		n.bitte(1, was[0], i)
	if n.art == "rad":
		if n.v <= 0.2:
			f.append("runde rad dreht nicht")
		lp.global_position = n.welt(Vector3(0, 9.6, 0))
	for i in 80:
		n.lauf(0.5)
		n.bild(0.02)
	if e.stand_von(n.z) != 2:
		f.append("runde nicht gefunden " + n.art)
	var inv: Dictionary = main.inv.get(1, {}).duplicate(true)
	if Orte.ANDENKEN.has(n.art):  # am selben Tag gibt es nichts mehr
		if n is Orte_Story:
			n.ms = {}
			n.bitte(1, "tipp", 0)
		else:
			n.geschenk(1, "kokos", 1, "")
		if main.inv.get(1, {}) != inv:
			f.append("runde zwei geschenke " + n.art)
	n.zeigen()
	e.abreissen(n.z)
	lp.global_position = ort
	return f


func posen(sp: Array) -> void:
	sp.append(["winter_regeln", func():
		insel._ende_see()
		main.won = true
		d().plan = ["affen", "gross"]
		main._pose(main.SPAWN, main._flat(main.CENTER), 0.0)
		main.upgf.mehr = true            # die Regeln stehen auf dem großen Blatt
		main.open_overlay("altar")
		await get_tree().create_timer(0.8).timeout])
	sp.append(["runde2_banner", func():
		main.open_overlay("")
		main.won = false
		main.season = 2
		main.unlocked_zone = 6
		main.day_time = 0.45
		main.prog["waechter"] = 7
		main.prog["rxp"] = main.runden_xp(8)
		main._pose(main.SPAWN, main._flat(main.CENTER), 0.0)
		main.prog["kap"] = {"n": 5, "r": 1, "wahl": {"0": 0, "1": 0, "2": 0, "3": 0, "4": 0}}
		main.meld.schlange.clear()
		main.funktionen.kapitel.nochmal_fx(0)
		for i in 60:  # was gerade steht, darf erst ausreden
			await get_tree().create_timer(0.5).timeout
			if str(main.meld.jetzt.get("titel", "")).begins_with("KAPITEL"):
				break
		await get_tree().create_timer(0.7).timeout])
	sp.append(["runde2_hecke", func():
		main._rebuild_zone_stuff(6)
		var m: Vector3 = main._at_q(-PI / 2, main.ZR[6])
		main._pose(main._at_q(-PI / 2, main.ZR[6] - 5.0) + Vector3(0, 0.5, 0), m, 0.1)
		main.zonen.sofort(m)
		await get_tree().create_timer(9.0).timeout])
	sp.append(["winter_wild", func():
		main.open_overlay("")
		main.day_time = 0.5
		d().wild = 1
		d().an = ["affen"]
		main._pose(main.st_ort("muehle", Vector3(0.4, 0.3, -8.5)), main.st_ort("muehle", Vector3(1.6, 0, 0)), -0.03)
		main.local_player.toggle_view()
		await get_tree().create_timer(2.0).timeout])
	sp.append(["winter_gross", func():
		d().wild = 0
		d().an = ["gross"]
		main.local_player.global_position = main._at_q(1.2, 120.0) + Vector3(0, 0.5, 0)
		await get_tree().create_timer(2.5).timeout])


## runde_tempo.gd: Runde 1 bleibt, wie sie war, und jede spätere Runde verlangt mehr als die davor
func _tempo_test() -> Array:
	var f := []
	var vor := [main.season, main.tool_level, main.bag_level, main.mill_level, main.prog.get("lvl", 0), main.prog.get("rxp"), main.unlocked_zone]
	main.tool_level = 0
	main.bag_level = 3
	main.mill_level = 3
	main.unlocked_zone = 1
	main.prog["lvl"] = 6
	main.prog["rxp"] = 0.0
	var preise := func(): return [main.tool_price(), main.bag_price(), main.mill_price()]
	main.season = 1
	var eins: Array = preise.call()
	var soll := 0.0
	for l in main.tool_ziel(0):
		soll += 90.0 * pow(1.62, l)
	if absf(eins[0] - soll * main.TOOL_AUFSCHLAG) > 0.1 or absf(eins[1] - 70.0 * pow(1.55, 3)) > 0.1 or absf(eins[2] - 140.0 * pow(1.6, 3)) > 0.1:
		f.append("runde 1 preise %s" % [eins])
	if range(2, 26).any(func(z): return main.lvl_fehlt(z) != maxi(0, 2 * (z - 1) - 7)):
		f.append("runde 1 hecken")
	var xp := 0.0
	for r in range(2, 9):
		main.season = r
		main.prog["rxp"] = 0.0
		var p: Array = preise.call()
		if main.weg_level() != 1 or main.lvl_fehlt(2) != 1 or main.runden_xp(48) <= xp or range(3).any(func(i): return absf(p[i] / eins[i] - 20.0 * (r - 1)) > 0.01):
			f.append("runde %d tempo %s" % [r, p])
		xp = main.runden_xp(48)
		main.prog["rxp"] = xp - 1.0
		if main.lvl_fehlt(25) != 1 or main.runden_fehlt(25) != 1:
			f.append("runde %d fehlt" % r)
		main.prog["rxp"] = xp
		if main.lvl_fehlt(25) != 0:
			f.append("runde %d hecke 25" % r)
	main.season = vor[0]
	main.tool_level = vor[1]
	main.bag_level = vor[2]
	main.mill_level = vor[3]
	main.prog["lvl"] = vor[4]
	main.prog["rxp"] = vor[5]
	if vor[5] == null:
		main.prog.erase("rxp")
	main.unlocked_zone = vor[6]
	return f
