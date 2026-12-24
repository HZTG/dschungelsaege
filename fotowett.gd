extends "res://spassort.gd"
## Update 168 Fotowettbewerb (v_44): Jede Spielwoche (sieben Tage) ein Thema, das beste Bild hängt groß neben dem Expeditions-Tor.
## - Mitmachen: Kamera [P] wie immer. Passt ein Foto zum Thema, hängt es von selbst im Wettbewerb. Im Fenster tauscht man es aus.
## - Jury: Frieda mag viele Farben, Knut mag Licht und Schatten, Bobo mag nur Gelb. Sie schauen das echte Bild an (noten).
##   Freunde geben einander Herzen, jedes Herz zählt drei Punkte. Bobo macht auch selbst mit, meistens mit dem Daumen vor der Linse.
## Daten: main.prog.fotowett {w Woche, ein: [{id, von, p: [3 Noten]}], herz: {Name: id}, sieg: [{id, von, th, p}]}. Die Bilder verwaltet fotos.gd.

const PLATZ := AABB(Vector3(-2.4, 0, -0.65), Vector3(4.8, 4.3, 1.3))
const RINGE := [58.0]
const WOCHE := 7                        # Spieltage
const HERZ := 3
const SIEGER_MAX := 6
const JURY := ["Frieda", "Knut", "Bobo"]
## [Name, Hilfe]; ob ein Foto passt, sagt passt()
const THEMEN := [
	["Affenbande", "Ein Affe muss drauf sein."],
	["Der schönste Baum", "Ziel mit der Kamera auf einen Baum."],
	["Nachts im Dschungel", "Mach das Foto, wenn es dunkel ist."],
	["Gute Laune", "Ein Selfie oder ein Foto von einem Freund."],
	["Weit weg", "Mach das Foto in einer eurer letzten drei Zonen."],
	["Kapi ganz groß", "Ein Kapi muss drauf sein."],
	["Morgenlicht", "Mach das Foto am frühen Morgen."],
	["Bei uns zu Hause", "Mach das Foto im Camp."],
]

var quad: MeshInstance3D
var bild_mat: StandardMaterial3D
var unten: Label3D
var oben_: Label3D
var daumen: ImageTexture
var sig := ""
var acc := 0.0


func _init() -> void:
	_init_ort(5)


func daten() -> Dictionary:
	var d: Dictionary = main.prog.get("fotowett", {})
	return d if d.has_all(["w", "ein", "herz", "sieg"]) else {}


func ein() -> Array:
	return daten().get("ein", [])


func woche() -> int:
	return int(main.draussen.klima.tage()) / WOCHE if main.draussen else 0


func thema() -> int:
	return posmod(int(daten().get("w", 0)), THEMEN.size())


## fotos.gd fragt, bevor es eine Bild-Datei löscht
func braucht(id: int) -> bool:
	return (ein() + daten().get("sieg", [])).any(func(e): return int(e.id) == id)


func passt(e: Dictionary, th: int) -> bool:
	var m := str(e.get("motiv", ""))
	var t := float(e.get("t", -1.0))
	match th:
		0: return m == "affe"
		1: return m == "baum"
		2: return t >= 0.0 and (t > 0.8 or t < 0.2)
		3: return m in ["selfie", "freund", "gruppe"]
		4: return int(e.get("z", 0)) >= maxi(1, main.unlocked_zone - 2)
		5: return m == "kapi"
		6: return t >= 0.2 and t < 0.38
	return int(e.get("z", 0)) == 0


## Was die drei Richter im Bild sehen: [Farben, Licht und Schatten, Gelb], je 1 bis 10
static func noten(img: Image) -> Array:
	var k := img.duplicate() as Image
	k.resize(48, 27, Image.INTERPOLATE_BILINEAR)
	var bunt := 0.0
	var gelb := 0.0
	var hell := 0.0
	var hell2 := 0.0
	var n := 48.0 * 27.0
	for y in 27:
		for x in 48:
			var c := k.get_pixel(x, y)
			bunt += c.s * c.v
			gelb += 1.0 if c.h > 0.09 and c.h < 0.19 and c.s > 0.35 and c.v > 0.45 else 0.0
			var l := c.get_luminance()
			hell += l
			hell2 += l * l
	var streu := sqrt(maxf(0.0, hell2 / n - pow(hell / n, 2.0)))
	return [clampi(roundi(bunt / n * 24.0), 1, 10), clampi(roundi(streu * 42.0), 1, 10), clampi(1 + roundi(gelb / n * 30.0), 1, 10)]


func punkte(e: Dictionary) -> int:
	var h := 0
	for wer in daten().get("herz", {}):
		h += int(int(daten().herz[wer]) == int(e.id))
	return int(e.p[0]) + int(e.p[1]) + int(e.p[2]) + h * HERZ


