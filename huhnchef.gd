extends "res://campwesen.gd"
## Update 213: Das Huhn mit dem Helm hält sich für den Vorarbeiter. Es stapft den ganzen Tag von Arbeitsplatz zu Arbeitsplatz, schaut allen
## auf die Finger, pfeift und schreibt auf sein Klemmbrett. [E] = Meldung machen, dann gibt es eine Note für deine Bäume von heute.
## Hackst du neben ihm oder stehst nur herum, sagt es auch dazu etwas. Nichts davon kostet oder bringt etwas.

const AB_ZONE := 2
const VON := 0.27
const BIS := 0.76
const TEMPO := 1.35
const HALT := 11.0
const SICHT := 60.0
## Runde: [Ort neben der Mitte, Halt, was es dort sagt]
const RUNDE := [
	[Vector3(1.4, 0, 10.6), HALT, ["Wer hat das Feuer erlaubt? Ach so, ich.", "Sitzen ist auch Arbeit. Aber nur meine."]],
	[Vector3(1.6, 0, 9.6), 0.0, []], [Vector3(7.7, 0, 6.7), 0.0, []], [Vector3(11.8, 0, 6.0), 0.0, []], [Vector3(13.4, 0, 1.5), 0.0, []],
	[Vector3(19.9, 0, 1.2), HALT, ["Schmiede! Das Eisen ist krumm. Oder schief. Beides!", "Mehr Funken! Ich will Funken sehen!"]],
	[Vector3(42.4, 0, 1.2), HALT, ["Ich habe die Stämme gezählt. Es sind viele. Gut gemacht, ich.", "Wer stapelt so? Das ist ja ... eigentlich ganz ordentlich."]],
	[Vector3(73.0, 0, 1.2), 0.0, []], [Vector3(72.6, 0, 15.0), 0.0, []], [Vector3(67.4, 0, 29.4), 0.0, []],
	[Vector3(39.0, 0, 28.6), HALT, ["Werkstatt! Hämmert im Takt! Gack, gack, gack!", "Die Säge ist spitz. Wer hat das erlaubt?"]],
	[Vector3(17.0, 0, 28.6), HALT, ["Sägemühle! Schneller sägen, aber leiser!", "Bretter sind Bäume mit Benehmen. Schreibt das auf."]],
	[Vector3(1.2, 0, 30.0), 0.0, []],
	[Vector3(2.0, 0, 43.0), HALT, ["Helfer! Aufstellen! Der Größe nach! Nach meiner Größe!", "Alle arbeiten. Verdächtig."]],
	[Vector3(0.4, 0, 30.0), 0.0, []],
]
const HACKT := ["Halt! Der Winkel! Achte auf den Winkel!", "Weiter so. Das war fast wie ein Schnabel.", "Der Baum hat zurückgeschaut. Das gibt einen Punkt Abzug.", "Schlag Nummer eins war besser. Oder Nummer zwei."]
const STEHT := ["Pause ist erst, wenn ich gähne.", "Du stehst sehr gut. Aber du stehst.", "Ich zähle bis drei. Eins. Zwei. Weiter kann ich nicht."]
const NOTEN := [[0, "Null Bäume heute. Note: Ei. Ohne Schale."], [1, "%d Bäume heute. Note: vier. Für den Anfang gibt es einen halben Gack."], [10, "%d Bäume heute. Note: drei. Ich habe schon Schlimmeres gesehen, nämlich gestern."],
	[30, "%d Bäume heute. Note: zwei. Fast so fleißig wie ein Huhn."], [80, "%d Bäume heute. Note: eins mit Feder! Das sage ich nie. Nur jetzt."]]

var weg: Array = []
var runde_s := 1.0
var war_halt := -1
var acc := 0.0
var steht_s := 0.0
var baeume_vor := -1            # mein Stand beim letzten Nachsehen
var tag_start := {}             # {tag, n: meine Bäume am Morgen}
var schau := Vector3.INF
var schau_t := 0.0


