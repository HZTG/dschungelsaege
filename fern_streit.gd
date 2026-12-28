extends "res://fernort.gd"
## Update 214, Zone 3: zwei Bäume streiten sich. Berta (mit Schleife) und Bruno (mit Bart) schimpfen laut, einer nach dem anderen. Wer vor dem
## Richterpult steht, entscheidet, wer recht hat. Der Sieger jubelt, der andere grummelt, und dann fällt ihnen der nächste Streit ein.
## Der Host sagt an, wer gerade was ruft. Stand: prog.fern.streit {f: welcher Streit, a: Siege von Berta, b: Siege von Bruno}

const PLATZ := AABB(Vector3(-5.5, 0, -4.2), Vector3(11.0, 8.0, 7.6))
const PULT := Vector3(0, 0, -2.7)
const AB := 2.6
const TAKT := 4.4             # Sekunden je Satz
const JUBEL := 9.0
## Je Streit: Bertas drei Sätze, Brunos drei Sätze, was der Verlierer sagt: [Bruno, Berta]
const FAELLE := [
	[["Dein Laub liegt auf MEINER Wurzel!", "Seit dem Herbst! Seit VIER Herbsten!", "Ich fege doch nicht hinter dir her!"],
		["Das ist kein Laub. Das ist ein Teppich!", "Andere Bäume würden sich bedanken!", "Der Wind war es! Frag den Wind!"], ["Na gut. Dann behalte ich mein Laub eben oben. Winter hin oder her.", "Pah! Dann nenne ich es eben auch Teppich."]],
	[["Ich bin größer! Das sieht doch jeder!", "Von der Wurzel bis zur Spitze: ich!", "Und der Vogel zählt nicht mit!"],
		["Größer? Du stehst auf einem Hügel!", "Ohne Frisur bist du kleiner!", "Mit Vogel bin ICH größer!"], ["Ich wachse nachts noch. Heimlich.", "Dann strecke ich mich eben. Hnnngh!"]],
	[["Du schnarchst! Die ganze Nacht!", "Krrr-pschüüü! Genau so klingt das!", "Der Uhu ist deswegen ausgezogen!"],
		["Ich schnarche nicht. Ich knarre vornehm.", "Das war ein Bär! Ganz sicher ein Bär!", "Der Uhu ist wegen DEINER Lieder weg!"], ["Dann schlafe ich eben mit Moos im Mund.", "Hm. Vielleicht klingen meine Lieder wirklich nach Uhu-Weglaufen."]],
	[["Das Eichhörnchen wohnt bei MIR!", "Es hat meine Nüsse gelobt!", "Bei dir hält es nur kurz an!"],
		["Es frühstückt aber jeden Tag bei mir!", "Es hat mir einen Zapfen geschenkt!", "Bei mir hat es sogar Fernsicht!"], ["Dann nehme ich eben den Specht. Der klopft wenigstens an.", "Bitte! Aber die Nüsse bleiben hier!"]],
	[["Die Sonne gehört heute mir!", "Du hattest sie den ganzen Vormittag!", "Mach dich mal dünn!"],
		["Ich war zuerst wach!", "Dünn? Ich bin schon der Dünne hier!", "Dann nimm doch den Mond!"], ["Na schön. Ich gehe in den Schatten. Ach nein, ich kann ja nicht gehen.", "Gut, ich nehme den Mond. Der brennt auch nicht so auf der Rinde."]],
	[["Zuerst war der Samen da!", "Ohne Samen kein Baum! Logisch!", "Ich war auch mal ein Samen. Ein hübscher!"],
		["Zuerst war der Baum da!", "Und wer hat den Samen fallen lassen? Na?", "Ich war gleich ein Baum. Mit Bart."], ["Dann war ich eben auch mal ein Samen. Aber ein kräftiger!", "Und wer hat dann ... ach, mir wird ganz schwindelig."]],
	[["Der Regen gestern war warm!", "Schön weich. Wie ein Bad!", "Du hast nur keine Ahnung von Regen!"],
		["Eiskalt war er! Ich habe gezittert!", "Mir ist ein Ast eingefroren!", "Ich bin der Regen-Kenner hier!"], ["Vielleicht war es bei mir oben einfach kälter. Weil ich größer bin!", "Gut, dann war er kalt. Aber gemütlich kalt."]],
	[["Mein Lied ist schöner! Laaa!", "Die Bienen summen immer mit!", "Hör doch! La, la, laaaaa!"],
		["Meins ist tiefer! Bruuumm!", "Bei meinem wackeln die Steine!", "Brumm, brumm, BRUUUMM!"], ["Dann brumme ich eben den Bass dazu. Leise. Fast.", "Gut, ich lerne Brummen. La ... brumm?"]],
	[["Holzfäller sind nett! Der da guckt freundlich!", "Der hat mir noch nie etwas getan!", "Und die Axt ist sicher nur zum Kratzen!"],
		["Nett? Der hat eine AXT dabei!", "Ich stehe ganz still. Er sieht mich nicht!", "Sag ihm, ich bin ein Strauch!"], ["Na gut. Dann darf er mir mal den Rücken kratzen.", "Huch! Jetzt sehe ich sie auch. Psst, ich bin ein Strauch."]],
	[["Du fängst IMMER mit dem Streit an!", "Immer! Jedes Mal! Du!", "Ich bin die Ruhe selbst! DIE RUHE!"],
		["Ich? DU hast angefangen!", "Vor hundert Jahren! Ich weiß es noch!", "Ich streite nie! Und das beweise ich dir!"], ["Schon gut. Ich habe angefangen. Aber nur, weil es mit dir so lustig ist.", "Ja, das war ich. Ohne dich wäre es hier furchtbar langweilig."]]]