## Bobos eigenes Bild, jede Woche ein bisschen anders gut
func bobo() -> Dictionary:
	var w := int(daten().get("w", 0))
	return {"id": 0, "von": "Bobo", "p": [2 + posmod(w, 3), 2 + posmod(w * 2, 4), 9]}


## Alle Bilder der Woche, das beste zuerst
func rang() -> Array:
	var l := ein() + [bobo()]
	l.sort_custom(func(a, b): return punkte(a) > punkte(b) or punkte(a) == punkte(b) and int(a.id) > int(b.id))
	return l


# ---------------------------------------------------------------- Host

## fotos.gd: ein neues Foto klebt im Album. Hat der Spieler noch kein Bild im Wettbewerb, nimmt es gleich teil
func neu(s: int, e: Dictionary) -> void:
	if not offen() or daten().is_empty() or not passt(e, thema()):
		return
	if ein().any(func(x): return str(x.von) == str(e.von)):
		return
	if _aufnehmen(str(e.von), int(e.id)):
		main._tell(s, "Dein Foto passt zum Thema und nimmt am Fotowettbewerb teil.")


func _aufnehmen(wer: String, id: int) -> bool:
	var img := Image.load_from_file(ProjectSettings.globalize_path("%s/%d.jpg" % [fk.fotos.ORDNER, id]))
	if img == null or img.is_empty():
		return false
	var d := daten()
	d.ein = ein().filter(func(x): return str(x.von) != wer) + [{"id": id, "von": wer, "p": noten(img)}]
	for h in d.herz.keys():  # Herzen für das alte Bild sind weg
		if not d.ein.any(func(x): return int(x.id) == int(d.herz[h])):
			d.herz.erase(h)
	return true


@rpc("any_peer", "call_local", "reliable")
func req_bild(id: int) -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or not offen() or daten().is_empty() or not spieler_nah(s, 12.0):
		return
	var wer: String = main._pname(s)
	for e in fk.fotos.album():
		if int(e.id) == id and str(e.von) == wer and passt(e, thema()) and _aufnehmen(wer, id):
			main.sync_prog.rpc(main.prog)
			return


@rpc("any_peer", "call_local", "reliable")
func req_herz(id: int) -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or not offen() or not spieler_nah(s, 12.0):
		return
	var wer: String = main._pname(s)
	if ein().any(func(e): return int(e.id) == id and str(e.von) != wer):
		daten().herz[wer] = id
		main.sync_prog.rpc(main.prog)


## Die Woche ist um: Sieger feiern, neues Thema
func _wechsel() -> void:
	var d := daten()
	var w := woche()
	if d.is_empty():
		main.prog["fotowett"] = {"w": w, "ein": [], "herz": {}, "sieg": []}
		main.sync_prog.rpc(main.prog)
		return
	if int(d.w) == w:
		return
	var th := thema()
	if not ein().is_empty():
		var e: Dictionary = rang()[0]
		if int(e.id) == 0:
			main._send_team(0, "Bobo gewinnt den Fotowettbewerb. Auf seinem Bild sieht man nur seinen Daumen.")
		else:
			d.sieg = (d.sieg + [{"id": e.id, "von": e.von, "th": th, "p": punkte(e)}]).slice(-SIEGER_MAX)
			var g: float = fk.preis(6.0)
			print("MP fotowett.gd:181 ", main.money)
			main.money += g
			main._send_team(0, "%s gewinnt den Fotowettbewerb mit %d Punkten! Das bringt der Kasse %s." % [str(e.von), punkte(e), main.fmt(g)])
	d.w = w
	d.ein = []
	d.herz = {}
	main._send_team(0, "Neues Thema beim Fotowettbewerb: %s." % tr(THEMEN[thema()][0]))
	main.sync_prog.rpc(main.prog)


# ---------------------------------------------------------------- Bauen und Bild

func bauen() -> void:
	node = Node3D.new()
	node.name = "FotoTor"
	main.add_child(node)
	fk.teil(node, "spass5", "FotoRahmen", Vector3.ZERO)
	quad = MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(3.2, 1.8)
	quad.mesh = qm
	quad.position = Vector3(0, 2.55, -0.095)
	quad.rotation.y = PI
	bild_mat = StandardMaterial3D.new()
	bild_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	quad.material_override = bild_mat
	node.add_child(quad)
	oben_ = fk.schild(node, "", Vector3(0, 1.27, -0.085), 40, Color(0.25, 0.14, 0.05))
	unten = fk.schild(node, "", Vector3(0, 0.96, -0.085), 27, Color(0.42, 0.26, 0.1))
	fk.kollision(node, [[Vector3(4.3, 3.7, 0.3), Vector3(0, 1.85, 0)]])
	fk.verstecken(self)


