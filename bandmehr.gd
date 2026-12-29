extends "res://spassort.gd"
## Runde 216: neue Arten, mit der Band zu spielen.
## - Singende Säge (Instrument 16): ein gebogenes Sägeblatt mit Bogen. Die Töne gleiten ineinander.
## - Taktstock (Instrument 17): eine kleine Axt. Wer dirigiert, hat die Tiere vom Waldrand als Chor, je Saite singt eine Gruppe. Je besser man
##   dirigiert, desto mehr Tiere stehen auf. Stehen alle zwölf, ist der Chor voll. Nach drei vollen Chören ist die Axt aus Gold.
## - Konzert im Regen: regnet es in der Welt, stehen Töpfe vor der Bühne. Jeder Tropfen macht einen Ton aus dem Akkord, jeder Treffer füllt einen Topf.
##   Volle Töpfe laufen über, danach steht ein Regenbogen über der Band. Nach drei Regenbögen sind die Töpfe aus Gold.
## Dazu bandfrage.gd (Frage und Antwort) und bandfilm.gd (Musik zum Stummfilm), beide hängen hier.
## Gemerkt: main.prog.bandmehr {chor: {Name: Zahl}, regen: Zahl, film: {Name: [Enden]}, frage: {Spielerzahl: [Runden, Namen]}}

const SATZ := preload("res://bandsatz.gd")
const BUEHNE := preload("res://bandbuehne.gd")
const SAEGE := 16
const STOCK := 17
const CHOR_AB := 4              # so viele Tiere singen von Anfang an
const CHOR_JE := 4              # und nach so vielen Treffern am Stück kommt eins dazu
const GOLD_AB := 3
const TOPF_VOLL := 12           # so viele Treffer füllen einen Topf
const BOGEN_AB := 4             # so oft muss es überlaufen, dann kommt der Regenbogen
const TOEPFE := [Vector3(0.9, 0, -2.2), Vector3(0.3, 0, -1.35), Vector3(0.0, 0, 0.0), Vector3(0.3, 0, 1.35), Vector3(0.9, 0, 2.2)]   # vom Saal aus, +X = zur Band
const STRICHE := 150
## Tiere je Saite, von links nach rechts am Waldrand (Nummern aus banddschungel.gd)
static var GRUPPEN := [[11, 7, 3], [5, 0, 9], [2, 10, 1], [4, 6, 8]]

var frage: Node
var film: Node
var singt: Array = []           # Stimmen der Säge
var singt_i := 0
var ton_alt := 1.0
var chor := 0
var chor_key := -1              # Host: in diesem Lied schon gezählt
var hops := {}                  # Tier -> Schwung
var fuell := [0.0, 0.0, 0.0, 0.0, 0.0]
var spritz := [9.0, 9.0, 9.0, 9.0, 9.0]
var stups := [0.0, 0.0, 0.0, 0.0, 0.0]
var ueber := 0
var nass_key := -1
var bogen_key := -1             # Host
var tropf_i := -1
var toepfe: MultiMesh
var streifen: MultiMeshInstance3D
var bogen: MeshInstance3D
var regen_stoff: ShaderMaterial
var bogen_da := 0.0
var nass := 0.0


func _ready() -> void:
	frage = preload("res://bandfrage.gd").new()
	frage.name = "Frage"
	film = preload("res://bandfilm.gd").new()
	film.name = "Film"
	for n in [frage, film]:
		n.main = main
		n.fk = fk
		add_child(n)


func fuer_neue(id: int) -> void:
	frage.fuer_neue(id)


func daten() -> Dictionary:
	return {"chor": {}, "regen": 0, "film": {}, "frage": {}}.merged(main.prog.get("bandmehr", {}), true).duplicate(true)


func merken(d: Dictionary) -> void:
	main.prog["bandmehr"] = d
	main.sync_prog.rpc(main.prog)


## Alle Rechner, aus bandheld._getroffen und bandfrei.klingt: dieser Spieler hat auf dieser Saite getroffen
func getroffen(s: int, saite: int) -> void:
	film.tipp(saite)
	if regnet() and main.juke.playing:
		_fuellen((saite + s) % 5)


