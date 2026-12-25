extends "res://neuort.gd"
## Update 179 Fische vom Bibersee: zehn eigene Arten, die je nach Tageszeit, Wetter und Jahreszeit da sind. Ihr Schatten im Wasser
## verrät, wer gerade schwimmt. Den Fang hält man in der Hand und kann ihn den Bibern schenken. Dafür bauen sie Steg, Hängematte
## und Rutsche. Das Fisch-Regal im Camp zeigt je Art den größten Fang. Die Fische sind keine Ware und bringen kein Geld.
## Daten: main.prog.seefische {r: {Art: {g: Gramm, von}}, hat: {Name: [Art, Gramm]}, w: [geschenkte Arten], x: fertige Extras}

const SG := "seefische"
## Teil = Modell, g = kleinster und größter Fang in Gramm, lang = Größe im Bild; wann: siehe da_ist()
const ARTEN := {
	"klecks": {"name": "Klecks Müller", "teil": "SfKlecks", "bild": "sf_klecks", "g": [150, 900], "lang": 1.0, "wann": "Kommt, solange es hell ist.", "satz": "Er kann sich nicht für eine Farbe entscheiden."},
	"hecht": {"name": "Gähnhecht", "teil": "SfHecht", "bild": "sf_hecht", "g": [800, 6000], "lang": 1.25, "wann": "Kommt nur am frühen Morgen.", "satz": "Er ist wach. Aber nur ein bisschen."},
	"regen": {"name": "Regenbert", "teil": "SfRegen", "bild": "sf_regen", "g": [300, 1800], "lang": 1.0, "wann": "Kommt nur, wenn es regnet.", "satz": "Er mag Regen, will aber nicht nass werden."},
	"laterne": {"name": "Frau Laternchen", "teil": "SfLaterne", "bild": "sf_laterne", "g": [200, 1500], "lang": 1.0, "wann": "Kommt am Abend und in der Nacht.", "satz": "Sie hat immer Licht dabei, falls jemand liest."},
	"schnarch": {"name": "Schnarchbarsch", "teil": "SfSchnarch", "bild": "sf_schnarch", "g": [500, 3500], "lang": 1.1, "wann": "Kommt nur in der Nacht.", "satz": "Bitte leise. Er hat gleich den besten Traum."},
	"tulpe": {"name": "Tulpine", "teil": "SfTulpe", "bild": "sf_tulpe", "g": [100, 800], "lang": 0.95, "wann": "Kommt nur im Frühling.", "satz": "Sie blüht auch unter Wasser."},
	"sonne": {"name": "Sonnen-Siggi", "teil": "SfSonne", "bild": "sf_sonne", "g": [400, 2600], "lang": 1.05, "wann": "Kommt nur im Sommer, wenn es hell ist.", "satz": "Er macht hier eigentlich Urlaub."},
	"laub": {"name": "Laubert", "teil": "SfLaub", "bild": "sf_laub", "g": [100, 700], "lang": 1.0, "wann": "Kommt nur im Herbst.", "satz": "Er denkt, er ist gut versteckt."},
	"eis": {"name": "Bibber-Barsch", "teil": "SfEis", "bild": "sf_eis", "g": [300, 2200], "lang": 1.0, "wann": "Kommt nur im Winter.", "satz": "Den Schal hat er selbst gestrickt."},
	"opa": {"name": "Opa Moos", "teil": "SfOpa", "bild": "sf_opa", "g": [8000, 25000], "lang": 1.5, "wann": "Kommt nur in Regen-Nächten. Sehr selten!", "satz": "Er war schon hier, bevor es Wasser gab."},
}
const EXTRA := [
	{"name": "Steg", "teil": "BiberSteg", "arten": ["klecks", "laterne"], "pos": Vector3(-6.15, 0, 0.75), "ry": -PI / 2, "satz": "Jetzt stehst du über dem Wasser und kommst besser an die Fische heran."},
	{"name": "Hängematte", "teil": "BiberMatte", "arten": ["schnarch", "hecht", "regen"], "pos": Vector3(3.2, 0, -6.9), "ry": 0.0, "satz": "Bohle legt sich sofort hinein. Er nennt es Pause."},
	{"name": "Rutsche", "teil": "BiberRutsche", "arten": ["sonne", "laub", "eis"], "pos": Vector3(4.75, 0, -0.6), "ry": PI / 2, "satz": "Frau Span rutscht schon. Du darfst auch!"},
]
const LECKER := ["Für uns? Der kommt in die Badewanne!", "Oh, ein Gast! Der darf mitspielen.", "Danke! Wir zeigen ihm gleich die Burg.", "So einer hat uns noch gefehlt!"]
const REICH := 5.5
const WEG_VOM_SEE := 34.0
const BAU_S := 7.0
const WURF_MS := 1300
const GLUECK := 0.8            # sonst entwischt er
const FACH := 0.88

