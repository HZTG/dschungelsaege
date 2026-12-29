extends "res://zielmodul.gd"
## Update 213 Helfer: "Wenige, aber jeder ist besonders." Jeder der zwölf Namen hat ein eigenes Ding dabei, eine eigene Art zu laufen und eigene
## Sprüche. Gustav geht nie ohne Schirm, Ede wird von einer Ente verfolgt, Wilma hat ihre private Wolke. Zu sehen schon auf der Bank am Feuer.
## Gleichzeitig sichtbar sind höchstens SICHTBAR Helfer, die nächsten zuerst. Die anderen arbeiten unverändert weiter (Holz, Tempo und Einnahmen
## rechnet der Host in main._worker_tick, davon weiß dieses Modul nichts). Umgeschaltet wird nur, wenn gerade niemand hinsieht.

const GLB := "camp213"
const SICHTBAR := 4
const SICHTBAR_HANDY := 3
const NAH := 14.0
const REDE := Vector2(28.0, 55.0)
## Name: [Ding, Ort (Anteil an Breite/Höhe/Tiefe des Körpers), feste Größe oder 0 = passt sich an, Watscheln, Hüpfen, was man über ihn sagt, Sprüche]
const LEUTE := {
	"Gustav": ["MarSchirm", Vector3(0.62, 0.72, -0.1), 1.0, 0.6, 0.0, "geht nie ohne Schirm", ["Es regnet nicht? Noch nicht!", "Der Schirm ist nicht für mich. Er mag nur keine Sonne.", "Unter diesem Schirm ist immer Dienstag."]],
	"Hilde": ["MarKranz", Vector3(0, 0.42, 0), 0.0, 1.8, 0.0, "tanzt mehr, als sie läuft", ["Und eins und zwei und Holz!", "Der Kranz ist frisch. Von vorgestern.", "Ich hüte Schafe. Nur ohne Schafe."]],
	"Knut": ["MarKissen", Vector3(-0.72, 0.5, 0), 1.0, 1.0, 0.0, "schläft im Stehen ein", ["Ich bin wach! Ich habe nur sehr lange geblinzelt.", "Fünf Minuten noch. Oder sechs.", "Zzz ... zwei Bäume ... zzz."]],
	"Frieda": ["MarFalter", Vector3(0, 1.12, 0), 1.0, 1.0, 0.0, "hat einen Schmetterling als Chef", ["Er sagt links. Also links!", "Pssst. Er denkt nach.", "Mein Falter heißt Herr Schmidt."]],
	"Bodo": ["MarWecker", Vector3(0.66, 0.4, 0), 0.9, 1.0, 0.0, "klingelt alle paar Minuten", ["Oh! Schon so spät! Wofür eigentlich?", "Der Wecker geht richtig. Die Sonne geht falsch.", "Tick. Tack. Tuck."]],
	"Edda": ["MarBuch", Vector3(0, 0.62, -0.82), 1.0, 0.4, 0.0, "liest beim Gehen", ["Kapitel neun: Ein Baum fällt um. Spannend!", "Pst! Gerade wird es gruselig. Der Ast knackt.", "Hier steht, Bäume haben Ringe. Sind die alle verheiratet?"]],
	"Ede": ["MarEnte", Vector3(0, 0, 0), 1.0, 1.0, 0.0, "wird von einer Ente verfolgt", ["Schau nicht hin. Ist sie noch da?", "Ich habe ihr einmal Brot gegeben. Einmal!", "Sie heißt Gisela und meint es ernst."]],
	"Wilma": ["MarWolke", Vector3(0, 1.5, 0), 1.0, 1.0, 0.0, "hat ihre eigene Wolke", ["Mir geht es gut. Der Wolke nicht.", "Sie regnet nur, wenn ich singe.", "Heute ist sie weich. Gestern hat sie gedonnert."]],
	"Horst": ["MarKanne", Vector3(0.7, 0.35, -0.2), 1.0, 1.0, 0.0, "gießt alles, auch Steine", ["Der Stein ist schon gewachsen. Ein bisschen.", "Trink, kleiner Zaun, trink!", "Wasser ist auch nur nasses Holz."]],
	"Trudi": ["MarTrommel", Vector3(0, 0.36, -0.85), 0.9, 1.4, 0.0, "trommelt bei jedem Schritt", ["Bumm! Entschuldigung. Bumm!", "Ohne Trommel komme ich aus dem Takt.", "Das war Kunst. Oder ein Stein im Schuh."]],
	"Kalle": ["MarBallon", Vector3(-0.3, 0.72, 0.4), 1.0, 0.7, 1.0, "hüpft, weil der Ballon zieht", ["Hui! Fast wäre ich mitgeflogen.", "Der Ballon will nach oben. Ich will Mittag.", "Festhalten! Ich meine mich!"]],
	"Rosi": ["MarTopf", Vector3(0, 0.46, -0.85), 0.85, 0.8, 0.0, "redet mit ihrer Blume", ["Hörst du? Sie hat gerade geblüht!", "Nein, Berta, das ist kein Baum für dich.", "Berta mag dich. Sie nickt."]],
}
## Was sie an dem Tag angestellt haben, an dem niemand da war (Fenster zur Rückkehr, rueckkehr.gd)
const ALLEIN := {
	"Gustav": "%s hat den ganzen Tag das Feuer beschirmt. Es ist trocken geblieben.", "Hilde": "%s hat dem Sägewerk das Tanzen beigebracht. Es hinkt noch etwas.",
	"Knut": "%s hat bewacht, ob das Kissen weich bleibt. Es blieb weich.", "Frieda": "%s hat dreimal links herum aufgeräumt. Der Falter wollte es so.",
	"Bodo": "%s hat alle pünktlich geweckt. Auch die, die schon wach waren.", "Edda": "%s hat den Bäumen vorgelesen. Zwei sind vor Spannung umgefallen.",
	"Ede": "%s ist den ganzen Tag gelaufen. Die Ente war schneller.", "Wilma": "%s hat mit der Wolke alle Fenster geputzt.",
	"Horst": "%s hat den Zaun gegossen. Eine Latte hat jetzt ein Blatt.", "Trudi": "%s hat zum Holzstapeln getrommelt. Der Stapel steht im Takt.",
	"Kalle": "%s hat ganz oben Staub gewischt. Der Ballon hat geholfen.", "Rosi": "%s hat der Blume das Camp gezeigt. Sie mag die Säge nicht.",
}

