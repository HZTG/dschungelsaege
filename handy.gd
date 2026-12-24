extends Node
## Update 71: Kurze Runden fürs Handy, freiwillig (5 Minuten, Baum-Ziel passt sich an), Serien-Bonus,
## Runden-Anzeige oben. Nur wer am Handy spielt meldet sich an, der PC merkt davon nichts.

var main: Node
var headless := false

const RUNDE_SEK := 300.0
const PAUSE_SEK := 8.0
const ZIEL_START := 10
const ZIEL_MIN := 5
const ZIEL_MAX := 40

# Host: peer -> {e Ende (Sekunden), n gefaellt, z Ziel, nr Runde, s Serie, p Pause bis}
var runden := {}
# Handy: was der Host zuletzt geschickt hat
var mein := {}
var bekommen_t := 0.0
var angemeldet := false
var hud: PanelContainer
var hud_lbl: Label
var hud_bar: ProgressBar


func _ready() -> void:
	headless = DisplayServer.get_name() == "headless"


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func _process(_delta: float) -> void:
	if main == null:
		return
	if multiplayer.multiplayer_peer and multiplayer.is_server():
		_host_tick()
	if main.mobile and main.in_game and main.cfg.runden:  # Update 151: nur noch, wer mag (Einstellungen)
		if not angemeldet and main.multiplayer.multiplayer_peer:
			angemeldet = true
			req_start.rpc_id(1)
		_hud_tick()


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_start() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	if runden.has(s):
		_senden(s)
		return
	runden[s] = {"e": _now() + RUNDE_SEK, "n": 0, "z": ZIEL_START + 2 * mini(main.unlocked_zone, 5), "nr": 1, "s": 0, "p": 0.0}
	_senden(s)
	main._tell(s, "Runde 1! Fälle %d Bäume in 5 Minuten." % runden[s].z)


func _host_tick() -> void:
	var t := _now()
	var peers: Array = multiplayer.get_peers()
	for s in runden.keys():
		if s != 1 and not (s in peers):
			runden.erase(s)
			continue
		var r: Dictionary = runden[s]
		if float(r.p) > 0.0:
			if t >= float(r.p):
				_neue_runde(s)
		elif t >= float(r.e):
			_ende(s, false)


## Aus main._damage_tree: ein Baum ist gefallen
func on_fell(s: int) -> void:
	if not runden.has(s):
		return
	var r: Dictionary = runden[s]
	if float(r.p) > 0.0:
		return
	r.n = int(r.n) + 1
	if int(r.n) >= int(r.z):
		_ende(s, true)
	else:
		_senden(s)


func belohnung(r: Dictionary) -> float:
	var g: float = main.zone_value(main.unlocked_zone) * main.mill_mult()
	return 40.0 * g * (1.0 + 0.15 * mini(int(r.s), 6))


func _ende(s: int, geschafft: bool) -> void:
	var r: Dictionary = runden[s]
	var rest := float(r.e) - _now()
	if geschafft:
		r.s = int(r.s) + 1
		var g := belohnung(r)
		print("MP handy.gd:100 ", main.money)
		main.money += g
		var txt := "Runde %d geschafft! +%s Geld" % [int(r.nr), main.fmt(g)]
		if int(r.s) % 5 == 0:
			main._give(s, "juwel", 1)
			txt += " und ein Juwel (5er-Serie)"
		elif int(r.s) % 2 == 0:
			main._give(s, ["kokos", "banane", "melone"][randi() % 3], 2)
			txt += " und Früchte"
		main._tell(s, txt + "!")
		# schnell geschafft -> naechstes Mal mehr, damit es spannend bleibt
		r.z = clampi(int(r.z) + (3 if rest > 90.0 else 1), ZIEL_MIN, ZIEL_MAX)
	else:
		r.s = 0
		r.z = clampi(int(r.z) - 2, ZIEL_MIN, ZIEL_MAX)
		main._tell(s, "Zeit um! %d von %d Bäumen. Nächste Runde ist etwas leichter." % [int(r.n), int(r.z) + 2])
	r.p = _now() + PAUSE_SEK
	_senden(s, 1 if geschafft else 2)


