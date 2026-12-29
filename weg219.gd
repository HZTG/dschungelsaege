extends "res://fern216.gd"
## Runde 219: neue Auftritte an den längsten leeren Stellen am Weg. Grundlage für
##   Zone 1 fern_reise, Zone 2 fern_zoll, Zone 3 fern_fahrschule, Zone 4 fern_mucki, Zone 5 fern_rutsche, Zone 6 fern_stuehle,
##   Zone 7 fern_kahn, Zone 8 fern_duft, Zone 9 fern_klavier, Zone 10 fern_freibad, Zone 11 fern_schwinger, Zone 12 fern_gipfel
## Alles wie bei fern216.gd (Platz vom Host, Stand in prog.fern, gebaut wird nur in der Nähe). Neu: der Platz liegt möglichst weit weg von allem anderen,
## die Tiere laufen auf dem Weg (pfad), und alle spielen denselben Auftritt mit eigener Uhr (los -> akt, at).
## Modelle: modelle219.gd (im Code gebaut, keine Datei), Tiere aus tierhof.glb, tiere216.glb und affe.glb.

const M := preload("res://modelle219.gd")
const TIER := preload("res://tierfigur.gd")
const FIGU := preload("res://figuren.gd")
const PFAD := 14               # so viele Meter Weg nach jeder Seite
const KLEIN := ["otter", "tukan", "guertel"]
## Höhe der Sprechblase bei Größe 1, und wo der Hut auf dem Kopf sitzt
const HOCH := {"otter": 1.25, "tukan": 1.35, "guertel": 0.95, "kapi": 1.75, "strauss": 2.6, "troedel": 1.3, "pingu": 1.4, "schnabi": 1.05, "kueken": 1.9, "affe": 2.1}
const HUT := {"otter": Vector3(0, 0.24, 0), "tukan": Vector3(0, 0.27, 0), "guertel": Vector3(0, 0.13, -0.06), "kapi": Vector3(0, 0.3, -0.1), "strauss": Vector3(0, 0.62, -0.1), "troedel": Vector3(0, 0.24, -0.16),
	"pingu": Vector3(0, 0.37, 0), "schnabi": Vector3(0, 0.24, -0.05), "kueken": Vector3(0, 0.44, 0), "affe": Vector3(0, 0.38, 0)}

var tiere: Array = []         # alle Figuren hier: {art, n, kopf, gr, was, zu, ...}
var akt := ""                 # der laufende Auftritt, "" = keiner
var dat := []
var at := 0.0                 # Sekunden seit Beginn
var getan := {}
var ruhe := 0.0               # Host: so lange ist gerade besetzt
var weg_p: PackedVector3Array = []
var foto_t := -1.0            # nur für Kontrollbilder: die Uhr steht


func _auftritt(a: String, zone: int, r: float, nm: String, satz: String) -> void:
	_neu(a, zone, r, nm, satz, a)


# ---------------------------------------------------------------- Platz

## Host: erst sind alle anderen Orte dieser Zone dran, die brauchen ihren Platz nötiger. Höchstens so lange:
const WARTET := 8000
var wart_ab := 0

func _finden() -> bool:
	if multiplayer.is_server() and not main.prog.get("fk_platz", {}).has(str(node.name)):
		if not headless and Engine.get_process_frames() % 90 != wild * 7:   # nur einer je Bild sucht, sonst hakt es am Handy
			return false
		if wart_ab == 0:
			wart_ab = Time.get_ticks_msec()
		for m in fk.module:
			if Time.get_ticks_msec() - wart_ab < WARTET and m.get("wild") == wild and not m.has_method("_auftritt") and m.has_method("_finden") and m.node and m.offen() and int(m.such_ab) == 0 and not main.prog.get("fk_platz", {}).has(str(m.node.name)):
				return false
	return super()


## Auch zwischen Platz und Weg stehen keine Bäume, sonst sieht man vom Weg aus nichts
func ort_da() -> bool:
	var vor := gerodet
	var da := super()
	if gerodet != vor:
		fk._roden(node, AABB(Vector3(-3.2, 0, -radius - 2.8), Vector3(6.4, 2.6, 2.8)))
	return da


