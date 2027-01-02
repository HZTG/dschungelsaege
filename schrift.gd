extends Node
## Update 147 Schrift in der Welt (Adrian: "man erkennt ja nirgendwo schrift ordentlich"): jedes feste Schild bekommt
## ein helles Papier-Feld hinter dunkler Schrift und wird so groß, wie sein Brett es zulässt. Helle Schrift bekommt einen dunklen Rand.
## Ist das Brett selbst hell genug, bleibt der Zettel weg: heller Zettel auf hellem Brett sieht nach Flicken aus (Fund 195).
## Läuft von allein für jedes Label3D, das nicht zur Kamera dreht. Ausnahme: l.set_meta("schrift_frei", true)

var main: Node
var headless := DisplayServer.get_name() == "headless"
const NAH := 45.0          # erst einpassen, wenn man in die Nähe kommt
const GROESSER := 2.6      # so viel größer darf eine Schrift höchstens werden
const KLEINER := 0.6         # kleiner nicht, dann lieber ein eigenes Schildchen
const TINTE_MAX := 0.24    # Helligkeit der dunklen Schrift
const KONTRAST := 4.5      # Brett zu Schrift (wie WCAG): ab da braucht es keinen Zettel
const SCHARF := 128        # Schriftgröße in Pixeln, damit nichts verwaschen ist. Für alle Schilder dieselbe: jede Größe und jede Randbreite kostet 2 MB
const WELT_AB := 40         # Runde 216 (Handy): ab dieser Größe schreiben Schilder mit einer eigenen, nicht vergrößerten Schrift (_welt)
const RAND := 8            # Randbreiten in diesen Stufen
# Runde 203: am Handy sind die Buchstaben oft nur 5 bis 10 Bildpunkte hoch, vor allem wenn die Auflösung herunterregelt. Dort füllt die Schrift ihr Brett
# fast ganz, helle Schrift hat einen dickeren dunklen Rand (dunkle nicht: fetter liefen die Buchstaben zusammen). Immer, nicht erst beim Herunterregeln: sonst springen die Schilder, und jede neue Randbreite hielte das Spiel an.
const FUELLT := Vector2(0.84, 0.8)         # so viel vom Brett nimmt die Schrift höchstens ein (breit, hoch)
const FUELLT_HANDY := Vector2(0.9, 0.88)
const GROESSER_HANDY := 4.0
const GROESSER_HELL := 1.5                 # helle Schrift auf dunklem Brett (nur Handy): sie sitzt schon, wo sie soll
var neu_da: Array = []
var gruppen: Array = []    # {eltern, brett, z, basis, alle: [{l, pos, fs, ps, os, w, ls, txt}], papier}
var acc := 0.0
var _wuerfel: BoxMesh
static var _papier_mat: StandardMaterial3D
static var _rand_mat: StandardMaterial3D
static var _tex_mittel := {}


static func papier() -> StandardMaterial3D:
	if _papier_mat == null:
		_papier_mat = StandardMaterial3D.new()
		_papier_mat.albedo_color = Color(0.9, 0.8, 0.6)
		_papier_mat.roughness = 1.0
		_papier_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		_papier_mat.emission_enabled = true  # auch im Schatten und nachts lesbar
		_papier_mat.emission = Color(0.9, 0.78, 0.55)
		_papier_mat.emission_energy_multiplier = 0.45
	return _papier_mat


static func rand_holz() -> StandardMaterial3D:
	if _rand_mat == null:
		_rand_mat = StandardMaterial3D.new()
		_rand_mat.albedo_color = Color(0.3, 0.17, 0.08)
		_rand_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	return _rand_mat


func _ready() -> void:
	for l in main.find_children("*", "Label3D", true, false):  # was schon vorher stand (Glücks-Halle, Denkmal)
		neu(l)


## aus main._on_node_added
func neu(l: Label3D) -> void:
	_welt(l)
	if not headless:
		neu_da.append(weakref(l))


