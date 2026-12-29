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
		if str(m.get_meta("wo")) in (nur if not nur.is_empty() else fk.WALD214):
			var g: Array = m.selbsttest()
			print("WALDTEST %s %s" % [m.get_meta("wo"), g])
			f.append_array(g)
	if "verrueckt" in nur:
		f.append_array(main.beute.verrueckt.selbsttest())
	print("WALDTEST %s" % ["OK" if f.is_empty() else "FAIL %s" % str(f)])
	get_tree().quit(0 if f.is_empty() else 1)
