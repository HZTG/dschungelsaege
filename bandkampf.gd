extends "res://zielmodul.gd"
## Runde 215 "Zusammen oder gegeneinander": spielen zwei oder mehr an der Notenbahn dasselbe Lied, entscheidet am Ende das Dschungel-Publikum.
## Die zwölf Tiere am Rand vom Konzertsaal (banddschungel.gd) heben Kellen hoch: gegeneinander in der Farbe von dem, der ihnen besser gefallen hat,
## zusammen in Gold, so viele, wie begeistert sind. Umgeschaltet wird im Fenster der Notenbahn oder zwischen zwei Liedern (Taste 4, bandwahl.gd).
## Der Host zählt. Gemerkt: main.prog.bandkampf {Name: Siege}. Kein Geld: das Trinkgeld gibt es wie immer für jeden.

enum {ZUSAMMEN, GEGEN, DUELL}
const NAME := ["Zusammen", "Gegeneinander", "Duell gegen die Goldschnäbel"]   # Runde 219: bandduell.gd
const N := 12                    # so viele Tiere stimmen ab
const WARTE_S := 2.5             # so lange wartet der Host auf die Ergebnisse der anderen
const KELLE_S := 0.22            # Abstand zwischen zwei Kellen
const ZEIG_S := 11.0
const HOCH := 2.5                # so hoch über dem Stumpf sind die Kellen oben
const FARBEN := [Color(1.0, 0.78, 0.2), Color(0.3, 0.68, 1.0), Color(1.0, 0.45, 0.62), Color(0.5, 0.88, 0.4), Color(0.72, 0.5, 1.0)]   # je Bahn (bandheld.SPUR)

var modus := ZUSAMMEN
var liste := {}                  # Host: Spieler -> Wert von diesem Lied
var warte := 0.0
var urteil: Array = []           # je Tier: Nummer der Bahn, -1 = keine Kelle
var namen := {}                  # Bahn -> Name, für die Tafel
var satz := ""
var zeig_t := 0.0
var _mm: MultiMesh
var _gehoert := 0


func offen() -> bool:
	return fk.bandheld.offen() and main.players_node.get_child_count() > 1


## Der vierte Knopf zwischen zwei Liedern schaltet hierhin weiter. Allein gibt es nur zusammen und das Duell
func naechster() -> int:
	return (modus + 1) % 3 if fk.bandheld.wer.size() > 1 or fk.bandheld.wer.is_empty() and main.players_node.get_child_count() > 1 else (ZUSAMMEN if modus == DUELL else DUELL)


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_modus(m: int) -> void:
	if host():
		umschalten(main._sender(), m)


func umschalten(s: int, m: int) -> bool:
	var p = main._player(s)
	if p == null or not m in [ZUSAMMEN, GEGEN, DUELL] or main.juke.playing and not main.juke.auto and not fk.bandheld.wer.is_empty() or not fk.bandheld.wer.has(s) and p.global_position.distance_to(main.dorf.spot_pos()) > 16.0:
		return false
	stand.rpc(m, main._pname(s))
	return true


## Wie gut war jemand? Schwere Stufen und lange Serien zählen etwas mehr, damit auch Groß gegen Klein spannend bleibt
static func wert(treffer: int, n: int, beste: int, stufe: int) -> float:
	return 100.0 * treffer / maxi(1, n) + 5.0 * stufe + minf(10.0, beste * 0.2)


## Aus bandheld.ergebnis: ein Mitspieler hat das Lied zu Ende gespielt
func dazu(s: int, treffer: int, n: int, beste: int) -> void:
	if fk.bandheld.wer.size() < 2 and modus != DUELL or not fk.bandheld.wer.has(s):
		return
	var w: Array = fk.bandheld.wer[s]
	liste[s] = [int(w[1]), wert(treffer, n, beste, int(w[2])), float(treffer) / maxi(1, n)]
	warte = WARTE_S


## Jedes Tier hebt die Kelle für den, der ihm am besten gefallen hat. Jedes hat ein bisschen eigenen Geschmack, bei großem Abstand sind sich alle einig
static func stimmen(l: Dictionary) -> Array:
	var out := []
	for i in N:
		var best := -1
		var hoch := -INF
		for k in l.size():   # der Geschmack ist gerecht verteilt: sind alle gleich gut, bekommt jeder gleich viele
			var s: int = l.keys()[k]
			var g: float = l[s][1] + 4.4 * cos(TAU * (float(k) / l.size() - (posmod(i * 5, N) + 0.5) / N))
			if g > hoch:
				hoch = g
				best = l[s][0]
		out.append(best)
	return out


