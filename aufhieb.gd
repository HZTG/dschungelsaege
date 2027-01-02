extends "res://wald216.gd"
## Update 222 "Schatz aufschlagen": Schatzkisten, Puzzle-Truhen, die Nebel-Truhe und Geschenke gehen mit der Axt auf. Jeder Hieb macht Risse, beim
## vorletzten springt das Schloss ab, beim letzten fliegt der Deckel weg und die Beute hüpft heraus. [E] geht weiter wie vorher, danach läuft dieselbe Szene.
## Wer etwas hinstellt, sagt es in orte(). Der Host zählt die Hiebe, was darin ist, geben die alten Stellen (_auf). Modelle: art/truhen222.py
## Schlüssel: "k0" Schatzkarte, "s0" Schatz am Höhlenbild, "p2" Puzzle-Truhe, "n0" Nebel-Truhe, "g7" Päckchen vor der Hütte, "b1" Geschenke-Baum

const G22 := "res://models/truhen222.glb"
const HIEBE := 4
const REICH := 7.0            # Host: so nah muss man stehen
const SICHT := 70.0
const PAUSE_MS := 180         # die Kettensäge soll nicht alles auf einmal schaffen
const LIEGT := 12.0           # so lange liegt eine leere Schatzkiste noch da
## Art -> [Schild, Kasten, Breite, Höhe, Deckelhöhe, Tiefe, Holzfarbe]
const ARTEN := {
	"k": ["Schatzkiste", "Schatz", 1.16, 0.54, 0.34, 0.8, Color(0.66, 0.42, 0.24)],
	"s": ["Schatzkiste", "Schatz", 1.16, 0.54, 0.34, 0.8, Color(0.66, 0.42, 0.24)],
	"p": ["Puzzletruhe", "Puzzle", 1.2, 0.64, 0.24, 0.8, Color(0.76, 0.54, 0.32)],
	"n": ["Nebeltruhe", "Nebel", 1.4, 0.72, 0.36, 0.92, Color(0.4, 0.33, 0.5)],
	"g": ["Päckchen", "", 0.62, 0.42, 0.12, 0.62, Color(1, 0.4, 0.5)],
	"b": ["Geschenk", "", 0.62, 0.42, 0.12, 0.62, Color(1, 0.4, 0.5)]}

var da := {}                  # Schlüssel -> {n: Knoten, teile: {U, D, S}, haut: [Stoffe], koerper, offen}
var stand_h := {}             # Host: Schlüssel -> Hiebe
var hieb_ms := {}             # Host: Spieler -> ms
var takt := 0.0
var ruht := {}                # Schlüssel -> uhr: gerade aufgegangen, bis der neue Stand da ist, nichts abräumen und nichts neu hinstellen


# ---------------------------------------------------------------- Wo steht etwas?

## Schlüssel -> [Ort, Drehung, schon offen]
func orte() -> Dictionary:
	var o := {}
	var sk: Node = fk.schatzkarte
	for k in sk.PLAETZE:
		if sk.kiste_da(k):
			o["k%d" % k] = [sk.ort_k(k) + Vector3(0, 0.05, 0), sk.kiste_dreh(k), false]
	var ge: Node = main.geschichten
	for k in ge.BILD_ZONES.size():
		if ge.kiste_da(k):
			o["s%d" % k] = [ge.schatz_pos(k), deg_to_rad(int(stand("graben").get("s%d" % k, 1)) - 1), false]
	for z in main.werkstatt.PUZ_ZONES:
		o["p%d" % z] = [main.werkstatt.puz_pos(z), main.werkstatt.puz_rot(z), z in main.prog.get("puzzle", [])]
	if main.waechter.exp_ende > 0.0:
		o["n0"] = [main.waechter.EXP_POS, 0.0, main.waechter.truhe_los]
	for p in fk.pakete.st():
		var i: int = main.haus.index_von(str(p.fuer))
		if p.da and i >= 0:
			o["g%d" % int(p.id)] = [main.haus._welt(i, fk.pakete.VOR_HAUS), 0.0, false]
	for k in main.freunde.pakete_n():
		o["b%d" % k] = [main.freunde.paket_ort(k), 0.0, false]
	return o


