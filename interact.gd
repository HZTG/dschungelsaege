extends Node
## Zielen und [E] an einer Stelle: sucht 12x pro Sekunde EIN Ziel, umrandet es golden und sagt, was [E] tut oder warum es nicht geht.
##
## Hotspots (Kisten um die Dinge, größer als das Modell) stehen in _punkte(); Module können eigene anmelden:
##   main.interact.add(knoten, ["fk", "x"], {"prio": 1, "r": 4.0})   Schlüssel auch als Callable -> Array ([] = gerade nicht da)
## Module mit target()/prompt()/use() und eigenem Blick-Test laufen weiter wie bisher (main._blick_module()).
## Wer dort main.interact.blick(punkt) statt des Skalarprodukts nimmt, bekommt die größere Trefferfläche dazu.
## Optional: grund(t) -> String, warum es gerade nicht geht (sonst prompt() ohne "[E]").
##
## Wertung: Strahl durch die Kiste < 0 (gewinnt immer), sonst Winkel im 25°-Kegel + Abstand - Vorrang.
## shortcut: die Kisten werden in GDScript geschnitten statt als Area3D; bei mehr als ~100 Hotspots im Umkreis auf Areas umstellen.

const UMKREIS := 24.0      # nur Hotspots so nah werden geprüft
const PLUS := 0.5          # so viel größer als das Modell ist die Kiste (je Seite die Hälfte)
const MIN := 1.2           # kleinste Kantenlänge
const KUGEL := 0.6         # Trefferkugel um die Zielpunkte der Module
const KEGEL := PI / 7.2     # 25°
const BLEIB := 0.15        # so viel besser muss ein neues Ziel sein
const BLEIB_KREUZ := 0.012 # beide genau im Fadenkreuz: nur gegen Zittern, sonst klebt das Leuchten am Nachbarn
const BLEIB_MS := 200
const PUFFER_MS := 150     # [E] kurz bevor das Ziel erscheint zählt noch
const VORRANG := 0.25
const HUELLE := 0.045      # Dicke des Umrisses in m
const HUELLEN := 10
const GOLD := Color(1.0, 0.74, 0.16)
const GRAU := Color(0.62, 0.62, 0.6)

var main: Node
var fest: Array = []       # von Modulen angemeldet
var nah: Array = []        # Hotspots im Umkreis (alle 0,5 s neu)
var nah_ms := -9999
var nah_ort := Vector3.INF
var ziel: Array = []
var ziel_spot: Dictionary = {}
var anker := Vector3.INF
var im_kreuz := false      # das Ziel liegt genau im Fadenkreuz (nicht nur im Kegel)
var text := ""
var geht := false
var zaehlen := false       # Ziel-Sonde (campcheck.gd): auch merken, ob irgendetwas genau im Fadenkreuz lag
var kreuz_da := false
var seit_ms := 0
var e_ms := -9999
var an_ms := -9999         # wann und wo der Hinweis zuletzt berechnet wurde
var an_ort := Vector3.INF
var gemerkt: Array = []    # blick()-Punkte der laufenden Modul-Abfrage: [Punkt, Winkel]
var merk_wer := {}         # Modul -> [Frame, Punkt, Winkel], für Module, die ihr Ziel in _process suchen
var huellen: Array = []    # [Hülle, Vorbild, Maske]
var netze := {}            # Mesh -> Hüllen-Mesh
var mat: ShaderMaterial
var headless := DisplayServer.get_name() == "headless"


func _init() -> void:
	process_priority = 1000  # nach allen anderen: sonst hängt der Umriss ein Bild hinter Figuren her, die sich bewegen


# ---------------------------------------------------------------- Anmelden

## Knoten oder Ort als Hotspot. opts: prio, r (Abstand Spieler-Mitte), gr (Größe, sonst aus den Modellen), strahl (nur direkt ansehen), yaw
func add(wo, key, opts := {}) -> Dictionary:
	var s := _spot(key, wo, opts)
	fest.append(s)
	nah_ms = -9999
	return s


func _spot(key, wo, opts := {}) -> Dictionary:
	var s := {"key": key, "wo": wo, "node": wo if wo is Node3D else opts.get("node"), "prio": opts.get("prio", 0), "strahl": opts.get("strahl", false), "drin": opts.get("drin", false), "yaw": opts.get("yaw", 0.0)}
	if opts.has("gr") or not wo is Node3D:
		var g: Vector3 = opts.get("gr", Vector3(1.6, 2.0, 1.6))
		s.box = AABB(Vector3(-g.x * 0.5, 0, -g.z * 0.5), g)
	else:
		s.box = _knoten_box(wo)
	var k: Vector3 = s.box.size
	s.box = s.box.grow(PLUS * 0.5)
	for i in 3:
		if s.box.size[i] < MIN:
			s.box.position[i] -= (MIN - s.box.size[i]) * 0.5
			s.box.size[i] = MIN
	s.r = opts.get("r", 3.5 + maxf(k.x, k.z) * 0.5)
	return s


## Kiste um alle sichtbaren Modelle eines Knotens (im Raum des Knotens, höchstens 9 m breit)
func _knoten_box(n: Node3D) -> AABB:
	if n.has_meta("ziel_box"):
		return n.get_meta("ziel_box")
	var box := AABB()
	var inv := n.global_transform.affine_inverse()
	for mi in _modelle(n):
		var b: AABB = inv * (mi.global_transform * mi.get_aabb())
		if maxf(b.size.x, b.size.z) > 9.0:  # Halle: nur die Mitte zählt; flache Böden und Wege gar nicht
			b = b.intersection(AABB(Vector3(-4.5, -1, -4.5), Vector3(9, 13, 9))) if b.size.y > 0.5 else AABB()
		if b.size != Vector3.ZERO:
			box = b if box.size == Vector3.ZERO else box.merge(b)
	if box.size == Vector3.ZERO:
		box = AABB(Vector3(-0.8, 0, -0.8), Vector3(1.6, 2.0, 1.6))
	else:
		n.set_meta("ziel_box", box)
	return box


func _modelle(n: Node3D) -> Array:
	var out: Array = [n] if n is MeshInstance3D and n.mesh else []
	for c in n.find_children("*", "MeshInstance3D", true, false):
		if c.mesh and c.layers and c.is_visible_in_tree():  # layers 0: auf Stufe 1 ausgeblendet (stationswuchs.gd)
			out.append(c)
	return out


# ---------------------------------------------------------------- Alle Hotspots ohne eigenen Blick-Test

## Module, die nur nach Abstand gingen: ihre Orte stehen in _punkte(), target() wird dort am Ort selbst gefragt
func _nur_abstand() -> Array:
	return [main.beute, main.laster, main.hmarkt, main.holz2, main.dorf, main.schrank, main.sbau, main.kunden, main.welt3, main.wz2,
		main.begegnung, main.waechter, main.feste, main.minen2, main.werkstatt, main.geschichten, main.tiere, main.finale, main.spiel]


func _sammeln(pos: Vector3) -> void:
	var jetzt := Time.get_ticks_msec()
	if jetzt - nah_ms < (SAMMELN_HOECHSTENS if main.mobile else 500) and pos.distance_squared_to(nah_ort) < 25.0:
		return
	nah_ms = jetzt
	nah_ort = pos
	nah = []
	_punkte_fest()
	_punkte(pos)


func _punkte_fest() -> void:
	for s in fest:
		if _da(s.wo) and _ort(s.wo).distance_to(nah_ort) < UMKREIS:
			nah.append(s)


func _da(wo) -> bool:
	return typeof(wo) != TYPE_OBJECT or is_instance_valid(wo)


func _ort(wo) -> Vector3:
	return wo.global_position if wo is Node3D else wo


## r = so weit darf der Spieler vom Ort weg sein
func _p(key, wo, r: float, gr := Vector3.ZERO, prio := 0, mehr := {}) -> void:
	if wo == null or not _da(wo) or _ort(wo).distance_to(nah_ort) > UMKREIS:
		return
	var o: Dictionary = mehr.duplicate()
	o.merge({"r": r, "prio": prio})
	if gr != Vector3.ZERO:
		o.gr = gr
	nah.append(_spot(key, wo, o))


## Ort eines Moduls, das nur nach Abstand prüft: das Modul am Ort selbst fragen
func _m(m: Object, p: Vector3, r: float, gr := Vector3.ZERO, prio := 0, mehr := {}) -> void:
	if m != null and p != Vector3.INF:
		_p(func(_q): return m.target(p), p, r, gr, prio, mehr)


