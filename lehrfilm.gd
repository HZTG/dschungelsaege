extends Node
## Update 223 "Tutorial wie eine Cutscene" (Adrian: "dass man da nicht wirklich raus kann", "alles ordentlich vorgezeigt kriegt, wie in so einer Cutscene").
## Gehört zu tutorial.gd. Jede Szene: kurz VORMACHEN (Film im Spiel, der Lehrling zeigt es), dann selbst machen (Taste groß im Bild), dann der Lohn.
## Dazu das Übungsseil rund um den ersten Baum, Sägebock, Schmiede und Holzlager, und gesperrte Fenster, bis alles einmal gemacht ist.
## Filme und Seil sieht nur, wer in seiner eigenen Welt neu ist. Gäste bekommen nur Lumis Sätze. Bei den anderen läuft alles weiter.

const WARTE_S := 20.0      # so lange wartet ein Film auf einen ruhigen Moment, dann geht es ohne ihn weiter
const SEIL_RAND := 12.0    # so viel Platz bleibt hinter dem letzten Ziel
const PFLOCK_M := 2.6
const NAH_E := 7.0
const LOHN_S := 2.4
const KAPPE := 64.0        # Größe einer gemalten Taste
const NACHFUELLEN := 3     # so oft legt Opa Übungsholz ins Lager
## Diese Tasten kommen erst nach den ersten Schritten dran
const GESPERRT := ["build", "photo", "inventory", "werte", "aufgaben", "tagebuch", "weltkarte", "team", "juwelen", "holztafel", "mount", "haken", "stamm", "affensache", "pfeifen", "werfen"]
## Bedingung des Schritts -> Film. Bei Hinweisen zählt [Ziel:Bedingung]
const FILME := {"felled": "_f_faellen", "carry": "_f_tragen", "sold": "_f_verkaufen", "tool": "_f_axt", "store": "_f_lager", "ausbau": "_f_voll", "zeit": "_f_ueberblick",
	"meinbaum:upgbaum": "_f_meinbaum", "bank:nah": "_f_helfer"}
const HILFE := {"schauen": "Umschauen", "laufen": "Laufen", "klick": "Hacken", "E": "Benutzen"}

var main: Node
var tu: Node
var headless := DisplayServer.get_name() == "headless"
var laeuft := false        # einer der Filme hier
var kein_film := false     # Prüfung
var gezeigt := {}
var wartet := 0.0
var war_t := 0.0
var filmzeit := []         # Prüfung (tutlauf.gd): [Film, Sekunden]
# ---- Seil
var mitte := Vector3.INF
var weit := 0.0
var seil: Node3D
var drin := false          # war schon einmal innen, sonst zieht das Seil niemanden quer durch die Welt
var pfiff_ab := 0
var gefuellt := 0
var holz_da := false       # Holz fürs Lager auch
var geschenkt := false     # der Rest für die erste Axt kam schon von Opa
# ---- Tasten und Lohn
var tasten: Control
var taste := ""
var lohn_box: PanelContainer
var lohn_lbl: Label
var lohn_t := 0.0
var geld_ab := 0.0


## Die ganze Führung mit Filmen, Seil und gesperrten Tasten: nur in der eigenen Welt und nur bei den ersten Schritten
func voll() -> bool:
	return tu.basis > 0 and int(main.cfg.tut) < tu.basis and not tu.beim_freund and multiplayer.has_multiplayer_peer() and multiplayer.is_server()


## Schmiede, Holzlager und dessen erster Ausbau: beim Üben zahlt Opa
func opa_zahlt(k: String) -> bool:
	return tu != null and voll() and (k in ["schmiede", "lager"] or k == "ausbau" and main.funktionen.lagerhaus.stufe() == 0)


## Neue Welt: alles noch einmal von vorn
func neu() -> void:
	gezeigt = {}
	wartet = 0.0
	gefuellt = 0
	geschenkt = false
	holz_da = false
	mitte = Vector3.INF
	seil_weg()


## Was dem Anfänger für den Schritt noch fehlt, legt Opa dazu, sonst müsste man mittendrin eine Viertelstunde sparen
func hilfe(bed: String) -> void:
	if laeuft or not voll():
		return
	if bed == "ausbau":
		uebungsholz()
	elif bed == "store" and tu.bau_k == "" and not holz_da and not headless:
		holz_da = true  # der dicke Baum liegt weit weg im Wald: Opa hat auch hier etwas übrig
		var me: int = main._my_id()
		if int(main.carry.get(me, 0)) == 0:
			var n: int = mini(3, main.bag_cap())
			main.set_carry.rpc(me, n, n * main.zone_value(1), PackedByteArray([1, 1, 1].slice(0, n)))
			main.play_sfx("pop", null, -2.0)
			_lohn_zeigen(tr("Opa steckt dir %d Stämme in den Sack" % n))
	elif bed == "tool" and tu.bau_k == "" and not geschenkt and main.tool_level == 0 and main.money < main.tool_price():
		geschenkt = true
		var dazu: float = main.tool_price() - main.money
		main.money = main.tool_price()
		main._send_team(0, "")
		tu.war_arm = false
		if not headless:
			main.play_sfx("kasse", null, -4.0)
			_lohn_zeigen(tr("Opa legt %s Geld dazu") % main.fmt(dazu))


# ================================================================ Wann läuft welcher Film?

## Aus tutorial._schritt_tick. true = ein Film läuft oder fängt gleich an, der Schritt wartet so lange
func dran(bed: String, zk: String, delta: float) -> bool:
	if laeuft:
		return true
	var k := bed if voll() else zk + ":" + bed
	if headless or kein_film or gezeigt.has(k) or not FILME.has(k) or tu.beim_freund or not bool(main.cfg.get("filme", true)):
		return false
	if bed != "zeit" and tu._erfuellt(bed, zk):
		return false
	var lp = main.local_player
	wartet += delta
	if not main.film.kann() or lp.chopping or lp.squash_t > 0.0 or lp.velocity.length() > 1.0 and not voll():
		if wartet > WARTE_S:
			gezeigt[k] = true
			wartet = 0.0
		return false
	gezeigt[k] = true
	wartet = 0.0
	call(FILME[k])
	return laeuft


