extends "res://spaetort.gd"
## Runde 219, Zone 14: Igel Ingo fegt den Herbstwald. Ganz allein. Seit drei Tagen. Man hilft ihm fegen, der Haufen wächst,
## und wenn er am schönsten ist, springt jemand hinein. Ingo zählt auf seinem Schild die Tage ohne Laubhaufen-Sprung. Es sind null.

const PLATZ := AABB(Vector3(-3.4, 0, -3.0), Vector3(6.8, 3.0, 5.4))
const LOB := ["Ja! Genau so! Jedes Blatt hat eine Nummer.", "Das da ist Blatt 4712. Bitte vorsichtig.", "Schöööön. Man könnte fast weinen.", "Noch ein paar, dann ist der Wald fertig!", "FERTIG! Der schönste Haufen meines Lebens. Bitte. Nicht. Springen."]
const SAUER := ["NEIIIN! Drei TAGE! Drei Tage habe ich gefegt!", "SCHON WIEDER! Ich hatte ein SCHILD! Ein großes SCHILD!", "Weißt du, was? Ich ziehe in die Wüste. Da liegt kein Laub!", "Ich zähle bis drei! Eins! Zwei! … Wie geht es weiter?", "Das sage ich meiner Mama! Und die ist noch viel spitzer als ich!"]
const FUNDE := [["d_zahnbuerste", "Oh. Meine Zahnbürste! Die suche ich seit dem Frühling."], ["d_huetchen", "Moment. Das ist ja mein Hut! Und mein Taschengeld!"], ["d_kram_0", "Quietscht. Das ist Klaus. Den hatte ich ganz vergessen."], ["d_kram_3", "Äh. Die gehört mir nicht. Die habe ich noch NIE gesehen. Gib her."]]

var ingo: Dictionary
var besen: Node3D
var haufen: MeshInstance3D
var schild_: Label3D
var fund_: MeshInstance3D


func _init() -> void:
	_spaet("igel", 14, 4.0, "Ingo und der Laubhaufen", "Lumi: Da fegt jemand den Wald. Den GANZEN Wald. Und er schimpft mit jedem Blatt einzeln.")
	bote_ = ["igel", "br_hektisch", 1.25, "Hast du ein Blatt gesehen? Braun, eckig, hört auf den Namen 4711? Komm mit fegen!"]
	schritte = 6
	pause = 1.7
	ende_s = 10.0
	reich = 4.2
	fokus = Vector3(0, 0.6, 0)
	danke = "Ingo drückt dir zitternd etwas in die Hand. Als Schmerzensgeld. Also für dich. Glaubt er."


func bauen_() -> void:
	haufen = teil("d_laub_%d" % x("s"), Vector3(0, 0, 0.2))
	haufen.set_meta("g", Vector3.ONE)
	ingo = tier("igel", Vector3(-2.0, 0, -0.3), -0.7, 1.05, "br_hektisch", 1.25)
	ingo.was = "fegt"
	besen = teil("d_besen", Vector3(0.05, 0.62, -0.42), ingo.n)
	schild_ = tafel("", Vector3(2.5, 0, 1.0), -0.4, true, 32)
	fund_ = teil("d_zahnbuerste", Vector3.ZERO, null, 1.4)
	fund_.visible = false
	_schild()


func _schild() -> void:
	schild_.text = tr("TAGE OHNE\nLAUBHAUFEN-SPRUNG:\n0\n(Sprünge bisher: %d)") % x("n")


func wort(st: int) -> String:
	return "Mitfegen" if st < schritte - 1 else "In den Laubhaufen springen"


func regung(_delta: float) -> void:
	besen.rotation = Vector3(-0.25, 0, 0.35 * sin(ingo.t * 4.0) if ingo.was == "fegt" else 0.1)


func _haufen(st: int) -> void:
	haufen.mesh = MODELL.netz("d_laub_%d" % st)
	pop(haufen, 0.2)


func schritt(st: int, _n: int, _s: int, _i: int) -> void:
	_haufen(st)
	ton("z_laub", Vector3.ZERO, 6.0, 1.1)
	ton("raschel", Vector3.ZERO, 3.0)
	for k in 3:
		main.chips(wo(Vector3(-0.8 + 0.8 * k, 0.3, -1.0)), [Color(0.95, 0.45, 0.12), Color(0.95, 0.65, 0.15), Color(0.85, 0.25, 0.15)][k], 12)
	rede(ingo, LOB[st - 1], 2.6 if st < 5 else 4.0)
	if st == 5:
		ingo.was = "stolz"


func ende(n: int, s: int, _i: int) -> void:
	if s == main._my_id():
		hopp(9.0, Vector3(0, 0, 3.0))
	ton("huiii", Vector3.ZERO, 0.0)
	ingo.was = "steht"
	spaeter(0.7, func():
		ton("plumps", Vector3.ZERO, 3.0, 0.8)
		ton("raschel", Vector3.ZERO, 6.0, 0.8)
		_haufen(0)
		for k in 9:
			var w := k * TAU / 9.0
			main.chips(wo(Vector3(cos(w) * 1.0, 0.6, sin(w) * 1.0)), [Color(0.95, 0.45, 0.12), Color(0.98, 0.7, 0.15), Color(0.85, 0.22, 0.12)][k % 3], 30)
			var b := teil("d_laub_0", Vector3(0, 0.6, 0.2), null, 0.55)
			b.rotation = Vector3(randf(), randf() * TAU, randf())
			wurf(b, Vector3(cos(w) * randf_range(2.0, 3.6), -0.05, sin(w) * randf_range(1.8, 3.0)), randf_range(1.4, 2.8), randf_range(0.7, 1.1))
			wegwerfen(b, 8.0)
		ingo.was = "wut"
		rede(ingo, SAUER[n % SAUER.size()], 3.6)
		_schild())
	spaeter(4.6, func():
		var k: Array = FUNDE[n % FUNDE.size()]
		fund_.mesh = MODELL.netz(k[0])
		fund_.visible = true
		fund_.position = Vector3(0, 0.3, 0)
		wurf(fund_, Vector3(-1.4, 1.1, -0.9), 1.0, 0.7)
		ton("pling", Vector3.ZERO, 0.0)
		ingo.was = "zeigt"
		rede(ingo, k[1], 3.8))
	spaeter(9.0, func():
		fund_.visible = false
		ingo.was = "fegt"
		rede(ingo, "So. Von vorn. Blatt eins …", 2.6))


func plaudern() -> void:
	rede(ingo, ["Wer hat hier so viele Bäume hingestellt?", "Pro Blatt einmal bücken. Ich habe Rücken. ÜBERALL.", "Nicht pusten! Wer pustet, fliegt raus!", "Im Winter mache ich dann Schnee. Einzeln."][randi() % 4], 3.6)