## Runde 216: Die Schrift der Fenster wird für ein feines Handy bis zu dreimal so groß gemalt (guistil.anpassen). Die Schilder nahmen dieselbe:
## ihre Buchstaben-Bilder waren so über 100 MB groß und passten nicht mehr in das gemeinsame Bild von schriftnetz.gd. 128 Bildpunkte sind für ein Schild genug.
static var _welt_zu := {}
func _welt(l: Label3D) -> void:
	if not main.mobile or l.font_size < WELT_AB or l.font == null or not l.font in [main.font_med, main.font_bold]:
		return
	if not _welt_zu.has(l.font):
		var f: FontFile = main.ZEICHEN.an(l.font.duplicate())
		main.ZEICHEN.scharf(f, 1.0)
		_welt_zu[l.font] = f
	l.font = _welt_zu[l.font]


func _notification(was: int) -> void:
	if was == NOTIFICATION_TRANSLATION_CHANGED:  # andere Sprache, andere Breite: alles neu einpassen
		for g in gruppen:
			g.neu = 2


func _process(delta: float) -> void:
	acc += delta
	if headless or acc < (0.1 if main and main.mobile else 0.4) or main.font_bold == null:
		return
	acc = 0.0
	var cam := get_viewport().get_camera_3d()
	if cam:
		pruefen(cam.global_position)


var achtel := 0


const LADEN_WEIT := 100.0   # Runde 215: hinter dem Ladebild gleich das ganze Camp (Handy), dann passen die Schilder schon, wenn schriftnetz.gd sie einsammelt
const LADEN_US := 60000


func pruefen(von: Vector3, alle := false, laden := false) -> void:
	var rest: Array = []
	var zeit := Time.get_ticks_usec()
	var dran := neu_da
	var pflege := gruppen.duplicate()
	if main.mobile and not alle and not laden:  # Runde 201: alle auf einmal hielten ein Handy 2,5-mal in der Sekunde 20 ms an. Jetzt je Schritt ein Achtel
		var n := ceili(neu_da.size() / 8.0)
		dran = neu_da.slice(0, n)
		rest = neu_da.slice(n)
		achtel = (achtel + 1) % 8
		pflege = range(achtel, gruppen.size(), 8).map(func(i): return gruppen[i])
	for w in dran:
		var l: Label3D = w.get_ref()
		if l and l.font == null:  # vor der Oberfläche gebaut, da gab es die Spielschrift noch nicht
			l.font = main.font_bold
			_welt(l)
		if l == null or not l.is_inside_tree() or not _meins(l):
			if l and l.billboard == BaseMaterial3D.BILLBOARD_DISABLED:
				l.add_to_group("schrift_fest")  # Sprechblasen weichen auch ihr aus
			continue
		if not alle and (l.global_position.distance_to(von) > (LADEN_WEIT if laden else NAH) or l.text == "" or not l.is_visible_in_tree() or Time.get_ticks_usec() - zeit > (LADEN_US if laden else (800 if main.mobile else 3000))):
			rest.append(w)
			continue
		_aufnehmen(l)
	neu_da = rest
	for g in pflege:
		if not is_instance_valid(g.eltern) or not g.alle.any(func(e): return is_instance_valid(e.l) and not e.l.is_queued_for_deletion()):
			if is_instance_valid(g.papier):
				g.papier.queue_free()
			gruppen.erase(g)
			continue
		_pflegen(g)


func _meins(l: Label3D) -> bool:
	return l.billboard == BaseMaterial3D.BILLBOARD_DISABLED and not l.no_depth_test and not l.has_meta("schrift_frei") \
		and l.get_viewport() == get_viewport() and not (l.outline_size > 0 and l.outline_modulate.get_luminance() > 0.45)