## In der engen Zone 2 reichen 8 m zu den Nachbarn (plus eigener Umkreis)
func _meide(z: int) -> Array:
	return super(z).map(func(e): return [e[0], minf(float(e[1]), 8.0) if float(e[1]) == 14.0 else e[1]])


## Nicht der erste freie Platz, sondern der einsamste
func suche(z: int, r: float) -> Dictionary:
	var meiden := _meide(z)
	for m in fk.module:            # wer später kommt (Fest-Wiese am Wochenende ...), soll auch noch Platz finden
		if m.get("wild") == z and not m.has_method("_auftritt") and m.has_method("suche") and m.node and not main.prog.get("fk_platz", {}).has(str(m.node.name)):
			var o: Dictionary = m.suche(z, m.radius)
			if not o.is_empty():
				meiden.append([o.p, float(m.radius)])
	var d: Node = main.draussen
	var andere := meiden.map(func(m): return m[0])
	for i in d.ecken.plaetze().size():
		if absi(int(d.ecken.ort(i).z) - z) <= 1:
			andere.append(d.ecken.ort(i).p)
	for k in d.spaet.DINGE:
		if absi(d.spaet.zn(k) - z) <= 1:
			andere.append(d.spaet.ort(k).p)
	andere.append(d.wald.ausguck.xf(z).origin)
	var best := {}
	for reihe in [0.0, 3.0, 6.0]:
		if not best.is_empty():
			break
		for k in main.TRAILS:
			for f in [0.5, 0.46, 0.54, 0.42, 0.58, 0.38, 0.62, 0.34, 0.66, 0.3, 0.7, 0.26, 0.74, 0.22, 0.78]:
				var q: float = lerpf(main.ZR[z - 1], main.ZR[z], f)
				var e: float = main._eucl_c(main._at_q(main.trail_angle(k, q), q))
				var weg := _weg_punkt(k, e)
				var quer := (_weg_punkt(k, e + 1.0) - weg).normalized().rotated(Vector3.UP, -PI / 2.0)
				for seite in [1.0, -1.0]:
					var p: Vector3 = weg + quer * seite * (r + 3.4 + reihe)
					var luft := 160.0
					for o in andere:
						if o != Vector3.INF:
							luft = minf(luft, main._flat(p).distance_to(main._flat(o)))
					if not best.is_empty() and luft <= float(best.wert) or not _platz_frei(p, r, z, meiden):
						continue
					var n: int = main._trees_near(p, r + 2.0).size()
					if best.is_empty() or luft - n * 7.0 > float(best.wert):
						best = {"p": p, "ry": atan2(quer.x * seite, quer.z * seite), "baeume": n, "wert": luft - n * 7.0}
	return best if not best.is_empty() else super(z, r)


## Mitte vom Weg k, e Meter Luftlinie vom Lagerfeuer
func _weg_punkt(k: int, e: float) -> Vector3:
	var a: float = main.trail_angle(k, e)
	return main.CENTER * Vector3(1, 0, 1) + Vector3(cos(a), 0, sin(a)) * e


func _pfad_bauen() -> void:
	var hier: Vector3 = main._flat(node.position)
	var e0: float = main._eucl_c(hier)
	var best := Vector2(0, e0)
	for k in main.TRAILS:
		for i in range(-10, 11):
			if _weg_punkt(k, e0 + i).distance_to(hier) < _weg_punkt(int(best.x), best.y).distance_to(hier):
				best = Vector2(k, e0 + i)
	var l: Array = []
	for i in range(-PFAD, PFAD + 1):
		l.append((node.global_transform.affine_inverse() * _weg_punkt(int(best.x), best.y + i)) * Vector3(1, 0, 1))
	if l[-1].x < l[0].x:
		l.reverse()
	weg_p = PackedVector3Array(l)


## Punkt auf der Wegmitte, x Meter rechts (von vorn gesehen links) vom Ort. Eigene Lage, y = 0
func pfad(x_: float) -> Vector3:
	var i := clampf(x_ + PFAD, 0.0, weg_p.size() - 1.001)
	return weg_p[int(i)].lerp(weg_p[int(i) + 1], fposmod(i, 1.0))


## Die Uhr, die bei allen gleich geht
func takt(lang: float) -> float:
	return fposmod(jetzt(), lang)


