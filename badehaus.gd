extends "res://ort7.gd"
## Badehaus (ab Zone 2): Beim Fällen wird man schmutzig (Späne, Erde, Harz: Flecken an Hose und Hemd, alle sehen es).
## [E] an der Dusche: Vorhang zu, der Kessel heizt mit 1 Stamm, es dampft, der Dreck läuft ab.
## Danach "Blitzsauber": +10 % Lauf-Tempo (kalt 3 Minuten, warm 6, mit Harz-Seife aus der Harz-Küche doppelt so lang).
## Update 204: 4 Ausbau-Stufen (hausstufen.gd), man baut an der Tafel mit dem Bauplan aus. Jede Stufe hält ein Viertel länger sauber und bringt etwas zum Anfassen:
## 1 zweite Wanne (zwei baden zugleich), 2 Dampfbad oben (am Rad drehen: alle in der Nähe sind sauber), 3 Riesen-Ente (Kette: quietscht, macht Blasen,
## jedes fünfte Mal spritzt sie), 4 Gold und ein Wasserfall in die Wanne (danach funkelt man).
## Der Dreck selbst liegt weiter in spiel6.gd (dreck, set_dreck), hier kommt nur das Fällen dazu.

const Rauch := preload("res://rauch.gd")
const Stufen := preload("res://hausstufen.gd")
const DUSCHE := Vector3(-1.2, 0.2, 0.35)
const BRAUSE := Vector3(-1.2, 1.95, 0.27)
const WANNE := Vector3(1.3, 0.92, 0.2)
const WANNE2 := Vector3(1.55, 0.3, -2.2)
const RAD := Vector3(-2.35, 1.3, -1.86)
const KETTE := Vector3(0.15, 2.4, -1.8)
const TAFEL := Vector3(2.35, 1.4, -1.76)
const ENTE := Vector3(-1.5, 5.98, -0.6)
const FALL := Vector3(1.6, 3.06, -2.26)
const ORTE := [DUSCHE, WANNE2]
const DAUER := 4.5
const KALT := 180.0
const WARM := 360.0
const JE_BAUM := 0.05        # so viel schmutziger je gefälltem Baum
const MAX_ARBEIT := 0.8

var vorhang: Node3D
var ente: Node3D
var seifen: Array = []
var wasser: CPUParticles3D
var dampf: CPUParticles3D
var rauch: CPUParticles3D
var lauf: Array[float] = [0.0, 0.0]     # Dusche, Wanne: läuft gerade so lange noch (alle Rechner)
var wer: Array[int] = [0, 0]
var besetzt: Array[float] = [0.0, 0.0]  # Host
var stufen: Stufen
var wanne_koerper: StaticBody3D
var rad: Node3D
var kette: Node3D
var riese: Node3D
var fall: Node3D
var blasen: CPUParticles3D
var strahl: CPUParticles3D
var schwaden: CPUParticles3D
var wolke: CPUParticles3D
var gischt: CPUParticles3D
var rad_t := 0.0
var enten_t := 0.0
var strahl_t := 0.0
var rad_frei := 0.0          # Host
var enten_frei := 0.0        # Host
var enten_n := 0             # Host
var baeume := -1             # eigene Bäume beim letzten Blick


func _init() -> void:
	ab = 2
	titel = "Badehaus"
	neu_text = "Vom Fällen schmutzig? Duschen macht dich flinker."
	icon = "st_teich"
	PLATZ = AABB(Vector3(-2.9, 0.1, -2.6), Vector3(5.8, 8.4, 4.8))


func _ready() -> void:
	stufen = Stufen.new(self, "badehaus", "Badehaus", icon, [0, 40, 120, 300, 700], [2, 3, 6, 11, 16], ["",
		"Eine zweite Wanne vor dem Haus. Zu zweit baden!",
		"Ein Dampfbad im Obergeschoss. Dreh am roten Rad!",
		"Eine Riesen-Ente auf dem Dach. Zieh an der Kette!",
		"Gold auf der Kuppel und ein Wasserfall in die Wanne"])
	add_child(stufen)