func _szene(nm: String, sek: float, weg: Callable, texte: Array, tick: Callable, ende := Callable()) -> void:
	laeuft = true
	war_t = 0.0
	var lp = main.local_player
	lp.model.visible = true
	tasten.visible = false
	lohn_box.visible = false
	main.film.szene(sek, weg, "", "", 99.0, func(t: float) -> void:
		for z in texte:
			if t > z[0]:
				main.film.sagen("Lumi: " + tr(z[1]))
		tick.call(t, t - war_t)
		war_t = t, func() -> void:
			filmzeit.append([nm, main.film.t])
			laeuft = false
			tu.shown = -1
			if is_instance_valid(lp):
				lp.model.visible = not lp.first_person
			if ende.is_valid():
				ende.call())


## Bogen um einen Punkt im Camp, von einer Seite, auf der nichts im Weg steht (film.gd sucht sie)
func _bogen(um: Vector3, abstand: float, hoehe: float, vorn: Vector3, sek: float) -> Callable:
	var f: Node = main.film
	f.mitte = um
	f.weit = abstand
	f.hoch = hoehe
	var w: float = f._bester_winkel(vorn)
	return func(t: float) -> Array: return [um + (f._ort(w + (smoothstep(0.0, sek, t) - 0.5) * 0.45) - um) * lerpf(1.06, 0.96, t / sek), um]


## Lehrling läuft ein Stück. true = da
func _geh(hin: Vector3, tempo: float, delta: float, pose := "steh") -> bool:
	var l: Node3D = tu.lehr
	var weg: Vector3 = main._flat(hin - l.global_position)
	if weg.length() < 0.05:
		return true
	l.global_position += weg.normalized() * minf(weg.length(), tempo * delta)
	l.global_position.y = main._ground_y(l.global_position, 0.0)
	_dreh(weg, delta)
	tu._lehr_anim(pose, 1.0, main.film.t, delta)
	return false


func _dreh(d: Vector3, delta: float) -> void:
	tu.lehr.rotation.y = lerp_angle(tu.lehr.rotation.y, atan2(-d.x, -d.z), minf(1.0, delta * 9.0))


func _stell(p: Vector3, d: Vector3) -> void:
	tu.lehr.visible = true
	tu.lehr.global_position = Vector3(p.x, main._ground_y(p, 0.0), p.z)
	tu.lehr.rotation.y = atan2(-d.x, -d.z)


# ---------------------------------------------------------------- Ein Baum zum Vormachen

## [Baum, Richtung zum Umfallen, Kamera] in der Nähe von p: freier Blick von der Seite, der Baum fällt nicht auf jemanden
func _probebaum(p: Vector3) -> Array:
	var raum: PhysicsDirectSpaceState3D = main.get_viewport().world_3d.direct_space_state
	var nah := []
	for i in main._trees_near(p, 45.0):
		var d: float = main._flat(main.tree_pos(i)).distance_to(main._flat(p))
		if main.t_state[i] == 0 and main.t_size[i] == 1 and main.t_zone[i] >= 1 and main.t_zone[i] <= main.unlocked_zone and main._edge_kind(i) != 2 and d > 7.0 and i != tu.ziel_baum and i != main.anfang.baum:
			nah.append([d, i])
	nah.sort()
	var best := []
	var bs := 1e9
	for e in nah.slice(0, 24):
		var tp: Vector3 = main.tree_pos(e[1])
		var r: float = main.tree_r(e[1])
		for k in 16:
			var fall := Vector3(sin(k * TAU / 16.0), 0, cos(k * TAU / 16.0))
			var steht := tp - fall * (r + 0.75)
			if main._tree_near(steht - fall * 0.4, 0.35) or main.players_node.get_children().any(func(q): return Geometry3D.get_closest_point_to_segment(main._flat(q.global_position), tp, tp + fall * 10.0).distance_to(main._flat(q.global_position)) < 3.0):
				continue
			for seite in [-1.0, 1.0]:
				var auf: Vector3 = tp + fall * 1.6 + Vector3(0, 1.9, 0)
				var o: Vector3 = auf + fall.cross(Vector3.UP) * 6.8 * seite - fall * 1.0 + Vector3(0, 0.3, 0)
				if main._tree_near(o, 1.0):
					continue
				var s: float = float(e[0]) * 0.02
				for zu in [tp, tp - fall * 1.6, tp + fall * 3.5]:
					for f in [0.12, 0.25, 0.4, 0.55, 0.7, 0.8]:
						s += float(main._tree_near(o.lerp(zu, f), 0.3))
				if s < bs and raum.intersect_ray(PhysicsRayQueryParameters3D.create(o, o.lerp(auf, 0.75), 1)).is_empty():
					bs = s
					best = [e[1], fall, o, auf]
	return best if bs < 3.0 else []


