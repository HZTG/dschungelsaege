extends "res://spassort.gd"
## Runde 219: der Sprung ins Publikum. Zwischen zwei Liedern nimmst du Anlauf, springst von der Bühne, und die Tiere tragen dich auf den Händen herum.
## Meistens. Manchmal schaut das Huhn gerade woanders hin. Alle Mitspieler sehen zu, die Pause wartet so lange.
## Der Host würfelt. Gemerkt: main.prog.bandsprung {Name: so viele Meter wurde man am weitesten getragen}

const DAUER := 9.0
const FLUG_AB := 1.5            # so lange dauert der Anlauf
const LANDE := 2.5
const MEISTENS := 0.8
const LOS := Vector3(6.6, 0.95, 0)
const HOCH := 1.95              # so hoch halten sie einen
const GASSE := AABB(Vector3(-5.6, -1.0, 2.7), Vector3(9.0, 6.0, 4.9))   # hier wird getragen (bei seite = 1, sonst gespiegelt)
const LICHT_BIT := 1 << 16      # nur der Springer liegt auf dieser Ebene: sein Scheinwerfer trifft sonst nichts
const AUSREDEN := ["Das Huhn wollte dich fangen. Es hat Flügel, keine Arme.", "Plumps. Alle haben gedacht, der andere fängt.", "Der Pinguin hat gerade gewunken.", "Der Boden hat dich gefangen. Danke, Boden."]

var wer := 0                    # dieser Spieler fliegt gerade, 0 = keiner
var t := 0.0
var gut := true
var weit := 10
var seite := 1.0
var spruch := 0
var pause_key := -1             # Host: einmal je Pause
var figur := {}
var gelandet := false
var strahler: OmniLight3D


func laeuft() -> bool:
	return wer != 0


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_sprung() -> void:
	if multiplayer.is_server():
		springen(main._sender(), randf())


func springen(s: int, wurf: float) -> bool:
	var b: Node = fk.bandheld
	if wer != 0 or not b.wer.has(s) or main.juke.playing or b.fremd() or b.uebt != 0 or str(b.lied_da[0]) == "" or pause_key == b.lied_da[1] or fk.bandwahl.sucht != 0:
		return false
	pause_key = b.lied_da[1]
	b.pause_t = 0.0
	var ok := wurf < MEISTENS
	var m := randi_range(8, 24) if ok else randi_range(1, 3)
	los.rpc(s, ok, m, randf() < 0.5, randi() % AUSREDEN.size())
	var nm: String = main._pname(s)
	if m > int(main.prog.get("bandsprung", {}).get(nm, 0)):
		var d: Dictionary = main.prog.get("bandsprung", {}).duplicate()
		d[nm] = m
		main.prog["bandsprung"] = d
		main.sync_prog.rpc(main.prog)
	return true


## Darf ich gerade springen?
func da() -> bool:
	return fk.bandwahl.bereit_zum_druecken() and pause_key != fk.bandheld.lied_da[1]


func druecken() -> bool:
	if not da():
		return false
	req_sprung.rpc_id(1)
	return true


func eingabe(e: InputEvent) -> bool:
	if e is InputEventKey and e.pressed and not e.echo and (e.physical_keycode if e.physical_keycode != 0 else e.keycode) == KEY_SPACE or e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_RIGHT_SHOULDER:
		return druecken()
	return false


# ---------------------------------------------------------------- Alle Rechner

