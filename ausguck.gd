extends Node
## Update 160 Ausguck: in jeder Zone steht neben einem Waldweg ein Felsen mit Treppe und einem Fernrohr. [E] fährt es bis über die
## Wipfel aus. Es zeigt den Mega-Baum und dann, was hier noch versteckt ist: über jedem Geheimnis steht ein goldener Schein.
## Andere Module melden ihre Geheimnisse mit ziel() an, das Fernrohr findet sie dann von selbst.
## Daten: main.prog.wald {"a": {"<Zone>": 1 schon durchgeschaut}, "fern": {"<id>": 1 im Fernrohr gesehen}}

const R := 5.6
const PLATTE := 2.46
const ROHR := Vector3(0, PLATTE, 1.05)
const REICH := 230.0         # so weit sieht man Geheimnisse
const MAX_ZIELE := 4
const AUS_S := 2.0           # so lange fährt das Rohr aus
const ZIEL_S := 3.0
const LOHN := 8.0            # x Holzwert, einmal je Zone

var main: Node
var w: Node
var headless := DisplayServer.get_name() == "headless"
var ziele := {}              # id -> {text, wo: Callable -> Vector3 oder INF, gesehen: Callable(peer)}
var node: Node3D
var node_z := 0
var teile: Array = []        # [Rohr1, Rohr2, Rohr3, Kopf]
var _orte := {}
var takt := 0.0
var schein: Node3D
var maske: ColorRect


## Ein Geheimnis fürs Fernrohr anmelden (jeder Rechner, einmal beim Bauen).
## id: fester Name. text: ganzer Satz, der im Fernrohr steht. wo(): Weltpunkt, oder Vector3.INF, wenn es schon gefunden oder noch zu ist.
## gesehen(peer): läuft auf dem Host, wenn jemand es zum ersten Mal im Fernrohr sieht (darf leer sein).
func ziel(id: String, text: String, wo: Callable, gesehen := Callable()) -> void:
	ziele[id] = {"text": text, "wo": wo, "gesehen": gesehen}


## Wurde dieses Geheimnis schon im Fernrohr gesehen? (Entdecker-Karte)
func war_gesehen(id: String) -> bool:
	return main.prog.get("wald", {}).get("fern", {}).has(id)


func ort(z: int) -> Dictionary:
	if not _orte.has(z):
		var sp: Node = main.draussen.spaet
		var m: Array = sp._meiden(z)
		for k in sp.DINGE:
			if sp.zn(k) == z:
				m.append([sp.ort(k).p, float(sp.DINGE[k][2]) + 2.0])
		for zz in [z, z + 1]:
			if w.tor.ART.has(zz):
				for k in main.TRAILS:
					m.append([w.tor.ort(zz, k).origin, 12.0])
		_orte[z] = sp._suche(z, R, m)
	return _orte[z]


func xf(z: int) -> Transform3D:
	var o := ort(z)
	return Transform3D(Basis(Vector3.UP, float(o.ry)), o.p)


func kreise() -> Array:
	var a := []
	for z in range(1, main.MAX_ZONE + 1):
		var o := ort(z)
		if not o.is_empty():
			a.append([o.p, R + 1.0])
			a.append([(o.weg as Vector3).lerp(o.p, 0.4), 2.4])
	return a


# ---------------------------------------------------------------- Ziele, die es schon gibt

func bauen() -> void:
	var sp: Node = main.draussen.spaet
	for z in sp.DINGE:
		ziel("spaet%d" % z, "Da hinten ist etwas Großes. Geh mal hin!", func(): return sp.ort(z).p if sp.zn(z) <= int(main.unlocked_zone) and not sp.entdeckt(z) else Vector3.INF)
	for z in range(2, main.MAX_ZONE + 1):
		ziel("lichtung%d" % z, "Da hinten liegt eine versteckte Lichtung!", func(): return main.lichtung_pos(z) if z <= int(main.unlocked_zone) and not main.lichtung_found(z) else Vector3.INF)
	for z in w.riesen.LEUTE:
		ziel("riese%d" % z, "Da hinten schläft ein berühmter Riese!", func(): return w.riesen.ort(z) if z <= int(main.unlocked_zone) and not w.riesen.besiegt(z) else Vector3.INF)
	for z in main.funktionen.zonenleute.LEUTE.size():
		if z >= 1:
			ziel("leute%d" % z, "Da hinten wartet jemand auf dich!", func(): return main.funktionen.zonenleute.ort(z).p if z <= int(main.unlocked_zone) and (int(main.funktionen.zonenleute.daten(z)[0]) == 0 or main.funktionen.zonenleute.ruft(z)) else Vector3.INF)