func _ort() -> void:
	teil("Badehaus", Vector3.ZERO, 0.0, null, HANDEL)
	schild("BADEHAUS", Vector3(0, 2.62, -1.765), 44)
	vorhang = teil("BadVorhang", Vector3(-2.25, 2.2, -0.92))
	vorhang.scale.x = 0.3
	laterne(Vector3(0, 2.5, -0.9))
	ente = teil("BadEnte", WANNE)
	for i in 6:
		seifen.append(teil("HarzSeife", Vector3(1.12 + (i % 3) * 0.26, 0.74 + (i / 3) * 0.1, 1.28)))
	wasser = partikel(BRAUSE, Color(0.6, 0.85, 1.0, 0.8), 60, 0.6, Vector3(0, -3.0, 0), 0.16, 0.04, 6.0)
	dampf = partikel(BRAUSE + Vector3(0, -1.2, 0), Color(1, 1, 1, 0.22), 22, 2.0, Vector3(0, 0.6, 0), 0.6, 0.24)
	Rauch.rauchen(dampf, Color(1, 1, 1, 0.4), 0.7)
	rauch = partikel(Vector3(-1.95, 4.1, 1.1), Color(0.75, 0.75, 0.78, 0.5), 12, 2.6, Vector3(0.1, 0.7, 0), 0.08, 0.2)
	Rauch.rauchen(rauch, Color(0.72, 0.72, 0.75, 0.6), 0.7)
	fk.kollision(node, [[Vector3(5.0, 0.16, 3.6), Vector3(0, 0.08, 0)], [Vector3(4.8, 2.5, 0.3), Vector3(0, 1.4, 1.65)], [Vector3(0.3, 2.5, 2.3), Vector3(-2.35, 1.4, 0.55)],
		[Vector3(0.2, 1.4, 2.4), Vector3(0.12, 0.85, 0.3)], [Vector3(1.8, 0.9, 1.8), Vector3(1.3, 0.55, 0.2)], [Vector3(0.7, 1.4, 0.7), Vector3(-1.95, 0.8, 1.1)],
		[Vector3(0.24, 2.6, 0.24), Vector3(-2.35, 1.4, -1.55)], [Vector3(0.24, 2.6, 0.24), Vector3(0.15, 1.4, -1.55)], [Vector3(0.24, 2.6, 0.24), Vector3(2.35, 1.4, -1.55)]])
	_ausbauten()


## Update 204: die Tafel und was mit den Stufen dazukommt
func _ausbauten() -> void:
	stufen.leeren()
	fk.teil(node, Stufen.GLB, "BadPlan", TAFEL)
	for i in range(1, 5):
		stufen.teil(i, "BadStufe%d" % i)
	stufen.teil(2, "BadKuppelKlein", Vector3.ZERO, null, 3)  # hier sitzt später die Ente
	rad = stufen.teil(2, "BadRad", RAD)
	riese = stufen.teil(3, "BadRiesenente", ENTE)
	kette = stufen.teil(3, "BadKette", KETTE)
	fall = stufen.teil(4, "BadWasserfall", FALL)
	stufen.kollision(1, [[Vector3(1.9, 0.86, 0.72), Vector3(1.55, 0.43, -2.2)]])
	wanne_koerper = stufen.formen[1][0].get_parent()
	schwaden = partikel(Vector3(0, 4.6, -1.9), Color(1, 1, 1, 0.22), 5, 2.6, Vector3(0, 0.5, -0.35), 1.6, 0.3)
	Rauch.rauchen(schwaden, Color(1, 1, 1, 0.3), 0.7)
	wolke = partikel(Vector3(0, 4.3, -2.0), Color(1, 1, 1, 0.3), 34, 2.4, Vector3(0, 0.4, -0.9), 1.7, 0.4)
	Rauch.rauchen(wolke, Color(1, 1, 1, 0.5), 1.0)
	blasen = partikel(ENTE + Vector3(0, 1.1, -1.0), Color(0.8, 0.95, 1.0, 0.45), 26, 3.6, Vector3(0, 0.5, -1.3), 0.25, 0.24, -0.15)
	var kugel := SphereMesh.new()
	kugel.radius = 0.12
	kugel.height = 0.24
	kugel.radial_segments = 8
	kugel.rings = 4
	blasen.mesh = kugel
	blasen.spread = 40.0
	strahl = partikel(ENTE + Vector3(0, 1.05, -1.0), Color(0.6, 0.85, 1.0, 0.8), 70, 1.5, Vector3(0, 0.6, -3.2), 0.1, 0.12, 6.0)
	gischt = partikel(Vector3(1.6, 0.95, -2.3), Color(0.9, 0.97, 1.0, 0.7), 22, 0.5, Vector3(0, 1.4, 0), 0.3, 0.07, 6.0)
	stufen.auffrischen()


