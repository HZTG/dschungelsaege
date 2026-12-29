extends Node
## Update 214: nur die neuen Sachen im Wald prüfen, in zwei Minuten statt zwanzig: --host --waldtest (oder --waldtest=ringnacht,verstecke)

var main: Node


func _ready() -> void:
	get_tree().create_timer(300.0).timeout.connect(func(): get_tree().quit(1))
	while not main.in_game or main.local_player == null:
		await get_tree().process_frame
	await get_tree().create_timer(4.0).timeout
	var fk: Node = main.funktionen
	var f: Array = fk.waldplatz.selbsttest()
	var nur := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--waldtest="):
			nur = Array(a.get_slice("=", 1).split(","))
	f.append_array(main.geschichten.selbsttest_auftrag())
	for m in fk.module:
		if str(m.get_meta("wo")) in (nur if not nur.is_empty() else fk.WALD214 + fk.NEU216 + fk.WEG219):
			var g: Array = m.selbsttest()
			print("WALDTEST %s %s" % [m.get_meta("wo"), g])
			f.append_array(g)
	f.append_array(_plaetze(fk))
	if "verrueckt" in nur:
		f.append_array(main.beute.verrueckt.selbsttest())
	print("WALDTEST %s" % ["OK" if f.is_empty() else "FAIL %s" % str(f)])
	get_tree().quit(0 if f.is_empty() else 1)


## Update 216: finden in einer neuen Welt alle Orte im Wald nebeneinander einen Platz, ohne sich zu berühren?
func _plaetze(fk: Node) -> Array:
	var f := []
	var alt := [main.prog.get("fk_platz", {}).duplicate(true), main.unlocked_zone]
	main.unlocked_zone = main.MAX_ZONE
	var l: Array = fk.module.filter(func(m): return m.get("wild") and m.has_method("_finden"))
	for lauf in 6:                 # wer zuerst sucht, ist in jeder Welt anders
		main.prog["fk_platz"] = {}
		l = l.filter(func(m): return not m.has_method("_auftritt")) + l.filter(func(m): return m.has_method("_auftritt"))   # Runde 219: die warten auf die anderen
		for m in l:
			m.such_ab = 0
			if not m._finden():
				f.append("Lauf %d: kein Platz für %s in Zone %d" % [lauf, m.node.name, m.wild])
		var fp: Dictionary = main.prog.fk_platz
		for a in l:
			for b in l:
				if a != b and str(a.node.name) < str(b.node.name) and fp.has(str(a.node.name)) and fp.has(str(b.node.name)):
					var pa: Array = fp[str(a.node.name)]
					var pb: Array = fp[str(b.node.name)]
					if Vector2(pa[0] - pb[0], pa[1] - pb[1]).length() < a.radius + b.radius:
						f.append("%s und %s stehen ineinander" % [a.node.name, b.node.name])
		l.shuffle()
	print("WALDTEST Plätze: %d Orte" % l.size())
	main.prog["fk_platz"] = alt[0]
	main.unlocked_zone = alt[1]
	return f
