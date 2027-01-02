extends RefCounted
## Update 224: Zeichen, die Fredoka nicht hat (★ ✓ → ...), kommen aus einer Schrift des Geräts. Godot sucht diese Schrift sonst bei jedem
## Text neu, das kostete je Zeile so viel wie fünfzig normale Zeilen: Fenster mit vielen Sternen hielten das Bild an. Hier wird sie einmal gesucht.

const ALLE := "→✓★◀▶○☆▼♪●✕▸◆▲♫✉►♥⌫"
static var gefunden := {}      # Schriftstärke -> [FontFile...]


static func _suchen(f: FontFile) -> Array:
	var aus := []
	for z in ALLE:
		if f.has_char(z.unicode_at(0)) or aus.any(func(x): return x.has_char(z.unicode_at(0))):
			continue
		for pfad in OS.get_system_font_path_for_text(f.get_font_name(), z, TranslationServer.get_locale(), "", f.get_font_weight(), f.get_font_stretch()):
			var x := FontFile.new()
			if x.load_dynamic_font(pfad) == OK and x.has_char(z.unicode_at(0)):
				aus.append(x)
				break
	return aus


## Eigene Kopien je Schrift: jede wird für ihr Fenster anders scharf gemalt. Findet sich nichts, sucht Godot wie früher selbst
static func an(f: FontFile) -> FontFile:
	if not gefunden.has(f.get_font_weight()):
		gefunden[f.get_font_weight()] = _suchen(f)
	var neu: Array[Font] = []
	for x: FontFile in gefunden[f.get_font_weight()]:
		neu.append(x.duplicate())
	f.fallbacks = neu
	return f


static func scharf(f: Font, fein: float) -> void:
	if f is FontFile and f.oversampling != fein:
		f.oversampling = fein
		for x in f.fallbacks:
			x.oversampling = fein


static func selbsttest() -> Array:
	var f: FontFile = an(load("res://fonts/Fredoka-Medium.ttf").duplicate())
	scharf(f, 2.0)
	if OS.get_system_font_path_for_text("Fredoka", "★").is_empty():
		return []  # dieses Gerät hat keine
	return [] if f.fallbacks.any(func(x): return x.has_char("★".unicode_at(0)) and x.oversampling == 2.0) else ["zeichen: keine Schrift für den Stern"]