func _aufnehmen(l: Label3D) -> void:
	l.set_meta("schrift_frei", true)
	var hell := l.modulate.get_luminance() > 0.5
	var b := {} if hell and not main.mobile else _brett(l)
	var e := {"l": l, "pos": l.position, "fs": l.font_size, "ps": l.pixel_size, "os": l.outline_size, "w": l.width, "ls": l.line_spacing, "txt": "\n"}
	if hell:
		if l.outline_size < l.font_size / 6:
			l.outline_modulate = Color(0.13, 0.07, 0.03)
			e.os = maxi(5, l.font_size / 5)
		if main.mobile:
			e.os = maxi(e.os, l.font_size * 5 / 16)
	else:
		var c := l.modulate
		l.modulate = Color.from_hsv(c.h, maxf(c.s, 0.6), minf(c.v, 0.42 if c.g > c.r or c.b > c.r else TINTE_MAX), c.a)
		e.os = 0
		if not b.is_empty() and _kontrast(b.licht, l.modulate) >= KONTRAST:  # ohne Zettel hält ein heller Saum die Schrift nachts und im Schatten lesbar
			e.os = l.font_size / 4
			l.outline_modulate = Color(0.9, 0.8, 0.6, 0.8)
	for g in gruppen:  # mehrere Schriften auf einem Brett wachsen zusammen
		if hell == g.hell and g.eltern == l.get_parent() and not b.is_empty() and not g.brett.is_empty() and g.basis.is_equal_approx(l.basis):
			var v: Vector3 = l.basis.inverse() * (l.position - g.null_pos)
			var r := Rect2(b.rect.position + Vector2(v.x, v.y), b.rect.size)
			if absf(b.z + v.z - g.brett.z) < 0.03 and r.get_center().distance_to(g.brett.rect.get_center()) < 0.12:
				g.alle.append(e)
				_schaerfen(e, 1.0)
				return
	for g in gruppen:  # Nachbarn auf demselben Brett rücken zusammen
		if g.eltern == l.get_parent():
			g.neu = 2
	gruppen.append({"eltern": l.get_parent(), "brett": b, "null_pos": l.position, "basis": l.basis, "alle": [e], "papier": null, "hell": hell, "k": 1.0})
	_schaerfen(e, 1.0)


## Feine Buchstaben: große Schrift, kleine Pixel
func _schaerfen(e: Dictionary, k: float) -> void:
	var l: Label3D = e.l
	var m := maxf(float(SCHARF) / e.fs, 1.0)
	l.font_size = roundi(e.fs * m)
	_welt(l)
	l.pixel_size = e.ps * k / m
	l.outline_size = 0 if e.os <= 0 else clampi(snappedi(roundi(e.os * m), RAND), RAND, 40)
	l.width = e.w * m
	l.line_spacing = e.ls * m
	e.fs_an = l.font_size
	e.ps_an = l.pixel_size


func _pflegen(g: Dictionary) -> void:
	var anders := false
	var sichtbar := false
	for e in g.alle:
		if not is_instance_valid(e.l):
			continue
		sichtbar = sichtbar or (e.l.visible and e.l.text != "")
		if e.l.font_size != e.fs_an or not is_equal_approx(e.l.pixel_size, e.ps_an):  # jemand hat die Größe neu gesetzt
			e.fs = e.l.font_size
			e.ps = e.l.pixel_size
			_schaerfen(e, 1.0)
			anders = true
		if e.txt != e.l.text:
			e.txt = e.l.text
			anders = true
	if is_instance_valid(g.papier):
		g.papier.visible = sichtbar
	if anders:
		g.neu = 2
	elif g.get("neu", 0) > 0:  # Label3D rechnet seine Größe erst im nächsten Bild
		g.neu -= 1
		if g.neu == 0:
			_einpassen(g)


## Kasten der Schrift in Metern bei Maßstab 1, um den Nullpunkt vom Label
static func _kasten(e: Dictionary) -> Rect2:
	var a: AABB = e.l.get_aabb()
	var f: float = e.ps * e.fs / (e.l.pixel_size * e.l.font_size)
	return Rect2(Vector2(a.position.x, a.position.y) * f, Vector2(a.size.x, a.size.y) * f)


## Alle Schriften einer Gruppe: [[[e, Versatz], ...], gemeinsamer Kasten], gemessen ab dem Punkt von
static func _inhalt(g: Dictionary, von: Vector3) -> Array:
	var inv: Basis = (g.basis as Basis).inverse()
	var voll := []
	var kasten := Rect2()
	for e in g.alle:
		if not is_instance_valid(e.l) or e.l.text.strip_edges() == "" or not e.l.visible:
			continue
		var v: Vector3 = inv * (e.pos - von)
		var r := _kasten(e)
		r.position += Vector2(v.x, v.y)
		kasten = r if voll.is_empty() else kasten.merge(r)
		voll.append([e, v])
	return [voll, kasten]


