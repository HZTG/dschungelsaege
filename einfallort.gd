extends "res://spassort.gd"
## Update 168 Einfälle: Grundlage für die kleinen Sachen aus Liste 5 (witzbaum, spiegelteich, flasche, drachen, schwein, ruhebank, pech, waldzufall, mond).
## Sie kommen über dieselbe Reihe wie Update 169 (spassort.gd REIHE). wild > 0: der Ort steht nicht im Camp, sondern in dieser Zone neben
## einem Waldweg. Der Host sucht den Platz einmal (prog.fk_platz) und rodet ihn, danach steht er auf der Weltkarte (karte.gd).

const EG := "einfall168"
const LAGER := preload("res://lagerplan.gd")

var wild := 0
var radius := 3.0
var titel := ""
var such_ab := 0              # ms: vorher sucht der Host nicht noch einmal nach einem Platz
static var sucher: Node       # Host: wer gerade einen Platz sucht, immer nur einer
var gerodet := 0             # in dieser Runde sind die Bäume auf dem Platz weg


func _init_name(nm: String) -> void:
	for i in REIHE.size():
		if REIHE[i][0] == nm:
			_init_ort(i)


func ort_da() -> bool:
	if wild == 0:
		return super()
	if node == null or not main.in_game or main.prog.is_empty():
		return false
	if node.visible:
		if gerodet != int(main.season) and multiplayer.is_server():  # Runde 210: zur neuen Runde wächst der ganze Wald nach, auch mitten auf dem Platz
			gerodet = int(main.season)
			fk._roden(node, get("PLATZ"))
		return true
	if not offen() or not _finden():
		return false
	var f: Array = main.prog.fk_platz[str(node.name)]
	node.position = Vector3(float(f[0]), 0, float(f[1]))
	node.rotation.y = float(f[2])
	if multiplayer.is_server():
		gerodet = int(main.season)
		fk._roden(node, get("PLATZ"))
	node.visible = true
	fk.pflanzen_neu(node.position)
	return true


## Steht der Platz fest? Der Host sucht ihn beim ersten Mal
func _finden(sofort := false) -> bool:
	var fp: Dictionary = main.prog.get_or_add("fk_platz", {})
	var f: Array = fp.get(str(node.name), [])
	if f.size() == 4 and not (multiplayer.is_server() and (main.draussen.bahn.frei_halten(Vector3(f[0], 0, f[1]), radius) or Vector3(f[0], 0, f[1]).distance_to(main._flat(fk.zonenleute.ort(wild).p)) < radius + 2.0)):  # Update 172: ältere Welten haben ihn vielleicht auf der Bahnstrecke, seit vv-kauf auch neben der Figur der Zone
		return true
	if not multiplayer.is_server() or Time.get_ticks_msec() < such_ab:
		return false
	if not sofort:
		if not is_instance_valid(sucher):
			sucher = self
			_such_sanft()
		return false
	return _platz_merken(suche(wild, radius))


## Jedes Bild ein Stück: am Stück hielt die Suche das Bild 40 ms an, wenn eine neue Zone aufging
func _such_sanft() -> void:
	await fk.zonenleute.ort_vorab(wild)
	var meiden := _meide(wild)
	var best := {}
	for reihe in REIHEN:
		for dk in main.TRAILS:
			await get_tree().process_frame
			best = _am_weg(wild, radius, dk, reihe, meiden, best)
		if not best.is_empty():
			break
	sucher = null
	_platz_merken(suche(wild, radius) if best.is_empty() else best)  # manche Orte suchen dann noch woanders (yeti.gd)


func _platz_merken(o: Dictionary) -> bool:
	var __a := Time.get_ticks_usec()
	var __r = _x__platz_merken(o)
	var __k := Time.get_ticks_usec() - __a
	if __k > 800 and "mt_log" in main: main.mt_log["  einfallort._platz_merken"] = int(main.mt_log.get("  einfallort._platz_merken", 0)) + __k
	return __r


func _x__platz_merken(o: Dictionary) -> bool:
	var fp: Dictionary = main.prog.get_or_add("fk_platz", {})
	if o.is_empty():
		such_ab = Time.get_ticks_msec() + 60000
		return false
	fp[str(node.name)] = [snappedf(o.p.x, 0.01), snappedf(o.p.z, 0.01), snappedf(o.ry, 0.0001), 113]
	main.sync_prog.rpc(main.prog)
	return true


