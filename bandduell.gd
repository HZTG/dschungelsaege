extends "res://spassort.gd"
## Runde 219: das Band-Duell. Der vierte Knopf zwischen zwei Liedern (bandwahl.gd) schaltet weiter: zusammen, gegeneinander, Duell gegen die Goldschnäbel.
## Im Duell stehen die drei Vögel mit im Konzertsaal und spielen dasselbe Lied. Man sieht sofort, wer vorn liegt: Das Publikum lehnt sich zu dem, der gerade
## besser spielt, oben zieht ein Balken hin und her. Wer sein Harz zündet, wirft dem anderen eine nasse Socke auf die Bahn, Haare schütteln wirft sie herunter.
## Am Ende heben die zwölf Tiere ihre Kellen (bandkampf.gd rechnet und stimmt ab). Jeder Sieg gegen die Vögel steckt eine goldene Feder an euer Banner.
## Gemerkt: main.prog.bandduell {s: Siege, n: Duelle}

const BK := preload("res://baukasten.gd")
const VOEGEL := preload("res://goldschnaebel.gd")
const PLATZ_VOEGEL := Vector3(4.4, 1.1, 7.2)   # im Saal, rechts neben der Bühne
const LOHN := 6.0               # x Holzwert für einen Sieg
const SOCKE_S := 4.0
const FEDERN := 12              # mehr passen nicht ans Banner
const WUERFE := [0.38, 0.72]    # an diesen Stellen vom Lied werfen die Vögel
const SPOTT := ["Das nennst du Musik? Mein Ei klingt besser!", "Achtung, jetzt kommt mein Solo!", "Wir üben schon, seit wir geschlüpft sind!", "Hört ihr das? So klingt Gold!"]
const STAUNT := ["Iih! Eine nasse Socke!", "Meine Frisur!", "Das war unfair. Und kalt."]

var voegel: RefCounted
var stand_: Node3D
var blase: Label3D
var blase_t := 0.0
var socke: MeshInstance3D
var socke_t := 0.0
var staunt_t := 0.0
var vorn := 0.0                 # -1 = die Vögel führen, 1 = wir
var ziel := 0.0
var rechnen_t := 0.0
var geworfen := 0
var key := -1
var nass := 0                   # Host und alle: so oft hat es die Vögel erwischt
var federn: MultiMesh
var feder_n := -1


func daten() -> Dictionary:
	return {"s": 0, "n": 0}.merged(main.prog.get("bandduell", {}), true)


func an() -> bool:
	return fk.bandkampf.modus == fk.bandkampf.DUELL


## So gut spielen die Vögel (wie bandkampf.wert, höchstens 115). Jeder Sieg macht sie ehrgeiziger, jede nasse Socke bringt sie raus
static func wert(siege: int, titel: String, nasse: int) -> float:
	return minf(78.0 + 3.0 * siege, 106.0) + float(absi(titel.hash()) % 9 - 4) - 2.5 * mini(nasse, 4)


## Aus bandkampf.entscheiden, nur beim Host
func gezaehlt(gewonnen: bool) -> void:
	var d := daten()
	d.n = int(d.n) + 1
	if gewonnen:
		d.s = int(d.s) + 1
		var g: float = fk.preis(LOHN)
		main.money += g
		main._send_team(0, "Ihr habt die Goldschnäbel besiegt! Sie zahlen %s Geld und stecken euch eine goldene Feder ans Banner." % main.fmt(g))
	main.prog["bandduell"] = d
	main.sync_prog.rpc(main.prog)


## Anteil getroffener Scheiben bis jetzt, -1 = noch zu wenig
func _anteil(s: int, t: float) -> float:
	var l = fk.bandheld.bahnen[s].l if fk.bandheld.bahnen.has(s) else null
	if l == null:
		return -1.0
	var n := 0
	var ja := 0
	for i in l.noten.size():
		if l.noten[i][0] > t - 250.0:
			break
		n += 1
		ja += 1 if l.st[i] == 1 else 0
	return float(ja) / n if n >= 6 else -1.0


