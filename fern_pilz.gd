extends "res://fernort.gd"
## Zone 19: Hatschi, ein Riesenpilz mit Schnupfen. Dreimal an der Nase kitzeln (gern zu mehreren), er holt tief Luft und niest.
## Wer davor steht, fliegt im hohen Bogen weg und leuchtet eine Weile (Wirkung der Glüh-Limo). Jeder Nieser zündet eine der sieben Lampen an.
## Stand: prog.fern.hatschi {n: Lampen}

const PLATZ := AABB(Vector3(-5.2, 0, -6.4), Vector3(10.4, 7.0, 11.4))
const NASE := Vector3(0, 1.62, -1.15)
const NOETIG := 3
const LAMPEN := 7
const LUFT_S := 1.5
const WEIT := 9.0
const SAGT := ["Ha... ha...", "Nicht... die Nase!", "HATSCHIII!", "Danke. Jetzt geht es wieder.", "Gesundheit sagt hier nie einer."]

var kitzel := 0
var kitzel_t := 0.0           # Host: dann vergisst er das Kitzeln wieder
var niest := -1.0
var frei_ab := 0.0            # Host
var leib: Node3D
var hut: Node3D
var nase: Node3D
var mund: Node3D
var augen: Array = []
var lider: Array = []
var lampen: Array = []        # [aus, an]
var lichter: Array = []


func _init() -> void:
	_fern("hatschi", 19, 5.2, "Niesepilz Hatschi", "Lumi: Hast du das gehört? Da vorne schnieft jemand. Und der Jemand ist ein Pilz!")


func aufbau() -> void:
	fern("HatschiBoden")
	leib = gelenk(Vector3.ZERO)
	fern("HatschiStiel", Vector3.ZERO, leib)
	hut = gelenk(Vector3(0, 3.2, 0), leib)
	fern("HatschiHut", Vector3.ZERO, hut)
	nase = gelenk(Vector3(0, 1.62, -1.05), leib)
	fern("HatschiNase", Vector3.ZERO, nase)
	mund = gelenk(Vector3(0, 0.95, -1.12), leib)
	fern("HatschiMund", Vector3.ZERO, mund)
	augen = []
	lider = []
	for s in [-1.0, 1.0]:
		augen.append(fern("HatschiAuge", Vector3(0.4 * s, 2.15, -0.98), leib))
		var l := fern("HatschiLid", Vector3(0.4 * s, 2.15, -0.98), leib)
		lider.append(l)
	lampen = []
	lichter = []
	for i in LAMPEN:
		var w := deg_to_rad(55.0 + 250.0 * i / (LAMPEN - 1))
		var p := Vector3(sin(w) * 3.6, 0, -cos(w) * 3.6)
		var gr := 1.0 + 0.35 * (i % 3)
		lampen.append([fern("HatschiLampe0", p, null, gr), fern("HatschiLampe1", p, null, gr)])
		if i % 3 == 0:
			var l := OmniLight3D.new()
			l.light_color = Color(0.5, 0.9, 1.0)
			l.light_energy = 1.6
			l.omni_range = 7.0
			l.position = p + Vector3(0, 1.8, 0)
			l.distance_fade_enabled = true
			l.distance_fade_begin = 45.0
			l.visible = false
			drin.add_child(l)
			lichter.append(l)
	saeule(1.35, 3.2)
	_lampen()


func _lampen() -> void:
	for i in LAMPEN:
		lampen[i][0].visible = i >= x("n")
		lampen[i][1].visible = i < x("n")
	for i in lichter.size():
		lichter[i].visible = i * 3 < x("n") and main.is_night()


func bild(delta: float) -> void:
	_lampen()
	var atem := sin(uhr * 1.5)
	var dick := 0.0
	var kipp := 0.0
	var auf := 0.25 + 0.05 * atem
	var zu := 0.55
	if niest >= 0.0:
		niest += delta
		var h := smoothstep(0.0, LUFT_S, niest)
		if niest < LUFT_S:
			dick = 0.16 * h
			kipp = 0.2 * h
			auf = 0.3 + 0.7 * h
			zu = 0.5 + 0.5 * h
		else:
			var r := niest - LUFT_S
			dick = -0.12 * exp(-r * 3.0) * cos(r * 12.0)
			kipp = -0.32 * exp(-r * 2.4) * cos(r * 5.0)
			auf = 1.3 * exp(-r * 2.0) + 0.2
			zu = 1.0 if r < 0.7 else 0.0
			if r > 2.6:
				niest = -1.0
	leib.scale = Vector3(1.0 + dick, 1.0 + 0.012 * atem - dick * 0.5, 1.0 + dick)
	leib.rotation.x = kipp
	hut.rotation.x = kipp * 0.5
	hut.rotation.z = sin(uhr * 0.8) * 0.03
	mund.scale = Vector3(0.8 + auf * 0.6, auf, 1.0)
	var hin := naechster(12.0)
	for i in 2:
		lider[i].rotation.x = lerpf(-1.2, 0.35, zu)   # 1 = zu
		if hin != Vector3.INF:
			augen[i].rotation.y = lerp_angle(augen[i].rotation.y, clampf(atan2(-hin.x, -hin.z), -0.5, 0.5), minf(1.0, delta * 4.0))


