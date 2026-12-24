extends "res://spaet_ding.gd"
## vv-mitte, Zone 6: das Schiff im Baum. Ein altes Schiff hängt hoch in den Teak-Bäumen, niemand weiß warum. Die Wendeltreppe führt an Deck:
## das Steuerrad lässt das ganze Schiff knarren und schaukeln, die Glocke hört man weit, und vorne steht die Kanone.
## Auf dem Fass liegt das Logbuch (logbuch.gd): jeden Camp-Tag kommt eine Seite per Flaschenpost, die leeren Flaschen sammeln sich auf der Reling.
## Wer hineinklettert, fliegt hoch über die Baumkronen und landet weich im Laubhaufen. Drei weitere Ziele kauft man am Holzbrett (wuensche.gd):
## Blütenkissen und Planschfass liegen ein Stück weiter im Wald, von der Riesen-Trommel (vv-kauf) hüpft man noch einmal hoch. Am Steuerrad dreht man die Kanone zum nächsten. Der eigene Spieler fährt über player.gd (fahrt).

const SGLB := "res://models/baumschiff.glb"
const DGLB := "res://models/schiffsding.glb"
const WGLB := "res://models/waldwunsch.glb"
const LOG := preload("res://logbuch.gd")
const DECK := 9.6                              # Zahlen wie in art/baumschiff.py
const HECK := -5.2
const BUG := 5.4
const FUSS := Vector3(-2.8, 0, 0)
const RAD := Vector3(-3.8, DECK + 1.35, 0)
const GLOCKE := Vector3(1.15, DECK + 2.3, 0)
const KANONE := Vector3(3.75, DECK + 0.95, 0)
const HAUFEN := Vector3(3.2, 0.7, -8.4)
## Ziele der Kanone: [Name, Modell, Wunsch, Landehöhe, Ton, Farben der Spritzer]. Das erste liegt fest neben dem Schiff.
const ZIELE := [
	["Laubhaufen", "Laubhaufen", "", 0.7, "raschel", [Color(0.9, 0.55, 0.15), Color(0.95, 0.75, 0.25), Color(0.7, 0.72, 0.25)]],
	["Blütenkissen", "Bluetenkissen", "ziel1", 1.0, "raschel", [Color(0.97, 0.55, 0.72), Color(1.0, 0.8, 0.88), Color(1.0, 0.84, 0.3)]],
	["Planschfass", "Planschfass", "ziel2", 1.0, "platsch", [Color(0.35, 0.72, 0.85), Color(0.7, 0.92, 1.0), Color(0.95, 0.98, 1.0)]],
	["Riesen-Trommel", "Riesentrommel", "ziel3", 1.5, "bumm", [Color(0.96, 0.92, 0.82), Color(0.86, 0.35, 0.25), Color(0.95, 0.74, 0.25)]],
]
const TROMMEL := 3
const ZIEL_R := 4.2
const FASS := Vector3(-1.75, DECK, 1.5)
const LUNTE := 1.6
const FLUG := 6.4
const HUPF := 2.4                              # von der Trommel geht es noch einmal hoch
const NEBEN := Vector3(0, -1.4, -3.3)          # und dann neben die Trommel
const HOCH := 40.0
const NEIG := -0.35                            # die Kanone zeigt ein wenig nach vorn

var fliegt := {}             # Spieler -> Sekunden seit dem Einsteigen
var wohin := {}              # Spieler -> Ziel, auf das die Kanone beim Einsteigen stand
var _orte := []              # Ziele 1 bis 3 in der Welt
var haufen: Array = []
var schiff: Node3D
var rad: Node3D
var glocke: Node3D
var kanone: Node3D
var flasche: Node3D          # die neue auf dem Fass
var leere: Array = []        # die gelesenen auf der Reling
var schaukel := 0.0
var rad_v := 0.0
var glocke_t := 9.0
var knall_t := 9.0
var trommel_t := 9.0
var letzter := {}


## Höhe über alles: Lunte, dann in hohem Bogen in den Laubhaufen
static func bahn(t: float, ende := HAUFEN) -> Vector3:
	var start := KANONE + Vector3(0, 0.1, 0)
	if t < LUNTE:
		return start
	var u := clampf((t - LUNTE) / FLUG, 0.0, 1.0)
	return start.lerp(ende, u) + Vector3(0, 4.0 * HOCH * u * (1.0 - u), 0)


