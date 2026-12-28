extends Node
## Runde 207: Band-Zauber. Die goldenen Stellen liegen auf jeder Notenbahn zur selben Zeit im Lied (bandnoten.stellen). Trifft jeder Mitspieler
## dieselbe goldene Stelle (ab drei Leuten darf einer fehlen), spannt sich ein leuchtendes Band von Bahn zu Bahn und auf die Bühne. Nach vier Stellen brennt das Harz bei allen.
## Jeder Rechner sagt dem Host, was der eigene Spieler geschafft hat (req_stelle), der Host zählt und sagt es allen (stelle).
## Dazu sieht jeder seine Mitspieler live in kleinen Bildern (malen, aus bandheld_bild.gd).
## Hängt unter bandheld.gd (b). anteil() macht das Trinkgeld zusammen so gut wie allein (bandhut.gd).

const BN := preload("res://bandnoten.gd")
const BAHN := preload("res://bandbahn.gd")
const VOLL := 4                 # nach so vielen Stellen zündet das Harz bei allen
const TEIL := 0.6               # so viel einer goldenen Stelle muss man treffen
const BAND_MS := 2800
const ZU_SPAET := 4000          # so lange nach dem Ende einer Stelle zählt der Host noch (Internet, Vorlauf beim Hören)
const BILD_PX := 160
enum {LEER, GETROFFEN, DANEBEN}

var main: Node
var fk: Node
var b: Node
var n := 0                      # gemeinsame Stellen in diesem Lied
var an_bis := 0                 # so lange leuchtet das Band
var feuer_bis := 0
var band: MeshInstance3D
var stoff: StandardMaterial3D
var bilder := {}                # Mitspieler -> {vp, cam}
var bild_ms := 0
var bild_i := 0
var gold_bis := {}              # Mitspieler -> so lange leuchtet sein Bild: er hat gerade eine goldene Scheibe getroffen
# ich
var key := -1
var orte := []                  # [[von, bis], ...]
var gemeldet := {}
var erklaert := false
# Host
var stand := {}                 # Stelle -> {Spieler: LEER oder GETROFFEN}
var fertig := {}


func neu() -> void:
	n = 0
	stand.clear()
	fertig.clear()
	key = -1


func fuer_neue(id: int) -> void:
	if n > 0:
		zahl.rpc_id(id, n)


@rpc("authority", "call_remote", "reliable")
func zahl(neu_n: int) -> void:
	n = neu_n


## Host: wie viel vom Zauber hat dieses Lied gehabt? 1 = die Band hat zusammen gezündet
func anteil() -> float:
	return minf(1.0, float(n) / VOLL)


# ---------------------------------------------------------------- Mein Teil

func _process(_delta: float) -> void:
	if main == null or b.headless or not main.in_game:
		return
	_bilder()
	_band()
	var ba = b.bahnen.get(main._my_id())
	if ba == null or ba.l == null or ba.fertig or b.ueb or b.wer.size() < 2 or main.juke.lied.is_empty():
		return
	if not erklaert and b.anzeige.art_t <= 0.0:
		erklaert = true
		b.anzeige.art = "Trefft zusammen die goldenen Scheiben. Dann zaubert eure Band!"
		b.anzeige.art_t = b.anzeige.ART_S
	pruefen(ba.l, ba.key, b.meine_zeit())


## Welche goldenen Stellen habe ich gerade geschafft? Jede wird einmal gemeldet
func pruefen(l: RefCounted, lied: int, t: float) -> void:
	if key != lied:
		key = lied
		orte = BN.stellen(main.juke.lied.schlag)
		gemeldet = {}
	for k in orte.size():
		if gemeldet.has(k) or t < orte[k][0] - 200.0:
			continue
		var da := 0
		var gut := 0
		for i in l.noten.size():
			if l.noten[i][0] >= orte[k][0] and l.noten[i][0] < orte[k][1]:
				da += 1
				gut += int(l.st[i] == 1)
		if da > 0 and gut >= ceili(da * TEIL):
			gemeldet[k] = true
			req_stelle.rpc_id(1, k, GETROFFEN)
		elif t > orte[k][1] + 200.0:
			gemeldet[k] = true
			req_stelle.rpc_id(1, k, LEER if da == 0 else DANEBEN)  # LEER: mein Instrument hat hier Pause, ich halte niemanden auf


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_stelle(k: int, was: int) -> void:
	if multiplayer.is_server():
		melden(main._sender(), k, was, main.juke.jetzt())