func jetzt() -> float:
	return foto_t if foto_t >= 0.0 else main.zeit()


## Host: der Auftritt reicht den Weg entlang, nicht nur bis an den Rand vom Platz
func spieler_nah(peer: int, r: float) -> bool:
	return super(peer, r + PFAD)


# ---------------------------------------------------------------- Figuren

func mod(nm: String, pos := Vector3.ZERO, eltern: Node3D = null, gr := 1.0, ry := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = M.netz(nm)
	mi.material_override = main.zonen.blick_stoff
	mi.position = pos
	mi.rotation.y = ry
	mi.scale = Vector3.ONE * gr
	var gross := mi.mesh.get_aabb().size.length() * gr
	mi.visibility_range_end = 90.0 if gross > 1.6 else 40.0
	if gross < 2.2:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(eltern if eltern else drin).add_child(mi)
	return mi


func tier(art_: String, pos := Vector3.ZERO, ry := 0.0, gr := 1.0, hut := "") -> Dictionary:
	var f := {}
	if art_ in KLEIN:
		f = fk.wildtiere.figur(art_, drin, pos, ry, gr)
	elif art_ == "affe":
		f = FIGU.bauen(main, drin, "affe", pos, ry)
		f.n.scale = Vector3.ONE * gr
	else:
		var n: Node3D = TIER.neu(main, art_, drin)
		n.position = pos
		n.rotation.y = ry
		n.scale = Vector3.ONE * gr
		f = {"art": art_, "n": n, "kopf": n.kopf, "k": n.koerper}
	f.merge({"gr": gr, "tun": "", "zu": ry, "alt": pos, "v": 0.0, "ph": randf() * 6.0, "arm": Vector2.INF}, true)
	if hut != "":
		mod(hut, HUT[art_], f.kopf)
	_sparen(f.n)
	tiere.append(f)
	return f


## Handy: nur das größte Teil einer Figur wirft Schatten, und ab SPAR Metern sieht man sie nicht mehr
const SPAR := 50.0

static var _eins_da := {}

## Ein Tier hat bis zu 29 Farb-Flächen, jede ist ein Zeichen-Aufruf. Hier werden alle matten Flächen eines Teils zu einer, die Farbe steckt dann in den Ecken.
## Augen und Mund (eigener Shader), Metall und Leuchtendes bleiben, wie sie sind.
static func _eins(m: ArrayMesh) -> ArrayMesh:
	if _eins_da.has(m):
		return _eins_da[m]
	var v := PackedVector3Array()
	var nn := PackedVector3Array()
	var c := PackedColorArray()
	var ix := PackedInt32Array()
	var rest := []
	var stoff: StandardMaterial3D
	var am := 0
	for i in m.get_surface_count():
		var sm := m.surface_get_material(i) as StandardMaterial3D
		var a := m.surface_get_arrays(i)
		if sm == null or sm.emission_enabled or sm.metallic > 0.5 or sm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or m.surface_get_primitive_type(i) != Mesh.PRIMITIVE_TRIANGLES or a[Mesh.ARRAY_NORMAL] == null:
			rest.append([a, m.surface_get_material(i)])
			continue
		var ab := v.size()
		var vv: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		v.append_array(vv)
		nn.append_array(a[Mesh.ARRAY_NORMAL])
		var cc = a[Mesh.ARRAY_COLOR] if sm.vertex_color_use_as_albedo else null
		for k in vv.size():
			var f: Color = Color.WHITE if cc == null else cc[k] if sm.vertex_color_is_srgb else cc[k].linear_to_srgb()
			c.append(Color(f.r * sm.albedo_color.r, f.g * sm.albedo_color.g, f.b * sm.albedo_color.b))
		if a[Mesh.ARRAY_INDEX] == null:
			ix.append_array(range(ab, v.size()))
		else:
			for k in a[Mesh.ARRAY_INDEX]:
				ix.append(k + ab)
		if vv.size() > am:
			am = vv.size()
			stoff = sm
	var neu_ := m
	if m.get_surface_count() - rest.size() > 1:
		neu_ = ArrayMesh.new()
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = nn
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_INDEX] = ix
		neu_.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		var s: StandardMaterial3D = stoff.duplicate()
		s.albedo_color = Color.WHITE
		s.vertex_color_use_as_albedo = true
		s.vertex_color_is_srgb = true
		neu_.surface_set_material(0, s)
		for r in rest:
			neu_.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, r[0])
			neu_.surface_set_material(neu_.get_surface_count() - 1, r[1])
	_eins_da[m] = neu_
	return neu_


