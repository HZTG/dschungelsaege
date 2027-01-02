extends Node
## Update 127 "Späte Zonen mit eigenem Gesicht" (Adrian: Ja, bauen).
## Ab der Kartenmitte (Zone 13) bis vor den Mega-Baum hat jede Zone ihre eigene Stimmung (Licht, Nebel, Farbe,
## Umgebungs-Geräusche, leiser Klang-Teppich) (Eingänge: zonentor.gd). Fünf Zonen sind ganze Landschaften:
##   13 Bambus-Schlucht: Fels-Plateaus mit Treppe, schwankende Hängebrücke, Bach, Bambus-Büschel
##   15 Mangroven-Ufer: Tümpel mit treibenden Stämmen und Fröschen, Stelzwurzel-Büsche
##   19 Leuchtpilz-Wald: Riesenpilze (oben begehbar), Sprungpilze, kleine Pilze leuchten nachts
##   20 Wolkenwald: dichter Nebel, moosige Riesenstämme, Lianenbögen, ein Glühwürmchen-Pfad am Weg
##   24 Kristall-Hain: Kristallbäume, Kristall-Gruppen glitzern, jeder Hieb klingt
## Alles hängt nur vom Ort ab (Hash je Block), darum sehen alle Spieler dasselbe ohne Speichern und ohne Netz.
## Gebaut wird nur in der Nähe (Blöcke wie main.CHUNK), Masse als MultiMesh mit Sichtweite. Nichts ist gefährlich.

var main: Node
var headless := false
const GLB := "res://models/zonen.glb"  # art/zonen.py
const CELL := 40.0          # gleich main.CHUNK: Block-Schlüssel = Baum-Block-Schlüssel
const BAU_R := 3            # Blöcke um den Spieler
const WEG_R := 5
const SICHT_MASSE := 100.0
const SICHT_ORT := 170.0
const FELS_H := 4.0         # art/zonen.py H
const SPRUNG := 13.0
const SCHLUCHT_SC := 0.75   # die Schlucht-Teile sind für 1.0 gebaut, im Spiel kleiner        # wie leben.gd Sprungpilze

## Landschaften: Zone -> Art
const GESICHT := {13: "schlucht", 15: "mangrove", 19: "pilze", 20: "nebel", 24: "kristall"}
## Alle anderen Zonen: ein Blickfang (models/blickfang.glb, art/blickfang.py). Kollision je Zone: [Radius oder Größe, Höhe/Mitte, ...]
const BLICK_GLB := "res://models/blickfang.glb"
const BLICK_R := 2.6
const BLICK_ANTEIL := 0.45   # so viele 40-m-Blöcke versuchen es (in den dichten Zonen bis 14 alle, mit mehr Versuchen)
const BLICK := {
	1: [[1.3, 0.5, Vector3(0, 0, -0.5)], [Vector3(3.4, 1.8, 0.3), Vector3(0, 0.9, 1.45)]],
	2: [[Vector3(2.4, 1.9, 1.5), Vector3(0.3, 0.95, 0)], [0.45, 0.9, Vector3(-1.2, 0, -1.3)]],
	3: [[0.3, 2.7, Vector3.ZERO], [0.22, 1.8, Vector3(-0.9, 0, -0.5)], [0.2, 1.3, Vector3(0.8, 0, -0.8)]],
	4: [[1.15, 2.75, Vector3.ZERO]],
	5: [[0.42, 2.2, Vector3.ZERO]],
	6: [[0.95, 3.4, Vector3.ZERO], [0.65, 2.1, Vector3(0.95, 0, -0.35)], [0.65, 2.5, Vector3(-0.9, 0, -0.4)], [0.5, 1.4, Vector3(0, 0, 0.95)]],
	7: [[0.45, 1.7, Vector3(-1.69, 0, 0.27)], [0.45, 2.4, Vector3(-0.98, 0, 0.99)], [0.45, 3.0, Vector3(0, 0, 1.25)], [0.45, 2.2, Vector3(0.98, 0, 0.99)], [0.45, 1.6, Vector3(1.69, 0, 0.27)], [0.75, 0.4, Vector3(0, 0, -0.7)]],
	8: [[0.3, 2.6, Vector3(0, 0, 0.5)]],
	9: [[0.65, 2.0, Vector3(-1.85, 0, 0)], [0.65, 2.0, Vector3(1.85, 0, 0)]],
	10: [[Vector3(1.7, 0.9, 4.3), Vector3(0, 0.45, 0)], [0.1, 2.5, Vector3(0.85, 0, -0.68)]],
	11: [[Vector3(2.9, 3.0, 2.2), Vector3(0, 1.5, 0.2)]],
	12: [[1.0, 3.2, Vector3(0.55, 0, -0.3)], [0.3, 1.8, Vector3(-1.0, 0, 0.6)]],
	14: [[1.0, 0.8, Vector3(-0.45, 0, 0)], [Vector3(0.95, 0.85, 1.9), Vector3(1.65, 0.42, 0.2)]],
	16: [[1.75, 1.2, Vector3.ZERO], [0.9, 2.6, Vector3.ZERO]],
	17: [[1.1, 2.2, Vector3.ZERO]],
	18: [[1.4, 2.6, Vector3(0, 0, 0.3)], [0.7, 0.9, Vector3(1.35, 0, -1.15)]],
	21: [[Vector3(1.0, 1.7, 0.45), Vector3(-1.95, 0.85, 0)], [Vector3(1.0, 1.7, 0.45), Vector3(1.95, 0.85, 0)], [Vector3(0.45, 0.95, 0.45), Vector3(-1.5, 0.48, -1.1)], [Vector3(0.45, 0.95, 0.45), Vector3(1.45, 0.48, -1.1)]],
	22: [[1.0, 0.85, Vector3.ZERO], [0.2, 2.8, Vector3(-0.2, 0, 0)]],
	23: [[0.9, 2.2, Vector3.ZERO]],
	25: [[Vector3(0.95, 3.6, 0.7), Vector3(-1.75, 1.8, 0)], [Vector3(0.95, 3.6, 0.7), Vector3(1.75, 1.8, 0)]],
}
## w_5: Hier hat der Blickfang sonst dieselbe Farbe wie sein Wald: [Gegenfarbe mit Stärke, bis zu dieser Höhe]
const GEGENFARBE := {3: [Color(0.95, 0.3, 0.85, 0.85), 99.0], 9: [Color(0.15, 0.7, 0.95, 0.8), 99.0],
	14: [Color(1.0, 0.85, 0.2, 0.75), 99.0], 22: [Color(0.2, 0.4, 0.95, 0.75), 0.8]}