func melden(s: int, k: int, was: int, t: int) -> void:
	if not b.wer.has(s) or fertig.has(k) or not main.juke.playing or main.juke.auto or main.juke.lied.is_empty():
		return
	var alle: Array = BN.stellen(main.juke.lied.schlag)
	if k < 0 or k >= alle.size() or t < alle[k][0] - 1000 or t > alle[k][1] + ZU_SPAET:
		return
	stand.get_or_add(k, {})[s] = clampi(was, LEER, DANEBEN)
	_zaehlen(k)


## Geht jemand mitten in einer goldenen Stelle weg, warten die anderen nicht mehr auf ihn
func einer_weniger() -> void:
	if not main.juke.playing or main.juke.lied.is_empty():
		return
	var alle: Array = BN.stellen(main.juke.lied.schlag)
	for k in stand:
		if not fertig.has(k) and k < alle.size() and main.juke.jetzt() < alle[k][1] + ZU_SPAET:
			_zaehlen(k)


func _zaehlen(k: int) -> void:
	var mit: Array = b.wer.keys().filter(func(x): return stand[k].has(x) or not _handy_weg(x))
	if mit.any(func(x): return not stand[k].has(x)) or mit.filter(func(x): return stand[k][x] == GETROFFEN).size() < 2:
		return
	if mit.filter(func(x): return stand[k][x] == DANEBEN).size() > (1 if mit.size() > 2 else 0):  # Runde 208: ab drei Leuten darf einer danebenhauen
		return
	fertig[k] = true
	stelle.rpc(n + 1)


## Wer sein Handy kurz weggelegt hat, meldet nichts: auf ihn warten die anderen nicht
func _handy_weg(s: int) -> bool:
	var p = main._player(s)
	return p != null and p.handy_weg


# ---------------------------------------------------------------- Alle

@rpc("authority", "call_local", "reliable")
func stelle(neu_n: int) -> void:
	n = neu_n
	var feuer: bool = n % VOLL == 0
	an_bis = Time.get_ticks_msec() + (int(BN.Lauf.HARZ_MS) if feuer else BAND_MS)
	if feuer:
		feuer_bis = an_bis
		for s in b.bahnen:
			var l: RefCounted = b.bahnen[s].l
			if l:
				l.harz_bis = (b.meine_zeit() if s == main._my_id() else b.zeit()) + l.HARZ_MS
		b.fest(main._my_id())
	if b.headless:
		return
	for p in _punkte():
		main.chips(p, BAHN.GOLD, 30 if feuer else 12)
	main.play_sfx("ping", main.drum_p, 0.0, [1.0, 1.12, 1.26, 1.5][(n - 1) % VOLL])
	if b.spiele and b.anzeige:
		b.anzeige.wort("Band-Zauber! Bei allen brennt das Harz!" if feuer else "Zusammen getroffen!", 0)


# ---------------------------------------------------------------- Das Band

## Von Bahn zu Bahn, an beiden Enden hinauf auf die Bühne
func _punkte() -> Array:
	var a: Transform3D = main.dorf.anker_xf()
	var zurueck := a.affine_inverse()
	var l := []
	for s in b.bahnen:
		l.append(b.bahnen[s].n.global_transform * Vector3(0, 1.45, -BAHN.HINTEN - 0.3))
	l.sort_custom(func(x, y): return (zurueck * x).z < (zurueck * y).z)
	if l.is_empty():
		return l
	return [a * Vector3(b.BAND_X, 2.3, -2.6)] + l + [a * Vector3(b.BAND_X, 2.3, 2.6)]