func _meide(z: int) -> Array:
	var __a := Time.get_ticks_usec()
	var __r = _x__meide(z)
	var __k := Time.get_ticks_usec() - __a
	if __k > 800 and "mt_log" in main: main.mt_log["  einfallort._meide"] = int(main.mt_log.get("  einfallort._meide", 0)) + __k
	return __r


func _x__meide(z: int) -> Array:
	var zl: Node = fk.zonenleute
	var sp: Node = main.draussen.spaet
	var meiden: Array = sp._meiden(z) + [[zl.ort(z).p, 5.0], [fk.musikanten.pos(z), 5.0]]
	for q in zl.ort(z).d + [zl.ort(z).z]:
		meiden.append([q, 1.5])
	meiden.append([main.draussen.wald.riesen.ort(z), 5.0])  # Runde 215: Detlef stand mitten bei Herrn Schnorchel
	if z == 1:  # Update 214: ein paar Orte vom Camp (Aussichtsturm) ragen bis in Zone 1
		for k in LAGER.PLAN:
			meiden.append([LAGER.ort(k), Vector2(LAGER.PLAN[k][3], LAGER.PLAN[k][4]).length() * 0.5])
	for m in fk.module:
		if m != self and m.get("wild") and m.node and main.prog.get("fk_platz", {}).has(str(m.node.name)):
			var f: Array = main.prog.fk_platz[str(m.node.name)]
			meiden.append([Vector3(f[0], 0, f[1]), 14.0])
	return meiden


## Platz neben einem Waldweg der Zone: nichts Gebautes in der Nähe, möglichst wenig Bäume. {p, ry, baeume}
const REIHEN := [[0.0, 0.42, 0.55, 0.32, 0.66], [0.0, 0.48, 0.38, 0.6, 0.26, 0.72], [3.0, 0.42, 0.55, 0.48, 0.38, 0.6], [6.0, 0.42, 0.55, 0.48, 0.38, 0.6],
			[0.0, 0.2, 0.29, 0.35, 0.45, 0.51, 0.63, 0.69, 0.78], [4.0, 0.2, 0.26, 0.32, 0.45, 0.51, 0.66, 0.72, 0.8], [9.0, 0.25, 0.35, 0.45, 0.55, 0.65, 0.75], [13.0, 0.25, 0.35, 0.45, 0.55, 0.65, 0.75],
			[17.0, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8], [22.0, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8]]  # vv-kauf: nur, wenn sonst nichts frei ist, auch etwas weiter weg vom Weg (erste Zahl)
func suche(z: int, r: float) -> Dictionary:
	var meiden := _meide(z)
	var best := {}
	for reihe in REIHEN:
		for dk in main.TRAILS:
			best = _am_weg(z, r, dk, reihe, meiden, best)
		if not best.is_empty():
			break
	return best


func _am_weg(z: int, r: float, dk: int, reihe: Array, meiden: Array, best: Dictionary) -> Dictionary:
	var k: int = (z * 2 + nr + dk) % main.TRAILS
	for f in reihe.slice(1):
		var q: float = lerpf(main.ZR[z - 1], main.ZR[z], f)
		var a: float = main.trail_angle(k, main._eucl_c(main._at_q(main.trail_angle(k, q), q)))
		var weg: Vector3 = main._at_q(a, q)
		var quer := Vector3(-sin(a), 0, cos(a))
		for seite in [1.0, -1.0]:
			var p: Vector3 = weg + quer * seite * (r + 3.4 + reihe[0])
			if not _platz_frei(p, r, z, meiden):
				continue
			var n: int = main._trees_near(p, r + 2.0).size()
			if best.is_empty() or n < int(best.baeume):
				best = {"p": p, "ry": atan2(quer.x * seite, quer.z * seite), "baeume": n}
	return best