func daneben() -> void:
	film.stolpern()


# ---------------------------------------------------------------- Töne

## Aus bandheld._eigener_ton
func ton(w: int, s_saite: int, note: int, dauer: int, wo: Vector3) -> void:
	if w == STOCK:
		_chor_ton(s_saite, note, dauer)
	else:
		_saege(note, dauer, wo)


## Die Säge kennt keine Stufen: jeder Ton gleitet vom letzten herüber
func _saege(note: int, dauer: int, wo: Vector3) -> void:
	if singt.is_empty():
		for i in 4:
			var p := AudioStreamPlayer3D.new()
			p.unit_size = 10.0
			p.max_distance = 80.0
			p.max_db = 0.0
			p.bus = main.juke.band_bus()
			add_child(p)
			singt.append(p)
	while note < 62:
		note += 12
	while note > 86:
		note -= 12
	main.juke.dampfe(singt[singt_i])
	singt_i = (singt_i + 1) % singt.size()
	var p: AudioStreamPlayer3D = singt[singt_i]
	p.global_position = wo
	var kl: Array = main.juke.klang(main.juke.SAEGE + note)
	var f: float = main.juke.hz(note)
	main.juke.halte(p, kl[0], kl[1] * clampf(ton_alt / f, 0.6, 1.6), -6.0, clampi(dauer, 260, 2600), 260)
	p.create_tween().tween_property(p, "pitch_scale", kl[1], 0.11).set_trans(Tween.TRANS_SINE)
	ton_alt = f


## Die Gruppe zu dieser Saite singt den Ton und den Akkord dazu
func _chor_ton(saite: int, note: int, dauer: int) -> void:
	var g: Array = GRUPPEN[saite].filter(func(t): return t in gaeste())
	if g.is_empty():
		g = [GRUPPEN[saite][1]]
	while note < 57:
		note += 12
	while note > 76:
		note -= 12
	var akk: Array = main.juke.akkord(main.juke.jetzt()) if main.juke.playing else [note, 4, 7]
	for i in g.size():
		var n: int = note
		if i > 0:
			n = note - 1 - posmod(note - 1 - int(akk[0]) - int(akk[i]), 12)   # Terz oder Quinte darunter
		hops[g[i]] = 1.0
		fk.bandshow.stimme(g[i], n, -5.0 if i == 0 else -11.0, maxi(320, dauer), 1.0 + 0.003 * i)


# ---------------------------------------------------------------- Dirigent

func dirigent() -> int:
	for s in fk.bandheld.wer:
		if int(fk.bandheld.wer[s][0]) == STOCK:
			return s
	return 0


## Wer gerade im Chor steht. Zuerst je Saite ein Tier, dann werden es immer mehr
func gaeste() -> Array:
	var out := []
	for i in chor:
		out.append(GRUPPEN[i % 4][[1, 0, 2][i / 4]])
	return out


func gold_stock(nm: String) -> bool:
	return int(main.prog.get("bandmehr", {}).get("chor", {}).get(nm, 0)) >= GOLD_AB


func _dirigieren(delta: float) -> void:
	var s := dirigent()
	if s == 0:
		chor = 0
		return
	var serie: int = int(fk.bandheld.pkt.get(s, [0, 0])[1])
	var soll := clampi(CHOR_AB + serie / CHOR_JE, CHOR_AB, 12)
	if soll > chor:
		chor = soll   # wer steht, bleibt bis zum Ende vom Lied stehen
	if serie == 0 and not main.juke.playing:
		chor = CHOR_AB
	for t in hops.keys():
		hops[t] = move_toward(hops[t], 0.0, delta * 3.2)
	if multiplayer.is_server() and chor >= 12 and main.juke.playing and chor_key != main.juke.start_ms:
		chor_key = main.juke.start_ms
		_chor_voll(main._pname(s))


