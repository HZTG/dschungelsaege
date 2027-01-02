extends Node
const FIGUREN := preload("res://figuren.gd")
## Update 125 Museum: ein offenes Steinhaus im Camp. Drei Sammlungen, alles sichtbar in der Welt:
## - Fossilien & Steine (Vitrine links) und Fundstücke (Vitrine rechts): beim Kurator oder an der Vitrine [E] spenden.
##   Jedes Stück liegt dann unter Glas, Lücken sind dunkle Schatten mit "???"-Schild.
## - Seltene Hölzer (Wand hinten): Holzscheiben füllen sich von allein, sobald ihr die Sorte das erste Mal fällt.
## - Besucher schlendern durch und schauen sich die Stücke an (mehr Stücke = mehr Besucher).
## - Jede vollständige Sammlung: +5 % Geld fürs Team für immer. Jede Spende: Finderlohn.
## - Update 159: zwölf Funde aus dem Wald auf Baumstumpf-Sockeln rund um die Mitte, mit lustigen Schildern. Was fehlt, steht als Schatten da.
##   Entdeckungen rufen auf dem Host fund("feder", peer, ort); beim Fällen taucht in der richtigen Zone selten auch so ein Stück auf.
## Daten: main.prog.museum {stuecke: [item, ...], funde: [id, ...]}. Hölzer aus main.prog.book ("holz_<zone>").

var main: Node
var fk: Node
var headless := DisplayServer.get_name() == "headless"

const PLATZ := AABB(Vector3(-6.3, 0.1, -7.0), Vector3(12.6, 4.6, 12.2))  # Haus + Platz vor dem Eingang (-Z)
const SAMMLUNGEN := {
	"fossil": {"name": "Fossilien & Steine", "stuecke": ["fossil", "relikt", "obsidian", "bernstein", "kristall", "eiskristall"]},
	"fund": {"name": "Fundstücke", "stuecke": ["ente", "sporen", "goldpilz", "juwel", "seite"]},
	"holz": {"name": "Seltene Hölzer", "stuecke": ["Ebenholz", "Feuerholz", "Kristallholz", "Mondholz", "Goldholz", "Sternholz", "Regenbogenholz", "Mammutholz"]},
}
const MODELL := {"fossil": ["inseln", "FossilItem", 0.9], "bernstein": ["minen", "ItemBernstein", 1.6], "obsidian": ["vulkan", "Obsidian", 0.75],
	"kristall": ["minen", "ItemKristall", 1.2], "eiskristall": ["inseln", "Eiskristall", 1.0], "relikt": ["minen", "ItemRelikt", 1.2],
	"ente": ["auftraege", "Ente", 0.6], "sporen": ["inseln", "Sporen", 0.8], "goldpilz": ["welt", "Goldpilz", 0.9], "juwel": ["fruechte", "Juwel", 0.85]}
const WO := {"fossil": "Versteinerter Wald (Insel)", "bernstein": "Minen", "obsidian": "Vulkan", "kristall": "Minen, Kristalladern",
	"eiskristall": "Schneeberg (Insel)", "relikt": "Minen, Zwergengruft", "ente": "Angeln", "sporen": "Riesenpilzwald (Insel)",
	"goldpilz": "selten im Wald", "juwel": "Tempel und Steinbäume", "seite": "Opas Tagebuchseiten im Wald"}
const BONUS_JE := 0.05
const LOHN := 1.5
const KURATOR := Vector3(0, 0, 4.05)
const GANG := [Vector3(-3.25, 0, -2.0), Vector3(-3.25, 0, 0.5), Vector3(-3.0, 0, 2.3), Vector3(3.0, 0, 2.3), Vector3(3.25, 0, 0.7), Vector3(3.25, 0, -1.8),
	Vector3(1.6, 0, -3.75), Vector3(-1.6, 0, -3.75)]  # Rundgang um die Sockel, immer zum Nachbarn
