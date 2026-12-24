extends "res://waldding.gd"
## Update 168 "Jahresringe lesen": auf etwa jedem zwanzigsten größeren Stumpf (Adrian 23.12.: "zu viele") sieht man in den Ringen, was der Baum erlebt hat (shaders/rinde.gdshader).
## [E] zeigt die Scheibe groß, mit einem Satz je Zeichen. Was ein Baum erlebt hat, hängt nur von seiner Nummer ab: alle sehen dasselbe.
## Stand: prog.wn.ringe {"k": {Zeichen: 1}}. Jede neue Geschichte bringt einmal eine kleine Belohnung.

const SELTEN := 20           # nur jeder so vielte Stumpf hat eine Geschichte
const LOHN := 3.0
const LOHN_ALLE := 25.0
## Zeichen: [Name, Satz, wie weit außen (0 bis 1)]. Nummer = Zeichen im Shader
const KUNDE := [[], ["Trockener Sommer", "Vor %d Jahren kam ein trockener Sommer. Die Ringe sind ganz schmal."],
	["Blitz", "Vor %d Jahren hat ein Blitz eingeschlagen. Der Baum hat es einfach weggesteckt."],
	["Affe", "Vor %d Jahren hat sich ein Affe hier festgehalten. Man sieht noch seine Hand."],
	["Strenger Winter", "Vor %d Jahren war der Winter bitterkalt. Der Ring ist fast schwarz."],
	["Hochwasser", "Vor %d Jahren stand der Baum bis zum Bauch im Wasser. Der Ring ist blau geworden."],
	["Specht", "Vor %d Jahren hat ein Specht angeklopft. Sehr oft."],
	["Verliebte", "Vor %d Jahren hat jemand ein Herz in die Rinde geritzt. Der Baum ist darüber gewachsen."],
	["Bestes Jahr", "Vor %d Jahren hatte der Baum sein bestes Jahr. So ein breiter Ring ist selten."],
	["Opas Axt", "Vor %d Jahren hat Opa hier einmal zugehauen. Dann war Mittagspause."]]
const NAH := 3.4

var stumpf := -1             # der nächste lesbare Stumpf
var offen := -1
var war := false


## [erstes Zeichen, zweites Zeichen] oder []
static func geschichte(i: int, groesse: int) -> Array:
	var h := absi((i * 2654435 + 97) % 1000003)
	if groesse < 1 or h % SELTEN != 0:
		return []
	var a := 1 + (h / SELTEN) % 9
	var b := 1 + (h / (SELTEN * 9)) % 9
	return [a, b if b != a else (a % 9) + 1]


## main.tree_teile: Zusatz für die Schnittfläche
func zeichen(i: int) -> Array:
	return geschichte(i, main.t_size[i]) if da() and main.t_zone[i] >= 1 and main.t_zone[i] <= main.MAX_ZONE else []


func alter(i: int) -> int:
	return 28 + main.t_zone[i] * 9 + main.t_size[i] * 14 + absi(i * 7919) % 17


func wann(i: int, nr: int) -> int:
	return int(alter(i) * (0.62 if nr == 0 else 0.3))


func takt(an: bool) -> void:
	if an and not war:
		war = true
		if not headless:  # schon gebaute Stümpfe bekommen ihre Zeichen
			for key in main.chunk_vis:
				for i in main.chunk_trees[key]:
					if main.t_state[i] == 1:
						main._tree_xf(i, main.chunk_vis[key])
	stumpf = -1
	if not an:
		return
	var p := ich()
	var k0 := Vector2i(floori(p.x / main.CHUNK), floori(p.z / main.CHUNK))
	var best := NAH + 1.0
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			for i in main.chunk_trees.get(k0 + Vector2i(dx, dz), []):
				if main.t_state[i] != 1:
					continue
				var weit: float = main.t_pos[i].distance_to(Vector2(p.x, p.z)) - main.tree_r(i)
				if weit < best and not zeichen(i).is_empty():
					best = weit
					stumpf = i


func _oben(i: int) -> Vector3:
	return main.tree_pos(i) + Vector3(0, minf(0.9, main.tree_h(i) * 0.12), 0)


func target() -> Array:
	return [stumpf] if stumpf >= 0 and main.t_state[stumpf] == 1 and n.d.schaut(_oben(stumpf), NAH + main.tree_r(stumpf), 0.8) else []


func prompt(_t: Array) -> String:
	return "[E] Jahresringe lesen"