const SIEG_A := ["Ha! Wusste ich es doch!", "Danke, Euer Ehren! Sehr weise!", "Hast du das gehört, Bruno? HAST DU DAS GEHÖRT?"]
const SIEG_B := ["Ho ho! Recht muss Recht bleiben!", "Danke, Euer Ehren! Ein Mensch mit Verstand!", "Siehst du, Berta! SIEHST DU!"]
const FRAGE := ["Du da! Wer von uns hat recht?", "Sag du doch mal! Wer hat recht?"]
const PAUSE_SAGT := "Und ÜBERHAUPT! Weißt du, was mich noch ärgert?"
const ENDE_SAGT := "Zehn Streits, und du hast sie alle geklärt. Danke, Euer Ehren! Morgen streiten wir wieder von vorn."

var bm: Array = []            # [Berta, Bruno]: {b, krone, arm, aussen, pup, brauen, mund, zu, bart, blase, redet, jubel, trotz, schau}
var hammer: Node3D
var satz := -1                # Host
var rede_t := 1.0
var ruhe_t := 0.0             # Host: nach dem Urteil wird erst gejubelt


func _init() -> void:
	glb = "res://models/waldorte214.glb"
	_fern("streit", 3, 5.4, "Berta und Bruno", "Lumi: Hörst du das? Da vorne schimpfen zwei. Und es klingt nach sehr viel Holz.")


func aufbau() -> void:
	bm = []
	for s in 2:
		var sx: float = -1.0 if s == 0 else 1.0
		var b := gelenk(Vector3(AB * sx, 0, 0))
		var d := {"b": b, "redet": 0.0, "jubel": 0.0, "trotz": 0.0, "schau": Vector2.ZERO, "pup": [], "brauen": []}
		fern("StrStamm%d" % s, Vector3.ZERO, b)
		d.krone = gelenk(Vector3(0, 5.2, 0), b)
		fern("StrKrone%d" % s, Vector3.ZERO, d.krone)
		for a in [-1.0, 1.0]:
			fern("StrAuge", Vector3(a * 0.34, 3.4, -0.78), b)
			d.pup.append(fern("StrPupille", Vector3(a * 0.34, 3.4, -0.78), b))
			d.brauen.append(fern("StrBraue", Vector3(a * 0.34, 3.8, -0.78), b))
		d.mund = fern("StrMund", Vector3(0, 2.0, -0.88), b)
		d.zu = fern("StrMundZu", Vector3(0, 2.05, -0.92), b)
		if s == 0:
			fern("StrSchleife", Vector3(0.5, 4.5, -0.95), b, 1.15)
		else:
			d.bart = fern("StrBart", Vector3(0, 2.38, -0.95), b)
		# innen der Arm, der auf den anderen zeigt, außen der, der in der Luft herumfuchtelt
		d.arm = gelenk(Vector3(-0.8 * sx, 3.0, -0.3), b)
		d.aussen = gelenk(Vector3(0.8 * sx, 3.0, -0.3), b)
		(d.arm if sx > 0.0 else d.aussen).rotation.y = PI
		fern("StrArm%d" % s, Vector3.ZERO, d.arm, 0.78)
		fern("StrArm%d" % s, Vector3.ZERO, d.aussen, 0.72)
		d.blase = fk.blase(b, 5.3 + 0.7 * s)  # verschieden hoch, sonst decken sich zwei lange Sätze zu
		d.blase.visible = false
		bm.append(d)
		saeule(1.05, 5.0, Vector3(AB * sx, 0, 0))
	fern("StrBank", PULT)
	saeule(0.5, 0.8, PULT)
	hammer = gelenk(PULT + Vector3(0.1, 0.86, 0.35))
	hammer.rotation.y = 0.5
	fern("StrHammer", Vector3.ZERO, hammer, 0.8)