## Funde: id -> [Name, Schild, ab Zone]. Modell: funde.glb, Fund_<id>. Der erste steht groß in der Mitte.
const FUNDE := {
	"schuh": ["Riesenholzschuh", "Größe 98. Der zweite wird noch gesucht. Der Besitzer auch.", 20],
	"saege": ["Opas alte Zugsäge", "Hat zwei Griffe. Opa sagt: Der andere war immer schuld.", 1],
	"loeffel": ["Verbogener Löffel", "Die Suppe war stärker.", 2],
	"laterne": ["Rostige Laterne", "Geht nie aus. Sie ging aber auch noch nie an.", 3],
	"kuckuck": ["Uhr ohne Kuckuck", "Der Kuckuck hat gekündigt.", 4],
	"feder": ["Riesenfeder", "Der Vogel fliegt jetzt etwas schief.", 5],
	"muecke": ["Mücke im Harz", "Sie wollte nur ganz kurz gucken.", 6],
	"flasche": ["Flaschenpost", "Auf dem Zettel steht: Bitte Flasche zurückbringen.", 8],
	"gebiss": ["Hölzernes Gebiss", "Jemand kaut seitdem nur noch Brei.", 10],
	"kompass": ["Sturer Kompass", "Zeigt immer genau zum Mittagessen.", 12],
	"helm": ["Zwergenhelm", "Passt auf jedes Ei. Sonst auf nichts.", 14],
	"fuss": ["Großer Fußabdruck", "Keiner weiß, von wem. Aber er war barfuß.", 17],
}
## Geheime Orte im Wald (ecken.gd, Art mit "eck_" davor) -> was dort lag
const ECKEN := {"eck_tuer": "kuckuck", "eck_gesicht": "gebiss", "eck_schatz": "kompass", "eck_wasserfall": "flasche", "eck_hohl": "muecke",
	"eck_huegel": "fuss", "eck_unbekannt": "fuss", "eck_lager": "loeffel", "eck_ameisen": "loeffel", "eck_wanderer": "laterne", "eck_echo": "laterne",
	"eck_papagei": "feder", "eck_bruecke": "saege", "eck_kegel": "helm", "eck_gold": "schuh", "eck_regenbogen": "schuh",
	"eck_seerosen": "flasche", "eck_tiere": "fuss",
	"eck_huhnhaus": "feder", "eck_falter": "muecke", "eck_glas": "laterne", "eck_maulwurf": "helm", "eck_katapult": "loeffel", "eck_ballonigel": "gebiss", "eck_froschchor": "flasche", "eck_nachmacher": "gebiss",
	"eck_windrad": "feder", "eck_schnecken": "fuss", "eck_schaukel": "schuh", "eck_elefant": "fuss", "eck_riesenei": "kompass", "eck_turm": "helm", "eck_karussell": "kuckuck"}
const RUND := Vector3(0, 0, -0.7)      # Mitte der Sockel
const RUND_R := 2.05
const SCHILD_DREH := 0.62            # w_9: so weit drehen sich die Baumstümpfe zu dem, der davor steht (Bogenmaß)
const FUND_CHANCE := 0.02              # je gefälltem Baum in der richtigen Zone
const FUND_LOHN := 15.0

var node: Node3D
var innen: Node3D
var slots := {}            # stück -> {n: Node3D, mesh: MeshInstance3D, schild: Label3D, pos: Vector3 (lokal)}
var kurator: Dictionary = {}
var besucher: Array = []   # [{n, ziel, warte, blick}]
var holz_zone := {}        # Holzname -> Zone
var sig := ""
var schatten: Material
var umriss: Material       # fehlender Fund: dunkle Form, die Umrisse verraten nur ein bisschen
var platz_t := 0.0
var platziert := 0
var karte_t := 0.0


func stuecke() -> Array:
	return main.prog.get("museum", {}).get("stuecke", [])


func hat_stueck(k: String) -> bool:
	if holz_zone.has(k):
		return main.prog.get("book", {}).has("holz_%d" % int(holz_zone[k]))
	return k in stuecke()


func funde() -> Array:
	return main.prog.get("museum", {}).get("funde", [])


func hat_fund(id: String) -> bool:
	return id in funde()


func anzahl(sm: String) -> int:
	var n := 0
	for k in SAMMLUNGEN[sm].stuecke:
		if hat_stueck(k):
			n += 1
	return n


func voll(sm: String) -> bool:
	return anzahl(sm) == SAMMLUNGEN[sm].stuecke.size()


func bonus() -> float:
	var b := 0.0
	for sm in SAMMLUNGEN:
		if voll(sm):
			b += BONUS_JE
	return b


## Tagebuch-Seiten liegen nie im Rucksack: sie gelten als dabei, sobald eine gefunden ist
func hat(s: int, k: String) -> bool:
	return not main.prog.get("buch", []).is_empty() if k == "seite" else main.hat(s, k) > 0


func gesamt() -> int:
	var n := 0
	for sm in SAMMLUNGEN:
		n += anzahl(sm)
	return n


## Was kann der eigene Spieler gerade spenden? (Rucksack + Regal)
func spendbar_lokal() -> Array:
	var out := []
	for sm in ["fossil", "fund"]:
		for k in SAMMLUNGEN[sm].stuecke:
			if not hat_stueck(k) and (k == "seite" and hat(0, k) or int(main.my_inv.get(k, 0)) + int(main.prog.get("regal", {}).get(k, 0)) > 0):
				out.append(k)
	return out


# ---------------------------------------------------------------- Host

## Host: ein Fund aus dem Wald. Doppelte und unbekannte ids sind egal (false).
## Ohne peer und ort kommt nur eine kleine Zeile, das Stück fliegt dann nicht in der Welt heraus.
func fund(id: String, peer := 0, wo := Vector3.INF) -> bool:
	id = ECKEN.get(id, id)
	if not multiplayer.is_server() or not FUNDE.has(id) or hat_fund(id):
		return false
	var m: Dictionary = main.prog.get("museum", {})
	m["funde"] = funde() + [id]
	main.prog["museum"] = m
	main.money += FUND_LOHN * main.zone_value(main.unlocked_zone) * main.lohn_mult()
	if wo == Vector3.INF:
		var p = main._player(peer)
		wo = p.global_position if p else Vector3.INF
	main.sync_prog.rpc(main.prog)
	fund_fx.rpc(id, wo)
	return true