func _punkte(pos: Vector3) -> void:
	_punkte_camp(pos)
	_punkte_module()
	_punkte_wesen()
	_punkte_welt(pos)
	_punkte_bauteile()


func _punkte_camp(pos: Vector3) -> void:
	for k in main.station_pos:
		if k != "erfinder":
			var n = main.station_nodes.get(k)
			_p([k], n if n != null else main.station_pos[k], 7.5)
	_p(["fritz"], main.sloth, 4.5, Vector3.ZERO, 1)
	_p(["radio"], main.band.Radio.get_parent() if main.band.has("Radio") else main.RADIO_POS, 3.0, Vector3(1.4, 1.8, 1.4), 1)
	_p(["bandpause"], main.drum_p, 3.0, Vector3(1.4, 1.6, 1.4), 1)
	_p(["auftraege"], main.AUF_POS, 3.8, Vector3(3.0, 2.8, 1.6), 1)
	_p(["wappen"], main.FLAG_POS, 3.2, Vector3(1.4, 4.5, 1.4), 1)
	_p(["koenig"], main.KOENIG_POS, 8.0, Vector3(5, 5, 5))
	_p(["geheim"], main.GEHEIM_POS, 6.5, Vector3(6, 4.5, 6))
	for i in main.TEMPLES.size():
		_p(["tempel", i], main.TEMPLES[i], 8.0, Vector3(6, 6, 6))
	if main.fab_open:  # Trichter, und die Halle nur wenn man sie direkt ansieht (Maschinen haben eigene Ziele)
		_p(["fabrik"], main.FAB_POS + Vector3(-11, 0, 0), 6.0, Vector3(3.6, 3.6, 3.6))
		_p(["fabrik"], main.FAB_POS + Vector3(0.5, 0, 2.5), main.FAB_HALF + 3.0, Vector3(25, 7, 13), -1, {"strahl": true})
	else:
		_p(["fabrik"], main.FAB_POS + Vector3(-main.FAB_HALF - 1.0, 0, 0), 6.0, Vector3(3, 5.5, 7))
	if not main.hain_open:
		_p(["hain"], main.HAIN_POS + Vector3(main.HAIN_HALF + 2.0, 0, 0), 6.0, Vector3(3, 5.5, 7))
	for z in range(2, main.unlocked_zone + 1):
		for sp in main._truck_spots(z):
			_p(["portal"], main._flat(sp), 7.0, Vector3(3.2, 3.4, 8.2))
		_p(["lichtung", z], main._flat(main.lichtung_pos(z)), 5.5, Vector3(3, 2.4, 3))
	if main.unlocked_zone < main.MAX_ZONE:
		var d: Vector3 = main._flat(pos) - main.CENTER
		var hecke: Vector3 = main._flat(main.grenze(atan2(d.z, d.x), main.ZR[main.unlocked_zone]))
		if hecke.distance_to(main._flat(pos)) < 12.0:
			_p(["weg"], hecke, 7.0, Vector3(9, 5, 3), 0, {"yaw": atan2(d.x, d.z)})


func _punkte_module() -> void:
	_p(["beute"], main.beute.staender, 3.4, Vector3.ZERO, 1)
	if main.laster and main.laster.node:
		_p(_laster_key, main.laster.node, 6.5, Vector3(3.0, 3.4, 8.4))
	if main.schrank and main.schrank.root:
		_p(["schrank"], main.schrank.root, 3.2, Vector3.ZERO, 1)
	if main.sbau and main.sbau.root:
		_p(["sbau"], main.sbau.root, 3.4, Vector3.ZERO, 1)
	if main.finale:
		_p(["denkmal"], main.finale.denkmal if main.finale.denkmal else main.finale.DENKMAL_POS, 4.0, Vector3.ZERO if main.finale.denkmal else Vector3(3.4, 3.4, 3.4))
	if main.spiel:
		_p(["spiel", "wuerfel"], main.spiel.tisch, 3.2, Vector3.ZERO, 1)
	if main.leben and main.leben.schwert:
		_m(main.leben, main._flat(main.leben.schwert_pos()), 3.5, Vector3(1.6, 2.2, 1.6), 1)
	if main.freunde:
		_p(["freund", "baum"], main.freunde.BAUM_POS, 3.8, Vector3(3, 4.5, 3))
	if main.halle and main.halle.hall:
		for i in main.halle.SLOT_X.size():
			_p(func(_q): return main.halle.teil_key(0, i), main.halle.hall.to_global(Vector3(main.halle.SLOT_X[i], 0, main.halle.SLOT_Z)), 2.4, Vector3(1.1, 2.2, 1.0), 1)
		_p(func(_q): return main.halle.teil_key(1, 0), main.halle.hall.to_global(main.halle.HUT_POS), 3.0, Vector3(1.8, 2.0, 1.4), 1)
		_p(func(_q): return main.halle.teil_key(2, 0), main.halle.hall.to_global(main.halle.HL_POS), 3.0, Vector3(1.8, 2.0, 1.4), 1)
	var do: Node = main.dorf
	if do:
		_p(["dorf", "brot"], do.BROT_POS, 3.2, Vector3(2.0, 2.2, 1.8), 1)
		_p(["dorf", "post"], do.POST_POS, 2.6, Vector3(1.0, 1.8, 1.0), 1)
		for mp in do.MARKT:
			_m(do, main.feste.FEST + mp, 3.2, Vector3(2.4, 2.4, 2.0), 1)
		_m(do, do.spot_pos(), 2.2, Vector3(1.6, 1.6, 1.6), 0, {"drin": true})
		if not main.band_pause():
			for k in do.b_y:  # einzelne Musiker an und aus; Fritz spielt immer
				if k != "fritz":
					_p(["dorf", "musiker", k], do._knoten(k), do.B_REICH, Vector3(1.0, 1.9, 1.0), 1)
	var fe: Node = main.feste
	_m(fe, fe.haendler_pos(), 3.2, Vector3(2.4, 2.4, 2.0), 1)
	_m(fe, fe.wurf_pos(), 2.4, Vector3(1.6, 1.8, 1.6), 0, {"drin": true})
	_m(fe, fe.bank_pos(), 2.8, Vector3(2.0, 1.4, 1.4), 1)
	_m(fe, fe.feier_pos(), 4.0, Vector3(3.0, 3.0, 3.0), 1)
	var ge: Node = main.geschichten
	if ge:
		_m(ge, ge.opa_pos(), 2.8, Vector3(1.2, 1.9, 1.2), 2)
		_p(["gesch", "warte"], ge.WARTE_POS, 4.2, Vector3(3.4, 4.6, 3.4), 0, {"drin": true})
		for k in ge.BILD_ZONES.size():
			_m(ge, ge.bild_pos(k), 3.2, Vector3(2.4, 2.4, 2.4))
			_m(ge, ge.schatz_pos(k), 2.4, Vector3(1.4, 0.6, 1.4), 1)
	var wa: Node = main.waechter
	_m(wa, wa.TOR_POS, 4.4, Vector3(4.0, 4.0, 2.0))
	_m(wa, wa.EXP_POS, 3.4, Vector3(1.8, 1.6, 1.6), 1)
	_m(wa, wa.EXP_POS + Vector3(0, 0, wa.EXP_R - 4.0), 4.4, Vector3(4.0, 4.0, 2.4))
	for kp in wa.KARTE_POS:
		_m(wa, wa.EXP_POS + kp, 2.8, Vector3(1.6, 2.4, 1.2), 1)
	var w2: Node = main.wz2
	if w2 and w2.wand_at != Vector3.INF:
		var b := Basis(Vector3.UP, w2.wand.rotation.y)
		for j in 2:
			_p(["wz2", ["spitz", "zms"][j]], w2.wand_at + b * Vector3(-0.85 if j == 0 else 0.75, 0, 0.2), 2.8, Vector3(1.2, 2.2, 0.9), 1)
	if main.werkstatt:
		for z in main.werkstatt.PUZ_ZONES:
			_m(main.werkstatt, main.werkstatt.puz_pos(z), 2.8, Vector3(1.6, 1.6, 1.4), 1)
	if main.holz2:
		_punkte_holz()


