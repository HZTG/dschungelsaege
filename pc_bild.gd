extends RefCounted
## Kontrollbilder für den PC (--shot --pcbild): dieselben Blicke auf vielen Bildschirm-Formen. --pcgr=3840x2160,5120x1440 nur diese,
## --pcwas=camp,karte nur diese Blicke, --pcrand=60 wie mit Kamera-Loch links (mit --mobile). Dateien: snap_pc_<Breite>x<Höhe>_<Blick>.png

const GROESSEN := ["1280x720", "1920x1080", "2560x1440", "3840x2160", "1920x1200", "2560x1080", "3440x1440", "5120x1440"]


static func posen(m: Node, args: PackedStringArray) -> void:
	var groessen := Array(GROESSEN)
	var was := []
	var rand := 0.0
	for a in args:
		if a.begins_with("--pcgr="):
			groessen = Array(a.get_slice("=", 1).split(","))
		elif a.begins_with("--pcwas="):
			was = Array(a.get_slice("=", 1).split(","))
		elif a.begins_with("--pcrand="):
			rand = float(a.get_slice("=", 1))
	var auf := func(kind: String, vorher := Callable()) -> Callable:
		return func():
			if vorher.is_valid():
				vorher.call()
			await preload("res://fensterbild.gd")._vor(m, kind)
	var wald := func():
		var b: Array = m.zonen.bild_pose(5, "weg")
		m._pose(b[0] + Vector3(0, 0.1, 0), b[1], 0.0)
	var blicke := {
		"camp": func(): m._pose(m.SPAWN + Vector3(0, 1, 0), m.CENTER, -0.05),
		"wald": wald,
		"ultra": func():
			wald.call()
			m.cfg.quality = 3
			m._apply_settings(),
		"ich": func():
			wald.call()
			m.local_player.toggle_view(),
		"grafik": auf.call("einstellungen", func(): m.einst_tab = 0),
		"maus": auf.call("einstellungen", func(): m.einst_tab = 2),
		"tasten": auf.call("einstellungen", func(): m.einst_tab = 5),
		"rucksack": auf.call("inventar", func(): m.inv_tab = 0),
		"schmiede": auf.call("schmiede"),
		"team": auf.call("team"),
		"karte": auf.call("weltkarte")}
	for g: String in groessen:
		var v := Vector2i(int(g.get_slice("x", 0)), int(g.get_slice("x", 1)))
		for b: String in blicke:
			if not was.is_empty() and not b in was:
				continue
			m.shot_posen.append(["pc_%s_%s" % [g, b], func():
				m.get_window().size = v
				m.day_time = 0.45
				m.world_event = ""
				if m.local_player.first_person:
					m.local_player.toggle_view()
				m.open_overlay("")
				m.unlocked_zone = 8
				if m.cfg.quality != 2:
					m.cfg.quality = 2
					m._apply_settings()
				await m.get_tree().create_timer(0.3).timeout
				if rand > 0.0:
					m.rand_setzen(Vector2(rand, 0), Vector2(0, 0))
				await (blicke[b] as Callable).call()
				await m.get_tree().create_timer(1.5).timeout])