## bandheld.fest: jemand hat sein Harz gezündet
func harz(s: int) -> void:
	if fk.bandkampf.modus == fk.bandkampf.GEGEN and s != main._my_id() and fk.bandheld.spiele:
		_socke_her(main._pname(s))
	elif an():
		nass += 1
		staunt_t = 3.0
		if stand_ and stand_.visible:
			main.play_sfx("st_patsch", main.drum_p, -3.0, 0.9)
			_sagen(STAUNT[nass % STAUNT.size()])


func _socke_her(von: String) -> void:
	if headless or fk.bandheld.cam == null:
		return
	if socke == null or not is_instance_valid(socke):
		socke = MeshInstance3D.new()
		socke.mesh = fk.bandpogo._socke()
		socke.material_override = fk.bandshow.BUEHNE.stoff(0)
		socke.set_meta("im_saal", true)
		socke.layers = fk.bandheld.ruhe.saal.BIT
		socke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fk.bandheld.cam.add_child(socke)
	socke_t = SOCKE_S
	socke.set_meta("x", randf_range(-0.16, 0.16))
	main.play_sfx("st_patsch", null, -3.0, 0.8)
	fk.bandshow.sagen(tr("Nasse Socke von %s! Schüttel die Haare, dann fliegt sie weg.") % main.SPRACHE.verdecken(von))


## bandhaare.schuetteln: einmal schütteln, weg ist sie
func weg_damit() -> void:
	if socke_t > 0.5:
		socke_t = 0.5
		main.play_sfx("wusch", null, -6.0, 1.3)


func _sagen(t: String) -> void:
	if blase:
		blase.text = tr(t)
		blase_t = 3.5


func _bauen() -> void:
	var saal: RefCounted = fk.bandheld.ruhe.saal
	stand_ = Node3D.new()
	stand_.position = PLATZ_VOEGEL
	stand_.rotation.y = 0.96   # schräg zum Publikum
	saal.saal.add_child(stand_)
	var b := BK.new(8)
	b.rohr([Vector3(0, -PLATZ_VOEGEL.y, 0), Vector3(0, -0.02, 0), Vector3(0, 0.0, 0)], [2.35, 2.35, 2.25], 14, BK.f("f2c230"))
	b.rohr([Vector3(0, 0.0, 0), Vector3(0, 0.012, 0)], [2.1, 2.1], 14, BK.f("8a2f6a"))
	var mi := MeshInstance3D.new()
	mi.mesh = b.mesh("GoldPodest", fk.bandshow.BUEHNE.stoff(0))
	stand_.add_child(mi)
	voegel = VOEGEL.new(fk, stand_)
	blase = fk.schild(stand_, "", Vector3(0, 2.45, 0), 48, Color(1.0, 0.95, 0.7))   # keine Sprechblase: so weit weg wäre sie winzig
	blase.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	blase.pixel_size = 0.0075
	blase.outline_size = 16
	blase.no_depth_test = true
	blase.width = 620.0
	blase.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	blase.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	blase.visible = false
	for g in stand_.find_children("*", "GeometryInstance3D", true, false):
		g.layers = saal.BIT
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(delta: float) -> void:
	if main == null or not main.in_game or fk.bandheld == null or main.juke == null or main.prog.is_empty():
		return
	var laeuft: bool = main.juke.playing and not main.juke.auto
	if laeuft and key != main.juke.start_ms:
		key = main.juke.start_ms
		nass = 0
		geworfen = 0
		ziel = 0.0
	if headless:
		return
	if not fk.bandheld.spiele:
		socke_t = 0.0
		if stand_:
			stand_.visible = false
		return
	rechnen_t -= delta
	if rechnen_t <= 0.0:
		rechnen_t = 0.6
		_wer_fuehrt(laeuft)
		_federn()
	vorn = move_toward(vorn, ziel, delta * 0.7)
	if socke:
		socke_t = maxf(0.0, socke_t - delta)
		socke.visible = socke_t > 0.0
		var t := SOCKE_S - socke_t
		socke.position = Vector3(socke.get_meta("x") + 1.6 * maxf(0.0, 0.5 - socke_t), 0.16 - 0.05 * t * t, -1.0)
		socke.rotation = Vector3(0.2, 0.1, 0.5 + 0.25 * sin(t * 5.0) + 5.0 * maxf(0.0, 0.5 - socke_t))
		socke.scale = Vector3.ONE * 0.62 * minf(1.0, 0.4 + t * 8.0)
	if not an():
		if stand_:
			stand_.visible = false
		return
	if stand_ == null:
		_bauen()
	stand_.visible = true
	staunt_t = maxf(0.0, staunt_t - delta)
	blase_t = maxf(0.0, blase_t - delta)
	blase.visible = blase_t > 0.0
	var p: float = main.juke.puls() if laeuft else Time.get_ticks_msec() * 0.001
	voegel.bild(delta, sin(p * PI), 0.35 if staunt_t > 0.0 else 0.75 - 0.25 * vorn, laeuft and vorn < 0.0, staunt_t > 0.0)
	if laeuft and staunt_t <= 0.0 and main.juke.jetzt() > 0:   # sie spielen im Takt mit
		var im_schlag := fposmod(p * 2.0, 1.0)
		if im_schlag < delta * 6.0:
			voegel.klopf = 1.0
			voegel.zupf = 1.0
		voegel.singt = maxf(voegel.singt, 0.8 * maxf(0.0, sin(p * PI * 0.5)))
		var teil: float = main.juke.jetzt() / maxf(1.0, fk.bandshow._ende())
		if geworfen < WUERFE.size() and teil > WUERFE[geworfen]:
			geworfen += 1
			_sagen(SPOTT[(geworfen + absi(main.juke.title.hash())) % SPOTT.size()])
			if fk.bandheld.pkt.has(main._my_id()):
				_socke_her(tr("den Goldschnäbeln"))