func _punkte_holz() -> void:
	var h: Node = main.holz2
	_m(h, h.turm_pos(), 3.4, Vector3(2.4, 3.0, 2.4), 1)
	_m(h, h.turm_pos() + h.TAFEL_OFF, 2.6, Vector3(1.4, 2.0, 1.0), 1)
	for id in h.riesen:
		var r: Dictionary = h.riesen[id]
		if int(r.karre) == 0 and r.tr.size() < 2:
			_p(["h2", "anpacken", id], main._flat(r.pos), 4.2, Vector3(1.4, 1.2, 5.4), 1, {"yaw": r.yaw})
	var k: Dictionary = h.karren.get(main._my_id(), {})
	if not k.is_empty() and not k.push:
		_p(["h2", "schieben"], main._flat(k.pos), 2.8, Vector3(1.4, 1.2, 2.0), 1, {"yaw": k.yaw})
		if main._flat(k.pos).distance_to(h.stand_pos()) > 8.0:
			_p(["h2", "holen"], h.stand_pos(), 3.8, Vector3(1.8, 1.8, 1.8), 1)


## Figuren und Tiere: laufen herum, deshalb am Knoten. Tiere und Mitspieler nur, wenn man sie direkt ansieht.
func _punkte_wesen() -> void:
	var me: String = main.local_player.player_name
	var mensch := Vector3(0.9, 1.9, 0.9)
	var hm: Node = main.hmarkt
	if hm:
		for i in hm.figs.size():
			_p(func(_q): return ["hmarkt", "bew", i] if i < hm.figs.size() and float(hm.figs[i][4]) >= 1.0 else [], hm.figs[i][0], 4.5, mensch, 2)
		var hw: Array = main.prog.get("hw", [])
		for i in main.worker_vis.size():
			if not (hm.traeger.has(i) or (i < hw.size() and hw[i].has("exp"))):
				_p(["hwt", "heben", i], main.worker_vis[i].node, 3.5, mensch, -1)
	if main.kunden:
		for key in main.kunden.figs:
			var f: Dictionary = main.kunden.figs[key]
			if f.zustand == "wartet" and f.oi >= 0:
				_p(["kunde", key], f.n, 3.0, mensch, 2)
	if main.begegnung and is_instance_valid(main.begegnung.cur.get("node")):
		var bn: Node3D = main.begegnung.cur.node
		_p(func(_q): return main.begegnung.target(bn.global_position) if is_instance_valid(bn) else [], bn, 7.0, Vector3(1.4, 2.0, 1.4), 2)
	if main.freunde:
		for p in main.players_node.get_children():
			if p != main.local_player:
				var raus: bool = p.squash_t > 0.0
				_p(["freund", "raus" if raus else "schubs", int(str(p.name))], p, 2.4, mensch, 2 if raus else -1, {"strahl": not raus})
	for c in main.cats:
		_p(["katze", c], c.node, 2.6, Vector3(0.7, 0.6, 0.7), -1, {"strahl": true})
	if main.tutor and main.lumi_near() and (main.tutor.fertig() or main.tutor.will_e()):  # sonst stand da "[E] Weiter", obwohl erst der Baum fallen muss
		_p(["lumi"], main.tut_fee, 4.5, Vector3(0.8, 0.8, 0.8), -2)
	var ti: Node = main.tiere
	if ti:
		if ti.comps.has(me):
			_p(["tier", "streicheln"], ti.comps[me].node, 2.6, Vector3(0.8, 0.8, 0.8), -1, {"strahl": true})
		_p(["tier", "haus"], ti.HAUS_POS, 4.0, Vector3(3.0, 3.0, 3.0))
		_p(["tier", "pfau"], ti.pfau, 2.8, Vector3(1.0, 1.2, 1.0), -1)
		_p(["tier", "eule"], ti.EULE_POS, 2.6, Vector3(0.9, 2.6, 0.9), 1)
		for i in ti.frogs.size():
			_p(["tier", "frosch", i], ti.frogs[i].home, 2.2, Vector3(0.6, 0.5, 0.6), -1)
		_p(["tier", "ameisen"], (ti.ANT_A + ti.ANT_B) * 0.5, 2.6, Vector3(2.4, 0.6, 2.4), -1)
		if main.is_night():
			for k in ti.SCHWARM.size():
				_p(["tier", "glas", k], ti.SCHWARM[k], 3.4, Vector3(2.4, 2.6, 2.4), -1)


## Inseln und Mine (früher main._insel_target / _mine_target)
func _punkte_welt(pos: Vector3) -> void:
	_p(["floss", 0], main.FLOSS_POS, 5.0, Vector3(4, 2.4, 4))
	_p(["floss", 1], main.DOCK_END, 4.4, Vector3(4, 2.4, 4))
	if pos.y < 4.0:
		_p(["turm"], main.TURM_POS, 4.4, Vector3(3, 6, 3))
	_p(["seilbahn"], main.seil_top(), 5.0, Vector3(3, 3.4, 3))
	_m(main.schneeberg, main.schneeberg.eis_pos(), 4.0, Vector3(4, 3, 2), 1)
	_m(main.schneeberg, main.schneeberg.glocke_pos(), 2.8, Vector3(1.6, 2.4, 1.6), 1)
	_p(["mine"], main._flat(main.mine_door()), 5.0, Vector3(4, 4.5, 4))
	var m2: Node = main.minen2
	var c: int = main.cave_of(pos)
	if c < 0:
		_m(m2, main._flat(m2.fiete_pos()), 3.0, Vector3(1.4, 2.0, 1.4), 1)
		for i in m2.SPALT_ZONES.size():
			_m(m2, main._flat(m2.spalt_pos(i)), 3.6, Vector3(2.6, 3.4, 2.6))
		return
	_p(["mine"], main.korb_pos(c), 4.4, Vector3(3.4, 4.0, 3.4))
	if c == 1:
		_p(["zwerge"], main.amboss_pos(), 3.8, Vector3(2.4, 2.2, 2.4), 1)
		_m(m2, m2.bruni_pos(), 3.0, Vector3(1.2, 1.8, 1.2), 2)
	_m(m2, m2.lore_station(c), 3.2, Vector3(2.0, 2.0, 2.6), 1)
	if c < 2:
		_m(m2, m2.fall_pos(c), 3.8, Vector3(4, 5, 3))
	var g: Vector3 = m2.grotte(c)
	_m(m2, g + m2.TRUHE, 3.2, Vector3(1.8, 1.6, 1.6), 1)
	_m(m2, g + m2.RAUS, 3.8, Vector3(4, 4, 2.4))
	if m2.grotten and c < m2.grotten.N:
		_m(m2.grotten, m2.grotten.hoer_pos(c), 2.8, Vector3(1.3, 1.6, 1.3), 1)
		for i in m2.grotten.TON_W.size():
			_m(m2.grotten, m2.grotten.ton_pos(c, i), 2.8, Vector3(1.0, 1.9, 1.0), 1)


func _punkte_bauteile() -> void:
	for id in main.pieces:
		var pc: Dictionary = main.pieces[id]
		var key: Array = []
		var r := 3.2
		match int(pc.type):
			main.RACK_T:
				key = ["truhe"]
				r = 4.5
			main.BIG_RACK_T:
				key = ["truhe"]
				r = 6.5
			main.BEET_T:
				key = ["beet", id]
			main.AUSGUCK_T:
				if nah_ort.y < 3.0:
					key = ["ausguck", id]
			main.GLOCKE_T:
				key = ["glocke", id]
			main.BRIEF_T:
				key = ["brief", id]
			_:
				if main.werkstatt and int(pc.type) - main.WERK_T in [main.werkstatt.AXTWAND, main.werkstatt.MATTE, main.werkstatt.ZELT] and absf(nah_ort.y - pc.pos.y) < 2.5:
					key = ["werk", int(pc.type) - main.WERK_T, id]
		if not key.is_empty():
			_p(key, pc.node, r)


func _laster_key(punkt: Vector3) -> Array:
	var t: Array = main.laster.target(punkt)
	return t if not t.is_empty() else ["laster", "ein"]


# ---------------------------------------------------------------- Auswahl