@rpc("authority", "call_local", "reliable")
func los(s: int, ok: bool, m: int, links: bool, sp: int) -> void:
	wer = s
	t = 0.0
	gut = ok
	weit = clampi(m, 1, 60)
	seite = -1.0 if links else 1.0
	spruch = clampi(sp, 0, AUSREDEN.size() - 1)
	gelandet = false
	pause_key = fk.bandheld.lied_da[1]
	if headless or not fk.bandheld.spiele:
		return
	var p = main._player(s)
	if p == null:
		return
	if not figur.is_empty():
		figur.n.free()
	figur = preload("res://figurbau.gd").bauen(main, fk.bandheld.ruhe.saal.saal, main.look.aussehen(p.player_name, p.skin, p))
	for k in ["rumpf", "kopf", "arm_l", "arm_r", "bein_l", "bein_r"]:
		var mi: MeshInstance3D = figur[k]
		mi.layers = fk.bandheld.ruhe.saal.BIT | LICHT_BIT
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if strahler == null:
		strahler = OmniLight3D.new()
		strahler.light_cull_mask = LICHT_BIT
		strahler.light_color = Color(1.0, 0.95, 0.82)
		strahler.light_energy = 2.6
		strahler.omni_range = 7.0
		strahler.omni_attenuation = 0.6
		fk.bandheld.ruhe.saal.saal.add_child(strahler)
	strahler.visible = true
	if p != main.local_player:
		p.model.visible = false
	fk.bandheld.ruhe.saal.neu_pruefen()
	main.play_sfx("fanfare", main.drum_p, -8.0, 1.2)


## Steht das (Ort im Saal) da, wo gerade jemand getragen wird? Dann ist es so lange weg (bandsaal.gd, bandpogo.gd)
func im_weg(p: Vector3) -> bool:
	return wer != 0 and GASSE.has_point(Vector3(p.x, p.y, p.z * seite))


## Landet er auf dem Boden, machen auch die Tiere Platz
func platsch(p: Vector3) -> bool:
	return wer != 0 and not gut and Vector2(p.x - 1.9, p.z - seite * 4.4).length() < 1.9


## Wo die Figur zu dieser Zeit ist: [Ort im Saal, Kippen, Drehung]
static func bahn(z: float, ok: bool, s: float, m: int) -> Array:
	var auf := Vector3(2.4, HOCH, s * 5.1)
	if z < FLUG_AB:   # Anlauf auf der Bühne
		var q := z / FLUG_AB
		return [LOS + Vector3(1.2 * (1.0 - q), 0.08 * absf(sin(z * 16.0)), -s * 1.4 * (1.0 - q)), 0.0, atan2(4.2, -s * 5.1)]
	if z < LANDE:
		var q := (z - FLUG_AB) / (LANDE - FLUG_AB)
		return [LOS.lerp(auf, q) + Vector3(0, sin(q * PI) * 1.9, 0), lerpf(0.0, -PI / 2.0, minf(1.0, q * 1.4)), atan2(4.2, -s * 5.1) + q * 0.8]
	var fertig := DAUER - 1.4
	if ok:
		var q := clampf((z - LANDE) / (fertig - LANDE), 0.0, 1.0)
		var lang := clampf(m / 24.0, 0.3, 1.0)
		var p := Vector3(lerpf(2.4, 2.4 - 6.4 * lang, q), HOCH + 0.14 * absf(sin(z * 6.0)), s * (5.1 + 1.1 * sin(q * PI * 2.0)))
		if z > fertig:   # sie stellen dich wieder hin
			var r := (z - fertig) / 1.4
			return [Vector3(p.x, lerpf(HOCH, 0.0, smoothstep(0.0, 0.7, r)), p.z - s * 1.3 * r), lerpf(-PI / 2.0, 0.0, smoothstep(0.0, 0.7, r)), s * 0.5]
		return [p, -PI / 2.0 + 0.12 * sin(z * 6.0), s * 0.5 + (z - LANDE) * 0.9]
	var u := z - LANDE
	if u < 0.45:   # sie machen Platz
		return [Vector3(2.4, lerpf(HOCH, 0.2, (u / 0.45) * (u / 0.45)), s * 5.1), -PI / 2.0, 0.8 * s]
	var auf_ := smoothstep(2.2, 3.4, u)
	return [Vector3(2.4 - auf_ * 0.6, lerpf(0.2, 0.0, auf_), s * (5.1 - 0.9 * auf_)), -PI / 2.0 * (1.0 - auf_), 0.8 * s]