## Stimmung je späte Zone: [Untertitel, Geräusch, Klang-Akkord (Hz)]
const STIMMUNG := {
	13: ["Felswände und Hängebrücken", "wind", [110.0, 165.0, 220.0, 277.0]],
	14: ["Raschelndes Herbstlaub", "laub", [130.75, 196.0, 261.5, 329.5]],
	15: ["Stelzwurzeln, Tümpel und Frösche", "frosch", [98.0, 147.0, 196.0, 247.0]],
	16: ["Warme Steine, glühende Spalten", "grollen", [87.25, 130.75, 174.5, 207.75]],
	17: ["Graue Asche, stille Luft", "wind", [92.5, 138.5, 185.0, 220.0]],
	18: ["Glitzernde Grotten", "kling", [146.75, 220.0, 293.75, 370.0]],
	19: ["Nachts leuchten die Pilze", "summ", [116.5, 174.5, 233.0, 277.25]],
	20: ["Nebelwald: folg den Glühwürmchen zum Moosriesen", "tropf", [123.5, 185.0, 247.0, 293.75]],
	21: ["Blütenblätter im Wind", "vogel", [174.5, 261.5, 349.25, 440.0]],
	22: ["Goldenes Licht", "vogel", [164.75, 247.0, 329.5, 415.25]],
	23: ["Sterne zwischen den Kronen", "grille", [103.75, 155.5, 207.75, 246.75]],
	24: ["Kristalle singen beim Hacken", "kling", [196.0, 293.75, 392.0, 493.75]],
}
## Licht je Zone bei Tag: [Dunstfarbe, Dunst-Zusatz, Schattenlicht (Farbe), Schattenlicht (Stärke), Sonnenfarbe]
## Der Dunst staffelt die Baumreihen, das Schattenlicht hält Boden und Unterholz unter den Kronen lesbar.
const WINTER := [Color(0.78, 0.89, 1.0), 0.0, Color(0.88, 0.95, 1.0), 0.95, Color(1.0, 0.97, 0.92)]   # Update 166: See und Winterinsel
const LICHT := {
	1: [Color(0.82, 0.9, 0.6), 0.004, Color(0.9, 1.0, 0.72), 0.95, Color(1.0, 0.97, 0.82)],
	2: [Color(0.6, 0.74, 0.72), 0.007, Color(0.84, 0.96, 0.92), 1.0, Color(1.0, 0.94, 0.82)],
	3: [Color(0.52, 0.76, 0.5), 0.008, Color(0.82, 1.0, 0.76), 1.0, Color(1.0, 1.0, 0.82)],
	4: [Color(0.76, 0.82, 0.58), 0.005, Color(0.98, 1.0, 0.8), 0.95, Color(1.0, 0.95, 0.8)],
	5: [Color(0.95, 0.88, 0.5), 0.005, Color(1.0, 1.0, 0.72), 0.95, Color(1.0, 0.95, 0.72)],
	6: [Color(0.94, 0.76, 0.54), 0.006, Color(1.0, 0.92, 0.74), 0.95, Color(1.0, 0.88, 0.68)],
	7: [Color(0.72, 0.8, 0.84), 0.016, Color(0.86, 0.95, 1.0), 1.0, Color(0.92, 0.96, 1.0)],
	8: [Color(0.92, 0.72, 0.84), 0.006, Color(1.0, 0.9, 0.96), 0.95, Color(1.0, 0.94, 0.9)],
	9: [Color(0.84, 0.58, 0.44), 0.007, Color(1.0, 0.86, 0.74), 1.0, Color(1.0, 0.86, 0.7)],
	10: [Color(0.8, 0.76, 0.52), 0.015, Color(1.0, 0.96, 0.76), 1.05, Color(1.0, 0.92, 0.7)],
	11: [Color(0.18, 0.5, 0.46), 0.012, Color(0.74, 1.0, 0.86), 1.2, Color(0.98, 1.0, 0.82)],
	12: [Color(0.7, 0.73, 0.78), 0.006, Color(0.96, 0.96, 1.0), 1.25, Color(1.0, 0.95, 0.88)],
	13: [Color(0.7, 0.84, 0.74), 0.008, Color(0.88, 1.0, 0.86), 0.95, Color(1.0, 0.97, 0.88)],
	14: [Color(0.96, 0.8, 0.58), 0.006, Color(1.0, 0.95, 0.86), 1.0, Color(1.0, 0.92, 0.78)],
	15: [Color(0.54, 0.8, 0.74), 0.008, Color(0.84, 1.0, 0.92), 1.0, Color(1.0, 0.98, 0.86)],
	16: [Color(0.6, 0.36, 0.3), 0.007, Color(1.0, 0.8, 0.66), 1.15, Color(1.0, 0.78, 0.58)],
	17: [Color(0.68, 0.67, 0.64), 0.014, Color(0.94, 0.94, 0.92), 1.0, Color(0.96, 0.94, 0.9)],
	18: [Color(0.42, 0.7, 0.92), 0.006, Color(0.82, 0.94, 1.0), 1.0, Color(0.92, 0.97, 1.0)],
	19: [Color(0.42, 0.4, 0.8), 0.011, Color(0.8, 0.8, 1.0), 1.1, Color(0.86, 0.86, 1.0)],
	20: [Color(0.86, 0.9, 0.89), 0.022, Color(0.9, 0.97, 0.93), 0.95, Color(0.94, 0.98, 0.96)],
	21: [Color(1.0, 0.8, 0.88), 0.007, Color(1.0, 0.93, 0.96), 0.95, Color(1.0, 0.94, 0.94)],
	22: [Color(1.0, 0.92, 0.68), 0.006, Color(0.98, 0.97, 0.88), 0.95, Color(1.0, 0.94, 0.76)],
	23: [Color(0.3, 0.36, 0.72), 0.01, Color(0.78, 0.84, 1.0), 1.25, Color(0.84, 0.88, 1.0)],
	24: [Color(0.86, 0.84, 1.0), 0.005, Color(0.94, 0.94, 1.0), 0.95, Color(0.97, 0.96, 1.0)],
	25: [Color(0.5, 0.36, 0.66), 0.01, Color(0.9, 0.84, 1.0), 1.15, Color(0.96, 0.9, 1.0)],
}
## Runde 209: dunkle Rinde und dunkler Boden schluckten nachts fast alles Licht, dort ist das Schattenlicht nachts stärker.
## Die Zahlen gelten für OpenGL (alte Grafikkarten), Vulkan zeigt die Nacht viel heller und braucht nur ein Viertel davon
const NACHT := {9: 1.3, 12: 2.2, 16: 2.2, 17: 1.4, 23: 1.6}
const KLING := [1046.5, 1174.7, 1318.5, 1568.0, 1760.0, 2093.0]  # Kristall-Hieb: pentatonisch nach oben

var root: Node3D
var bloecke := {}          # Vector2i -> Node3D (oder null)
var _site_cache := {}
var scan_t := 0.0
var tick_t := 0.0
var amb_t := 3.0
var zone_jetzt := 0
var w := 0.0               # 0..1 wie stark die Zonen-Stimmung gerade wirkt (weich)
var s_fog := Color(0.62, 0.78, 0.82)
var s_amb := Color(0.95, 0.85, 0.66)
var s_sun := Color.WHITE
var s_extra := 0.0
var ueber_kronen := 0.0        # 1 = auf dem Holzwal in der Luft
var s_hell := 0.95
var s_nacht := 1.0
var nebel := 0.0           # welt2.licht addiert das auf die Nebel-Dichte
var nebel_vol: FogVolume
var titel_z := 0       # Zone, deren Titel zuletzt dran war (0 = Camp, Insel, Mine)
var titel_cd := {}
var glueh: CPUParticles3D
var glueh_t := 0.0
var glow_mats: Array = []
var kling_i := 0
var bounce_cd := 0.0
var sprung_pilze: Array = []   # Node3D (Kappe als 2. Kind), nur gebaute Blöcke
var bruecken: Array = []       # [Node3D Brücke, Mitte-Welt]
var treib: Array = []          # [Node3D, Mitte, Radius, Phase]
var froesche: Array = []       # [Node3D, Basis-Pos, Phase]
var wippen: Array = []         # Bambus-Wippen am Brunnen (Zone 1)
var blick_stoff: ShaderMaterial
var blick_stoffe: Array = []      # alle zusammen, für Tag, Nacht und Zauber
var kaefer_stoff: ShaderMaterial   # w_5: Gold mit dunkelblauen Streifen, im gelben Wald sonst kaum zu sehen


func _ready() -> void:
	headless = DisplayServer.get_name() == "headless"


func bauen() -> void:
	root = Node3D.new()
	root.name = "ZonenLandschaft"
	main.add_child(root)
	blick_stoff = ShaderMaterial.new()
	blick_stoff.shader = preload("res://shaders/blickfang.gdshader")
	kaefer_stoff = blick_stoff.duplicate()
	kaefer_stoff.set_shader_parameter("streif", Color(0.05, 0.05, 0.32, 1.0))
	blick_stoffe = [blick_stoff, kaefer_stoff]
	if headless:
		return
	for n in ["Riesenpilz", "SprungKappe", "PilzGruppe"]:
		var m: Mesh = main.glb_mesh(GLB, n)
		for si in m.get_surface_count():
			var sm := m.surface_get_material(si) as StandardMaterial3D
			if sm and sm.resource_name == "PilzGlow" and not glow_mats.has(sm):
				glow_mats.append(sm)
	nebel_vol = FogVolume.new()
	nebel_vol.size = Vector3(90, 16, 90)
	var fm := FogMaterial.new()
	fm.density = 0.0
	fm.albedo = Color(0.9, 0.93, 0.92)
	fm.edge_fade = 0.3
	nebel_vol.material = fm
	nebel_vol.visible = false
	root.add_child(nebel_vol)
	glueh = CPUParticles3D.new()
	glueh.amount = 90
	glueh.lifetime = 2.6
	glueh.local_coords = false
	glueh.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	glueh.direction = Vector3.UP
	glueh.spread = 180.0
	glueh.gravity = Vector3(0, 0.15, 0)
	glueh.initial_velocity_min = 0.1
	glueh.initial_velocity_max = 0.35
	var gq := QuadMesh.new()
	gq.size = Vector2(0.06, 0.06)
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	gm.albedo_color = Color(1.0, 0.95, 0.45)
	gm.emission_enabled = true
	gm.emission = Color(1.0, 0.9, 0.3)
	gm.emission_energy_multiplier = 3.0
	gm.disable_fog = true
	gq.material = gm
	glueh.mesh = gq
	glueh.emitting = false
	root.add_child(glueh)


# ---------------------------------------------------------------- Orte (nur vom Ort abhängig)

## Landmarke eines Blocks: [Mitte, Art, Drehung, Kreise [[Weltpunkt, Radius]...]] oder []
## Ein Ort pro Block höchstens; liegt der Ort eines "früheren" Nachbarblocks zu nah, fällt dieser weg.
func site(key: Vector2i) -> Array:
	if _site_cache.has(key):
		return _site_cache[key]
	var out := _roh(key)
	if not out.is_empty():
		for d in [Vector2i(-1, -1), Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, -1)]:
			var o := _roh(key + d)
			if not o.is_empty() and o[0].distance_to(out[0]) < 2.0 * SPANNE:
				out = []
				break
	_site_cache[key] = out
	return out


func kennt(key: Vector2i) -> bool:
	return _site_cache.has(key)


## site() stückweise bis zur Uhrzeit ende (Mikrosekunden): true, sobald das Ergebnis da ist. Am Stück dauert es bis 80 ms.
func vorrechnen(key: Vector2i, ende: int) -> bool:
	if ende > 0 and not _roh_cache.has(key):
		for e in [Vector2(0.5, 0.5), Vector2.ZERO, Vector2.ONE, Vector2(0, 1), Vector2(1, 0), Vector2(-1, -1), Vector2(-1, 0.5), Vector2(0.5, -1)]:  # auch die Nachbarn, die site() fragt
			var z: int = main.zone_at(Vector3(key.x + e.x, 0, key.y + e.y) * CELL)
			if z > 0 and z <= main.MAX_ZONE and not main.funktionen.zonenleute.vorab_da(z):  # _blick_platz braucht ihn, am Stück 70 ms
				return false
	for d in [Vector2i.ZERO, Vector2i(-1, -1), Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, -1)]:
		_roh(key + d, ende)
		if not _roh_cache.has(key + d):
			return false
		if d == Vector2i.ZERO and _roh_cache[key].is_empty():
			break
	site(key)
	return true