## [[id, Weltpunkt]...] rund um den Ausguck, das Nächste zuerst
func in_sicht(z: int) -> Array:
	var p: Vector3 = ort(z).p
	var a := []
	for id in ziele:
		var q: Vector3 = ziele[id].wo.call()
		if q != Vector3.INF and main._flat(q).distance_to(p) < REICH and main._flat(q).distance_to(p) > 12.0:
			a.append([id, main._flat(q)])
	a.sort_custom(func(x, y): return x[1].distance_to(p) < y[1].distance_to(p))
	return a.slice(0, MAX_ZIELE)


# ---------------------------------------------------------------- Bauen

func _process(delta: float) -> void:
	if headless or not main.in_game or main.local_player == null or not is_instance_valid(main.local_player):
		return
	takt -= delta
	if takt > 0.0:
		return
	takt = 0.7
	var pp: Vector3 = main.local_player.global_position
	if main.film.an:
		return
	var zp: int = main.zone_at(pp)
	var best := 0
	var bd := 200.0 if node else 170.0  # der nächste steht
	for z in [zp, zp + 1, zp - 1]:
		if z >= 1 and z <= int(main.unlocked_zone) and not ort(z).is_empty() and ort(z).p.distance_to(pp) < bd:
			best = z
			bd = ort(z).p.distance_to(pp)
	if best != node_z:
		_weg()
		if best > 0:
			errichten(best)


func _weg() -> void:
	if node:
		node.queue_free()
	node = null
	node_z = 0
	teile = []


func errichten(z: int) -> void:
	_weg()
	node_z = z
	node = Node3D.new()
	node.name = "Ausguck"
	main.add_child(node)
	node.global_transform = xf(z)
	w.teil("Ausguck", node, z)
	w.teil("RohrFuss", node, z, ROHR)
	for t in ["Rohr1", "Rohr2", "Rohr3", "RohrKopf"]:
		teile.append(w.teil(t, node, z, ROHR))
	_ausfahren(0.0)
	var kisten := [[Vector3(4.6, 2.46, 4.6), Vector3(0, 1.23, 0), 0], [Vector3(5.9, 2.0, 2.6), Vector3(0, 1.0, 0), 0], [Vector3(2.6, 2.0, 5.6), Vector3(0, 1.0, 0.2), 0], [Vector3(0.9, 1.7, 0.9), ROHR + Vector3(0, 0.85, 0), 0]]
	kisten.append([Vector3(1.9, 0.3, 4.1), Vector3(0, 1.09, -3.62), -0.72])  # Treppe als Rampe
	for s: float in [-1.0, 1.0]:
		kisten.append([Vector3(0.12, 0.9, 3.4), Vector3(2.42 * s, 2.9, 0.3), 0])
	kisten.append([Vector3(3.6, 0.9, 0.12), Vector3(0, 2.9, 2.2), 0])
	w.fest(node, kisten)


## u 0 = eingeschoben, 1 = über den Wipfeln
func _ausfahren(u: float) -> void:
	var h := _hoehe()
	for i in 3:  # jedes Rohr schiebt sich aus dem davor und wird dabei lang
		var oben := lerpf(1.55 + 0.05 * i, h * (i + 1) / 3.0, u)
		teile[i].position = ROHR + Vector3(0, oben, 0)
		teile[i].scale.y = maxf(0.7, (h / 3.0 + 0.4) * 0.5 * u)
	teile[3].position = ROHR + Vector3(0, lerpf(1.62, h, u), 0)


func _hoehe() -> float:
	return w.wipfel(node_z) + 5.0 - PLATTE


# ---------------------------------------------------------------- Durchschauen

func target(_pos: Vector3) -> Array:
	if node == null or main.film.an or not main.draussen.schaut(node.global_transform * (ROHR + Vector3(0, 1.3, 0)), 2.9, 0.75) or main.local_player.global_position.y < 1.8:
		return []
	return ["c3", self]


func prompt(_t: Array) -> String:
	return "[E] Durchs Fernrohr schauen"


func use(_t: Array) -> void:
	schauen()