# ---------------------------------------------------------------- Host

func fall() -> int:
	return posmod(x("f"), FAELLE.size())


func host(delta: float) -> void:
	if ruhe_t > 0.0:
		ruhe_t -= delta
		if ruhe_t <= 0.0:
			melde("neu", [])
			satz = -1
			rede_t = 3.0
		return
	rede_t -= delta
	if rede_t > 0.0:
		return
	rede_t = TAKT
	if leute(22.0).is_empty():
		return
	satz = (satz + 1) % 7
	melde("sagt", [fall(), satz, randi() % 2])


## 0 = Berta hat recht, 1 = Bruno hat recht, 2 = nur mit dem Hammer klopfen
func tat(s: int, i: int) -> void:
	if i == 2:
		rede_t = maxf(rede_t, 2.5)
		melde("ruhe", [])
		return
	if ruhe_t > 0.0 or i < 0 or i > 2:
		return
	ruhe_t = JUBEL
	var f := fall()
	merke("ab"[i], x("ab"[i]) + 1)
	merke("f", x("f") + 1)
	melde("urteil", [f, i, randi() % 3, x("a"), x("b")])
	lohn([main._player(s)] if main._player(s) else [], "harz", 3, "%s schenkt dir Harz, das teure von innen." % ["Berta", "Bruno"][i])
	if x("f") % FAELLE.size() == 0:
		main._send_team(0, "Ihr habt alle zehn Streits von Berta und Bruno geklärt. Sie sind stolz auf euch. Und auf sich.")


# ---------------------------------------------------------------- Bewegung

func bild(delta: float) -> void:
	var ich := naechster(12.0)
	for s in 2:
		var d: Dictionary = bm[s]
		var sx: float = -1.0 if s == 0 else 1.0
		var redet: bool = d.redet > 0.0
		d.redet = maxf(0.0, d.redet - delta)
		d.jubel = maxf(0.0, d.jubel - delta)
		d.trotz = maxf(0.0, d.trotz - delta)
		if not redet and d.blase.visible and d.jubel <= 0.0 and d.trotz <= 0.0:
			d.blase.visible = false
		var j: float = minf(1.0, d.jubel)
		var t: float = minf(1.0, d.trotz)
		var z := 1.0 if redet else 0.0
		var p := uhr * (1.0 if s == 0 else 0.93) + s
		# Leib: der Redner lehnt sich zum anderen, der Verlierer dreht sich weg, der Sieger hüpft in den Wurzeln
		var b: Node3D = d.b
		b.rotation.z = lerpf(b.rotation.z, sx * (0.075 * z - 0.05 * t) + 0.02 * sin(p * 1.1) + 0.07 * j * sin(uhr * 9.0), minf(1.0, delta * 6.0))
		b.rotation.y = lerpf(b.rotation.y, sx * (0.32 * (1.0 - t) - 0.35 * t) * (1.0 - j), minf(1.0, delta * 3.0))
		b.scale.y = 1.0 + 0.035 * z * sin(uhr * 13.0) + 0.05 * j * absf(sin(uhr * 9.0))
		d.krone.rotation = Vector3(0, 0, 0.03 * sin(p * 1.7) + 0.05 * z * sin(uhr * 15.0) + 0.09 * j * sin(uhr * 9.0 + 0.7))
		# Arme: rauf = zeigen, runter = hängen
		var f := minf(1.0, delta * 7.0)
		d.arm.rotation.z = lerpf(d.arm.rotation.z, 0.08 + 0.16 * sin(uhr * 11.0) if redet else 1.1 + 0.3 * sin(uhr * 9.0) if j > 0.0 else -0.95 + 0.04 * sin(p), f)
		d.aussen.rotation.z = lerpf(d.aussen.rotation.z, 0.7 + 0.35 * sin(uhr * 6.0) if redet else 1.1 + 0.3 * sin(uhr * 9.0 + 1.0) if j > 0.0 else -1.0 + 0.04 * sin(p + 1.0), f)
		# Gesicht
		var offen_: bool = (redet or j > 0.0) and fposmod(uhr * 6.5, 1.0) < 0.62
		d.mund.visible = offen_
		d.zu.visible = not offen_
		d.zu.rotation.z = PI if t > 0.0 else 0.0
		if d.has("bart"):
			d.bart.position.y = 2.38 + (0.07 * sin(uhr * 20.0) if redet else 0.0)
		var soll := Vector2(sx * 0.75, 0.0)  # sonst schauen sie einander an
		if ich != Vector3.INF and (satz_frage or fposmod(p, 9.0) < 2.2):
			var zu: Vector3 = b.basis.inverse() * (ich + Vector3(0, 1.5, 0) - b.position) - Vector3(0, 3.4, -0.78)
			soll = Vector2(clampf(atan2(-zu.x, -zu.z), -0.8, 0.8), clampf(atan2(zu.y, Vector2(zu.x, zu.z).length()), -0.6, 0.4))
		if t > 0.0:
			soll = Vector2(-sx * 0.8, 0.35)
		d.schau = d.schau.lerp(soll, minf(1.0, delta * 8.0))
		for a in 2:
			d.pup[a].rotation = Vector3(d.schau.y, d.schau.x, 0)
			d.brauen[a].rotation.z = (-1.0 if a == 0 else 1.0) * (0.42 * maxf(z, t) - 0.35 * j) + 0.04 * sin(p)
			d.brauen[a].position.y = 3.8 + 0.12 * j - 0.09 * maxf(z, t)


