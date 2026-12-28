extends "res://tier216.gd"
## Update 216 Foto-Rätsel: Einer hängt eins seiner Fotos an die Tafel, die anderen suchen den Ort und machen dort selbst ein Foto.
## Beim Suchen klebt das Bild in der Ecke der Kamera [P] und sagt kalt oder warm (Abstand zur Stelle, an der das Foto entstand).
## Hängt nichts da, hängt Opa jeden Spieltag selbst ein Bild aus dem Camp auf, so geht es auch allein.
## fotos.gd ruft foto() (Host, neues Foto) und braucht(). Der Ort steht im Album-Eintrag (p), er wird keinem angezeigt.
## Daten: prog.fotoraetsel {id Foto oder 0 = Opas Bild, von, p [x, z], b [x, y, z] Blickpunkt bei Opas Bild, tag, gef Name des Finders}

const PLATZ := AABB(Vector3(-1.0, 0, -0.35), Vector3(2.0, 2.9, 0.7))
const RINGE := [24.0]
const NAH := 8.0
const PREIS := 4.0
const PREIS_MAX := 3              # so oft am Tag gibt es Geld
const OPA := "Opa"
const AUGE := Vector3(0, 1.6, 0)

var bild_mat: StandardMaterial3D
var unten: Label3D
var ecke: PanelContainer
var ecke_bild: TextureRect
var ecke_text: Label
var opas_vp: SubViewport         # malt Opas Bild einmal
var opas_sig := ""
var sig := ""
var acc := 0.0


func _init() -> void:
	_init_216("fotoraetsel")
	titel = "Foto-Rätsel"


func bauen() -> void:
	node = Node3D.new()
	node.name = "FotoRaetsel"
	main.add_child(node)
	fk.verstecken(self)
	neu("RaetselTafel")
	fk.kollision(node, [[Vector3(1.9, 2.3, 0.25), Vector3(0, 1.15, 0)]])
	fk.schild(node, "WO IST DAS?", Vector3(0, 2.16, -0.07), 40, Color(0.35, 0.18, 0.08))
	unten = fk.schild(node, "", Vector3(0, 0.76, -0.07), 24, Color(0.35, 0.18, 0.08))
	if headless:
		return
	var quad := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(1.6, 0.9)
	quad.mesh = qm
	quad.position = Vector3(0, 1.42, -0.075)
	quad.rotation.y = PI
	bild_mat = StandardMaterial3D.new()
	bild_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	quad.material_override = bild_mat
	quad.visibility_range_end = 60.0
	node.add_child(quad)


func daten() -> Dictionary:
	var d: Dictionary = main.prog.get("fotoraetsel", {})
	return d if d.has_all(["id", "von", "p", "gef"]) else {}


## Hängt gerade ein Bild, das noch keiner gefunden hat?
func laeuft() -> bool:
	return not daten().is_empty() and str(daten().gef) == ""


## fotos.gd fragt, bevor es eine Bild-Datei löscht
func braucht(id: int) -> bool:
	return id != 0 and not daten().is_empty() and int(daten().id) == id


func ziel() -> Vector3:
	return Vector3(daten().p[0], 0, daten().p[1])


## [Satz, Farbe] je nach Abstand in Metern
static func waerme(m: float) -> Array:
	if m <= NAH:
		return ["Heiß! Hier war es. Drück ab!", Color(1.0, 0.45, 0.3)]
	if m <= 25.0:
		return ["Warm! Gleich hast du es.", Color(1.0, 0.7, 0.3)]
	if m <= 60.0:
		return ["Lauwarm.", Color(1.0, 0.92, 0.6)]
	return ["Kalt.", Color(0.65, 0.85, 1.0)] if m <= 150.0 else ["Eiskalt! Weit weg von hier.", Color(0.5, 0.75, 1.0)]


# ---------------------------------------------------------------- Host

## fotos.gd: ein neues Foto. Merkt sich den Ort und schaut, ob jemand das Rätsel gelöst hat
func foto(s: int, e: Dictionary) -> void:
	var p = main._player(s)
	if p == null:
		return
	var o: Vector3 = main._flat(p.global_position)
	e["p"] = [snappedf(o.x, 0.1), snappedf(o.z, 0.1)]
	if not laeuft() or not offen() or str(daten().von) == main._pname(s) or o.distance_to(ziel()) > NAH:
		return
	daten()["gef"] = main._pname(s)
	var g := 0.0
	if fk.heute_frei(s, "fotoraetsel", PREIS_MAX):
		fk.heute_plus(s, "fotoraetsel")
		g = fk.preis(PREIS)
		main.money += g
	main._send_team(0, ("%s hat den Ort vom Foto-Rätsel gefunden! +%s Geld" % [main._pname(s), main.fmt(g)]) if g > 0.0 else "%s hat den Ort vom Foto-Rätsel gefunden!" % main._pname(s))
	jubel_fx.rpc(s)