## Steht noch eine Schrift auf demselben Brett, bekommt jede nur ihre Seite davon
func _teilen(g: Dictionary, b: Rect2, kasten: Rect2) -> Rect2:
	for h in gruppen:
		if h == g or h.eltern != g.eltern or not (h.basis as Basis).is_equal_approx(g.basis):
			continue
		var i := _inhalt(h, g.null_pos)
		var o: Rect2 = i[1]
		if i[0].is_empty() or absf(i[0][0][1].z) > 0.1 or not b.intersects(o):
			continue
		var rechts := o.position.x - kasten.end.x
		var links := kasten.position.x - o.end.x
		var oben := o.position.y - kasten.end.y
		var unten := kasten.position.y - o.end.y
		var weit := maxf(maxf(rechts, links), maxf(oben, unten))
		if weit < 0.0:
			continue
		var luft := weit * 0.5 - 0.01
		if weit == rechts:
			b.size.x = minf(b.end.x, kasten.end.x + luft) - b.position.x
		elif weit == links:
			b = Rect2(maxf(b.position.x, kasten.position.x - luft), b.position.y, 0, b.size.y).expand(b.end)
		elif weit == oben:
			b.size.y = minf(b.end.y, kasten.end.y + luft) - b.position.y
		else:
			b = Rect2(b.position.x, maxf(b.position.y, kasten.position.y - luft), b.size.x, 0).expand(b.end)
	return b


static func _groesse(brett: Vector2, text: Vector2, handy: bool) -> float:
	var f := brett * (FUELLT_HANDY if handy else FUELLT) / text
	return minf(minf(f.x, f.y), GROESSER_HANDY if handy else GROESSER)


static func selbsttest() -> Array:
	var f := []
	for t: Vector2 in [Vector2(1.0, 0.1), Vector2(0.3, 0.6), Vector2(3.0, 0.4), Vector2(0.05, 0.02)]:
		var brett := Vector2(1.2, 0.5)
		var pc := t * _groesse(brett, t, false)
		var am := t * _groesse(brett, t, true)
		if am.x > brett.x or am.y > brett.y or am.x <= pc.x or pc.x > brett.x * 0.841 or pc.y > brett.y * 0.801:
			f.append("schrift: %s passt nicht aufs Brett (PC %s, Handy %s)" % [t, pc, am])
	return f


func _einpassen(g: Dictionary) -> void:
	if g.hell and g.brett.is_empty():
		return
	var inhalt := _inhalt(g, g.null_pos)
	var voll: Array = inhalt[0]
	var kasten: Rect2 = inhalt[1]
	if voll.is_empty() or kasten.size.x < 0.001:
		return
	var zeile: float = voll[0][0].fs * voll[0][0].ps
	var k := 1.0
	var mitte := kasten.get_center()
	var feld := kasten.grow_individual(zeile * 0.45, zeile * 0.2, zeile * 0.45, zeile * 0.2)
	var z := -0.012
	var b := Rect2()
	if not g.brett.is_empty():
		b = _teilen(g, g.brett.rect, kasten)
		k = _groesse(b.size, kasten.size, main.mobile)
	if g.hell:
		k = 1.0 if voll[0][0].l.has_meta("schrift_eng") else minf(k, GROESSER_HELL)  # Glücksrad: die Felder sind Keile, nicht rechteckig
		if k <= 1.0:  # neuer, längerer Text: zurück, wie es gebaut wurde
			for p in voll:
				_schaerfen(p[0], 1.0)
				p[0].l.position = p[0].pos
			return
	if k < KLEINER:  # Brett viel zu klein (Balken, Kante): eigenes Schildchen davor
		k = 1.0
	elif b.has_area():
		z = g.brett.z
		var halb := kasten.size * k * 0.5
		var innen := b.grow_individual(-halb.x - b.size.x * 0.05, -halb.y - b.size.y * 0.06, -halb.x - b.size.x * 0.05, -halb.y - b.size.y * 0.06)
		mitte = Vector2(clampf(mitte.x, innen.position.x, maxf(innen.position.x, innen.end.x)), clampf(mitte.y, innen.position.y, maxf(innen.position.y, innen.end.y)))
		if innen.size.x <= 0.0:
			mitte.x = b.get_center().x
		if absf(mitte.x - b.get_center().x) < b.size.x * 0.2:  # fast mittig: ganz mittig
			mitte.x = b.get_center().x
		if innen.size.y <= 0.0:
			mitte.y = b.get_center().y
		var rd := zeile * k
		feld = Rect2(mitte - halb, halb * 2.0).grow_individual(rd * 0.6, rd * 0.3, rd * 0.6, rd * 0.3).intersection(b.grow(-minf(0.02, b.size.y * 0.04)))
	g.k = k
	for p in voll:
		var e: Dictionary = p[0]
		_schaerfen(e, k)
		var o := Vector2(p[1].x, p[1].y) - kasten.get_center()
		var neu_xy := mitte + o * k
		e.l.position = g.null_pos + g.basis * Vector3(neu_xy.x, neu_xy.y, p[1].z if g.hell else z + 0.022)
	if g.hell:
		return
	if b.has_area() and voll.all(func(p): return _kontrast(g.brett.licht, p[0].l.modulate) >= KONTRAST):
		if is_instance_valid(g.papier):
			g.papier.queue_free()
			g.papier = null
		return
	_papier(g, feld, z)