var satz_frage := false


func _rede(s: int, text: String, sek: float, an := true) -> void:
	var d: Dictionary = bm[s]
	d.blase.text = text
	d.blase.visible = true
	if an:
		d.redet = sek
		bm[1 - s].blase.visible = false
	ton("grunz", d.b.position + Vector3(0, 3, 0), 1.0 if an else -3.0, (1.25 if s == 0 else 0.62) * randf_range(0.94, 1.06))


func fx(was: String, d: Array) -> void:
	match was:
		"sagt":
			var i := int(d[1])
			satz_frage = i == 6
			if i < 6:
				_rede(i % 2, FAELLE[int(d[0]) % FAELLE.size()][i % 2][i / 2], TAKT - 0.5)
			else:
				_rede(int(d[2]), FRAGE[int(d[2])], TAKT - 0.5)
		"ruhe":
			_klopf(2)
			for b in bm:
				b.redet = 0.0
				b.blase.visible = false
				pop(b.krone, 0.12)
			satz_frage = true
			spaeter(1.0, func(): _rede(randi() % 2, "Ja, Euer Ehren?", 1.6))
		"urteil":
			var s := int(d[1])
			satz_frage = false
			_klopf(3)
			ton("ausruf", PULT, 0.0)
			for b in bm:
				b.redet = 0.0
				b.blase.visible = false
			spaeter(0.8, func():
				bm[s].jubel = JUBEL - 1.5
				bm[1 - s].trotz = JUBEL - 1.5
				_rede(s, (SIEG_A if s == 0 else SIEG_B)[int(d[2]) % 3], 2.6)
				ton("applaus", Vector3.ZERO, -2.0)
				main.confetti_at(wo(bm[s].b.position + Vector3(0, 7.0, -1.0)))
				_laub(s))
			spaeter(2.4, func(): _apfel(s))
			spaeter(4.2, func(): _rede(1 - s, FAELLE[int(d[0]) % FAELLE.size()][2][s], 3.2))
			spaeter(7.0, func():
				var nr_ := int(d[3]) + int(d[4])
				if nr_ % FAELLE.size() == 0:
					sagen(ENDE_SAGT, Vector3(0, 6.6, -1.2), 5.0)
					ton("fanfare", Vector3.ZERO, -2.0)
				else:
					sagen(tr("Berta %d, Bruno %d") % [int(d[3]), int(d[4])], PULT + Vector3(0, 2.2, 0), 2.6))
		"neu":
			_rede(randi() % 2, PAUSE_SAGT, 2.6)


func _klopf(n: int) -> void:
	var tw := hammer.create_tween()
	for i in n:
		tw.tween_property(hammer, "rotation:x", 0.9, 0.12)
		tw.tween_property(hammer, "rotation:x", 0.0, 0.07)
		tw.tween_callback(func(): ton("holzblock", PULT + Vector3(0, 0.8, 0), 4.0, 0.75))