## Hackt, bis der Baum bei `ab` fällt, und geht dann rückwärts aus dem Weg. langsam = so viele Sekunden mit stumpfer Axt
func _vormachen(b: Array, ab: float, langsam := 0.0) -> Callable:
	var tp: Vector3 = main.tree_pos(b[0])
	var fall: Vector3 = b[1]
	var steht: Vector3 = tp - fall * (main.tree_r(b[0]) + 0.75)
	_stell(steht, fall)
	for p in [steht, tp + fall * 2.0, (b[2] as Vector3).lerp(tp, 0.35), b[2]]:
		main.anfang._busch_weg(p, 2.2)
	var merk := {"liegt": false, "scharf": langsam <= 0.0}
	return func(t: float, delta: float) -> void:
		if t < ab:
			if not merk.scharf and t > langsam:
				merk.scharf = true
				main.play_sfx("pling", steht, 0.0, 1.4)
				main.chips(tu.lehr.global_transform * Vector3(0.3, 1.5, -0.4), Color(1.0, 0.85, 0.35), 16)
			tu._lehr_anim("hack", 0.0, t if merk.scharf else t * 0.55, delta)
			return
		if not merk.liegt:
			merk.liegt = true
			main.fell_tree.rpc(b[0], fall)
		if t > ab + 0.25 and t < ab + 1.4:
			var l: Node3D = tu.lehr
			if not main._tree_near(l.global_position - fall * 0.7, 0.3):
				l.global_position -= fall * 2.0 * delta
			tu._lehr_anim("steh", 1.0, t, delta)
		else:
			tu._lehr_anim("wink" if t > ab + 1.4 else "steh", 0.0, t, delta)


func _nach_baum() -> void:
	main.tut_flags.erase("felled")  # das war der Lehrling


func _f_faellen() -> void:
	var b := _probebaum(main.local_player.global_position)
	if b.is_empty():
		return
	var weg := func(t: float) -> Array: return [(b[2] as Vector3).lerp(b[3], 0.1 * smoothstep(0.0, 7.6, t)), (b[3] as Vector3) + (b[1] as Vector3) * smoothstep(3.0, 5.0, t)]
	_szene("faellen", 7.6, weg, [[0.6, "Schau zu. Der Lehrling kann das. Meistens."], [3.3, "Er kippt! Jetzt schnell zur Seite!"], [5.4, "Wer stehen bleibt, wird ein Pfannkuchen."]], _vormachen(b, 3.4), _nach_baum)


func _f_axt() -> void:
	var lp = main.local_player
	var b := _probebaum(lp.global_position)
	if b.is_empty() and main.anfang.baum >= 0:
		b = _probebaum(main.tree_pos(main.anfang.baum))
	var da: bool = main.baustellen.steht("schmiede")
	var ort: Vector3 = main._flat(main.station_pos.schmiede)
	var schluss := "Scharf wird sie hier in der Schmiede." if da else "Dafür brauchst du eine Schmiede. Bau sie hier an der Tafel!"
	var haus := _bogen(ort + Vector3(0, 1.6, 0), 11.0, 4.6, -(main.baustellen._grund("schmiede")[0] as Transform3D).basis.z, 4.0)
	if b.is_empty():
		_szene("axt", 4.0, haus, [[0.5, schluss]], func(_t, _d): pass)
		return
	var hack := _vormachen(b, 4.6, 2.7)
	var weg := func(t: float) -> Array:
		return [(b[2] as Vector3).lerp(b[3], 0.1 * smoothstep(0.0, 6.6, t)), b[3]] if t < 6.6 else haus.call(t - 6.6)
	_szene("axt", 10.2, weg, [[0.5, "Mit stumpfer Axt hackt man bis Weihnachten."], [2.9, "Frisch geschärft: Zack, fertig!"], [6.7, schluss]], hack, _nach_baum)


# ---------------------------------------------------------------- Tragen und Verkaufen

func _f_tragen() -> void:
	var lp = main.local_player
	var holz := []
	for id in main.drops:
		var n = main.drops[id].node
		if str(main.drops[id].type) == "holz" and is_instance_valid(n) and main._flat(n.global_position).distance_to(main._flat(lp.global_position)) < 16.0:
			holz.append(n)
	if holz.is_empty():
		return
	holz.sort_custom(func(x, y): return main._flat(x.global_position - lp.global_position).length() > main._flat(y.global_position - lp.global_position).length())
	holz = holz.slice(0, main.bag_cap())
	var orte := holz.map(func(n): return main._flat(n.global_position))
	var um: Vector3 = orte.reduce(func(a, x): return a + x, Vector3.ZERO) / orte.size() + Vector3(0, 0.9, 0)
	var seite: Vector3 = main._flat(orte[-1] - orte[0]) if orte.size() > 1 else main._flat(lp.global_position - orte[0])
	seite = seite.normalized() if seite.length() > 0.3 else Vector3.RIGHT
	var ort := _seite(um, seite, [7.0, 6.0, 5.0])
	if ort == Vector3.INF:
		return
	var start: Vector3 = orte[0] - seite * 2.6
	_stell(start, seite)
	orte.append(orte[-1] + seite * 1.6)
	for p in orte + [um.lerp(ort, 0.5), ort]:
		main.anfang._busch_weg(p, 1.8)
	var merk := {"i": 0, "n": 0}
	var tick := func(t: float, delta: float) -> void:
		var pose := "trag" if merk.n > 0 else "steh"
		if t < 1.3 or merk.i >= orte.size():
			tu._lehr_anim("wink" if t < 1.3 else pose, 0.0, t, delta)
			return
		if _geh(orte[merk.i], 2.4, delta, pose):
			if merk.i < holz.size():
				if is_instance_valid(holz[merk.i]):
					holz[merk.i].visible = false
				main.play_sfx("pop", orte[merk.i], -2.0, 1.0 + 0.15 * merk.i)
				main.chips(orte[merk.i] + Vector3(0, 0.6, 0), Color(0.95, 0.78, 0.42), 8)
				merk.n += 1
				tu.lt.sack.scale = Vector3.ONE * tu.SACK_GR * lerpf(0.6, 1.0, minf(1.0, merk.n / 3.0))  # mit jedem Stamm dicker
			merk.i += 1
	var weg := func(t: float) -> Array: return [ort.lerp(um, 0.08 * smoothstep(0.0, 6.2, t)), um]
	_szene("tragen", 6.4, weg, [[0.5, "Hinlaufen reicht. Das Holz hüpft von allein in den Sack."], [3.6, "Der Sack wird immer dicker. Der Lehrling auch."]], tick, func() -> void:
		tu.lt.sack.scale = Vector3.ONE * tu.SACK_GR
		for n in holz:
			if is_instance_valid(n):
				n.visible = true)