const SPANNE := 14.5  # grösster Abstand eines Ort-Kreises (Rand) von der Ort-Mitte
var _roh_cache := {}
var _roh_halb := {}  # angefangene Suchen: Block -> [Zufall, nächster Versuch, Bäume ringsum]


func _roh(key: Vector2i, ende := 0) -> Array:
	if _roh_cache.has(key):
		return _roh_cache[key]
	var out := []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key * 17 + Vector2i(127, 9))
	var ab := 0
	var z0: int = main.zone_at(Vector3((key.x + 0.5) * CELL, 0, (key.y + 0.5) * CELL))
	var wurf := z0 <= 14 or hash(key * 31 + Vector2i(5, 140)) % 1000 < BLICK_ANTEIL * 1000.0
	if wurf or absi(z0 - 13) <= 1 or absi(z0 - 15) <= 1 or absi(z0 - 19) <= 1 or absi(z0 - 20) <= 1 or absi(z0 - 24) <= 1:
		var felder := {}  # 4-m-Feld -> Bäume ringsum: enge Stellen schnell aussortieren
		if _roh_halb.has(key):
			rng = _roh_halb[key][0]
			ab = _roh_halb[key][1]
			felder = _roh_halb[key][2]
			_roh_halb.erase(key)
		for dx in (range(-1, 2) if felder.is_empty() else []):
			for dz in range(-1, 2):
				for i in main.chunk_trees.get(key + Vector2i(dx, dz), PackedInt32Array()):
					var f := Vector2i((main.t_pos[i] / 4.0).floor())
					if not felder.has(f):
						felder[f] = []
					felder[f].append(i)
		for versuch in range(ab, 120 if z0 <= 12 else 24):  # ein paar Stellen im Block probieren, die erste freie gilt
			if ende > 0 and Time.get_ticks_usec() > ende:
				_roh_halb[key] = [rng, versuch, felder]
				return []
			var p := Vector3((key.x + rng.randf_range(0.1, 0.9)) * CELL, 0, (key.y + rng.randf_range(0.1, 0.9)) * CELL)
			var rot := rng.randf() * TAU
			var z: int = main.zone_at(p)
			if _eng(p, 1.8 if GESICHT.has(z) else BLICK_R + 0.4, felder):
				continue
			if not GESICHT.has(z) and (not wurf or not _blick_platz(p, rot, z)):
				continue
			var art: String = GESICHT.get(z, "blick")
			var kr := kreise(art, p, rot)
			var ok := true
			for c in kr:
				if main.zone_at(c[0]) != z or not frei(c[0], c[1], art == "mangrove", z, Vector2i(999999, 0)):
					ok = false
					break
			if ok:
				out = [p, art, rot, kr]
				break
	_roh_cache[key] = out
	return out


## Steht ein Baum näher als r?
func _eng(p: Vector3, r: float, felder: Dictionary) -> bool:
	var q := Vector2(p.x, p.z)
	var f := Vector2i((q / 4.0).floor())
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			for i in felder.get(f + Vector2i(dx, dz), []):
				if main.t_pos[i].distance_to(q) < main.tree_r(i) + r:
					return true
	return false


## Blickfang: nicht an Camp, Hecken, Gebäuden, Figuren und Wiesen, und kein Baum direkt vor der Schauseite
func _blick_platz(p: Vector3, rot: float, z: int) -> bool:
	if p.distance_to(main.VULKAN_POS) < main.VULKAN_R + 8.0 or p.distance_to(main.FLOSS_POS) < 25.0 \
			or main._dist_c(p) > main.ZR[main.MAX_ZONE] - 8.0:  # hinter der Außenmauer ist alles "Zone 25"
		return false
	if main.lplan.flaeche(p, "", BLICK_R) != "":  # Orte aus dem Lagerplan, auch die noch nicht gebauten (Aussichtsturm)
		return false
	for w8 in 8:  # Hecke an der Zonengrenze, Außenposten
		var rand := Vector3(cos(w8 * TAU / 8.0), 0, sin(w8 * TAU / 8.0))
		if main.zone_at(p + rand * (BLICK_R + 4.0)) != z or main.draussen.frei_halten(p + rand * BLICK_R):
			return false
	var zl: Node = main.funktionen.zonenleute
	if not zl._frei(p, BLICK_R, z):
		return false
	var o: Dictionary = zl.ort(z)
	for q in [o.p, o.z] + o.d:
		if p.distance_to(main._flat(q)) < BLICK_R + 2.0:
			return false
	return _frei_pfosten(p + Basis(Vector3.UP, rot) * Vector3(0, 0, -4.5))


## Platzbedarf einer Landmarke als Kreise (Weltpunkte)
func kreise(art: String, p: Vector3, rot: float) -> Array:
	var b := Basis(Vector3.UP, rot)
	var lok: Array
	match art:
		"schlucht":
			lok = []  # ganze Schlucht auf SCHLUCHT_SC verkleinert (passt in Waldlücken)
			for c in [[Vector3(-15, 0, 0), 3.5], [Vector3(-8, 0, 0), 4.6], [Vector3(0, 0, 0), 5.2], [Vector3(8, 0, 0), 4.6], [Vector3(15, 0, 0), 3.5]]:
				lok.append([c[0] * SCHLUCHT_SC, c[1] * SCHLUCHT_SC])
		"mangrove":
			lok = [[Vector3.ZERO, 8.0]]
		"pilze":
			lok = [[Vector3.ZERO, 3.2], [Vector3(7, 0, 3), 2.8], [Vector3(-4, 0, 1), 1.6], [Vector3(2.5, 0, -4.5), 1.6], [Vector3(-2, 0, 6), 1.6]]
		"blick":
			lok = [[Vector3.ZERO, BLICK_R]]
		"nebel":
			lok = [[Vector3(-3, 0, 0), 2.0], [Vector3(1.5, 0, 0), 2.0], [Vector3(5.5, 0, 0), 2.0], [Vector3(0, 0, 7), 3.8]]
		_:
			lok = [[Vector3(0, 0, 0), 1.8], [Vector3(4, 0, 2.5), 1.8], [Vector3(-3.5, 0, 3), 1.8]]
	var out := []
	for c in lok:
		out.append([p + b * c[0], c[1]])
	return out


const BAUM_MAX_R := 4.0  # kein Stamm ist dicker (mit Abstand)


## Ist der Kreis frei von Bäumen, Wegen und den anderen Welt-Sachen? wiese = ganz auf einer Wiese.
## ohne = Block, dessen Landmarke nicht zählt (die eigene).
func frei(p: Vector3, r: float, wiese: bool, z: int, ohne: Vector2i) -> bool:
	if main._on_trail(p, r + 1.5):
		return false
	if main.draussen and main.draussen.spaet.frei_halten(p, r):  # Update 149: Entdeckungen der späten Zonen
		return false
	if main._on_trail(p, r + 4.0) and main.zone_at(p) != main.zone_at(p + main._flat(main.CENTER - p).normalized() * 34.0):
		return false  # Platz fürs Zonen-Tor am Weg kurz hinter der Grenze
	if wiese:
		if not main._meadow(p):
			return false
		for k in 8:
			var a := TAU * k / 8.0
			if not main._meadow(p + Vector3(cos(a), 0, sin(a)) * r * 0.8):
				return false
	var p2 := Vector2(p.x, p.z)
	var weit := r + BAUM_MAX_R
	for kx in range(floori((p.x - weit) / CELL), floori((p.x + weit) / CELL) + 1):  # nur Blöcke in Reichweite, erst der billige Abstand
		for kz in range(floori((p.z - weit) / CELL), floori((p.z + weit) / CELL) + 1):
			for i in main.chunk_trees.get(Vector2i(kx, kz), PackedInt32Array()):
				var d2: float = main.t_pos[i].distance_squared_to(p2)
				if d2 < weit * weit and sqrt(d2) < r + main.tree_r(i) + 0.4:
					return false
	for t in main.TEMPLES:
		if p.distance_to(t) < r + 13.0:
			return false
	if z >= 2:
		if p.distance_to(main.lichtung_pos(z)) < r + 10.0:
			return false
		for tp in main._truck_spots(z):
			if p.distance_to(tp) < r + 9.0:
				return false
	if p.distance_to(main.mega_pos()) < r + 42.0 or preload("res://mega_masse.gd").streifen_ab(p, main.mega_pos()) < r + 15.0:  # Update 185: hier liegt er vielleicht einmal
		return false
	if main.finale and p.distance_to(main.finale.lantern_pos(z)) < r + 2.5:
		return false
	return _frei_hash(p, r)


## Hash-Orte der anderen Welt-Dateien (Pilzringe, Sprungpilze, Laub, Schlamm)
func _frei_hash(p: Vector3, r: float) -> bool:
	var lst := [[main.welt2, "ring_at", main.welt2.RING_CELL if main.welt2 else 60.0, 4.5],
		[main.leben, "_pilz_at", 34.0, 2.5], [main.welt3, "_laub_at", 22.0, 2.5], [main.welt3, "_matsch_at", 46.0, 2.8]]
	for d in lst:
		var o = d[0]
		if o == null:
			continue
		var c: float = d[2]
		var k0 := Vector2i(floori(p.x / c), floori(p.z / c))
		var n := int(ceil((r + float(d[3])) / c))
		for dx in range(-n, n + 1):
			for dz in range(-n, n + 1):
				var q: Vector3 = o.call(d[1], k0 + Vector2i(dx, dz))
				if q != Vector3.INF and main._flat(q).distance_to(main._flat(p)) < r + float(d[3]):
					return false
	return true