## Der ganze Weg zum Ziel i, bei der Trommel mit dem zweiten Hüpfer
func weg(t: float, i: int) -> Vector3:
	var ende := landung(i)
	if i != TROMMEL or t <= LUNTE + FLUG:
		return bahn(t, ende)
	var u := clampf((t - LUNTE - FLUG) / HUPF, 0.0, 1.0)
	return ende.lerp(ende + NEBEN, u) + Vector3(0, 4.0 * 7.0 * u * (1.0 - u), 0)


static func dauer(i: int) -> float:
	return LUNTE + FLUG + (HUPF if i == TROMMEL else 0.0)


## Freie Stellen im Wald für die Ziele 1 bis 3 (Weltpunkte), hängt nur von der Karte ab. spaetzonen._felder_bauen hält sie frei
func ziel_orte() -> Array:
	if _orte.is_empty():
		sp.eigen_frei_halten(Vector3.ZERO)  # erst stehen alle anderen Plätze fest, das ruft einmal hierher zurück
	if not _orte.is_empty():
		return _orte
	var meiden: Array = sp._meiden(z)
	for i in ZIELE.size() - 1:
		var best := Vector3.INF
		var bw := -INF
		for k in 72 if i < 2 else 144:
			var p: Vector3 = main._flat(welt(P(k * 15.0, 27.0 + 3.5 * (k / 24))))
			var frei := 12.0
			for m in meiden:
				frei = minf(frei, main._flat(m[0]).distance_to(p) - float(m[1]) - ZIEL_R)
			for q in _orte:
				frei = minf(frei, p.distance_to(q) - 30.0)
			if frei <= bw or main._on_trail(p, ZIEL_R + 1.5) or sp.frei_halten(p, ZIEL_R):
				continue
			if range(8).any(func(w): return main.zone_at(p + P(w * 45.0, ZIEL_R + 2.0)) != z):
				continue
			best = p
			bw = frei
		if best != Vector3.INF:
			_orte.append(best)
	return _orte


func hat_ziel(i: int) -> bool:
	return i == 0 or i <= ziel_orte().size() and main.funktionen.wuensche.hat(ZIELE[i][2])


## Landepunkt (lokal)
func landung(i: int) -> Vector3:
	return HAUFEN if i == 0 or i > ziel_orte().size() else hier(ziel_orte()[i - 1]) + Vector3(0, ZIELE[i][3], 0)


## Worauf zeigt die Kanone?
func ziel() -> int:
	var i := int(daten().get("ziel", 0))
	return i if i >= 0 and i < ZIELE.size() and hat_ziel(i) else 0


## das nächste, das schon gekauft ist
func naechstes_ziel() -> int:
	for k in range(1, ZIELE.size()):
		var i := (ziel() + k) % ZIELE.size()
		if hat_ziel(i):
			return i
	return 0


func _haufen_bauen() -> void:
	for i in range(1, ZIELE.size()):
		if haufen[i] == null and hat_ziel(i):
			var o := landung(i) * Vector3(1, 0, 1)
			haufen[i] = teil_aus(DGLB if i != TROMMEL else WGLB, ZIELE[i][1], o, 0.7 * i, null)
			if i >= 2:
				rohr(2.35 if i == 2 else 2.2, 0.95 if i == 2 else 1.5, o)
			licht(o + Vector3(0, 2.6, 0), Color(1.0, 0.8, 0.5), 8.0, 1.6)


static func halb(x: float) -> float:
	var s := (x - HECK) / (BUG - HECK)
	return 1.75 + 0.5 * minf(1.0, s * 3.0) if s < 0.5 else 2.25 * maxf(0.0, 1.0 - pow((s - 0.5) / 0.5, 2.3)) + 0.06


func _s(mesh: String, pos := Vector3.ZERO, eltern: Node3D = null) -> MeshInstance3D:
	return teil_aus(SGLB, mesh, pos, 0.0, eltern)