static func _kontrast(brett: float, tinte: Color) -> float:
	return (brett + 0.05) / (tinte.srgb_to_linear().get_luminance() + 0.05)


## Helligkeit (linear) vom Stoff unter Dreieck nr, -1 = unbekannt (eigener Shader)
static func _licht(mi: MeshInstance3D, nr: int) -> float:
	var me := mi.mesh
	var si := 0
	while me is ArrayMesh and si < me.get_surface_count() - 1:
		var n: int = me.surface_get_array_index_len(si)
		n = (n if n > 0 else me.surface_get_array_len(si)) / 3
		if nr < n:
			break
		nr -= n
		si += 1
	var m := mi.get_active_material(si) as StandardMaterial3D
	if m == null:
		return -1.0
	var c := m.albedo_color.srgb_to_linear()
	if m.albedo_texture:
		if not _tex_mittel.has(m.albedo_texture):
			var im := m.albedo_texture.get_image()
			if im == null:
				return -1.0
			if im.is_compressed():
				im.decompress()
			im.clear_mipmaps()
			im.resize(1, 1, Image.INTERPOLATE_TRILINEAR)
			_tex_mittel[m.albedo_texture] = im.get_pixel(0, 0).srgb_to_linear()
		c *= _tex_mittel[m.albedo_texture]
	if m.vertex_color_use_as_albedo:
		var a := preload("res://flaechen.gd").lies(me, si, true)
		if a[Mesh.ARRAY_COLOR] != null:
			c *= a[Mesh.ARRAY_COLOR][a[Mesh.ARRAY_INDEX][nr * 3] if a[Mesh.ARRAY_INDEX] != null else nr * 3]
	return c.get_luminance()


func _papier(g: Dictionary, feld: Rect2, z: float) -> void:
	if not is_instance_valid(g.papier):
		if _wuerfel == null:
			_wuerfel = BoxMesh.new()
		g.papier = Node3D.new()
		for i in 2:
			var mi := MeshInstance3D.new()
			mi.mesh = _wuerfel
			mi.material_override = papier() if i else rand_holz()
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = 60.0
			mi.set_meta("perf", true)  # Runde 215: alles eingestellt, darf in ein Netz (netze.gd). Unter einem fertigen Brett sucht perf_tune nicht mehr
			g.papier.add_child(mi)
		g.eltern.add_child(g.papier)
	g.papier.transform = Transform3D(g.basis, g.null_pos + g.basis * Vector3(feld.get_center().x, feld.get_center().y, z))
	var r := clampf(feld.size.y * 0.035, 0.004, 0.02)
	g.papier.get_child(0).transform = Transform3D(Basis.from_scale(Vector3(feld.size.x, feld.size.y, 0.018)), Vector3(0, 0, -0.012))  # weit genug dahinter, sonst flimmern liegende Zettel
	g.papier.get_child(1).transform = Transform3D(Basis.from_scale(Vector3(feld.size.x - r * 2.0, feld.size.y - r * 2.0, 0.026)), Vector3.ZERO)


# ---------------------------------------------------------------- Brett suchen

## Das Brett gleich hinter der Schrift, in den Achsen vom Label: {rect, z}, leer = keins gefunden
func _brett(l: Label3D) -> Dictionary:
	var oben: Node = l.get_parent()
	for stufe in 3:
		if oben == null or oben == main:
			break
		var d := _brett_in(l, oben)
		if not d.is_empty():
			return d
		oben = oben.get_parent()
	return {}