func schauen() -> void:
	if node == null or main.film.an:
		return
	var z := node_z
	var x := node.global_transform
	var auge: Vector3 = x * ROHR + Vector3(0, _hoehe() + 9.0, 0)  # über die höchsten Kronen
	var liste := in_sicht(z)
	var mega: Vector3 = main._flat(main.mega_pos())
	var weit := mega.distance_to(main._flat(auge))
	mega.y = auge.y + 0.55 * w.fern_hoehe(weit) * weit  # die Krone ins Bild
	var blicke := [[mega, tr("Dort steht der Mega-Baum. Eines Tages stehst du davor!")]] if not main.won else []
	for e in liste:
		blicke.append([e[1] + Vector3(0, w.wipfel(z) * 0.75, 0), tr(ziele[e[0]].text)])
	if liste.is_empty():
		blicke.append([x * Vector3(60, 20, -60), tr("Hier hast du schon alles gefunden. Gut gemacht!")])
	var dauer := AUS_S + 1.0 + ZIEL_S * blicke.size() + 0.6
	var mach := _schein_bauen(liste, z)
	var weg := func(t: float) -> Array:
		if t < AUS_S + 0.4:
			var u := t / (AUS_S + 0.4)
			return [x * Vector3(-5.5, 3.6 + u * 1.5, -8.0), x * (ROHR + Vector3(0, lerpf(1.0, minf(_hoehe(), 11.0), smoothstep(0.1, 0.9, u)), 0))]
		var i := clampf((t - AUS_S - 0.4) / ZIEL_S, 0.0, blicke.size() - 0.001)
		var a: Vector3 = blicke[int(i)][0]
		var b: Vector3 = blicke[mini(int(i) + 1, blicke.size() - 1)][0]
		var da := (a - auge).normalized().slerp((b - auge).normalized(), smoothstep(0.78, 1.0, fmod(i, 1.0)))
		return [auge, auge + da.rotated(Vector3.UP, sin(t * 0.9) * 0.012) * 50.0]
	var stand := {"i": -1}
	var tick := func(t: float) -> void:
		if node == null:
			return
		_ausfahren(smoothstep(0.1, AUS_S, t))
		var drin := t >= AUS_S + 0.4
		if drin and stand.i < 0:
			main.film.kam.fov = 26.0
			_maske()
			node.visible = false
		if drin:
			var i := mini(int((t - AUS_S - 0.4) / ZIEL_S + 0.12), blicke.size() - 1)  # der Satz kommt mitten im Schwenk
			if i != stand.i:
				stand.i = i
				main.film.sagen(blicke[i][1])
				main.play_sfx("funkeln" if i > 0 and not liste.is_empty() else "creak", null, -6.0)
	main.film.szene(dauer, weg, "", "", 99.0, tick, func():
		main.film.kam.fov = 52.0
		if mach:
			mach.queue_free()
		maske = null
		if node:
			node.visible = true
			_ausfahren(0.0)
		main.play_sfx("holzblock", null, -10.0, 1.2)
		req_gesehen.rpc_id(1, z))
	main.play_sfx("creak", null, 0.0, 0.8)


## Runder schwarzer Rand wie in einem Fernrohr
func _maske() -> void:
	maske = ColorRect.new()
	maske.set_anchors_preset(Control.PRESET_FULL_RECT)
	maske.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	sm.shader = Shader.new()
	sm.shader.code = "shader_type canvas_item;
void fragment() {
	vec2 g = 1.0 / vec2(dFdx(UV.x), dFdy(UV.y));
	float d = length((UV - 0.5) * g / g.y);
	COLOR = vec4(vec3(0.03, 0.02, 0.015) + 0.35 * vec3(0.9, 0.6, 0.25) * smoothstep(0.012, 0.0, abs(d - 0.43)), smoothstep(0.405, 0.42, d));
}"
	maske.material = sm
	main.film.schicht.add_child(maske)
	main.film.schicht.move_child(maske, 0)


## Goldener Schein über den Geheimnissen, nur solange man durchschaut
func _schein_bauen(liste: Array, z: int) -> Node3D:
	if liste.is_empty():
		return null
	var n := Node3D.new()
	main.add_child(n)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.disable_fog = true
	m.albedo_color = Color(1.0, 0.75, 0.25, 0.4)
	var h: float = w.wipfel(z) + 26.0
	for e in liste:
		for r: float in [0.7, 1.7]:
			var mi := MeshInstance3D.new()
			mi.mesh = main._cyl(r * 1.6, r, h, 10)
			mi.material_override = m
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.add_child(mi)
			mi.global_position = e[1] + Vector3(0, h * 0.5, 0)
	return n


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_gesehen(z: int) -> void:
	var s: int = main._sender()
	var p = main._player(s)
	if not multiplayer.is_server() or p == null or z < 1 or z > int(main.unlocked_zone) or ort(z).is_empty() or main._flat(p.global_position).distance_to(ort(z).p) > R + 3.0:
		return
	merken(s, z)


func merken(s: int, z: int) -> void:
	var d: Dictionary = main.prog.get("wald", {})
	var neu := false
	var a: Dictionary = d.get("a", {})
	var fern: Dictionary = d.get("fern", {})
	for e in in_sicht(z):
		if not fern.has(e[0]):
			fern[e[0]] = 1
			neu = true
			var g: Callable = ziele[e[0]].gesehen
			if g.is_valid():
				g.call(s)
	if not a.has(str(z)):
		a[str(z)] = 1
		neu = true
		var m: float = LOHN * main.zone_value(int(main.unlocked_zone)) * main.lohn_mult()
		main.money += m
		main._send_team(0, "%s hat vom Ausguck in Zone %d geschaut. +%s Geld" % [main._pname(s), z, main.fmt(m)])
	if neu:
		d["a"] = a
		d["fern"] = fern
		main.prog["wald"] = d
		main.sync_prog.rpc(main.prog)
