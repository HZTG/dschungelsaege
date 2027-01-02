extends "res://zielmodul.gd"
## Update 224: Die Gärtnerei hat ein Eigenleben. Wächst etwas im Beet, schießt es alle paar Sekunden ein Stück hoch und wackelt nach. Vor dem Gewächshaus
## winken drei Blumen jedem zu, der kommt. Die vierte ist beleidigt: Sie dreht sich immer weg. Nur wenn sie meint, keiner merkt es, linst sie herüber.
## Nur zum Ansehen, jeder Rechner zeigt es für sich. garten.gd ruft wuchs() beim Pflanzen und Gießen.

const WINKE := [Vector3(-5.5, 0, -4.1), Vector3(-4.6, 0, -4.2), Vector3(-1.4, 0, -4.2)]
const ZICKE := Vector3(-0.5, 0, -4.1)
const PULS_S := 1.5
const HUHU := ["Huhu!", "Da bist du ja!", "Hallo! Hast du Wasser dabei?", "Ich bin gestern gewachsen. Siehst du es?", "Winke, winke!"]
const PFF := ["Pff.", "Mit dir rede ich nicht.", "Du weißt genau, warum.", "Ich bin gar nicht da.", "Die anderen winken. Ich nicht."]
const SORRY := ["Zu spät. Viel zu spät.", "Hm. Nein.", "Sag es noch mal. Aber mit mehr Gefühl.", "Ich überlege es mir. Bis nächstes Jahr."]

var blumen: Array = []       # [{n, kopf, arme, blase, gr}]
var zicke := {}
var puls := {}               # Beet -> Sekunden
var naechst := 3.0
var gruss_t := 1.0
var wer := 0
var zick_t := 0.0
var drehung := 0.0


func wuchs(i: int) -> void:
	puls[i] = PULS_S
	if not headless and i < fk.garten.pflanzen.size():
		main.play_sfx("quiek", fk.garten.pflanzen[i].n.global_position, -12.0, 1.7)


func _blume(ort: Vector3, art: String, hoch: float, gr: float) -> Dictionary:
	var n := Node3D.new()
	n.name = "Blume" + art
	fk.garten.node.add_child(n)
	n.position = ort
	n.scale = Vector3.ONE * gr
	fk.teil(n, "leben224", art + "Stiel", Vector3.ZERO)
	var d := {"n": n, "kopf": fk.teil(n, "leben224", art + "Kopf", Vector3(0, hoch, 0)), "arme": [], "gr": gr, "ruf": 0.0}
	if art == "Winke":
		for s in [1.0, -1.0]:
			var a: Node3D = fk.teil(n, "leben224", "WinkeArm", Vector3(0.02 * s, 0.46, 0))
			a.scale.x = s
			d.arme.append(a)
	for c in n.get_children():
		c.visibility_range_end = 55.0
	d["blase"] = fk.blase(n, hoch + 0.75)
	return d


func _sag(d: Dictionary, text: String, sek := 2.6) -> void:
	d.blase.text = tr(text)
	d.blase.visible = true
	d.ruf = sek


func _process(delta: float) -> void:
	if headless or main == null or not main.in_game or main.local_player == null or not is_instance_valid(fk.garten.node):
		return
	var g: Node3D = fk.garten.node
	if not fk.nah(g, 40.0) or not g.visible:
		return
	if zicke.is_empty() or not is_instance_valid(zicke.n):
		blumen = []
		for i in WINKE.size():
			blumen.append(_blume(WINKE[i], "Winke", 0.84, [1.0, 1.25, 1.1][i]))
		zicke = _blume(ZICKE, "Zicke", 0.71, 1.2)
	var t := Time.get_ticks_msec() * 0.001
	var ich: Vector3 = g.to_local(main.local_player.global_position)
	_beete(delta)
	for d in blumen + [zicke]:
		if d.ruf > 0.0:
			d.ruf -= delta
			d.blase.visible = d.ruf > 0.0
	gruss_t -= delta
	for i in blumen.size():
		var d: Dictionary = blumen[i]
		var v: Vector3 = ich - d.n.position
		v.y = 0.0
		var nah := v.length() < 8.0
		d.n.rotation.y = lerp_angle(d.n.rotation.y, clampf(atan2(-v.x, -v.z), -1.5, 1.5) if nah else 0.0, minf(1.0, delta * 3.0))
		d.n.rotation.z = 0.05 * sin(t * 1.7 + i * 2.0)
		d.kopf.rotation.z = 0.12 * sin(t * (3.0 if nah else 1.1) + i)
		for k in 2:  # eine winkt mit links, eine mit rechts, die mittlere mit beiden
			var winkt: bool = nah and (i == 1 or i % 2 == k or i == 2 and k == 1)
			var s := 1.0 if k == 0 else -1.0
			d.arme[k].rotation.z = lerpf(d.arme[k].rotation.z, s * (0.95 + 0.45 * sin(t * 9.0 + i * 1.3) if winkt else 0.12 * sin(t * 1.4 + i)), minf(1.0, delta * 9.0))
		if nah and gruss_t < 0.0 and i == wer % blumen.size():
			gruss_t = randf_range(9.0, 16.0)
			_sag(d, HUHU.pick_random())
			wer += 1
			break
	_beleidigt(delta, ich, t)