## Ziele, die gelten, egal wohin man schaut: man hält, fährt oder tut gerade etwas
func _zustand(pos: Vector3) -> Array:
	var me: int = main._my_id()
	if main.dorf and main.dorf.modus != "":
		return ["dorf", "takt"]
	if main.tutor and main.tutor.will_e():
		return ["lumi"]
	if main.grossmomente:
		var mo: Array = main.grossmomente.nur_hier()  # Update 165: als Affe oder winzig gibt es kein Haus, kein Boot, keinen Laden
		if not mo.is_empty():
			return mo
	if main.funktionen and main.funktionen.einrichten.hand != "":  # Update 182
		return ["fk", main.funktionen.einrichten.name, "hand"]
	if main.funktionen and not main.funktionen.hausbesuch.mein.is_empty():
		return ["fk", main.funktionen.hausbesuch.name, "sitzt"]
	if main.fish_state != "":
		return ["teich"]
	var tn: Array = main.funktionen.tierstimme.dran() if main.funktionen else []  # Runde 215: eben gestreichelt, jetzt taufen
	if not tn.is_empty():
		return tn
	if main.laster and main.laster.platz_von(me) >= 0:
		return ["laster", "aus"]
	if main.draussen and main.draussen.bahn.platz_von(me) >= 0:
		return ["c3", main.draussen.bahn, "aus"]
	if main.funktionen and main.funktionen.bandtour.faehrt_mit():  # sonst galt [Absteigen] dem Haus, an dem man vorbeifährt
		return ["fk", main.funktionen.bandtour.name, "ab"]
	if main.draussen and main.draussen.spaet.fahrt_z <= -10:  # vv-mitte: Karussell, Wippe, Elefant
		return main.draussen.spaet.target(pos)
	if main.hmarkt and main.hmarkt._mein_helfer() >= 0:
		var b: Array = main.berufe.target(pos) if main.berufe else []
		return b if not b.is_empty() else main.hmarkt.trage_target(pos)
	if main.holz2:
		if main.holz2.schiebe_ich():
			return main.holz2.target(pos)
		for r in main.holz2.riesen.values():
			if r.tr.has(me):
				return main.holz2.target(pos)
	if main.schleichen.haelt(me):
		return ["affe_e", "halten"]
	if main.feste.wurf_aktiv:
		return ["fest", "wurf"]
	if main.funktionen and main.funktionen.duell and main.funktionen.duell.phase == "lauf" and main.funktionen.duell.meine_seite() >= 0:
		return ["fk", main.funktionen.duell.name, "takt"]  # im Duell zählt [E] nur auf den Trommelschlag
	var sp: Node = main.funktionen.spiel() if main.funktionen else null  # Update 169: Karaoke, Bowling, Tauziehen
	if sp:
		return ["fk", sp.name, "takt"]
	return []


## Auge und Blickrichtung. Handy: aus der Brust nach vorn, die Kamera schaut dort von oben.
func auge() -> Vector3:
	var lp = main.local_player
	return lp.global_position + Vector3(0, 1.0, 0) if lp.mob else lp.blick().origin


func richtung() -> Vector3:
	var lp = main.local_player
	return Vector3(-sin(lp.yaw), 0, -cos(lp.yaw)) if lp.mob else -lp.blick().basis.z


## Für die Blick-Tests der Module: Kosinus des Winkels zum Punkt, aber der Punkt zählt als Kugel (KUGEL).
## Liegt das Fadenkreuz in der Kugel, kommt fast 1 heraus; der genauere Treffer bleibt immer etwas größer.
func blick(p: Vector3, wer: Object = null) -> float:
	var fl: Vector3 = main.local_player.basis * Vector3(-sin(main.local_player.yaw), 0, -cos(main.local_player.yaw))  # basis: Update 218, kopfüber
	if fl.dot(p - main.local_player.global_position) < -0.3:
		return -1.0  # steht hinter dem Spieler, nur die Kamera sieht es noch vor sich
	var v := p - auge()
	var d := maxf(v.length(), 0.01)
	var w := acos(clampf(richtung().dot(v / d), -1.0, 1.0))
	if gemerkt.size() > 500:
		gemerkt.clear()
	gemerkt.append([p, w])
	if wer:
		var alt: Array = merk_wer.get(wer, [-1, p, 9.0])
		if alt[0] != Engine.get_process_frames() or w < alt[2]:
			merk_wer[wer] = [Engine.get_process_frames(), p, w]
	return cos(maxf(0.0, w - asin(minf(1.0, KUGEL * (2.0 if main.local_player.mob else (1.5 if main.mobile else 1.0)) / d)))) - w * 0.001


## Von mehreren Punkten [Ort, Reichweite, Kosinus] der, den man am genauesten ansieht, -1 = keiner
func bester(punkte: Array, wer: Object = null) -> int:
	var lp = main.local_player
	if lp == null or lp.cam == null or main.overlay_kind != "" or main.build_mode:
		return -1
	var wahl := -1
	var bd := -1.0
	for i in punkte.size():
		if main._flat(lp.global_position).distance_to(main._flat(punkte[i][0])) > punkte[i][1] or absf(lp.global_position.y - punkte[i][0].y) > 4.5:
			continue
		var d := blick(punkte[i][0], wer)
		if d > punkte[i][2] and d > bd:
			bd = d
			wahl = i
	return wahl


## Das eine Ziel für Anzeige und [E]
## Update 224: Mit einem Helfer auf der Schulter setzte [E] ihn vor jeder Kasse und Hecke nur ab. Wo er keine Arbeit bekommt oder im Wald,
## gilt das, was man genau ansieht: kaufen, bauen, abgeben, die Hecke, der Wächter, Opa
const MIT_HELFER := ["weg", "portal", "st", "tb", "bst", "bw", "amboss", "truhe", "regal", "waechter", "meinbaum", "gesch"]

func _trotz_helfer(z: Array, pos: Vector3) -> Dictionary:
	if z[0] != "hwt" or not main.hmarkt.absetz_art(pos, int(z[2]))[0] in ["nichts", "wald"]:
		return {}
	var kand := _kandidaten(pos).filter(func(k): return k.kreuz and (k.key[0] in MIT_HELFER or main.station_pos.has(k.key[0])) and (k.spot.is_empty() or _frei(k.p, k.spot)))
	kand.sort_custom(func(a, b): return a.w < b.w)
	return {} if kand.is_empty() else kand[0]


func suche() -> Array:
	var lp = main.local_player
	if lp == null or not is_instance_valid(lp) or lp.cam == null:
		_setze({"key": []})
		return ziel
	var pos: Vector3 = lp.global_position
	var z := _zustand(pos)
	if not z.is_empty():
		var statt := _trotz_helfer(z, pos)
		_setze({"key": z, "w": -9.0, "p": Vector3.INF, "kreuz": false, "spot": {}} if statt.is_empty() else statt)
		return ziel
	var kand := _kandidaten(pos)
	var lernt := _lernt()
	if lernt:
		var braucht: bool = main.tutor.bau_k != "" or str(main.tutor.schritte[main.tutor.schritt()][3]) in ["tool", "ausbau"]  # nur Bautafel, Amboss und Holzlager brauchen [E]
		kand = kand.filter(func(k): return braucht and k.p != Vector3.INF and main._flat(k.p).distance_to(main._flat(main.tutor.ziel)) < LERN_NAH)
		if kand.any(func(k): return k.key[0] == "amboss"):  # Lumi sagt Amboss: dann nicht das ganze Fenster der Schmiede aufmachen
			kand = kand.filter(func(k): return k.key[0] == "amboss")
	kand.sort_custom(func(a, b): return a.w < b.w)
	kreuz_da = kand.any(func(k): return k.kreuz and (k.spot.is_empty() or _frei(k.p, k.spot))) if zaehlen else false
	var best := {"key": []}
	for k in kand:
		if k.spot.is_empty() or _frei(k.p, k.spot):
			best = k
			break
	if not best.key.is_empty() and best.key != ziel:  # Hysterese: das alte Ziel bleibt, bis das neue deutlich besser ist
		for k in kand:
			if k.key == ziel and (k.w - best.w < BLEIB_KREUZ if best.kreuz else k.w - best.w < BLEIB or Time.get_ticks_msec() - seit_ms < BLEIB_MS) and (k.spot.is_empty() or _frei(k.p, k.spot)):
				best = k
				break
	if lernt:
		_setze(best)
		return ziel
	if best.key.is_empty():
		best = _wald(lp, pos)
	if best.key.is_empty() and main.handwerk:  # Kettensäge pflegen geht überall, wenn sonst nichts im Blick ist
		best = {"key": main.handwerk.target(pos)}
	if best.key.is_empty() and main.spiel and not (main.baustellen and main.baustellen.zu_bei(pos, 6.0)):  # Runde 215: der Würfeltisch gilt auch, ohne ihn anzusehen. Alle anderen Module sind oben schon gefragt, hier kamen sie ein zweites Mal dran
		best = {"key": main.spiel.target(pos), "w": 1.0, "p": Vector3.INF, "kreuz": false, "spot": {}}
	_setze(best)
	return ziel