static func begeistert(l: Dictionary) -> int:
	var q := 0.0
	for s in l:
		q += l[s][2] / l.size()
	return clampi(roundi((q - 0.45) / 0.5 * N), 1, N)


func entscheiden() -> void:
	var l := liste
	liste = {}
	l = l.duplicate()
	for s in l.keys():
		if not fk.bandheld.wer.has(s):
			l.erase(s)
	if l.size() < (1 if modus == DUELL else 2):
		return
	var st: Array = []
	var sieger := 0
	var n := 0
	if modus == DUELL:
		var wir: float = l.values().reduce(func(a, e): return a + e[1], 0.0) / l.size()
		var titel := str(fk.bandheld.lied_da[0])
		st = stimmen({1: [0, wir], 2: [2, fk.bandduell.wert(int(fk.bandduell.daten().s), titel, fk.bandduell.nass)]})
		n = st.count(0)
		urteilen.rpc(DUELL, st, {0: fk.bandname.titel(), 2: "Die Goldschnäbel"}, "", n)
		fk.bandduell.gezaehlt(n * 2 > N)
		return
	if modus == GEGEN:
		st = stimmen(l)
		var zahl: Array = l.keys().map(func(s): return [st.count(l[s][0]), s])
		zahl.sort_custom(func(a, b): return a[0] > b[0])
		n = zahl[0][0]
		if zahl[0][0] > zahl[1][0]:
			sieger = zahl[0][1]
			var alle: Dictionary = main.prog.get("bandkampf", {}).duplicate()
			alle[main._pname(sieger)] = int(alle.get(main._pname(sieger), 0)) + 1
			main.prog["bandkampf"] = alle
			main.sync_prog.rpc(main.prog)
	else:
		n = begeistert(l)
		st = range(N).map(func(i): return 0 if posmod(i * 5, N) < n else -1)
	var nm := {}
	for s in l:
		nm[l[s][0]] = main._pname(s)
	urteilen.rpc(modus, st, nm, main._pname(sieger) if sieger != 0 else "", n)


# ---------------------------------------------------------------- Alle Rechner

@rpc("authority", "call_local", "reliable")
func stand(m: int, wer: String) -> void:
	modus = clampi(m, 0, 2)
	if headless or wer == "":
		return
	if fk.bandheld.spiele:
		fk.bandwahl.text = [tr("%s will zusammen spielen."), tr("%s will gegeneinander spielen. Das Publikum entscheidet!"), tr("%s fordert die Goldschnäbel zum Duell!")][modus] % main.SPRACHE.verdecken(wer)
		fk.bandwahl.text_t = fk.bandwahl.TEXT_S
	main.play_sfx("ping", null, -8.0, 1.0)
	if main.overlay_kind == "fk_BandHeld":
		main._fill_overlay()


@rpc("authority", "call_local", "reliable")
func urteilen(m: int, st: Array, nm: Dictionary, sieger: String, n: int) -> void:
	if st.size() != N:
		return
	modus = clampi(m, 0, 2)
	urteil = st
	namen = nm
	zeig_t = ZEIG_S
	_gehoert = 0
	var sn: String = main.SPRACHE.verdecken(sieger)
	if modus == ZUSAMMEN:
		satz = tr("Das ganze Publikum steht Kopf!") if n >= N else tr("%d von %d Tieren jubeln für euch!") % [n, N]
	elif modus == DUELL:
		satz = tr("Unentschieden! Gleich noch einmal?") if n * 2 == N else tr("Ihr gewinnt das Duell!") if n * 2 > N else tr("Die Goldschnäbel gewinnen. Heute!")
	else:
		satz = tr("Unentschieden! Gleich noch einmal?") if sieger == "" else tr("%s gewinnt!") % sn


func fuer_neue(id: int) -> void:
	stand.rpc_id(id, modus, "")


## So viele Kellen sind schon oben
func oben() -> int:
	return clampi(int((ZEIG_S - zeig_t) / KELLE_S) - 2, 0, N)


func _process(delta: float) -> void:
	if main == null or not main.in_game or fk.bandheld == null:
		return
	if host() and not liste.is_empty():
		warte -= delta
		if warte <= 0.0 or fk.bandheld.wer.keys().all(func(s): return liste.has(s)):
			entscheiden()
	if zeig_t <= 0.0:
		return
	zeig_t -= delta
	if main.juke.playing and not main.juke.auto and main.juke.jetzt() > 0:
		zeig_t = minf(zeig_t, 0.4)   # das nächste Lied fängt an, die Kellen gehen runter
	if headless or not fk.bandheld.spiele or fk.banddschungel.wurzel == null:
		if _mm:
			_mm.visible_instance_count = 0
		return
	_kellen()
	var o := oben()
	while _gehoert < o:
		if urteil[_gehoert] >= 0:
			main.play_sfx("pop", main.drum_p, -5.0, 0.9 + 0.05 * _gehoert)
		_gehoert += 1
		if _gehoert == N:
			main.play_sfx("applaus", main.drum_p, -3.0)
			main.confetti_at(main.drum_p + Vector3(0, 2.6, 0))


