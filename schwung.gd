extends RefCounted
## Update 214: Nachschwingen für Tiere. Wer losläuft, bremst oder sich dreht, stößt zwei Federn an; Kopf, Körper und Schwanz hängen daran.

var nick := 0.0      # > 0: gerade losgelaufen (Nase hoch), < 0: gebremst (Nase runter)
var gier := 0.0      # > 0: dreht nach links
var _nick_v := 0.0
var _gier_v := 0.0
var _tempo := 0.0
var _yaw := INF


func tick(delta: float, tempo: float, yaw: float) -> void:
	delta = minf(delta, 0.04)
	tempo = minf(tempo, 9.0)
	_nick_v += (tempo - _tempo) * 0.5 - (nick * 110.0 + _nick_v * 7.0) * delta
	_tempo = tempo
	nick = clampf(nick + _nick_v * delta, -0.3, 0.3)
	if _yaw != INF:
		_gier_v += clampf(wrapf(yaw - _yaw, -PI, PI), -0.4, 0.4) * 2.6
	_yaw = yaw
	_gier_v -= (gier * 90.0 + _gier_v * 8.0) * delta
	gier = clampf(gier + _gier_v * delta, -0.5, 0.5)


## So schnell muss die Beinbewegung laufen, damit der Fuß nicht rutscht. bein = Höhe der Hüfte, weit = Ausschlag, flug = Anteil in der Luft
static func takt(tempo: float, bein: float, weit: float, flug := 1.5) -> float:
	return minf(tempo * PI / maxf(2.0 * bein * sin(weit) * flug, 0.05), 24.0)