## Kamera-Platz seitlich im Wald, ohne Baum dazwischen
func _seite(um: Vector3, quer: Vector3, weiten: Array) -> Vector3:
	var raum: PhysicsDirectSpaceState3D = main.get_viewport().world_3d.direct_space_state
	var best := Vector3.INF
	var bs := 3.0
	for ab in weiten:
		for k in 24:
			var w := k * TAU / 24.0
			var o := um + quer.rotated(Vector3.UP, w) * float(ab) + Vector3(0, 1.5, 0)
			if main._tree_near(o, 0.9):
				continue
			var s : float = absf(cos(w)) * 0.9 + (weiten[0] - ab) * 0.1
			for zu in [um, um + quer * 1.8, um - quer * 1.8]:
				for f in [0.15, 0.3, 0.45, 0.6, 0.75, 0.9]:
					s += float(main._tree_near(o.lerp(zu, f), 0.25))
			if s < bs and raum.intersect_ray(PhysicsRayQueryParameters3D.create(o, o.lerp(um, 0.85), 1)).is_empty():
				bs = s
				best = o
	return best


func _f_verkaufen() -> void:
	var kr := {}
	for k in main.kreise.liste:
		if k.id == "muehle":
			kr = k
	if kr.is_empty():
		return
	var raus: Vector3 = Basis(Vector3.UP, kr.ry) * Vector3(0, 0, -1)
	var bock: Vector3 = kr.pos - raus * 3.4
	_stell(kr.pos + raus * 6.0, -raus)
	var merk := {"da": 0.0}
	var tick := func(t: float, delta: float) -> void:
		if t < 0.7:
			tu._lehr_anim("trag", 0.0, t, delta)
		elif merk.da == 0.0:
			if _geh(kr.pos, 2.5, delta, "trag"):
				merk.da = t
				tu._lehr_wurf(bock)
		else:
			_dreh(-raus, delta)
			tu._lehr_anim("wurf" if t < merk.da + 0.8 else "wink", 0.0, t, delta)
			if t > merk.da + 0.8 and not merk.has("geld"):
				merk["geld"] = true
				main.play_sfx("kasse", bock, 0.0)
				main.chips(kr.pos + Vector3(0, 1.6, 0), Color(1.0, 0.8, 0.25), 30)
				main.float_text(kr.pos + Vector3(0, 2.9, 0), tr("+%s Geld" % main.fmt(main.zone_value(1))), Color(0.55, 1.0, 0.4), 72)
	_szene("verkaufen", 6.4, _bogen(kr.pos + Vector3(0, 1.1, 0), 6.4, 2.6, raus.rotated(Vector3.UP, 0.8), 6.4),
		[[0.5, "Hier wird Holz zu Geld. Einfach in den grünen Kreis laufen."], [4.0, "Holz weg, Geld da! Ganz ohne Papierkram."]], tick)


# ---------------------------------------------------------------- Holzlager

func _f_lager() -> void:
	var g: Array = main.baustellen._grund("lager")
	var vorn: Vector3 = -(g[0] as Transform3D).basis.z
	var steht: bool = main.baustellen.steht("lager")
	var platz: Vector3 = main.baustellen.tafel_ort("lager") + vorn * 1.8 + vorn.cross(Vector3.UP) * 2.2
	_stell(platz, -vorn)
	_szene("lager", 6.0, _bogen((g[0] as Transform3D).origin + Vector3(0, 1.2, 0), 13.0, 5.0, vorn, 6.0),
		[[0.5, "Das ist dein Holzlager." if steht else "Hier kommt dein Holzlager hin. Opa bezahlt. Frag nicht, warum."], [3.4, "Holz im Lager brauchst du für alles, was größer werden soll."]],
		func(t: float, delta: float) -> void: tu._lehr_anim("zeig", 0.0, t, delta))


## Vorspulen: Stamm für Stamm wird es voll
func _f_voll() -> void:
	var sn: Node3D = main.station_nodes.truhe
	var vorn: Vector3 = -sn.global_basis.z
	var ab := float(main.wood_store)
	_stell(sn.global_position + vorn * 2.9 + vorn.cross(Vector3.UP) * 2.4, -vorn)
	var merk := {"n": -1}
	var tick := func(t: float, delta: float) -> void:
		var n := int(lerpf(ab, main.wood_cap(), clampf((t - 0.9) / 3.0, 0.0, 1.0)))
		if n != merk.n:
			if n % 3 == 0 and merk.n >= 0:
				main.play_sfx("klack", sn.global_position, -4.0, 0.8 + 0.01 * n)
			merk.n = n
			_zeig_holz(n)
			if n >= main.wood_cap():
				main.play_sfx("klopf", sn.global_position, 2.0, 0.6)
				main.chips(sn.global_position + Vector3(0, 2.0, 0) + vorn * 1.2, Color(1.0, 0.5, 0.35), 20)
		tu._lehr_anim("werk" if t < 3.9 else "zeig", 0.0, t, delta)
	_szene("voll", 7.4, _bogen(sn.global_position + Vector3(0, 1.3, 0), 6.6, 2.0, vorn, 7.4),
		[[0.4, "Wir spulen vor. Stamm für Stamm wird es voll ..."], [3.9, "Voll! Da passt nicht mal mehr ein Zahnstocher rein."], [5.7, "Also machst du es größer. Mit [E]."]], tick, func() -> void:
			main._fill_racks()
			uebungsholz())


