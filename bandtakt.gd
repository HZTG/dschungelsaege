extends RefCounted
## Update 184: "Drück im Takt" in den Einstellungen (Reiter Ton). Acht Klopfer, man drückt mit. Daraus wird, wie viel später dieser Rechner
## Ton und Taste meldet als andere (Funk-Kopfhörer!). Die Notenbahn (bandheld.gd) schiebt das Fenster zum Treffen um genau so viel.

const ABSTAND := 600.0
const KLOPFER := 8
const GRENZE := 260.0       # weiter weg war es kein Versuch


static func fuellen(main: Node, parent: Node, reihe: Node) -> void:
	main._settings_slider(reihe, "Mit der Band spielen: Töne kommen später", "band_versatz", -100, 300, 5, " ms")
	main.guistil.hinweis(parent, "Triffst du auf der Notenbahn immer knapp daneben? Mach den Takt-Test.")
	var k := Button.new()
	k.text = "Drück im Takt"
	k.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	k.custom_minimum_size = Vector2(320, 64)
	k.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	parent.add_child(k)
	var lauf := {"an": false, "k": [], "d": []}
	k.pressed.connect(func():
		if lauf.an:
			lauf.d.append(Time.get_ticks_msec())
			return
		lauf.an = true
		lauf.k = []
		lauf.d = []
		_lauf(main, k, lauf))


static func _lauf(main: Node, k: Button, lauf: Dictionary) -> void:
	k.text = "Hör zu ..."
	for i in KLOPFER + 2:
		await main.get_tree().create_timer(ABSTAND / 1000.0, true, false, true).timeout
		if not is_instance_valid(k) or not k.is_inside_tree():
			return
		main.play_sfx("holzblock", null, 0.0, 1.0 if i >= 2 else 1.4)
		if i >= 2:  # die ersten zwei sind zum Reinhören
			lauf.k.append(Time.get_ticks_msec())
			k.text = "Jetzt mitdrücken! Noch %d" % (KLOPFER + 1 - i)
	await main.get_tree().create_timer(0.4, true, false, true).timeout
	if not is_instance_valid(k) or not k.is_inside_tree():
		return
	lauf.an = false
	var m := messen(lauf.k, lauf.d)
	if m == INF:
		k.text = "Zu wenig gedrückt. Noch einmal!"
		return
	main._set_cfg("band_versatz", clampf(snappedf(m - AudioServer.get_output_latency() * 1000.0, 5.0), -100.0, 300.0))
	main._fill_overlay()
	main.notify_local("Fertig! Die Notenbahn passt jetzt zu deinen Fingern.")


## Mittlerer Abstand zwischen Klopfer und Druck in ms, INF wenn zu wenig gedrückt wurde
static func messen(klopfer: Array, druck: Array) -> float:
	var ab := []
	for t in klopfer:
		var best := INF
		for d in druck:
			if absf(d - t) < absf(best):
				best = d - t
		if absf(best) < GRENZE:
			ab.append(best)
	if ab.size() < 5:
		return INF
	ab.sort()
	return ab[ab.size() / 2]


static func selbsttest() -> Array:
	var kl := []
	var dr := []
	for i in KLOPFER:
		kl.append(i * 600)
		dr.append(i * 600 + 110 + (i % 3 - 1) * 20)
	dr[2] = 99999
	var f := []
	if absf(messen(kl, dr) - 110.0) > 15.0 or messen(kl, dr.slice(0, 3)) != INF:
		f.append("bandtakt: misst %s" % messen(kl, dr))
	return f