func spiel() -> Node:
	return main.welt6.spiel if main.welt6 else null


func dreck() -> float:
	return float(spiel().dreck) if spiel() else 0.0


func seife() -> int:
	return int(main.prog.get("harzkueche", {}).get("seife", 0))


# ---------------------------------------------------------------- Host

## wo: 0 Dusche, 1 zweite Wanne (ab Stufe 1)
@rpc("any_peer", "call_local", "reliable")
func req_dusche(wo := 0) -> void:
	if not multiplayer.is_server() or wo < 0 or wo > 1 or wo == 1 and stufen.stufe() < 1:
		return
	var s: int = main._sender()
	if not da(s) or range(2).any(func(k): return t() < besetzt[k] and wer[k] == s):
		return
	if t() < besetzt[wo]:
		main._tell(s, "Die Dusche ist gerade besetzt." if wo == 0 else "In der Wanne sitzt schon jemand.")
		return
	besetzt[wo] = t() + DAUER + 0.5
	var warm := holz_nehmen(s, 1) > 0
	var mit := seife() > 0
	if mit:
		main.prog.harzkueche["seife"] = seife() - 1
	var sek := dauer(warm, mit)
	main._send_team(0, "")
	dusche_fx.rpc(s, warm, wo)
	await get_tree().create_timer(DAUER).timeout
	if main._player(s) == null or wer[wo] != s:
		return
	fk.buff(s, "sauber", sek)
	main._tell(s, "Blitzsauber! +10 %% Lauf-Tempo für %d Minuten.%s%s" % [int(sek / 60.0), "" if warm else " (Kalt geduscht: im Holzlager lag kein Stamm für den Kessel.)", " Die Harz-Seife hält doppelt so lang." if mit else ""])


func dauer(warm: bool, mit_seife: bool) -> float:
	return (WARM if warm else KALT) * (2.0 if mit_seife else 1.0) * (1.0 + 0.25 * stufen.stufe())


@rpc("authority", "call_local", "reliable")
func dusche_fx(peer: int, warm: bool, wo := 0) -> void:
	wer[wo] = peer
	lauf[wo] = DAUER
	if headless or node == null:
		return
	an(rauch, warm)
	dampf.amount = 34 if warm else 10
	main.play_sfx("spritz", welt(ORTE[wo]), -8.0, 0.9)
	if peer == main._my_id() and main.local_player:
		var lp = main.local_player
		if wo == 1:
			lp.add_collision_exception_with(wanne_koerper)
		create_tween().tween_property(lp, "global_position", welt(ORTE[wo]), 0.35)


## Stufe 2: am roten Rad drehen. Mit 1 Stamm dampft es aus allen Fenstern, alle in der Nähe sind sauber
@rpc("any_peer", "call_local", "reliable")
func req_dampf() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	if stufen.stufe() < 2 or not da(s) or t() < rad_frei:
		return
	if holz_nehmen(s, 1) < 1:
		main._tell(s, "Der Kessel ist kalt. Leg einen Stamm ins Holzlager oder bring einen mit.")
		return
	rad_frei = t() + 20.0
	for p in main.players_node.get_children():
		var id := int(str(p.name))
		if da(id):
			fk.buff(id, "sauber", dauer(false, false))
			main._tell(id, "Dampfbad! Alle hier sind blitzsauber: +10 %% Lauf-Tempo für %d Minuten." % int(dauer(false, false) / 60.0))
	main._send_team(0, "")
	dampf_fx.rpc()


@rpc("authority", "call_local", "reliable")
func dampf_fx() -> void:
	rad_t = 6.0
	if headless or node == null:
		return
	main.play_sfx("dampf", welt(RAD), -3.0)
	if fk.nah(node, 11.0) and spiel():
		spiel().dreck = 0.0


## Stufe 3: die Kette der Riesen-Ente. Jedes fünfte Mal spritzt sie Wasser vor das Haus
@rpc("any_peer", "call_local", "reliable")
func req_ente() -> void:
	if not multiplayer.is_server() or stufen.stufe() < 3 or not da(main._sender()) or t() < enten_frei:
		return
	enten_frei = t() + 1.2
	enten_n += 1
	ente_fx.rpc(enten_n % 5 == 0)


