extends RefCounted
## Runde 208 (Adrian: "nicht die ganze map geladen wird während man spielt"): solange ich an der Notenbahn stehe, gehört der Rechner der Band.
## - Gezeichnet wird nur die Bühne und was dicht dahinter steht, der Rest verschwindet im Dunst.
## - Alles, was nicht zur Band gehört, rechnet reihum nur jedes TAKT-te Bild, dann mit der ganzen Zeit seit dem letzten Mal: auch beim Host bleibt nichts stehen.
## - Gespeichert wird erst nach dem Lied.

const WEIT := [44.0, 36.0]    # PC, Handy: so weit sieht man
const SCHATTEN := 14.0       # Handy: weiter weg werfen Dinge keinen Schatten
const TAKT := [3, 6]         # PC, Handy
const HIMMEL_S := 5.0        # so selten rechnet der Himmel neu
const SPEICHERN_MAX := 330.0  # länger wartet das Speichern auch auf ein Lied nicht (Sekunden)
const IMMER := [  # dazu alles, was mit "band" anfängt
	"jukebox.gd", "campmusik.gd", "musikanten.gd", "main.gd", "touch.gd", "player.gd", "ruckel.gd", "handytest.gd", "wachhund.gd", "menues.gd", "einladen.gd", ""]

var main: Node
var an := false
var himmel: Environment
var langsam: Array = []   # [Knoten, Zeit seit dem letzten Mal]
var nr := 0
var rest := 0.0


func start(cam: Camera3D) -> void:
	an = true
	var weit: float = WEIT[int(main.mobile)]
	cam.far = weit
	himmel = main.env_res.duplicate()
	himmel.fog_mode = Environment.FOG_MODE_DEPTH
	himmel.fog_depth_begin = weit * 0.68
	himmel.fog_depth_end = weit * 0.98
	himmel.fog_density = 1.0
	himmel.volumetric_fog_enabled = false
	cam.environment = himmel
	_farben()
	if main.mobile:
		Engine.physics_ticks_per_second = 30
		main.sun.directional_shadow_max_distance = minf(main.schatten_weit(), SCHATTEN)
	langsam = []
	for n: Node in main.find_children("*", "", true, false):
		if not n.get_script() or not n.is_processing() or not n.has_method("_process") or n.process_mode == Node.PROCESS_MODE_ALWAYS:  # was in der Pause läuft, darf nicht an der Band hängen
			continue
		var datei: String = (n.get_script() as Script).resource_path.get_file()
		if not datei.begins_with("band") and not datei in IMMER:
			n.set_process(false)
			langsam.append([n, 0.0])


func ende() -> void:
	if not an:
		return
	an = false
	if main.mobile:
		Engine.physics_ticks_per_second = 60
		main.sun.directional_shadow_max_distance = main.schatten_weit()
	for g in langsam:
		if is_instance_valid(g[0]):
			g[0].set_process(true)
	langsam = []


## Jedes Bild aus bandheld.gd: wer ist dran?
func tick(delta: float) -> void:
	if not an:
		return
	_farben()
	var takt: int = TAKT[int(main.mobile)]
	nr += 1
	for i in langsam.size():
		var g: Array = langsam[i]
		g[1] += delta
		if (i + nr) % takt == 0:
			if is_instance_valid(g[0]) and g[0].is_inside_tree() and g[0].can_process():
				g[0]._process(g[1])
			g[1] = 0.0


## Für main._process: ist main selbst dran? Dann mit so viel Zeit, sonst -1
func main_dran(delta: float) -> float:
	rest += delta
	if an and (nr + 1) % TAKT[int(main.mobile)] != 0:
		return -1.0
	var d := rest
	rest = 0.0
	return d


## Das Speichern hält das Bild kurz an: mitten im Lied wartet es
func wartet(seit: float) -> bool:
	return an and main.juke.playing and not main.juke.auto and seit < SPEICHERN_MAX


## Der Dunst endet in der Farbe des Himmels dicht über dem Horizont, da stehen die Dächer
func _farben() -> void:
	himmel.fog_light_color = main.sky_res.sky_horizon_color.lerp(main.sky_res.sky_top_color, 0.3)
	himmel.fog_light_energy = main.env_res.background_energy_multiplier
	himmel.fog_sky_affect = 0.0
	himmel.background_energy_multiplier = main.env_res.background_energy_multiplier
	himmel.ambient_light_color = main.env_res.ambient_light_color
	himmel.ambient_light_energy = main.env_res.ambient_light_energy