func _sparen(n: Node3D) -> void:
	var teile := n.find_children("*", "MeshInstance3D", true, false)
	var am := 0.0
	var dick: MeshInstance3D
	for mi in teile:
		if mi.material_override == null and mi.mesh is ArrayMesh:
			mi.mesh = _eins(mi.mesh)
		mi.visibility_range_end = SPAR
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var v: float = mi.mesh.get_aabb().get_volume() if mi.mesh else 0.0
		if v > am:
			am = v
			dick = mi
	if dick:
		dick.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## Jedes Bild: läuft die Figur, gehen die Beine und sie schaut nach vorn, sonst dreht sie sich nach f.zu
func _leben(f: Dictionary, delta: float) -> void:
	var n: Node3D = f.n
	if not n.visible:
		return
	var v: Vector3 = (n.position - f.alt) / maxf(delta, 0.001)
	f.alt = n.position
	v.y = 0.0
	f.v = lerpf(f.v, v.length() if v.length() < 14.0 else 0.0, minf(1.0, delta * 10.0))
	if not f.get("starr", false):
		n.rotation.y = lerp_angle(n.rotation.y, atan2(-v.x, -v.z) if v.length() > 0.25 and v.length() < 14.0 and not f.get("quer", false) else float(f.zu), minf(1.0, delta * 9.0))
	var tempo: float = f.v / f.gr
	if f.art in KLEIN:
		fk.wildtiere.bewegen(f, delta, tempo, f.tun)
	elif f.art == "affe":
		f.ph += delta * (3.0 + tempo * 5.0)
		var t: float = f.ph
		FIGU.schritt([f.bein_l, f.bein_r], t, minf(0.7, tempo * 0.4))
		var auf := Vector2(0.15 + 0.4 * sin(t) * minf(1.0, tempo), 0.15 - 0.4 * sin(t) * minf(1.0, tempo))
		if f.tun == "jubel":
			auf = Vector2(2.7 + 0.3 * sin(uhr * 15.0), 2.7 - 0.3 * sin(uhr * 15.0))
			f.k.position.y = absf(sin(uhr * 8.0)) * 0.25
		else:
			f.k.position.y = absf(sin(t)) * 0.05 * minf(1.0, tempo)
		if f.tun == "redet":
			auf.x = 0.8 + 0.4 * sin(uhr * 8.0)
		if f.arm != Vector2.INF:
			auf = f.arm
		f.arm_l.rotation.x = lerpf(f.arm_l.rotation.x, auf.x, minf(1.0, delta * 12.0))
		f.arm_r.rotation.x = lerpf(f.arm_r.rotation.x, auf.y, minf(1.0, delta * 12.0))
		f.kopf.rotation = f.kopf.rotation.lerp(Vector3(0.1 * sin(uhr * 9.0) if f.tun == "redet" else 0.0, 0.3 * sin(uhr * 0.7 + f.n.get_index()), 0.05 * sin(uhr * 1.1)), minf(1.0, delta * 6.0))
	else:
		n.bewegen(delta, tempo, {"jubel": "freude", "redet": "", "kugel": "panzer"}.get(f.tun, f.tun))
		if f.tun == "redet":
			f.kopf.rotation.x += 0.1 * sin(uhr * 11.0)


## Hinlaufen, true = da. y bleibt, wie es ist
func geh(f: Dictionary, wohin: Vector3, tempo: float, delta: float) -> bool:
	var p: Vector3 = f.n.position
	f.n.position = Vector3(move_toward(p.x, wohin.x, delta * tempo * absf(p.x - wohin.x) / maxf(0.001, Vector2(p.x - wohin.x, p.z - wohin.z).length())), p.y,
		move_toward(p.z, wohin.z, delta * tempo * absf(p.z - wohin.z) / maxf(0.001, Vector2(p.x - wohin.x, p.z - wohin.z).length())))
	return Vector2(p.x - wohin.x, p.z - wohin.z).length() < 0.05