func _zeig_holz(n: int) -> void:
	var echt: int = main.wood_store
	main.wood_store = n
	main._fill_racks()
	main.wood_store = echt


## Beim Üben legt Opa das Holz für den ersten Ausbau dazu
func uebungsholz() -> void:
	if voll() and main.funktionen.lagerhaus.stufe() == 0 and main.wood_store < main.funktionen.lagerhaus.HOLZ[1] and gefuellt < NACHFUELLEN:
		gefuellt += 1
		main.wood_store = main.wood_cap()
		main._fill_racks()
		main._send_team(0, "")


# ---------------------------------------------------------------- Überblick, eigener Baum, Helfer

## Vom Camp über die Hecke bis zum Mega-Baum
func _f_ueberblick() -> void:
	var c: Vector3 = main._flat(main.CENTER)
	var nord: Vector3 = main._flat(main.mega_pos() - c).normalized()
	var riese: Node3D = main.anfang._mega_bild()
	riese.position += c + nord * 300.0
	seil_weg()
	var rand: float = main.ZR[1]
	var wege := [[0.0, -nord * 46.0 + Vector3(0, 27, 0), Vector3(0, 0, 0)], [4.4, -nord * 18.0 + Vector3(0, 24, 0), nord * 34.0], [8.0, nord * (rand - 34.0) + Vector3(0, 21, 0), nord * (rand + 6.0) + Vector3(0, 3, 0)],
		[10.4, nord * (rand - 20.0) + Vector3(0, 30, 0), nord * (rand + 90.0) + Vector3(0, 48, 0)], [13.5, nord * (rand - 8.0) + Vector3(0, 38, 0), nord * (rand + 90.0) + Vector3(0, 62, 0)]]
	var weg := func(t: float) -> Array:
		var i := 0
		while i < wege.size() - 2 and t > float(wege[i + 1][0]):
			i += 1
		var f := clampf((t - float(wege[i][0])) / (float(wege[i + 1][0]) - float(wege[i][0])), 0.0, 1.0)
		var v: Array = wege[maxi(0, i - 1)]
		var n: Array = wege[mini(wege.size() - 1, i + 2)]
		return [c + (wege[i][1] as Vector3).cubic_interpolate(wege[i + 1][1], v[1], n[1], f), c + (wege[i][2] as Vector3).cubic_interpolate(wege[i + 1][2], v[2], n[2], f)]
	_szene("ueberblick", 13.5, weg, [[0.6, "Das ist dein Camp. Noch ist viel Platz. Sehr viel Platz."], [4.6, "Hinter der Hecke wartet der nächste Wald. Mit dickeren Bäumen."], [8.9, "Und ganz hinten: der Mega-Baum. Das ist dein Ziel!"]],
		func(_t, _d): pass, func() -> void:
			riese.queue_free()
			main.draussen.wald.ferne.film = false)


func _f_meinbaum() -> void:
	var p: Vector3 = main.meinbaum.mein_pos()
	_szene("meinbaum", 6.0, _bogen(p + Vector3(0, 3.0, 0), 11.5, 2.6, Vector3(0, 0, -1), 6.0),
		[[0.5, "Das ist dein eigener Baum. Nur gucken, nicht hacken!"], [3.2, "Hier kaufst du Upgrades. Für jedes wächst ein Kristall."]], func(_t, _d): pass)


func _f_helfer() -> void:
	var p: Vector3 = main.hmarkt.bank_pos()
	var bank := _bogen(p + Vector3(0, 1.0, 0), 6.5, 2.2, -main.hmarkt.bank.global_basis.z, 4.2)
	var b := _probebaum(main._flat(p + (p - main.CENTER).normalized() * 45.0))
	if b.is_empty():
		_szene("helfer", 4.6, bank, [[0.5, "Auf der Bank sitzen Leute, die arbeiten wollen. Verrückt."]], func(_t, _d): pass)
		return
	var hack := _vormachen(b, 7.4)
	var weg := func(t: float) -> Array: return bank.call(t) if t < 4.2 else [b[2], b[3]]
	_szene("helfer", 9.8, weg, [[0.5, "Auf der Bank sitzen Leute, die arbeiten wollen. Verrückt."], [4.4, "Setz einen im Wald ab. Er hackt, und du guckst zu."]], hack, _nach_baum)


# ================================================================ Übungsseil

func _physics_process(delta: float) -> void:
	if main == null or tu == null or not main.in_game or main.local_player == null:
		return
	if not voll() or main.unlocked_zone > 1 or main.anfang.aktiv() or gezeigt.has("zeit"):
		if seil:
			seil_weg()
		return
	if mitte == Vector3.INF:
		_seil_bauen()
	var lp = main.local_player
	var ab: Vector3 = main._flat(lp.global_position) - mitte
	if tu.ziel != Vector3.INF and not tu.weit_weg() and main._flat(tu.ziel).distance_to(mitte) > weit - 4.0:  # Ziel draußen: das Seil gibt nach, sonst hinge man fest
		weit = main._flat(tu.ziel).distance_to(mitte) + SEIL_RAND
		_seil_malen()
	if ab.length() < weit:
		drin = true
		return
	if not drin:
		return
	if ab.length() > weit + 8.0:  # versetzt worden, nicht gelaufen
		drin = false
		return
	var p := mitte + ab.normalized() * weit
	lp.global_position = Vector3(p.x, lp.global_position.y, p.z)
	if Time.get_ticks_msec() > pfiff_ab:
		pfiff_ab = Time.get_ticks_msec() + 6000
		main.play_sfx("pfiff", null, -4.0, 0.8)
		tu.frech_ab = 0.0
		tu.frech("seil")


