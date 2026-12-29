extends Label3D
## Update 217: Waschbären reden nicht, sie halten Schilder hoch. Ein Brett am Stiel mit dicker Schrift, das sich immer zur Kamera dreht und
## von weitem etwas größer wird. Zu benutzen wie eine Sprechblase (funktionen.blase): text und visible setzen, den Rest macht das Schild.
## Es bekommt keine Stimme (brabbeln.gd), nur ein "Klack" beim Hochhalten.

const BREIT := 660.0         # Bildpunkte bis zum Umbruch
const PX := 0.0031
const STIEL := 0.86
const GROSS := 2.1           # höchstens so viel größer, wenn man weit weg steht
const NACHBAR := 5.0         # so nah halten nie zwei gleichzeitig ein großes Schild hoch
static var _offen: Array = []   # sichtbare Schilder, das neueste zuletzt
static var _creme: StandardMaterial3D
static var _holz: StandardMaterial3D

var main: Node
var hand := Vector3.ZERO      # hier hält es die Pfote
var kopfueber := false        # Dieter
var brett: MeshInstance3D
var rand: MeshInstance3D
var stiel: MeshInstance3D
var _alt := ""
var _hoch := 0.4
var _auf := 0.0               # 0..1 klappt hoch
var _voll := 1.0              # 0 = gesenkt, weil daneben jemand Neueres sagt


static func neu(m: Node, eltern: Node3D, pfote: Vector3) -> Label3D:
	var s: Label3D = load("res://waschschild.gd").new()
	s.main = m
	s.hand = pfote
	s.position = pfote
	s.visible = false
	s.set_meta("schrift_frei", true)
	eltern.add_child(s)
	return s


func _init() -> void:
	font_size = 68
	pixel_size = PX
	width = BREIT
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	modulate = Color(0.16, 0.08, 0.03)
	outline_size = 0
	double_sided = false
	line_spacing = -8.0
	visibility_range_end = 46.0


func _ready() -> void:
	font = main.font_bold
	if _creme == null:
		_creme = StandardMaterial3D.new()
		_creme.albedo_color = Color(0.99, 0.94, 0.8)
		_creme.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED   # auch nachts lesbar
		_holz = StandardMaterial3D.new()
		_holz.albedo_color = Color(0.5, 0.3, 0.14)
		_holz.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	brett = _kasten(_creme)
	rand = _kasten(_holz)
	stiel = _kasten(_holz)
	set_process(false)


func _kasten(m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = BoxMesh.new()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 46.0
	add_child(mi)
	return mi


func _notification(was: int) -> void:
	if was == NOTIFICATION_VISIBILITY_CHANGED and brett:
		var an := is_visible_in_tree()
		if an and not is_processing():
			_auf = 0.0
			_alt = ""
		_offen.erase(self)
		if an:
			_offen.append(self)
		set_process(an)
	elif was == NOTIFICATION_EXIT_TREE:
		_offen.erase(self)


## Hält gleich daneben jemand ein neueres Schild hoch?
func _ueberholt() -> bool:
	for i in range(_offen.size() - 1, -1, -1):
		var o: Node3D = _offen[i]
		if o == self:
			return false
		if o.global_position.distance_to(global_position) < NACHBAR:
			return true
	return false


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	if text != _alt:
		_passend()
		_offen.erase(self)
		_offen.append(self)
	_voll = move_toward(_voll, 0.0 if _ueberholt() else 1.0, delta * 5.0)
	_auf = minf(1.0, _auf + delta * 5.0)
	var zu := cam.global_position - global_position
	var gr := clampf(Vector2(zu.x, zu.z).length() / 6.0, 0.6, GROSS) * lerpf(0.25, 1.0, _voll) * (0.3 + 0.7 * ease(_auf, 0.4))
	position = hand + Vector3(0, (STIEL + _hoch * 0.5) * gr, 0)
	global_basis = Basis.from_euler(Vector3(0, atan2(zu.x, zu.z), PI if kopfueber else 0.05 * sin(Time.get_ticks_msec() * 0.003))).scaled(Vector3.ONE * gr)


## Brett so groß wie der Text
func _passend() -> void:
	_alt = text
	var g := get_aabb().size
	_hoch = maxf(g.y + 0.14, 0.34)
	var b := maxf(g.x + 0.2, 0.5)
	(brett.mesh as BoxMesh).size = Vector3(b, _hoch, 0.03)
	brett.position.z = -0.02
	(rand.mesh as BoxMesh).size = Vector3(b + 0.09, _hoch + 0.09, 0.03)
	rand.position.z = -0.035
	(stiel.mesh as BoxMesh).size = Vector3(0.055, STIEL + 0.15, 0.03)
	stiel.position = Vector3(0, (_hoch + STIEL) * (0.5 if kopfueber else -0.5), -0.04)
	main.play_sfx("klack", global_position, -10.0, 1.25)