## Masse-Deko eines Blocks: Liste [Mesh-Name, Transform, Radius]
func masse(key: Vector2i) -> Array:
	var mitte := Vector3((key.x + 0.5) * CELL, 0, (key.y + 0.5) * CELL)
	var zm: int = main.zone_at(mitte)
	var art := ""
	for z in GESICHT:  # Block darf in die Nachbar-Zone ragen, jedes Teil prüft seine eigene Zone
		if absi(zm - int(z)) <= 1 and (art == "" or zm == int(z)):
			art = GESICHT[z]
	if art == "":
		return []
	var zone: int = GESICHT.find_key(art)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key) + 127
	var spec: Array = {"schlucht": ["Bambus", 12, 1.4], "mangrove": ["Stelzwurzel", 6, 1.5], "pilze": ["PilzGruppe", 16, 0.6],
		"nebel": ["Moosstamm", 4, 1.7], "kristall": ["KristallSplitter", 20, 0.35]}[art]
	var orte := []
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			var s := site(key + Vector2i(dx, dz))
			if not s.is_empty():
				orte.append_array(s[3])
	var out := []
	for n in int(spec[1]):
		var p := Vector3((key.x + rng.randf()) * CELL, 0, (key.y + rng.randf()) * CELL)
		var rot := rng.randf() * TAU
		var sc := rng.randf_range(0.8, 1.2)
		var r: float = float(spec[2]) * sc
		if main.zone_at(p) != zone or not frei(p, r, false, zone, key):
			continue
		var ok := true
		for c in orte + out.map(func(o): return [o[1].origin * Vector3(1, 0, 1), o[2]]):
			if p.distance_to(c[0]) < r + float(c[1]) + 0.5:
				ok = false
				break
		if not ok:
			continue
		if art == "schlucht":  # Bambus-Büschel: mehrere Rohre
			for b in rng.randi_range(5, 9):
				var a := rng.randf() * TAU
				var rr := sqrt(rng.randf()) * 1.1
				var s := rng.randf_range(0.7, 1.3)
				var bas := Basis(Vector3.UP, rng.randf() * TAU).rotated(Vector3(cos(a), 0, sin(a)).cross(Vector3.UP), rng.randf_range(-0.07, 0.07)).scaled(Vector3(1, s, 1))
				out.append(["Bambus", Transform3D(bas, p + Vector3(cos(a) * rr, 0, sin(a) * rr)), 0.0])
			out.append(["", Transform3D(Basis(), p), r])  # nur Platzhalter für den Abstand
			continue
		var bas2 := Basis(Vector3.UP, rot).scaled(Vector3.ONE * sc * (0.38 if art == "nebel" else 1.0))
		out.append([spec[0], Transform3D(bas2, p + Vector3(0, -0.15 if art == "nebel" else 0.0, 0)), r])
	return out


## Sucht die Landmarken, die weg_vom_ort(p) braucht, bis zur Uhrzeit ende (Mikrosekunden). true = alle da
func ringsum_bekannt(p: Vector3, ende: int) -> bool:
	var k0 := Vector2i(floori(p.x / CELL), floori(p.z / CELL))
	for i in 9:
		if not vorrechnen(k0 + Vector2i(i % 3 - 1, i / 3 - 1), ende):
			return false
	return true


## main._spawn_random_special: Besondere Bäume nicht mitten in eine Landmarke setzen
func weg_vom_ort(p: Vector3, r: float) -> Vector3:
	var __a := Time.get_ticks_usec()
	var __r = _x_weg_vom_ort(p, r)
	var __k := Time.get_ticks_usec() - __a
	if __k > 800 and "mt_log" in main: main.mt_log["  zonen.weg_vom_ort"] = int(main.mt_log.get("  zonen.weg_vom_ort", 0)) + __k
	return __r


func _x_weg_vom_ort(p: Vector3, r: float) -> Vector3:
	if main.draussen:  # Update 149
		p = main.draussen.spaet.weg_davon(p, r)
	var k0 := Vector2i(floori(p.x / CELL), floori(p.z / CELL))
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			var s := site(k0 + Vector2i(dx, dz))
			if s.is_empty():
				continue
			var weg: Vector3 = main._flat(p - s[0])
			var ab := BLICK_R if s[1] == "blick" else SPANNE
			if weg.length() < ab + r:
				return s[0] + (weg.normalized() if weg.length() > 0.1 else Vector3.RIGHT) * (ab + r + 1.0)
	return p


func _weg_punkt(k: int, r: float) -> Vector3:
	var a: float = main.trail_angle(k, r)
	return main.CENTER + Vector3(cos(a), 0, sin(a)) * r


func _frei_pfosten(q: Vector3) -> bool:
	var k0 := Vector2i(floori(q.x / CELL), floori(q.z / CELL))
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			var ids = main.chunk_trees.get(k0 + Vector2i(dx, dz))
			if ids == null:
				continue
			for i in ids:
				if main.t_pos[i].distance_to(Vector2(q.x, q.z)) < main.tree_r(i) + 0.8:
					return false
	if main.finale and q.distance_to(main.finale.lantern_pos(main.zone_at(q))) < 2.0:
		return false
	return _frei_hash(q, 0.6)


# ---------------------------------------------------------------- Bauen (nur in der Nähe)

func _process(delta: float) -> void:
	if headless or root == null or not main.in_game:
		return
	var lp: Node3D = main.local_player
	if lp == null or not is_instance_valid(lp):
		return
	var pp := lp.global_position
	var in_hoehle: bool = main.cave_of(pp) >= 0
	var z: int = 0 if in_hoehle else main.zone_at(pp)
	var weg: float = main._dist_c(pp)
	_zone_wechsel(z, weg > main.ZR[0] and weg < main.ZR[main.MAX_ZONE])
	scan_t -= delta
	if scan_t <= 0.0:
		scan_t = 0.15
		_stream(pp, in_hoehle)
	_klang(delta, pp, z, in_hoehle)
	_anim(delta, pp)
	glueh_t -= delta
	if glueh_t <= 0.0:
		glueh_t = 1.5
		_glueh_pfad(pp, z)
		var nacht: float = 1.0 - clampf(-cos(main.day_time * TAU) * 2.0 + 0.5, 0.0, 1.0)
		for m in glow_mats:
			m.emission_energy_multiplier = lerpf(0.5, 4.0, nacht)


func _stream(pp: Vector3, in_hoehle: bool) -> void:
	var __a := Time.get_ticks_usec()
	_x__stream(pp, in_hoehle)
	var __k := Time.get_ticks_usec() - __a
	if __k > 800 and "mt_log" in main: main.mt_log["  zonen._stream"] = int(main.mt_log.get("  zonen._stream", 0)) + __k


func _x__stream(pp: Vector3, in_hoehle: bool) -> void:
	var k0 := Vector2i(floori(pp.x / CELL), floori(pp.z / CELL))
	var nah: bool = not in_hoehle and main._dist_c(pp) < main.ZR[main.MAX_ZONE]
	var weg := []
	for k in bloecke:
		if not nah or absi(k.x - k0.x) > WEG_R or absi(k.y - k0.y) > WEG_R:
			weg.append(k)
	for k in weg:
		_abbau(k)
	if not nah:
		return
	var best := Vector2i(999999, 0)
	var bd := 1e9
	for dx in range(-BAU_R, BAU_R + 1):
		for dz in range(-BAU_R, BAU_R + 1):
			var k := k0 + Vector2i(dx, dz)
			if bloecke.has(k):
				continue
			var d := dx * dx + dz * dz
			if d < bd:
				bd = d
				best = k
	if best.x == 999999:
		return
	var ende := Time.get_ticks_usec() + 3000  # erst die Orte ringsum ausrechnen (je Bild höchstens 3 ms), dann bauen: kein Ruckler
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			if not _site_cache.has(best + Vector2i(dx, dz)) and not vorrechnen(best + Vector2i(dx, dz), ende):
				scan_t = 0.0  # im nächsten Bild weiter
				return
	bloecke[best] = _bau_block(best)


## Steht am Platz des Blickfangs schon etwas Festes? (Orte, die erst im Spiel entstehen: Musikanten, Bauwerke, gebaute Sachen)
func _besetzt(p: Vector3) -> bool:
	var __a := Time.get_ticks_usec()
	var __r = _x__besetzt(p)
	var __k := Time.get_ticks_usec() - __a
	if __k > 800 and "mt_log" in main: main.mt_log["  zonen._besetzt"] = int(main.mt_log.get("  zonen._besetzt", 0)) + __k
	return __r


func _x__besetzt(p: Vector3) -> bool:
	var mu: Node = main.funktionen.musikanten
	if mu != null and mu.orte().keys().any(func(z): return mu.pos(int(z)).distance_to(p) < BLICK_R + 2.0):
		return true
	var c := CylinderShape3D.new()
	c.radius = BLICK_R + 1.0
	c.height = 3.0
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = c
	q.transform.origin = p + Vector3(0, 2.2, 0)
	return main.get_world_3d().direct_space_state.intersect_shape(q, 8).any(func(h): return h.collider is StaticBody3D)