var rede_t := 15.0
var acc := 0.0
var reihe := []                 # Nummern der Helfer, die gerade zu sehen sind


func ding(nm: String) -> Array:
	return LEUTE.get(nm, LEUTE.values()[absi(hash(nm)) % LEUTE.size()])


## Das Ding an eine Figur hängen (Helfer im Camp und Bewerber auf der Bank)
func dran(n: Node3D, nm: String) -> Node3D:
	var alt: Node3D = n.get_meta("marotte") if n.has_meta("marotte") and is_instance_valid(n.get_meta("marotte")) else null
	if alt and str(alt.get_meta("wer")) == nm:
		return alt
	if alt:
		alt.queue_free()
	var d := ding(nm)
	var kp: Array = main.berufe.koerper(n)
	if kp.is_empty():
		return null
	var bb: AABB = kp[0]
	var m := Node3D.new()
	m.set_meta("wer", nm)
	n.add_child(m)
	n.set_meta("marotte", m)
	var o: Vector3 = d[1]
	var breit := maxf(bb.size.x, 0.5)
	m.position = Vector3(o.x * breit, bb.position.y + o.y * bb.size.y, bb.get_center().z + o.z * maxf(bb.size.z * 0.5 + 0.2, 0.42))
	var teil: MeshInstance3D = fk.teil(m, GLB, d[0], Vector3.ZERO)
	teil.visibility_range_end = 45.0
	m.scale = Vector3.ONE * (float(d[2]) if float(d[2]) > 0.0 else (maxf(bb.size.x, minf(bb.size.z, bb.size.x * 1.3)) * 0.5 + 0.05) / 0.24)
	match str(d[0]):
		"MarFalter":
			teil.scale = Vector3.ONE * 1.1
			for s in 2:
				var fl: MeshInstance3D = fk.teil(teil, GLB, "MarFalterFluegel", Vector3.ZERO)
				fl.visibility_range_end = 45.0
				fl.scale.x = 1.0 if s == 0 else -1.0
		"MarKissen":
			teil.rotation.y = PI / 2
		"MarEnte":   # läuft frei hinterher
			m.top_level = true
			m.global_position = main._flat(n.global_position)
	return m


## main._workers_visual ruft das als Letztes für jeden Helfer auf
func visual(vi: int, v: Dictionary, n: Node3D, delta: float) -> void:
	var hw: Array = main.prog.get("hw", [])
	if vi >= hw.size() or headless:
		return
	if vi == 0:
		_auswahl(delta, hw.size())
	n.visible = vi in reihe
	var m := dran(n, str(hw[vi].n))
	if m == null:
		return
	if m.top_level:
		m.visible = n.visible
	if not n.visible or not fk.nah(n, 45.0):
		return
	_spiel(str(hw[vi].n), m, n, v, delta)
	if vi == reihe[0]:
		_reden(delta)