func bauen() -> void:
	for r in RUNDE:
		weg.append([LP.MITTE + r[0], r[1]])
	weg.append([weg[0][0], 0.0])
	runde_s = weg_lang(weg) / TEMPO + halte_s(weg)


func offen() -> bool:
	return int(main.unlocked_zone) >= AB_ZONE


func da() -> bool:
	return offen() and main.day_time > VON and main.day_time < BIS


func lage() -> Dictionary:
	return auf_weg(weg, TEMPO, fposmod((main.day_time - VON) * TAG_S, runde_s))


func _meine() -> int:
	return int(main.stats.get(main.funktionen.ich(), {}).get("baeume", 0))


func _bauen() -> void:
	wesen("HuhnMitHelm", 1.5)
	stueck("ChefHuhn")
	w["kopf"] = fk.teil(w.k, GLB, "ChefHuhnKopf", Vector3(0, 0.66, -0.17))
	w["fl"] = fk.teil(w.k, GLB, "ChefFluegelL", Vector3(-0.24, 0.52, 0))
	w["fr"] = fk.teil(w.k, GLB, "ChefFluegelR", Vector3(0.24, 0.52, 0))
	w["beine"] = [fk.teil(w.k, GLB, "ChefBeinL", Vector3(-0.1, 0.22, 0)), fk.teil(w.k, GLB, "ChefBeinR", Vector3(0.1, 0.22, 0))]
	for t in w.k.get_children():
		t.visibility_range_end = 60.0
	w.n.scale = Vector3.ONE * 1.25


func _process(delta: float) -> void:
	if not bereit():
		return
	if int(tag_start.get("tag", -1)) != tag():
		tag_start = {"tag": tag(), "n": _meine()}
	if headless:
		return
	if not da():
		if not w.is_empty():
			w.n.visible = false
		return
	var l := lage()
	if not in_sicht(l.p, SICHT):
		return
	if w.is_empty():
		_bauen()
	_kucken(delta, l)
	var dir: Vector3 = l.d
	if schau_t > 0.0 and schau != Vector3.INF:
		dir = main._flat(schau) - main._flat(w.n.position)
	elif l.halt >= 0:
		dir = _hin(l.halt)
	stelle(l.p, dir, delta)
	beine(0.7 if l.halt < 0 else 0.0)
	var t := Time.get_ticks_msec() * 0.001
	var kopf: Node3D = w.kopf
	w.n.scale = Vector3.ONE * 1.25 * fk.verkehrt.gr   # Runde 219: am Verkehrten Tag haushoch
	# Hühner nicken beim Gehen: der Kopf schnellt vor und bleibt dann stehen, bis der Körper nachkommt
	var u := fposmod(schritt_t / PI, 1.0)
	kopf.position.z = -0.17 - ((smoothstep(0.0, 0.22, u) - u) * 0.11 if l.halt < 0 else 0.0)
	kopf.rotation.x = 0.0 if l.halt < 0 else maxf(0.0, sin(t * 5.0)) * 0.25 * float(int(t * 0.5) % 2 == 0)   # hakt auf dem Brett ab
	# steht es, schaut es ruckartig umher, wie Hühner eben schauen
	var blick := (absi(int(t / 0.9) * 7919) % 7 - 3) * 0.2 * float(l.halt >= 0)
	kopf.rotation.y = lerpf(kopf.rotation.y, blick, minf(1.0, delta * 18.0))
	kopf.rotation.z = lerpf(kopf.rotation.z, 0.25 * signf(blick) * float(absf(blick) > 0.5), minf(1.0, delta * 14.0))
	w.k.rotation.z = sin(schritt_t) * 0.08 * float(l.halt < 0)
	w.fr.rotation.z = 0.75 + sin(t * 9.0) * 0.12 * float(redet()) if l.halt >= 0 else 0.1
	w.fl.rotation.z = -1.2 - sin(t * 11.0) * 0.4 if redet() else -0.05
	rede_tick(delta)