## Darf wer hier hauen? "" = ja, sonst der Satz unter dem Fadenkreuz
func grund(key: String, wer: String) -> String:
	var i := key.substr(1).to_int()
	match key[0]:
		"p":
			return "Puzzletruhe (schon geöffnet)" if i in main.prog.get("puzzle", []) else ""
		"n":
			return "" if main.waechter.truhe_auf and not main.waechter.truhe_los else "Erst den Nebelriesen fällen"
		"g":
			for p in fk.pakete.st():
				if int(p.id) == i:
					return "" if str(p.fuer) == wer else main.tr("Das Päckchen ist für %s.") % p.fuer
			return "Leer"
		"b":
			return "" if main.freunde.hat_was(wer) else "Dein Geschenk von heute hast du schon."
	return ""


func schild(key: String) -> String:
	var g := grund(key, main._pname(main._my_id()))
	return ARTEN[key[0]][0] if g == "" else g


# ---------------------------------------------------------------- Hieb

## Eigener Spieler hat die Kiste getroffen (player._local_chop)
func hau(key: String, wo: Vector3) -> void:
	if not da.has(key) or grund(key, main._pname(main._my_id())) != "":
		main.play_sfx("holzblock", wo, -4.0, 0.7)
		return
	main.hit_fx(wo, false, 1.0, ARTEN[key[0]][6])
	req_hieb.rpc_id(1, key, da[key].n.to_local(wo))


@rpc("any_peer", "call_local", "reliable")
func req_hieb(key: String, wo: Vector3) -> void:
	var s: int = main._sender()
	var p = main._player(s)
	if not multiplayer.is_server() or p == null or not wo.is_finite() or key.length() > 12 or Time.get_ticks_msec() - int(hieb_ms.get(s, -9999)) < PAUSE_MS:
		return
	var o: Array = orte().get(key, [])
	if o.is_empty() or o[2] or main._flat(p.global_position).distance_to(main._flat(o[0])) > REICH or grund(key, main._pname(s)) != "":
		return
	hieb_ms[s] = Time.get_ticks_msec()
	stand_h[key] = int(stand_h.get(key, 0)) + 1
	hieb_fx.rpc(key, int(stand_h[key]), wo.clampf(-1.2, 1.2))
	if int(stand_h[key]) >= HIEBE:
		stand_h.erase(key)
		_auf(key, s)


## Host: aufgeschlagen. Belohnung und Meldung kommen von dort, wo auch [E] hinführt; die rufen dann auf() für die Szene
func _auf(key: String, s: int) -> void:
	var i := key.substr(1).to_int()
	match key[0]:
		"k":
			fk.schatzkarte.oeffnen(i, s)
		"s":
			main.geschichten.schatz_heben(i, s)
		"p":
			main.werkstatt.geknackt(i, s)
		"n":
			main.waechter.truhe_oeffnen(s)
		"g":
			fk.pakete.auspacken(i, s)
		"b":
			main.freunde.auspacken(s, i)


## Host: die Kiste geht vor allen auf. beute = [[Sache, Zahl]], "taler" = Geld
func auf(key: String, beute: Array, s: int) -> void:
	stand_h.erase(key)
	bruch.rpc(key, beute, s)