func _process(delta: float) -> void:
	if not ort_da():
		return
	acc -= delta
	if acc > 0.0:
		return
	acc = 0.7
	if multiplayer.is_server():
		_wechsel()
	if headless or daten().is_empty():
		return
	var s := str(daten()) + str(fk.fotos.bilder.size())
	if s != sig:
		sig = s
		_zeigen()


func _zeigen() -> void:
	var e: Dictionary = rang()[0]
	if ein().is_empty() and not daten().sieg.is_empty():  # noch kein Bild diese Woche: der letzte Sieger bleibt hängen
		e = daten().sieg.back()
		unten.text = tr("Letzter Sieger: %s" % str(e.von))
	else:
		unten.text = tr("%s, %d Punkte" % [str(e.von), punkte(e)])
	var t := textur(int(e.id))
	bild_mat.albedo_texture = t
	bild_mat.albedo_color = Color.WHITE if t else Color(0.6, 0.6, 0.6)
	oben_.text = tr("Thema: %s" % tr(THEMEN[thema()][0]))


## Bild zu einer Nummer, null = kommt gleich vom Host
func textur(id: int) -> Texture2D:
	if id == 0:
		return _daumen()
	var fo: Node = fk.fotos
	if fo.bilder.has(id):
		return fo.bilder[id]
	if not fo.angefragt.has(id):
		fo.angefragt[id] = true
		fo.req_bild.rpc_id(1, id)
	return null


## Bobos Kunstwerk: unscharfer Dschungel, davor sein Daumen und ein Stück Banane
func _daumen() -> ImageTexture:
	if daumen:
		return daumen
	var img := Image.create(64, 36, false, Image.FORMAT_RGB8)
	for y in 36:
		for x in 64:
			var c := Color(0.3, 0.55, 0.28).lerp(Color(0.6, 0.8, 0.9), clampf(1.0 - y / 18.0 + sin(x * 0.25) * 0.2, 0.0, 1.0))
			var b := absf(Vector2(x - 14, y - 40).length() - 26.0)  # Bananenbogen
			if b < 4.0:
				c = Color(0.98, 0.85, 0.25).darkened(b * 0.05)
			var d := Vector2((x - 48) * 0.8, (y - 24) * (0.9 if y < 24 else 0.25)).length()
			if d < 13.0:
				c = Color(0.62, 0.42, 0.3).darkened(d * 0.018)
				if Vector2(x - 48, (y - 18) * 1.1).length() < 6.0:
					c = Color(0.85, 0.68, 0.56)
			img.set_pixel(x, y, c)
	daumen = ImageTexture.create_from_image(img)
	return daumen


# ---------------------------------------------------------------- Ziel und Fenster

func target(_p: Vector3) -> Array:
	if node == null or not node.visible or daten().is_empty() or not fk.schaut(wo(Vector3(0, 2.0, -0.1)), 6.0, 0.8):
		return []
	return ["wett"]


func prompt(_t: Array) -> String:
	return tr("[E] Fotowettbewerb: %s" % tr(THEMEN[thema()][0]))


func use(_t: Array) -> void:
	fk.oeffnen(self, node.global_position)


func _karte(o: Node, e: Dictionary, titel: String, text: String, knoepfe: Array, art := "card") -> void:
	var g: Node = main.guistil
	var k: PanelContainer = g.kachel(o, "", g.GOLD, titel, text, knoepfe, art)
	var r := TextureRect.new()
	r.custom_minimum_size = Vector2(288, 162)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.texture = textur(int(e.id))
	var sp: Node = k.get_meta("spalte")
	sp.add_child(r)
	sp.move_child(r, 0)