## Eins meiner Fotos wird zum Rätsel. Das Bild von einem Freund bleibt hängen, bis es gefunden ist oder ein neuer Tag beginnt
@rpc("any_peer", "call_local", "reliable")
func req_raetsel(id: int) -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or not offen() or not spieler_nah(s, 8.0):
		return
	if besetzt(main._pname(s)):
		main._tell(s, "Hier hängt noch ein Rätsel von %s. Sucht zuerst diesen Ort!" % str(daten().von))
		return
	for e in fk.fotos.album():
		if int(e.id) == id and str(e.von) == main._pname(s) and e.has("p"):
			_haengen({"id": id, "von": str(e.von), "p": (e.p as Array).duplicate(), "tag": fk.camp_tag(), "gef": ""})
			main._send_team(0, "Neues Foto-Rätsel von %s! Schaut euch das Bild an der Tafel an und findet den Ort." % str(e.von))
			return


func besetzt(name_: String) -> bool:
	return laeuft() and not str(daten().von) in [OPA, name_] and str(daten().get("tag", "")) == fk.camp_tag()


func _haengen(d: Dictionary) -> void:
	main.prog["fotoraetsel"] = d
	main.sync_prog.rpc(main.prog)


## Opa hat irgendwo im Camp geknipst, wo man gut steht und freie Sicht hat
func _opa() -> void:
	var l: Array = LP.PLAN.keys()
	l.shuffle()
	for k in l:
		var n := main.get_node_or_null(NodePath(k)) as Node3D
		var e: Array = LP.PLAN[k]
		if n == null or n == node or not n.is_visible_in_tree() or n.global_position.y < -1.0 or float(e[3]) < 2.5:
			continue
		var von: Vector3 = n.global_transform * Vector3([-0.4, 0.4].pick_random() * float(e[3]), 0, -float(e[4]) * 0.5 - 4.5)
		var b: Vector3 = n.global_position + Vector3(0, 1.7, 0)
		von.y = 0.0
		if _frei(von + AUGE, b, float(e[4]) * 0.5 + 1.0):
			_haengen({"id": 0, "von": OPA, "p": [snappedf(von.x, 0.1), snappedf(von.z, 0.1)], "b": [snappedf(b.x, 0.1), snappedf(b.y, 0.1), snappedf(b.z, 0.1)], "tag": fk.camp_tag(), "gef": ""})
			return


func _frei(von: Vector3, nach: Vector3, rand: float) -> bool:
	var raum: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var k := SphereShape3D.new()
	k.radius = 0.7
	q.shape = k
	q.transform.origin = von
	if not raum.intersect_shape(q, 1).is_empty():
		return false
	var h := raum.intersect_ray(PhysicsRayQueryParameters3D.create(von, nach))
	return h.is_empty() or (h.position as Vector3).distance_to(nach) < rand + 1.5


# ---------------------------------------------------------------- Alle

@rpc("authority", "call_local", "reliable")
func jubel_fx(s: int) -> void:
	var p = main._player(s)
	if headless or p == null:
		return
	main.confetti_at(p.global_position + Vector3(0, 2.0, 0))
	if s == ich_id():
		main.play_fanfare()


func _process(delta: float) -> void:
	if not ort_da():
		return
	acc -= delta
	if acc > 0.0:
		return
	acc = 0.4
	if multiplayer.is_server() and not laeuft() and str(daten().get("tag", "")) != fk.camp_tag() and not leute(60.0).is_empty():
		_opa()
	if headless:
		return
	_ecke()
	if not hier(40.0):
		return
	var s := str(daten()) + str(fk.fotos.bilder.has(int(daten().get("id", 0))))
	if s != sig:
		sig = s
		bild_mat.albedo_texture = textur()
		bild_mat.albedo_color = Color.WHITE if bild_mat.albedo_texture else Color(0.6, 0.6, 0.6)
		unten.text = tr("Bald hängt hier ein Bild.") if daten().is_empty() else (tr("Bild von %s") % _name(daten().von) if laeuft() else tr("Gefunden von %s!") % _name(daten().gef))


func _name(n: String) -> String:
	return tr(OPA) if n == OPA else main.SPRACHE.verdecken(n)