var schatten := {}             # Art -> MeshInstance3D
var extra_n: Array = []
var extra_k: Array = []
var gezeigt := 0               # so viele Extras stehen schon sichtbar
var haende := {}               # Name -> {n, art}
var regal := {}                # Art -> {f, l}
var regal_sig := "?"
var wurf_ms := {}
var wurf_t := 0.0
var takt_t := 0.0
var bau_t := 0.0
var da_jetzt: Array = []
var rutscht := false
var schatten_mat: StandardMaterial3D
var probe := ""                # nur Tests und Bilder: "tag regen jahr"


func _init() -> void:
	ab = 9
	titel = "Fisch-Regal"
	neu_text = "Hier hängt der größte Fang von jeder Art aus dem Bibersee."
	icon = "sf_klecks"
	PLATZ = AABB(Vector3(-2.7, 0.1, -0.9), Vector3(5.4, 2.8, 1.8))


## Das Regal kommt mit dem ersten Fang
func dran() -> bool:
	return alle or fk.orte_alle or not stand().r.is_empty()


func stand() -> Dictionary:
	var d: Dictionary = main.prog.get("seefische", {})
	return d if d.has("r") else {"r": {}, "hat": {}, "w": [], "x": 0}


func see_da() -> bool:
	return fk.biber.node != null and fk.biber.stufe() >= fk.biber.HOLZ.size()


func extras() -> int:
	return int(stand().x)


# ---------------------------------------------------------------- Wer ist gerade da?

func tageszeit() -> String:
	if main.day_time < 0.25 or main.day_time > 0.8:
		return "nacht"
	return "morgen" if main.day_time < 0.38 else "abend" if main.day_time > 0.66 else "tag"


static func da_ist(art: String, zeit: String, regen: bool, jahr: int) -> bool:
	match art:
		"klecks": return zeit != "nacht"
		"hecht": return zeit == "morgen"
		"regen": return regen
		"laterne": return zeit in ["abend", "nacht"]
		"schnarch": return zeit == "nacht"
		"tulpe": return jahr == 0
		"sonne": return jahr == 1 and zeit != "nacht"
		"laub": return jahr == 2
		"eis": return jahr == 3
		"opa": return regen and zeit == "nacht"
	return false


func wer_da() -> Array:
	var z := tageszeit()
	var r: bool = main.draussen.klima.regnet()
	var j: int = fk.campjahr.jahreszeit()
	if probe != "":
		var p := probe.split(" ")
		z = p[0]
		r = p[1] == "1"
		j = int(p[2])
	return ARTEN.keys().filter(func(a): return da_ist(a, z, r, j))


func gewicht(g: int) -> String:
	if g < 1000:
		return "%d %s" % [g, tr("Gramm")]
	var k := "%.1f" % (g / 1000.0)
	return tr("%s Kilo") % (k if TranslationServer.get_locale().begins_with("en") else k.replace(".", ","))


func groesse(art: String, g: int) -> float:
	var a: Dictionary = ARTEN[art]
	return float(a.lang) * lerpf(0.75, 1.15, clampf(inverse_lerp(a.g[0], a.g[1], g), 0.0, 1.0))


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_fang(art: String) -> void:
	if multiplayer.is_server() and fk.biber.node and fk.steht_bei(main._sender(), fk.biber.node, 15.0):
		fangen(main._sender(), art)