func _seil_bauen() -> void:
	var b: int = main.anfang.baum if main.anfang.baum >= 0 else main.anfang.erster_baum()
	var ziele: Array = [main._flat(main.SPAWN), main._flat(main.station_pos.muehle), main._flat(main.station_pos.schmiede), main._flat(main.station_pos.truhe)]
	if b >= 0:
		ziele.append(main.tree_pos(b))
		var d: int = tu._dicker(main.tree_pos(b))
		if d >= 0 and main.tree_pos(d).distance_to(main.tree_pos(b)) < 45.0:
			ziele.append(main.tree_pos(d))
	var kasten := AABB(ziele[0], Vector3.ZERO)
	for z in ziele:
		kasten = kasten.expand(z)
	mitte = main._flat(kasten.get_center())
	weit = ziele.map(func(z): return z.distance_to(mitte)).max() + SEIL_RAND
	_seil_malen()


## Pflöcke mit Wimpel-Seil wie um einen Bauplatz. Wo ein Baum oder ein Haus steht, setzt es aus: dort kommt man auch so nicht durch
func _seil_malen() -> void:
	if headless:
		return
	if seil:
		seil.queue_free()
	seil = Node3D.new()
	seil.name = "UebungsSeil"
	seil.set_meta("baustelle", true)
	main.add_child(seil)
	var n := ceili(TAU * weit / PFLOCK_M)
	var ort := func(i: int) -> Vector3: return mitte + Vector3(cos(i * TAU / n), 0, sin(i * TAU / n)) * (weit + 0.6)
	var frei := func(p: Vector3) -> bool: return not main._tree_near(p, 0.25) and main.lplan.flaeche(p, "", 0.5) == "" and not main.baustellen.zu_bei(p, 0.8)
	var xp := []
	var xs := []
	for i in n:
		var a: Vector3 = ort.call(i)
		var e: Vector3 = ort.call(i + 1)
		var geht: bool = frei.call(a)
		if geht:
			xp.append(Transform3D(Basis(), a))
		if not geht or not frei.call(e) or not frei.call((a + e) * 0.5):
			continue
		var c := (a + e) * 0.5 + Vector3(0, -0.12, 0)
		for h in [[a, c], [c, e]]:  # hängt in der Mitte durch
			var d: Vector3 = h[1] - h[0]
			xs.append(Transform3D(Basis(d, Vector3.UP, d.normalized().cross(Vector3.UP)), (h[0] + h[1]) * 0.5 + Vector3(0, 0.78, 0)))
	main.baustellen._viele(seil, "Pflock", xp)
	main.baustellen._viele(seil, "Seil", xs)


func seil_weg() -> void:
	if seil:
		seil.queue_free()
	seil = null
	drin = false


# ================================================================ Tasten

## Fenster, die noch nicht dran sind, bleiben zu. [Esc], [F4] und alles zum Laufen und Hacken geht immer
func _input(event: InputEvent) -> void:
	if main == null or tu == null or main.mobile or not event.is_pressed() or event.is_echo() or not main.in_game or main.overlay_kind != "" or main.film.an or main.anfang.aktiv() or not voll():
		return
	if get_viewport().gui_get_focus_owner() is LineEdit or not GESPERRT.any(func(a): return event.is_action_pressed(a)):
		return
	get_viewport().set_input_as_handled()
	main.play_sfx("klack", null, -8.0, 0.7)
	tu.frech_ab = 0.0
	tu.frech("taste")


func bauen() -> void:
	tasten = Control.new()
	tasten.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tasten.visible = false
	tasten.draw.connect(_malen)
	main.ui_root.add_child(tasten)
	lohn_box = PanelContainer.new()
	lohn_box.add_theme_stylebox_override("panel", main.guistil.kachel_sb("card_max"))
	lohn_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lohn_box.visible = false
	main.ui_root.add_child(lohn_box)
	lohn_lbl = main._lbl(lohn_box, 30, Color(0.72, 1.0, 0.5))
	lohn_lbl.add_theme_font_override("font", main.font_bold)
	lohn_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE


## Kurz im Bild, was der Schritt gebracht hat
func lohn(bed: String) -> void:
	if lohn_box == null or main.mobile:
		return
	var me: int = main._my_id()
	var n: int = main.carry.get(me, 0)
	var t := ""
	match bed:
		"felled":
			t = tr("Dein erster Baum liegt!")
		"carry":
			t = tr("%d Stämme im Sack" % n) if n > 1 else tr("Ein Stamm im Sack")
		"sold":
			t = tr("+%s Geld" % main.fmt(main.money - geld_ab)) if main.money > geld_ab else ""
		"tool":
			var hp: float = main.zone_hp(1) * main.zaeh(1)
			t = tr("Ein Baum braucht jetzt %d statt %d Hiebe" % [ceili(hp / main.tool_dmg()), ceili(hp / main.tool_dmg() * main.TOOL_SCHRITT)])
		"store":
			t = tr("%d Stämme im Holzlager" % main.wood_store)
		"ausbau":
			t = tr("Jetzt passen %d Stämme rein" % main.wood_cap())
	if t != "":
		_lohn_zeigen(t)


func _lohn_zeigen(t: String) -> void:
	if lohn_lbl == null:
		return
	lohn_lbl.text = t
	lohn_t = LOHN_S