func fill() -> void:
	var g: Node = main.guistil
	var body: VBoxContainer = main.overlay_body
	main.overlay_title.text = "FOTOWETTBEWERB"
	if daten().is_empty():
		return
	var th := thema()
	var rest: int = WOCHE - posmod(int(main.draussen.klima.tage()), WOCHE)
	g.kachel(body, "f_stern", g.GOLD, tr("Thema: %s" % tr(THEMEN[th][0])), tr(THEMEN[th][1]) + " " + (tr("Nimm mit [P] die Kamera hoch.")) + "\n" + (tr("Noch %d Tage." % rest) if rest > 1 else tr("Heute ist der letzte Tag.")), [], "card_max")
	g.hinweis(body, "Frieda mag viele Farben. Knut mag Licht und Schatten. Bobo mag nur Gelb. Ein Herz von einem Freund zählt drei Punkte.")
	g.leiste(body, "Bilder dieser Woche")
	var ra: GridContainer = g.raster(body)
	var ich: String = fk.ich()
	var l := rang()
	for i in l.size():
		var e: Dictionary = l[i]
		var id := int(e.id)
		var h: Array = daten().herz.keys().filter(func(w): return int(daten().herz[w]) == id)
		var t := ", ".join(range(3).map(func(k): return "%s %d" % [JURY[k], int(e.p[k])]))
		if not h.is_empty():
			t += "\n" + tr("Herz von %s" % ", ".join(h.map(func(w): return g.roh(str(w)))))
		var kn := []
		if id != 0 and str(e.von) != ich:
			kn = [["Herz geben", int(daten().herz.get(ich, 0)) != id, func(): req_herz.rpc_id(1, id)]]
		_karte(ra, e, "%d. %s, %d" % [i + 1, str(e.von), punkte(e)], t, kn, "card_max" if i == 0 else "card")
	var meine: Array = fk.fotos.album().filter(func(e): return str(e.von) == ich and passt(e, th) and not ein().any(func(x): return int(x.id) == int(e.id)))
	if not meine.is_empty():
		g.leiste(body, "Deine Fotos, die auch passen")
		ra = g.raster(body)
		meine.reverse()
		for e in meine.slice(0, 6):
			var id := int(e.id)
			_karte(ra, e, "", "", [["Dieses einreichen", true, func(): req_bild.rpc_id(1, id)]])
	if not daten().sieg.is_empty():
		g.leiste(body, "Frühere Sieger")
		ra = g.raster(body)
		var si: Array = daten().sieg.duplicate()
		si.reverse()
		for e in si:
			_karte(ra, e, str(e.von), "%s, %s" % [tr(THEMEN[posmod(int(e.th), THEMEN.size())][0]), tr("%d Punkte" % int(e.p))], [])


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("fotowett")
	var bunt := Image.create(320, 180, false, Image.FORMAT_RGB8)
	bunt.fill(Color(0.95, 0.8, 0.1))
	bunt.fill_rect(Rect2i(0, 0, 160, 180), Color(0.05, 0.1, 0.05))
	var grau := Image.create(320, 180, false, Image.FORMAT_RGB8)
	grau.fill(Color(0.5, 0.5, 0.5))
	var a := noten(bunt)
	var b := noten(grau)
	if a[2] < 9 or a[1] < 9 or a[0] < b[0] or b != [1, 1, 1]:
		f.append("fotowett noten %s %s" % [a, b])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(fk.fotos.ORDNER))
	var pf := ProjectSettings.globalize_path("%s/7.jpg" % fk.fotos.ORDNER)
	bunt.save_jpg(pf)
	main.prog["fotowett"] = {"w": woche() - 1, "ein": [], "herz": {"Tom": 7, "Alt": 5}, "sieg": []}
	if not _aufnehmen("Ada", 7) or not braucht(7) or daten().herz.has("Alt") or int(rang()[0].id) != 7 or punkte(rang()[0]) != a[0] + a[1] + a[2] + HERZ:
		f.append("fotowett einreichen %s" % [daten()])
	var geld: float = main.money
	_wechsel()
	if daten().sieg.size() != 1 or not ein().is_empty() or main.money <= geld or not braucht(7):
		f.append("fotowett wechsel %s" % [daten()])
	if not passt({"motiv": "affe"}, 0) or passt({"motiv": "baum"}, 0) or passt({"motiv": "baum"}, 2) or not passt({"t": 0.9}, 2):
		f.append("fotowett thema")
	print("MP fotowett.gd:374 ", main.money)
	main.money = geld
	DirAccess.remove_absolute(pf)
	if alt == null:
		main.prog.erase("fotowett")
	else:
		main.prog["fotowett"] = alt
	return f


func posen() -> void:
	var ma = main
	ma.shot_posen.append(["fw_tor", func():
		ma.day_time = 0.4
		ma._pose(wo(Vector3(2.0, 0.6, -13.0)), wo(Vector3(0, 1.0, 0)), 0.1)
		await get_tree().create_timer(1.5).timeout
		main.prog["fotowett"] = {"w": woche(), "ein": [], "herz": {}, "sieg": []}
		await fk.fotos._ausloesen()
		await get_tree().create_timer(1.0).timeout
		if not fk.fotos.album().is_empty():
			_aufnehmen(fk.ich(), int(fk.fotos.album().back().id))
			daten().herz["Mia"] = int(fk.fotos.album().back().id)
		ma._pose(wo(Vector3(1.0, 0.3, -5.6)), wo(Vector3(0, 1.9, 0)), 0.08)
		await get_tree().create_timer(1.8).timeout])
	ma.shot_posen.append(["fw_fenster", func(): await fk.zeig_fenster(self, node.global_position)])