func _abbau(k: Vector2i) -> void:
	var __a := Time.get_ticks_usec()
	_x__abbau(k)
	var __k := Time.get_ticks_usec() - __a
	if __k > 800 and "mt_log" in main: main.mt_log["  zonen._abbau"] = int(main.mt_log.get("  zonen._abbau", 0)) + __k


func _x__abbau(k: Vector2i) -> void:
	var n = bloecke[k]
	bloecke.erase(k)
	if n == null or not is_instance_valid(n):
		return
	sprung_pilze = sprung_pilze.filter(func(x): return is_instance_valid(x) and not n.is_ancestor_of(x))
	bruecken = bruecken.filter(func(x): return is_instance_valid(x[0]) and not n.is_ancestor_of(x[0]))
	treib = treib.filter(func(x): return is_instance_valid(x[0]) and not n.is_ancestor_of(x[0]))
	froesche = froesche.filter(func(x): return is_instance_valid(x[0]) and not n.is_ancestor_of(x[0]))
	wippen = wippen.filter(func(x): return is_instance_valid(x) and not n.is_ancestor_of(x))
	n.queue_free()


func _bau_block(key: Vector2i) -> Node3D:
	var __a := Time.get_ticks_usec()
	var __r = _x__bau_block(key)
	var __k := Time.get_ticks_usec() - __a
	if __k > 800 and "mt_log" in main: main.mt_log["  zonen._bau_block"] = int(main.mt_log.get("  zonen._bau_block", 0)) + __k
	return __r


func _x__bau_block(key: Vector2i) -> Node3D:
	var m := masse(key)
	var s := site(key)
	if not s.is_empty() and s[1] == "blick" and _besetzt(s[0]):
		s = []  # hier steht schon etwas (Musikant, Bauwerk ...)
	if m.is_empty() and s.is_empty():
		return null
	var n := Node3D.new()
	root.add_child(n)
	var nach := {}
	for e in m:
		if e[0] == "":
			continue
		if not nach.has(e[0]):
			nach[e[0]] = []
		nach[e[0]].append(e[1])
	for name in nach:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = main.glb_mesh("res://models/minen2.glb", "Bambus") if name == "Bambus" else main.glb_mesh(GLB, name)
		mm.instance_count = nach[name].size()
		for i in nach[name].size():
			mm.set_instance_transform(i, nach[name][i])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # Masse ohne Schatten (120 FPS), wie main._plant_chunk
		mi.visibility_range_end = SICHT_MASSE
		mi.visibility_range_end_margin = 10.0
		n.add_child(mi)
	if not s.is_empty():
		var o := Node3D.new()
		n.add_child(o)
		o.global_position = s[0]
		o.rotation.y = s[2]
		var oz: int = main.zone_at(s[0])
		if oz >= 14:  # hier schläft ein Wunder (wunder.gd)
			o.set_meta("zone", oz)
			o.add_to_group("landmarke")
		call("_ort_" + str(s[1]), o)
	return n