func guck(f: Dictionary, p: Vector3) -> void:
	var v: Vector3 = p - f.n.position
	f.zu = atan2(-v.x, -v.z)


func sag(f: Dictionary, text: String, sek := 3.2, stimme := "br_tier", hoch := 1.0) -> void:
	sagen(text, f.n.position + Vector3(0, HOCH[f.art] * f.gr + 0.45, 0), sek)
	ton(stimme, f.n.position, -2.0, hoch)
	f.tun = "redet"
	spaeter(minf(sek, 0.6 + text.length() * 0.05), func():
		if f.tun == "redet":
			f.tun = "")


# ---------------------------------------------------------------- Auftritt

## Host: alle spielen "was", sek lang ist besetzt
func los(was: String, d := [], sek := 0.0) -> void:
	ruhe = maxf(ruhe, sek)
	melde(was, d)


func fx(was: String, d: Array) -> void:
	akt = was
	dat = d
	at = 0.0
	getan = {}
	beginn()


## Kinder: ein Auftritt fängt an
func beginn() -> void:
	pass


## Kinder: jedes Bild
func lauf(_delta: float) -> void:
	pass


## Einmal je Auftritt, sobald die Zeit erreicht ist
func beim(t: float) -> bool:
	if at < t or getan.has(t):
		return false
	getan[t] = true
	return true


func host(delta: float) -> void:
	ruhe = maxf(0.0, ruhe - delta)


func bild(delta: float) -> void:
	at += delta
	lauf(delta)
	var lp = main.local_player
	if main._flat(lp.global_position).distance_to(node.position) < 60.0 or headless:
		for f in tiere:
			_leben(f, delta)


func aufbau() -> void:
	tiere = []
	akt = ""
	_pfad_bauen()
	stellen()


## Kinder: hinstellen
func stellen() -> void:
	pass


## Name des Spielers mit der Nummer s
func wie(s: int) -> String:
	return main._pname(s)


## Der eigene Spieler ist gemeint
func ich(s: int) -> bool:
	return s == main._my_id()


## Lokale Lage des Spielers s, INF = nicht da
func wo_ist(s: int) -> Vector3:
	var p = main._player(s)
	return node.global_transform.affine_inverse() * p.global_position if p else Vector3.INF


## Spieler s macht sek Sekunden eine Haltung: f(p, t)
func haltung(s: int, sek: float, f: Callable) -> void:
	fk.wildtiere.pose_an(s, sek, f)


## Prüfen: einen Auftritt ganz durchspielen
func durch(was: String, d: Array, sek := 14.0) -> void:
	fx(was, d)
	for i in int(sek * 10.0):
		bild(0.1)


## Bild: Auftritt starten und sek warten
func foto(was: String, d: Array, sek: float) -> Callable:
	return func():
		fx(was, d)
		await get_tree().create_timer(sek).timeout


## Bild vom Weg aus: von und nach in Metern auf dem Weg (der steht erst fest, wenn der Ort steht)
func vom_weg(nm: String, von: float, nach: float, hoch: float, vorher := Callable()) -> Array:
	var b := [nm, Vector3(0, 0, -radius - 2.0), Vector3.ZERO, 0.45, Callable(), 0.0]
	b[4] = func():
		b[1] = pfad(von) + Vector3(0, 0, -0.9)
		b[2] = pfad(nach) + Vector3(0, hoch, 0.5)
		main._pose(wo(b[1]), wo(b[2]), 0.0)
		if vorher.is_valid():
			await vorher.call()
	return b


## Dazu bei jedem Bild: Zeichen-Aufrufe mit und ohne den Auftritt (WEGZAHL)
func posen() -> void:
	var ab: int = main.shot_posen.size()
	super()
	for i in range(ab, main.shot_posen.size()):
		var cb: Callable = main.shot_posen[i][1]
		var nm: String = main.shot_posen[i][0]
		main.shot_posen[i][1] = func():
			await cb.call()
			var n := []
			for an in [true, false, true]:
				if drin:
					drin.visible = an
				for k in 4:
					await get_tree().process_frame
				n.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
			print("WEGZAHL %s mit %d, ohne %d" % [nm, n[0], n[1]])