func _platz_frei(p: Vector3, r: float, z: int, meiden: Array) -> bool:
	for w in 12:
		var rp := p + Vector3(cos(w * TAU / 12.0), 0, sin(w * TAU / 12.0)) * (r + 0.5)
		if main.zone_at(rp) != z or main._on_trail(rp, 2.0) or main.draussen.frei_halten(rp):
			return false
	if fk.fern_domino and fk.fern_domino != self and fk.fern_domino.frei(p, r + 1.0):  # Update 214: da steht die Domino-Reihe
		return false
	if z == 1 and main.viertel and main.viertel.drin(p, -r - 2.0):  # Update 216: der Helfer-Hof ragt bis in Zone 1
		return false
	if _am_tor(p) or main.draussen.spaet.frei_halten(p, r + 1.0) or main.draussen.frei_halten(p) or main._dist_c(p) < main.ZR[0] + 16.0:
		return false
	return meiden.all(func(m): return m[0] == Vector3.INF or main._flat(p).distance_to(main._flat(m[0])) > float(m[1]) + r + 1.0)


## Am Eingang einer Zone läuft oft ein Bach unter dem Weg durch (zonentor.gd)
func _am_tor(p: Vector3) -> bool:
	var tor: Node = main.draussen.wald.tor
	var z: int = main.zone_at(p)
	for y in [z, z + 1]:
		if tor.ART.has(y):
			for k in main.TRAILS:
				if tor.ort(y, k).origin.distance_squared_to(p) < 16.0 * 16.0:
					return true
	return false


## Steht dort ein Musiker, ein Haus der Band oder ein Fund von Radio Wald? (zonenleute._frei kennt sie nicht)
func _besetzt(q: Vector3, r: float) -> bool:
	var w: Node = main.zonen
	for dx in range(-1, 2):  # Runde 212: auch in keinem Blickfang (Kahn im Sumpf, Pilzgruppe ...), daran denkt zonen.frei nicht
		for dz in range(-1, 2):
			var b := Vector2i(floori(q.x / w.CELL) + dx, floori(q.z / w.CELL) + dz)
			var s: Array = w.site(b) if w.kennt(b) else []  # nur was schon gebaut ist, das Suchen dauert bis 80 ms
			if not s.is_empty() and s[3].any(func(c): return main._flat(q).distance_to(main._flat(c[0])) < float(c[1]) + r):
				return true
	return [Vector3.ZERO, Vector3(r, 0, 0), Vector3(-r, 0, 0), Vector3(0, 0, r), Vector3(0, 0, -r)].any(func(o): return fk.frei_halten(q + o))


## Freie Stelle am Boden rund um p (für wandernde Sachen), Vector3.INF = keine
func stelle(p: Vector3, von: float, bis: float, r := 0.9, ri := Vector3.ZERO, versuche := 60) -> Vector3:
	var z: int = main.zone_at(p)
	if z < 1:
		return Vector3.INF
	for v in versuche:
		var w := randf() * TAU
		if ri != Vector3.ZERO:
			w = atan2(ri.z, ri.x) + randf_range(-0.8, 0.8)
		var q: Vector3 = main._flat(p) + Vector3(cos(w), 0, sin(w)) * randf_range(von, bis)
		if main.zone_at(q) >= 1 and main.zone_at(q) <= main.unlocked_zone and not _am_tor(q) and fk.zonenleute._frei(q, r, main.zone_at(q)) and not _besetzt(q, r):
			return q
	return Vector3.INF


func modell(name: String, pos := Vector3.ZERO, eltern: Node3D = null, gr := 1.0) -> MeshInstance3D:
	return fk.teil(eltern if eltern else node, EG, name, pos, 0.0, gr)


## Spieler (Host), die gerade draußen im Wald sind
func im_wald() -> Array:
	return main.players_node.get_children().filter(func(p): return main.zone_at(p.global_position) >= 1 and main.cave_of(p.global_position) < 0 and p.global_position.y < 6.0)


func wegwerfen(n: Node3D, nach: float) -> void:
	get_tree().create_timer(nach).timeout.connect(func():
		if is_instance_valid(n):
			n.queue_free())


## Wurf im Bogen, danach f()
func bogen(n: Node3D, von: Vector3, nach: Vector3, hoch: float, dauer: float, f := Callable()) -> void:
	var tw := n.create_tween()
	tw.tween_method(func(t: float): n.global_position = von.lerp(nach, t) + Vector3(0, sin(t * PI) * hoch, 0), 0.0, 1.0, dauer)
	if f.is_valid():
		tw.tween_callback(f)