func _brett_in(l: Label3D, oben: Node) -> Dictionary:
	var inv := l.global_transform.affine_inverse()
	var a := l.get_aabb()
	var m := Vector2(a.get_center().x, a.get_center().y) if l.text != "" else Vector2.ZERO
	var text := Rect2(a.position.x, a.position.y, a.size.x, a.size.y)
	var nah := AABB(Vector3(m.x - 0.02, m.y - 0.02, -0.3), Vector3(0.04, 0.04, 0.33))
	var netze: Array = oben.find_children("*", "MeshInstance3D", true, false)
	if oben is MeshInstance3D:
		netze.append(oben)
	var flach := []   # [Rect2, z, enthält die Mitte]
	var davor := []
	var bestes := -INF
	var stoff := []   # [Netz, Dreieck] unter der Mitte
	for mi in netze:
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var t: Transform3D = inv * mi.global_transform
		if not (t * mi.mesh.get_aabb()).intersects(nah):
			continue
		var f: PackedVector3Array = t * mi.mesh.get_faces()
		for i in range(0, f.size(), 3):
			var p := f[i]
			var q := f[i + 1]
			var s := f[i + 2]
			var zu := maxf(p.z, maxf(q.z, s.z))
			if zu < -0.3 or minf(p.z, minf(q.z, s.z)) > 0.25:
				continue
			var r := Rect2(p.x, p.y, 0, 0).expand(Vector2(q.x, q.y)).expand(Vector2(s.x, s.y))
			if zu - minf(p.z, minf(q.z, s.z)) < 0.006:
				if zu < 0.02 and r.has_area():
					flach.append([r, zu])
					if zu > bestes and Geometry2D.point_is_inside_triangle(m, Vector2(p.x, p.y), Vector2(q.x, q.y), Vector2(s.x, s.y)):
						bestes = zu
						stoff = [mi, i / 3]
			davor.append([r, zu])
	if bestes == -INF:
		return {}
	var rect := Rect2(m, Vector2.ZERO)
	var waechst := true
	while waechst:
		waechst = false
		for d in flach:
			if absf(d[1] - bestes) < 0.006 and rect.grow(0.004).intersects(d[0], true) and not rect.grow(0.001).encloses(d[0]):  # mit Spiel: sonst dreht die Schleife durch Rundung ewig
				rect = rect.merge(d[0])
				waechst = true
	var zone := AABB(Vector3(rect.position.x, rect.position.y, bestes + 0.012), Vector3(rect.size.x, rect.size.y, 0.25 - bestes))
	for mi in netze:  # auch was weiter weg von der Mitte vor dem Brett hängt (Fotos, Balken)
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var t: Transform3D = inv * mi.global_transform
		var ka: AABB = t * mi.mesh.get_aabb()
		if ka.size.x < 1.5 and ka.size.y < 1.5 and ka.intersects(zone) and not ka.intersects(nah):
			davor.append([Rect2(ka.position.x, ka.position.y, ka.size.x, ka.size.y), ka.end.z])
	for d in davor:  # Leisten und Dächer vor dem Brett: Feld kürzen, nie durch die Mitte
		var o: Rect2 = d[0]
		if d[1] < bestes + 0.012 or not rect.intersects(o) or o.has_point(m):
			continue
		var schnitte := []
		if o.position.x > m.x: schnitte.append(Rect2(rect.position, Vector2(o.position.x - rect.position.x, rect.size.y)))
		if o.end.x < m.x: schnitte.append(Rect2(Vector2(o.end.x, rect.position.y), Vector2(rect.end.x - o.end.x, rect.size.y)))
		if o.position.y > m.y: schnitte.append(Rect2(rect.position, Vector2(rect.size.x, o.position.y - rect.position.y)))
		if o.end.y < m.y: schnitte.append(Rect2(Vector2(rect.position.x, o.end.y), Vector2(rect.size.x, rect.end.y - o.end.y)))
		schnitte.sort_custom(func(x, y): return x.intersection(text).get_area() * 100.0 + x.get_area() > y.intersection(text).get_area() * 100.0 + y.get_area())  # die Schrift selbst zuletzt anschneiden
		if not schnitte.is_empty():
			rect = schnitte[0]
	return {"rect": rect, "z": bestes, "licht": _licht(stoff[0], stoff[1])} if rect.size.x > 0.03 and rect.size.y > 0.02 else {}


# ---------------------------------------------------------------- Prüfen (--schriftcheck, mit Bild)