## Runde 217: Lumis erste Schritte. Quaki, Sprössling und Stumpf boten sich an, während man noch laufen lernte: nur das Ziel des Schritts zählt.
## Wer einen Schritt lange liegen lässt, will sich umsehen: dann gilt wieder alles
const LERN_S := 45.0
const LERN_NAH := 7.0

func _lernt() -> bool:
	return main.tutor != null and int(main.cfg.get("tut", 0)) < main.tutor.basis and (main.tutor.step_t < LERN_S or main.tutor.lf.voll())


func _setze(k: Dictionary) -> void:
	if k.key != ziel:
		seit_ms = Time.get_ticks_msec()
	ziel = k.key
	ziel_spot = k.get("spot", {})
	anker = k.get("p", Vector3.INF)
	im_kreuz = k.get("kreuz", false)


# Runde 212 (Handy): alle Module auf einmal zu fragen war im Camp sechsmal je Sekunde ein kleiner Ruck. Jetzt kommt jedes Bild ein Teil dran,
# hinweis() nimmt die Antworten und fragt nur noch den Rest.
const VORAB_S := 0.12       # in dieser Zeit sind alle gefragt, hinweis() kommt alle 0,16 s
const VORAB_US := 800       # Runde 216: länger darf ein Teilschritt nicht rechnen, sonst kommt der Rest im nächsten Bild (main wartet kurz darauf)
const VORAB_MS := 700       # älter gilt nicht (hinweis() ruht zum Beispiel in Fenstern)
var vorab := {}            # Modul -> [Ziel, blick()-Punkte, wann]
var vorab_offen: Array = []
var vorab_je := 0
## Runde 215: auch die Orte im Umkreis kommen reihum dran, alle auf einmal waren alle halbe Sekunde der größte Teilschritt
const SAMMELN_NEU := 400          # ms, ab dann neu suchen
const SAMMELN_HOECHSTENS := 1500  # älter gilt nicht
var sammel_offen: Array = []
var sammel_nah: Array = []
var sammel_ort := Vector3.INF


func _sammel_schritt() -> void:
	var alt := [nah, nah_ort]
	nah = sammel_nah
	nah_ort = sammel_ort
	(sammel_offen.pop_front() as Callable).call()
	if sammel_offen.is_empty():
		nah_ms = Time.get_ticks_msec()
		return
	nah = alt[0]
	nah_ort = alt[1]


func vorab_schritt(d: float) -> void:
	var ende := Time.get_ticks_usec() + VORAB_US
	var lp = main.local_player
	if lp == null or not is_instance_valid(lp) or lp.cam == null or main.overlay_kind != "" or main.build_mode:
		return
	if vorab_offen.is_empty():
		if not vorab.is_empty():  # fertig, wartet auf hinweis()
			return
		var weg := _nur_abstand()
		vorab_offen = main._blick_module().filter(func(m): return m != null and m != main.funktionen and not m in weg and m.has_method("target")) + (main.funktionen.module if main.funktionen else [])
		if Time.get_ticks_msec() - nah_ms > SAMMELN_NEU:
			sammel_nah = []
			sammel_ort = lp.global_position
			sammel_offen = [_punkte_fest, _punkte_camp.bind(sammel_ort), _punkte_module, _punkte_wesen, _punkte_welt.bind(sammel_ort), _punkte_bauteile]
		vorab_je = ceili(vorab_offen.size() * clampf(d / VORAB_S, 0.1, 0.5))
	if not sammel_offen.is_empty():
		_sammel_schritt()
	for i in mini(vorab_je, vorab_offen.size()):
		var m: Object = vorab_offen.pop_back()
		vorab[m] = [fragen(m, lp.global_position), gemerkt.duplicate(), Time.get_ticks_msec()]
		if Time.get_ticks_usec() > ende:
			return


## Schon gefragt und nichts da? Das ist bei fast allen Modulen so
func vorab_leer(m: Object) -> bool:
	var v: Array = vorab.get(m, [])
	return not v.is_empty() and v[0].is_empty() and Time.get_ticks_msec() - int(v[2]) < VORAB_MS


## Ziel eines Moduls, danach stehen seine blick()-Punkte in gemerkt
func fragen(m: Object, pos: Vector3) -> Array:
	var v: Array = vorab.get(m, [])
	if not v.is_empty() and Time.get_ticks_msec() - int(v[2]) < VORAB_MS and not v[0].any(func(x): return typeof(x) == TYPE_OBJECT and not is_instance_valid(x)):
		gemerkt = v[1].duplicate()
		return v[0]
	gemerkt.clear()
	return m.target(pos)


func vorab_weg() -> void:
	vorab.clear()
	sammel_offen.clear()
	vorab_offen.clear()


func _kandidaten(pos: Vector3) -> Array:
	var out: Array = []
	_sammeln(pos)
	for s in nah:
		var k := _werten(s, pos)
		if not k.is_empty():
			var t: Array = s.key if s.key is Array else s.key.call(k.p)
			if not t.is_empty():
				k.key = t
				out.append(k)
	var weg := _nur_abstand()
	var i := 0
	for m in main._blick_module():
		i += 1
		if m == null or vorab_leer(m) or m in weg:
			continue
		var t: Array = fragen(m, pos) if m.has_method("target") else []
		if not t.is_empty():
			var k := _werten_punkt(m)
			k.key = t
			k.w += i * 0.0001
			out.append(k)
	if main.baustellen and not main.baustellen.zu_flaechen.is_empty():  # Update 149: leerer Bauplatz, dort gibt es nur die Bautafel
		out = out.filter(func(k): return str(k.key[0]) == "bst" or k.p == Vector3.INF or not main.baustellen.zu_bei(k.p))
	var bau := fest.filter(func(s): return s.drin and im_bau(s.key, pos))
	if not bau.is_empty():  # Update 201: in der Baustelle zählt nur die Baustelle, nicht was hinter der Wand liegt
		out = out.filter(func(k): return k.key == bau[0].key or k.p == Vector3.INF)
	return out


## Steht pos in der Baustelle key, die gerade gebaut wird?
func im_bau(key, pos: Vector3) -> bool:
	return key is Array and str(key[0]) == "bst" and fest.any(func(s): return s.drin and s.key is Array and s.key == key and _da(s.wo) and s.box.has_point(s.wo.global_transform.affine_inverse() * (pos + Vector3.UP)))


## Hotspot bewerten: {} = zu weit weg oder nicht im Blick
func _werten(s: Dictionary, pos: Vector3) -> Dictionary:
	if not _da(s.wo):
		return {}
	var xf: Transform3D = s.wo.global_transform if s.wo is Node3D else Transform3D(Basis(Vector3.UP, s.yaw), s.wo)
	var mitte: Vector3 = xf * s.box.get_center()
	var ab: float = main._flat(pos).distance_to(main._flat(mitte))
	if minf(ab, main._flat(pos).distance_to(main._flat(xf.origin))) > s.r:
		return {}
	var inv := xf.affine_inverse()
	if absf(pos.y + 1.0 - clampf(pos.y + 1.0, (xf * s.box.position).y, (xf * s.box.end).y)) > 2.5:
		return {}  # andere Etage
	var fw := richtung()
	var von := auge()
	von += fw * maxf(0.0, fw.dot(pos + Vector3(0, 1.2, 0) - von) - 0.3)  # was hinter dem Spieler steht, zählt nicht
	var w := acos(clampf(fw.dot((mitte - von).normalized()), -1.0, 1.0))
	var minus: float = VORRANG * s.prio
	if s.box.has_point(inv * von):  # man steht schon in der Kiste
		if w < deg_to_rad(50.0):
			return {"w": -0.8 + w * 0.2 - minus, "p": mitte, "kreuz": true, "spot": s}
		return {"w": 0.9, "p": mitte, "kreuz": false, "spot": s} if s.get("drin", false) else {}
	var q = s.box.intersects_segment(inv * von, inv * (von + fw * 30.0))
	if q != null:
		var qp: Vector3 = xf * (q as Vector3)
		return {"w": -1.0 + w * 0.2 + von.distance_to(qp) * 0.03 - minus, "p": qp, "kreuz": true, "spot": s}
	if s.strahl:
		return {}
	var lok: Vector3 = inv * (von + fw * maxf(0.5, fw.dot(mitte - von)))
	var np: Vector3 = xf * lok.clamp(s.box.position, s.box.end)
	var w2 := acos(clampf(fw.dot((np - von).normalized()), -1.0, 1.0))
	if w2 > KEGEL:
		return {}
	return {"w": w2 / KEGEL + 0.3 * ab / s.r - minus, "p": np, "kreuz": false, "spot": s}