func _process(delta: float) -> void:
	if main == null or wer == 0 or fk.bandheld == null:
		return
	t += delta
	var b: Node = fk.bandheld
	if t >= DAUER or main.juke.playing or main._player(wer) == null or b.wer.is_empty():
		_ende()
		return
	if headless or figur.is_empty() or not b.spiele or not is_instance_valid(figur.n):
		return
	var o := bahn(t, gut, seite, weit)
	figur.n.position = o[0]
	figur.n.rotation = Vector3(o[1], o[2], 0) if absf(o[1]) > 0.01 else Vector3(0, o[2], 0)
	var lauf := sin(t * 16.0)
	if t < FLUG_AB:
		figur.arm_l.rotation = Vector3(lauf, 0, -0.15)
		figur.arm_r.rotation = Vector3(-lauf, 0, 0.15)
		figur.bein_l.rotation.x = -lauf * 0.9
		figur.bein_r.rotation.x = lauf * 0.9
	else:
		var fuchtel := 0.3 * sin(t * 9.0)
		figur.arm_l.rotation = Vector3(0, 0, -2.5 + fuchtel)
		figur.arm_r.rotation = Vector3(0, 0, 2.5 + fuchtel)
		figur.bein_l.rotation.x = 0.25 * sin(t * 7.0)
		figur.bein_r.rotation.x = -0.25 * sin(t * 7.0)
	if t >= FLUG_AB and t - delta < FLUG_AB:
		main.play_sfx("huiii", main.drum_p, -2.0)
	if t >= LANDE + (0.0 if gut else 0.45) and not gelandet:
		gelandet = true
		if gut:
			main.play_sfx("applaus", main.drum_p, -1.0, 1.1)
			fk.bandpogo.toben(DAUER - LANDE - 1.0)
		else:
			main.play_sfx("plumps", main.drum_p, 2.0)
			main.play_sfx("st_ohh", main.drum_p, -2.0)
			fk.bandshow.beben(0.9)
	fk.bandpogo.wild = maxf(fk.bandpogo.wild, 0.85)
	_kamera(o[0], delta)


## Die Kamera fliegt mit, am Ende steht sie wieder hinter der Bahn
func _kamera(p: Vector3, delta: float) -> void:
	var b: Node = fk.bandheld
	var xf: Transform3D = b.ort(b.wer[main._my_id()][1])
	var saal: Transform3D = b.ruhe.saal.saal.global_transform
	var mit := smoothstep(0.0, 0.9, t) * (1.0 - smoothstep(DAUER - 0.8, DAUER, t))
	var nah := smoothstep(FLUG_AB, LANDE + 0.3, t)   # beim Anlauf von weitem, danach dicht über den Köpfen
	var lokal := Vector3(p.x - 4.4, 3.5, p.z * 0.45).lerp(Vector3(p.x - 2.1, maxf(p.y, 0.9) + 2.3, p.z - seite * 2.0), nah)
	strahler.position = p + Vector3(-1.0, 2.2, -seite * 1.0)
	var hin := saal * lokal
	b.cam.global_position = (xf * b.KAMERA).lerp(hin, mit)
	var ziel: Vector3 = (xf * b.BLICK).lerp(saal * (p + Vector3(0.4 * (1.0 - nah), 0.2 - 0.1 * nah, 0)), mit)
	b.cam.look_at(ziel)


func _ende() -> void:
	var p = main._player(wer)
	if p and p.model and p != main.local_player:
		p.model.visible = true
	wer = 0
	if not figur.is_empty():
		if is_instance_valid(figur.n):
			figur.n.queue_free()
		figur = {}
		strahler.visible = false
		fk.bandheld.ruhe.saal.neu_pruefen()
	var b: Node = fk.bandheld
	if b.spiele and b.cam and b.wer.has(main._my_id()):
		var xf: Transform3D = b.ort(b.wer[main._my_id()][1])
		b.cam.global_position = xf * b.KAMERA
		b.cam.look_at(xf * b.BLICK)