func tick(delta: float) -> void:
	if tasten == null:
		return
	var bild: Vector2 = main.ui_root.size
	var zeigen: bool = main.overlay_kind == "" and not main.film.an and not main.mobile and not main.schmiede2.aktiv()
	lohn_t -= delta if zeigen else 0.0
	lohn_box.visible = zeigen and lohn_t > 0.0
	if lohn_box.visible:
		lohn_box.reset_size()
		lohn_box.pivot_offset = lohn_box.size * 0.5
		lohn_box.scale = Vector2.ONE * (1.0 + 0.18 * maxf(0.0, lohn_t - LOHN_S + 0.25) * 4.0)
		lohn_box.modulate.a = clampf(lohn_t * 3.0, 0.0, 1.0)
		lohn_box.position = Vector2(bild.x * 0.5, bild.y * 0.74) - lohn_box.size * 0.5
	taste = _welche() if zeigen and not tu.fertig() and lohn_t <= 0.0 else ""
	tasten.visible = taste != ""
	if tasten.visible:
		tasten.size = Vector2(3.0 * (KAPPE + 8.0), 2.0 * KAPPE + 48.0)
		tasten.position = Vector2(bild.x * 0.5 - tasten.size.x * 0.5, bild.y * 0.76 - tasten.size.y * 0.5)
		tasten.queue_redraw()


## Welche Taste man jetzt gerade braucht
func _welche() -> String:
	var bed: String = tu.schritte[tu.schritt()][3]
	var weg: float = main._flat(main.local_player.global_position).distance_to(main._flat(tu.ziel)) if tu.ziel != Vector3.INF else INF
	if tu.bau_k != "" or bed in ["tool", "ausbau", "upgbaum"]:
		return "E" if weg < NAH_E and not main.interact.ziel.is_empty() else ""
	if int(main.cfg.tut) >= tu.basis:
		return ""
	if bed in ["felled", "dick"]:
		return "klick" if main.aim_info.get("near", false) else ("laufen" if weg < INF else "")
	return bed if bed in ["schauen", "laufen"] else ("laufen" if bed in ["carry", "sold", "store"] and tu.step_t < 6.0 else "")


func _kappe(x: float, y: float, b: float, text: String, an: bool) -> void:
	tasten.draw_style_box(main.guistil.leiste_sb(an), Rect2(x, y + (3.0 if an else 0.0), b, KAPPE))
	tasten.draw_string(main.font_bold, Vector2(x, y + KAPPE * 0.68 + (3.0 if an else 0.0)), text, HORIZONTAL_ALIGNMENT_CENTER, b, 34, Color(1, 0.97, 0.88))


func _malen() -> void:
	var m := tasten.size.x * 0.5
	var puls := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006)
	match taste:
		"laufen":
			var k := KAPPE + 8.0
			_kappe(m - KAPPE * 0.5, 0, KAPPE, "W", Input.is_action_pressed("move_forward"))
			for e in [["A", -1.0, "move_left"], ["S", 0.0, "move_back"], ["D", 1.0, "move_right"]]:
				_kappe(m - KAPPE * 0.5 + e[1] * k, k, KAPPE, e[0], Input.is_action_pressed(e[2]))
		"E":
			_kappe(m - KAPPE * 0.5, KAPPE + 8.0, KAPPE, "E", puls > 0.5)
		"schauen", "klick":
			var weg := Vector2(sin(Time.get_ticks_msec() * 0.003) * 26.0 if taste == "schauen" else 0.0, 0)
			var o := Vector2(m - 38.0, 18.0) + weg
			var sb: StyleBoxFlat = main.guistil.leiste_sb(false).duplicate()
			sb.set_corner_radius_all(36)
			tasten.draw_style_box(sb, Rect2(o, Vector2(76, 112)))
			if taste == "klick":
				var li := StyleBoxFlat.new()
				li.bg_color = Color(1.0, 0.78, 0.2, 0.45 + 0.55 * puls)
				li.corner_radius_top_left = 30
				tasten.draw_style_box(li, Rect2(o + Vector2(5, 5), Vector2(31, 42)))
			tasten.draw_line(o + Vector2(38, 5), o + Vector2(38, 47), Color(0.16, 0.09, 0.04), 3.0)
			tasten.draw_line(o + Vector2(4, 48), o + Vector2(72, 48), Color(0.16, 0.09, 0.04), 3.0)
			tasten.draw_line(o + Vector2(38, 18), o + Vector2(38, 34), Color(1, 0.97, 0.88), 6.0)
			if taste == "schauen":
				for s in [-1.0, 1.0]:
					var q := Vector2(m + s * 92.0, 74.0)
					tasten.draw_colored_polygon(PackedVector2Array([q + Vector2(s * 18, 0), q + Vector2(0, -16), q + Vector2(0, 16)]), Color(1.0, 0.8, 0.25))
	var t: String = tr(HILFE[taste])
	var y := 2.0 * KAPPE + 40.0
	tasten.draw_string_outline(main.font_bold, Vector2(-100, y), t, HORIZONTAL_ALIGNMENT_CENTER, tasten.size.x + 200.0, 26, 8, Color(0.1, 0.06, 0.03))
	tasten.draw_string(main.font_bold, Vector2(-100, y), t, HORIZONTAL_ALIGNMENT_CENTER, tasten.size.x + 200.0, 26, Color(1, 0.97, 0.88))


# ================================================================ Prüfen