func _wer_fuehrt(laeuft: bool) -> void:
	var t: float = fk.bandheld.zeit()
	var l := {}
	for s in fk.bandheld.wer:
		var q := _anteil(s, t) if laeuft else -1.0
		if q >= 0.0:
			l[s] = q
	if an():
		if not l.is_empty():
			var wir: float = l.values().reduce(func(a, b): return a + b, 0.0) / l.size() * 100.0 + 8.0
			ziel = clampf((wir - wert(int(daten().s), str(fk.bandheld.lied_da[0]), nass)) / 22.0, -1.0, 1.0)
		fk.bandpogo.neigung = -signf(PLATZ_VOEGEL.z) * ziel * (1.0 if laeuft else 0.0)
	elif fk.bandkampf.modus == fk.bandkampf.GEGEN and l.size() > 1:
		var mitte: float = l.values().reduce(func(a, b): return a + b, 0.0) / l.size()
		var zu := 0.0
		for s in l:
			zu += (l[s] - mitte) * fk.bandheld.SPUR[fk.bandheld.wer[s][1]].z
		fk.bandpogo.neigung = clampf(zu, -1.0, 1.0)
	else:
		fk.bandpogo.neigung = 0.0


## Goldene Federn am Banner, eine je Sieg
func _federn() -> void:
	if fk.bandpogo.tuch == null or not is_instance_valid(fk.bandpogo.tuch):
		return
	if federn == null:
		var b := BK.new(3)
		b.loft([BK.ring(Vector3(0, 0, 0), 0.03, 4), BK.ring(Vector3(0, 0.2, 0), 0.085, 4), BK.ring(Vector3(0, 0.42, 0), 0.06, 4), BK.ring(Vector3(0, 0.58, 0), 0.005, 4)], BK.f("ffc93a"))
		federn = MultiMesh.new()
		federn.transform_format = MultiMesh.TRANSFORM_3D
		federn.mesh = b.mesh("Feder", fk.bandshow.BUEHNE.stoff(0))
		federn.instance_count = FEDERN
		for i in FEDERN:
			var z := (i - (FEDERN - 1) * 0.5) * 0.25
			federn.set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT, z * 0.35).scaled(Vector3(0.35, 1, 1)), Vector3(0, 3.18, z)))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = federn
		mi.layers = fk.bandheld.ruhe.saal.BIT
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fk.bandpogo.tuch.add_child(mi)
	federn.visible_instance_count = clampi(int(daten().s), 0, FEDERN)