func _chor_voll(nm: String) -> void:
	var d := daten()
	d.chor[nm] = int(d.chor.get(nm, 0)) + 1
	merken(d)
	voll_da.rpc(nm, int(d.chor[nm]))


@rpc("authority", "call_local", "reliable")
func voll_da(nm: String, n: int) -> void:
	if headless or not fk.bandheld.spiele:
		return
	fk.bandshow.sagen(tr("%s bekommt den goldenen Taktstock!") % nm if n == GOLD_AB else tr("Der ganze Wald singt!"))
	fk.bandshow.feuerwerk(3)
	main.play_sfx("fanfare", main.drum_p, -4.0)


## Aus banddschungel.bild: so hoch springt dieses Tier gerade
func hopser(t: int) -> float:
	var h: float = hops.get(t, 0.0)
	return 0.75 * sin(h * PI) if h > 0.0 else 0.0


# ---------------------------------------------------------------- Regen

func regnet() -> bool:
	return main.world_event in ["regen", "gewitter"]


func _fuellen(k: int) -> void:
	if nass_key != main.juke.start_ms:
		nass_key = main.juke.start_ms
		fuell = [0.0, 0.0, 0.0, 0.0, 0.0]
		ueber = 0
	fuell[k] += 1.0 / TOPF_VOLL
	if fuell[k] < 1.0:
		return
	fuell[k] = 0.15
	ueber += 1
	spritz[k] = 0.0
	if not headless and fk.bandheld.spiele:
		main.play_sfx("platsch", _topf_ort(k), -7.0, randf_range(1.1, 1.4))
		main.play_sfx("kicher", main.drum_p, -14.0)
		main.chips(_topf_ort(k) + Vector3(0, 0.6, 0), Color(0.4, 0.75, 1.0), 26)
	if ueber == BOGEN_AB and multiplayer.is_server() and bogen_key != main.juke.start_ms:
		bogen_key = main.juke.start_ms
		_host_bogen()


func _host_bogen() -> void:
	var d := daten()
	d.regen = int(d.regen) + 1
	merken(d)
	bogen_kommt.rpc(int(d.regen))


@rpc("authority", "call_local", "reliable")
func bogen_kommt(n: int) -> void:
	bogen_da = 25.0
	if headless or not fk.bandheld.spiele:
		return
	fk.bandshow.sagen(tr("Ein Regenbogen! Eure Töpfe sind jetzt aus Gold.") if n == GOLD_AB else tr("Ihr habt den Regenbogen herbeigespielt!"))
	main.play_sfx("funkeln", main.drum_p, -3.0)


func _topf_ort(k: int) -> Vector3:
	var saal: Node3D = fk.bandheld.ruhe.saal.saal
	return saal.global_transform * TOEPFE[k] if saal else main.drum_p


## Jede halbe Zählzeit fällt ein Tropfen in einen Topf und klingt nach dem Akkord
func _tropfen() -> void:
	var juke = main.juke
	var i: int = int(floorf(juke.puls() * 2.0)) if juke.playing else int(Time.get_ticks_msec() / 430)
	if i == tropf_i:
		return
	tropf_i = i
	if absi(hash(i * 7 + 3)) % 10 < 3:   # manchmal fällt keiner, sonst klingt es wie eine Nähmaschine
		return
	var k: int = [0, 2, 1, 4, 3, 1, 2, 0][posmod(i, 8)]
	stups[k] = 1.0
	var akk: Array = juke.akkord(juke.jetzt()) if juke.playing else [57, 3, 7]
	var n: int = 72 + posmod(int(akk[0]), 12) + [0, int(akk[1]), int(akk[2]), 12, 12 + int(akk[1])][k]
	main.play_sfx("marimba", _topf_ort(k), -15.0, pow(2.0, (n - 72) / 12.0), true)
	main.play_sfx("z_tropf", _topf_ort(k), -16.0, 0.9 + 0.12 * k)


