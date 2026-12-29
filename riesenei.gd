extends "res://waldwunsch.gd"
## Runde 216: das Bibber-Ei in Zone 9, das große gemeinsame Sparziel. In einem Nest aus ganzen Baumstämmen liegt ein Ei. Es friert.
## Rund ums Nest stehen fünf Öfen. Jeder darf jederzeit einen anheizen (Geld aus der gemeinsamen Kasse). Sind alle fünf warm, wächst das Ei
## in der nächsten Nacht im Camp. Zehnmal, von so groß wie ein Fass bis so groß wie ein Haus. Beim letzten Mal schlüpft jemand:
## Frieda, eine Himmelsschildkröte mit einem Garten auf dem Panzer. Zu viert fliegt man mit ihr eine Runde über den Wald. Sie bleibt für immer.
## Kein Vorteil fürs Hacken und kein Muss, darum zählt der Prüf-Spieler (simbot.gd) es nicht mit.
## Stand: prog.riesenei {s: wie oft gewachsen, o: warme Öfen, tag: da wurde der fünfte warm, da: 1 = geschlüpft, n: Flüge, w: {Name: angeheizt}}

const M := preload("res://modelle216.gd")
const FERTIG := 10
const OEFEN := 5
const OFEN_W := [-52.0, -26.0, 0.0, 26.0, 52.0]     # Winkel vor dem Nest
const OFEN_R := 7.3
const PREIS := 45.0           # x Holzwert je Ofen, 50 Öfen bis zum Schlüpfen
const FLUG := 84.0
const HOCH := 36.0
const KREIS := 150.0
const RUHT := Vector3(0, 1.75, 0)
const SITZE := [Vector3(-1.15, 0.98, -0.95), Vector3(1.15, 0.98, -0.95), Vector3(-1.15, 0.98, 0.65), Vector3(1.15, 0.98, 0.65)]
const SCHAU := 15.0           # so lange dauert das Schlüpfen
const EI_SAGT := ["Bibber. Klapper. Im Ei klappert etwas mit den Zähnen.", "Es ist über Nacht gewachsen! Oder ihr seid geschrumpft.", "Klopf. Klopf, klopf. Da klopft jemand von innen.", "Im Ei summt es. Es ist das Lied, das ihr immer beim Hacken pfeift.",
	"Es hat sich umgedreht. Das ganze Ei. Das Nest hat geknarzt.", "Aus dem Ei kommt ein Rülpser. Dann ein leises: Entschuldigung.", "Es ist jetzt größer als ein Kapi. Die Kapis tun so, als wäre ihnen das egal.", "Wenn man das Ohr daran hält, hört man Wind. Und ganz leise: Hui.",
	"Es wackelt schon, wenn man nur daran denkt.", "Das Ei ist so groß wie ein Haus. Es knackt. Noch einmal warm, dann passiert etwas!"]
const FRIEDA := ["Mooooah! Festhalten! Oder auch nicht. Ich fliege sehr langsam.", "Da unten wohne ich. Da drüben auch. Eigentlich überall.", "Meine Mutter hat gesagt: Kind, trag immer einen Baum bei dir.", "Die Wolken kitzeln am Bauch!", "Danke fürs Heizen damals. Es war wirklich sehr kalt in dem Ei."]

var ei: Node3D
var risse: Node3D
var oefen: Array = []         # [aus, an, Licht]
var frieda: Node3D
var kopf_n: Node3D
var flossen: Array = []
var schalen: Array = []
var blase: Label3D
var blase_t := 0.0
var flug_t := -1.0            # Sekunden seit dem Abheben
var start_t := -1.0           # Host: gleich geht es los
var schluepf_t := -1.0
var getan := {}
var wackelt := 0.0
var horch := 6.0
var alt_ry := 0.0
var satz := 0


func _init() -> void:
	wer = "riesenei"
	z = -24
	ab = 9
	plaetze = 4
	titel = "Bibber-Ei"
	icon = "ei216"