## Beim Halt schaut es zum Arbeitsplatz, also weg von der Mitte der Straße
func _hin(i: int) -> Vector3:
	var p: Vector3 = weg[i][0]
	var best := Vector3.ZERO
	var bd := INF
	for k in ["schmiede", "truhe", "muehle", "werkbank", "HelferWerkplatz"]:
		var d: Vector3 = LP.ort(k) - p
		if d.length() < bd:
			bd = d.length()
			best = d
	return LP.MITTE - p if i == 0 else best


## Zweimal pro Sekunde: Was macht der Spieler neben mir?
func _kucken(delta: float, l: Dictionary) -> void:
	schau_t -= delta
	acc += delta
	if acc < 0.5:
		return
	acc = 0.0
	if int(l.halt) != war_halt:
		war_halt = l.halt
		if war_halt >= 0:
			main.play_sfx("huhn", w.n.position, -10.0, 1.7)
			if not redet():
				sag(tr((RUNDE[war_halt][2] as Array).pick_random()))
	var lp = main.local_player
	var nah: bool = lp.global_position.distance_to(w.n.global_position) < 7.0
	var jetzt := _meine()
	if nah and not redet() and main.overlay_kind == "":
		steht_s = steht_s + 0.5 if Vector2(lp.velocity.x, lp.velocity.z).length() < 0.3 else 0.0
		if baeume_vor >= 0 and jetzt > baeume_vor:
			_anschauen(lp)
			sag(tr(HACKT.pick_random()))
		elif steht_s > 14.0:
			steht_s = -25.0
			_anschauen(lp)
			sag(tr(STEHT.pick_random()))
	baeume_vor = jetzt


func _anschauen(wer: Node3D) -> void:
	schau = wer.global_position
	schau_t = 5.0


func note(n: int) -> String:
	var s: String = NOTEN[0][1]
	for x in NOTEN:
		if n >= int(x[0]):
			s = x[1]
	return tr(s) % n if "%d" in s else tr(s)


func target(_pos: Vector3) -> Array:
	if w.is_empty() or not w.n.visible or redet() or fk.verkehrt.riesig() or not fk.nah(w.n, 3.6):
		return []
	return ["huhn"] if fk.schaut(w.n.global_position + Vector3(0, 0.7, 0), 3.4, 0.9) else []


func prompt(_t: Array) -> String:
	return "[E] Dem Vorarbeiter Meldung machen"


func use(_t: Array) -> void:
	_anschauen(main.local_player)
	main.play_sfx("huhn", w.n.position, -8.0, 1.5)
	sag([tr("Name? Schuhgröße? Egal."), note(_meine() - int(tag_start.get("n", 0)))])


func selbsttest() -> Array:
	var f := weg_pruefen(weg)
	if note(0) == note(3) or not "40" in note(40) or "%" in note(100):
		f.append("huhnchef noten")
	var a: Dictionary = auf_weg(weg, TEMPO, 3.0)
	var b: Dictionary = auf_weg(weg, TEMPO, runde_s - 0.01)
	if a.halt != 0 or (b.p as Vector3).distance_to(weg[0][0]) > 0.2:
		f.append("huhnchef runde %s" % [b])
	for i in range(1, RUNDE.size()):
		if float(RUNDE[i][1]) > 0.0 and (RUNDE[i][2] as Array).is_empty():
			f.append("huhnchef halt %d stumm" % i)
	return f


func posen() -> void:
	for i in [[5, "schmiede"], [11, "muehle"]]:
		main.shot_posen.append(["huhnchef_" + i[1], func():
			main.unlocked_zone = maxi(int(main.unlocked_zone), AB_ZONE)
			var t := 0.0
			while auf_weg(weg, TEMPO, t).halt != i[0]:
				t += 0.5
			main.day_time = VON + (t + 2.0) / TAG_S
			main._pose(weg[i[0]][0] + Vector3(2.6, 0.1, -1.6 if i[0] == 5 else -2.6), weg[i[0]][0] + Vector3(0, 0.6, 0), -0.05)
			await get_tree().create_timer(1.2).timeout])
