extends "res://spaetort.gd"
## Runde 219, Zone 17: vier Krähen im Aschewald nehmen Abschied von einem Butterbrot. Sehr feierlich, sehr traurig. Man sagt drei nette Sätze,
## alle heulen, und in der Schweigeminute frisst die Witwe es auf. Beim nächsten Mal ist der Keks dran, dann die Wurst ...

const PLATZ := AABB(Vector3(-3.3, 0, -2.6), Vector3(6.6, 2.6, 5.0))
const WER := ["BERND,\ndem Butterbrot", "KEKSI,\ndem Keks", "WILMA,\nder Wurst", "FANNI,\ndem Pfannkuchen", "GUSTAV,\nder Gurke"]
const NETT := [["Er war immer so gut belegt.", "Er lag nie auf der falschen Seite.", "Er hatte einen weichen Kern."], ["Er war manchmal krümelig, aber nie gemein.", "Er hatte Ecken und Kanten. Also: Er war rund.", "Mit Milch war er ein anderer Keks."],
	["Sie hatte zwei Enden und immer gute Laune.", "Es ging bei ihr um die Wurst.", "Sie war nie beleidigt. Nur Leberwurst."], ["Er war flach, aber nie langweilig.", "Er sah das Leben von beiden Seiten.", "Er hat sich immer schnell gewendet."],
	["Sie blieb cool. Sie war ja im Kühlschrank.", "Ihr war nichts zu sauer.", "Sie wuchs mir ans Herz. Und am Zaun."]]
const SCHLUCHZ := ["Buhuuu! Er war erst DREI Tage alt!", "Schnief. Hat jemand ein Taschentuch? Oder Senf?", "Wie wahr! Wie wahr! Krah!"]
const AUSREDE := ["Was? Er hätte es so gewollt!", "Ich trage ihn jetzt … in mir.", "Das nennt man Trauerkloß. Da isst man eben.", "Ich war das nicht. Das war … der Wind. Mmh, leckerer Wind."]

var vogel: Array = []
var toter: MeshInstance3D
var tafel_: Label3D


func _init() -> void:
	_spaet("kraehen", 17, 4.0, "Trauerfeier für ein Butterbrot", "Lumi: Vier Krähen in Schwarz. Und alle weinen. Leise jetzt, zieh die Mütze ab.")
	bote_ = ["kraehe", "br_frau", 1.1, "Krah! Bist du auch zur Trauerfeier eingeladen? Es gibt … Butterbrot. Also: gab."]
	schritte = 4
	pause = 3.6
	ende_s = 12.5
	fokus = Vector3(0, 0.9, -0.2)
	danke = "Die Krähen teilen das Trauergeld mit dir."


func bauen_() -> void:
	vogel = []
	fest("d_altar")
	toter = teil("d_toter_%d" % (x("n") % WER.size()), Vector3(0, 0.92, 0), null, 1.25, 0.5)
	for i in 4:   # 0 Witwe, 1 Redner, 2 und 3 Verwandtschaft
		var p: Vector3 = [Vector3(1.75, 0, 0.35), Vector3(0.0, 0, 1.45), Vector3(-1.75, 0, 0.35), Vector3(-1.15, 0, 1.35)][i]
		var w := tier("kraehe", p, atan2(p.x, p.z - 0.2) * 0.75, [1.05, 1.15, 0.95, 0.8][i], ["br_oma", "br_opa", "br_frau", "br_kind"][i], [1.0, 0.9, 1.1, 1.3][i])
		w.was = "traurig"
		if i < 2:
			w.k.get_child(0).mesh = MODELL.fest([["t_kraehe_kopf", Transform3D()], [["d_schleier", "d_zylinder"][i], Transform3D(Basis(), Vector3(0, 0.52, 0))]])
			w.hut = 2.0
		vogel.append(w)
	tafel_ = tafel("", Vector3(-2.75, 0, -0.9), 0.5, false, 30)
	saeule(0.7, 0.9)
	_tafel()


func _tafel() -> void:
	tafel_.text = tr("WIR NEHMEN\nABSCHIED VON\n") + tr(WER[x("n") % WER.size()])


func wort(st: int) -> String:
	return "Etwas Nettes sagen" if st < 3 else "Eine Schweigeminute halten"


func schritt(st: int, n: int, s: int, _i: int) -> void:
	spieler_sagt(s, NETT[n % NETT.size()][st - 1], 2.0)
	spaeter(1.9, func():
		var w: Dictionary = vogel[[2, 3, 0][st - 1]]
		for v in vogel:
			v.was = "heult"
		rede(w, SCHLUCHZ[st - 1], 2.2)
		ton("quak", w.p, 0.0, 0.6)
		for v in vogel:
			spritz(v.p + Vector3(0, 1.3, -0.2), Color(0.45, 0.7, 1.0), 8))
	spaeter(4.4, func():
		for v in vogel:
			v.was = "traurig")


func ende(n: int, _s: int, _i: int) -> void:
	var witwe: Dictionary = vogel[0]
	for v in vogel:
		v.was = "schlaf"
	rede(vogel[1], "Wir schweigen. Augen zu. Alle. ALLE, Tante Krah!", 2.6)
	spaeter(3.0, func():
		witwe.was = "haende"
		witwe.neig = Vector3(-0.2, 0.5, 0)
		wurf(toter, _oben(witwe) + Vector3(-0.35, -0.75, -0.35), 0.5, 0.7))
	for k in 3:
		spaeter(4.0 + 0.45 * k, func():
			ton("biss", witwe.p, 2.0, 0.9 + 0.1 * k)
			toter.scale = Vector3.ONE * 1.25 * (0.7 - 0.25 * k)
			main.chips(wo(_oben(witwe) + Vector3(-0.35, -0.75, -0.35)), Color(0.85, 0.62, 0.3), 8))
	spaeter(5.4, func():
		toter.visible = false
		ton("schluck", witwe.p, 4.0, 0.8)
		for i in [1, 2, 3]:
			vogel[i].was = "steht"

			vogel[i].neig = Vector3(0, [0.0, -1.0, -1.3, -1.2][i], 0)
		sagen("…", Vector3(0, 2.4, 1.4), 1.4))
	spaeter(7.0, func():
		witwe.was = "schaemt"
		rede(witwe, AUSREDE[n % AUSREDE.size()], 2.8))
	spaeter(9.8, func():
		rede(vogel[3], "Nächstes Mal bin ICH die Witwe!", 2.4)
		vogel[3].was = "wut")
	spaeter(12.0, func():
		for v in vogel:
			v.was = "traurig"
			v.neig = Vector3.ZERO
		toter.mesh = MODELL.netz("d_toter_%d" % ((n + 1) % WER.size()))
		toter.position = Vector3(0, 0.92, 0)
		toter.scale = Vector3.ONE * 1.25
		toter.visible = true
		pop(toter)
		ton("glocke", Vector3.ZERO, -4.0, 0.7)
		_tafel())


func plaudern() -> void:
	rede(vogel[randi() % 4], ["Pst! Mütze ab!", "Er sah so friedlich aus. Und so lecker.", "Ich bin nur wegen dem Buffet hier. Ach so. ER ist das Buffet.", "Wir tragen immer Schwarz. Heute passt es wenigstens."][randi() % 4], 3.6)