func bauen() -> void:
	_s("Baum")
	_s("Laubhaufen", Vector3(HAUFEN.x, 0, HAUFEN.z))
	haufen = [null, null, null, null]
	schiff = Node3D.new()
	node.add_child(schiff)
	_s("Schiff", Vector3.ZERO, schiff)
	_s("Staender", Vector3(-4.1, DECK, 0), schiff)
	rad = _s("Rad", RAD, schiff)
	glocke = _s("Glocke", GLOCKE, schiff)
	_s("Lafette", Vector3(KANONE.x, DECK, 0), schiff)
	kanone = _s("Kanone", KANONE, schiff)
	kanone.rotation.x = NEIG
	teil_aus(DGLB, "Buchfass", FASS, PI, schiff)
	flasche = teil_aus(DGLB, "Flasche", FASS + Vector3(0.62, 0, -0.1), 0.0, schiff)
	flasche.scale = Vector3.ONE * 1.5
	leere = []
	for i in LOG.SEITEN.size():
		var x := -3.3 + i * 0.3
		leere.append(teil_aus(DGLB, "Flasche", Vector3(x, DECK + 1.05, halb(x) * 1.03), 0.0, schiff))
	rohr(0.45, 0.95, FASS)
	rohr(1.9, 7.4, FUSS)
	rohr(0.72, 16.0, Vector3(1.9, 0, 0))
	wendel(1.9, 4.1, DECK, -30.0, 440.0, 0.2, FUSS)
	var l := PackedVector3Array()
	var r := PackedVector3Array()
	for i in 13:
		var x := lerpf(HECK, BUG, i / 12.0)
		l.append(Vector3(x, DECK, -halb(x)))
		r.append(Vector3(x, DECK, halb(x)))
	band(l, r)
	var hoch := func(v: Vector3): return v + Vector3(0, 1.35, 0)
	band(r, PackedVector3Array(Array(r).map(hoch)))
	for teil_ in [[HECK, -2.35], [0.75, BUG]]:  # vorne ist die Reling offen, dort kommt die Treppe an
		var u := PackedVector3Array()
		for i in 7:
			var x := lerpf(teil_[0], teil_[1], i / 6.0)
			u.append(Vector3(x, DECK, -halb(x)))
		band(u, PackedVector3Array(Array(u).map(hoch)))
	band(PackedVector3Array([l[0], r[0]]), PackedVector3Array([hoch.call(l[0]), hoch.call(r[0])]))
	kiste(Vector3(7.0, 1.6, 0.4), Vector3(-1.7, 8.75, -1.75))  # Bordwand neben der Treppe
	kiste(Vector3(0.4, 1.3, 0.5), Vector3(-4.1, DECK + 0.65, 0))
	rohr(0.75, 1.5, Vector3(KANONE.x, DECK, 0))
	licht(Vector3(0.6, DECK + 2.8, -1.2), Color(1.0, 0.78, 0.42), 9.0, 2.2)
	licht(FUSS + Vector3(0, 3.0, -4.6), Color(1.0, 0.78, 0.42), 9.0, 1.8)
	licht(HAUFEN + Vector3(0, 2.4, 0), Color(1.0, 0.7, 0.35), 7.0, 1.6)


func zeigen() -> void:
	_haufen_bauen()
	flasche.visible = LOG.neu(main)
	for i in leere.size():
		leere[i].visible = i < LOG.zahl(main)


func lauf(delta: float) -> void:
	for s in fliegt.keys():
		var alt: float = fliegt[s]
		fliegt[s] = alt + delta
		if alt < LUNTE and fliegt[s] >= LUNTE:
			_knall()
		var i := int(wohin.get(s, 0))
		if alt < LUNTE + FLUG and fliegt[s] >= LUNTE + FLUG and main._player(s):
			_landung(i)
		if fliegt[s] >= dauer(i) or main._player(s) == null:
			fliegt.erase(s)


func _knall() -> void:
	knall_t = 0.0
	schaukel = 1.0
	ton("bumm", welt(KANONE), 4.0, 0.8)
	ton("huiii", welt(KANONE), 0.0)
	if node and not headless:
		main.chips(welt(KANONE + Vector3(0, 1.6, 0)), Color(0.95, 0.95, 0.92), 30)
		main.chips(welt(KANONE + Vector3(0, 1.6, 0)), Color(1.0, 0.7, 0.2), 20)