func fangen(s: int, art: String, glueck := -1.0) -> void:
	var ms := Time.get_ticks_msec()
	if not see_da() or not art in wer_da() or ms - int(wurf_ms.get(s, -9999)) < WURF_MS:
		return
	wurf_ms[s] = ms
	if (randf() if glueck < 0.0 else glueck) > GLUECK:
		fx.rpc("weg", s, art, 0)
		return
	var gr: Array = ARTEN[art].g
	var g := roundi(lerpf(gr[0], gr[1], pow(randf(), 2.2)))   # die Dicken sind selten
	var d := stand().duplicate(true)
	var nm: String = main._pname(s)
	d.hat[nm] = [art, g]
	var alt: Dictionary = d.r.get(art, {})
	var was := "neu" if alt.is_empty() else "rekord" if g > int(alt.g) else "fang"
	if was != "fang":
		d.r[art] = {"g": g, "von": nm}
	main.prog["seefische"] = d
	main.sync_prog.rpc(main.prog)
	fk.erfahrung.geben(s, "fisch")
	fx.rpc(was, s, art, g)


@rpc("any_peer", "call_local", "reliable")
func req_schenken(biber: int) -> void:
	if multiplayer.is_server() and fk.biber.node and fk.steht_bei(main._sender(), fk.biber.node, 15.0):
		schenken(main._sender(), clampi(biber, 0, 2))


func schenken(s: int, biber: int) -> void:
	var d := stand().duplicate(true)
	var nm: String = main._pname(s)
	if not d.hat.has(nm):
		return
	var art := str(d.hat[nm][0])
	d.hat.erase(nm)
	if not art in d.w:
		d.w.append(art)
	main.prog["seefische"] = d
	main.sync_prog.rpc(main.prog)
	fx.rpc("lecker", s, art, biber)


## Das nächste Extra, für das alle Wunsch-Fische da sind (-1 = noch keins)
func reif() -> int:
	var d := stand()
	var x := int(d.x)
	return x if x < EXTRA.size() and EXTRA[x].arten.all(func(a): return a in d.w) else -1


func _see_host(delta: float) -> void:
	bau_t = maxf(0.0, bau_t - delta)
	if bau_t <= 0.0 and reif() >= 0:
		bau_t = BAU_S + 6.0
		var d := stand().duplicate(true)
		d.x = int(d.x) + 1
		main.prog["seefische"] = d
		main.sync_prog.rpc(main.prog)
		fx.rpc("bau", 0, "", d.x - 1)
	takt_t -= delta
	if takt_t > 0.0 or stand().hat.is_empty():
		return
	takt_t = 1.0
	var hier := {}
	for p in main.players_node.get_children():   # wer mit dem Fisch wegläuft, lässt ihn wieder schwimmen
		if main._flat(p.global_position).distance_to(main._flat(fk.biber.node.global_position)) < WEG_VOM_SEE:
			hier[p.player_name] = true
	var weg: Array = stand().hat.keys().filter(func(n): return not hier.has(n))
	if not weg.is_empty():
		for n in weg:
			main.prog.seefische.hat.erase(n)
		main.sync_prog.rpc(main.prog)


# ---------------------------------------------------------------- Für alle

@rpc("authority", "call_local", "reliable")
func fx(was: String, s: int, art: String, g: int) -> void:
	if headless or fk.biber.node == null:
		return
	if was == "bau":
		_bauen_zeigen(g)
		return
	var p = main._player(s)
	if p == null:
		return
	var nm: String = p.player_name
	if was == "lecker":
		var b: Dictionary = fk.biber.tiere_[g]
		b.freut = 5.0
		fk.biber.sprechen(g, tr(LECKER.pick_random()))
		melde(b.n.global_position + Vector3(0, 0.6, 0), Color(1, 0.7, 0.75), "quiek", 0.9)
		return
	if not fk.nah(fk.biber.node, 60.0):
		if was == "rekord":
			main._tell(main._my_id(), tr("%s hat einen neuen Fisch-Rekord: %s mit %s.") % [nm, tr(ARTEN[art].name), gewicht(g)])
		return
	var o := _schatten_ort(art)
	_kescher(p, o)
	await get_tree().create_timer(0.45).timeout
	if fk.biber.node == null or not is_instance_valid(p):
		return
	main.play_sfx("platsch", o, -2.0)
	main.chips(o + Vector3(0, 0.15, 0), Color(0.65, 0.88, 1.0), 16)
	if was == "weg":
		main.float_text(o + Vector3(0, 0.9, 0), tr(["Entwischt!", "Zu langsam!", "Er winkt sogar noch."][randi() % 3]), Color(0.85, 0.95, 1.0), 48)
		return
	var oben: Vector3 = p.global_position + Vector3(0, 2.2, 0)
	main.float_text(oben, "%s\n%s" % [tr(ARTEN[art].name), gewicht(g)], Color(1, 0.94, 0.7), 56)
	if was == "fang":
		main.play_sfx("pop", oben)
		return
	main.confetti_at(oben)
	main.play_sfx("fanfare", oben, -3.0)
	for b in fk.biber.tiere_:
		b.freut = 4.0
	if was == "neu":
		main.show_banner(tr("NEUE ART: %s") % tr(ARTEN[art].name).to_upper(), "%s %s" % [tr(ARTEN[art].satz), tr("Er hängt jetzt im Fisch-Regal.")])
	else:
		main.show_banner("NEUER FISCH-REKORD", tr("%s hat %s gefangen: %s!") % [nm, tr(ARTEN[art].name), gewicht(g)])