func _regen(delta: float) -> void:
	nass = move_toward(nass, 1.0 if regnet() else 0.0, delta * 0.6)
	bogen_da = maxf(0.0, bogen_da - delta)
	if nass <= 0.0 and bogen_da <= 0.0 and toepfe == null:
		return
	if toepfe == null:
		_regen_bauen()
	var an := nass > 0.0
	streifen.visible = an
	(toepfe.get_meta("bild") as Node3D).visible = an
	bogen.visible = bogen_da > 0.0
	if bogen.visible:
		(bogen.material_override as ShaderMaterial).set_shader_parameter("kraft", minf(1.0, bogen_da * 0.5) * minf(1.0, (25.0 - bogen_da) * 0.7))
	if not an:
		return
	regen_stoff.set_shader_parameter("kraft", nass)
	if regnet():
		_tropfen()
	var gold: bool = int(main.prog.get("bandmehr", {}).get("regen", 0)) >= GOLD_AB
	for k in 5:
		stups[k] = move_toward(stups[k], 0.0, delta * 5.0)
		spritz[k] += delta
		var hoch: float = maxf(0.0, sin(minf(spritz[k] / 0.7, 1.0) * PI))
		var b := Basis(Vector3.UP, k * 1.3).scaled(Vector3(1.0 + 0.09 * stups[k], 1.0 - 0.16 * stups[k], 1.0 + 0.09 * stups[k]) * 1.15 * maxf(nass, 0.01))
		toepfe.set_instance_transform(k, Transform3D(b, TOEPFE[k] + Vector3(0, 0.12 * hoch, 0)))
		toepfe.set_instance_custom_data(k, Color(clampf(fuell[k], 0.0, 1.0), hoch, 0, 0))
		toepfe.set_instance_color(k, Color(1.5, 1.12, 0.35) if gold else Color.WHITE)


func _regen_bauen() -> void:
	var saal: RefCounted = fk.bandheld.ruhe.saal
	var w := Node3D.new()
	w.name = "BandRegen"
	saal.saal.add_child(w)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = true
	mm.mesh = main.glb_mesh(BUEHNE.GLB, "Topf")
	mm.instance_count = 5
	toepfe = mm
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = BUEHNE.stoff(6)
	mi.custom_aabb = AABB(Vector3(-2, 0, -4), Vector3(5, 3, 8))
	w.add_child(mi)
	mm.set_meta("bild", mi)
	var q := QuadMesh.new()
	q.size = Vector2(0.03, 0.8)
	var sm := MultiMesh.new()
	sm.transform_format = MultiMesh.TRANSFORM_3D
	sm.use_custom_data = true
	sm.mesh = q
	sm.instance_count = STRICHE
	for i in STRICHE:
		sm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(randf_range(-6.0, 9.0), 0, randf_range(-8.0, 8.0))))
		sm.set_instance_custom_data(i, Color(randf(), randf(), 0, 0))
	streifen = MultiMeshInstance3D.new()
	streifen.multimesh = sm
	streifen.custom_aabb = AABB(Vector3(-8, -1, -9), Vector3(18, 12, 18))
	regen_stoff = ShaderMaterial.new()
	regen_stoff.shader = preload("res://shaders/bandregen.gdshader")
	streifen.material_override = regen_stoff
	w.add_child(streifen)
	bogen = MeshInstance3D.new()
	bogen.mesh = _bogen_netz()
	bogen.position = Vector3(10.5, -1.0, 0)
	var bs := ShaderMaterial.new()
	bs.shader = regen_stoff.shader
	bs.set_shader_parameter("bogen", true)
	bogen.material_override = bs
	w.add_child(bogen)
	for g: GeometryInstance3D in [mi, streifen, bogen]:
		g.layers = saal.BIT
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _bogen_netz() -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	for i in 33:
		var w := PI * i / 32.0
		for r in 2:
			v.append(Vector3(0, sin(w) * (6.3 + 1.5 * r), cos(w) * (8.0 + 1.5 * r)))
			uv.append(Vector2(i / 32.0, r))
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = uv
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, a)
	return m


# ---------------------------------------------------------------- Jedes Bild