func _band() -> void:
	var jetzt := Time.get_ticks_msec()
	if jetzt > an_bis or b.bahnen.size() < 2:
		if band:
			band.visible = false
		return
	if band == null:
		stoff = StandardMaterial3D.new()
		stoff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		stoff.cull_mode = BaseMaterial3D.CULL_DISABLED
		stoff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		stoff.vertex_color_use_as_albedo = true
		band = MeshInstance3D.new()
		band.mesh = ImmediateMesh.new()
		band.material_override = stoff
		band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		main.add_child(band)
	band.visible = true
	var p := _punkte()
	var t := jetzt * 0.001
	var da := minf(1.0, (an_bis - jetzt) / 500.0)
	var im: ImmediateMesh = band.mesh
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in p.size() - 1:
		for k in 13:
			var x := k / 12.0
			var m: Vector3 = p[i].lerp(p[i + 1], x)
			m.y += sin(x * PI) * (0.35 if i > 0 and i < p.size() - 2 else 0.8) + 0.07 * sin(t * 6.0 + (i + x) * 5.0)
			var breit := 0.09 + 0.03 * sin(t * 9.0 + (i + x) * 9.0)
			var c: Color = BAHN.GOLD.lerp(BAHN.FARBEN[(i + int(t * 3.0)) % 4], 0.35 if jetzt < feuer_bis else 0.0)
			c.a = 0.85 * da
			im.surface_set_color(c.lightened(0.25 * (0.5 + 0.5 * sin(t * 8.0 - (i + x) * 6.0))))
			im.surface_add_vertex(m + Vector3(0, breit, 0))
			im.surface_set_color(c)
			im.surface_add_vertex(m - Vector3(0, breit, 0))
	im.surface_end()


# ---------------------------------------------------------------- Mitspieler sehen

## Für jeden Mitspieler eine kleine Kamera vor seinem Gesicht. Sie sieht nur drei Meter weit
func _bilder() -> void:
	var ich: int = main._my_id()
	for s in bilder.keys():
		if not b.spiele or not b.wer.has(s) or main._player(s) == null:
			bilder[s].vp.queue_free()
			bilder.erase(s)
	if not b.spiele:
		return
	for s in b.wer:
		var p = main._player(s)
		if s == ich or p == null:
			continue
		if not bilder.has(s):
			bilder[s] = _kamera()
		var c: Camera3D = bilder[s].cam
		var m: Basis = p.model.global_basis.orthonormalized()
		c.global_position = p.global_position + m * Vector3(-0.6, 1.6, -2.3)  # auf der Seite ohne Notenbahn
		c.look_at(p.global_position + Vector3(0, 1.2, 0))
	# Runde 208: jedes Bild malte die Bühne noch einmal, zu fünft kostete das am Handy die Hälfte der Zeit. Jetzt reihum, am Handy jedes zehnmal je Sekunde
	var jetzt := Time.get_ticks_msec()
	if not bilder.is_empty() and jetzt - bild_ms >= (100 if main.mobile else 33) / bilder.size():
		bild_ms = jetzt
		bild_i = (bild_i + 1) % bilder.size()
		bilder.values()[bild_i].vp.render_target_update_mode = SubViewport.UPDATE_ONCE


func _kamera() -> Dictionary:
	var vp := SubViewport.new()
	vp.size = Vector2i(BILD_PX, BILD_PX)
	vp.positional_shadow_atlas_size = 0
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)
	var c := Camera3D.new()
	c.fov = 36.0
	c.near = 1.4  # wer davor vorbeiläuft, stört nicht
	c.far = 3.3
	c.set_cull_mask_value(fk.SPRECH_EBENE, false)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.36, 0.22, 0.12)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(1.0, 0.92, 0.8)
	e.ambient_light_energy = 0.8
	c.environment = e
	vp.add_child(c)
	c.make_current()
	return {"vp": vp, "cam": c}


## In die Anzeige (bandheld_bild.gd) malen: die Mitspieler, darunter vier Sterne für den Zauber. r: linke obere Ecke und Breite
func malen(a: Control, x: float, y: float, breit: float) -> void:
	var jetzt := Time.get_ticks_msec()
	var an: bool = jetzt < an_bis
	var g := minf(84.0, (breit - 14.0 * (bilder.size() - 1)) / maxi(1, bilder.size()))
	var i := 0
	for s in bilder:
		var r := Rect2(x + breit - (i + 1) * g - i * 14.0, y, g, g)
		var gold: bool = an or jetzt < int(gold_bis.get(s, 0))
		if gold:
			r = r.grow(3.0 + 3.0 * sin(jetzt * 0.012))
		a.draw_rect(r.grow(4.0), a.GOLD if gold else Color(0.25, 0.14, 0.06))
		a.draw_texture_rect(bilder[s].vp.get_texture(), r, false)
		i += 1
	var voll: int = VOLL if jetzt < feuer_bis else n % VOLL
	for k in VOLL:
		a._stern(Vector2(x + breit - 110.0 + k * 28.0, y - 32.0), 11.0, a.GOLD if k < voll else Color(0.35, 0.22, 0.12))
	a._text(tr("Band-Zauber"), Vector2(x + 24.0, y - 26.0), 18, a.CREME)