## Host: beim Fällen fällt manchmal etwas Altes aus dem Baum
func on_fell(s: int, idx: int) -> void:
	if randf() > FUND_CHANCE:
		return
	var z := int(main.t_zone[idx])
	for id in FUNDE:
		if z >= int(FUNDE[id][2]) and not hat_fund(id):
			fund(id, s, main.tree_pos(idx))
			return


@rpc("authority", "call_local", "reliable")
func fund_fx(id: String, wo: Vector3) -> void:
	if headless or not FUNDE.has(id):
		return
	if wo == Vector3.INF:
		main.notify_local("Für das Museum mitgenommen: %s" % tr(str(FUNDE[id][0])))
		return
	var lp = main.local_player
	var neben := Vector3.ZERO
	if lp:  # neben den Stamm, zum Spieler hin
		neben = main._flat(lp.global_position - wo)
		neben = neben.limit_length(clampf(neben.length() - 1.4, 0.0, 1.4))   # aber nicht direkt vor seine Augen
	var mi: MeshInstance3D = fk.teil(main, "funde", "Fund_" + id, wo + neben + Vector3(0, 0.2, 0))
	mi.set_meta("baustelle", true)
	mi.scale = Vector3.ONE * 0.1
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3.ONE * 1.6, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(mi, "position:y", wo.y + 1.7, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(mi, "rotation:y", TAU * 1.5, 4.0)
	tw.tween_property(mi, "scale", Vector3.ONE * 0.05, 0.4)
	tw.tween_callback(mi.queue_free)
	main.chips(wo + neben + Vector3(0, 0.6, 0), Color(1, 0.85, 0.4), 14)
	main.play_sfx("fanfare", wo, -6.0)
	main.show_banner("GEFUNDEN: " + tr(str(FUNDE[id][0])).to_upper(), "Das Stück steht jetzt im Museum." if not (main.baustellen and main.baustellen.zu("Museum")) else "Es wartet auf euch, bis das Museum steht.")


@rpc("any_peer", "call_local", "reliable")
func req_spenden() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var m: Dictionary = main.prog.get("museum", {})
	var liste: Array = m.get("stuecke", [])
	var neu := []
	var lohn := 0.0
	for sm in ["fossil", "fund"]:
		var war_voll := voll(sm)
		for k in SAMMLUNGEN[sm].stuecke:
			if k in liste or not hat(s, k):
				continue
			if k != "seite":
				main.nimm(s, k, 1)
			liste.append(k)
			neu.append(k)
			lohn += main.item_value(k) * LOHN
		m["stuecke"] = liste
		main.prog["museum"] = m
		if not war_voll and voll(sm):
			main._send_team(0, "MUSEUM: Die Sammlung \"%s\" ist komplett! +5 %% Geld fürs Team, für immer." % SAMMLUNGEN[sm].name)
	if neu.is_empty():
		main._tell(s, "Kurator: \"Davon haben wir schon eins. Bring mir etwas Neues!\"")
		return
	main.money += lohn
	main._send_inv(s)
	main.sync_prog.rpc(main.prog)
	spende_fx.rpc(neu, main._pname(s))
	main._tell(s, "Kurator: \"Wunderbar! Das kommt sofort in die Vitrine.\"  Finderlohn: %s" % main.fmt(lohn))
	fk.ereignis(s, "spende")


@rpc("authority", "call_local", "reliable")
func spende_fx(neu: Array, wer: String) -> void:
	if headless or node == null:
		return
	_auffrischen()
	for k in neu:
		if slots.has(k):
			var sl: Dictionary = slots[k]
			var mi: Node3D = sl.n
			var p: Vector3 = mi.global_position
			main.chips(p + Vector3(0, 0.3, 0), Color(1, 0.85, 0.4), 10)
			main.float_text(p + Vector3(0, 1.0, 0), str(main.ITEMS.get(k, {}).get("name", k)), Color(1, 0.85, 0.4), 52)
			mi.scale = Vector3.ONE * 0.1
			mi.create_tween().tween_property(mi, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	main.play_sfx("fanfare", node.global_position + Vector3(0, 1.5, 0), -4.0)
	if not kurator.is_empty():
		_sagen(kurator, "Danke, %s! Ein Prachtstück!" % wer)


# ---------------------------------------------------------------- Bauen

func bauen() -> void:
	for i in main.ZONES.size():
		var z: Dictionary = main.ZONES[i]
		if z.has("wood") and z.wood in SAMMLUNGEN.holz.stuecke:
			holz_zone[z.wood] = i
	node = Node3D.new()
	node.name = "Museum"
	main.add_child(node)
	fk.teil(node, "museum", "Museum", Vector3.ZERO)  # Boden, Wände, Säulen, Kuppel: art/museum.py
	innen = Node3D.new()  # alles, was auf dem Boden steht
	innen.position.y = 0.06
	if not headless:  # drinnen war es so dunkel, dass man die Funde kaum sah
		var licht := OmniLight3D.new()
		licht.position = Vector3(0, 3.6, -0.8)
		licht.light_color = Color(1.0, 0.86, 0.62)
		licht.light_energy = 1.6
		licht.omni_range = 8.5
		licht.distance_fade_enabled = true
		licht.distance_fade_begin = 30.0
		licht.distance_fade_length = 10.0
		innen.add_child(licht)
	node.add_child(innen)
	fk.schild(node, "MUSEUM", Vector3(0, 3.92, -5.13), 64, Color(0.3, 0.2, 0.1))
	# Vitrinen links (Fossilien) und rechts (Fundstücke), Glas oben drauf
	for seite in [-1, 1]:
		var wo := Vector3(4.6 * seite, 0, 0.2)
		fk.teil(innen, "museum", "Vitrine", wo)
		var g = fk.teil(innen, "museum", "VitrineGlas", wo)
		g.material_override = fk.glas()
		g.name = "Glas"
	fk.teil(node, "museum", "MuseumRegal", Vector3(0, 0, 4.48))  # Holz-Regale an der Rückwand
	fk.teil(innen, "museum", "MuseumPult", Vector3(0, 0, 3.2))  # Pult des Kurators
	fk.schild(node, "FOSSILIEN & STEINE", Vector3(-5.64, 2.75, 0.2), 30, Color(0.3, 0.2, 0.1), PI / 2)
	var haenge := _brett(node, Vector3(2.3, 0.46, 0.08), RUND + Vector3(0, 3.0, 0), Color(0.36, 0.22, 0.12))  # hängt über den Baumstümpfen in der Mitte
	for x in [-0.95, 0.95]:
		_brett(haenge, Vector3(0.04, 1.2, 0.04), Vector3(x, 0.8, 0), Color(0.62, 0.5, 0.32))
	for s in [-1, 1]:  # von beiden Seiten zu lesen
		fk.schild(haenge, "MUSEUMSFUNDE", Vector3(0, 0, 0.055 * s), 40, Color(0.3, 0.2, 0.1), PI if s < 0 else 0.0)
	fk.schild(node, "FUNDSTÜCKE", Vector3(5.64, 2.75, 0.2), 30, Color(0.3, 0.2, 0.1), -PI / 2)
	fk.schild(node, "SELTENE HÖLZER", Vector3(0, 3.5, 4.63), 34, Color(0.3, 0.2, 0.1), PI)
	var rund: StaticBody3D = fk.kollision(node, [])  # die Sockel als eine runde Säule: außen herum gehen
	var cs := CollisionShape3D.new()
	var zy := CylinderShape3D.new()
	zy.radius = RUND_R + 0.42
	zy.height = 1.5
	cs.shape = zy
	cs.position = RUND + Vector3(0, 0.75, 0)
	rund.add_child(cs)
	fk.kollision(node, [[Vector3(12.0, 4.2, 0.3), Vector3(0, 2.1, 4.85)], [Vector3(0.3, 4.2, 9.7), Vector3(-5.85, 2.1, -0.15)],
		[Vector3(0.3, 4.2, 9.7), Vector3(5.85, 2.1, -0.15)], [Vector3(1.2, 1.6, 6.0), Vector3(-4.6, 0.8, 0.2)], [Vector3(1.2, 1.6, 6.0), Vector3(4.6, 0.8, 0.2)],
		[Vector3(1.6, 1.0, 0.7), Vector3(0, 0.5, 3.2)], [Vector3(0.64, 3.6, 0.64), Vector3(-4.5, 1.8, -4.6)], [Vector3(0.64, 3.6, 0.64), Vector3(-2.2, 1.8, -4.6)],
		[Vector3(0.64, 3.6, 0.64), Vector3(2.2, 1.8, -4.6)], [Vector3(0.64, 3.6, 0.64), Vector3(4.5, 1.8, -4.6)], [Vector3(12.8, 1.4, 10.8), Vector3(0, 4.9, -0.2)]])
	schatten = StandardMaterial3D.new()
	schatten.albedo_color = Color(0.1, 0.09, 0.08, 0.55)
	schatten.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	schatten.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	umriss = StandardMaterial3D.new()
	umriss.albedo_color = Color(0.13, 0.1, 0.12)
	umriss.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_slots()
	kurator = _figur("kunden", "Kunde2", KURATOR, 0.0)
	(kurator.blase as Label3D).no_depth_test = true  # sonst steckt der Zylinder mitten im Satz
	for i in 4:
		var b := _figur("kunden", "Kunde%d" % [0, 1, 3, 4][i], GANG[i * 2], 0.0)
		b["beine"] = FIGUREN.mit_beinen(b.k, "Kunde%d" % [0, 1, 3, 4][i])
		b["ort"] = i * 2
		b["ziel"] = GANG[i * 2]
		b["warte"] = randf_range(1.0, 5.0)
		b["blick"] = 0.0
		besucher.append(b)
	_platz()
	_auffrischen()


func _brett(parent: Node3D, gr: Vector3, pos: Vector3, c: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = BoxMesh.new()
	mi.mesh.size = gr
	mi.position = pos
	mi.material_override = fk.mat(c)
	parent.add_child(mi)
	return mi


func _slots() -> void:
	var fos: Array = SAMMLUNGEN.fossil.stuecke
	for i in fos.size():
		_slot(fos[i], Vector3(-4.6, 0.9, -2.3 + i * 1.0), PI / 2)
	var fund: Array = SAMMLUNGEN.fund.stuecke
	for i in fund.size():
		_slot(fund[i], Vector3(4.6, 0.9, -2.2 + i * 1.2), -PI / 2)
	var hz: Array = SAMMLUNGEN.holz.stuecke
	for i in hz.size():
		var p := Vector3(-2.85 + (i % 4) * 1.9, 1.42 if i < 4 else 2.62, 4.42)
		var st := Node3D.new()
		st.position = p
		node.add_child(st)
		var zone: int = int(holz_zone.get(hz[i], 1))
		var bark: Color = main.ZONES[zone].get("bark", Color(0.5, 0.35, 0.2))
		var scheibe = fk.rolle(st, 0.42, 0.14, Vector3.ZERO, bark, 9, Vector3(PI / 2, 0, 0))
		fk.rolle(st, 0.32, 0.02, Vector3(0, 0, -0.085), bark.lightened(0.35), 9, Vector3(PI / 2, 0, 0))  # helles Kernholz vorn
		var l = fk.schild(node, "???", p + Vector3(0, -0.55, -0.18), 32, Color(0.3, 0.2, 0.1))
		slots[hz[i]] = {"n": st, "mesh": scheibe, "schild": l, "pos": p, "holz": true}


	var ids := FUNDE.keys()
	for i in ids.size():
		_sockel(ids[i], i)


## Fund auf seinem Baumstumpf, das Schild schaut nach außen
func _sockel(k: String, i: int) -> void:
	var gross := i == 0
	var w := (i - 0.5) * TAU / (FUNDE.size() - 1)
	var st := Node3D.new()
	st.position = RUND + (Vector3.ZERO if gross else Vector3(-sin(w), 0, -cos(w)) * RUND_R)
	st.rotation.y = 0.0 if gross else w
	innen.add_child(st)
	fk.teil(st, "funde", "FundSockelGross" if gross else "FundSockel", Vector3.ZERO)
	var steh := Node3D.new()
	steh.position.y = 0.54 if gross else 0.82
	st.add_child(steh)
	var mi: MeshInstance3D = fk.teil(steh, "funde", "Fund_" + k, Vector3.ZERO, 0.0, 1.35 if gross else 1.0)
	var kipp := 0.45 if gross else 0.35
	var texte := []
	for t in [[0.11, 19], [-0.045, 12]]:
		var l: Label3D = fk.schild(st, "", Vector3(0, 0.3, -1.12) if gross else Vector3(0, 0.47, -0.5), t[1], Color(0.28, 0.14, 0.05))
		l.rotation.x = -kipp
		l.position += l.transform.basis * Vector3(0, t[0], 0.04)
		l.set_meta("schrift_frei", true)
		l.width = 170 if gross else 165
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.visibility_range_end = 12.0
		texte.append(l)
	texte[0].width = 400
	for l in texte:  # vierfach fein gezeichnet bei gleicher Größe: vorher war die Schrift aus der Nähe matschig
		l.font_size *= 4
		l.width *= 4
		l.pixel_size *= 0.25
	slots[k] = {"n": steh, "mesh": mi, "schild": texte[0], "witz": texte[1], "pos": st.position + Vector3(0, 0.9, 0), "fund": true, "stumpf": st, "aussen": st.rotation.y, "gross": gross}


func _slot(k: String, p: Vector3, ry: float) -> void:
	var st := Node3D.new()
	st.position = p
	innen.add_child(st)
	var mi: MeshInstance3D
	if k == "seite":  # Tagebuch-Seite: aufgeschlagenes Papier
		mi = fk.kiste(st, Vector3(0.42, 0.02, 0.56), Vector3(0, 0.03, 0), Color(0.93, 0.85, 0.65), Vector3(0, 0.3, 0))
		fk.kiste(st, Vector3(0.3, 0.005, 0.04), Vector3(0, 0.045, -0.1), Color(0.35, 0.25, 0.15), Vector3(0, 0.3, 0))
	else:
		var md: Array = MODELL[k]
		mi = fk.teil(st, md[0], md[1], Vector3(0, 0.02, 0), randf() * TAU, float(md[2]) * 0.5)
	# Schild vorn an der Vitrine, zum Gang hin
	var aussen := Vector3(0.61 * (-1.0 if p.x > 0 else 1.0), -0.5, 0)
	var l = fk.schild(innen, "???", p + aussen, 32, Color(0.3, 0.2, 0.1), ry)
	slots[k] = {"n": st, "mesh": mi, "schild": l, "pos": p}


func _figur(glb: String, mesh: String, pos: Vector3, ry: float) -> Dictionary:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = ry
	innen.add_child(n)
	var k = fk.teil(n, glb, mesh, Vector3.ZERO)
	return {"n": n, "k": k, "blase": fk.blase(n, 2.3), "ruf": 0.0}


func _sagen(f: Dictionary, text: String) -> void:
	if f.is_empty() or headless:
		return
	(f.blase as Label3D).text = text
	f.ruf = 4.5


func _platz() -> void:
	fk.platz(node, PLATZ, [26.0, 30.0, 34.0, 38.0, 43.0, 48.0, 54.0], platziert >= 2)


func _auffrischen() -> void:
	if node == null:
		return
	for k in slots:
		var sl: Dictionary = slots[k]
		var mi: MeshInstance3D = sl.mesh
		if sl.has("fund"):
			var hab := hat_fund(k)
			mi.material_override = null if hab else umriss
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if hab else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			(sl.schild as Label3D).text = str(FUNDE[k][0]) if hab else "???"
			(sl.witz as Label3D).text = str(FUNDE[k][1]) if hab else "Liegt noch irgendwo im Wald, ab Zone %d." % int(FUNDE[k][2])
			continue
		var da := hat_stueck(k)
		if sl.get("holz", false):
			mi.material_override = fk.mat(main.ZONES[int(holz_zone.get(k, 1))].get("bark", Color.BROWN)) if da else fk.mat(Color(0.25, 0.23, 0.21))
			(sl.n as Node3D).get_child(1).visible = da
			(sl.schild as Label3D).text = k if da else "???"
		else:
			mi.material_override = null if da else schatten
			if k == "seite":
				mi.material_override = fk.mat(Color(0.93, 0.85, 0.65)) if da else schatten
				(sl.n as Node3D).get_child(1).visible = da
			(sl.schild as Label3D).text = str(main.ITEMS.get(k, {}).get("name", k)) if da else "???"
	var n := gesamt()
	for i in besucher.size():  # mehr Stücke = mehr Besucher
		(besucher[i].n as Node3D).visible = i < 1 + n / 5


func _process(delta: float) -> void:
	if node == null or not main.in_game:
		return
	platz_t += delta
	if (platziert == 0 and platz_t > 10.0) or (platziert == 1 and platz_t > 12.5):  # nach Holzhof, Kurs, Affen-Stand
		platziert += 1
		_platz()
	if headless:
		return
	var s := str(main.prog.get("museum", {})) + str(main.prog.get("book", {}).size())
	if s != sig:
		sig = s
		_auffrischen()
	if not fk.nah(node, 45.0):
		return
	var t := Time.get_ticks_msec() * 0.001
	for k in slots:  # Stücke drehen sich langsam unter dem Glas
		var sl: Dictionary = slots[k]
		if sl.has("fund"):  # Funde wippen hin und her, damit man sie von vorn sieht
			(sl.n as Node3D).rotation.y = sin(t * 0.5 + sl.pos.x) * 0.45 if hat_fund(k) else 0.0
			if not sl.gross:
				_zum_gang(sl, delta)
			elif fk.andenken.schuh_tanzt():
				_steppen(sl.n, t)
			continue
		if not sl.get("holz", false) and hat_stueck(k):
			(sl.n as Node3D).rotation.y = t * 0.4 + float(sl.pos.z)
	_besucher(delta)
	for f in [kurator] + besucher:
		f.ruf = maxf(0.0, float(f.ruf) - delta)
		(f.blase as Label3D).visible = float(f.ruf) > 0.0
	karte_t -= delta
	var ziel := _ziel()
	if ziel != "":
		_karte(ziel)
	elif fk.nah(node, 6.0) and karte_t <= 0.0 and kurator.ruf <= 0.0 and randf() < 0.01:
		karte_t = 30.0
		_sagen(kurator, "Willkommen im Museum! Bring mir Fundstücke, ich stelle sie aus.")


## Update 196: sind alle zwölf Funde da, steppt der Riesen-Holzschuh alle paar Sekunden, und die Besucher klatschen mit den Füßen
var schritt_i := -1

func _steppen(n: Node3D, t: float) -> void:
	var u := fposmod(t, 9.0)
	var an := 1.0 if u < 4.0 else 0.0
	var takt := u * 3.0
	n.position.y = 0.54 + absf(sin(takt * PI)) * 0.28 * an
	n.rotation.z = sin(takt * PI * 0.5) * 0.22 * an
	n.rotation.x = -0.25 * absf(cos(takt * PI)) * an
	n.rotation.y = u * TAU / 4.0 if an > 0.0 else n.rotation.y
	if an > 0.0 and int(takt) != schritt_i:
		schritt_i = int(takt)
		if fk.nah(node, 16.0):
			main.play_sfx("holzblock", n.global_position, -8.0, 0.8 if schritt_i % 2 == 0 else 1.05, true)
			main.chips(n.global_position, Color(1.0, 0.82, 0.3), 5)
	if an > 0.0:
		for i in besucher.size():
			(besucher[i].k as Node3D).position.y = maxf((besucher[i].k as Node3D).position.y, absf(sin(takt * PI + i)) * 0.12)


## w_9: Das Schild am Stumpf schaut zu dir. Weiter weg steht es gerade zum Gang
func _zum_gang(sl: Dictionary, delta: float) -> void:
	var soll: float = roundf(float(sl.aussen) / (PI / 2.0)) * PI / 2.0
	var lp: Node3D = main.local_player
	var hin := Vector3.ZERO
	if lp:
		hin = node.to_local(lp.global_position) - sl.stumpf.position
	if hin.length() < 7.0 and lp:
		soll = atan2(-hin.x, -hin.z)
	soll = float(sl.aussen) + clampf(wrapf(soll - float(sl.aussen), -PI, PI), -SCHILD_DREH, SCHILD_DREH)
	sl.stumpf.rotation.y = lerp_angle(sl.stumpf.rotation.y, soll, minf(1.0, delta * 3.0))


func _besucher(delta: float) -> void:
	for b in besucher:
		var n: Node3D = b.n
		if not n.visible:
			continue
		var d: Vector3 = b.ziel - n.position
		d.y = 0
		if d.length() > 0.08:
			var schritt: Vector3 = d.normalized() * minf(d.length(), delta * 0.9)
			n.position += schritt
			n.rotation.y = lerp_angle(n.rotation.y, atan2(-d.x, -d.z), minf(1.0, delta * 6.0))
			(b.k as Node3D).position.y = absf(sin(Time.get_ticks_msec() * 0.008)) * 0.05
			FIGUREN.schritt(b.beine, Time.get_ticks_msec() * 0.008, 0.4)
			continue
		(b.k as Node3D).position.y = 0.0
		FIGUREN.schritt(b.beine, 0.0, 0.0)
		n.rotation.y = lerp_angle(n.rotation.y, float(b.blick), minf(1.0, delta * 3.0))
		b.warte = float(b.warte) - delta
		if b.warte <= 0.0:  # nächstes Stück anschauen
			b.ort = posmod(int(b.ort) + (1 if randf() < 0.7 else -1), GANG.size())
			var p: Vector3 = GANG[b.ort]
			b.ziel = p + Vector3(randf_range(-0.15, 0.15), 0, randf_range(-0.15, 0.15))
			b.warte = randf_range(4.0, 9.0)
			var zu: Vector3 = RUND - p  # zu den Sockeln oder zur Vitrine
			b.blick = atan2(-zu.x, -zu.z) if randf() < 0.55 or absf(p.x) < 2.9 else (PI / 2 if p.x < 0.0 else -PI / 2)
			if randf() < 0.25:
				_sagen(b, ["Oh, wie alt das wohl ist?", "Schau mal, die Ente!", "So ein schönes Holz!", "Da fehlt noch was.", "Toll, oder?", "Wem passt denn dieser Schuh?"][randi() % 6])


## Welches Ding schaut der eigene Spieler an? "kurator", ein Stück-Name oder ""
func _ziel() -> String:
	if node == null:
		return ""
	if fk.schaut(node.global_transform * (KURATOR + Vector3(0, 1.2, 0)), 4.5, 0.9):
		return "kurator"
	var best := ""
	var bd := 0.0
	for k in slots:
		var wp: Vector3 = node.global_transform * (slots[k].pos as Vector3)
		if fk.schaut(wp, 3.2, 0.93):
			var lp = main.local_player
			var dd: float = main.interact.blick(wp, self)
			if dd > bd:
				bd = dd
				best = k
	return best


func target(_pos: Vector3) -> Array:
	var z := _ziel()
	if z == "" or FUNDE.has(z) or (z != "kurator" and SAMMLUNGEN.holz.stuecke.has(z)):
		return []
	return ["spenden"]


func prompt(_t: Array) -> String:
	var sp := spendbar_lokal()
	return "[E] %d Stück%s spenden" % [sp.size(), "" if sp.size() == 1 else "e"] if not sp.is_empty() else "[E] Museum: nichts Neues dabei"


func use(_t: Array) -> void:
	if spendbar_lokal().is_empty():
		_sagen(kurator, "Hast du nichts Neues dabei? Die Schilder zeigen, was noch fehlt.")
		return
	req_spenden.rpc_id(1)


func _karte(z: String) -> void:
	var s := ""
	if z == "kurator":
		s = "[b]Museum[/b]  ·  %d von %d Stücken\n" % [gesamt(), _alle()]
		for sm in SAMMLUNGEN:
			s += "%s: [b]%d / %d[/b]%s\n" % [SAMMLUNGEN[sm].name, anzahl(sm), SAMMLUNGEN[sm].stuecke.size(), "  (+5 % Geld)" if voll(sm) else ""]
		s += "Funde aus dem Wald: [b]%d / %d[/b]\n" % [funde().size(), FUNDE.size()]
		s += "[color=#6b4a1e]Spenden gibt Finderlohn. Jede volle Sammlung: +5 % Geld fürs Team.[/color]"
		fk.karte(node.global_transform * (KURATOR + Vector3(1.4, 1.6, 0)), "item_fossil", s)
		return
	if FUNDE.has(z):
		var e: Array = FUNDE[z]
		s = "[b]%s[/b]\n%s" % [e[0], e[1]] if hat_fund(z) else "[b]Was ist das wohl?[/b]\nSo etwas liegt noch irgendwo im Wald, ab Zone %d.\nFäll Bäume und schau dir alles an, was seltsam aussieht." % int(e[2])
		s += "\n[color=#6b4a1e]Funde aus dem Wald: %d / %d[/color]" % [funde().size(), FUNDE.size()]
		fk.karte(node.global_transform * ((slots[z].pos as Vector3) + Vector3(0, 1.0, 0)), "item_fossil", s)
		return
	var holz: bool = SAMMLUNGEN.holz.stuecke.has(z)
	var nm: String = z if holz else str(main.ITEMS.get(z, {}).get("name", z))
	if hat_stueck(z):
		s = "[b]%s[/b]  ·  ausgestellt" % nm
	else:
		s = "[b]Hier fehlt noch etwas[/b]\n%s\nZu finden: %s" % [nm if holz else "???", ("Fäll einmal einen Baum dieser Sorte" if holz else str(WO.get(z, "im Dschungel")))]
		if not holz and spendbar_lokal().has(z):
			s += "\n[color=#2e7d32]Du hast es dabei! [E] spenden[/color]"
	var sm2 := "holz" if holz else ("fossil" if SAMMLUNGEN.fossil.stuecke.has(z) else "fund")
	s += "\n[color=#6b4a1e]%s: %d / %d[/color]" % [SAMMLUNGEN[sm2].name, anzahl(sm2), SAMMLUNGEN[sm2].stuecke.size()]
	fk.karte(node.global_transform * ((slots[z].pos as Vector3) + Vector3(0, 0.9, 0)), "item_fossil" if not holz else "st_holzlager", s)


func _alle() -> int:
	var n := 0
	for sm in SAMMLUNGEN:
		n += SAMMLUNGEN[sm].stuecke.size()
	return n


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("museum", null)
	var geld: float = main.money
	main.prog.erase("museum")
	var inv_alt: Dictionary = main.inv.get(1, {}).duplicate()
	main._give(1, "fossil", 1)
	main._give(1, "bernstein", 2)
	req_spenden()
	var n1 := stuecke().size()  # andere Selbsttests können schon Funde (z. B. Eiskristall) gegeben haben
	if not ("fossil" in stuecke() and "bernstein" in stuecke()) or main.hat(1, "bernstein") < 1 or main.money <= geld:
		f.append("museum spende %s %d" % [str(stuecke()), main.hat(1, "bernstein")])
	req_spenden()  # doppelt: nichts Neues
	if stuecke().size() != n1:
		f.append("museum doppelt")
	if bonus() != 0.0:
		f.append("museum bonus zu früh")
	main.prog.museum.stuecke = SAMMLUNGEN.fossil.stuecke.duplicate()
	if absf(bonus() - BONUS_JE) > 0.001 or not voll("fossil") or voll("fund"):
		f.append("museum bonus %.2f" % bonus())
	main.prog.museum.erase("funde")
	if not fund("feder") or fund("feder") or fund("quatsch") or funde() != ["feder"]:
		f.append("museum fund %s" % str(funde()))
	if not fund("eck_tuer") or not hat_fund("kuckuck") or ECKEN.values().any(func(e): return not FUNDE.has(e)):
		f.append("museum fund ecke")
	for id in FUNDE:
		if main.glb_mesh("res://models/funde.glb", "Fund_" + id) == null or not slots.has(id):
			f.append("museum fund modell " + id)
	if holz_zone.size() != SAMMLUNGEN.holz.stuecke.size():
		f.append("museum hoelzer %d" % holz_zone.size())
	main.inv[1] = inv_alt
	main.money = geld
	if alt == null:
		main.prog.erase("museum")
	else:
		main.prog["museum"] = alt
	return f


func innen_check() -> Array:
	return fk.innen(node, ["Glas"])


func posen() -> void:
	var ma = main
	var n: Node3D = node
	ma.shot_posen.append(["museum", func():
		ma.prog["museum"] = {"stuecke": ["fossil", "relikt", "obsidian", "bernstein", "ente", "juwel"]}
		ma._pose(n.global_transform * Vector3(1.5, 0.5, -12.0), n.global_transform * Vector3(0, 2.0, 0), 0.0)])
	ma.shot_posen.append(["museum_innen", func():
		_sagen(besucher[0], "Schau mal, die Ente!")
		ma._pose(n.global_transform * Vector3(0, 0.5, -3.8), n.global_transform * Vector3(-4.6, 1.0, 0.5), -0.25)])
	ma.shot_posen.append(["museum_schuh", func():  # Update 196: alle zwölf Funde, der Schuh steppt
		ma.prog["museum"] = {"stuecke": [], "funde": FUNDE.keys()}
		ma.prog["andenken"] = {"o": 0, "f": 0, "m": 1}
		await get_tree().create_timer(1.5).timeout
		var sl: Vector3 = slots["schuh"].n.global_position
		ma._pose(n.global_transform * Vector3(0, 0.5, -2.6), sl + Vector3(0, 0.4, 0), 0.0)
		for i in 200:
			if fposmod(Time.get_ticks_msec() * 0.001, 9.0) > 0.4 and fposmod(Time.get_ticks_msec() * 0.001, 9.0) < 0.6:
				break
			await get_tree().process_frame])
	ma.shot_posen.append(["museum_hoelzer", func(): ma._pose(n.global_transform * Vector3(0.5, 0.5, 0.8), n.global_transform * Vector3(0, 2.0, 4.4), 0.05)])