## Das Rätselbild. null = kommt gleich vom Host
func textur() -> Texture2D:
	if headless or daten().is_empty():
		return null
	return _opas_bild() if int(daten().id) == 0 else fk.fotowett.textur(int(daten().id))


## Opas Bild malt jeder Rechner selbst, einmal je Rätsel
func _opas_bild() -> Texture2D:
	var s := str(daten().p) + str(daten().get("b", []))
	if opas_vp == null:
		opas_vp = SubViewport.new()
		opas_vp.size = Vector2i(512, 288)
		opas_vp.world_3d = main.get_viewport().world_3d
		opas_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(opas_vp)
		var c := Camera3D.new()
		c.fov = 46.0
		c.far = 120.0
		opas_vp.add_child(c)
	if s != opas_sig and daten().has("b"):
		opas_sig = s
		var b: Array = daten().b
		(opas_vp.get_child(0) as Camera3D).look_at_from_position(ziel() + AUGE, Vector3(b[0], b[1], b[2]))
		opas_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	return opas_vp.get_texture()


## Beim Knipsen klebt das Bild in der Ecke
func _ecke() -> void:
	var an: bool = fk.fotos.oben and laeuft() and str(daten().von) != fk.ich()
	if ecke:
		ecke.visible = an
		var opas: Node = main.draussen.neu.teile.fotos  # Opas alte Fotos kleben auch links, dann daneben
		ecke.offset_left = 400.0 if opas.ecke and opas.ecke.visible else 40.0
	if not an or fk.fotos.sucher == null:
		return
	if ecke == null:
		_ecke_bauen(fk.fotos.sucher)
	ecke_bild.texture = textur()
	var w := waerme(main._flat(main.local_player.global_position).distance_to(ziel()))
	ecke_text.text = w[0]
	ecke_text.add_theme_color_override("font_color", w[1])


func _ecke_bauen(sucher: Control) -> void:
	ecke = PanelContainer.new()
	ecke.add_theme_stylebox_override("panel", main.guistil.schild(Color(0.15, 0.09, 0.05, 0.88), Color(0.95, 0.9, 0.78), 12, 5))
	ecke.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ecke.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	ecke.offset_top = -110.0
	sucher.add_child(ecke)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ecke.add_child(v)
	ecke_bild = TextureRect.new()
	ecke_bild.custom_minimum_size = Vector2(256, 144)
	ecke_bild.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ecke_bild.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(ecke_bild)
	ecke_text = Label.new()
	ecke_text.add_theme_font_override("font", main.font_bold)
	ecke_text.add_theme_font_size_override("font_size", 20)
	ecke_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ecke_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(ecke_text)


# ---------------------------------------------------------------- [E] und Fenster

func target(_p: Vector3) -> Array:
	return ["raetsel"] if node and node.visible and not headless and fk.schaut(wo(Vector3(0, 1.4, 0)), 4.0, 0.8) else []


func prompt(_t: Array) -> String:
	return "[E] Foto-Rätsel ansehen"


func use(_t: Array) -> void:
	fk.oeffnen(self, node.global_position)


func _foto(o: Node, t: Texture2D, gr: Vector2) -> void:
	var r := TextureRect.new()
	r.texture = t
	r.custom_minimum_size = gr
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	o.add_child(r)


