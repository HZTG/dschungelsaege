extends Node3D
## Runde 215: spielt ein Lied an einer Stelle in der Welt ab, ohne dass die Band es spielen muss (Goldene Schallplatte, Straßenmusik, Vogelband).
## Dieselben Klänge und derselbe Satz wie bei der Band (bandsatz.gd). Nur lokal: jeder Rechner bekommt dasselbe Lied und rechnet selbst.

const SATZ := preload("res://bandsatz.gd")
const VORLAUF := 700       # so lange hat der Hintergrund-Faden Zeit für den Satz
const TROMMEL := [["conga", 0.5, -8.0], ["bongo", 0.8, -11.0], ["bongo", 1.2, -12.0], ["bongo", 1.6, -12.0], ["slap", 1.0, -13.0], ["holzblock", 1.0, -15.0]]

signal zu_ende
signal ton_an(wer: int, note: int, dauer: int)

var main: Node
var headless := DisplayServer.get_name() == "headless"
var lied := {}
var titel := ""
var laeuft := false
var start := 0
var nur := []              # leer = alle Stimmen, sonst nur diese (SATZ.RONNY, ...)
var hoch := 0              # Halbtöne höher
var bis := 0               # nach so vielen ms ist Schluss, 0 = das ganze Lied
var db := 0.0
var _i := 0
var _s := 0
var _v: Array = []
var _faden := -1
var _neu := {}


func bauen(m: Node, stimmen := 10, weit := 4.0, hoer := 28.0) -> void:
	main = m
	if not headless:
		_v = main.juke.saiten_bauen(self, stimmen, weit, hoer).v


## ab: so viele ms läuft es schon (später dazugekommen)
func los(t: String, data: PackedInt32Array, ab := 0) -> void:
	stopp()
	if data.size() < 9:
		return
	titel = t
	laeuft = true
	start = Time.get_ticks_msec() + VORLAUF - ab
	if headless:
		_da(SATZ.satz(data))
	else:
		_faden = WorkerThreadPool.add_task(func(): _neu = SATZ.satz(data))


func _da(l: Dictionary) -> void:
	lied = l
	_i = 0


func stopp() -> void:
	if _faden >= 0:
		WorkerThreadPool.wait_for_task_completion(_faden)
		_faden = -1
	laeuft = false
	lied = {}
	for p in _v:
		main.juke.dampfe(p)


func jetzt() -> int:
	return Time.get_ticks_msec() - start


## Schläge seit dem Anfang mit Nachkomma, zum Wippen. Vor dem ersten Schlag 0
func puls() -> float:
	if not laeuft or lied.is_empty() or lied.schlag.is_empty() or jetzt() < 0:
		return 0.0
	var i: int = SATZ.schlag_nr(lied.schlag, jetzt())
	return i + clampf(float(jetzt() - lied.schlag[i * 4]) / lied.schlag[i * 4 + 1], 0.0, 1.0)


func _process(_d: float) -> void:
	if _faden >= 0 and WorkerThreadPool.is_task_completed(_faden):
		WorkerThreadPool.wait_for_task_completion(_faden)
		_faden = -1
		_da(_neu)
	if not laeuft or lied.is_empty():
		return
	var now := jetzt()
	var ev: PackedInt32Array = lied.ev
	var ende: int = mini(int(lied.ende), bis) if bis > 0 else int(lied.ende)
	while _i < ev.size() and ev[_i] <= now and ev[_i] <= ende:
		if now - ev[_i] < 250 and (nur.is_empty() or ev[_i + 1] in nur):  # nach einem Ruckler nicht alles auf einmal
			ton_an.emit(ev[_i + 1], ev[_i + 2], ev[_i + 3])
			_ton(ev[_i + 1], ev[_i + 2], ev[_i + 3], ev[_i + 4])
		_i += SATZ.FELD
	if now > ende + 600:
		stopp()
		zu_ende.emit()


func _ton(w: int, n: int, dauer: int, m: int) -> void:
	if _v.is_empty() or main.local_player == null or main.local_player.global_position.distance_to(global_position) > (_v[0] as AudioStreamPlayer3D).max_distance:
		return
	var l: float = main.bandspiel.anschlag(m) + db
	match w:
		SATZ.FRITZ:
			var solo := m & SATZ.LEAD != 0
			_klinge(main.juke.klang(SATZ.in_lage(n + hoch, 40, 88 if solo else 79) + (0 if solo else main.juke.SOFT_KEY)), l - (5.0 if solo else 11.0), dauer + 180, 260)
		SATZ.RONNY:
			var oben := n >= 40
			_sfx("kontrabass2" if oben else "kontrabass", pow(2.0, (n - (45 if oben else 33)) / 12.0), l - 6.0, dauer + 60)
		SATZ.TIKI:
			_klinge(main.juke.klang(n + hoch + main.juke.FLOETE), l - 8.0, maxi(dauer - 25, 70), 70)
		SATZ.ROSI:
			_klinge(main.juke.klang(n + hoch + main.juke.STIMME), l - 7.0, maxi(dauer - 25, 70), 70)
		SATZ.FINE:
			_sfx("marimba", pow(2.0, (n + hoch - 72) / 12.0), l - 8.0, 1100)
		SATZ.BONGO:
			var t: Array = TROMMEL[clampi(n, 0, TROMMEL.size() - 1)]
			_sfx(t[0], t[1], l + t[2], 400)
		SATZ.QUAKI:
			_sfx("becken" if n == SATZ.BECKEN else "rassel", 1.1, l - 10.0, 300)


func _sfx(name_: String, hoehe: float, laut: float, dauer: int) -> void:
	if main.sfx.has(name_):
		_klinge([main.sfx[name_], hoehe], laut, dauer, 90)


func _klinge(k: Array, laut: float, dauer: int, aus: int) -> void:
	_s = (_s + 1) % _v.size()
	main.juke.halte(_v[_s], k[0], k[1], laut, dauer, aus)


func _exit_tree() -> void:
	stopp()