@rpc("authority", "call_local", "reliable")
func hieb_fx(key: String, n: int, wo: Vector3) -> void:
	if headless or not da.has(key):
		return
	var d: Dictionary = da[key]
	var a: Array = ARTEN[key[0]]
	var o: Vector3 = d.n.global_position + Vector3(0, a[3], 0)
	_riss(d, n, wo)
	var holz: bool = a[1] != ""
	main.play_sfx("holzblock" if holz else "papier", o, 1.0, 0.75 + 0.07 * n)
	main.play_sfx("knack" if holz else "klopf", o, -3.0 + n, 1.25 - 0.1 * n)
	main.chips(d.n.to_global(wo), a[6], 6 + 3 * n)
	_ruck(d.n, 0.05 + 0.025 * n)
	var sc: Node3D = d.teile.get("S")
	if sc == null:
		return
	if n < HIEBE - 1:  # das Schloss schlackert
		var tw := sc.create_tween()
		tw.tween_property(sc, "rotation:z", 0.35 * n, 0.06)
		tw.tween_property(sc, "rotation:z", 0.12 * n, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	elif n == HIEBE - 1:  # es springt ab, der Deckel steht einen Spalt offen, Licht fällt heraus
		_schloss_ab(d, a)
		var de: Node3D = d.teile.D
		var tw := de.create_tween()
		tw.tween_property(de, "rotation:x", 0.3, 0.08)
		tw.tween_property(de, "rotation:x", 0.14, 0.4).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(de, "position:y", a[3] + 0.07, 0.3)
		_schein(d, a)


## Der Deckel fliegt weg, die Beute springt heraus
@rpc("authority", "call_local", "reliable")
func bruch(key: String, beute: Array, s: int) -> void:
	if headless or not da.has(key):
		return
	var d: Dictionary = da[key]
	if d.offen:
		return
	d.offen = true
	ruht[key] = uhr + 3.0
	var a: Array = ARTEN[key[0]]
	var n: Node3D = d.n
	if key[0] in ["g", "b"]:
		n = _paket_uebernehmen(key, d)
	d.koerper.queue_free()
	var holz: bool = a[1] != ""
	var o := n.global_position + Vector3(0, a[3], 0)
	if d.teile.get("S"):
		_schloss_ab(d, a)
	_riss(d, HIEBE, Vector3(0, a[3] * 0.6, -a[5] * 0.5))
	_ruck(n, 0.2)
	main.play_sfx("bumm" if holz else "pop", o, 2.0 if holz else 0.0, 1.25)
	main.play_sfx("kiste" if holz else "papier", o, 2.0)
	main.play_sfx("fanfare" if holz else "klingel", o, -3.0, 1.15)
	main.chips(o, a[6], 12 if main.mobile else 26)
	main.chips(o + Vector3(0, 0.3, 0), Color(1, 0.84, 0.3), 20)
	main._shake_near(o, 0.16 if holz else 0.06, 8.0)
	# zu dem hin, der sie aufmacht, da ist sicher Platz
	var p = main._player(s)
	var zu: Vector3 = main._flat(p.global_position if p else o + n.basis * Vector3.FORWARD) - main._flat(o)
	zu = zu.normalized() if zu.length() > 0.1 else Vector3.FORWARD
	var de: Node3D = d.teile.D
	var ort := de.global_position
	de.reparent(main)
	var weg := zu.rotated(Vector3.UP, PI * 0.62) * (1.7 if holz else 1.2)  # schräg nach hinten, nicht ins Gesicht
	_flug(de, ort, main._flat(ort) + weg + Vector3(0, a[4] + 0.02 if holz else 0.06, 0), 1.9, 0.75, Vector3(TAU * 1.5, 0.7, 0), 6.0)
	if holz:
		_schein(d, a)
		for i in 3 if main.mobile else 6:
			var w := TAU * i / 6.0 + 0.4
			var b := _ding("StueckBrett", GW, o, randf_range(0.45, 0.7))
			_flug(b, o, main._flat(o) + Vector3(cos(w), 0, sin(w)) * randf_range(1.0, 1.9) + Vector3(0, 0.04, 0), randf_range(0.6, 1.3), randf_range(0.5, 0.75), Vector3(randf_range(4, 9), randf_range(-4, 4), PI), 3.0)
		if n.is_inside_tree() and not key[0] in ["p", "n"]:
			da.erase(key)
			fort(n, LIEGT)
	_beute(o, beute, zu)


## Beute hüpft im Bogen heraus, bleibt kurz liegen und fliegt dann in den Rucksack wie jeder andere Fund
func _beute(o: Vector3, beute: Array, zu: Vector3) -> void:
	var was := []
	for b in beute:
		for i in mini(int(b[1]), 9 if b[0] == "taler" else 4):
			was.append(str(b[0]))
	for i in was.size():
		var m: MeshInstance3D
		if was[i] == "taler":
			m = _ding("Taler", G22, o, 1.5)
		elif main.ITEMS.has(was[i]):
			m = MeshInstance3D.new()
			main.item_modell(m, was[i], 0.62)
			main.add_child(m)
		else:
			continue
		var w := lerpf(-1.25, 1.25, (i + 0.5) / was.size()) + randf_range(-0.12, 0.12)
		var ziel: Vector3 = main._flat(o) + zu.rotated(Vector3.UP, w) * randf_range(0.85, 1.35) + Vector3(0, 0.08, 0)
		m.visible = false
		in_sek(0.06 + 0.05 * i, func():
			if is_instance_valid(m):
				m.visible = true
				_flug(m, o, ziel, randf_range(1.3, 1.9), randf_range(0.6, 0.8), Vector3(0, TAU, 0) if was[i] != "taler" else Vector3(TAU + 0.2, 3.0, 0), 1.0 + 0.04 * i, true)
				main.play_sfx("coin" if was[i] == "taler" else "pop", o, -8.0, 0.9 + 0.06 * i))


# ---------------------------------------------------------------- Teile

func _ding(mesh: String, glb: String, o: Vector3, gr: float) -> MeshInstance3D:
	var m := ding(mesh, main, Vector3.ZERO, gr, glb)
	m.global_position = o
	m.set_meta("umriss", true)  # interact.gd: kein goldener Rand
	return m


## Im Bogen von a nach b, zwei kleine Hüpfer, liegen bleiben, weg. nimm = am Ende in den Rucksack fliegen
func _flug(m: Node3D, a: Vector3, b: Vector3, hoch: float, sek: float, dreh: Vector3, liegt: float, nimm := false) -> void:
	var r0 := m.rotation
	var tw := m.create_tween()
	tw.tween_method(func(t: float):
		m.global_position = a.lerp(b, t) + Vector3(0, hoch * 4.0 * t * (1.0 - t), 0)
		m.rotation = r0 + dreh * t, 0.0, 1.0, sek)
	for h in [0.22, 0.07]:
		tw.tween_property(m, "global_position:y", b.y + h * minf(hoch, 1.2), 0.11 + h * 0.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(m, "global_position:y", b.y, 0.11 + h * 0.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_interval(liegt)
	if nimm:
		tw.tween_callback(func():
			if not main.hg.einsammeln(m):
				fort(m))
		return
	tw.tween_property(m, "scale", Vector3.ONE * 0.01, 0.35)
	tw.tween_callback(m.queue_free)


func _ruck(n: Node3D, stark: float) -> void:
	var g: Vector3 = n.get_meta("g", n.scale)
	n.set_meta("g", g)
	var tw := n.create_tween()
	tw.tween_property(n, "scale", g * Vector3(1.0 + stark, 1.0 - stark, 1.0 + stark), 0.05)
	tw.tween_property(n, "scale", g, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _schloss_ab(d: Dictionary, a: Array) -> void:
	var sc: Node3D = d.teile.S
	d.teile.erase("S")
	var o := sc.global_position
	sc.reparent(main)
	var vorn: Vector3 = -d.n.global_basis.z.normalized()
	_flug(sc, o, main._flat(o) + vorn.rotated(Vector3.UP, 0.9) * 1.1 + Vector3(0, 0.08, 0), 0.8, 0.55, Vector3(PI * 1.5, 1.0, 5.0), 5.0)
	main.play_sfx("kette", o, 0.0, 1.2)
	main.play_sfx("amboss", o, -8.0, 1.6)
	main.chips(o, Color(1, 0.85, 0.4), 8)


## Goldenes Licht aus dem Kasten und der Haufen Gold darin
func _schein(d: Dictionary, a: Array) -> void:
	if d.has("licht"):
		return
	var g := ding("Gold", d.n, Vector3(0, a[3] * 0.42, 0), 1.0, G22)
	g.scale = Vector3(a[2] * 0.82, 1.0, a[5] * 1.25)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.8, 0.35)
	l.omni_range = 3.2
	l.light_energy = 0.0
	l.position = Vector3(0, a[3] + 0.25, 0)
	d.n.add_child(l)
	d["licht"] = l
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 2.2, 0.15)
	tw.tween_property(l, "light_energy", 0.7, 1.5)


## Risse wachsen ab dem Punkt, an dem die Axt traf, die alten werden länger
func _riss(d: Dictionary, n: int, wo: Vector3) -> void:
	d.risse.append(wo)
	if d.risse.size() > HIEBE:
		d.risse.pop_front()
	var l := []
	for i in HIEBE:
		var r: Vector3 = d.risse[i] if i < d.risse.size() else Vector3.ZERO
		l.append(Vector4(r.x, r.y, r.z, 0.28 + 0.17 * (n - i) if i < d.risse.size() else 0.0))
	for m: ShaderMaterial in d.haut:
		m.set_shader_parameter("treffer", l)


func _haut(d: Dictionary, m: MeshInstance3D, mitte: Vector3, papier: bool) -> void:
	var s := ShaderMaterial.new()
	s.shader = preload("res://shaders/risse.gdshader")
	s.set_shader_parameter("mitte", mitte)
	s.set_shader_parameter("treffer", [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO])
	if papier:
		s.set_shader_parameter("fein", 1.8)
		s.set_shader_parameter("hell", Color(1.0, 0.98, 0.92))
		s.set_shader_parameter("dunkel", Color(0.3, 0.2, 0.14))
	m.material_overlay = s
	d.haut.append(s)


func _koerper(n: Node3D, key: String, a: Array) -> StaticBody3D:
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(a[2], a[3] + a[4], a[5])
	cs.shape = bs
	cs.position.y = bs.size.y * 0.5
	if a[1] == "":  # Päckchen: die Axt trifft sie, im Weg stehen sie nicht
		sb.collision_layer = 2
		sb.collision_mask = 0
	sb.add_child(cs)
	sb.set_meta("zerhau_id", key)
	n.add_child(sb)
	return sb


## Kiste hinstellen, oder ein Päckchen nehmen, das sein Modul schon hingestellt hat
func _hin(key: String, o: Array) -> void:
	var a: Array = ARTEN[key[0]]
	var i := key.substr(1).to_int()
	var d := {"teile": {}, "haut": [], "risse": [], "offen": o[2], "eigen": a[1] != ""}
	if not d.eigen:
		var pk: Node3D = fk.pakete.bilder.get(i) if key[0] == "g" else main.freunde.paket_knoten(i)
		if pk == null or not is_instance_valid(pk):
			return
		d["n"] = pk
		for m in ([pk] if pk is MeshInstance3D else []) + pk.get_children():
			if m is MeshInstance3D:
				_haut(d, m, m.position if m != pk else Vector3.ZERO, true)
		d["koerper"] = _koerper(pk, key, a)
		da[key] = d
		return
	var n := Node3D.new()
	main.add_child(n)
	n.position = o[0]
	n.rotation.y = o[1]
	d["n"] = n
	var orte_ := {"U": Vector3.ZERO, "D": Vector3(0, a[3], 0), "S": Vector3(0, a[3] - 0.08, -a[5] * 0.5 - 0.05)}
	for t in ["U"] if o[2] else ["U", "D", "S"]:
		d.teile[t] = ding(a[1] + t, n, orte_[t], 1.0, G22)
		if t != "S":
			_haut(d, d.teile[t], orte_[t], false)
	if key[0] == "n":
		n.scale = Vector3.ONE * 1.3
	d["koerper"] = _koerper(n, key, a)
	da[key] = d
	if o[2]:  # schon leer, wenn man ankommt: zerschlagen, ohne Deckel
		_riss(d, HIEBE, Vector3(0.1, a[3] * 0.6, -a[5] * 0.5))


## Das Päckchen platzt an Ort und Stelle: eigenes Stück mit derselben Farbe, das echte räumt sein Modul weg
func _paket_uebernehmen(key: String, d: Dictionary) -> Node3D:
	var alt: Node3D = d.n
	var n := Node3D.new()
	main.add_child(n)
	n.global_transform = alt.global_transform
	d.haut = []
	d["n"] = n
	var stoff: Material = null
	for m in [alt] + alt.get_children():
		if m is MeshInstance3D and stoff == null:
			stoff = m.get_surface_override_material(0)
	for t in [["Paket", "U", 0.0], ["PaketDeckel", "D", 0.42]]:
		var m: MeshInstance3D = fk.teil(n, "freunde", t[0], Vector3(0, t[2], 0))
		if stoff:
			m.set_surface_override_material(0, stoff)
		_haut(d, m, Vector3(0, t[2], 0), true)
		d.teile[t[1]] = m
	da.erase(key)
	fort(n, 2.2)
	if key[0] == "g":
		fk.pakete.bilder.erase(key.substr(1).to_int())
		alt.queue_free()
	else:  # am Geschenke-Baum liegt bald ein neues
		alt.visible = false
		in_sek(20.0, func():
			if is_instance_valid(alt):
				alt.visible = true
				plopp(alt, alt.scale.x))
	return n


func _weg(key: String) -> void:
	var d: Dictionary = da[key]
	da.erase(key)
	if d.eigen and is_instance_valid(d.n):
		d.n.queue_free()
	elif is_instance_valid(d.koerper):  # das Päckchen bleibt liegen, der Körper kommt beim nächsten Mal neu (sonst stapeln sie sich)
		d.koerper.queue_free()


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or main.local_player == null or headless:
		return
	uhr += delta
	takt -= delta
	if takt <= 0.0:
		takt = 0.4
		abgleich()
	if da.has("n0") and is_instance_valid(da.n0.n):  # voll und offen: sie ruckelt vor Freude
		da.n0.n.rotation.y = 0.07 * sin(uhr * 4.0) if main.waechter.truhe_auf and not da.n0.offen else 0.0


func abgleich() -> void:
	var o := orte()
	for key in da.keys():
		if not is_instance_valid(da[key].n) or uhr > float(ruht.get(key, 0.0)) and (not o.has(key) or ich_ab(o[key][0]) > SICHT + 10.0 or da[key].offen != o[key][2]):
			_weg(key)
	for key in o:
		if not da.has(key) and uhr >= float(ruht.get(key, 0.0)) and ich_ab(o[key][0]) < SICHT:
			_hin(key, o[key])


## Frisch ausgegraben: die Kiste springt aus dem Loch
func springt(key: String) -> void:
	if headless:
		return
	abgleich()
	if not da.has(key):
		return
	var n: Node3D = da[key].n
	var y := n.position.y
	n.position.y = y - 0.9
	var tw := n.create_tween()
	tw.tween_property(n, "position:y", y + 1.3, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(n, "position:y", y, 0.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func():
		main.play_sfx("holzblock", n.global_position, 2.0, 0.6)
		main.chips(n.global_position, Color(0.36, 0.25, 0.16), 12)
		_ruck(n, 0.18))


## Host: für neue Mitspieler die Risse, die schon da sind
func fuer_neue(id: int) -> void:
	for key in stand_h:
		for i in int(stand_h[key]):
			hieb_fx.rpc_id(id, key, i + 1, Vector3(-0.3 + 0.25 * i, 0.35, -0.4))


# ---------------------------------------------------------------- Prüfen

func _schlage(key: String, ort: Vector3) -> void:
	main.local_player.global_position = ort + Vector3(0, 0.3, 1.4)
	for i in HIEBE:
		hieb_ms.clear()
		req_hieb(key, Vector3(0, 0.4, -0.4))


func selbsttest() -> Array:
	var f := []
	var alt := [main.prog.duplicate(true), main.money, main.inv.duplicate(true), main.local_player.global_position, main.unlocked_zone, stand_h]
	var ge: Node = main.geschichten
	var sk: Node = fk.schatzkarte
	stand_h = {}
	main.unlocked_zone = maxi(3, main.unlocked_zone)
	for key in ["schaetze", "puzzle"]:
		main.prog[key] = []
	main.prog["bilder"] = [0]
	main.prog["wald216"] = {"schatz": {"x0": 900, "z0": 0, "h0": sk.STICHE + 1}}
	var geld: float = main.money
	# Schatz am Höhlenbild: erst graben, dann hauen
	req_hieb("s0", Vector3.ZERO)
	ge.req_schatz(0)
	if not ge.kiste_da(0) or 0 in main.prog.schaetze:
		f.append("aufhieb: Schatzkiste kommt nicht heraus")
	main.local_player.global_position = ge.schatz_pos(0) + Vector3(0, 0.3, 40.0)
	hieb_ms.clear()
	req_hieb("s0", Vector3.ZERO)
	if not stand_h.is_empty():
		f.append("aufhieb: Hieb aus der Ferne zählt")
	for e in [["s0", ge.schatz_pos(0), func(): return 0 in main.prog.schaetze], ["k0", sk.ort_k(0), func(): return not sk.aktiv(0)], ["p2", main.werkstatt.puz_pos(2), func(): return 2 in main.prog.puzzle]]:
		_schlage(e[0], e[1])
		if not e[2].call() or main.money <= geld:
			f.append("aufhieb: %s geht nicht auf" % e[0])
		geld = main.money
		_schlage(e[0], e[1])
		if main.money > geld:
			f.append("aufhieb: %s zahlt zweimal" % e[0])
	# Geschenke-Baum: einmal am Tag, dann nicht mehr
	main.prog["gbaum_tag"] = {}
	main.prog["geschenke"] = []
	_schlage("b0", main.freunde.BAUM_POS)
	if main.freunde.hat_was(main._pname(1)) or grund("b0", main._pname(1)) == "":
		f.append("aufhieb: Geschenkebaum")
	if grund("n0", "") == "":
		f.append("aufhieb: Nebeltruhe ohne Riesen offen")
	for a in ARTEN.values():
		for t in ["U", "D", "S"] if a[1] != "" else []:
			if main.glb_mesh(G22, a[1] + t) == null:
				f.append("aufhieb: Modell %s%s fehlt" % [a[1], t])
	main.prog = alt[0]
	main.money = alt[1]
	main.inv = alt[2]
	main.local_player.global_position = alt[3]
	main.unlocked_zone = alt[4]
	stand_h = alt[5]
	return f


## --spass=aufhieb: jede Kiste ganz, mit Rissen, mit abgesprungenem Schloss und beim Aufgehen
func posen() -> void:
	var bild := func(nm: String, key: String, hin: Callable, hiebe: int, warte: float, beute := []):
		main.shot_posen.append(["aufhieb_" + nm, func():
			main.day_time = 0.45
			main.draussen.klima.force = "trocken"
			main.unlocked_zone = maxi(3, main.unlocked_zone)
			var o: Vector3 = hin.call()
			var r: float = orte()[key][1] if orte().has(key) else 0.0
			var vor := Basis(Vector3.UP, r) * Vector3(0.5, 0, -1).normalized()
			if key[0] == "b":
				vor = main._flat(o - main.freunde.BAUM_POS).normalized()
			main._pose(o + vor * 2.6 + Vector3(0, 0.1, 0), o, -0.42)
			main.zonen.sofort(o)
			await get_tree().create_timer(1.2).timeout
			ruht.erase(key)
			if da.has(key) and da[key].eigen:
				_weg(key)
			abgleich()
			for i in hiebe:
				hieb_fx(key, i + 1, [Vector3(-0.3, 0.4, -0.42), Vector3(0.32, 0.3, -0.42), Vector3(0.05, 0.62, -0.38)][i])
			if not beute.is_empty():
				bruch(key, beute, 1)
			await get_tree().create_timer(warte).timeout])
	var graben := func():
		main.prog["bilder"] = [0]
		main.prog["schaetze"] = []
		main.prog.get_or_add("wald216", {})["graben"] = {"s0": 1}
		return main.geschichten.schatz_pos(0)
	var puz := func():
		main.prog["puzzle"] = []
		return main.werkstatt.puz_pos(2)
	var nebel := func():
		main.waechter.exp_ende = main.waechter._now() + 900.0
		main.waechter.truhe_auf = true
		return main.waechter.EXP_POS
	var baum := func(): return main.freunde.paket_ort(0)
	bild.call("ganz", "s0", graben, 0, 0.3)
	bild.call("riss1", "s0", graben, 1, 0.5)
	bild.call("riss2", "s0", graben, 2, 0.5)
	bild.call("schloss", "s0", graben, 3, 0.25)
	bild.call("deckel", "s0", graben, 3, 0.3, [["taler", 9], ["juwel", 2], ["gold", 1]])
	bild.call("beute", "s0", graben, 3, 1.15, [["taler", 9], ["juwel", 2], ["gold", 1]])
	bild.call("puzzle", "p2", puz, 2, 0.5)
	bild.call("puzzle_auf", "p2", puz, 3, 0.8, [["taler", 9], ["juwel", 1], ["harz", 3]])
	bild.call("nebel", "n0", nebel, 2, 0.5)
	bild.call("nebel_auf", "n0", nebel, 3, 0.8, [["taler", 9], ["juwel", 2], ["gold", 1]])
	bild.call("geschenk", "b0", baum, 2, 0.5)
	bild.call("geschenk_auf", "b0", baum, 3, 0.45, [["harz", 3]])
