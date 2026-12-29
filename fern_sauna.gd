extends "res://spaetort.gd"
## Runde 219, Zone 16: Salamander Sigi hat am Vulkan eine Sauna. Vier Aufgüsse, jeder riecht schlimmer. Die Gäste werden roter und roter,
## beim fünften rennen alle auf einmal hinaus und hüpfen in den Zuber mit Eiswasser. Jedes Mal gibt es eine andere Duft-Sorte.

const PLATZ := AABB(Vector3(-3.3, 0, -3.7), Vector3(6.8, 3.4, 6.6))
const DUFT := ["Zwiebel und Tanne", "Alte Socke", "Nasser Hund", "Käsefuß mit Minze", "Opas Bart", "Gurke auf Gummi"]
const GAESTE := ["Ist das schon heiß oder bin ich das?", "Ich schwitze an Stellen, die ich gar nicht kenne.", "Wer zuerst rausgeht, ist ein Weichei! … Also du zuerst?", "Ich glaube, ich bin jetzt gar."]
const ZUBER := Vector3(-1.9, 0, -2.4)

var sigi: Dictionary
var gast: Array = []
var saeule_: MeshInstance3D
var rot: StandardMaterial3D
var kelle: Node3D


func _init() -> void:
	_spaet("sauna", 16, 4.6, "Sigis Vulkan-Sauna", "Lumi: Puh! Da vorne sitzen welche freiwillig im Dampf. In Handtüchern. Und einer schimpft über Zugluft.")
	bote_ = ["frosch", "br_verschlafen", 1.4, "Puh! Ich lüfte nur kurz mein Handtuch. Kommst du mit schwitzen?"]
	schritte = 5
	pause = 3.0
	ende_s = 11.0
	reich = 4.4
	fokus = Vector3(1.2, 1.2, -0.6)
	danke = "Sigi reicht dir ein frisches Handtuch. Darin eingewickelt ist etwas."


func bauen_() -> void:
	gast = []
	fest("d_sauna")
	fest("d_zuber", ZUBER)
	sigi = tier("sala", Vector3(0.85, 0.24, -0.25), 0.25, 1.1, "br_mann", 1.1)
	sigi.was = "stolz"
	kelle = teil("d_kelle", Vector3(0, -0.5, -0.1), sigi.ar)
	gast.append(tier("frosch", Vector3(-1.15, 0.45, 1.2), 0.0, 1.0, "br_verschlafen", 1.4))
	gast.append(tier("schwein", Vector3(0.1, 0.45, 1.2), 0.0, 1.05, "br_brummig", 1.2))
	saeule_ = teil("d_fuellung", Vector3(-1.75, 1.22, 1.79))
	rot = StandardMaterial3D.new()
	rot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rot.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tafel("SAUNA\nbitte leise\nleiden", Vector3(2.9, 0, -1.6), -0.45, false, 34)
	saeule(1.0, 0.8, ZUBER)
	planke(Vector3(5.0, 0.24, 3.0), Vector3(0, 0.12, 0.6))
	planke(Vector3(5.0, 2.8, 0.3), Vector3(0, 1.4, 2.0))
	for s in [-1.0, 1.0]:
		planke(Vector3(0.3, 1.5, 1.9), Vector3(2.45 * s, 0.9, 1.05))
	_hitze(x("s"))


func _hitze(st: int) -> void:
	saeule_.scale.y = 0.15 + 0.23 * st
	rot.albedo_color = Color(1.0, 0.1, 0.05, 0.13 * st)
	for g in gast:
		g.was = "steht" if st < 2 else ("traurig" if st < 4 else "zappelt")
		for m in [g.k.get_child(0), g.rumpf]:
			m.material_overlay = rot if st > 0 else null


func wort(st: int) -> String:
	return ["Wasser auf die Steine gießen", "Noch einen Aufguss machen", "Noch heißer machen", "Noch VIEL heißer machen", "Den allerletzten Aufguss wagen"][st]


func _guss(st: int) -> void:
	sigi.was = "zeigt"
	ton("platsch", Vector3(1.5, 1, -0.3), -2.0)
	spaeter(0.35, func():
		ton("zisch", Vector3(1.5, 1, -0.3), 2.0)
		ton("dampf", Vector3(1.5, 1, -0.3), 0.0)
		wolken(Vector3(1.4, 1.1, -0.2), 3 + st, 0.5, 0.5 + 0.12 * st)
		_hitze(st))


func schritt(st: int, n: int, _s: int, _i: int) -> void:
	_guss(st)
	rede(sigi, tr("Heute für Sie: %s!") % tr(DUFT[n % DUFT.size()]) if st == 1 else ["Und wedeln! Wedeln! Wer stöhnt, kriegt noch eine Kelle.", "92 Grad. Das nennen wir hier Frühling.", "Jetzt bitte nicht mehr hinsetzen. Man klebt fest."][st - 2], 1.9)
	spaeter(1.9, func():
		sigi.was = "stolz"
		rede(gast[st % 2], GAESTE[st - 1], 2.4))


func ende(n: int, s: int, _i: int) -> void:
	_guss(5)
	wolken(Vector3(-0.4, 1.0, 0.4), 6, 1.6, 0.9)
	spaeter(1.0, func():
		rede(gast[1], "HEISS! HEISS! HEISSSSS! RAUS HIER!", 2.0)
		ton("quiek", Vector3.ZERO, 3.0, 0.9)
		if s == main._my_id():
			hopp(6.0, Vector3(0, 0, -3.0)))
	for i in 2:
		var g: Dictionary = gast[i]
		spaeter(1.5 + 0.7 * i, func():
			g.was = "jubel"
			huepf(g, Vector3(0.2 - 1.2 * i, 0.24, -0.9), 0.7, 0.45, func():
				huepf(g, ZUBER + Vector3(0.35 - 0.7 * i, 0.12, 0.0), 1.9, 0.7, func():
					ton("platsch", ZUBER, 5.0, 0.8 + 0.2 * i)
					spritz(ZUBER + Vector3(0, 0.8, 0), Color(0.55, 0.85, 1.0), 36)
					wolken(ZUBER + Vector3(0, 0.8, 0), 3, 0.5, 0.45)
					rot.albedo_color.a = 0.0
					g.was = "steht")))
	spaeter(4.3, func():
		rede(gast[0], "K-k-k-kalt! Schnell wieder rein!", 2.4)
		for g in gast:
			g.was = "zappelt")
	spaeter(6.8, func():
		rede(sigi, ["Fünf Sterne. Einer pro Schweißfuß.", "Gäste gibt es! Erst rein, dann raus, dann rein. Wie die Türen!", "Der Nächste bitte! Handtücher sind hinten. Oder an mir."][n % 3], 3.2)
		for i in 2:
			huepf(gast[i], Vector3(-1.15 + 1.25 * i, 0.45, 1.2), 1.6, 0.9)
		_hitze(0))


func plaudern() -> void:
	if randf() < 0.5:
		rede(sigi, ["Tür zu! Es gibt keine? Dann denk dir eine und mach sie zu!", "Schuhe aus, Bart aus, Axt aus!", "Der Vulkan heizt umsonst. Nur manchmal zu viel."][randi() % 3], 3.4)
	else:
		rede(gast[randi() % 2], ["Mein Handtuch rutscht. Tu so, als wäre nichts.", "Ich bin nur zum Abnehmen hier. Zum Hut-Abnehmen.", "Pssst. Hier wird geschwiegen. Sag ich jetzt schon zum neunten Mal."][randi() % 3], 3.4)