@rpc("authority", "call_local", "reliable")
func ente_fx(spritzt: bool) -> void:
	enten_t = 1.2
	if spritzt:
		strahl_t = 2.2
	if headless or node == null:
		return
	main.play_sfx("ente", welt(ENTE), 0.0, 1.5)
	if spritzt:
		main.play_sfx("spritz", welt(ENTE), -4.0, 0.7)
		main.float_text(welt(ENTE + Vector3(0, 2.4, -0.6)), "Platsch!", Color(0.7, 0.95, 1.0), 70)
		if fk.nah(node, 8.0) and spiel():
			spiel().dreck = 0.0


# ---------------------------------------------------------------- Lokal

func _takt(delta: float) -> void:
	if headless or main.local_player == null:
		return
	var n := int(main.stats.get(main._pname(main._my_id()), {}).get("baeume", 0))
	if baeume >= 0 and n > baeume and spiel():  # gefällte Bäume machen schmutzig, Matsch darf darüber liegen
		spiel().dreck = maxf(dreck(), minf(MAX_ARBEIT, dreck() + JE_BAUM * mini(n - baeume, 6)))
	baeume = n
	for wo in 2:
		if lauf[wo] > 0.0:
			lauf[wo] -= delta
			_baden(wo, delta)


func _baden(wo: int, delta: float) -> void:
	var o := welt(ORTE[wo])
	if wer[wo] == main._my_id():
		var lp = main.local_player
		if lauf[wo] < DAUER - 0.4 and lauf[wo] > 0.3:
			lp.velocity = Vector3.ZERO
			lp.global_position = o
		if spiel():
			spiel().dreck = maxf(0.0, dreck() - delta / (DAUER * 0.7))
			spiel().spur_rest = 0
		if wo == 1 and lauf[wo] <= 0.0:  # aus der Wanne steigen
			lp.global_position = welt(Vector3(1.55, 0.2, -3.3))
			lp.remove_collision_exception_with(wanne_koerper)
	if lauf[wo] <= 0.0:
		main.play_sfx("funkeln", o, -4.0)
		main.float_text(o + Vector3(0, 2.1, 0), "Blitzsauber!", Color(0.7, 0.95, 1.0), 70)
		main.chips(o + Vector3(0, 1.2, 0), Color(0.85, 0.95, 1.0), 14)
		if wo == 1 and stufen.stufe() >= 4:
			_funkeln(main._player(wer[wo]))


## Stufe 4: nach dem Wasserfall funkelt man eine Minute lang, alle sehen es
func _funkeln(p: Node3D) -> void:
	if p == null or p.has_node("Funkeln"):
		return
	var f := partikel(Vector3.ZERO, Color(1.0, 0.92, 0.6), 10, 1.1, Vector3(0, 0.5, 0), 0.6, 0.05)
	f.name = "Funkeln"
	f.reparent(p, false)
	f.position = Vector3(0, 1.0, 0)
	f.local_coords = false
	f.emitting = true
	f.create_tween().tween_callback(f.queue_free).set_delay(60.0)


func _nah(_delta: float) -> void:
	var laeuft := lauf[0] > 0.0
	vorhang.scale.x = move_toward(vorhang.scale.x, 1.9 if laeuft else 0.35, _delta * 2.4)
	vorhang.rotation.x = sin(t() * 3.0) * (0.05 if laeuft else 0.015)
	an(wasser, laeuft and lauf[0] < DAUER - 0.5)
	an(dampf, laeuft)
	if not laeuft and lauf[1] <= 0.0:
		an(rauch, false)
	for wo in 2:
		if lauf[wo] > 0.0 and fmod(lauf[wo], 0.5) < _delta:
			main.play_sfx("platsch", welt(ORTE[wo]), -14.0, randf_range(1.4, 1.8))
	_stufen_nah(_delta)
	ente.position = WANNE + Vector3(sin(t() * 0.4) * 0.45, sin(t() * 1.8) * 0.02, cos(t() * 0.31) * 0.45)
	ente.rotation = Vector3(sin(t() * 1.7) * 0.08, t() * 0.3, cos(t() * 1.5) * 0.08)
	for i in seifen.size():
		seifen[i].visible = i < seife()
	if _ziel(5.0) == "dusche":
		var d := dreck()
		fk.karte(welt(Vector3(0.5, 2.0, -1.4)), icon, "[b]Badehaus[/b]\nDu bist: %s\nWarmes Wasser braucht 1 Stamm. Harz-Seife im Regal: [b]%d[/b]\nSauber: [b]+10 %% Lauf-Tempo[/b]" % ["[color=#2f7a1f]sauber[/color]" if d <= 0.02 else "[b][color=#7a4a1e]%d %% schmutzig[/color][/b]" % int(d * 100.0), seife()])