func _teil(o: Node3D, name: String, pos: Vector3, rot := 0.0, sc := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(GLB, name)
	mi.position = pos
	mi.rotation.y = rot
	mi.scale = Vector3.ONE * sc
	mi.visibility_range_end = SICHT_ORT
	mi.visibility_range_end_margin = 15.0
	o.add_child(mi)
	return mi


func _kiste(o: Node3D, groesse: Vector3, pos: Vector3, rot := Vector3.ZERO) -> void:
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = groesse
	cs.shape = bs
	sb.add_child(cs)
	sb.position = pos
	sb.rotation = rot
	o.add_child(sb)


func _rohr(o: Node3D, r: float, h: float, pos: Vector3) -> void:
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var c := CylinderShape3D.new()
	c.radius = r
	c.height = h
	cs.shape = c
	sb.add_child(cs)
	sb.position = pos
	o.add_child(sb)


## Blickfang der Zone: ein Modell, ein Material, dazu Bewegung je Zone
func _ort_blick(o: Node3D) -> void:
	var z: int = main.zone_at(o.global_position)
	var mi := _blick_teil(o, "Blick%d" % z)
	if GEGENFARBE.has(z):
		var st: ShaderMaterial = blick_stoff.duplicate()
		st.set_shader_parameter("ton", GEGENFARBE[z][0])
		st.set_shader_parameter("ton_bis", GEGENFARBE[z][1])
		mi.material_override = st
		blick_stoffe.append(st)
	for k in BLICK[z]:
		if k[0] is Vector3:
			_kiste(o, k[0], k[1])
		else:
			_rohr(o, k[0], k[1], k[2] + Vector3(0, k[1] * 0.5, 0))
	if headless:
		return
	match z:
		1:
			var wi := _blick_teil(o, "Wippe")
			wi.position = Vector3(0, 1.28, 0.75)
			wippen.append(wi)
		16:
			_wolke(o, Color(0.7, 0.62, 0.6, 0.5), Vector3(0, 2.6, 0))
		10, 11:
			_wolke(o, Color(0.8, 0.9, 0.84, 0.22), Vector3(0, 0.3, -1.4))


func _wolke(o: Node3D, c: Color, pos: Vector3) -> void:
	var e: CPUParticles3D = main.Rauch.neu(c, 8, 4.0, 1.4, 0.5, 0.7)
	e.position = pos
	e.visibility_range_end = 60.0
	o.add_child(e)


func _blick_teil(o: Node3D, name: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(BLICK_GLB, name)
	mi.material_override = blick_stoff
	mi.visibility_range_end = SICHT_ORT
	mi.visibility_range_end_margin = 15.0
	o.add_child(mi)
	return mi


## Bambus-Schlucht: zwei Fels-Plateaus (Treppe nach aussen), Hängebrücke dazwischen, Bach unten
func _ort_schlucht(o: Node3D) -> void:
	o.scale = Vector3.ONE * SCHLUCHT_SC  # gleichmässig: Kollisionen skalieren mit
	var neig := atan2(FELS_H, 6.5)
	for sx in [-1.0, 1.0]:
		_teil(o, "SchluchtFels", Vector3(8.0 * sx, 0, 0), 0.0 if sx < 0 else PI)
		_kiste(o, Vector3(6.0, FELS_H, 6.2), Vector3(8.0 * sx, FELS_H * 0.5, 0))
		_kiste(o, Vector3(sqrt(6.5 * 6.5 + FELS_H * FELS_H), 0.4, 2.0), Vector3(14.25 * sx, FELS_H * 0.5 - 0.2, 0), Vector3(0, 0, -neig * sx))
	var br := _teil(o, "Haengebruecke", Vector3(0, FELS_H, 0))
	_kiste(o, Vector3(10.4, 0.2, 1.5), Vector3(0, FELS_H - 0.12, 0))
	for sz in [-0.82, 0.82]:  # Geländer: man fällt nicht runter
		_kiste(o, Vector3(10.4, 1.1, 0.12), Vector3(0, FELS_H + 0.55, sz))
	_teil(o, "Bach", Vector3.ZERO, PI / 2.0)  # der Bach läuft quer unter der Brücke durch
	bruecken.append([br, br.global_position, o.global_basis])


## Mangroven-Ufer: Tümpel, treibende Stämme, Frösche, Stelzwurzel-Büsche am Rand
func _ort_mangrove(o: Node3D) -> void:
	_teil(o, "Tuempel", Vector3.ZERO)
	for k in 3:
		var a := TAU * k / 3.0 + 0.4
		_teil(o, "Stelzwurzel", Vector3(cos(a), 0, sin(a)) * 6.4, a)
	for k in 2:
		var st := _teil(o, "Treibstamm", Vector3(0, 0.12, 0))
		treib.append([st, o.global_position, 1.6 + k * 1.3, k * 2.4])
		var fr := _teil(st, "UferFrosch", Vector3(0.3, 0.22, 0))
		froesche.append([fr, fr.position, k * 1.7])


## Leuchtpilz-Wald: zwei Riesenpilze (Kappe begehbar), drei Sprungpilze
func _ort_pilze(o: Node3D) -> void:
	_teil(o, "Riesenpilz", Vector3.ZERO)
	_rohr(o, 0.6, 4.6, Vector3(0, 2.3, 0))
	_rohr(o, 2.6, 0.6, Vector3(0, 5.2, 0))
	_teil(o, "Riesenpilz", Vector3(7, 0, 3), 0.8, 0.8)
	_rohr(o, 0.5, 3.7, Vector3(7, 1.85, 3))
	_rohr(o, 2.1, 0.5, Vector3(7, 4.15, 3))
	for p in [Vector3(-4, 0, 1), Vector3(2.5, 0, -4.5), Vector3(-2, 0, 6)]:
		var sp := Node3D.new()
		sp.position = p
		o.add_child(sp)
		_teil(sp, "SprungStiel", Vector3.ZERO)
		_teil(sp, "SprungKappe", Vector3(0, 0.78, 0))
		sprung_pilze.append(sp)


## Wolkenwald: liegender Moos-Riesenstamm und ein Lianenbogen
func _ort_nebel(o: Node3D) -> void:
	_teil(o, "Moosstamm", Vector3(1.0, 0, 0))
	_kiste(o, Vector3(9.0, 2.0, 1.9), Vector3(1.0, 1.0, 0))
	_teil(o, "Lianenbogen", Vector3(0, 0, 7), PI / 2.0)
	for sx in [-1.0, 1.0]:
		_kiste(o, Vector3(0.9, 4.6, 1.0), Vector3(0, 2.3, 7 + 3.0 * sx))


## Kristall-Hain: drei Kristall-Gruppen, glitzern
func _ort_kristall(o: Node3D) -> void:
	for p in [Vector3.ZERO, Vector3(4, 0, 2.5), Vector3(-3.5, 0, 3)]:
		_teil(o, "KristallGruppe", p, p.x)
		_rohr(o, 1.1, 3.0, p + Vector3(0, 1.5, 0))
	var g := CPUParticles3D.new()
	g.amount = 18
	g.lifetime = 1.4
	g.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	g.emission_box_extents = Vector3(5, 1.5, 3)
	g.position = Vector3(0, 1.8, 1.8)
	g.gravity = Vector3.ZERO
	g.initial_velocity_max = 0.0
	g.scale_amount_min = 0.5
	var q := QuadMesh.new()
	q.size = Vector2(0.12, 0.12)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_color = Color(0.85, 0.95, 1.0)
	q.material = m
	g.mesh = q
	g.visibility_range_end = 60.0
	o.add_child(g)


# ---------------------------------------------------------------- Bewegung, Sprungpilze, Glühwürmchen

func _anim(delta: float, pp: Vector3) -> void:
	var __a := Time.get_ticks_usec()
	_x__anim(delta, pp)
	var __k := Time.get_ticks_usec() - __a
	if __k > 800 and "mt_log" in main: main.mt_log["  zonen._anim"] = int(main.mt_log.get("  zonen._anim", 0)) + __k


func _x__anim(delta: float, pp: Vector3) -> void:
	tick_t += delta
	var t := tick_t
	for b in bruecken:  # Hängebrücke schwankt, wenn jemand drauf steht
		var lok: Vector3 = (b[2] as Basis).inverse() * (pp - b[1])
		var drauf := absf(lok.x) < 5.2 and absf(lok.z) < 0.9 and lok.y > -0.4 and lok.y < 2.0
		var ziel := sin(t * 2.6) * 0.035 if drauf else sin(t * 0.7) * 0.006
		b[0].rotation.x = lerpf(b[0].rotation.x, ziel, minf(1.0, delta * 4.0))
		if drauf and main.local_player.velocity.length() > 1.5 and randf() < delta * 1.2:
			main.play_sfx("creak", pp, -12.0, randf_range(0.9, 1.2))
	for s in treib:  # Stämme treiben langsam im Kreis
		var a: float = t * 0.12 + float(s[3])
		var r: float = s[2]
		s[0].global_position = s[1] + Vector3(cos(a) * r, 0.12 + sin(t * 1.3 + float(s[3])) * 0.04, sin(a) * r)
		s[0].rotation = Vector3(sin(t * 0.9 + float(s[3])) * 0.05, -a, 0)
	for wi in wippen:  # Bambus-Wippe: füllt sich langsam, kippt, plätschert
		var pw: float = fmod(t + wi.global_position.x, 6.0)
		var alt: float = wi.rotation.x
		wi.rotation.x = lerpf(0.42, -0.5, smoothstep(5.0, 5.25, pw)) if pw < 5.6 else lerpf(-0.5, 0.42, smoothstep(5.6, 5.9, pw))
		if alt > 0.0 and wi.rotation.x <= 0.0 and wi.global_position.distance_to(pp) < 25.0:
			main.play_sfx("z_tropf", wi.global_position, -4.0, 0.7)
	for f in froesche:  # Frösche hüpfen ab und zu kurz hoch und quaken
		var ph: float = fmod(t * 0.35 + float(f[2]), 1.0)
		f[0].position = f[1] + Vector3(0, maxf(0.0, sin(ph * TAU * 4.0)) * 0.25 if ph < 0.12 else 0.0, 0)
		if ph < 0.004 and f[0].global_position.distance_to(pp) < 25.0:
			main.play_sfx("quak", f[0].global_position, -8.0, randf_range(0.9, 1.2))


func _physics_process(delta: float) -> void:
	if headless or not main.in_game or sprung_pilze.is_empty():
		return
	bounce_cd -= delta
	var pl: Node3D = main.local_player
	if bounce_cd > 0.0 or pl == null or not is_instance_valid(pl):
		return
	var pp := pl.global_position
	for sp in sprung_pilze:
		if not is_instance_valid(sp):
			continue
		var q: Vector3 = sp.global_position
		if Vector2(pp.x, pp.z).distance_to(Vector2(q.x, q.z)) < 1.3 and pp.y < q.y + 2.0 and pl.velocity.y <= 0.5:
			bounce_cd = 0.5
			pl.velocity.y = SPRUNG * (1.0 + 0.15 * main.u("pilzflug"))
			main.play_sfx("boing", null, -2.0, randf_range(0.75, 0.9))
			var cap: Node3D = sp.get_child(1)
			var tw := cap.create_tween()
			tw.tween_property(cap, "scale", Vector3(1.3, 0.55, 1.3), 0.07)
			tw.tween_property(cap, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC)
			return


## Wolkenwald: Glühwürmchen tanzen als Pfad vor dir her zum nächsten Moos-Riesenstamm (sonst den Waldweg entlang)
func _glueh_pfad(pp: Vector3, z: int) -> void:
	var __a := Time.get_ticks_usec()
	_x__glueh_pfad(pp, z)
	var __k := Time.get_ticks_usec() - __a
	if __k > 800 and "mt_log" in main: main.mt_log["  zonen._glueh_pfad"] = int(main.mt_log.get("  zonen._glueh_pfad", 0)) + __k


func _x__glueh_pfad(pp: Vector3, z: int) -> void:
	if glueh == null:
		return
	if z != 20:
		glueh.emitting = false
		return
	var ziel := Vector3.INF
	var k0 := Vector2i(floori(pp.x / CELL), floori(pp.z / CELL))
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var s := site(k0 + Vector2i(dx, dz))
			if not s.is_empty() and s[1] == "nebel" and (ziel == Vector3.INF or pp.distance_to(s[0]) < pp.distance_to(ziel)):
				ziel = s[0]
	var pts := PackedVector3Array()
	if ziel != Vector3.INF and main._flat(ziel - pp).length() > 6.0:
		var weg: Vector3 = main._flat(ziel - pp)
		var quer := weg.normalized().cross(Vector3.UP)
		var n := mini(int(weg.length() / 1.5), 60)
		for i in n:
			var t := (i + 2.0) / (n + 2.0)
			pts.append(main._flat(pp) + weg * t + quer * sin(t * 9.0) * 1.2 + Vector3(0, 1.1 + 0.4 * sin(i * 0.7), 0))
	else:
		var r: float = main._eucl_c(pp)
		var a0 := atan2(pp.z - main.CENTER.z, pp.x - main.CENTER.x)
		var best := 0
		var bd := 1e9
		for k in main.TRAILS:
			var d := absf(wrapf(a0 - main.trail_angle(k, r), -PI, PI)) * r
			if d < bd:
				bd = d
				best = k
		if bd > 60.0:
			glueh.emitting = false
			return
		var rr := r - 6.0
		while rr < r + 40.0:
			pts.append(_weg_punkt(best, rr) + Vector3(0, 1.1 + 0.4 * sin(rr), 0))
			rr += 1.5
	if pts.is_empty():
		glueh.emitting = false
		return
	glueh.emission_points = pts
	glueh.emitting = true


# ---------------------------------------------------------------- Stimmung: Licht, Nebel, Titel, Klang

## main._update_daylight, direkt nach welt2.licht
func licht(day: float) -> void:
	if root == null:
		return
	licht_ziel(main.licht_dt)
	nebel = s_extra * w
	if w <= 0.001:
		if nebel_vol:
			nebel_vol.visible = false
		return
	var e: Environment = main.env_res
	e.fog_light_color = e.fog_light_color.lerp(s_fog.lerp(Color(0.5, 0.6, 1.0), 0.35 * (1.0 - day)) * lerpf(0.26, 1.0, day), 0.75 * w)
	e.ambient_light_sky_contribution = lerpf(e.ambient_light_sky_contribution, 0.3, w)
	e.ambient_light_color = e.ambient_light_color.lerp(s_amb.lerp(Color(0.62, 0.7, 1.0), 0.5 * (1.0 - day)), w)
	e.ambient_light_energy = lerpf(e.ambient_light_energy, s_hell * lerpf(1.7 * s_nacht, 1.0, day), w)
	main.sun.light_color = main.sun.light_color * Color.WHITE.lerp(s_sun, w)
	if ueber_kronen > 0.0:  # das Licht ist für unten im Schatten gemacht, oben brannten die Kronen weiß aus
		e.ambient_light_energy *= lerpf(1.0, 0.3, ueber_kronen)
		main.sun.light_energy *= lerpf(1.0, 0.38, ueber_kronen)
	if nebel_vol:  # Wolkenwald: echtes Nebel-Volumen (nur mit volumetrischem Nebel, Qualität Mittel/Hoch)
		var dicht := w * clampf((s_extra - 0.01) / 0.012, 0.0, 1.0)
		nebel_vol.visible = e.volumetric_fog_enabled and dicht > 0.01 and main.local_player != null
		if nebel_vol.visible:
			nebel_vol.global_position = main.local_player.global_position + Vector3(0, 4, 0)
			(nebel_vol.material as FogMaterial).density = 0.05 * dicht


## Update 188: vor dem Alten Baum lichtet sich der Nebel, damit man sein Gesicht gut sieht. 1 = voller Nebel
func _lichtung() -> float:
	if ueber_kronen > 0.0:
		return 1.0 - ueber_kronen
	if zone_jetzt != 17 or main.draussen == null:
		return 1.0
	var b: Node3D = main.draussen.spaet.dinge[17].node
	return lerpf(0.1, 1.0, smoothstep(16.0, 42.0, b.global_position.distance_to(main.local_player.global_position))) if b else 1.0


## weicher Übergang zum Licht der Zone, in der man steht (Camp und Höhlen: normales Licht)
func licht_ziel(dt: float) -> void:
	var lp: Node3D = main.local_player
	var im_camp: bool = lp != null and is_instance_valid(lp) and main._dist_c(lp.global_position) < main.ZR[0]
	var li: Array = [] if im_camp else LICHT.get(zone_jetzt, [])
	if main.draussen and main.draussen.insel.winterlich():
		li = WINTER
	w = move_toward(w, 0.0 if li.is_empty() else 1.0, dt * 0.3)
	if li.is_empty():
		return
	var k := minf(1.0, dt * 0.35) if w > 0.3 else 1.0
	ueber_kronen = move_toward(ueber_kronen, 1.0 - main.draussen.spaet.dinge[20].klar() if main.draussen else 0.0, dt * 0.3)
	s_fog = s_fog.lerp(li[0], k)
	s_extra = lerpf(s_extra, li[1] * _lichtung(), k)
	s_amb = s_amb.lerp(li[2], k)
	s_hell = lerpf(s_hell, li[3], k)
	s_nacht = lerpf(s_nacht, 1.0 if li == WINTER else lerpf(1.0, NACHT.get(zone_jetzt, 1.0), 1.0 if main.netze.opengl else 0.25), k)
	s_sun = s_sun.lerp(li[4], k)


## Der Titel kommt erst im Wald: im Camp und auf den Inseln gibt es keine Zonen-Regel
func _zone_wechsel(z: int, im_wald: bool) -> void:
	var __a := Time.get_ticks_usec()
	_x__zone_wechsel(z, im_wald)
	var __k := Time.get_ticks_usec() - __a
	if __k > 800 and "mt_log" in main: main.mt_log["  zonen._zone_wechsel"] = int(main.mt_log.get("  zonen._zone_wechsel", 0)) + __k


func _x__zone_wechsel(z: int, im_wald: bool) -> void:
	var alt := zone_jetzt
	zone_jetzt = z
	var neu := z if im_wald else 0
	if neu == titel_z:
		return
	titel_z = neu
	if neu == 0:
		main.meld.zone_weg()
	if neu < 1 or alt == 0:
		return
	var jetzt := Time.get_ticks_msec() / 1000.0
	if jetzt < float(titel_cd.get(z, 0.0)):
		return  # am Rand hin und her: nicht dauernd
	titel_cd[z] = jetzt + (600.0 if z > 1 else INF)  # durch Zone 1 geht man bei jedem Weg aus dem Camp
	main.meld.zone(str(main.ZONES[z].name).to_upper(), main.draussen.wald.regel_text(z))  # Update 160: die Regel der Zone


## Einzelne Geräusche der frühen Zonen (13-24 stehen in STIMMUNG)
const AKZENT := ["vogel", "vogel", "vogel", "tropf", "vogel", "laub", "vogel", "tropf", "vogel", "wind", "frosch", "laub", "wind"]


## Grundgeräusch + leiser Klang-Teppich (hackgefuehl.gd blendet weich über), dazu ab und zu ein einzelnes Geräusch
func _klang(delta: float, pp: Vector3, z: int, in_hoehle: bool) -> void:
	var __a := Time.get_ticks_usec()
	_x__klang(delta, pp, z, in_hoehle)
	var __k := Time.get_ticks_usec() - __a
	if __k > 800 and "mt_log" in main: main.mt_log["  zonen._klang"] = int(main.mt_log.get("  zonen._klang", 0)) + __k


func _x__klang(delta: float, pp: Vector3, z: int, in_hoehle: bool) -> void:
	var st: Array = STIMMUNG.get(z, [])
	main.hg.ton.umgebung(delta, z, in_hoehle, st[2] if not st.is_empty() else [], 0.11 * w * main.klang_regler("bett_"))
	amb_t -= delta
	if amb_t > 0.0 or in_hoehle or (st.is_empty() and z >= AKZENT.size()) or (not st.is_empty() and w < 0.5):
		return
	amb_t = randf_range(5.0, 12.0)
	var art: String = AKZENT[z] if st.is_empty() else st[1]
	var nacht: bool = main.is_night()
	if nacht and art in ["vogel", "laub"]:
		art = "huhu" if randf() < 0.3 else "grille"
	var name: String = {"wind": "z_wind", "laub": "z_laub", "frosch": "quak", "grollen": "z_grollen", "kling": "z_kling",
		"summ": "z_summ", "tropf": "z_tropf", "vogel": "bird", "grille": "z_grille", "huhu": "huhu"}[art]
	var p := pp + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * randf_range(9, 20) + Vector3(0, randf_range(1, 6), 0)
	main.play_sfx(name, p, -12.0 if name != "z_wind" else -7.0, randf_range(0.85, 1.15))


## Kristall-Hain: jeder Hieb klingt (main.hit_fx)
func hieb(pos: Vector3) -> void:
	if headless or main.zone_at(pos) != 24:
		return
	kling_i = (kling_i + 1) % KLING.size()
	main.play_sfx("z_kling", pos, -3.0, KLING[kling_i] / KLING[0])


func _pad(akkord: Array) -> AudioStreamWAV:
	var rate := 22050
	var sek := 4.0
	var s := PackedFloat32Array()
	s.resize(int(rate * sek))
	for i in s.size():
		var t := float(i) / rate
		var v := 0.0
		for j in akkord.size():
			var f: float = round(float(akkord[j]) * sek) / sek  # ganze Schwingungen pro Schleife: kein Knacksen
			v += sin(TAU * f * t) * (0.6 + 0.4 * sin(TAU * t / sek + j * 1.7)) / (1.0 + j * 0.5)
		s[i] = v * 0.22
	var wav: AudioStreamWAV = main._wav(s, rate)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = s.size()
	return wav


# ---------------------------------------------------------------- Prüfen

## main._selftest
func selbsttest() -> Array:
	var f := []
	for z in GESICHT:
		if not STIMMUNG.has(z):
			f.append("zonen stimmung %d" % z)
	for z in range(13, 25):
		if not STIMMUNG.has(z):
			f.append("zonen stimmung fehlt %d" % z)
	for z in range(1, 26):
		if not LICHT.has(z):
			f.append("zonen licht fehlt %d" % z)
	var alt := [zone_jetzt, titel_z, titel_cd]
	titel_cd = {}
	zone_jetzt = 1
	titel_z = 0
	_zone_wechsel(1, false)
	if not titel_cd.is_empty():
		f.append("zonen: Titel im Camp")
	_zone_wechsel(1, true)
	_zone_wechsel(25, false)  # Insel
	if titel_cd.keys() != [1] or zone_jetzt != 25:
		f.append("zonen: Titel im Wald %s" % [titel_cd])
	if main.meld.schlange.any(func(d): return d.art == "zone") or main.meld.jetzt.get("art", "") == "zone" and main.meld.alter < main.meld.dauer():
		f.append("zonen: Wald-Titel steht noch im Camp")
	zone_jetzt = alt[0]
	titel_z = alt[1]
	titel_cd = alt[2]
	if str(main.ZONES[13].name) != "Bambusschlucht" or str(main.ZONES[24].name) != "Kristallhain":
		f.append("zonen namen")
	# ein Baum steht nie in einem Ort
	var i0 := -1
	for i in main.t_pos.size():
		if int(main.t_zone[i]) == 19:
			i0 = i
			break
	if i0 >= 0 and frei(main.tree_pos(i0), 1.0, false, 19, Vector2i(999999, 0)):
		f.append("zonen frei baum")
	# jede Landschaft hat Orte, und keiner überschneidet einen Baum (unabhängig nachgerechnet)
	var t0 := Time.get_ticks_msec()
	var n := zaehl_orte(false)
	for art in GESICHT.values() + BLICK.keys():
		if art is int and art == 1:  # Zone 1 hat keinen freien Fleck: Wald, Wege, Sägewerk und Baustellen füllen den Ring (24.12. jeden halben Meter geprüft)
			continue
		if int(n.get(art, 0)) < (3 if art is String else 1):
			f.append("zonen orte %s %d" % [art, int(n.get(art, 0))])
	for z in BLICK:
		if main.glb_mesh(BLICK_GLB, "Blick%d" % z) == null:
			f.append("blickfang fehlt %d" % z)
	print("ZONEN127 orte ", n, " ms ", Time.get_ticks_msec() - t0)
	if int(n.get("fehler", 0)) > 0:
		f.append("zonen ueberschneidung %d" % int(n["fehler"]))
	# einmal wirklich bauen (auch ohne Bild): jede Landschaft, Bewegung
	for art in GESICHT.values() + BLICK.keys():
		var o := ort_von(art) if art is String else ort_von("blick", art)
		if o.is_empty() or (not art is String and _besetzt(o[0])):  # da steht zufällig schon etwas, das ist erlaubt
			continue
		var bn := _bau_block(Vector2i(floori(o[0].x / CELL), floori(o[0].z / CELL)))
		if bn == null or bn.get_child_count() < 1:
			f.append("zonen bau %s" % [art])
		elif bn:
			_anim(0.1, o[0])
			bn.free()
		sprung_pilze.clear()
		bruecken.clear()
		treib.clear()
		froesche.clear()
		wippen.clear()
	if _pad(STIMMUNG[20][2]).data.size() < 1000:
		f.append("zonen pad")
	return f


## Alle Landmarken-Orte der Landschafts-Zonen zählen und gegen alle Bäume (rohe Suche) und Wege prüfen.
## laut = jede Überschneidung ausgeben (--u127check)
func zaehl_orte(laut: bool) -> Dictionary:
	var n := {"fehler": 0}
	var rmax: float = main.ZR[25]
	var kmax := int(ceil((rmax + absf(main.CENTER.z)) / CELL))
	for kx in range(-kmax, kmax + 1):
		for kz in range(-kmax, kmax + 1):
			var mitte := Vector3((kx + 0.5) * CELL, 0, (kz + 0.5) * CELL)
			var dc: float = main._dist_c(mitte)
			if dc < main.ZR[0] or dc > rmax:
				continue
			var s := site(Vector2i(kx, kz))
			if s.is_empty():
				continue
			var was = main.zone_at(s[0]) if s[1] == "blick" else s[1]
			n[was] = int(n.get(was, 0)) + 1
			for c in s[3]:
				var p: Vector3 = c[0]
				for zt in range(13, 25):
					for k in main.TRAILS:
						if main.draussen.wald.tor.ort(zt, k).origin.distance_to(p) < float(c[1]) + 3.3:
							n["fehler"] = int(n["fehler"]) + 1
							if laut:
								print("U127CHECK ort ", s[1], " ", p, " trifft tor ", zt)
				var bad := ""
				var k0 := Vector2i(floori(p.x / main.CHUNK), floori(p.z / main.CHUNK))
				for dx in range(-2, 3):
					for dz in range(-2, 3):
						for i in main.chunk_trees.get(k0 + Vector2i(dx, dz), PackedInt32Array()):
							if main.t_pos[i].distance_to(Vector2(p.x, p.z)) < float(c[1]) + main.tree_r(i):
								bad = "baum %d" % i
				if bad == "" and main._on_trail(p, float(c[1])):
					bad = "weg"
				if bad != "":
					n["fehler"] = int(n["fehler"]) + 1
					if laut:
						print("U127CHECK ort ", s[1], " ", p, " trifft ", bad)
	return n


## erster Ort einer Landschaft (Kontrollbilder --u127)
func ort_von(art: String, zone := 0) -> Array:
	if zone == 0:
		zone = GESICHT.find_key(art)
	var irgend := []
	var rmax: float = main.ZR[25]
	var kmax := int(ceil((rmax + absf(main.CENTER.z)) / CELL))
	for kx in range(-kmax, kmax + 1):
		for kz in range(-kmax, kmax + 1):
			var mitte := Vector3((kx + 0.5) * CELL, 0, (kz + 0.5) * CELL)
			if absi(main.zone_at(mitte) - zone) > 1:
				continue
			var s := site(Vector2i(kx, kz))
			if s.is_empty() or s[1] != art or main.zone_at(s[0]) != zone:
				continue
			if irgend.is_empty():
				irgend = s
			if [-3.0, -6.0].all(func(v): return _frei_pfosten(s[0] + Basis(Vector3.UP, s[2]) * Vector3(1.0, 0, v))):
				return s  # mit freiem Blick von vorn
	return irgend


# ---------------------------------------------------------------- Kontrollbilder: --zonenbilder oder --zonenbilder=2,7,16 (--nacht: nachts, --regenbild: im Regen)

## Zwei feste Blicke je Zone (hängen nur von Karte und Bäumen ab): auf dem Waldweg und zwischen den Stämmen
func bild_pose(z: int, art: String) -> Array:
	if art == "weg":
		for k in main.TRAILS:
			var r: float = main.ZR[z - 1] * 0.6
			while r < main.ZR[z] * 1.5 and main._dist_c(_weg_punkt(k, r)) < lerpf(main.ZR[z - 1], main.ZR[z], 0.3):
				r += 1.0
			var a := _weg_punkt(k, r)
			if main.zone_at(a) == z and not main._meadow(a) and not main._meadow(_weg_punkt(k, r + 14.0)):
				return [a, _weg_punkt(k, r + 14.0)]
		return []
	if art == "blick":  # der Blickfang der Zone, von vorn
		var o := ort_von(GESICHT.get(z, "blick"), z)
		return [] if o.is_empty() else [o[0] + Basis(Vector3.UP, o[2]) * Vector3(1.0, 0, -6.2 if not GESICHT.has(z) else -12.0), o[0]]
	var rng := RandomNumberGenerator.new()
	rng.seed = z * 77
	var best := []
	var bw := -1.0
	for n in 500:
		var p: Vector3 = main._polar(z, rng.randf() * TAU, rng.randf_range(0.3, 0.7))
		if main._meadow(p) or main._on_trail(p, 8.0) or not _frei_pfosten(p) or main._truck_spots(z).any(func(q): return q.distance_to(p) < 26.0):
			continue
		var nah := []
		var k0 := Vector2i(floori(p.x / CELL), floori(p.z / CELL))
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				for i in main.chunk_trees.get(k0 + Vector2i(dx, dz), PackedInt32Array()):
					if main.tree_pos(i).distance_to(p) < 22.0:
						nah.append(i)
		if nah.size() < 12 or nah.any(func(i): return main.tree_pos(i).distance_to(p) < main.tree_r(i) + 1.6):
			continue
		for w8 in 8:
			var d := Vector3(cos(w8 * TAU / 8.0), 0, sin(w8 * TAU / 8.0))
			var weit := 22.0
			for i in nah:
				var v: Vector3 = main.tree_pos(i) - p
				var l := v.dot(d)
				if l > 0.0 and (v - d * l).length() < main.tree_r(i) + 0.8:
					weit = minf(weit, l)
			if weit < 16.0 and weit > bw:  # am Ende der Sicht steht ein Baum
				bw = weit
				best = [p, p + d * 10.0]
	return best


## alles rund um p sofort bauen und die Zonen-Stimmung ohne Übergang setzen
func sofort(p: Vector3) -> void:
	main.build_all_near(p)
	var k0 := Vector2i(floori(p.x / CELL), floori(p.z / CELL))
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var k := k0 + Vector2i(dx, dz)
			if not main.plant_vis.has(k):
				main._plant_chunk(k)
			if not bloecke.has(k):
				bloecke[k] = _bau_block(k)


func posen() -> void:
	if "--feuerbild" in OS.get_cmdline_user_args():
		main.shot_posen.append(["feuer", _bild.bind([main.FIRE_POS + Vector3(3.6, 0, 3.0), main.FIRE_POS])])
		var vd: Vector3 = main._flat(main.CENTER - main.VULKAN_POS).normalized()
		main.shot_posen.append(["vulkan", func():  # von oben: eigene Kamera, am Boden verdecken ihn die Bäume
			_bild([main.VULKAN_POS + vd * (main.VULKAN_R + 6.0), main.VULKAN_POS])
			var cam := Camera3D.new()
			main.add_child(cam)
			cam.far = 900.0
			cam.look_at_from_position(main.VULKAN_POS + vd * 95.0 + Vector3(0, 78, 0), main.VULKAN_POS + Vector3(0, 66, 0))
			cam.make_current()])
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--zonenbilder"):
			continue
		var zl: Array = Array(a.substr(14).split(",")).map(func(x): return int(x)) if a.contains("=") else range(1, 26)
		for z in zl:
			for art in ["weg", "wald", "blick"]:
				var b := bild_pose(z, art)
				if b.is_empty():
					print("ZONENBILD keine Stelle ", z, " ", art)
					continue
				main.shot_posen.append(["z%02d_%s" % [z, art], _bild.bind(b)])


func _bild(b: Array) -> void:
	var args := OS.get_cmdline_user_args()
	main.prog["kap"] = {"n": 5, "wahl": {"0": 0, "1": 0, "2": 0, "3": 0}}  # sonst läuft ein Kapitel-Film ins Bild
	main.unlocked_zone = 25
	main.day_time = 0.97 if "--nacht" in args else 0.45
	for x in args:  # --jz=0..3: Jahreszeit
		if x.begins_with("--jz="):
			main.jz_force = int(x.substr(5))
	main.draussen.klima.force = "regen" if "--regenbild" in args else "trocken"
	main.world_event = "gewitter" if "--gewitterbild" in args else ("regen" if "--regenbild" in args else "")
	main.event_left = 999.0
	main._pose(b[0] + Vector3(0, 0.1, 0), b[1], 0.07)
	main.ui_root.visible = false
	sofort(b[0])
	main.unwetter.sofort(main.unwetter.ziel() if main.world_event != "" else [0.0, 0.0, 0.0])  # Runde 212: gleich mitten drin
	main.draussen.klima.nass_k = main.unwetter.regen
	for i in 12:
		zone_jetzt = main.zone_at(b[0])
		w = 0.0
		licht_ziel(10.0)
		main.welt2.deep = smoothstep(16.0, 23.0, float(zone_jetzt))
		await get_tree().process_frame
	print("ZAEHL z%02d draws=%d prims=%d objekte=%d" % [zone_jetzt, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)])