func use(t: Array) -> void:
	offen = t[0]
	ton("klack", _oben(offen), -8.0, 1.5)
	main.open_overlay("wn_ringe")
	will("lesen", offen)


func bitte(s: int, _was: String, i: int) -> void:
	if i < 0 or i >= main.t_state.size() or main.t_state[i] != 1 or not bei(s, main.tree_pos(i), main.tree_r(i) + 6.0):
		return
	if not fach().has("k"):
		fach()["k"] = {}
	var k: Dictionary = fach().k
	var neu := zeichen(i).filter(func(z): return not k.has(str(z)))
	if neu.is_empty():
		return
	for z in neu:
		k[str(z)] = 1
	var geld: float = n.lohn(LOHN * neu.size())
	main._tell(s, "Neu im Holz gelesen: %d von %d Geschichten. +%s Geld" % [k.size(), KUNDE.size() - 1, main.fmt(geld)])
	if k.size() == KUNDE.size() - 1:
		main.notify.rpc("%s kennt jetzt alle Geschichten der Bäume. +%s Geld" % [main._pname(s), main.fmt(n.lohn(LOHN_ALLE))])
	n.melden()


# ---------------------------------------------------------------- Fenster: die Scheibe groß

func fenster(ob: Node) -> void:
	main.overlay_title.text = "JAHRESRINGE"
	if offen < 0:
		return
	var gs: Node = main.guistil
	var zei := zeichen(offen)
	var reihe := HBoxContainer.new()
	reihe.add_theme_constant_override("separation", 18)
	ob.add_child(reihe)
	var tr_ := TextureRect.new()
	tr_.texture = ImageTexture.create_from_image(scheibe(offen))
	tr_.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr_.custom_minimum_size = Vector2(380, 380)
	tr_.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	reihe.add_child(tr_)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	reihe.add_child(v)
	gs.kachel(v, "", gs.GOLD, main.tree_name(offen), "Dieser Baum ist %d Jahre alt geworden." % alter(offen), [])
	for nr in zei.size():
		var ku: Array = KUNDE[zei[nr]]
		gs.kachel(v, "", gs.GOLD, "%d. %s" % [nr + 1, tr(ku[0])], tr(ku[1]) % wann(offen, nr), [])
		var l: Label = gs._label(tr_, str(nr + 1), 30, Color(1, 0.98, 0.9), true)
		l.add_theme_constant_override("outline_size", 10)
		l.add_theme_color_override("font_outline_color", Color(0.25, 0.13, 0.05))
		var w := 0.35 if nr == 0 else -2.5  # neben dem Zeichen
		l.position = Vector2(190, 190) + Vector2(cos(w), sin(w)) * 190.0 * _radius(nr) - Vector2(9, 22)


static func _radius(nr: int) -> float:
	return 0.5 if nr == 0 else 0.74


## Die Schnittfläche als Pixelbild, gleiche Zeichen wie im Shader
func scheibe(i: int) -> Image:
	const G := 96
	var img := Image.create(G, G, false, Image.FORMAT_RGBA8)
	var zei := zeichen(i)
	var rinde: Color = main._tree_colors(i)[0]
	var ph := float(i % 100) * 0.0628
	for y in G:
		for x in G:
			var q := Vector2(x + 0.5, y + 0.5) / G * 2.0 - Vector2.ONE
			var w := q.angle()
			var r := q.length() * (1.0 + 0.04 * sin(w * 3.0 + ph) + 0.02 * sin(w * 7.0))
			if r > 0.97:
				continue
			var ring := fposmod(floorf(r * 26.0) * 0.34, 1.0)
			var c := Color(0.9, 0.7, 0.43) if ring >= 0.4 else Color(0.74, 0.5, 0.27)
			if r > 0.88:
				c = rinde.darkened(0.15 if r < 0.93 else 0.35)
			else:
				for nr in zei.size():
					var z := _farbe(zei[nr], r - _radius(nr), wrapf(w - (0.9 if nr == 0 else -2.0), -PI, PI), r, w)
					c = c.lerp(Color(z.r, z.g, z.b), z.a)
			img.set_pixel(x, y, c)
	return img