## Ziel eines Moduls mit eigenem Blick-Test: der Punkt, den es zuletzt mit blick() geprüft hat
func _werten_punkt(m: Object) -> Dictionary:
	var b: Array = []
	for g in gemerkt:
		if b.is_empty() or g[1] < b[1]:
			b = g
	if b.is_empty() and merk_wer.has(m) and Engine.get_process_frames() - int(merk_wer[m][0]) < 3:
		b = [merk_wer[m][1], merk_wer[m][2]]
	if b.is_empty():
		return {"w": 0.3 - VORRANG, "p": Vector3.INF, "kreuz": false, "spot": {}}
	var d: float = auge().distance_to(b[0])
	var rest := maxf(0.0, float(b[1]) - asin(minf(1.0, KUGEL / maxf(d, 0.01))))
	if rest <= 0.0:
		return {"w": -1.0 + float(b[1]) * 0.2 + main.local_player.global_position.distance_to(b[0]) * 0.03 - VORRANG, "p": b[0], "kreuz": true, "spot": {}}
	return {"w": rest / KEGEL + 0.2 - VORRANG, "p": b[0], "kreuz": false, "spot": {}}


## Freie Sicht: eine Wand oder ein Haus davor zählt, Bäume und Kleinkram nicht
func _frei(p: Vector3, s: Dictionary) -> bool:
	var lp = main.local_player
	var fw := richtung()
	var von := auge()
	von += fw * maxf(0.0, fw.dot(lp.global_position + Vector3(0, 1.2, 0) - von) - 0.3)
	var aus: Array[RID] = [lp.get_rid()]
	var xf: Transform3D = s.wo.global_transform if s.wo is Node3D else Transform3D(Basis(Vector3.UP, s.yaw), s.wo)
	for i in 4:
		var q := PhysicsRayQueryParameters3D.create(von, p, 1, aus)
		var hit: Dictionary = lp.get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty() or hit.position.distance_to(p) < 0.3 or s.box.grow(0.3).has_point(xf.affine_inverse() * hit.position):
			return true
		if s.wo is Node and (s.wo as Node).is_ancestor_of(hit.collider):
			return true
		if not hit.collider.has_meta("tree_index") and _gross(hit.collider, hit.shape):
			return false
		aus.append(hit.rid)
	return true


func _gross(c: Object, i: int) -> bool:
	if not c is CollisionObject3D:
		return true
	var sh: Shape3D = c.shape_owner_get_shape(c.shape_find_owner(i), 0)
	if sh is BoxShape3D:
		return maxf(sh.size.x, sh.size.z) > 1.8 and sh.size.y > 1.2
	return not (sh is SphereShape3D or sh is CapsuleShape3D or sh is CylinderShape3D)


## Bäume: Namen ritzen am Baum im Fadenkreuz, Wurzelstock am Boden im Fadenkreuz
func _wald(lp: Node, pos: Vector3) -> Dictionary:
	var hit: Dictionary = lp._aim(4.0)
	if not hit.is_empty() and is_instance_valid(hit.collider) and hit.collider.has_meta("tree_index"):
		var i: int = hit.collider.get_meta("tree_index")
		if main.holz2 and not main.meld._lernt() and main.holz2.darf_ritzen(i, pos):  # Runde 201: in der Einführung lenkt es ab
			return {"key": ["h2", "ritzen", i], "p": hit.position, "kreuz": true}
	var fw := richtung() if not lp.mob else (richtung() + Vector3(0, -0.6, 0)).normalized()
	if main.welt3 and fw.y < -0.05:
		var von := auge()
		var g := von + fw * ((von.y - 0.3) / -fw.y)
		if main._flat(g).distance_to(main._flat(pos)) < 4.0:
			var t: Array = main.welt3.target(g)
			if not t.is_empty() and main._flat(pos).distance_to(main.tree_pos(int(t[1]))) < main.tree_r(int(t[1])) + 2.6:
				return {"key": t, "p": g, "kreuz": true}
	return {"key": []}


# ---------------------------------------------------------------- Hinweis

## tr("[E] ...") nennt am Handy schon "[Benutzen]", am PC die umgelegte Taste. Ohne "[E]" gälte das Ziel als gesperrt, und Drücken täte nichts
func mit_taste(s: String) -> String:
	return s.replace(tr("[E]"), "[E]")


## Runde 214 (Handy): wer still steht und nichts tut, hat noch dasselbe Ziel. Dann sucht main nur zweimal statt sechsmal je Sekunde
var lage_alt: Array = []
var wach_ms := -9999
func bewegt() -> bool:
	return Time.get_ticks_msec() - wach_ms < 1500 or _lage() != lage_alt


func _lage() -> Array:
	var lp = main.local_player
	return [lp.global_position.snappedf(0.1), snappedf(lp.yaw, 0.02), snappedf(lp.pitch, 0.02), main.overlay_kind, main.build_mode] if is_instance_valid(lp) else []


## Text zum Ziel. Ein Ziel ohne Text gibt es nicht: geht es gerade nicht, steht der Grund da (ohne "[E]").
func hinweis(aus_vorab := false) -> String:
	lage_alt = _lage()
	if not aus_vorab:
		vorab_weg()
	text = mit_taste(main._interact_prompt())
	if main.funktionen and not ziel.is_empty():
		text = main.funktionen.tierstimme.umnennen(ziel, text)
	vorab_weg()
	an_ms = Time.get_ticks_msec()
	an_ort = main.local_player.global_position if main.local_player else Vector3.INF
	if ziel.is_empty():
		geht = false
		_umriss()
		return ""
	if text == "" and str(ziel[0]) != "dorf" and not "nix" in ziel and not "takt" in ziel:  # "nix": verwandelt (grossmomente.gd)
		text = _grund()
	geht = "[E]" in text or main.fish_state != ""
	_umriss()
	if e_ms > 0 and Time.get_ticks_msec() - e_ms < PUFFER_MS:
		main._interact.call_deferred()
	e_ms = -9999
	return text


func _grund() -> String:
	for m in main._blick_module():
		if m and m.has_method("grund") and m.has_method("target") and _gehoert(m):
			var g: String = m.grund(ziel)
			if g != "":
				return g
	return "Das geht gerade nicht."


func _gehoert(m: Object) -> bool:
	return {"regal": main.regal, "wb": main.werkbank2, "st": main.stationen, "tb": main.tbaum, "ind": main.industrie, "amboss": main.schmiede2}.get(str(ziel[0])) == m


## [E] gedrückt: true = nichts tun (Grund wird gezeigt oder der Druck gemerkt)
func gesperrt() -> bool:
	if main.local_player == null:
		return true
	wach_ms = Time.get_ticks_msec()
	e_ms = -9999
	if ziel.is_empty() or Time.get_ticks_msec() - an_ms > 200 or an_ort.distance_to(main.local_player.global_position) > 1.5:
		hinweis()  # Anzeige ist alt: sofort neu suchen, sonst gilt genau das angezeigte Ziel
	if ziel.is_empty():
		e_ms = Time.get_ticks_msec()
		return true
	if geht or text == "":
		return false
	main.notify_local(text)
	main.play_sfx("kette", null, -10.0, 1.2)
	return true


## Ort für die Hinweis-Pille: über dem Ziel (INF = Ziel ohne Ort)
func oben() -> Vector3:
	if ziel.is_empty() or anker == Vector3.INF:
		return Vector3.INF
	if ziel_spot.is_empty():
		return anker + Vector3(0, 0.55, 0)
	var s := ziel_spot
	if not _da(s.wo):
		return Vector3.INF
	var o := _ort(s.wo)
	return Vector3(o.x, minf(o.y + s.box.end.y, anker.y + 1.2), o.z)


# ---------------------------------------------------------------- Umriss

var um_key: Array = []

func _umriss() -> void:
	if headless:
		return
	if ziel != um_key:
		um_key = ziel
		_huellen_setzen(_vorbilder() if not ziel.is_empty() and not main.komfort.hud_aus else [])
	if mat:
		mat.set_shader_parameter("farbe", GOLD if geht else GRAU)