## Wer ist zu sehen? Die nächsten zuerst. Ein- und ausgeblendet wird nur, wer fern oder hinter der Kamera ist
func _auswahl(delta: float, anzahl: int) -> void:
	acc -= delta
	if acc > 0.0 and not reihe.is_empty():
		return
	acc = 0.5
	var hoechstens := SICHTBAR_HANDY if main.mobile else SICHTBAR
	var lp: Vector3 = main.local_player.global_position if main.local_player else Vector3.ZERO
	var nach := range(mini(anzahl, main.worker_vis.size()))
	nach.sort_custom(func(a, b): return _weit(a, lp) < _weit(b, lp))
	reihe = waehlen(nach, reihe, hoechstens, func(i): return _gesehen(i, lp))


func _weit(i: int, lp: Vector3) -> float:
	return (main.worker_vis[i].node as Node3D).global_position.distance_to(lp)


func _gesehen(i: int, lp: Vector3) -> bool:
	var p: Vector3 = main.worker_vis[i].node.global_position
	var cam := get_viewport().get_camera_3d()
	return _weit(i, lp) < 60.0 and (_weit(i, lp) < 3.0 or cam == null or cam.is_position_in_frustum(p + Vector3(0, 1, 0)))


## nach = alle, der nächste zuerst. Wer gerade gesehen wird, bleibt wie er ist, solange die Zahl passt
static func waehlen(nach: Array, alt: Array, hoechstens: int, gesehen: Callable) -> Array:
	var neu := []
	if alt.is_empty():
		return nach.slice(0, hoechstens)
	for i in nach:
		if i in alt and gesehen.call(i) and neu.size() < hoechstens:
			neu.append(i)
	for i in nach:
		if neu.size() < hoechstens and not i in neu and (i in alt or not gesehen.call(i)):
			neu.append(i)
	neu.sort_custom(func(a, b): return nach.find(a) < nach.find(b))
	return neu


func _spiel(nm: String, m: Node3D, n: Node3D, v: Dictionary, delta: float) -> void:
	var d := ding(nm)
	var t := Time.get_ticks_msec() * 0.001 + absi(hash(nm)) % 60
	var lauf := clampf(float(v.get("tempo", 0.0)) * 0.6, 0.0, 1.0)
	n.rotation.z *= float(d[3])
	if float(d[4]) > 0.0:
		n.position.y += absf(sin(v.t * 0.5)) * 0.32 * lauf
	var teil: Node3D = m.get_child(0)
	match str(d[0]):
		"MarSchirm":
			teil.rotation = Vector3(0.12 * sin(t * 1.3), t * 0.8, 0.08 * sin(t))
		"MarKranz":
			teil.rotation.y = t * 1.4
			teil.rotation.x = sin(t * 5.0) * 0.12 * (0.3 + lauf)
			n.rotation.y += sin(t * 2.6) * 0.03 * lauf
		"MarKissen":
			var schlaeft := lauf < 0.05 and int(v.state) != 4 and fmod(t, 9.0) < 6.0
			n.rotation.z = lerpf(n.rotation.z, 0.22 + sin(t * 1.4) * 0.03, 0.9) if schlaeft else n.rotation.z
		"MarFalter":
			teil.position = Vector3(cos(t * 1.7) * 0.5, sin(t * 3.1) * 0.12, sin(t * 1.7) * 0.5)
			teil.rotation.y = -t * 1.7 + PI
			for s in 2:
				(teil.get_child(s) as Node3D).rotation.z = (0.2 + absf(sin(t * 14.0)) * 1.0) * (1.0 if s == 0 else -1.0)
		"MarWecker":
			var klingelt := fmod(t, 24.0) < 1.6
			teil.rotation.z = sin(t * 60.0) * 0.25 * float(klingelt)
			n.position.y += absf(sin(t * 12.0)) * 0.12 * float(klingelt)
			if klingelt and not m.has_meta("kling") and fk.nah(n, 12.0):
				main.play_sfx("glocke", n.global_position, -16.0, 1.9)
			if klingelt:
				m.set_meta("kling", true)
			elif m.has_meta("kling"):
				m.remove_meta("kling")
		"MarBuch":
			teil.rotation.x = 0.7 + sin(t * 0.8) * 0.06
		"MarEnte":
			var z: Vector3 = main._flat(n.global_position) + n.global_basis.z.normalized() * 1.05
			var weg: Vector3 = z - m.global_position
			weg.y = 0.0
			if weg.length() > 9.0:
				m.global_position = z
			elif weg.length() > 0.08:
				m.global_position += weg * minf(1.0, delta * 3.2)
				m.rotation.y = lerp_angle(m.rotation.y, atan2(-weg.x, -weg.z), minf(1.0, delta * 8.0))
			teil.rotation.z = sin(t * 13.0) * 0.16 * clampf(weg.length() * 3.0, 0.0, 1.0)
			teil.position.y = absf(sin(t * 13.0)) * 0.05 * clampf(weg.length() * 3.0, 0.0, 1.0)
		"MarWolke":
			teil.position = Vector3(sin(t * 0.7) * 0.12, sin(t * 1.1) * 0.07, 0.1 * lauf)
			teil.scale = Vector3.ONE * (1.0 + 0.05 * sin(t * 2.0))
		"MarKanne":
			teil.rotation.x = -0.75 * smoothstep(0.6, 0.9, sin(t * 0.9)) * (1.0 - lauf)
			if teil.rotation.x < -0.6 and randf() < delta * 5.0 and fk.nah(n, 14.0):
				main.chips(teil.global_transform * Vector3(0, 0.25, -0.35), Color(0.45, 0.72, 0.95), 2)
		"MarTrommel":
			var schlag := absf(sin(v.t)) if lauf > 0.05 else absf(sin(t * 3.0)) * 0.4
			teil.scale = Vector3(1.0 + 0.08 * schlag, 1.0 - 0.14 * schlag, 1.0 + 0.08 * schlag)
		"MarBallon":
			teil.rotation = Vector3(0.55 * lauf + sin(t * 0.9) * 0.08, 0, sin(t * 1.2) * 0.12)
		"MarTopf":
			teil.rotation = Vector3(sin(t * 1.6) * 0.1, sin(t * 0.5) * 0.6, sin(t * 2.1) * 0.08)