## Rad, Ente, Dampf und Wasserfall bewegen sich
func _stufen_nah(delta: float) -> void:
	var st := stufen.stufe()
	rauch.position.y = 7.3 if st >= 2 else 4.1  # der Schornstein ist mitgewachsen
	rad_t = maxf(0.0, rad_t - delta)
	enten_t = maxf(0.0, enten_t - delta)
	strahl_t = maxf(0.0, strahl_t - delta)
	an(schwaden, st >= 2)
	an(wolke, rad_t > 0.0)
	an(gischt, st >= 4 or lauf[1] > 0.0)
	an(blasen, enten_t > 0.0)
	an(strahl, strahl_t > 0.0)
	rad.rotation.z += delta * 5.0 * minf(1.0, rad_t)
	if st >= 3 and not riese.has_meta("show_tw") and not kette.has_meta("show_tw"):
		riese.rotation = Vector3(sin(enten_t * 16.0) * 0.12 * enten_t, 0, sin(t() * 1.3) * 0.03)
		kette.position.y = KETTE.y - 0.12 * minf(1.0, enten_t * 3.0)
	if st >= 4 and not fall.has_meta("show_tw"):
		fall.scale.x = 1.0 + sin(t() * 9.0) * 0.05
		fall.position.x = FALL.x + sin(t() * 5.3) * 0.015


## Was schaut der eigene Spieler an? "" = nichts
func _ziel(reich := 3.6) -> String:
	if node == null:
		return ""
	var st := stufen.stufe()
	var alle := [["dusche", Vector3(-1.2, 1.3, -0.6), reich, 0.8, 0], ["tafel", TAFEL, 4.0, 0.95, 0], ["wanne", Vector3(1.55, 0.7, -2.2), 3.4, 0.9, 1],
		["rad", RAD, 3.6, 0.95, 2], ["kette", KETTE - Vector3(0, 0.75, 0), 3.8, 0.95, 3]].filter(func(e): return st >= int(e[4]))
	var i: int = main.interact.bester(alle.map(func(e): return [welt(e[1]), e[2], e[3]]))
	return str(alle[i][0]) if i >= 0 else ""


func target(_pos: Vector3) -> Array:
	var z := _ziel()
	if z == "" or z == "dusche" and lauf[0] > 0.0 or z == "wanne" and lauf[1] > 0.0:
		return []
	return [z]


func prompt(z: Array) -> String:
	return {"dusche": "[E] Duschen", "wanne": "[E] In die Wanne steigen", "rad": "[E] Dampf aufdrehen (1 Stamm)", "kette": "[E] An der Kette ziehen",
		"tafel": "[E] Bauplan ansehen" if stufen.hoechste() else "[E] Badehaus ausbauen"}.get(z[0], "")


func use(z: Array) -> void:
	match str(z[0]):
		"dusche":
			req_dusche.rpc_id(1, 0)
		"wanne":
			req_dusche.rpc_id(1, 1)
		"rad":
			req_dampf.rpc_id(1)
		"kette":
			req_ente.rpc_id(1)
		"tafel":
			auf()


func fuellen() -> void:
	stufen.fenster(tr("Warm geduscht bleibst du %s Minuten blitzsauber: +10 %% Lauf-Tempo.") % main.fmt(dauer(true, false) / 60.0))
	if fk.kurbad.offen():   # Runde 219
		main.guistil.kachel(main.overlay_body, "sz_kurbad", Color(1.0, 0.8, 0.45), "Der Abfluss nach Bad Schnarch", "Ein Kurort für Tiere: Whirlpool, Pool, Turnstunde und Kissenschlacht.", [["Hindurch!", true, func():
			main.open_overlay("")
			fk.kurbad.rein()]])


func selbsttest() -> Array:
	var f := []
	var plus := 1.0 + 0.25 * stufen.stufe()
	if dauer(false, false) != KALT * plus or dauer(true, true) != WARM * 2.0 * plus:
		f.append("badehaus dauer")
	var ws: int = main.wood_store
	var cl: Array = main.carry_list.get(1, []).duplicate()
	main._set_carry_list(1, [])
	main.wood_store = 3
	if holz_nehmen(1, 5) != 3 or main.wood_store != 0:
		f.append("badehaus holz %d" % main.wood_store)
	var bz: Dictionary = main.buffs.get(1, {}).duplicate()
	var platz_alt: Vector3 = main._player(1).global_position
	main._player(1).global_position = node.global_position
	f.append_array(stufen.selbsttest(_stufe_test))
	main._player(1).global_position = platz_alt
	main.buffs[1] = bz
	besetzt = [0.0, 0.0]
	lauf = [0.0, 0.0]
	main._set_carry_list(1, cl)
	main.wood_store = ws
	return f