func _landung(i: int) -> void:
	var o := welt(landung(i))
	ton(ZIELE[i][4], o, 3.0, 0.8)
	ton("plumps" if i != TROMMEL else "boing", o, 0.0)
	if i == TROMMEL:
		trommel_t = 0.0
	if node and not headless:
		for c in ZIELE[i][5]:
			main.chips(o + Vector3(0, 0.5, 0), c, 16)


func nah(delta: float) -> void:
	schaukel = maxf(0.0, schaukel - delta * 0.22)
	schiff.rotation = Vector3(0.022 * schaukel * sin(uhr * 2.6) + 0.004 * sin(uhr * 0.7), 0, 0)
	schiff.position.y = 0.0
	rad_v = move_toward(rad_v, 0.0, delta * 1.6)
	rad.rotation.x += rad_v * delta
	glocke_t += delta
	glocke.rotation.z = 0.7 * exp(-glocke_t * 0.9) * sin(glocke_t * 7.0)
	knall_t += delta
	trommel_t += delta
	if haufen[TROMMEL]:
		haufen[TROMMEL].scale.y = 1.0 - 0.22 * exp(-trommel_t * 5.0) * cos(trommel_t * 18.0)
	var zu := landung(ziel()) - KANONE
	kanone.rotation = Vector3(NEIG, lerp_angle(kanone.rotation.y, atan2(-zu.x, -zu.z), minf(1.0, delta * 2.0)), 0)
	kanone.position = KANONE - Vector3(0, 0.45 * exp(-knall_t * 5.0), 0)
	var ladt := false
	for s in fliegt:
		var t: float = fliegt[s]
		ladt = ladt or t < LUNTE
		var p: Node3D = main._player(s)
		if p == null:
			continue
		if s != main._my_id():
			p.global_position = welt(weg(t, int(wohin.get(s, 0))))
		if t >= LUNTE:  # Arme nach vorn, Bauch nach unten, erst hoch und dann hinab
			p.arm_l.rotation.x = 2.9
			p.arm_r.rotation.x = 2.9
			if s != main._my_id():
				p.model.rotation.x = lerpf(-0.5, -2.2, clampf((t - LUNTE) / FLUG, 0.0, 1.0))
	kanone.scale = Vector3.ONE * (1.0 + (0.05 * sin(uhr * 40.0) if ladt else 0.0))


# ---------------------------------------------------------------- Fahrt

func fahrt(_t: float) -> Vector3:
	return welt(weg(fliegt.get(main._my_id(), 0.0), int(wohin.get(main._my_id(), 0))))


func fahrt_ende() -> void:
	main.local_player.model.rotation.x = 0.0
	var i := int(wohin.get(main._my_id(), 0))
	main.local_player.global_position = welt(weg(99.0, i) + Vector3(0, 0.3, 0))


func bitte(s: int, was: String, _i: int) -> void:
	var ms := Time.get_ticks_msec()
	if ms - int(letzter.get(s, -9999)) < 700:
		return
	match was:
		"kanone":
			if fliegt.has(s) or not bei(s, welt(KANONE), 4.5):
				return
			sp.fx.rpc(z, "rein", [s, ziel()])
			if not sp.lohn(s, z, 8.0, "harz", 2, 1, "Was für ein Flug!"):
				main._tell(s, "Halt dich fest! Neue Beute gibt es nach der Nacht im Camp.")
		"rad":
			if not bei(s, welt(RAD), 4.0):
				return
			var neu := naechstes_ziel()
			if neu != ziel():
				daten()["ziel"] = neu
				main.sync_prog.rpc(main.prog)
				for p in main.players_node.get_children():
					if bei(p.peer_id, mitte() + Vector3(0, DECK, 0), 16.0):
						main._tell(p.peer_id, "Die Kanone zielt jetzt hierhin: %s." % ZIELE[neu][0])
			sp.fx.rpc(z, "rad", [])
		"glocke":
			if not bei(s, welt(GLOCKE), 5.0):
				return
			sp.fx.rpc(z, "glocke", [])
		"log":
			if not bei(s, welt(FASS), 4.5) or not LOG.neu(main):
				return
			var n := LOG.zahl(main) + 1
			daten()["log"] = [n, main.funktionen.camp_tag()]
			main.sync_prog.rpc(main.prog)
			sp.fx.rpc(z, "log", [s, n])
			main._send_team(0, "%s hat im Schiff eine Flaschenpost geöffnet. Im Logbuch ist eine neue Seite!" % main._pname(s))
		_:
			return
	letzter[s] = ms