## Der Balken oben in der Mitte (bandheld_bild._draw)
func malen(c: Control, g: Vector2) -> void:
	if not an() or not main.juke.playing or main.juke.auto:
		return
	var r := Rect2(g.x * 0.5 - 190.0, 34.0, 380.0, 16.0)
	var q := 0.5 + 0.5 * vorn
	c.draw_rect(r.grow(4.0), Color(0.2, 0.1, 0.04))
	c.draw_rect(r, fk.bandkampf.FARBEN[2])
	c.draw_rect(Rect2(r.position, Vector2(r.size.x * q, r.size.y)), c.GOLD)
	c.draw_circle(Vector2(r.position.x + r.size.x * q, r.position.y + 8.0), 13.0, Color(0.2, 0.1, 0.04))
	c.draw_circle(Vector2(r.position.x + r.size.x * q, r.position.y + 8.0), 10.0, c.CREME)
	c._text(tr("Ihr"), r.position + Vector2(0, -8), 17, c.GOLD)
	var t := tr("Goldschnäbel")
	c._text(t, r.position + Vector2(r.size.x - main.font_bold.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x, -8), 17, fk.bandkampf.FARBEN[2].lightened(0.3))


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	if wert(0, "a", 0) >= wert(5, "a", 0) or wert(3, "a", 2) >= wert(3, "a", 0) or wert(99, "a", 0) > 111.0:
		f.append("bandduell: die Vögel werden falsch stark")
	var k: Node = fk.bandkampf
	var b: Node = fk.bandheld
	var merk := [b.wer, b.lied_da, k.modus, main.prog.get("bandduell"), main.money, nass, main.prog.get("bandkampf")]
	var ich: int = main._my_id()
	b.wer = {ich: [0, 0, 1, 0]}
	b.lied_da = ["Prüfung", 7]
	main.prog.erase("bandduell")
	nass = 0
	k.liste = {}
	k.modus = k.ZUSAMMEN
	if k.naechster() != k.DUELL:
		f.append("bandduell: allein kommt man nicht hin")
	k.modus = k.DUELL
	k.dazu(ich, 100, 100, 80)
	k.entscheiden()
	if int(daten().s) != 1 or k.urteil.count(0) < 7 or main.money <= merk[4]:
		f.append("bandduell: hundert von hundert gewinnen nicht (%s)" % [k.urteil])
	k.dazu(ich, 30, 100, 5)
	k.entscheiden()
	if int(daten().s) != 1 or int(daten().n) != 2 or k.urteil.count(2) != k.N:
		f.append("bandduell: dreißig von hundert verlieren nicht (%s)" % [k.urteil])
	if main.prog.get("bandkampf") != merk[6]:
		f.append("bandduell: zählt als Sieg gegen Freunde")
	b.wer = merk[0]
	b.lied_da = merk[1]
	k.modus = merk[2]
	k.zeig_t = 0.0
	main.money = merk[4]
	nass = merk[5]
	if merk[3] == null:
		main.prog.erase("bandduell")
	else:
		main.prog["bandduell"] = merk[3]
	return f


func posen() -> void:
	main.shot_posen.append(["bd_duell", func():
		if not fk.bandheld.spiele:
			await fk.bandheld._szene(3, 15200.0)
		fk.bandkampf.modus = fk.bandkampf.DUELL
		main.prog["bandduell"] = {"s": 5, "n": 9}
		await get_tree().create_timer(1.0).timeout
		blase_t = 0.0
		_sagen(SPOTT[0])
		blase_t = 30.0
		_socke_her(tr("den Goldschnäbeln"))
		await get_tree().create_timer(0.7).timeout])
	main.shot_posen.append(["bd_vorn", func():
		socke_t = 0.0
		ziel = 1.0
		vorn = 1.0
		rechnen_t = 99.0
		fk.bandpogo.neigung = 1.0
		staunt_t = 9.0
		_sagen(STAUNT[0])
		await get_tree().create_timer(1.5).timeout])