# ---------------------------------------------------------------- Prüfen (aus bandheld_pruef.selbsttest, ich und 77 stehen an der Bahn, ein Lied läuft)

func selbsttest(ich: int, gast: int) -> Array:
	var f := []
	neu()
	var o: Array = BN.stellen(main.juke.lied.schlag)
	if o.size() < VOLL + 1:
		return ["bandzauber: nur %d goldene Stellen" % o.size()]
	melden(ich, 0, GETROFFEN, o[0][1])
	if n != 0:
		f.append("bandzauber: einer allein zaubert")
	melden(gast, 0, GETROFFEN, o[0][1] + ZU_SPAET + 1)
	if n != 0:
		f.append("bandzauber: viel zu spät zählt")
	melden(gast, 0, GETROFFEN, o[0][1])
	melden(gast, 0, GETROFFEN, o[0][1])
	melden(ich, 1, GETROFFEN, o[1][1])
	melden(gast, 1, LEER, o[1][1])  # nur einer hat etwas getroffen
	if n != 1:
		f.append("bandzauber: %d statt 1" % n)
	b.wer[78] = b.wer[gast]   # Runde 208: zu dritt darf einer danebenhauen, zu zweit nicht
	for x in [[ich, GETROFFEN], [gast, GETROFFEN], [78, DANEBEN]]:
		melden(x[0], 1, x[1], o[1][1])
	b.wer.erase(78)
	if n != 2:
		f.append("bandzauber: zu dritt %d statt 2" % n)
	b.wer[78] = b.wer[gast]   # Runde 210: einer von drei hat sein Handy weggelegt, die anderen zaubern weiter
	main._player(gast).handy_weg = true
	for x in [ich, 78]:
		melden(x, 2, GETROFFEN, o[2][1])
	main._player(gast).handy_weg = false
	b.wer.erase(78)
	if n != 3:
		f.append("bandzauber: ein weggelegtes Handy hält alle auf (%d)" % n)
	fertig.erase(2)
	stand.erase(2)
	b.wer[78] = b.wer[gast]   # der Dritte geht mitten in der goldenen Stelle weg
	var beginn: int = main.juke.start_ms
	main.juke.start_ms = Time.get_ticks_msec() - int(o[2][1])
	for x in [ich, gast]:
		melden(x, 2, GETROFFEN, o[2][1])
	b.wer.erase(78)
	einer_weniger()
	main.juke.start_ms = beginn
	if n != 4:
		f.append("bandzauber: wer weggeht, hält alle auf (%d)" % n)
	fertig.erase(2)
	stand.erase(2)
	n = 1
	b.fest_bis = 0
	for k in [2, 3, 4]:
		for s in [ich, gast]:
			melden(s, k, GETROFFEN, o[k][1])
	if n != 4 or anteil() != 1.0 or not b.springt():
		f.append("bandzauber: nach vier Stellen %d, springt %s" % [n, b.springt()])
	var hut: Node = fk.bandhut
	for mit in range(2, 6):
		var allein: float = hut.wert(1.0, 9, 0, 0, 1)
		var ohne: float = hut.wert(1.0, 9, 0, 0, mit) * hut.zauber_mal(mit, 0.0)
		var voll: float = hut.wert(1.0, 9, 0, 0, mit) * hut.zauber_mal(mit, 1.0)
		if ohne > allein * 0.85 or voll < allein or voll > allein * 1.1:
			f.append("bandzauber: Trinkgeld zu %d: %.2f, mit Zauber %.2f, allein %.2f" % [mit, ohne, voll, allein])
	if hut.zauber_mal(1, 1.0) != 1.0:
		f.append("bandzauber: allein ändert sich das Trinkgeld")
	b.fest_bis = 0
	neu()
	return f


func posen() -> void:
	main.shot_posen.append(["bz_band", func():  # nach bh_zusammen: drei stehen da
		n = 1
		stelle(2)
		an_bis = Time.get_ticks_msec() + 60000
		await get_tree().create_timer(0.5).timeout])
	main.shot_posen.append(["bz_feuer", func():
		stelle(4)
		an_bis += 60000
		feuer_bis = an_bis
		await get_tree().create_timer(0.6).timeout])