## Alle Schriften einpassen, auflisten und als Bögen fotografieren (snap_schrift_TEIL_00.png ...). --teil=2/6: nur ein Sechstel, für parallele Läufe
func bogen() -> void:
	var teil := [1, 1]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--teil="):
			teil = Array(a.get_slice("=", 1).split("/")).map(func(x): return int(x))
	for i in 6:
		pruefen(Vector3.ZERO, true)
		await get_tree().process_frame
	get_tree().paused = true  # Spiel und Hauptbild stehen: nur noch das kleine Prüfbild wird gerechnet
	get_viewport().disable_3d = true
	main.ui_root.visible = false
	if main.local_player:
		main.local_player.visible = false
	const GR := Vector2i(400, 225)
	var sv := SubViewport.new()
	sv.size = GR
	sv.render_target_update_mode = SubViewport.UPDATE_DISABLED
	main.add_child(sv)
	var kam := Camera3D.new()
	kam.fov = 50.0
	kam.far = 40.0
	sv.add_child(kam)
	kam.current = true
	var gruppe := {}  # Label -> seine Gruppe
	for g in gruppen:
		for e in g.alle:
			gruppe[e.l] = g
	var bild: Image
	var n := 0
	var fotos := []  # [Mitte, Richtung, Umkreis, Nummer]
	for l in main.find_children("*", "Label3D", true, false):
		if l.text.strip_edges() == "" or l.get_viewport() != get_viewport():
			continue
		var g: Dictionary = gruppe.get(l, {})
		var a: AABB = l.global_transform * l.get_aabb()
		var m := a.get_center()
		var zeile := "\"%s\" bei=%s pos=%.0f,%.1f,%.0f zeile=%.0fcm k=%.2f brett=%s art=%s" % [l.text.replace("\n", "/").left(60), str(main.get_path_to(l)).left(50), m.x, m.y, m.z,
			l.font_size * l.pixel_size * l.global_basis.get_scale().y * 100.0, g.get("k", 1.0),
			"%.2fx%.2f" % [g.brett.rect.size.x, g.brett.rect.size.y] if not g.is_empty() and not g.brett.is_empty() else "-",
			"kamera" if l.billboard else ("eigen" if g.is_empty() else ("hell" if g.hell else "papier" if is_instance_valid(g.papier) else "brett %.2f" % g.brett.licht))]
		if not l.is_visible_in_tree() or l.modulate.a < 0.05:  # auch die Namen, die erst beim Hinschauen kommen
			if teil[0] == 1:
				print("SCHRIFT versteckt ", zeile)
			continue
		if posmod(hash(Vector3i((m * 2.0).round())), teil[1]) != teil[0] - 1 and teil[1] > 1:
			continue
		var zu: Vector3 = Vector3(0, 0, 1) if l.billboard else l.global_basis.z.normalized()
		var alt := fotos.filter(func(f): return f[0].distance_to(m) < f[2] and f[1].dot(zu) > 0.95)
		if not alt.is_empty():
			print("SCHRIFT mit %d %s" % [alt[0][3], zeile])
			continue
		print("SCHRIFT %d %s" % [n, zeile])
		var weit := clampf(a.size.length() * 1.5, 0.9, 9.0)
		fotos.append([m, zu, weit * 0.3, n])
		var auge: Vector3 = m + zu * weit + zu.cross(Vector3.UP) * weit * 0.2
		kam.look_at_from_position(auge, m, Vector3.UP if absf(zu.y) < 0.9 else -l.global_basis.y if zu.y < 0.0 else l.global_basis.y)
		sv.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		var im := sv.get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		if bild == null:
			bild = Image.create(GR.x * 4, GR.y * 4, false, Image.FORMAT_RGB8)
		bild.blit_rect(im, Rect2i(Vector2i.ZERO, GR), Vector2i(n % 4, (n / 4) % 4) * GR)
		n += 1
		if n % 16 == 0:
			_bogen_sichern(bild, teil[0], n / 16 - 1)
			bild = null
	if bild:
		_bogen_sichern(bild, teil[0], n / 16)
	print("SCHRIFT fertig ", n)


func _bogen_sichern(bild: Image, teil: int, nr: int) -> void:
	bild.save_png("user://snap_schrift_%d_%02d.png" % [teil, nr])