func _neue_runde(s: int) -> void:
	var r: Dictionary = runden[s]
	r.nr = int(r.nr) + 1
	r.n = 0
	r.p = 0.0
	r.e = _now() + RUNDE_SEK
	_senden(s)
	main._tell(s, "Runde %d! Ziel: %d Bäume." % [int(r.nr), int(r.z)])


func _senden(s: int, ereignis := 0) -> void:
	var r: Dictionary = runden[s]
	var d := {"n": int(r.n), "z": int(r.z), "nr": int(r.nr), "s": int(r.s), "rest": maxf(0.0, float(r.e) - _now()),
		"pause": maxf(0.0, float(r.p) - _now()) if float(r.p) > 0.0 else 0.0, "ev": ereignis}
	if s == 1:
		stand(d)
	else:
		stand.rpc_id(s, d)


# ---------------------------------------------------------------- Handy

@rpc("authority", "call_local", "reliable")
func stand(d: Dictionary) -> void:
	mein = d
	bekommen_t = _now()
	match int(d.get("ev", 0)):
		1:
			main.play_sfx("fanfare")
			if main.local_player:
				main.confetti_at(main.local_player.global_position + Vector3(0, 2, 0))
		2:
			main.play_sfx("ping")
		_:
			if int(d.get("n", 0)) > 0:
				main.play_sfx("ping", null, -10.0, 1.0 + 0.04 * int(d.n))


func _hud_bauen() -> void:
	if main.touch == null:
		return
	hud = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.12, 0.08, 0.04, 0.78)
	sb.border_color = Color(0.85, 0.62, 0.25)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 8
	sb.content_margin_bottom = 10
	hud.add_theme_stylebox_override("panel", sb)
	hud.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	hud.offset_left = -260
	hud.offset_right = 260
	hud.offset_top = 112  # unter der Ziel-Leiste
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(v)
	hud_lbl = Label.new()
	hud_lbl.add_theme_font_size_override("font_size", 26)
	hud_lbl.add_theme_color_override("font_color", Color(1, 0.9, 0.6))
	hud_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(hud_lbl)
	hud_bar = ProgressBar.new()
	hud_bar.custom_minimum_size = Vector2(460, 16)
	hud_bar.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.5, 0.85, 0.3)
	fill.set_corner_radius_all(6)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.05, 0.04, 0.02, 0.8)
	bg.set_corner_radius_all(6)
	hud_bar.add_theme_stylebox_override("fill", fill)
	hud_bar.add_theme_stylebox_override("background", bg)
	v.add_child(hud_bar)
	main.touch.add_child(hud)


func _hud_tick() -> void:
	if hud == null:
		_hud_bauen()
		if hud == null:
			return
	hud.visible = not mein.is_empty() and main.overlay_kind == ""
	if not hud.visible:
		return
	var vergangen := _now() - bekommen_t
	var pause := float(mein.get("pause", 0.0)) - vergangen
	var z: int = maxi(1, int(mein.z))
	hud_bar.max_value = z
	hud_bar.value = mini(int(mein.n), z)
	if pause > 0.0:
		hud_lbl.text = "Pause... nächste Runde in %d s" % ceili(pause)
		return
	var rest := maxf(0.0, float(mein.rest) - vergangen)
	var serie := "  ·  Serie %d" % int(mein.s) if int(mein.s) > 1 else ""
	hud_lbl.text = "Runde %d  ·  %d/%d Bäume  ·  %d:%02d%s" % [int(mein.nr), int(mein.n), z, int(rest) / 60, int(rest) % 60, serie]
	hud_lbl.add_theme_color_override("font_color", Color(1, 0.45, 0.3) if rest < 30.0 else Color(1, 0.9, 0.6))