## Kescher fliegt kurz von der Hand zum Schatten und zurück
func _kescher(p: Node3D, o: Vector3) -> void:
	var k: Node3D = fk.teil(main, SG, "Kescher", Vector3.ZERO)
	var hand: Vector3 = p.global_position + Vector3(0, 1.1, 0)
	var zu: Vector3 = main._flat(o - hand).normalized() if main._flat(o - hand).length() > 0.1 else Vector3.FORWARD
	k.global_position = hand + zu * 0.6
	k.rotation = Vector3(0.5, atan2(-zu.x, -zu.z), 0)
	var ziel := o - zu * 0.75 + Vector3(0, 0.25, 0)
	var tw := k.create_tween()
	tw.tween_property(k, "global_position", ziel, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(k, "rotation:x", -0.25, 0.4)
	tw.tween_property(k, "global_position", hand + zu * 0.6, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(k, "rotation:x", 0.6, 0.45)
	tw.tween_callback(k.queue_free)


func _bauen_zeigen(i: int) -> void:
	if i >= extra_n.size():
		return
	var n: Node3D = extra_n[i]
	gezeigt = maxi(gezeigt, i + 1)
	n.visible = true
	n.scale = Vector3(1, 0.03, 1)
	var o: Vector3 = fk.biber.welt(EXTRA[i].pos)
	fk.biber.helfen(EXTRA[i].pos, BAU_S)
	var tw := n.create_tween()
	for j in 6:   # Schlag für Schlag wächst es
		tw.tween_interval(BAU_S / 6.0 - 0.2)
		tw.tween_callback(func():
			main.play_sfx("hammer", o, -7.0, 0.9 + 0.06 * j)
			main.chips(o + Vector3(0, 0.5, 0), Color(0.8, 0.6, 0.35), 14))
		tw.tween_property(n, "scale:y", (j + 1) / 6.0, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		_koll_an(i)
		main.confetti_at(o + Vector3(0, 1.5, 0))
		if fk.nah(fk.biber.node, 90.0):
			main.show_banner(tr("DIE BIBER HABEN GEBAUT") + ": " + tr(EXTRA[i].name).to_upper(), EXTRA[i].satz))


func _koll_an(i: int) -> void:
	for c in extra_k[i].get_children():
		(c as CollisionShape3D).set_deferred("disabled", false)


# ---------------------------------------------------------------- Am See

func _process(delta: float) -> void:
	super(delta)
	if not main.in_game or main.prog.is_empty() or fk.biber.node == null or not see_da():
		return
	if multiplayer.is_server():
		_see_host(delta)
	if extra_n.is_empty() or not is_instance_valid(extra_n[0]):
		_see_bauen()
	for i in range(gezeigt, mini(extras(), EXTRA.size())):   # Nachzügler und geladene Welten: steht schon
		if not headless and bau_t > 0.0 and i == extras() - 1:
			break
		extra_n[i].visible = true
		_koll_an(i)
		gezeigt = i + 1
	if headless or main.local_player == null:
		return
	wurf_t = maxf(0.0, wurf_t - delta)
	if fk.nah(fk.biber.node, NAH):
		_schatten(delta)
	_haende()


func _see_bauen() -> void:
	var bn: Node3D = fk.biber.node
	extra_n = []
	extra_k = []
	gezeigt = 0
	for e in EXTRA:
		var n: Node3D = fk.teil(bn, SG, e.teil, e.pos, e.ry)
		n.visible = false
		extra_n.append(n)
	extra_k = [fk.kollision(bn, [[Vector3(2.45, 0.3, 1.1), Vector3(-4.56, 0.19, 0.75)], [Vector3(0.6, 0.07, 1.1), Vector3(-6.0, 0.17, 0.75)]]),
		fk.kollision(bn, [[Vector3(0.25, 1.6, 0.25), Vector3(1.85, 0.8, -6.9)], [Vector3(0.25, 1.6, 0.25), Vector3(4.55, 0.8, -6.9)]]),
		fk.kollision(bn, [[Vector3(1.5, 1.6, 0.7), Vector3(5.35, 0.8, -0.6)]])]
	(extra_k[0].get_child(1) as Node3D).rotation.z = 0.56   # Rampe am Steg
	for k in extra_k:
		for c in k.get_children():
			c.disabled = true
	if headless:
		return
	schatten_mat = StandardMaterial3D.new()
	schatten_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	schatten_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	schatten_mat.albedo_color = Color(0.02, 0.07, 0.13, 0.62)
	schatten_mat.render_priority = 1
	for a in ARTEN:
		var h := Node3D.new()
		bn.add_child(h)
		var f: MeshInstance3D = fk.teil(h, SG, ARTEN[a].teil, Vector3.ZERO)   # flach auf der Seite: man erkennt die Form von oben
		f.material_override = schatten_mat
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.set_meta("darf_rein", true)
		f.set_meta("umriss", true)
		f.rotation.z = PI / 2
		h.scale = Vector3(1.6, 0.03, 1.6) * float(ARTEN[a].lang)
		h.visible = false
		if a == "laterne":
			var l := OmniLight3D.new()
			l.light_color = Color(1, 0.8, 0.4)
			l.light_energy = 1.5
			l.omni_range = 2.5
			l.position = Vector3(0, 12, -0.2)   # der Halter ist flach, darum so hoch
			h.add_child(l)
		schatten[a] = h


func _bahn(art: String) -> Vector3:
	var i: int = ARTEN.keys().find(art)
	var u := jetzt()   # Uhrzeit statt Laufzeit: so schwimmt er bei allen an derselben Stelle
	var a: float = u * (0.16 + 0.025 * (i % 4)) * (1.0 if i % 2 == 0 else -1.0) + i * 2.4
	var o: Vector3 = fk.biber.see_ort(a, 0.63 + 0.22 * sin(u * 0.31 + i * 1.7))
	var b: Vector3 = fk.biber.SEE + Vector3(1.6, 0, 2.2)   # um die Burg herum
	if o.distance_to(b) < 1.85:
		o = b + (o - b).normalized() * 1.85
	return o


func _schatten(delta: float) -> void:
	takt_s -= delta
	if takt_s <= 0.0:
		takt_s = 1.0
		da_jetzt = wer_da()
	for a in schatten:
		var h: Node3D = schatten[a]
		h.visible = a in da_jetzt
		if not h.visible:
			continue
		var o := _bahn(a)
		var v: Vector3 = o - h.position
		h.position = Vector3(o.x, 0.115, o.z)
		if Vector2(v.x, v.z).length() > 0.0005 and v.length() < 1.0:
			h.rotation.y = lerp_angle(h.rotation.y, atan2(-v.x, -v.z) + sin(t() * 5.0 + o.x) * 0.16, minf(1.0, delta * 6.0))


var takt_s := 0.0


func _schatten_ort(art: String) -> Vector3:
	return fk.biber.welt(_bahn(art) + Vector3(0, 0.12, 0))


## Gefangener Fisch zappelt neben jedem, der einen hat
func _haende() -> void:
	var hat: Dictionary = stand().hat
	if hat.is_empty() and haende.is_empty():
		return
	for nm in haende.keys():
		if not hat.has(nm) or str(hat[nm][0]) != haende[nm].art:
			haende[nm].n.queue_free()
			haende.erase(nm)
	for p in main.players_node.get_children():
		var nm: String = p.player_name
		if not hat.has(nm) or not ARTEN.has(str(hat[nm][0])):
			continue
		if not haende.has(nm):
			var art := str(hat[nm][0])
			var f: Node3D = fk.teil(main, SG, ARTEN[art].teil, Vector3.ZERO, 0.0, groesse(art, int(hat[nm][1])))
			f.set_meta("darf_rein", true)
			f.set_meta("umriss", true)
			haende[nm] = {"n": f, "art": art}
		var yaw: float = p.yaw if "yaw" in p else p.rotation.y
		var n: Node3D = haende[nm].n
		n.global_position = p.global_position + Basis(Vector3.UP, yaw) * Vector3(-0.52, 1.2, -0.95)
		n.rotation = Vector3(0.35 + sin(t() * 13.0) * 0.14, yaw + PI * 0.62 + sin(t() * 9.0) * 0.12, 0)


# ---------------------------------------------------------------- Regal

func _ort() -> void:
	fk.teil(node, SG, "FischRegal", Vector3.ZERO)
	schild("FISCHE AUS DEM BIBERSEE", Vector3(0, 2.135, -0.46), 34)
	var i := 0
	for a in ARTEN:
		var o := Vector3(1.76 - FACH * (i % 5), 1.65 if i < 5 else 0.8, 0.1)
		fk.teil(node, SG, "FischBrett", o)
		var f: Node3D = fk.teil(node, SG, ARTEN[a].teil, o + Vector3(0, 0, -0.15), PI / 2)
		f.set_meta("darf_rein", true)   # hängt am Brett
		var l := schild("", o + Vector3(0, -0.46, -0.382), 17)
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED   # schon übersetzt, Namen bleiben
		l.line_spacing = -4.0
		l.visibility_range_end = 16.0
		regal[a] = {"f": f, "l": l}
		i += 1
	fk.kollision(node, [[Vector3(4.8, 2.4, 0.5), Vector3(0, 1.2, 0)]])


## Satz auf zwei Zeilen, damit er aufs Schildchen passt
func _zeilen(t: String) -> String:
	var m := t.find(" ", t.length() / 2 - 2)
	return t if m < 0 else t.left(m) + "\n" + t.substr(m + 1)


func _takt(_delta: float) -> void:
	var r: Dictionary = stand().r
	if headless or regal.is_empty() or str([r, main.cfg.streamer]) == regal_sig:
		return
	regal_sig = str([r, main.cfg.streamer])
	for a in regal:
		var e: Dictionary = r.get(a, {})
		var f: MeshInstance3D = regal[a].f
		f.material_override = fk.umriss() if e.is_empty() else null
		if e.is_empty():  # Umriss und wann er kommt
			f.scale = Vector3.ONE * 0.9
			regal[a].l.text = _zeilen(tr(ARTEN[a].wann))
			continue
		f.scale = Vector3.ONE * minf(1.2, groesse(a, int(e.g)) * 1.1)
		regal[a].l.text = "%s\n%s, %s" % [tr(ARTEN[a].name), gewicht(int(e.g)), main.SPRACHE.verdecken(str(e.von)).left(12)]


# ---------------------------------------------------------------- Ziel und Fenster

func target(_p: Vector3) -> Array:
	if headless:
		return []
	if node and fk.nah(node, 6.0) and fk.schaut(welt(Vector3(0, 1.3, 0)), 4.2, 0.8):
		return ["regal"]
	if not see_da() or not fk.nah(fk.biber.node, 14.0) or schatten.is_empty():
		return []
	if gezeigt >= 3 and not rutscht and fk.schaut(fk.biber.welt(Vector3(6.2, 1.0, -0.6)), 2.6, 0.85):
		return ["rutsche"]
	var best := ""
	var bw := 0.9
	for a in da_jetzt:
		var o: Vector3 = fk.biber.welt(schatten[a].position)
		if fk.schaut(o, REICH, bw):
			best = a
			bw = main.interact.blick(o, fk)
	if best != "":
		return ["schatten", best]
	if fk.biber.am_ufer() and fk.schaut(fk.biber.welt(fk.biber.SEE), 9.0, 0.7):
		return ["warten"]
	return []


func prompt(z: Array) -> String:
	match z[0]:
		"regal": return "[E] Fisch-Regal ansehen"
		"rutsche": return "[E] Rutschen"
		"schatten": return "[E] Kescher auswerfen"
	return "Schau auf einen Schatten im Wasser, dann wirfst du den Kescher aus."


func use(z: Array) -> void:
	match z[0]:
		"regal":
			auf()
		"rutsche":
			_rutschen()
		"schatten":
			if wurf_t <= 0.0:
				wurf_t = WURF_MS / 1000.0 + 0.1
				req_fang.rpc_id(1, z[1])


## Der eigene Spieler klettert hoch und rutscht in den See (die Position geht wie immer an alle)
func _rutschen() -> void:
	var lp = main.local_player
	if rutscht or lp.riding:
		return
	rutscht = true
	var tw := create_tween()
	var von: Vector3 = lp.global_position
	var punkte := [Vector3(6.3, 0.2, -0.6), Vector3(5.75, 1.62, -0.6), Vector3(5.4, 1.6, -0.6), Vector3(4.95, 1.22, -0.6), Vector3(4.4, 0.74, -0.6), Vector3(3.85, 0.42, -0.6), Vector3(3.2, 0.32, -0.6), Vector3(2.2, 0.1, -0.4)]
	var dauer := [0.25, 0.7, 0.25, 0.22, 0.2, 0.17, 0.18, 0.3]
	for i in punkte.size():
		var a: Vector3 = von
		var b: Vector3 = fk.biber.welt(punkte[i])
		tw.tween_method(func(k: float):
			lp.velocity = Vector3.ZERO
			lp.global_position = a.lerp(b, k), 0.0, 1.0, dauer[i])
		if i == 2:
			tw.tween_callback(func(): main.play_sfx("huiii", b))
		von = b
	tw.tween_callback(func():
		rutscht = false
		main.play_sfx("platsch", lp.global_position, 2.0)
		main.chips(lp.global_position + Vector3(0, 0.4, 0), Color(0.65, 0.88, 1.0), 26))


func fuellen() -> void:
	var r: Dictionary = stand().r
	kopf("FISCHE AUS DEM BIBERSEE", "sf_klecks", "%d von %d Arten gefangen. Es zählt der größte Fang." % [r.size(), ARTEN.size()])
	for a in ARTEN:
		var e: Dictionary = r.get(a, {})
		var satz: String = tr(ARTEN[a].wann)
		if not e.is_empty():
			satz = tr("Rekord: %s von %s.") % [gewicht(int(e.g)), str(e.von)] + "\n" + satz
		main.guistil.kachel(main.overlay_body, ARTEN[a].bild, main.guistil.GOLD, ARTEN[a].name if not e.is_empty() else "Noch nicht gefangen", satz, [], "card" if e.is_empty() else "card_max")


## Fenster an der Tafel der Biber (biber.gd): was sie sich wünschen
func wuensche() -> void:
	var d := stand()
	for i in EXTRA.size():
		var e: Dictionary = EXTRA[i]
		var fertig := int(d.x) > i
		var z := []
		for a in e.arten:
			z.append(("%s (%s)" % [tr(ARTEN[a].name), tr("ist da")]) if a in d.w else "%s. %s" % [tr(ARTEN[a].name), tr(ARTEN[a].wann)])
		main.guistil.kachel(main.overlay_body, ARTEN[e.arten[0]].bild, main.guistil.GOLD, e.name, tr("Fertig gebaut!") if fertig else tr("Dafür wünschen sie sich:") + "\n" + "\n".join(z), [], "card_max" if fertig else "card")


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	for z in ["morgen", "tag", "abend", "nacht"]:   # zu jeder Zeit schwimmt etwas, jede Art kommt irgendwann
		for j in 4:
			if not ARTEN.keys().any(func(a): return da_ist(a, z, false, j)):
				f.append("seefische leer %s %d" % [z, j])
	for a in ARTEN:
		if not ["morgen", "tag", "nacht"].any(func(z): return range(4).any(func(j): return da_ist(a, z, true, j))):
			f.append("seefische nie da: " + a)
	var alt := [main.prog.get("seefische"), main.prog.get("biber"), main.inv.get(1, {}).duplicate(), main.money]
	main.prog.erase("seefische")
	main.prog["biber"] = {"s": 3, "h": 0, "tag": 0}
	probe = "tag 0 1"
	fangen(1, "klecks", 0.0)
	main.prog["biber"] = {"s": 4, "h": 0, "tag": 0}
	fangen(1, "schnarch", 0.0)   # schläft am Tag nicht hier
	if not stand().r.is_empty():
		f.append("seefische zu früh %s" % str(stand()))
	var nm: String = main._pname(1)
	var hoch := 0
	for i in 12:
		wurf_ms.clear()
		fangen(1, "klecks", 0.0)
		hoch = maxi(hoch, int(stand().hat[nm][1]))
	if int(stand().r.klecks.g) != hoch or stand().r.klecks.von != nm or hoch > 900:
		f.append("seefische Rekord %s" % str(stand()))
	wurf_ms.clear()
	fangen(1, "sonne", 1.0)
	if stand().r.has("sonne"):
		f.append("seefische entwischt nicht")
	schenken(1, 0)
	schenken(1, 0)   # die Hände sind schon leer
	if stand().w != ["klecks"] or reif() != -1 or not stand().hat.is_empty():
		f.append("seefische Geschenk %s" % str(stand()))
	main.prog.seefische.w.append("laterne")
	bau_t = 0.0
	if fk.biber.node:
		_see_host(0.1)
		_see_host(0.1)
		if extras() != 1:
			f.append("seefische Steg %d" % extras())
	if main.inv.get(1, {}) != alt[2] or main.money != alt[3]:
		f.append("seefische bringen Geld oder Ware")
	probe = ""
	bau_t = 0.0
	wurf_ms.clear()
	for x in [["seefische", alt[0]], ["biber", alt[1]]]:
		if x[1] == null:
			main.prog.erase(x[0])
		else:
			main.prog[x[0]] = x[1]
	return f


func posen() -> void:
	var viel := {"r": {}, "hat": {}, "w": ARTEN.keys(), "x": 3}
	var wer := ["Adrian", "Mia", "Opa", "Ben"]
	for a in ARTEN:
		viel.r[a] = {"g": roundi(lerpf(ARTEN[a].g[0], ARTEN[a].g[1], 0.6)), "von": wer[viel.r.size() % 4]}
	var see := func(d: Dictionary, p: String):
		main.prog["biber"] = {"s": 4, "h": 0, "tag": 0}
		main.prog["seefische"] = d.duplicate(true)
		probe = p
		takt_s = 0.0
		fk.biber.gebaut = ""
	foto("t179_regal", Vector3(0.4, 0, -4.0), Vector3(0, 1.3, 0), see.bind(viel, "tag 0 1"), -0.05)
	foto("t196_regal_leer", Vector3(0.4, 0, -4.0), Vector3(0, 1.3, 0), see.bind({"r": {}, "hat": {}, "w": [], "x": 0}, "tag 0 1"), -0.05)  # nur Umrisse und Hinweise
	foto("t179_regal_fenster", Vector3(0.4, 0, -4.0), Vector3(0, 1.3, 0), func():
		see.call(viel, "tag 0 1")
		get_tree().create_timer(0.8).timeout.connect(auf), -0.05)
	for x in [["t179_see", Vector3(0.8, 2.2, -11.4), Vector3(1.6, 0.3, 0.0), "tag 1 1", -0.3], ["t179_schatten", Vector3(-3.9, 0.35, 0.75), Vector3(0.5, 0, 1.4), "nacht 1 3", -0.55], ["t179_steg", Vector3(-1.6, 0.35, 3.2), Vector3(-5.4, 0.2, 0.9), "tag 0 1", -0.2], ["t179_rutsche", Vector3(-0.6, 0.1, -1.6), Vector3(4.6, 0.8, -0.8), "tag 0 2", -0.08], ["t179_fang", Vector3(-3.6, 0.35, 0.75), Vector3(1.0, 0, 2.0), "tag 0 1", -0.25]]:
		main.shot_posen.append([x[0], func():
			var d := viel.duplicate(true)
			if x[0] == "t179_fang":
				d.hat[main.local_player.player_name] = ["sonne", 2100]
			see.call(d, x[3])
			main._pose(fk.biber.welt(x[1]), fk.biber.welt(x[2]), x[4])
			await get_tree().create_timer(2.5).timeout
			if x[0] == "t179_fang":
				main.show_banner("NEUER FISCH-REKORD", tr("%s hat %s gefangen: %s!") % ["Adrian", tr("Sonnen-Siggi"), gewicht(2100)])
				await get_tree().create_timer(0.8).timeout])
	main.shot_posen.append(["t179_wunsch", func():
		see.call({"r": viel.r, "hat": {}, "w": ["klecks", "laterne", "hecht"], "x": 1}, "tag 0 1")
		main._pose(fk.biber.welt(Vector3(-2.3, 0, -9.2)), fk.biber.welt(Vector3(-2.3, 1, -6.9)), -0.1)
		await get_tree().create_timer(0.8).timeout
		fk.biber.auf()
		await get_tree().create_timer(1.0).timeout])