func _vorbilder() -> Array:
	var n = ziel_spot.get("node")
	if ziel.size() > 2 and str(ziel[0]) == "fk" and str(ziel[2]) in ["brunnen", "platz", "stand", "brett", "tafel"]:  # ganze Stände der Spaß-Ecke
		var fm := main.funktionen.get_node_or_null(str(ziel[1])) as Node
		n = fm.get("node") if fm else null
	if not ziel.is_empty() and str(ziel[0]) == "halle":  # Hebel, Knopf, Chips, Schale: nur dieses Teil
		n = main.halle.teil_node(ziel)
		if n == null:
			return []
	var out: Array = []
	if n != null and is_instance_valid(n):
		out = _modelle(n)
	elif anker != Vector3.INF:
		out = _modelle_bei(_ort(ziel_spot.wo) + Vector3(0, minf(1.0, ziel_spot.box.end.y * 0.5), 0) if not ziel_spot.is_empty() else anker)
	out = out.filter(func(m): return m.is_visible_in_tree() and maxf(m.get_aabb().size.x, m.get_aabb().size.z) < 20.0 and not _durchsichtig(m))
	out.sort_custom(func(a, b): return _raum(a) > _raum(b))
	return out.slice(0, HUELLEN)


func _raum(m: MeshInstance3D) -> float:
	return (m.global_transform * m.get_aabb()).get_volume()