func host(delta: float) -> void:
	kitzel_t -= delta
	if kitzel > 0 and kitzel_t <= 0.0:
		kitzel = 0


func tat(_s: int, _i: int) -> void:
	if uhr < frei_ab:
		return
	kitzel += 1
	kitzel_t = 6.0
	if kitzel < NOETIG:
		melde("kitzel", [kitzel])
		return
	kitzel = 0
	frei_ab = uhr + LUFT_S + 3.0
	melde("niesen")
	get_tree().create_timer(LUFT_S).timeout.connect(_geniest)


func _geniest() -> void:
	if not main.in_game or node == null:
		return
	var da := leute(WEIT)
	for p in da:
		if _davor(node.global_transform.affine_inverse() * p.global_position):
			fk.buff(p.peer_id, "leucht", 60.0)
	if x("n") < LAMPEN:
		merke("n", x("n") + 1)
		if x("n") == LAMPEN:
			main._send_team(0, "Alle sieben Lampen brennen! Hatschi hat den Schnupfen fast weggeniest.")
	lohn(da, "pilz", 2, "Hatschi sagt danke. Beim Niesen ist etwas aus seinem Hut gefallen.")


## Steht jemand da, wo er hinniest?
func _davor(p: Vector3) -> bool:
	return Vector2(p.x, p.z).length() < WEIT and absf(atan2(p.x, -p.z)) < 1.25


func fx(was: String, d: Array) -> void:
	match was:
		"kitzel":
			ton("kicher", NASE, 0.0, 0.7)
			pop(nase, 0.35)
			sagen(SAGT[clampi(int(d[0]) - 1, 0, 1)], Vector3(0, 5.6, -1.6), 2.6)
		"niesen":
			niest = 0.0
			ton("ziehen", NASE, 4.0, 0.5)
			sagen("Haaa... haaaa...", Vector3(0, 5.6, -1.6), LUFT_S)
			spaeter(LUFT_S, func():
				ton("pusten", NASE, 6.0, 1.3)
				ton("bumm", NASE, -2.0, 1.5)
				sagen("HATSCHIII!", Vector3(0, 5.6, -1.6), 1.8)
				for k in 12:
					var w := (k - 5.5) * 0.17
					main.chips(wo(Vector3(sin(w), 0, -cos(w)) * (2.6 + (k % 4) * 1.7) + Vector3(0, 1.3, 0)), [Color(0.5, 0.95, 1.0), Color(1.0, 0.65, 0.95), Color(0.7, 1.0, 0.5)][k % 3], 9)
				var l := ich_hier()
				if _davor(l) and l.y < 4.0:
					hopp(11.0, Vector3(l.x, 0, l.z).normalized() * 17.0)
				spaeter(2.2, func(): sagen(SAGT[3 + randi() % 2], Vector3(0, 5.6, -1.6), 3.0)))


func target(_p: Vector3) -> Array:
	return ["nase"] if drin and niest < 0.0 and fk.schaut(wo(NASE), 4.2, 0.7) else []


func prompt(_t: Array) -> String:
	return "[E] Hatschi an der Nase kitzeln"


func use(_t: Array) -> void:
	will()


func probe() -> Array:
	var f := []
	frei_ab = 0.0
	for k in NOETIG:
		tat(1, 0)
	if frei_ab <= uhr or kitzel != 0:
		f.append("hatschi niest nicht")
	main.local_player.global_position = wo(Vector3(0, 0, -4))
	_geniest()
	if x("n") < 1 or not main._srv_buff(1, "leucht"):
		f.append("hatschi: keine Lampe oder kein Leuchten")
	main.buffs.get(1, {}).erase("leucht")
	frei_ab = 0.0
	return f


func bilder() -> Array:
	return [["hatschi", Vector3(2.6, 0.2, -8.6), Vector3(0, 2.4, 0), 0.45, Callable()], ["hatschi_nacht", Vector3(-3.0, 0.2, -9.0), Vector3(0, 2.4, 0), 0.0, func():
			merke("n", LAMPEN)
			await get_tree().create_timer(0.5).timeout],
		["hatschi_niest", Vector3(5.8, 0.2, -7.0), Vector3(0, 2.2, -1.4), 0.45, func():
			fx("niesen", [])
			await get_tree().create_timer(1.62).timeout]]