func _bauen() -> void:
	var saal: RefCounted = fk.bandheld.ruhe.saal
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.mesh = main.glb_mesh("res://models/bandkampf215.glb", "Kelle")
	_mm.instance_count = N
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _mm
	mi.material_override = fk.banddschungel._stoff(Vector3.ZERO)
	mi.custom_aabb = fk.banddschungel.augen.custom_aabb
	mi.layers = saal.BIT
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fk.banddschungel.wurzel.add_child(mi)


func _kellen() -> void:
	if _mm == null:
		_bauen()
	_mm.visible_instance_count = N if zeig_t > 0.0 else 0
	var wurzel: Node3D = fk.banddschungel.wurzel
	var vorn: Vector3 = wurzel.to_local(fk.bandheld.cam.global_position) if fk.bandheld.cam else Vector3(-8.8, 0, 0)
	var t := ZEIG_S - zeig_t
	for i in N:
		var p: Vector3 = fk.banddschungel.platz(i)
		var hin := vorn - p
		var auf := clampf((t - (i + 2) * KELLE_S) * 4.0, 0.0, 1.0) * clampf(zeig_t * 3.0, 0.0, 1.0)
		if urteil[i] < 0:
			auf = 0.0
		var wackel := sin(t * 5.0 + i * 1.7) * 0.16
		_mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, atan2(-hin.x, -hin.z)) * Basis(Vector3.BACK, wackel) * Basis.from_scale(Vector3.ONE * maxf(0.001, auf) * 1.5), p + Vector3(0, HOCH * auf, 0) + hin.normalized() * 0.7))
		_mm.set_instance_color(i, farbe(urteil[i]))


func farbe(spur: int) -> Color:
	return FARBEN[clampi(spur, 0, FARBEN.size() - 1)] if modus != ZUSAMMEN else FARBEN[0]


