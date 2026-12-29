extends "res://spaetort.gd"
## Runde 219, Zone 18: Dr. Blinzel, ein Maulwurf, verkauft Kristall-Brillen und sieht selbst nichts. Man reicht ihm eine nach der anderen,
## mit jeder hält er einen für etwas anderes. Mit der richtigen sieht er alles ganz klar, erschrickt und setzt schnell die alte wieder auf.

const PLATZ := AABB(Vector3(-3.2, 0, -2.2), Vector3(6.4, 3.0, 4.4))
const WER := [["Guten Tag, Frau Kühlschrank! Sie summen heute gar nicht.", "Oh, ein Klavier! Darf ich mal … *plong*. Verstimmt.", "Mama? Du hast ja einen Bart!", "Ein Brokkoli! Mit Schuhen!"],
	["Endlich, der Bus! Einmal bis Mitte, bitte.", "Hübsche Lampe. Wo geht die an?", "Herr Bürgermeister! In Unterhose?", "Zwei Kühe. Nein, eine. Sie steht nur breit."],
	["Eine Giraffe! Nein. Eine sehr kurze Giraffe.", "Sind Sie der Klempner? Das Klo ist da hinten. Glaube ich.", "Was für ein schöner Sonnenuntergang. Mit Nase.", "Du schuldest mir noch fünf Würmer, Günther!"]]
const KLAR := ["Jetzt! Jetzt sehe ich dich GANZ klar! … Ach du Schreck.", "Gestochen scharf! … Oh. So siehst du also aus. Das tut mir leid.", "Alles scharf! Jede Falte! Jeder Popel! Nehmen Sie das WEG!"]
const TAFEL := ["E\nF P\nT O Z\nWER DAS LIEST,\nIST EIN MAULWURF", "O\nJ E\nM I N E\nICH SEHE NICHTS,\nDU ETWA?", "B\nI T T\nE N I C H T\nDIE TAFEL\nABLECKEN"]

var doc: Dictionary
var brille: MeshInstance3D
var lager: MeshInstance3D      # die Brillen auf dem Tresen, ein Netz
var tafel_: Label3D


func _init() -> void:
	_spaet("optiker", 18, 4.0, "Dr. Blinzels Brillenladen", "Lumi: Da hängt ein Schild: Augenarzt. Und der Arzt redet gerade mit einem Stein.")
	bote_ = ["maulwurf", "br_opa", 1.25, "Ah, Herr Laternenpfahl! Der Laden ist gleich da drüben. Oder dahinter. Oder ich."]
	schritte = 5
	pause = 3.4
	ende_s = 10.0
	fokus = Vector3(0, 1.2, -0.4)
	danke = "Dr. Blinzel gibt dir etwas aus der Schublade. Er glaubt, es ist eine Quittung."


func bauen_() -> void:
	doc = tier("maulwurf", Vector3(0, 0.12, 0.75), 0.0, 1.25, "br_opa", 1.25)
	doc.was = "haende"
	brille = teil("d_brille_%d" % _nr(x("s")), Vector3(0, 0.36, -0.33), doc.k)
	fest("d_theke", Vector3(0, 0, -0.35))
	lager = teil("d_brille_0")
	fest("d_kreide", Vector3(-2.2, 0, 0.7), 1.0, 0.35)
	var t := gelenk(Vector3(-2.2, 0, 0.7))
	t.rotation.y = 0.35
	tafel_ = fk.schild(t, "", Vector3(0, 1.55, -0.1), 44, Color(0.15, 0.12, 0.16), PI)
	tafel_.visibility_range_end = DINGE_S
	tafel("OPTIKER\nDr. Blinzel\nseit gestern", Vector3(2.35, 0, 0.6), -0.4, false, 32)
	planke(Vector3(2.4, 1.0, 0.7), Vector3(0, 0.5, -0.35))
	saeule(0.5, 1.5, Vector3(0, 0, 0.85))
	_zeigen()


## Welche Brille hat er nach st Versuchen auf? Die 4 ist die echte und kommt zuletzt
func _nr(st: int) -> int:
	return (st + x("n")) % 4


func _zeigen() -> void:
	tafel_.text = TAFEL[x("n") % TAFEL.size()]
	lager.mesh = MODELL.fest(range(5).filter(func(i): return MODELL.netz("d_brille_%d" % i) != brille.mesh).map(func(i): return ["d_brille_%d" % i, Transform3D(Basis() * 0.72, Vector3(-0.95 + 0.47 * i, 1.13, -0.42))]))


func wort(st: int) -> String:
	return "Eine andere Brille reichen" if st < 4 else "Die kleine runde Brille reichen"


func _aufsetzen(i: int) -> void:
	brille.mesh = MODELL.netz("d_brille_%d" % i)
	brille.position = Vector3(0, 0.36, -0.9)
	create_tween().tween_property(brille, "position", Vector3(0, 0.36, -0.33), 0.3).set_trans(Tween.TRANS_BACK)
	ton("pling", doc.p, 0.0, 0.9 + 0.12 * i)
	_zeigen()


func schritt(st: int, n: int, _s: int, _i: int) -> void:
	_aufsetzen(_nr(st))
	doc.was = "zeigt"
	doc.neig = Vector3(-0.22, 0, 0)
	spaeter(0.5, func(): rede(doc, WER[n % WER.size()][st - 1], 2.8))
	spaeter(3.2, func():
		doc.was = "haende"
		doc.neig = Vector3.ZERO)


func ende(n: int, _s: int, _i: int) -> void:
	_aufsetzen(4)
	doc.was = "jubel"
	rede(doc, KLAR[n % KLAR.size()], 3.8)
	spaeter(2.6, func():
		doc.was = "schaemt"
		ton("quiek", doc.p, 0.0, 0.8))
	spaeter(4.6, func():
		_aufsetzen(_nr(0))
		doc.was = "stolz"
		rede(doc, "Viel besser. Guten Tag, Frau Kühlschrank!" if n % 2 == 0 else "Aaah. Schön verschwommen. So mag ich die Welt.", 3.4)
		jubel_ende(Vector3(0, 2.4, 0)))
	spaeter(9.0, func(): doc.was = "haende")


func plaudern() -> void:
	rede(doc, ["Der Nächste bitte! Ach so, das ist der Tresen.", "Lesen Sie bitte die Tafel vor. Ich kann es nämlich nicht.", "Mein Lehrer war auch blind. Der beste, den man nicht sehen konnte.", "Kristallklar! Alles aus der Grotte! Garantiert unscharf!"][randi() % 4], 3.8)