func fx(was: String, d: Array) -> void:
	match was:
		"rein":
			fliegt[int(d[0])] = 0.0
			wohin[int(d[0])] = int(d[1])
			ton("zisch", welt(KANONE), 0.0)
			if d[0] == main._my_id():
				sp.losfahren(z, dauer(int(d[1])))
		"rad":
			rad_v = 7.0
			schaukel = 1.0
			ton("creak", welt(Vector3(0, DECK, 0)), 2.0, 0.6)
			ton("ratter", welt(RAD), -6.0, 0.8)
		"log":
			ton("plopp", welt(FASS + Vector3(0, 1, 0)), 0.0)
			if node:
				zeigen()
			if d[0] == main._my_id() and not headless:
				_lesen(LOG.VORN + int(d[1]) - 1)
		"glocke":
			glocke_t = 0.0
			ton("glocke", welt(GLOCKE), 2.0, 1.2)


## die neue Seite kann einen Augenblick nach dem Zeichen ankommen (sync_prog)
func _lesen(seite: int) -> void:
	await get_tree().create_timer(0.35).timeout
	LOG.auf(main, seite)


# ---------------------------------------------------------------- [E]

func target() -> Array:
	if hier(main.local_player.global_position).y < DECK - 1.0:
		return []
	var i: int = main.interact.bester([[welt(KANONE + Vector3(0, 0.3, 0)), 2.8, 0.7], [welt(RAD), 2.8, 0.75], [welt(GLOCKE + Vector3(0, -0.4, 0)), 2.6, 0.75], [welt(FASS + Vector3(0, 0.95, 0)), 2.6, 0.75]], self)
	return [] if i < 0 else [["kanone", "rad", "glocke", "log" if LOG.neu(main) else "buch"][i]]


func prompt(t: Array) -> String:
	if t[0] == "rad" and naechstes_ziel() != ziel():
		return "[E] Kanone drehen: %s" % ZIELE[naechstes_ziel()][0]
	return {"kanone": "[E] In die Kanone klettern", "rad": "[E] Am Steuerrad drehen", "glocke": "[E] Glocke läuten",
		"log": "[E] Flaschenpost öffnen", "buch": "[E] Logbuch lesen"}[t[0]]


func use(t: Array) -> void:
	if t[0] == "buch":
		LOG.auf(main, maxi(0, LOG.VORN + LOG.zahl(main) - 1))
		return
	sp.req.rpc_id(1, z, t[0], 0)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	if bahn(LUNTE + FLUG).distance_to(HAUFEN) > 0.01 or bahn(LUNTE + FLUG * 0.5).y < 30.0:
		f.append("schiff bahn falsch")
	if HAUFEN.length() + 2.6 > float(sp.DINGE[z][2]) + 1.5:
		f.append("schiff haufen nicht im Platz")
	var lp = main.local_player
	var merk := [lp.global_position, main.money, main.inv.duplicate(true), main.prog.get("tag_limit")]
	bitte(1, "kanone", 0)
	if not fliegt.is_empty():
		f.append("schiff kanone von weitem")
	lp.global_position = welt(KANONE + Vector3(-1.5, -0.9, 0))
	var g0: float = main.money
	bitte(1, "kanone", 0)
	if not fliegt.has(1) or main.money <= g0:
		f.append("schiff kanone geht nicht")
	for i in 100:
		lauf(0.1)
	if not fliegt.is_empty():
		f.append("schiff landet nie")
	if sp.fahrt_z == z:
		sp.fahrt_z = 0
		lp.ride_t = -1.0
	if ziel_orte().size() != ZIELE.size() - 1:
		f.append("schiff findet nur %d Ziele" % ziel_orte().size())
	for p in ziel_orte():
		if main.zone_at(p) != z or not sp.eigen_frei_halten(p) or main._tree_near(p, ZIEL_R - 0.5):
			f.append("schiff ziel nicht frei %s" % p)
	var w_alt = main.prog.get("wuensche")
	var z_alt := int(daten().get("ziel", 0))
	main.prog["wuensche"] = {"ziel2": true}
	daten()["ziel"] = 0
	letzter.clear()
	lp.global_position = welt(RAD + Vector3(1.4, -1.2, 0))
	bitte(1, "rad", 0)
	if ziel() != 2 or bahn(LUNTE + FLUG, landung(2)).distance_to(landung(2)) > 0.01:
		f.append("schiff kanone dreht nicht, ziel %d" % ziel())
	var nb := weg(LUNTE + FLUG, TROMMEL)
	if nb.distance_to(landung(TROMMEL)) > 0.01 or weg(LUNTE + FLUG + HUPF * 0.5, TROMMEL).y < 6.0 or weg(dauer(TROMMEL), TROMMEL).y > 0.2:
		f.append("schiff trommel hüpft falsch")
	main.prog.erase("wuensche")
	if ziel() != 0:
		f.append("schiff zielt auf etwas Ungekauftes")
	if w_alt != null:
		main.prog["wuensche"] = w_alt
	daten()["ziel"] = z_alt
	var log_alt = daten().get("log")
	daten()["log"] = [0, ""]
	bitte(1, "log", 0)
	if LOG.zahl(main) != 0:
		f.append("schiff flasche von weitem")
	lp.global_position = welt(FASS + Vector3(0, 0.1, -1.4))
	for k in 2:  # am selben Tag nur eine Seite
		letzter.clear()
		bitte(1, "log", 0)
	if LOG.zahl(main) != 1 or LOG.neu(main):
		f.append("schiff logbuch %s" % [daten().log])
	daten()["log"] = [LOG.SEITEN.size(), "alt"]
	if LOG.neu(main) or LOG.SEITEN.any(func(e): return main.icon_tex(e[1]) == null):
		f.append("schiff logbuch ende oder bild")
	if log_alt == null:
		daten().erase("log")
	else:
		daten()["log"] = log_alt
	lp.global_position = merk[0]
	main.money = merk[1]
	main.inv = merk[2]
	letzter.clear()
	if merk[3] == null:
		main.prog.erase("tag_limit")
	else:
		main.prog["tag_limit"] = merk[3]
	return f