func _durchsichtig(m: MeshInstance3D) -> bool:
	var x := m.get_active_material(0) if m.mesh.get_surface_count() > 0 else null
	return x is BaseMaterial3D and (x as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED


## Modell am Punkt: das kleinste, dessen Kiste den Punkt enthält, sonst das nächste. Kleine Gruppen (ein Stand aus Teilen) ganz.
func _modelle_bei(p: Vector3) -> Array:
	for rad in [0.15, 0.9]:
		var best: MeshInstance3D = null
		var bw := INF
		for id in RenderingServer.instances_cull_aabb(AABB(p - Vector3.ONE * rad, Vector3.ONE * rad * 2.0), main.get_world_3d().scenario):
			var m := instance_from_id(id) as MeshInstance3D
			if m == null or m.mesh == null or m.has_meta("umriss") or main.players_node.is_ancestor_of(m) or not m.is_visible_in_tree() or _durchsichtig(m):
				continue
			var b: AABB = m.global_transform * m.get_aabb()
			if maxf(b.size.x, b.size.z) > 9.0 or b.size.y < 0.1:
				continue
			var w := b.get_volume() if rad < 0.5 else b.get_center().distance_to(p)
			if w < bw:
				bw = w
				best = m
		if best:
			var e := best.get_parent() as Node3D
			if e and e != main and e.get_parent() != null:
				var g := _modelle(e)
				var box := AABB()
				for m in g:
					var b: AABB = m.global_transform * m.get_aabb()
					box = b if box.size == Vector3.ZERO else box.merge(b)
				if g.size() <= HUELLEN and maxf(box.size.x, box.size.z) < 4.5:
					return g
			return [best]
	return []


func _huellen_setzen(vor: Array) -> void:
	if mat == null:
		mat = ShaderMaterial.new()
		mat.shader = load("res://shaders/umriss.gdshader")
		mat.render_priority = 127
		var maske := ShaderMaterial.new()
		maske.shader = load("res://shaders/umriss_maske.gdshader")
		maske.render_priority = 126
		for i in HUELLEN:
			huellen.append([_huelle(mat), null, _huelle(maske)])
	for i in HUELLEN:
		var h: MeshInstance3D = huellen[i][0]
		var v: MeshInstance3D = vor[i] if i < vor.size() else null
		h.mesh = _netz(v) if v else null
		huellen[i][1] = v
		huellen[i][2].mesh = v.mesh if v else null
		h.visible = h.mesh != null
		huellen[i][2].visible = h.visible
	_process(0.0)


func _huelle(m: ShaderMaterial) -> MeshInstance3D:
	var h := MeshInstance3D.new()
	h.material_override = m
	h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	h.top_level = true
	h.set_meta("umriss", true)
	h.set_meta("darf_rein", true)  # campcheck: liegt absichtlich um ein Modell
	add_child(h)
	return h


func _netz(v: MeshInstance3D) -> Mesh:
	var g := v.global_basis.get_scale()
	var dick := HUELLE / maxf(0.05, absf(g.x + g.y + g.z) / 3.0)   # gespiegelte Teile haben negatives Maß
	var key := [v.mesh, snappedf(dick, 0.005)]
	if not netze.has(key):
		if netze.size() > 60:
			netze.clear()
		netze[key] = v.mesh.create_outline(dick)
	return netze[key]


func _process(d: float) -> void:
	if main.mobile and main.in_game and not headless:
		vorab_schritt(d)
	if huellen.is_empty():
		return
	var an: bool = not um_key.is_empty() and main.overlay_kind == "" and not main.build_mode and not (main.schmiede2 and main.schmiede2.aktiv())
	for h in huellen:
		if h[1] == null:
			continue
		if not is_instance_valid(h[1]) or not an or not h[1].is_visible_in_tree():
			h[0].visible = false
			h[2].visible = false
			continue
		h[0].visible = true
		h[2].visible = true
		h[0].global_transform = h[1].global_transform
		h[2].global_transform = h[1].global_transform


# ---------------------------------------------------------------- Prüfung (--selftest)

## Kiste, Kegel, Vorrang, Grund und Hysterese an künstlichen Hotspots
func selftest(fails: Array) -> void:
	var lp = main.local_player
	var alt := [lp.global_position, lp.yaw, lp.pitch]
	var o := Vector3(900, 0, 900)
	lp.global_position = o
	lp.yaw = 0.0
	lp.pitch = 0.0
	lp.pivot.rotation = Vector3.ZERO
	lp.force_update_transform()
	var fw := main._flat(richtung()).normalized() as Vector3
	var re := fw.cross(Vector3.UP)
	var vorn := add(o + fw * 3.0 + re * 0.9, ["t132", "vorn"], {"gr": Vector3(1, 3, 1), "r": 5.0})
	var hinten := add(o - fw * 2.0, ["t132", "hinten"], {"gr": Vector3(1, 3, 1), "r": 5.0, "prio": 2})
	var seite := add(o + fw * 3.0 + re * 2.6, ["t132", "seite"], {"gr": Vector3(1, 3, 1), "r": 5.0, "prio": 2})
	if _werten(vorn, o).get("kreuz", false) != true:
		fails.append("interact_strahl")
	if not _werten(hinten, o).is_empty():
		fails.append("interact_hinten")
	var ws := _werten(seite, o)
	if ws.is_empty() or ws.kreuz or ws.w <= _werten(vorn, o).w:
		fails.append("interact_vorrang")
	nah_ms = -9999
	if suche() != ["t132", "vorn"] or not im_kreuz:
		fails.append("interact_suche %s" % str(ziel))
	fest.erase(vorn)
	nah_ms = -9999
	seit_ms = 0
	if suche() != ["t132", "seite"] or im_kreuz:
		fails.append("interact_kegel %s" % str(ziel))
	fest.erase(hinten)
	fest.erase(seite)
	var frei: int = main.unlocked_zone
	main.unlocked_zone = 22
	for i in 90:  # Runde 210: rundherum an jeder Stelle der Hecke gibt es das [E]
		nah_ort = main.grenze(i * TAU / 90.0, main.ZR[22]) + (main.CENTER - main.grenze(i * TAU / 90.0, main.ZR[22])).normalized() * 2.5
		nah = []
		_punkte_camp(nah_ort)
		if not nah.any(func(s): return s.key is Array and s.key == ["weg"]):
			fails.append("interact_hecke %d" % (i * 4))
			break
	main.unlocked_zone = frei
	nah_ms = -9999
	for i in 60:  # Kombo-Punkt: immer auf dem Teil des Stamms, den man vom Spieler aus sieht
		var info := {"pos": Vector3(900, 0, 900), "r": 0.4 + (i % 6) * 0.5, "h": 12.0}
		lp.global_position = info.pos + Vector3(info.r + 0.45 + (i % 4) * 1.2, 0, 0).rotated(Vector3.UP, i * 0.7)
		lp.weak_key = "t%d" % i
		lp._place_weak(info)
		if lp.weak_nrm.angle_to(main._flat(lp.global_position - info.pos)) > lp._weak_rand(info) * 0.75:
			fails.append("kombo_punkt %d" % i)
	lp._hide_weak()
	for g in [["regal"], ["wb", "projekt"], ["wb", "basis"], ["st", "ausbau", "muehle"], ["tb", "axt"], ["ind", "m0"], ["amboss", "tool"]]:
		_setze({"key": g})
		if _grund() == "":
			fails.append("interact_grund %s" % str(g))
	_setze({"key": []})
	lp.global_position = main.station_nodes.rucksack.global_position - fw * 2.5  # Runde 224: mit einem Helfer auf der Schulter geht der Laden trotzdem
	lp.force_update_transform()
	nah_ms = -9999
	var tr_alt: Dictionary = main.hmarkt.traeger
	main.hmarkt.traeger = {0: main._my_id()}
	if main.hmarkt.absetz_art(lp.global_position, 0)[0] == "nichts" and _trotz_helfer(["hwt", "ab", 0], lp.global_position).is_empty():
		fails.append("interact_helfer_laden")
	if not _trotz_helfer(["hwt", "ab", 0], main.FIRE_POS).is_empty():
		fails.append("interact_helfer_feuer")
	main.hmarkt.traeger = tr_alt
	var fenster: String = main.overlay_kind  # Runde 212: auf mehrere Bilder verteilt gefragt kommt dasselbe Ziel heraus
	main.overlay_kind = ""
	var gefunden := 0
	for k in main.station_nodes:
		lp.global_position = main.station_nodes[k].global_position - fw * 2.5
		lp.force_update_transform()
		vorab_weg()
		nah_ms = -9999
		_setze({"key": []})
		var direkt := str(suche())
		gefunden += int(direkt != "[]")
		for i in 12:
			vorab_schritt(0.016)
		nah_ms = -9999
		_setze({"key": []})
		if vorab.is_empty() or str(suche()) != direkt:
			fails.append("interact_vorab %s %d %s %s" % [k, vorab.size(), direkt, ziel])
	if gefunden == 0:
		fails.append("interact_vorab ohne Ziel")
	vorab_weg()
	_setze({"key": []})
	main.overlay_kind = fenster
	for k in main.station_nodes:  # Kiste muss das ganze Modell fassen, nicht nur ein Kleinteil unterm Dach
		var b := _knoten_box(main.station_nodes[k])
		if b.position.y > 1.0 or maxf(b.size.x, b.size.z) < 1.0:
			fails.append("interact_kiste %s %s" % [k, b])
	nah_ms = -9999
	lp.global_position = alt[0]
	lp.yaw = alt[1]
	lp.pitch = alt[2]


## Kontrollbilder (--hochbild): Kombo-Punkt an dicken Bäumen, steil nach oben schauen, Umriss am Ziel
static func posen(m: Node) -> void:
	var lp = m.local_player
	var ich := func(ego: bool):
		if lp.first_person != ego:
			lp.toggle_view()
	var baum := func(z: int, gr: int) -> int:
		for i in m.t_pos.size():
			if m.t_state[i] == 0 and int(m.t_zone[i]) == z and int(m.t_size[i]) == gr:
				return i
		return -1
	for z in [1, 3, 8, 16]:
		for ego in [false, true]:
			m.shot_posen.append(["kombo_z%d_%s" % [z, "ego" if ego else "drit"], func():
				var i: int = baum.call(z, 2)
				var p: Vector3 = m.tree_pos(i)
				m.unlocked_zone = maxi(m.unlocked_zone, z)
				m.build_all_near(p)
				m._pose(p + Vector3(0, 0.5, m.tree_r(i) + 1.6), p, -0.25)
				ich.call(ego)
				await m.get_tree().create_timer(1.0).timeout
				print("KOMBO z", z, " r ", m.tree_r(i), " key ", lp.weak_key, " weak ", lp.weak_pos - p)])
	for ego in [false, true]:
		for pi in [0.45, 0.9]:
			for ort in ["muehle", "baum", "huette", "spieler"]:
				m.shot_posen.append(["hoch_%s_%s_%d" % [ort, "ego" if ego else "drit", int(pi * 100)], func():
					var p: Vector3 = m.SPAWN
					var ab := 7.0
					if ort == "baum":
						var i: int = baum.call(3, 2)
						p = m.tree_pos(i)
						ab = m.tree_r(i) + 1.6
						m.build_all_near(p)
					elif ort != "spieler":
						p = m.station_pos[ort]
					m._pose(p + Vector3(0, 0.5, ab), p, pi)
					ich.call(ego)
					await m.get_tree().create_timer(1.0).timeout
					print("HOCH ", ort, " cam ", lp.cam.global_position - lp.global_position, " arm ", lp.spring.get_hit_length(), " hinweis ", m.prompt_label.text)])


## Kontrollbilder (--zielbild): Umriss, Hinweis über dem Ding und Grund, von schräg vorne in Schulter- und Ego-Sicht
static func posen_ziel(m: Node) -> void:
	var lp = m.local_player
	var orte := {
		"werkbank": func(): return m.werkbank2.st.global_position + Vector3(0, 1.0, 0),
		"regal": func(): return m.regal.node.global_position + Vector3(0, 1.2, 0),
		"bewerber": func(): return m.hmarkt.figs[0][0].global_position + Vector3(0, 1.1, 0),
		"axtstaender": func(): return m.beute.staender.global_position + Vector3(0, 0.9, 0),
		"muehle": func(): return m.station_pos.muehle + Vector3(0, 2.0, 0),
		"radio": func(): return m.RADIO_POS + Vector3(0, 0.9, 0),
		"brett": func(): return m.AUF_POS + Vector3(0, 1.4, 0),
		"post": func(): return m.dorf.POST_POS + Vector3(0, 0.9, 0),
		"tippbuch": func(): return m.tutor.pult.global_position + Vector3(0, 1.1, 0),
		"schrank": func(): return m.schrank.root.global_position + Vector3(0, 1.1, 0),
		"musiker": func(): return m.dorf.ronny.global_position + Vector3(0, 1.0, 0),
		"album": func(): return m.funktionen.natur.node.global_transform * (m.funktionen.natur.PULT.blatt + Vector3(0, 1.1, 0)),
		"brunnen": func(): return m.funktionen.brunnen.node.global_transform * Vector3(0, 0.8, 0),
		"duell": func(): return m.funktionen.duell.node.global_transform * Vector3(0, 1.0, 0.6),
		"flohmarkt": func(): return m.funktionen.flohmarkt.node.global_transform * (m.funktionen.flohmarkt.STAND + Vector3(0, 1.1, 0)),
		"wetterwette": func(): return m.funktionen.wetterwette.node.global_transform * Vector3(0, 1.5, -0.1),
		"messtafel": func(): return m.funktionen.messen.node.global_transform * Vector3(0.1, 1.5, 0),
	}
	var nur := ""  # --zielnur=duell,brunnen
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--zielnur="):
			nur = a.trim_prefix("--zielnur=")
	for nm in orte:
		if nur != "" and not nm in nur.split(","):
			continue
		for ego in [false, true]:
			m.shot_posen.append(["ziel_%s_%s" % [nm, "ego" if ego else "drit"], func():
				m.day_time = 0.5
				var z: Vector3 = orte[nm].call()
				var best := Vector3.ZERO
				var frei := -1.0
				for a in 16:  # dort hin, wo die Sicht am freisten ist
					var p: Vector3 = m._flat(z) + Vector3(cos(a * TAU / 16.0), 0, sin(a * TAU / 16.0)) * (5.5 if nm == "muehle" else 2.4)
					var q := PhysicsRayQueryParameters3D.create(z, p + Vector3(0, 1.6, 0) + (p - m._flat(z)) * 2.0, 1)
					var h: Dictionary = lp.get_world_3d().direct_space_state.intersect_ray(q)
					var f: float = 99.0 if h.is_empty() else h.position.distance_to(z)
					if f > frei:
						frei = f
						best = p
				m._pose(best + Vector3(0, 0.4, 0), z, 0.0)
				if not ego and lp.first_person:
					lp.toggle_view()
				for i in 3:  # Kamera genau auf das Ding richten
					await m.get_tree().create_timer(0.3).timeout
					var v: Vector3 = z - lp.cam.global_position
					lp.yaw = atan2(-v.x, -v.z)
					lp.pitch = atan2(v.y, Vector2(v.x, v.z).length())
				await m.get_tree().create_timer(0.4).timeout
				print("ZIEL ", nm, " ", ego, " ", m.interact.ziel.filter(func(x): return not x is Object), " kreuz ", m.interact.im_kreuz, " | ", m.interact.text)])