## Aus bandheld_bild.gd: solange einer fliegt, gehört die Mitte ihm
func rufen(a: Control, g: Vector2) -> bool:
	if wer == 0:
		return false
	var nm: String = main.SPRACHE.verdecken(main._pname(wer))
	var m := Vector2(g.x * 0.5, g.y * 0.14)
	if t < LANDE:
		a._text(tr("%s springt ins Publikum!") % nm, m, 32, a.GOLD, true)
	elif gut:
		a._text(tr("Sie tragen dich! %d Meter") % int(weit * clampf((t - LANDE) / (DAUER - 1.4 - LANDE), 0.0, 1.0)) if wer == main._my_id() else tr("Das Publikum trägt %s!") % nm, m, 34, a.GOLD, true)
	else:
		a._text(tr(AUSREDEN[spruch]), m, 26, a.CREME, true)
	return true


## Taste zwischen zwei Liedern (PC)
func hinweis(a: Control, g: Vector2) -> void:
	if not da() or main.mobile:
		return
	var m := Vector2(26.0, g.y - 96.0)
	a.draw_style_box(main.guistil.leiste_sb(false), Rect2(m, Vector2(300, 46)))
	a.draw_style_box(main.guistil.taste_sb(), Rect2(m + Vector2(6, 6), Vector2(92, 34)))
	a._text(tr("Leertaste"), m + Vector2(52, 29), 15, a.GOLD, true)
	a._text(tr("Ins Publikum springen"), m + Vector2(106, 30), 16, a.CREME)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	for ok in [true, false]:
		var alt: Vector3 = bahn(0.0, ok, 1.0, 20)[0]
		var z := 0.0
		while z < DAUER:
			z += 0.05
			var p: Vector3 = bahn(z, ok, 1.0, 20)[0]
			if p.distance_to(alt) > 0.75 or p.y < -0.01:
				f.append("bandsprung: Sprung in der Bahn bei %.2f (%s nach %s)" % [z, alt, p])
				break
			alt = p
	var b: Node = fk.bandheld
	if main.band_pause() or b.fremd() or not b.wer.is_empty() or main.juke.playing and not main.juke.auto:
		return f
	var merk := [main.prog.get("bandsprung"), b.wer, b.lied_da]
	var ich: int = main._my_id()
	main.juke.stop()
	main.prog.erase("bandsprung")
	b.wer = {ich: [0, 0, 0, 0]}
	b.lied_da = ["Prüfung", 4321]
	if springen(987, 0.1) or not springen(ich, 0.1) or not laeuft() or not b.fremd() or not gut or int(main.prog.get("bandsprung", {}).get(main._pname(ich), 0)) < 8:
		f.append("bandsprung: der Sprung geht nicht los")
	_ende()
	if springen(ich, 0.1):
		f.append("bandsprung: zweimal in einer Pause")
	pause_key = -1
	springen(ich, 0.95)
	if gut or weit > 3:
		f.append("bandsprung: Pech ist kein Pech")
	_ende()
	pause_key = -1
	b.wer = merk[1]
	b.lied_da = merk[2]
	if merk[0] == null:
		main.prog.erase("bandsprung")
	else:
		main.prog["bandsprung"] = merk[0]
	return f


func posen() -> void:
	for i in 3:
		main.shot_posen.append([["bj_flug", "bj_getragen", "bj_plumps"][i], func():
			if i == 0:
				await fk.bandheld._szene(3, 15200.0)
				await get_tree().create_timer(0.6).timeout
				main.juke.stop()
				fk.bandheld.bild_t = -1.0
			fk.bandheld.pause_t = -99.0
			if wer != 0:
				_ende()
			set_process(true)
			los(main._my_id(), i < 2, 20, false, 0)
			t = [1.75, 4.2, 3.0][i]
			await get_tree().create_timer(0.35).timeout
			set_process(false)])