func bilder() -> Array:
	return [
		["", 0.42, P(-10, 17.0, 0.3), Vector3(0, 7.5, 0), 0.24, sp.treppe.bind(z, 3.3, DECK, -30.0, 440.0, FUSS)],
		["_deck", 0.42, Vector3(-2.9, DECK, 0.9), Vector3(4.5, DECK + 0.6, -0.2), 0.0],
		["_steuer", 0.42, Vector3(-1.4, DECK, 0.3), Vector3(-5.0, DECK + 0.8, 0), 0.0],
		["_flug", 0.42, Vector3.ZERO, Vector3.ZERO, 0.0, func():
			main.local_player.yaw = xf().basis.get_euler().y
			main.local_player.pitch = -0.35
			fx("rein", [main._my_id(), 0])
			await get_tree().create_timer(LUNTE + FLUG * 0.42).timeout, 1],
		["_haufen", 0.42, HAUFEN + Vector3(-1.0, -0.4, -6.0), HAUFEN + Vector3(0, 4.0, 0), 0.25],
		["_brett", 0.42, Vector3(-6.0, 0.2, -12.2), Vector3(-6.4, 1.2, -8.6), 0.05, func():
			main.prog.erase("wuensche")
			main.money = 5.0e5],
	] + [1, 2, 3].map(func(i): return ["_ziel%d" % i, 0.42, landung(i) + Vector3(-3.5, 0.2, -6.5) * Vector3(1, 1, 1), landung(i) + Vector3(0, 0.6, 0), 0.0, func():
			main.prog["wuensche"] = {"ziel1": true, "ziel2": true, "ziel3": true}
			main.zonen.sofort(welt(landung(i)))
			zeigen()]) + [
		["_logbuch", 0.42, FASS + Vector3(0.7, 0.05, -2.2), FASS + Vector3(0.2, 0.9, 0), -0.15, func():
			daten()["log"] = [5, ""]
			zeigen()],
		["_seite", 0.42, FASS + Vector3(0.7, 0.05, -2.2), FASS + Vector3(0.2, 0.9, 0), -0.15, func():
			daten()["log"] = [6, main.funktionen.camp_tag()]
			LOG.auf(main, 6), 1],
		["_n", 0.0, P(-10, 17.0, 0.3), Vector3(0, 7.5, 0), 0.24],
	]