## dr = Abstand zum Ring, dw = Winkel zum Zeichen. Gleich gebaut wie ring_zeichen() im Shader.
static func _farbe(z: int, dr: float, dw: float, r: float, w: float) -> Color:
	var p := Vector2(dw * r, dr)  # flach abgewickelt um das Zeichen
	match z:
		1: return Color(0.45, 0.24, 0.1, 0.9 if absf(dr) < 0.075 and fposmod(dr * 26.0, 1.0) < 0.5 else 0.0)
		2: return Color(0.1, 0.06, 0.05, 1.0 if r > 0.18 and absf(dw * r - 0.24 * (absf(fposmod(r * 3.2, 1.0) - 0.5) - 0.25)) < 0.032 else 0.0)
		3:
			var hand := (p / Vector2(1.0, 0.9)).length() < 0.1
			for f in 4:
				hand = hand or (p - Vector2(-0.12 + f * 0.08, 0.14 - absf(f - 1.5) * 0.02)).length() < 0.04
			return Color(0.24, 0.12, 0.06, 0.95 if hand or (p - Vector2(0.15, 0.0)).length() < 0.045 else 0.0)
		4: return Color(0.16, 0.12, 0.14, 0.95 if absf(dr) < 0.03 else 0.0)
		5: return Color(0.28, 0.56, 0.78, 0.85 if absf(dr + 0.012 * sin(w * 16.0)) < 0.04 else 0.0)
		6: return Color(0.12, 0.07, 0.04, 1.0 if absf(dr) < 0.035 and absf(dw) < 1.1 and fposmod(dw * 4.0, 1.0) < 0.45 else 0.0)
		7:
			var hz := Vector2(absf(p.x), p.y + 0.02) / 0.13
			return Color(0.78, 0.16, 0.14, 1.0 if (hz - Vector2(0.45, 0.4)).length() < 0.55 or (hz.y < 0.45 and hz.y > -1.0 and hz.x < (hz.y + 1.0) * 0.72) else 0.0)
		8: return Color(1.0, 0.86, 0.5, 1.0 if absf(dr) < 0.07 else 0.0)
		9: return Color(0.14, 0.08, 0.05, 1.0 if dr > -0.12 and absf(dw * r) < (dr + 0.12) * 0.28 else 0.0)
	return Color(0, 0, 0, 0)


func selbsttest() -> Array:
	var f := []
	var arten := {}
	var lesbar := 0
	var i0 := -1
	for i in 3000:
		var g := geschichte(i, 1)
		if g.is_empty():
			continue
		lesbar += 1
		for z in g:
			arten[z] = true
		if g[0] == g[1]:
			f.append("ringe doppelt %d" % i)
		if i0 < 0 and not zeichen(i).is_empty():
			i0 = i
	if arten.size() != KUNDE.size() - 1 or lesbar < 90 or lesbar > 230 or i0 < 0:
		f.append("ringe verteilt %d %d" % [arten.size(), lesbar])
		return f
	var st: int = main.t_state[i0]
	var alt: Vector3 = ich()
	main.t_state[i0] = 1
	main.local_player.global_position = main.tree_pos(i0) + Vector3(main.tree_r(i0) + 1.5, 0.5, 0)
	takt(true)
	if stumpf < 0:
		f.append("ringe findet den Stumpf nicht")
	var g0: float = main.money
	bitte(1, "lesen", i0)
	var g1: float = main.money
	bitte(1, "lesen", i0)
	if g1 <= g0 or main.money != g1 or fach().get("k", {}).size() != 2:
		f.append("ringe lohn")
	var img := scheibe(i0)
	if img.get_pixel(0, 0).a != 0.0 or img.get_pixel(48, 48).a != 1.0:
		f.append("ringe scheibe")
	main.t_state[i0] = st
	main.local_player.global_position = alt
	return f


func bilder() -> Array:
	var such := func(art: int) -> int:
		for i in main.t_pos.size():
			if main.t_zone[i] in [4, 6, 9] and main.t_size[i] == 2 and geschichte(i, 2).has(art) and n._luft(main.tree_pos(i) + Vector3(0, 0, main.tree_r(i) + 2.6), 0.9) > 0.0:
				return i
		return 0
	var hin := func(i: int) -> void:
		main._pose(main.tree_pos(i) + Vector3(0.3, 0, main.tree_r(i) + 1.0), main.tree_pos(i), -0.75)
		await get_tree().create_timer(2.0).timeout
		main.t_state[i] = 1
		var key: Vector2i = main._chunk_of(i)
		if main.chunk_vis.has(key):
			main._tree_xf(i, main.chunk_vis[key])
	var a := []
	for art in [2, 3, 7]:
		a.append(["stumpf%d" % art, func(): await hin.call(such.call(art))])
	a.append(["fenster", func():
		offen = such.call(3)
		main.t_state[offen] = 1
		main.open_overlay("wn_ringe")])
	return a