func _beete(delta: float) -> void:
	var drin: bool = fk.nah(fk.garten.node, 12.0)
	naechst -= delta
	if naechst < 0.0 and drin:
		naechst = randf_range(2.2, 4.5)
		var l := range(fk.garten.BEETE.size()).filter(func(i): return fk.garten.stand(i) > 0.0 and fk.garten.stand(i) < 1.0 and not puls.has(i))
		if not l.is_empty():
			wuchs(l.pick_random())
	for i in puls.keys():
		puls[i] -= delta
		var n: Node3D = fk.garten.pflanzen[i].n
		if puls[i] <= 0.0:
			puls.erase(i)
			n.scale = Vector3.ONE
			n.rotation.z = 0.0
			continue
		var k: float = 1.0 - puls[i] / PULS_S
		var h := sin(minf(k * 3.0, 1.0) * PI * 0.5) * (1.0 - smoothstep(0.3, 1.0, k)) * 0.55 + 0.1 * sin(k * 30.0) * (1.0 - k)  # hochschießen, nachfedern
		n.scale = Vector3(1.0 - h * 0.35, 1.0 + h, 1.0 - h * 0.35)
		n.rotation.z = 0.16 * sin(k * 24.0) * (1.0 - k)


## Immer mit dem Rücken zu dir. Bist du weiter weg und schaust nicht hin, linst sie über die Schulter
func _beleidigt(delta: float, ich: Vector3, t: float) -> void:
	var n: Node3D = zicke.n
	var v: Vector3 = ich - n.position
	v.y = 0.0
	var weit := v.length()
	var zu := atan2(-v.x, -v.z)
	var sieht: bool = fk.schaut(n.global_position + Vector3(0, 1.0, 0), 14.0, 0.8)
	var linst := weit > 3.5 and weit < 14.0 and not sieht
	var soll := zu + (0.25 if linst else PI)
	var vor := drehung
	drehung = lerp_angle(drehung, soll, minf(1.0, delta * (1.6 if linst else 11.0)))
	n.rotation.y = drehung
	zicke.kopf.rotation = Vector3(0.28 if not linst else 0.0, 0, 0.05 * sin(t * 2.0))   # Nase hoch
	zick_t -= delta
	if weit < 4.5 and zick_t < 0.0 and absf(angle_difference(vor, drehung)) > 0.01:
		zick_t = randf_range(7.0, 12.0)
		_sag(zicke, PFF.pick_random())
		main.play_sfx("quiek", n.global_position, -12.0, 0.8)


func target(_p: Vector3) -> Array:
	return ["sorry"] if not headless and not zicke.is_empty() and is_instance_valid(zicke.n) and fk.schaut(zicke.n.global_position + Vector3(0, 0.8, 0), 2.8, 0.88) else []


func prompt(_t: Array) -> String:
	return "[E] Entschuldigung sagen"


func use(_t: Array) -> void:
	fk.team.quatsch.sagen(main._my_id(), tr("Entschuldigung! Was auch immer es war."), 2.2)
	zick_t = 8.0
	get_tree().create_timer(1.6).timeout.connect(func():
		if is_instance_valid(zicke.get("n")):
			_sag(zicke, SORRY.pick_random(), 3.0))


func selbsttest() -> Array:
	var f := []
	for o in WINKE + [ZICKE]:
		if not fk.garten.PLATZ.has_point(o + Vector3(0, 0.5, 0)):
			f.append("gartenleben Blume steht nicht im Garten %s" % o)
	return f


func posen() -> void:
	var g: Node3D = fk.garten.node
	main.shot_posen.append(["garten_winken", func():
		main.day_time = 0.45
		main._pose(g.to_global(Vector3(-4.2, 0.1, -7.4)), g.to_global(Vector3(-4.0, 0.8, -4)), -0.05)
		await get_tree().create_timer(1.8).timeout])
	main.shot_posen.append(["garten_zicke", func():
		zick_t = 0.0
		main._pose(g.to_global(Vector3(0.2, 0.1, -6.3)), g.to_global(Vector3(-0.5, 0.8, -4.1)), -0.12)
		await get_tree().create_timer(0.7).timeout])
	main.shot_posen.append(["garten_wuchs", func():
		var b: Array = fk.garten.beete()
		for i in b.size():
			b[i] = {"start": fk.garten.jetzt() - fk.garten.WACHS * 0.55, "gegossen": false}
		main._pose(g.to_global(Vector3(-3.0, 0.1, -3.0)), g.to_global(Vector3(-3.0, 0.7, 0.0)), -0.2)
		await get_tree().create_timer(0.6).timeout
		for i in [0, 1, 2]:
			wuchs(i)
		await get_tree().create_timer(0.45).timeout])