func _process(delta: float) -> void:
	if main == null or not main.in_game or main.juke == null or main.prog.is_empty() or fk.bandheld == null:
		return
	_dirigieren(delta)
	var b: Node = fk.bandheld
	if headless or not b.spiele or not b.ruhe.an:
		return
	_regen(delta)


# ---------------------------------------------------------------- Am Körper (bandheld._instrument und arme)

func instrument(n: Node3D, w: int, nm: String) -> void:
	var st := BUEHNE.stoff(0)
	for t in (["Saege", "Bogen"] if w == SAEGE else ["Taktaxt"]):
		var mi := MeshInstance3D.new()
		mi.name = t
		mi.mesh = main.glb_mesh(BUEHNE.GLB, t)
		mi.material_override = st
		n.add_child(mi)
	if w == STOCK and gold_stock(nm):
		var g := StandardMaterial3D.new()
		g.albedo_color = Color(1.0, 0.76, 0.2)
		g.metallic = 0.5
		g.roughness = 0.3
		g.emission_enabled = true
		g.emission = Color(0.5, 0.32, 0.02)
		n.get_node("Taktaxt").material_override = g


## Gibt die beiden Hände zurück und bewegt Bogen oder Axt mit. stoss: wie frisch jede Saite getroffen ist
func haende(n: Node3D, w: int, stoss: Array) -> Array:
	var li: float = maxf(stoss[0], stoss[1])
	var re: float = maxf(stoss[2], stoss[3])
	if w == SAEGE:
		var zug := 0.22 * (re - li)
		(n.get_node("Saege") as Node3D).rotation.z = 0.10 * (li - re)
		var bo: Node3D = n.get_node("Bogen")
		bo.position = Vector3(0.12 + zug, 1.12, -0.6)
		bo.rotation.z = 0.12
		return [Vector3(-0.08 + 0.06 * (li - re), 1.6, -0.5), Vector3(0.55 + zug, 1.17, -0.6)]
	var ax: Node3D = n.get_node("Taktaxt")
	var r := Vector3(0.34 + 0.34 * stoss[3] - 0.42 * stoss[1], 1.25 + 0.3 * stoss[2] - 0.32 * stoss[0], -0.5)
	ax.position = r
	ax.rotation = Vector3(-0.5 - 0.5 * stoss[0], 0, -0.7 * stoss[3] + 0.7 * stoss[1])
	return [Vector3(-0.42 - 0.2 * stoss[0], 1.15 + 0.25 * maxf(li, re), -0.42), r]


# ---------------------------------------------------------------- Fenster

func kachel(o: Control) -> void:
	frage.kachel(o)
	film.kachel(o)
	if regnet():
		main.guistil.hinweis(o, "Draußen regnet es. Vor der Bühne stehen Töpfe, und jeder Tropfen macht einen Ton. Spielt so gut, dass sie überlaufen!")


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alle := []
	for g in GRUPPEN:
		alle.append_array(g)
	alle.sort()
	if alle != range(12):
		f.append("bandmehr: nicht jedes Tier singt genau einmal %s" % [alle])
	for t in ["saege", "taktaxt", "film", "frage"]:
		if main.icon_tex("bi_" + t) == null:
			f.append("bandmehr: Bild bi_%s fehlt" % t)
	var b: Node = fk.bandheld
	var ich: int = main._my_id()
	var merk := [main.prog.get("bandmehr"), b.wer, b.pkt, main.world_event, main.juke.playing, main.juke.start_ms]
	main.prog.erase("bandmehr")
	b.wer = {ich: [STOCK, 0, 0, 0]}
	b.pkt = {ich: [0, 0]}
	main.juke.playing = true
	chor = 0
	_dirigieren(0.1)
	if gaeste().size() != CHOR_AB or chor_key == main.juke.start_ms:
		f.append("bandmehr: Chor fängt mit %d an" % gaeste().size())
	b.pkt = {ich: [0, 40]}
	for i in 3:
		main.juke.start_ms += 1000
		_dirigieren(0.1)
		_dirigieren(0.1)
	if gaeste().size() != 12 or not gold_stock(main._pname(ich)) or int(daten().chor.get(main._pname(ich), 0)) != 3:
		f.append("bandmehr: Chor voll zählt falsch %s" % [daten().chor])
	main.world_event = "regen"
	nass_key = -1
	for i in 200:
		getroffen(ich, i % 4)
	if int(daten().regen) != 1:
		f.append("bandmehr: Regenbogen %s" % [daten().regen])
	main.world_event = ""
	var u := ueber
	for i in 100:
		getroffen(ich, i % 4)
	if ueber != u:
		f.append("bandmehr: Töpfe ohne Regen")
	bogen_da = 0.0
	b.wer = merk[1]
	b.pkt = merk[2]
	main.world_event = merk[3]
	main.juke.playing = merk[4]
	main.juke.start_ms = merk[5]
	chor = 0
	f.append_array(film.selbsttest())
	f.append_array(frage.selbsttest())
	if merk[0] == null:
		main.prog.erase("bandmehr")
	else:
		main.prog["bandmehr"] = merk[0]
	return f