func fill() -> void:
	var g: Node = main.guistil
	var body: VBoxContainer = main.overlay_body
	fk.pakete.kopf("FOTO-RÄTSEL", "Findet den Ort auf dem Bild und macht dort selbst ein Foto.")
	var ich: String = fk.ich()
	if not daten().is_empty():
		var v: VBoxContainer = g.blatt(body)
		_foto(v, textur(), Vector2(480, 270))
		var t: String = tr("Gefunden von %s!") % _name(daten().gef)
		if laeuft():
			t = tr("Dein Bild! Jetzt suchen die anderen.") if str(daten().von) == ich else tr("Bild von %s") % _name(daten().von) + "\n" + tr("Mit der Kamera siehst du das Bild in der Ecke. Sie sagt dir, ob es kalt oder warm ist.")
		g.absatz(v, t)
	g.leiste(body, "Ein eigenes Foto aufhängen")
	var meine: Array = fk.fotos.album().filter(func(e): return str(e.von) == ich and e.has("p") and not braucht(int(e.id)))
	if meine.is_empty():
		g.hinweis(body, "Mach zuerst irgendwo ein schönes Foto. Dann kannst du es hier aufhängen.")
		return
	if besetzt(ich):
		g.hinweis(body, tr("Hier hängt noch ein Rätsel von %s. Sucht zuerst diesen Ort!") % _name(daten().von))
	meine.reverse()
	var ra: GridContainer = g.raster(body)
	for e in meine.slice(0, 6):
		var id := int(e.id)
		var k: PanelContainer = g.kachel(ra, "", g.GOLD, "", "", [["Als Rätsel aufhängen", not besetzt(ich), func(): req_raetsel.rpc_id(1, id)]])
		var sp: Node = k.get_meta("spalte")
		_foto(sp, fk.fotowett.textur(id), Vector2(288, 162))
		sp.move_child(sp.get_child(-1), 0)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	probe = true
	var lp = main.local_player
	var alt := [node.visible, lp.global_position, main.prog.get("fotoraetsel"), main.prog.get("tag_limit", {}).duplicate(true), main.money, main.prog.get("fotowand")]
	node.visible = true
	var ich: String = main._pname(ich_id())
	for x in [[3.0, "Heiß"], [20.0, "Warm"], [50.0, "Lauwarm"], [100.0, "Kalt"], [500.0, "Eiskalt"]]:
		if not str(waerme(x[0])[0]).begins_with(x[1]):
			f.append("fotoraetsel: %d m ist nicht %s" % [x[0], x[1]])
	for i in 12:
		if not main.prog.get("fotoraetsel", {}).has("b"):
			_opa()
	if not daten().has("b"):
		f.append("fotoraetsel: Opa findet keinen Ort")
	# Jemand anderes hat ein Rätsel aufgehängt, ich finde es
	main.prog["fotoraetsel"] = {"id": 5, "von": "Mia", "p": [10.0, 10.0], "tag": fk.camp_tag(), "gef": ""}
	main.prog["fotowand"] = {"liste": [], "album": [{"id": 7, "von": ich, "motiv": "", "p": [3.0, 4.0]}, {"id": 8, "von": "Mia", "motiv": "", "p": [3.0, 4.0]}, {"id": 9, "von": ich, "motiv": ""}]}
	lp.global_position = node.global_position + Vector3(0, 0.2, -2.0)
	req_raetsel(7)
	if int(daten().id) != 5:
		f.append("fotoraetsel überschreibt das Bild von einem Freund")
	var e := {}
	foto(ich_id(), e)
	if not laeuft() or not e.has("p"):
		f.append("fotoraetsel: falscher Ort zählt")
	lp.global_position = Vector3(12, 0.2, 10)
	foto(ich_id(), {})
	if laeuft() or str(daten().gef) != ich or main.money <= alt[4] or not braucht(5) or braucht(0):
		f.append("fotoraetsel: Ort gefunden zählt nicht")
	lp.global_position = node.global_position + Vector3(0, 0.2, -2.0)
	for id in [8, 9, 99]:
		req_raetsel(id)
	if int(daten().id) != 5:
		f.append("fotoraetsel nimmt ein fremdes Foto")
	req_raetsel(7)
	if int(daten().id) != 7 or not laeuft():
		f.append("fotoraetsel hängt mein Foto nicht auf")
	lp.global_position = Vector3(3, 0.2, 4)
	foto(ich_id(), {})
	if not laeuft():
		f.append("fotoraetsel: man löst sein eigenes Rätsel")
	node.visible = alt[0]
	lp.global_position = alt[1]
	for i in [[2, "fotoraetsel"], [3, "tag_limit"], [5, "fotowand"]]:
		if alt[i[0]] == null:
			main.prog.erase(i[1])
		else:
			main.prog[i[1]] = alt[i[0]]
	main.money = alt[4]
	probe = false
	return f


func innen_check() -> Array:
	return fk.innen(node)


func posen() -> void:
	main.shot_posen.append(["fotoraetsel", func():
		main.day_time = 0.45
		main.prog.erase("fotoraetsel")
		main._pose(wo(Vector3(0.4, 0.3, -3.2)), wo(Vector3(0, 0.3, 0)), 0.0)
		await get_tree().create_timer(2.5).timeout])
	main.shot_posen.append(["fotoraetsel_fenster", func(): await fk.zeig_fenster(self)])
	main.shot_posen.append(["fotoraetsel_suche", func():
		main.open_overlay("")
		if not daten().is_empty():
			main._pose(ziel() + Vector3(1.5, 0.3, 1.0), Vector3(daten().b[0], 0.3, daten().b[2]), 0.0)
		fk.fotos._hoch(true)
		await get_tree().create_timer(1.5).timeout])
	main.shot_posen.append(["fotoraetsel_ende", func():
		fk.fotos._hoch(false)
		await get_tree().create_timer(0.5).timeout])
