extends Node
## w_7: Das Gesicht vom Mega-Baum lebt: Er blinzelt, schaut dir nach und verzieht bei jedem Schlag das Gesicht.
## Hängt als Kind an specials[0].face. Rechnet nur in der Nähe.

const NAH := 170.0
const AUA_S := 0.55
## je Schlag eine andere Grimasse: [Auge links, Auge rechts (Höhe), Mund breit, Mund hoch, Brauen]
const GRIMASSEN := [[0.18, 0.18, 1.0, 1.9, -0.25], [0.12, 1.15, 1.7, 0.45, 0.35], [1.25, 1.25, 0.8, 2.4, 0.5], [1.1, 0.15, 1.5, 0.9, -0.1]]

var main: Node
var r := 1.0               # Dicke des Stamms, alle Maße hängen daran
var augen: Array = []      # [[Weiß, Pupille, Braue], ...]
var mund: Node3D
var hp := -1.0
var aua := 0.0
var g: Array = GRIMASSEN[0]
var nr := 0
var zu := 0.0              # 1 = Lider ganz zu
var blinzel := 3.0
var blick := Vector3.FORWARD


func _ready() -> void:
	var k := get_parent().get_children().filter(func(x): return x is MeshInstance3D)
	augen = [k.slice(0, 3), k.slice(3, 6)]
	mund = k[6]


func _process(delta: float) -> void:
	var lp: Node3D = main.local_player
	var face: Node3D = get_parent()
	if lp == null or not main.specials.has(0) or lp.global_position.distance_to(face.global_position) > NAH:
		return
	var jetzt: float = main.specials[0].hp
	if hp >= 0.0 and jetzt < hp:
		schlag()
	hp = jetzt
	aua = maxf(0.0, aua - delta / AUA_S)
	blinzel -= delta
	if blinzel < 0.0:
		blinzel = randf_range(2.2, 6.0) if randf() > 0.2 else 0.3  # manchmal zweimal
	zu = clampf(1.0 - absf(blinzel - 0.09) / 0.09, 0.0, 1.0) if blinzel < 0.18 else 0.0
	var hin := (face.global_transform.affine_inverse() * (lp.global_position + Vector3(0, 1.6, 0))).normalized()
	hin = Vector3(clampf(hin.x, -0.75, 0.75), clampf(hin.y, -0.6, 0.5), -0.75).normalized()  # nie nach hinten
	blick = blick.lerp(hin, minf(1.0, delta * 4.0)).normalized()
	_stellen()


func schlag() -> void:
	nr = (nr + 1) % GRIMASSEN.size()
	g = GRIMASSEN[nr]
	aua = 1.0


func _stellen() -> void:
	var a := smoothstep(0.0, 0.6, aua)
	for i in 2:
		var sd := i * 2 - 1
		var hoch := lerpf(1.0, g[i], a) * (1.0 - 0.92 * zu)
		var mitte := Vector3(r * 0.32 * sd, 0, 0)
		augen[i][0].scale = Vector3(1.0, hoch, 1.0)
		augen[i][1].position = mitte + blick * Vector3(1, hoch, 1) * r * 0.21
		augen[i][1].scale = Vector3(1.0, clampf(hoch, 0.1, 1.0), 1.0)
		augen[i][2].position.y = r * (0.36 + 0.1 * a * g[4] - 0.08 * zu)
		augen[i][2].rotation.z = (0.3 - 0.7 * a * g[4]) * sd
	mund.scale = Vector3(1.4 * lerpf(1.0, g[2], a), 0.6 * lerpf(1.0, g[3], a), 1.0)
