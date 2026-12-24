extends "res://ort7.gd"
## Badehaus (ab Zone 2): Beim Fällen wird man schmutzig (Späne, Erde, Harz: Flecken an Hose und Hemd, alle sehen es).
## [E] an der Dusche: Vorhang zu, der Kessel heizt mit 1 Stamm, es dampft, der Dreck läuft ab.
## Danach "Blitzsauber": +10 % Lauf-Tempo (kalt 3 Minuten, warm 6, mit Harz-Seife aus der Harz-Küche doppelt so lang).
## Der Dreck selbst liegt weiter in spiel6.gd (dreck, set_dreck), hier kommt nur das Fällen dazu.

const Rauch := preload("res://rauch.gd")
const DUSCHE := Vector3(-1.2, 0.2, 0.35)
const BRAUSE := Vector3(-1.2, 1.95, 0.27)
const WANNE := Vector3(1.3, 0.92, 0.2)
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
var dusch_t := 0.0           # läuft gerade (alle Rechner)
var wer := 0
var besetzt := 0.0           # Host
var baeume := -1             # eigene Bäume beim letzten Blick


func _init() -> void:
	ab = 2
	titel = "Badehaus"
	neu_text = "Vom Fällen schmutzig? Duschen macht dich flinker."
	icon = "st_teich"
	PLATZ = AABB(Vector3(-2.9, 0.1, -2.6), Vector3(5.8, 4.0, 4.8))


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


func spiel() -> Node:
	return main.welt6.spiel if main.welt6 else null


func dreck() -> float:
	return float(spiel().dreck) if spiel() else 0.0


func seife() -> int:
	return int(main.prog.get("harzkueche", {}).get("seife", 0))


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_dusche() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	if not da(s):
		return
	if t() < besetzt:
		main._tell(s, "Die Dusche ist gerade besetzt.")
		return
	besetzt = t() + DAUER + 0.5
	var warm := holz_nehmen(s, 1) > 0
	var mit := seife() > 0
	if mit:
		main.prog.harzkueche["seife"] = seife() - 1
	var sek := dauer(warm, mit)
	main._send_team(0, "")
	dusche_fx.rpc(s, warm)
	await get_tree().create_timer(DAUER).timeout
	if main._player(s) == null:
		return
	fk.buff(s, "sauber", sek)
	main._tell(s, "Blitzsauber! +10 %% Lauf-Tempo für %d Minuten.%s%s" % [int(sek / 60.0), "" if warm else " (Kalt geduscht: im Holzlager lag kein Stamm für den Kessel.)", " Die Harz-Seife hält doppelt so lang." if mit else ""])


func dauer(warm: bool, mit_seife: bool) -> float:
	return (WARM if warm else KALT) * (2.0 if mit_seife else 1.0)


@rpc("authority", "call_local", "reliable")
func dusche_fx(peer: int, warm: bool) -> void:
	wer = peer
	dusch_t = DAUER
	if headless or node == null:
		return
	an(rauch, warm)
	dampf.amount = 34 if warm else 10
	main.play_sfx("spritz", welt(DUSCHE), -8.0, 0.9)
	if peer == main._my_id() and main.local_player:
		var lp = main.local_player
		create_tween().tween_property(lp, "global_position", welt(DUSCHE), 0.35)


# ---------------------------------------------------------------- Lokal

func _takt(delta: float) -> void:
	if headless or main.local_player == null:
		return
	var n := int(main.stats.get(main._pname(main._my_id()), {}).get("baeume", 0))
	if baeume >= 0 and n > baeume and spiel():  # gefällte Bäume machen schmutzig, Matsch darf darüber liegen
		spiel().dreck = maxf(dreck(), minf(MAX_ARBEIT, dreck() + JE_BAUM * mini(n - baeume, 6)))
	baeume = n
	if dusch_t <= 0.0:
		return
	dusch_t -= delta
	if wer == main._my_id():
		var lp = main.local_player
		if dusch_t < DAUER - 0.4 and dusch_t > 0.3:
			lp.velocity = Vector3.ZERO
			lp.global_position = welt(DUSCHE)
		if spiel():
			spiel().dreck = maxf(0.0, dreck() - delta / (DAUER * 0.7))
			spiel().spur_rest = 0
	if dusch_t <= 0.0:
		main.play_sfx("funkeln", welt(DUSCHE), -4.0)
		main.float_text(welt(DUSCHE) + Vector3(0, 2.1, 0), "Blitzsauber!", Color(0.7, 0.95, 1.0), 70)
		main.chips(welt(DUSCHE) + Vector3(0, 1.2, 0), Color(0.85, 0.95, 1.0), 14)


func _nah(_delta: float) -> void:
	var laeuft := dusch_t > 0.0
	vorhang.scale.x = move_toward(vorhang.scale.x, 1.9 if laeuft else 0.35, _delta * 2.4)
	vorhang.rotation.x = sin(t() * 3.0) * (0.05 if laeuft else 0.015)
	an(wasser, laeuft and dusch_t < DAUER - 0.5)
	an(dampf, laeuft)
	if not laeuft:
		an(rauch, false)
	elif fmod(dusch_t, 0.5) < _delta:
		main.play_sfx("platsch", welt(DUSCHE), -14.0, randf_range(1.4, 1.8))
	ente.position = WANNE + Vector3(sin(t() * 0.4) * 0.45, sin(t() * 1.8) * 0.02, cos(t() * 0.31) * 0.45)
	ente.rotation = Vector3(sin(t() * 1.7) * 0.08, t() * 0.3, cos(t() * 1.5) * 0.08)
	for i in seifen.size():
		seifen[i].visible = i < seife()
	if fk.schaut(welt(Vector3(-1.2, 1.3, -0.6)), 5.0, 0.8):
		var d := dreck()
		fk.karte(welt(Vector3(0.5, 2.0, -1.4)), icon, "[b]Badehaus[/b]\nDu bist: %s\nWarmes Wasser braucht 1 Stamm. Harz-Seife im Regal: [b]%d[/b]\nSauber: [b]+10 %% Lauf-Tempo[/b]" % ["[color=#2f7a1f]sauber[/color]" if d <= 0.02 else "[b][color=#7a4a1e]%d %% schmutzig[/color][/b]" % int(d * 100.0), seife()])


func target(_pos: Vector3) -> Array:
	return ["dusche"] if node and dusch_t <= 0.0 and fk.schaut(welt(Vector3(-1.2, 1.3, -0.6)), 3.6, 0.8) else []


func prompt(_t: Array) -> String:
	return "[E] Duschen"


func use(_t: Array) -> void:
	req_dusche.rpc_id(1)


func selbsttest() -> Array:
	var f := []
	if dauer(false, false) != KALT or dauer(true, true) != WARM * 2.0:
		f.append("badehaus dauer")
	var ws: int = main.wood_store
	var cl: Array = main.carry_list.get(1, []).duplicate()
	main._set_carry_list(1, [])
	main.wood_store = 3
	if holz_nehmen(1, 5) != 3 or main.wood_store != 0:
		f.append("badehaus holz %d" % main.wood_store)
	main._set_carry_list(1, cl)
	main.wood_store = ws
	return f


func posen() -> void:
	pose("badehaus", Vector3(-1.5, 0.5, -7.0), Vector3(0, 1.5, 0), 0.02)
	pose("badehaus_dusche", Vector3(-0.6, 0.5, -5.0), Vector3(-0.8, 1.4, 0), 0.0, func():
		wer = -1
		dusch_t = 60.0
		main.prog["harzkueche"] = {"seife": 4})