func posen() -> void:
	var b: Node = fk.bandheld
	main.shot_posen.append(["bm_regen", func():
		await b._szene(SAEGE, 15200.0)
		set_event_bild()
		fk.banddschungel.da = [0, 3, 6]
		for k in 40:
			_fuellen(k % 5)
		await get_tree().create_timer(1.6).timeout
		bogen_da = 20.0
		spritz = [0.3, 9.0, 0.35, 9.0, 0.3]
		film.szene("regen")
		await get_tree().create_timer(0.12).timeout])
	main.shot_posen.append(["bm_chor", func():
		main.world_event = ""
		b.wer.clear()
		for s in b.bahnen.keys():
			b.bahnen[s].n.queue_free()
			b.bahnen.erase(s)
		await b._szene(STOCK, 15200.0)
		b.pkt[main._my_id()] = [4000, 40]
		b.bahnen[main._my_id()].l.serie = 40
		await get_tree().create_timer(1.8).timeout
		for t in 12:
			hops[t] = 0.5
			fk.bandshow.stimme(t, 64, -20.0, 300, 1.0)
		await get_tree().create_timer(0.05).timeout])
	main.shot_posen.append(["bm_ichsaege", func(): await _figur(SAEGE)])
	main.shot_posen.append(["bm_ichstock", func(): await _figur(STOCK)])
	main.shot_posen.append(["bm_frage", func():
		b.cam.make_current()
		b.ebene.visible = true
		b.wer = {main._my_id(): [SATZ.RONNY, 0, 0, 0]}
		main.juke.stop()
		b.stand(b.wer)
		await get_tree().create_timer(0.6).timeout
		frage.stand({"ph": "nach", "wer": main._my_id(), "von": 0, "n": 5, "k": 2, "runde": 4, "ban": 2, "rek": 7})
		b.bild_t = -1.0
		await get_tree().create_timer(1.0).timeout])


func set_event_bild() -> void:
	main.world_event = "regen"
	main.event_left = 90.0


func _figur(w: int) -> void:
	var b: Node = fk.bandheld
	b.ebene.visible = false
	var p: Node3D = main._player(240)
	if p == null:
		p = main._spawn_player(240)
		p.player_name = "Mia"
	b.wer[240] = [w, 3, 1, 0]
	var c := Camera3D.new()
	c.fov = 38.0
	main.add_child(c)
	var a: Transform3D = main.dorf.anker_xf()
	for n in 50:
		p.global_position = a * Vector3(-0.6, 0.05, 2.7)
		p.target_pos = p.global_position
		p.model.global_rotation.y = PI / 2.0 + a.basis.get_euler().y
		if b.bahnen.has(240):
			b.bahnen[240].n.blitz = [0.0, 0.0, 0.0, 0.7]
		c.global_position = a * Vector3(-3.6, 1.6, 3.9)
		c.look_at(a * Vector3(-0.6, 1.1, 2.7))
		c.cull_mask = b.cam.cull_mask
		c.environment = b.cam.environment
		c.make_current()
		await get_tree().process_frame