func st(k: String) -> int:
	return int(main.prog.get("riesenei", {}).get(k, 0))


func geschluepft() -> bool:
	return st("da") > 0


func gekauft() -> bool:
	return int(main.unlocked_zone) >= ab


func preis() -> float:
	return maxf(100.0, snappedf(fk.preis(PREIS), 10.0))


## Alle fünf Öfen sind warm, jetzt muss es erst Nacht werden
func satt() -> bool:
	return st("o") >= OEFEN and not geschluepft()


func platz_da(_i: int) -> bool:
	return geschluepft() and schluepf_t < 0.0


func _ei_gr() -> float:
	return 0.75 + 0.235 * clampi(st("s"), 0, FERTIG)


func _stk(nm: String, p := Vector3.ZERO, eltern: Node3D = null, gr := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = M.netz(nm)
	mi.material_override = main.zonen.blick_stoff
	mi.position = p
	mi.scale = Vector3.ONE * gr
	mi.visibility_range_end = 260.0
	if mi.mesh.get_aabb().size.length() * gr < 2.4:
		mi.visibility_range_end = 90.0
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(eltern if eltern else node).add_child(mi)
	return mi


func _ort() -> void:
	_stk("ei_nest")
	rohr(5.0, 0.95)
	oefen = []
	for w in OFEN_W:
		var g := Node3D.new()
		g.position = P(w, OFEN_R)
		g.rotation.y = -deg_to_rad(w)
		node.add_child(g)
		oefen.append([_stk("ei_ofenaus", Vector3.ZERO, g), _stk("ei_ofen", Vector3.ZERO, g)])
		rohr(0.5, 1.2, g.position)
	ei = Node3D.new()
	ei.position = Vector3(0, 0.45, 0)
	node.add_child(ei)
	_stk("ei_ganz", Vector3.ZERO, ei)
	risse = _stk("ei_risse", Vector3.ZERO, ei)
	schalen = [_stk("ei_unten", Vector3(-6.9, 0.0, 3.6), null, 2.2), _stk("ei_oben", Vector3(6.6, -2.4, 4.2), null, 2.2)]
	schalen[0].rotation = Vector3(0.1, 0.4, 0.16)
	frieda = Node3D.new()
	node.add_child(frieda)
	_stk("sk_panzer", Vector3.ZERO, frieda)
	kopf_n = Node3D.new()
	kopf_n.position = Vector3(0, -0.1, -3.6)
	frieda.add_child(kopf_n)
	_stk("sk_kopf", Vector3.ZERO, kopf_n)
	flossen = []
	for f in [["sk_flosse", 2.7, -1.6], ["sk_hinten", 2.3, 2.7]]:
		for s in [1.0, -1.0]:
			var g := Node3D.new()
			g.position = Vector3(f[1] * s, -0.3, f[2])
			frieda.add_child(g)
			var mi := _stk(f[0], Vector3.ZERO, g)
			if s < 0.0:
				mi.scale.x = -1.0
			flossen.append(g)
	blase = fk.blase(node, 0.0)
	blase.pixel_size *= 1.6
	blase.visible = false
	_zeigen()
	_stellen()


func _weg() -> void:
	ei = null
	frieda = null
	blase = null
	oefen = []
	flossen = []
	schalen = []


## Fliegt gerade jemand, bleibt alles stehen, auch wenn beim Nest keiner mehr ist
func _strom() -> void:
	if node and (not gaeste.is_empty() or flug_t >= 0.0):
		return
	super()


func _zeigen() -> void:
	var da := geschluepft() and schluepf_t < 0.0
	titel = "Frieda, die Himmelsschildkröte" if geschluepft() else "Bibber-Ei"
	icon = "kroete216" if geschluepft() else "ei216"
	ei.visible = not da
	ei.scale = Vector3.ONE * _ei_gr()
	risse.visible = st("s") >= FERTIG - 1 and not da
	frieda.visible = da
	for s in schalen:
		s.visible = da
	for i in OEFEN:
		var warm: bool = i < st("o") or geschluepft()
		oefen[i][0].visible = not warm
		oefen[i][1].visible = warm


# ---------------------------------------------------------------- Frieda

## Wo Frieda gerade ist (lokal): ein großer Kreis über dem Wald, der am Nest anfängt und aufhört
func lage() -> Transform3D:
	if flug_t < 0.0:
		return Transform3D(Basis(), RUHT + Vector3(0, 0.12 * sin(uhr * 1.3), 0))
	var u := clampf(flug_t / FLUG, 0.0, 1.0)
	u = u * u * (3.0 - 2.0 * u) * 0.35 + u * 0.65   # sanft los und sanft an
	var hin: Vector3 = xf().basis.inverse() * (main.CENTER - ort().p)
	var d := (hin * Vector3(1, 0, 1)).normalized()
	var a := TAU * u
	var p := (d - d.rotated(Vector3.UP, a)) * KREIS
	var vor := d.rotated(Vector3.UP, a + PI / 2.0) * -1.0
	var h := HOCH * smoothstep(0.0, 0.16, u) * (1.0 - smoothstep(0.84, 1.0, u))
	var dreh := smoothstep(0.02, 0.1, u) * (1.0 - smoothstep(0.92, 0.995, u))   # am Nest schaut sie wieder nach vorn
	var ry := lerp_angle(0.0, atan2(-vor.x, -vor.z), dreh)
	var b := Basis(Vector3.UP, ry) * Basis(Vector3.BACK, 0.1 * dreh + 0.03 * sin(uhr * 0.8))
	return Transform3D(b, p + RUHT + Vector3(0, h + 0.35 * sin(uhr * 1.1), 0))


func sitz(i: int) -> Vector3:
	return lage() * SITZE[i]


func sitz_dreh(_i: int) -> Basis:
	return lage().basis


func ausstieg(i: int) -> Vector3:
	return P(-20.0 + 13.0 * i, 6.3, 0.3)


func stand() -> Array:
	return [flug_t]


func setze(d: Array) -> void:
	if absf(float(d[0]) - flug_t) > 0.6 or (float(d[0]) < 0.0) != (flug_t < 0.0):
		flug_t = float(d[0])


func lauf(delta: float) -> void:
	if schluepf_t >= 0.0:
		schluepf_t += delta
		if schluepf_t > SCHAU:
			schluepf_t = -1.0
			if not headless:
				_zeigen()
	if flug_t >= 0.0:
		flug_t += delta
		if flug_t > FLUG:
			flug_t = -1.0
			if multiplayer.is_server():
				for s in gaeste.keys():
					fx.rpc("raus", [s])
		var ry := (node.global_basis * lage().basis).get_euler().y
		if sp().fahrt_z == z and main.local_player and not main.local_player.mob:
			main.local_player.yaw += angle_difference(alt_ry, ry)
		alt_ry = ry


func _host(delta: float) -> void:
	super(delta)
	if start_t >= 0.0:
		start_t -= delta
		if gaeste.is_empty():
			start_t = -1.0
		elif start_t < 0.0:
			_merk("n", st("n") + 1)
			fx.rpc("los", [])


## Host, auch wenn keiner beim Nest ist: über Nacht wächst das Ei
var _nacht_t := 0.0
func _process(delta: float) -> void:
	super(delta)
	if main and node and not headless and flug_t >= 0.0 and not fk.nah(node, NAHE_BEI):
		_stellen()   # sie ist weit weg vom Nest unterwegs, der Rest vom Nest darf schlafen
	if main == null or not main.in_game or main.draussen == null or not multiplayer.is_server():
		return
	_nacht_t -= delta
	if _nacht_t > 0.0:
		return
	_nacht_t = 2.0
	if satt() and int(main.draussen.klima.tage()) + 1 > st("tag"):
		_wachsen()


func _wachsen() -> void:
	_merk("o", 0)
	_merk("s", mini(st("s") + 1, FERTIG - 1))
	main._send_team(0, "Das Bibber-Ei in Zone 9 ist über Nacht gewachsen! Größe %d von %d." % [st("s"), FERTIG])
	neu.rpc(true)


func _merk(k: String, v) -> void:
	main.prog.get_or_add("riesenei", {})[k] = v
	stand_rpc.rpc(main.prog.riesenei)


@rpc("authority", "call_local", "reliable")
func stand_rpc(d: Dictionary) -> void:
	main.prog["riesenei"] = d
	if node and not headless:
		_zeigen()


@rpc("authority", "call_local", "reliable")
func neu(gewachsen: bool) -> void:
	if node == null or headless:
		return
	_zeigen()
	if gewachsen:
		wackelt = 2.0
		_sagen(EI_SAGT[clampi(st("s"), 0, EI_SAGT.size() - 1)], Vector3(0, 2.8 * _ei_gr() + 1.6, 0), 6.0)


# ---------------------------------------------------------------- Benutzen

func wunsch(s: int, was: String, _i: int) -> void:
	if was == "ofen":
		if geschluepft() or satt() or not frisch(s, 500):
			return
		var g := preis()
		if main.money < g:
			main._tell(s, main.geld_fehlt(g))
			return
		main.money -= g
		var nm: String = main._pname(s)
		var w: Dictionary = main.prog.get("riesenei", {}).get("w", {})
		w[nm] = int(w.get(nm, 0)) + 1
		_merk("w", w)
		_merk("o", st("o") + 1)
		main._send_team(0, "")
		fx.rpc("ofen", [st("o")])
		if st("o") < OEFEN:
			return
		if st("s") < FERTIG - 1:
			_merk("tag", int(main.draussen.klima.tage()) + 1)
			main._send_team(0, "Alle fünf Öfen sind warm! Nach der nächsten Nacht im Camp ist das Bibber-Ei gewachsen.")
			return
		_merk("s", FERTIG)
		_merk("da", 1)
		var leute_: Array = w.keys()
		leute_.sort_custom(func(a, b): return w[a] > w[b])
		main._send_team(0, "Das Bibber-Ei schlüpft! Warm gehalten haben es: %s." % ", ".join(leute_.slice(0, 6).map(func(n): return "%s (%d)" % [n, w[n]])))
		fx.rpc("schluepft", [])
	elif was == "los" and gaeste.has(s) and flug_t < 0.0 and start_t < 0.0:
		start_t = 0.6


func req_platz() -> void:
	var i := frei()
	if i >= 0:
		req.rpc_id(1, "rein", i)


func passiert(was: String, d: Array) -> void:
	match was:
		"ofen":
			var i := clampi(int(d[0]) - 1, 0, OEFEN - 1)
			if not headless and node:
				_zeigen()
				var g: Node3D = oefen[i][1].get_parent()
				g.scale = Vector3(1.3, 0.7, 1.3)
				g.create_tween().tween_property(g, "scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
				ton("dampf", g.position, 0.0, 1.0 + 0.1 * i)
				ton("coin", g.position, -4.0)
				main.chips(welt(g.position + Vector3(0, 1.8, 0)), Color(1.0, 0.6, 0.2), 12)
				wackelt = 0.8
				if int(d[0]) >= OEFEN:
					_sagen("Ahhh. Das Ei hört auf zu bibbern.", Vector3(0, 2.8 * _ei_gr() + 1.6, 0), 4.0)
					ton("herz", Vector3(0, 2, 0), 2.0, 0.8)
				else:
					_sagen(["Ein Ofen ist warm. Vier frieren noch mit.", "Zwei! Das Ei rutscht näher heran.", "Drei! Es klappert schon leiser.", "Vier! Fast wie im Bett."][i], Vector3(0, 2.8 * _ei_gr() + 1.6, 0), 3.0)
		"schluepft":
			schluepf_t = 0.0
			getan = {}
		"los":
			flug_t = 0.0
			alt_ry = (node.global_basis * lage().basis).get_euler().y if node else 0.0
			satz += 1
			ton("sz_wal", Vector3(0, 3, -4), 6.0, 0.9)
			ton("schwung", Vector3(0, 2, 0), 2.0, 0.6)
			if sp().fahrt_z == z:
				main.show_banner("FRIEDA FLIEGT", FRIEDA[satz % FRIEDA.size()])


func _sagen(text: String, p: Vector3, sek: float) -> void:
	if blase == null:
		return
	blase.text = text
	blase.position = p
	blase.visible = true
	blase_t = sek


func _nah(delta: float) -> void:
	if blase_t > 0.0:
		blase_t -= delta
		blase.visible = blase_t > 0.0
	_stellen()
	wackelt = maxf(0.0, wackelt - delta)
	if schluepf_t >= 0.0:
		_schluepfen()
	elif not geschluepft():
		var kalt := 0.0 if satt() else 1.0
		ei.rotation.z = 0.012 * kalt * sin(uhr * 33.0) + 0.1 * minf(1.0, wackelt) * sin(uhr * 15.0)
		horch -= delta
		if horch < 0.0:
			horch = randf_range(9.0, 16.0)
			if main._flat(main.local_player.global_position).distance_to(ort().p) < 16.0:
				wackelt = 0.7
				ton("klopf", Vector3(0, 1.5, 0), 0.0, 0.7)
				_sagen(EI_SAGT[clampi(st("s"), 0, EI_SAGT.size() - 1)], Vector3(0, 2.8 * _ei_gr() + 1.6, 0), 5.0)


func _stellen() -> void:
	if frieda == null or not frieda.visible and schluepf_t < 0.0:
		return
	frieda.transform = lage()
	var fl := 1.0 if flug_t >= 0.0 or schluepf_t > 11.0 else 0.18
	for i in flossen.size():
		var s := 1.0 if i % 2 == 0 else -1.0
		flossen[i].rotation.z = s * ((0.42 if i < 2 else 0.25) * fl * sin(uhr * (1.9 if fl > 0.5 else 1.2) + (0.0 if i < 2 else 1.2)) - (0.0 if fl > 0.5 else 0.28))
	kopf_n.rotation = Vector3(0.06 * sin(uhr * 0.9), 0.16 * sin(uhr * 0.5), 0.04 * sin(uhr * 1.7))


func _bei(t: float) -> bool:
	if schluepf_t < t or getan.has(t):
		return false
	getan[t] = true
	return true


## Der große Augenblick: es bebt, leuchtet, die Schale fliegt auseinander, und heraus kommt etwas, das viel größer ist als das Ei
func _schluepfen() -> void:
	var t := schluepf_t
	var st_ := smoothstep(0.0, 6.0, t)
	ei.visible = t < 6.4
	risse.visible = t > 2.0
	ei.rotation.z = 0.13 * st_ * sin(uhr * 24.0)
	ei.scale = Vector3.ONE * _ei_gr() * (1.0 + 0.05 * st_ * absf(sin(uhr * 9.0)))
	for k in 6:
		if _bei(0.5 + k):
			ton("rumpel" if k % 2 else "knack", Vector3(0, 3, 0), 2.0 + k * 0.6, 0.6 + 0.08 * k)
			main._shake_near(ort().p, 0.12 + 0.07 * k, 40.0)
			main.chips(welt(Vector3(0, 5, 0)), Color(0.85, 0.95, 0.88), 10)
	if _bei(2.0):
		_sagen("Klopf, klopf! Aufmachen! Ach nein, ich bin ja drinnen.", Vector3(0, 9.6, 0), 3.6)
	if _bei(6.4):
		ton("bumm", Vector3(0, 3, 0), 4.0, 0.8)
		ton("pop", Vector3(0, 3, 0), 6.0, 0.4)
		main.confetti_at(welt(Vector3(0, 7, 0)))
		for i in 8:
			main.chips(welt(P(45 * i, 2.5, 4.0)), Color(0.85, 0.95, 0.88), 20)
		frieda.visible = true
		for i in 2:   # die Schalen fliegen neben das Nest
			var s: Node3D = schalen[i]
			s.visible = true
			var nach := s.position
			var von := Vector3(0, 0.45 + 2.0 * i, 0)
			var tw := s.create_tween()
			tw.tween_method(func(u: float): s.position = von.lerp(nach, u) + Vector3(0, sin(u * PI) * 7.0, 0), 0.0, 1.0, 1.1)
			tw.tween_callback(func(): ton("plumps", nach, 2.0, 0.6))
	if t >= 6.4:
		var gr := 1.0 - exp(-(t - 6.4) * 1.5) * cos((t - 6.4) * 5.0)
		var l := lage()
		l.origin.y += 3.4 * smoothstep(10.8, 12.4, t) * (1.0 - smoothstep(13.4, 14.9, t))
		frieda.transform = Transform3D(l.basis.scaled(Vector3.ONE * maxf(0.12, gr)), l.origin)
	if _bei(8.2):
		ton("sz_wal", Vector3(0, 4, -4), 8.0, 1.2)
		_sagen("Piep! Moment. Nein. MOOOOOAH!", Vector3(0, 7.0, -4.0), 3.0)
	if _bei(10.6):
		main.show_banner("EINE HIMMELSSCHILDKRÖTE!", "Sie heißt Frieda, sie ist gerade geschlüpft, und sie kann fliegen. Steigt auf!")
		main.play_fanfare()
	if _bei(11.6):
		_sagen("Ihr habt mich gewärmt. Jetzt trage ich euch. Fairer Tausch.", Vector3(0, 9.0, -4.0), 5.0)


func target(p: Vector3) -> Array:
	if node == null or schluepf_t >= 0.0 or main._flat(p).distance_to(ort().p) > radius() + 3.0:
		return []
	if geschluepft():
		if flug_t < 0.0 and frei() >= 0 and not gaeste.has(main._my_id()) and fk.schaut(welt(Vector3(0, 2.4, -2.0)), 10.0, 0.7):
			return ["rein", frei()]
		return []
	var i := mini(st("o"), OEFEN - 1)
	if fk.schaut(welt(P(OFEN_W[i], OFEN_R, 0.8)), 4.2, 0.72):
		return ["ofen"]
	return ["ei"] if fk.schaut(welt(Vector3(0, 1.6, 0)), 8.5, 0.8) else []


func fahrt_target() -> Array:
	return ["los"] if flug_t < 0.0 else []


func prompt(t: Array) -> String:
	match t[0]:
		"rein":
			return "[E] Auf Frieda steigen"
		"los":
			return "[E] Losfliegen, wenn alle sitzen"
		"ofen":
			return "Die Öfen sind warm. Nach der nächsten Nacht im Camp ist das Ei größer." if satt() else tr("[E] Ofen %d von %d anheizen (%s Geld)") % [st("o") + 1, OEFEN, main.fmt(preis())]
	return tr("Das Ei ist noch klein und friert. Heizt die Öfen an! Größe %d von %d") % [st("s"), FERTIG]


func use(t: Array) -> void:
	if t[0] in ["rein", "los"] or t[0] == "ofen" and not satt():
		super(t)
	elif t[0] == "ei":
		wackelt = 1.0
		ton("klopf", Vector3(0, 1.5, 0), 0.0, 0.8)
		_sagen(EI_SAGT[clampi(st("s"), 0, EI_SAGT.size() - 1)], Vector3(0, 2.8 * _ei_gr() + 1.6, 0), 5.0)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var hatte = main.prog.get("riesenei")
	var geld: float = main.money
	main.prog["riesenei"] = {"s": FERTIG, "o": OEFEN, "da": 1}
	schluepf_t = -1.0
	flug_t = -1.0
	var f := super()
	main.prog.erase("riesenei")
	if hatte != null:
		main.prog["riesenei"] = hatte
	main.money = geld
	flug_t = -1.0
	return f


func _pruef() -> Array:
	var f := []
	# fliegen: ein Kreis, kein Sprung, am Ende wieder am Nest
	_hin()
	letzter.clear()
	req("los", 0)
	for i in 30:
		_host(0.05)
	if flug_t < 0.0:
		f.append("riesenei fliegt nicht")
	var weit := 0.0
	var tief := 99.0
	for i in int((FLUG - 1.0) * 10.0):
		var alt := sitz(0)
		lauf(0.1)
		weit = maxf(weit, sitz(0).distance_to(alt))
		if flug_t > FLUG * 0.2 and flug_t < FLUG * 0.8:
			tief = minf(tief, sitz(0).y)
	if weit > 2.4 or tief < 20.0:
		f.append("riesenei Flug: %.1f m je Zehntel, %.1f m tief" % [weit, tief])
	for i in 20:
		lauf(0.1)
	if flug_t >= 0.0 or not gaeste.is_empty():
		f.append("riesenei landet nicht")
	main.local_player.ride_t = -1.0
	sp().fahrt_z = 0
	# zehnmal wärmen, dazwischen eine Nacht
	main.prog["riesenei"] = {}
	main.local_player.global_position = welt(P(0, 8.4, 0.3))
	main.money = 0.0
	letzter.clear()
	req("ofen", 0)
	if st("o") != 0:
		f.append("riesenei nimmt Öfen ohne Geld")
	var ganz := 0.0
	for tag_ in FERTIG:
		for i in OEFEN + 1:
			main.money = 1e12
			letzter.clear()
			req("ofen", 0)
			ganz += 1e12 - main.money
		if tag_ < FERTIG - 1:
			if st("o") != OEFEN or geschluepft():
				f.append("riesenei Tag %d: %s" % [tag_, main.prog.riesenei])
			_wachsen()
	if not geschluepft() or st("s") != FERTIG or int(main.prog.riesenei.w.values()[0]) != FERTIG * OEFEN:
		f.append("riesenei schlüpft nicht %s" % main.prog.riesenei)
	for i in int(SCHAU * 10.0) + 5:
		lauf(0.1)
	print("BIBBER-EI kostet zusammen so viel wie %d Stämme" % int(ganz / main.zone_value(main.unlocked_zone) / main.lohn_mult()))
	return f


func posen() -> void:
	var mit := func(d: Dictionary, sek := 0.0):
		main.prog["riesenei"] = d
		schluepf_t = -1.0
		flug_t = -1.0
		_zeigen()
		main.build_all_near(ort().p)
		if sek > 0.0:
			schluepf_t = sek
			getan = {}
			for k in [0.5, 1.5, 2.5, 3.5, 4.5, 5.5, 2.0]:
				getan[k] = true
		await get_tree().create_timer(0.6).timeout
	bild("ei_klein", Vector3(4.0, 0.2, -12.5), Vector3(0, 1.2, 0), 0.0, mit.bind({"s": 2, "o": 3}))
	bild("ei_gross", Vector3(5.0, 0.2, -14.0), Vector3(0, 3.0, 0), 0.1, mit.bind({"s": 9, "o": 4}))
	bild("ei_frieda", Vector3(6.0, 0.2, -14.5), Vector3(0, 2.6, 0), 0.06, mit.bind({"s": 10, "o": 5, "da": 1}))
	bild("ei_flug", Vector3(0, 0.2, -12.0), Vector3(0, 2.0, 0), 0.0, func():
		await mit.call({"s": 10, "o": 5, "da": 1})
		flug_t = 20.0
		alt_ry = (node.global_basis * lage().basis).get_euler().y
		_setz_mich(3, -0.12)
		await get_tree().create_timer(1.2).timeout)
	bild("ei_ende", Vector3(6.0, 0.2, -14.5), Vector3(0, 2.6, 0), 0.06, mit.bind({"s": 10, "o": 5, "da": 1}))