func selbsttest() -> Array:
	var f := []
	for k in FILME:
		if not has_method(FILME[k]):
			f.append("lehrfilm: %s fehlt" % FILME[k])
		if not tu.schritte.any(func(d): return d[3] == k or "%s:%s" % [d[2], d[3]] == k):
			f.append("lehrfilm: kein Schritt für %s" % k)
	var war := [main.cfg.tut, main.cfg.tutg, main.tool_level, main.money, main.prog.get("lager"), main.wood_store, tu.bau_k, main.cfg.get("tutk", false)]
	main.cfg.tut = 0
	main.cfg.tutk = false
	main.prog.erase("lager")
	if not voll() or main.baustellen.preis("schmiede") != 0.0 or main.funktionen.lagerhaus.preis() != 0.0 or main.baustellen.preis("rucksack") <= 0.0:
		f.append("lehrfilm: Opa zahlt das Falsche")
	if tu.darf_weg() and not main.mobile:
		f.append("lehrfilm: wer neu ist, kann alles überspringen")
	main.tool_level = 0
	main.money = 0.0
	tu.bau_k = ""
	geschenkt = false
	hilfe("tool")
	var da: float = main.money
	main.money = 0.0
	hilfe("tool")
	if da < main.tool_price() or main.money != 0.0:
		f.append("lehrfilm: Opa legt für die Axt nicht genau einmal dazu")
	gefuellt = 0
	main.wood_store = 0
	hilfe("ausbau")
	if main.wood_store < main.funktionen.lagerhaus.HOLZ[1]:
		f.append("lehrfilm: Übungsholz fehlt")
	main.cfg.tut = tu.FERTIG
	if voll() or main.baustellen.preis("schmiede") <= 0.0:
		f.append("lehrfilm: Opa zahlt auch später noch")
	main.cfg.tut = war[0]
	main.cfg.tutg = war[1]
	main.tool_level = war[2]
	main.money = war[3]
	if war[4] != null:
		main.prog["lager"] = war[4]
	main.wood_store = war[5]
	tu.bau_k = war[6]
	main.cfg.tutk = war[7]
	neu()
	return f


## Ein Film in Schritten, damit er auch ohne Grafikkarte zügig durchläuft: alle 1,2 Sekunden ein Bild
func _filmbild(nm: String) -> void:
	main.cfg.tut = tu.FERTIG
	var lp = main.local_player
	if nm in ["faellen", "axt"]:
		lp.global_position = main._flat(main.tree_pos(main.anfang.erster_baum())) + Vector3(0, 0.5, 4)
	elif nm == "tragen":
		for id in main.drops:
			if str(main.drops[id].type) == "holz" and is_instance_valid(main.drops[id].node):
				lp.global_position = main._flat(main.drops[id].node.global_position) + Vector3(6, 0.5, 6)
		await get_tree().create_timer(0.5).timeout
	else:
		lp.global_position = main._flat(main.FIRE_POS) + Vector3(0, 0.5, 12)
	main.build_all_near(lp.global_position)
	await get_tree().create_timer(1.5).timeout
	if main.film.an:
		main.film.beenden()
	main.film.set_process(false)
	call("_f_" + nm)
	if not laeuft:
		print("FILMBILD %s: kein Film" % nm)
	var bis := 1.0
	while main.film.an:
		main.film._process(0.05)
		if main.film.an and main.film.t > bis:
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("user://snap_f_%s_%03d.png" % [nm, int(bis * 10)])
			bis += 1.2
	main.film.set_process(true)
	await get_tree().create_timer(3.0).timeout



## --bild225: Karte, Holzpfeil, Ladeszenen
func posen() -> void:
	var sp: Array = main.shot_posen
	for nm in ["faellen", "tragen", "verkaufen", "axt", "lager", "voll", "ueberblick", "meinbaum", "helfer"]:
		sp.append(["film_" + nm, func(): await _filmbild(nm)])
	sp.append(["rat", func():
		main.cfg.tut = tu.AUS
		main.carry[main._my_id()] = 9999  # voller Rucksack: das Ziel hat einen Ort
		main._pose(tu.pult.global_transform * Vector3(5.0, 0.5, -8.0), tu.pult.global_position + Vector3(0, 2.9, 0), 0.0)
		await get_tree().create_timer(4.0).timeout
		print("RATPFEIL ", main.rat.pfeil.is_visible_in_tree(), " ", main.rat.pfeil.global_position, " ", main.hud2.quests.ziel, " Kamera ", get_viewport().get_camera_3d().global_position)])
	sp.append(["opa", func():
		main.carry[main._my_id()] = 0
		main.meld.schlange.clear()
		var o: Vector3 = main.geschichten.opa_pos()
		var zu: Vector3 = main._flat(main.FIRE_POS - o).normalized().rotated(Vector3.UP, 0.9)
		main._pose(o + zu * 9.5 + Vector3(0, 0.5, 0), o + Vector3(0, 1.4, 0), 0.0)
		await get_tree().create_timer(1.5).timeout
		main._pose(o + zu * 4.5 + Vector3(0, 0.5, 0), o + Vector3(0, 1.6, 0), 0.0)
		await get_tree().create_timer(1.2).timeout])
	for z in [1, 4]:
		for ab in [0.35, 0.8, 9.0]:
			sp.append(["karte%d_%d" % [z, int(ab * 100)], func():
				main.unlocked_zone = z
				main.ui_root.visible = true
				if main.overlay_kind != "weltkarte":
					main.karte.feder.zone_war = 0
					main.open_overlay("weltkarte")
					await get_tree().create_timer(2.5).timeout
				main.karte.feder.t = ab * main.karte.feder.dauer
				main.karte.set_process(false)
				main.karte.blatt.queue_redraw()
				await get_tree().create_timer(0.4).timeout])
		sp.append(["karte%d_weit" % z, func():
			main.karte.zoom = 1.0 if z > 1 else 6.0
			main.karte.blatt.queue_redraw()
			await get_tree().create_timer(0.4).timeout
			main.karte.set_process(true)])
		sp.append(["zu%d" % z, func(): main.open_overlay("")])
	for i in 3:
		var bild := {}
		for s in [1.2, 3.4, 5.0]:
			sp.append(["laden%d_%d" % [i, int(s * 10)], func():
				if bild.is_empty():
					bild["l"] = CanvasLayer.new()
					bild.l.layer = 50
					main.add_child(bild.l)
					bild["n"] = load("res://ladeszene.gd").neu(main, bild.l, i)
					bild.n.set_process(false)
				while bild.n.t < s:
					bild.n._process(0.05)
				await get_tree().create_timer(0.3).timeout])
		sp.append(["ladenweg%d" % i, func(): bild.l.queue_free()])