## Rechts unter der Tafel der Mitspieler (bandheld_bild._band)
func malen(c: Control, x: float, y: float, breit: float) -> void:
	if zeig_t <= 0.0:
		return
	var o := oben()
	var spuren: Array = namen.keys() if modus != ZUSAMMEN else [0]
	c.draw_style_box(main.guistil.brett(), Rect2(x, y, breit, 62.0 + spuren.size() * 48.0))
	c._text(tr("Das Publikum entscheidet") if o < N else satz, Vector2(x + breit * 0.5, y + 36.0), mini(18, int(18.0 * (breit - 40.0) / maxf(1.0, main.font_bold.get_string_size(satz, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x))), c.GOLD, true)
	for k in spuren.size():
		var n := 0
		for i in o:
			if urteil[i] == spuren[k]:
				c.draw_circle(Vector2(x + 30.0 + n * 18.5, y + 76.0 + k * 48.0), 7.5, farbe(spuren[k]))
				n += 1
		c._text("%s  %d" % [main.SPRACHE.verdecken(tr(str(namen[spuren[k]]))) if modus != ZUSAMMEN else tr("Eure Band"), n], Vector2(x + 24.0, y + 62.0 + k * 48.0), 16, c.CREME)


# ---------------------------------------------------------------- Fenster der Notenbahn

func kachel(o: Control) -> void:
	var g: Node = main.guistil
	var siege: Dictionary = main.prog.get("bandkampf", {})
	var t: String = tr("Ihr spielt dasselbe Lied, und am Ende hebt jedes Tier im Publikum die Kelle für einen von euch.") if modus == GEGEN else tr("Die drei Vögel spielen dasselbe Lied wie ihr. Wer besser ist, bekommt die Kellen. Siege: %d") % int(fk.bandduell.daten().s) if modus == DUELL else tr("Ihr spielt als eine Band. Am Ende zeigt das Publikum, wie viele Tiere begeistert sind.")
	if modus == GEGEN and not siege.is_empty():
		var l: Array = siege.keys()
		l.sort_custom(func(a, b): return int(siege[a]) > int(siege[b]))
		t += "\n" + tr("Gewonnen: %s") % ", ".join(l.slice(0, 4).map(func(n): return "%s %d" % [g.roh(str(n)), int(siege[n])]))
	g.kachel(o, "f_pokal" if modus != ZUSAMMEN else "band", g.GOLD, NAME[modus], t, [[NAME[naechster()], true, func(): req_modus.rpc_id(1, naechster())]], "card", -1, true)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	if main.glb_mesh("res://models/bandkampf215.glb", "Kelle") == null:
		f.append("bandkampf: Kelle fehlt")
	var mach := func(a: float, b: float) -> Array: return stimmen({1: [0, a, a / 100.0], 2: [1, b, b / 100.0]})
	if mach.call(95.0, 60.0).count(0) != N or mach.call(60.0, 95.0).count(1) != N:
		f.append("bandkampf: großer Abstand, aber nicht alle einig")
	var eng: int = mach.call(82.0, 80.0).count(0)
	if eng < 6 or eng >= N or absi(mach.call(80.0, 80.0).count(0) - 6) > 1:
		f.append("bandkampf: knapp ist nicht knapp (%d, %d)" % [eng, mach.call(80.0, 80.0).count(0)])
	if begeistert({1: [0, 0, 1.0], 2: [1, 0, 0.96]}) != N or begeistert({1: [0, 0, 0.3], 2: [1, 0, 0.2]}) != 1:
		f.append("bandkampf: Begeisterung")
	var b: Node = fk.bandheld
	var war := [b.wer, main.prog.get("bandkampf"), modus]
	main.prog.erase("bandkampf")
	b.wer = {1: [0, 0, 1, 0], 78: [2, 1, 1, 0]}
	modus = GEGEN
	liste = {}   # Reste vom Test der Notenbahn
	dazu(1, 95, 100, 60)
	_process(0.1)
	if liste.size() != 1:
		f.append("bandkampf: wartet nicht auf den Zweiten")
	dazu(78, 60, 100, 9)
	dazu(99, 60, 100, 9)
	_process(0.1)
	if not liste.is_empty() or urteil.count(0) != N or int(main.prog.get("bandkampf", {}).get(main._pname(1), 0)) != 1 or not main._pname(1) in satz:
		f.append("bandkampf: Urteil %s %s" % [urteil, satz])
	modus = ZUSAMMEN
	dazu(1, 80, 100, 60)
	dazu(78, 80, 100, 9)
	_process(0.1)
	if urteil.count(0) != 8 or int(main.prog.bandkampf[main._pname(1)]) != 1:
		f.append("bandkampf: zusammen %s" % [urteil])
	b.wer = {1: [0, 0, 1, 0]}
	urteil = []
	dazu(1, 80, 100, 60)
	if not liste.is_empty():
		f.append("bandkampf: allein stimmt niemand ab")
	b.wer = war[0]
	if war[1] == null:
		main.prog.erase("bandkampf")
	else:
		main.prog["bandkampf"] = war[1]
	modus = war[2]
	zeig_t = 0.0
	return f


func posen() -> void:
	var ma = main
	var b: Node = fk.bandheld
	for m in [GEGEN, ZUSAMMEN]:
		ma.shot_posen.append(["bk_gegen" if m == GEGEN else "bk_zusammen", func():
			if ma._player(221) == null:
				await b._szene(b.SATZ.RONNY, 15200.0)
				var p: Node3D = ma._spawn_player(221)
				p.player_name = "Mia"
				p.global_position = ma.dorf.spot_pos()
				b.platz_geben(221, b.SATZ.TIKI, 1, -1, false)
				for i in 3:
					await get_tree().process_frame
				p.global_position = b.ort(b.wer[221][1]) * b.STEHT
				p.model.rotation.y = b.ort(b.wer[221][1]).basis.get_euler().y
				fk.banddschungel.da = [0, 2, 3, 9, 8]
			ma.juke.stop()
			b.bild_t = -1.0
			b.pause_t = -999.0
			var l: RefCounted = b.bahnen[ma._my_id()].l if b.bahnen[ma._my_id()].l else null
			if l:
				b.anzeige.ergebnis(l, str(b.lied_da[0]), false)
			modus = m
			var st := stimmen({1: [0, 88.0, 0.88], 2: [1, 84.0, 0.84]})
			urteilen(m, st if m == GEGEN else range(N).map(func(i): return 0 if i % 5 else -1), {0: fk.ich(), 1: "Mia"}, fk.ich() if m == GEGEN else "", 9)
			await get_tree().create_timer(4.2).timeout])
	ma.shot_posen.append(["bk_fenster", func():
		b.weg(ma._my_id())
		await get_tree().create_timer(0.8).timeout
		b.fenster = "platz"
		modus = GEGEN
		ma.prog["bandkampf"] = {fk.ich(): 3, "Mia": 2}
		await fk.zeig_fenster(b, ma.dorf.spot_pos())])