## Nach jeder Stufe: bringt sie wirklich, was im Fenster steht?
func _stufe_test(i: int) -> Array:
	var f := []
	if absf(dauer(true, false) - WARM * (1.0 + 0.25 * i)) > 0.01:
		f.append("badehaus stufe %d dauer %.0f" % [i, dauer(true, false)])
	main.buffs[1] = {}
	main.wood_store = 1
	rad_frei = 0.0
	enten_frei = 0.0
	match i:
		1:
			besetzt = [t() + 99.0, 0.0]  # Dusche besetzt, die Wanne ist noch frei
			req_dusche(0)
			var zu_ := lauf[0] <= 0.0
			req_dusche(1)
			besetzt[0] = 0.0
			req_dusche(0)  # wer schon in der Wanne sitzt, kann nicht auch noch duschen
			zu_ = zu_ and lauf[0] <= 0.0
			if not zu_ or lauf[1] <= 0.0:
				f.append("badehaus zweite wanne")
			var lp = main.local_player
			if lp:  # wer aus der Wanne steigt, steht davor und stößt wieder an sie an
				lp.add_collision_exception_with(wanne_koerper)
				lp.global_position = welt(ORTE[1])
				wer[1] = main._my_id()
				lauf[1] = 0.0
				_baden(1, 0.1)
				if lp.global_position.distance_to(welt(Vector3(1.55, 0.2, -3.3))) > 0.1 or wanne_koerper in lp.get_collision_exceptions():
					f.append("badehaus aussteigen")
			lauf = [0.0, 0.0]
			wer = [0, 0]
			main.wood_store = 1
			req_dampf()
			if main._srv_buff(1, "sauber") or main.wood_store != 1:
				f.append("badehaus dampf ohne dampfbad")
		2:
			req_dampf()
			if not main._srv_buff(1, "sauber") or main.wood_store != 0:
				f.append("badehaus dampf")
		3:
			strahl_t = 0.0
			for k in 5:
				enten_frei = 0.0
				req_ente()
			if enten_t <= 0.0 or strahl_t <= 0.0:
				f.append("badehaus ente")
	main.wood_store = 1
	return f


func posen() -> void:
	pose("badehaus", Vector3(-1.5, 0.5, -7.0), Vector3(0, 1.5, 0), 0.02)
	pose("badehaus_dusche", Vector3(-0.6, 0.5, -5.0), Vector3(-0.8, 1.4, 0), 0.0, func():
		wer = [-1, 0]
		lauf = [60.0, 0.0]
		main.prog["harzkueche"] = {"seife": 4})
	for i in 5:
		for nacht in [false, true]:
			pose("bad_%d%s" % [i, "_nacht" if nacht else ""], Vector3(-3.0, 0.8, -9.5), Vector3(0, 3.2, 0), 0.05, func():
				lauf = [0.0, 0.0]
				main.open_overlay("")
				main.day_time = 0.8 if nacht else 0.42
				main.prog["hausst"] = {"badehaus": i, "taverne": i}
				stufen.auffrischen())
	pose("bad_nah", Vector3(0.6, 0.3, -6.2), Vector3(0.4, 1.7, -1.8), 0.0, func():
		main.day_time = 0.45
		main.prog["hausst"] = {"badehaus": 4}
		stufen.auffrischen()
		wer = [0, -1]
		lauf = [0.0, 60.0])
	pose("bad_ente", Vector3(-2.0, 0.3, -9.0), Vector3(-1.0, 5.0, -1.0), 0.0, func():
		enten_t = 60.0
		rad_t = 60.0
		strahl_t = 60.0)
	pose("bad_fenster", Vector3(1.6, 0.3, -5.6), Vector3(2.0, 1.4, -1.8), 0.0, func():
		main.prog["hausst"] = {"badehaus": 1}
		main.prog["lager"] = {"st": 3}
		stufen.auffrischen()
		main.money = 1e9
		main.wood_store = 300
		main.unlocked_zone = 7
		fk.ort_auf = self
		main.open_overlay("ort7"))