func _laub(s: int) -> void:
	for i in 2 if main.mobile else 4:
		main.chips(wo(bm[s].b.position + Vector3(randf_range(-1.5, 1.5), 5.6, randf_range(-1.8, 0.5))), Color(0.3, 0.62, 0.27) if s == 0 else Color(0.9, 0.55, 0.2), 10)


## Der Sieger wirft dem anderen vor Freude einen Apfel an den Kopf
func _apfel(s: int) -> void:
	var von: Vector3 = bm[s].b.position + Vector3(0, 5.0, -1.2)
	var nach: Vector3 = bm[1 - s].b.position + Vector3(0, 4.3, -0.95)
	var a := fern("StrApfel", von, null, 1.5)
	var tw := a.create_tween()
	tw.tween_method(func(t: float):
		a.position = von.lerp(nach, t) + Vector3(0, sin(t * PI) * 1.6, 0)
		a.rotation = Vector3(t * 9.0, 0, t * 5.0), 0.0, 1.0, 0.75)
	tw.tween_callback(func():
		ton("klopf", nach, 3.0, 0.9)
		ton("quiek", nach, 0.0, 1.2 if s == 1 else 0.7)
		pop(bm[1 - s].krone, 0.18))
	tw.tween_method(func(t: float): a.position = nach + Vector3(0.5 * t, 0.7 * sin(t * PI) - (nach.y - 0.15) * t * t, -1.0 * t), 0.0, 1.0, 0.8)
	tw.tween_callback(func(): ton("plumps", nach, -6.0, 1.5))
	tw.tween_interval(3.0)
	tw.tween_property(a, "scale", Vector3.ONE * 0.01, 0.3)
	tw.tween_callback(a.queue_free)


# ---------------------------------------------------------------- Benutzen

func target(p: Vector3) -> Array:
	if drin == null or main._flat(p).distance_to(main._flat(wo(PULT))) > 6.5:
		return []
	if fk.schaut(wo(PULT + Vector3(0, 0.8, 0)), 3.0, 0.93):
		return ["streit", 2]
	if bm[0].jubel + bm[1].jubel > 0.0:  # gerade entschieden: erst jubeln lassen
		return []
	for s in 2:
		if fk.schaut(wo(Vector3(AB * (-1.0 if s == 0 else 1.0), 3.0, -0.8)), 8.0, 0.88):
			return ["streit", s]
	return []


func prompt(t: Array) -> String:
	return "[E] Mit dem Hammer um Ruhe bitten" if t[1] == 2 else "[E] Berta hat recht" if t[1] == 0 else "[E] Bruno hat recht"


func use(t: Array) -> void:
	will(int(t[1]))


func probe() -> Array:
	var f := []
	for e in FAELLE:
		if e.size() != 3 or e[0].size() != 3 or e[1].size() != 3 or e[2].size() != 2:
			f.append("streit: ein Fall ist unvollständig")
	for i in FAELLE.size():
		ruhe_t = 0.0
		var alt := fall()
		tat(1, i % 2)
		tat(1, 0)  # zu früh: zählt nicht
		if fall() == alt or x("a") + x("b") != i + 1:
			f.append("streit %d: Urteil zählt nicht" % i)
	if x("a") != 5 or x("b") != 5 or fk.heute_n(1, "fern_streit") != 1:
		f.append("streit: %d zu %d, Lohn %d" % [x("a"), x("b"), fk.heute_n(1, "fern_streit")])
	host(JUBEL + 1.0)
	satz = -1
	rede_t = 0.0
	host(0.1)
	if satz != 0:
		f.append("streit: nach dem Jubel geht es nicht weiter")
	for w in [["sagt", [0, 0, 0]], ["sagt", [0, 6, 1]], ["ruhe", []], ["urteil", [2, 0, 1, 5, 4]], ["neu", []]]:
		fx(w[0], w[1])
		bild(0.1)
	return f


func bilder() -> Array:
	return [["streit", Vector3(0.6, 0.0, -8.6), Vector3(0, 0, 0), 0.45, func():
			melde("sagt", [0, 0, 0])
			await get_tree().create_timer(1.6).timeout, 0.2],
		["streit_antwort", Vector3(-1.6, 0.0, -7.2), Vector3(1.2, 0, 0), 0.45, func():
			melde("sagt", [2, 3, 0])
			await get_tree().create_timer(1.2).timeout, 0.25],
		["streit_urteil", Vector3(0.4, 0.0, -8.4), Vector3(0, 0, 0), 0.45, func():
			ruhe_t = JUBEL
			melde("urteil", [0, 0, 0, 3, 2])
			await get_tree().create_timer(2.9).timeout, 0.2]]