## Ab und zu sagt der nächste Helfer etwas (eine Blase für alle: gerede.gd)
func _reden(delta: float) -> void:
	rede_t -= delta
	if rede_t > 0.0 or fk.gerede.rest > 0.0 or fk.antwort.offen() or main.overlay_kind != "":
		return
	rede_t = 3.0
	var i: int = reihe[0]
	var n: Node3D = main.worker_vis[i].node
	if not fk.nah(n, 6.0) or main.hmarkt.traeger.has(i):
		return
	rede_t = randf_range(REDE.x, REDE.y)
	var kp: Array = main.berufe.koerper(n)
	var hoch: float = 1.5 + (kp[0] as AABB).size.y
	if randf() < 0.4:   # Runde 219: er will etwas von dir wissen
		fk.antwort.ansprechen(n, str(main.prog.hw[i].n), hoch)
		return
	fk.gerede.sagt(n, tr((ding(str(main.prog.hw[i].n))[6] as Array).pick_random()), 4.5, hoch)


func ueber(nm: String) -> String:
	return tr(ding(nm)[5])


func offen() -> bool:
	return not (main.prog.get("hw", []) as Array).is_empty()


func selbsttest() -> Array:
	var f := []
	for nm in main.HELFER_NAMEN:
		if not LEUTE.has(nm) or not ALLEIN.has(nm):
			f.append("marotten: %s ist gewöhnlich" % nm)
	var dinge := LEUTE.values().map(func(d): return d[0])
	if dinge.any(func(d): return dinge.count(d) > 1):
		f.append("marotten doppelt")
	for nm in LEUTE:
		if main.glb_mesh("res://models/camp213.glb", LEUTE[nm][0]) == null:
			f.append("marotten ohne Modell " + nm)
	# nie mehr als erlaubt, und wer angeschaut wird, verschwindet nicht
	var gesehen := func(i): return i == 5
	var r := waehlen([0, 1, 2, 3, 4, 5], [5, 1, 2, 3], 4, gesehen)
	if r.size() != 4 or not 5 in r or not 0 in r:
		f.append("marotten auswahl %s" % [r])
	r = waehlen([0, 1, 2], [], 4, gesehen)
	if r != [0, 1, 2]:
		f.append("marotten kleine Crew %s" % [r])
	var n: Node3D = main._make_helper(3)
	main.add_child(n)
	var m := dran(n, "Gustav")
	if m == null or dran(n, "Gustav") != m or dran(n, "Ede") == m:
		f.append("marotten tauschen")
	n.queue_free()
	return f


func posen() -> void:
	for g in 2:
		main.shot_posen.append(["marotten_%d" % g, func():
			main.day_time = 0.45
			var p: Vector3 = main.lplan.MITTE + Vector3(0, 0, 30)
			for x in get_tree().get_nodes_in_group("marotten_probe"):
				x.queue_free()
			for i in 6:
				var nm: String = LEUTE.keys()[g * 6 + i]
				var n: Node3D = main._make_helper([0, 1, 2, 4, 5, 0][i])
				n.add_to_group("marotten_probe")
				main.add_child(n)
				n.position = p + Vector3((i - 2.5) * 1.5, 0, 1.2 * (i % 2))
				var m := dran(n, nm)
				if nm == "Ede":
					m.global_position = n.position + Vector3(0.7, 0, -0.5)
				_spiel(nm, m, n, {"t": 1.0, "tempo": 0.0, "state": 0}, 0.1)
			main._pose(p + Vector3(0, 0.1, -1.4), p + Vector3(0, 1.0, 0), -0.02)
			await get_tree().create_timer(0.8).timeout])
