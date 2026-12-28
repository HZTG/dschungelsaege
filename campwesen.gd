extends "res://zielmodul.gd"
## Update 213: gemeinsames Gerüst für alles, was aus art/camp213.py durchs Camp läuft (Nachtwächter, Huhn mit Helm, Camp-Katze ...).
## Wege hängen an der Tageszeit, darum läuft jede Figur auf jedem Rechner gleich. Weit weg ist sie unsichtbar und kostet nichts.

const GLB := "camp213"
const DATEI := "res://models/camp213.glb"
const LP := preload("res://lagerplan.gd")
const FIGUREN := preload("res://figuren.gd")
const TAG_S := 720.0

var w := {}                 # {n, k, blase, ...}: die Figur
var schritt_t := 0.0        # läuft mit den Beinen mit
var rede_t := 0.0
var rest_saetze: Array = [] # sagt er danach noch


func bereit() -> bool:
	return main != null and main.in_game and not main.prog.is_empty() and main.local_player != null and main.tutor.fertig()


func tag() -> int:
	return int(main.draussen.klima.tage())


func wesen(nm: String, hoch: float) -> void:
	var n := Node3D.new()
	n.name = nm
	n.set_meta("darf_rein", true)
	main.add_child(n)
	var k := Node3D.new()
	n.add_child(k)
	w = {"n": n, "k": k, "blase": fk.blase(n, hoch)}


## Ein Teil an seinem Gelenk
func stueck(nm: String, eltern: Node3D = null) -> MeshInstance3D:
	var mi: MeshInstance3D = fk.teil(eltern if eltern else w.k, GLB, nm, main.glb_pos(DATEI, nm))
	mi.visibility_range_end = 70.0
	return mi


## Zweibeiner aus figur_kit: Körper, Kopf, Arme, Beine
func mensch(nm: String, hoch := 2.65) -> void:
	wesen(nm, hoch)
	stueck(nm)
	w["kopf"] = stueck(nm + "Kopf")
	w["arm_l"] = stueck(nm + "ArmL")
	w["arm_r"] = stueck(nm + "ArmR")
	w["beine"] = [stueck(nm + "BeinL"), stueck(nm + "BeinR")]


## Bis r Meter an den eigenen Spieler heran sichtbar. false = nichts zu tun
func in_sicht(p: Vector3, r: float) -> bool:
	var da: bool = main._flat(main.local_player.global_position).distance_to(main._flat(p)) < r
	if not w.is_empty():
		w.n.visible = da
	return da


## Hinstellen und in Laufrichtung drehen. Kleine Sprünge der Uhr gleitet die Figur nach
func stelle(p: Vector3, dir: Vector3, delta: float) -> void:
	var n: Node3D = w.n
	var vor := n.position
	n.position = p if vor.distance_to(p) > 4.0 else vor.lerp(p, minf(1.0, delta * 8.0))
	if dir.length() > 0.01:
		n.rotation.y = lerp_angle(n.rotation.y, atan2(-dir.x, -dir.z) + (main.wende if vor.distance_to(p) > 0.004 else 0.0), minf(1.0, delta * 7.0))
	schritt_t += vor.distance_to(n.position) * (5.5 if vor.distance_to(p) < 4.0 else 0.0)


func beine(weite: float) -> void:
	FIGUREN.schritt(w.beine, schritt_t, weite)
	w.k.position.y = absf(sin(schritt_t)) * 0.04 * minf(1.0, weite * 2.0)


# ---------------------------------------------------------------- Reden

## Einer oder mehrere Sätze nacheinander, schon übersetzt
func sag(text, sek := 0.0) -> void:
	if w.is_empty():
		return
	rest_saetze = (text as Array).duplicate() if text is Array else [text]
	_naechster_satz(sek)


func _naechster_satz(sek := 0.0) -> void:
	var s: String = rest_saetze.pop_front()
	w.blase.text = s
	w.blase.visible = true
	rede_t = sek if sek > 0.0 else 2.6 + s.length() * 0.05


func redet() -> bool:
	return rede_t > 0.0


func rede_tick(delta: float) -> void:
	if rede_t <= 0.0:
		return
	rede_t -= delta
	if rede_t <= 0.0:
		if rest_saetze.is_empty():
			w.blase.visible = false
		else:
			_naechster_satz()


# ---------------------------------------------------------------- Rundweg

## weg = [[Ort, Sekunden Halt], ...] geschlossen oder offen. Gibt nach t Sekunden {p, d: Richtung, halt: Nummer oder -1, u: Sekunden im Halt} zurück
static func auf_weg(weg: Array, tempo: float, t: float) -> Dictionary:
	for i in weg.size():
		var a: Vector3 = weg[i][0]
		if t < float(weg[i][1]):
			var vor: Vector3 = a - weg[maxi(i - 1, 0)][0]
			return {"p": a, "d": vor.normalized(), "halt": i, "u": t}
		t -= float(weg[i][1])
		if i + 1 < weg.size():
			var b: Vector3 = weg[i + 1][0]
			var l := a.distance_to(b)
			if t * tempo < l:
				return {"p": a.lerp(b, t * tempo / maxf(l, 0.01)), "d": (b - a).normalized(), "halt": -1, "u": 0.0}
			t -= l / tempo
	return {"p": weg[-1][0], "d": Vector3.ZERO, "halt": weg.size() - 1, "u": t}


static func weg_lang(weg: Array) -> float:
	var l := 0.0
	for i in weg.size() - 1:
		l += (weg[i][0] as Vector3).distance_to(weg[i + 1][0])
	return l


static func halte_s(weg: Array) -> float:
	return weg.reduce(func(s, e): return s + float(e[1]), 0.0)


## Prüfen: bleibt der Weg auf den Straßen und geht durch nichts hindurch?
func weg_pruefen(weg: Array) -> Array:
	var f := []
	for i in weg.size() - 1:
		var a: Vector3 = weg[i][0]
		var b: Vector3 = weg[i + 1][0]
		for s in 9:
			var p := a.lerp(b, s / 8.0)
			var fl: String = main.lplan.flaeche(p)
			if fl != "":
				f.append("%s: Weg %d geht durch %s" % [name, i, fl])
				break
	return f
