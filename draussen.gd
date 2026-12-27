extends Node
## Update 122 (C-Liste) "Draußen im Wald": verbindet vier Teile, damit main.gd nur einen Haken braucht.
## - posten.gd     Außenposten in den Zonen (Bauplatz -> Lager -> Holzstapel mit Packesel -> großes Lager)
## - wegweiser.gd  Holz-Wegweiser an Camp-Ausgängen und Außenposten, Seilbahn zwischen besuchten, ausgetretene Wege
## - klima.gd      Regenzeit / Trockenzeit (je 2 Spieltage)
## - karawane.gd   Händler-Karawane mit Eseln und Lamas am Camp-Rand
## - ecken.gd      Update 160: fünfzig geheime Orte in allen Zonen, Entdecker-Karte
## - grossmomente.gd    Update 165: seltene große Momente (Umzug der Tiere, Floß, Affe sein, winzig sein ...)
## - spaetzonen.gd Update 149: sechs große Entdeckungen in den Zonen 8 bis 23
## - bahn.gd       Update 172: Waldbahn, Schienen legen, Zug, Kohle, Bahnhöfe
## - waldzonen.gd  Update 160: Eingänge, Ausguck mit Fernrohr, berühmte Riesen, Wetter, Lieder und Regeln der Zonen
## - megawelt.gd   megawelt186: der Mega-Baum durchs ganze Spiel (Horizont, fünf Wurzeln, Blätter im Camp)
## [E]-Ziele aller Teile heißen ["c3", teil, ...]: main ruft target/prompt/use hier auf.

var main: Node
var posten: Node
var ww: Node
var klima: Node
var karawane: Node
var spaet: Node
var insel: Node                # Update 166: Werft, Winterinsel, Wrack, neue Runde
var wald: Node
var ecken: Node
var grossmomente: Node
var bahn: Node                 # Update 172: Waldbahn
var schildinsel: Node             # Update 172: Wandernde Insel
var neu: Node                  # Update 168: waldneu.gd (Jahresringe, Glühwürmchen, Pilze, Spur, Zettelbaum, Opas Fotos)
var himmel: Node              # Update 171: himmel.gd (Sternstein im Krater, Blumen der Sonnenfinsternis)
var megawelt: Node             # megawelt186
var blick: Node                 # Runde 209: wegblick.gd (Blickfang am Wegrand, Zone 21 bis 25)
var verborgen: Node            # Update 171: verborgen.gd (Schatzkarte, versunkenes Dorf, Wurzelgang, Labyrinth)
const GLB := "res://models/draussen.glb"
const TIPPS := [
	"Tipp: In Zone 3 steht Klapper-Klaus zwischen den Farnen. Spielt ihr sein Lied auf den Rippen, dann tanzt er.",
	"Tipp: Im Bananenschiff in Zone 5 geben alle zusammen Schwung. Drückt genau dann, wenn ihr ganz unten seid.",
	"Tipp: In Zone 6 hängt ein Schiff in den Bäumen. Vorne steht eine Kanone, und du passt genau hinein.",
	"Tipp: Der Riese am Horizont ist der Mega-Baum. Mit jedem Kapitel seht ihr ihn besser, und nachts glimmt sein Harz.",
	"Tipp: In den Zonen 2, 7, 12, 17 und 22 kommt eine Riesenwurzel aus der Erde. In jeder steckt ein Herzsplitter.",
	"Tipp: Findest du einen alten Pfosten mit Schnitzereien, dann zeigt er dir auch den Weg zur Riesenwurzel.",
	"Tipp: Am Ableger auf dem Lagerfeuer-Platz siehst du, wie viele Herzsplitter ihr schon habt.",
	"Tipp: Der Wurzelturm in Zone 22 ist dunkel. Zu zweit geht es schneller: Jeder trägt ein eigenes Licht.",
	"Tipp: Ab Zone 9 stecken am Camp-Rand Pflöcke mit roten Bändern. Dort legt ihr mit eurem Holz Schienen für die Waldbahn.",
	"Tipp: Wer im Zug Kohle schaufelt, macht ihn schneller. Wer pfeift, macht ihn lauter.",
	"Tipp: Zieht die große Kuckucksuhr in Zone 12 zusammen auf. Dann stellt euch auf die Scheibe und fahrt mit den Holzfällern im Kreis.",
	"Tipp: Heizt den Ofen am Geysir in Zone 16 mit zehn Scheiten. Pfeift er, dann schnell aufs Floß, gleich geht es nach oben.",
	"Tipp: Schlagt im Mondtheater in Zone 19 den Gong. Auf der Bühne spielt euer eigener Schatten mit, und die Axt zählt auch.",
	"Tipp: In der Funkel-Grotte in Zone 18 drehst du drei Prismen, bis das Licht das Herz trifft. Jeden Tag stehen sie neu.",
	"Tipp: In Zone 13 liegt ein Berg mit Zehen. Kitzel ihn fünfmal, dann steht er auf und macht den Weg ins Tal frei.",
	"Tipp: In Zone 15 sitzt Kalle, das größte Chamäleon der Welt. Stellt euch auf die bunten Steine, dann nimmt er eure Farben an.",
	"Tipp: Rennt in Zone 18 im Laufrad, dann schlägt der Holzvogel mit den Flügeln. Der Wind aus dem Kessel hebt euch hoch.",
	"Tipp: In Zone 24 hängt Hampelmann Hannes. Zieht an den Seilen, bis er so aussieht wie der kleine Hannes auf der Tafel.",
	"Tipp: Alle vier Tage legt eine Schildkröte mit einem Dorf auf dem Panzer am Dschungel-Dorf an. Abends schwimmt sie weiter.",
	"Tipp: Ihr könnt euer Holz auf den letzten Wagen der Waldbahn laden. Im Camp wird es von selbst verkauft.",
	"Tipp: In den letzten Zonen gibt es große Orte im Wald. Fällt Bäume in der Zone, dann passiert dort etwas.",
	"Tipp: Am Mega-Baum zeigt ein goldener Pfeil immer, was gerade dran ist.",
	"Tipp: Manchmal steht am Wegrand ein alter Pfosten mit Schnitzereien. Schau ihn dir an!",
	"Tipp: Nach dem Mega-Baum baut ihr in der Werft am Nordufer ein eigenes Schiff. Jeder Stamm und jeder Hammerschlag zählt.",
	"Tipp: Auf der Winterinsel machen die Pinguine alles nach. Hack, hüpf oder tanz einfach vor ihnen.",
	"Tipp: Du kannst deine Welt auf dein Handy oder deinen PC mitnehmen. Das geht im Hauptmenü bei den Welten.",
	"Tipp: In der Schmiede lernst du Fähigkeiten und verbesserst sie bis Stufe 5.",
	"Tipp: Erdstampfer [^]: hochspringen, aufstampfen, und eine Welle aus Erde trifft alle Bäume vor dir.",
	"Tipp: Holzfäller-Wut [0]: ein paar Sekunden lang hackst du viel schneller.",
	"Tipp: Riesen-Axt [ß]: Zeig auf einen dicken Baum oder Wächter, dann fällt eine riesige Axt vom Himmel.",
	"Tipp: Mit Rückenwind läufst du auf Straßen und Trampelpfaden schneller.",
	"Tipp: Mit dem Setzling-Upgrade wächst manchmal ein gefällter Baum gleich wieder nach.",
	"Tipp: Markiere einen Baum oder Wächter mit dem Mausrad-Klick, dann kommen deine Helfer und hacken mit.",
	"Tipp: In Zone 8 steht ein Riesenstumpf mit Treppe. Oben wartet ein Boot, damit rutschst du die Holzrinne hinunter.",
	"Tipp: Schnarcht in Zone 11 ein Hügel? Klopf dreimal an. Und bring eine Banane mit!",
	"Tipp: Dem alten Sägewerk in Zone 14 fehlen drei Teile. Sie liegen in der Nähe im Laub. Läuft es wieder, bringt dein Holz dort 25 % mehr.",
	"Tipp: Der graue Baum in Zone 17 mag Höflichkeit. Klopf dreimal an, dann lässt er dich hinein.",
	"Tipp: Blas in Zone 20 in das große Horn und schau nach oben. Dann setz dich schnell hin.",
	"Tipp: Die Hügel in Zone 23 schlafen am Tag. Komm nachts wieder und spring über die Blätter bis zum Stern.",
	"Tipp: Zünd dir eine an und klick für jeden Zug. Gedrückt halten macht eine dicke Wolke, die Zigarre kann sogar Ringe!",
	"Tipp: Halt [Strg] und schleich dich von hinten an einen Affen. [E] greift in seine Taschen, [E] halten packt ihn am Schwanz. Dann Linksklick halten und loslassen: Er fliegt!",
	"Tipp: Schau nachts beim Baumhaus vorbei: Dann leuchten die runden Fenster und die Laternen.",
	"Tipp: Der Riesen-Rucksack neben dem Holzhof ist der Rucksack-Laden: Geh einfach durch die Vordertasche hinein!",
	"Tipp: Neben der Bühne steht Fritz' zweite Gitarre. Kauf sie oder spiel 3 Lieder gut mit der Band mit, dann gehört sie dir. Mit Linksklick suchst du ein Lied aus und kannst beim Spielen laufen.",
	"Tipp: Wünsch dir bei Fritz ein Lied, jeder in der Band spielt seine eigene Stimme.",
	"Tipp: Fällst du bei den Inseln ins Meer, zieht dich der Fischer raus.",
	"Tipp: Die Wendeltreppe an der Sternwarte führt auf den Balkon. Nachts schaust du mit [E] durchs Fernrohr.",
	"Tipp: In späteren Zonen stehen Bauplätze für Außenposten neben den Trampelpfaden. Ausgebaut kannst du dort verkaufen und Holz abladen.",
	"Tipp: Ab Stufe 2 trägt ein Packesel das abgeladene Holz vom Außenposten zum Holzhof. Dort trocknet es, nasses Holz verliert dann nichts.",
	"Tipp: Holz-Wegweiser an den Camp-Ausgängen und Außenposten merken sich, wo ihr wart. Schau auf einen Arm und drück [E]: die Seilbahn bringt dich hin.",
	"Tipp: In jeder Zone steht ein Ausguck mit Fernrohr. Es zeigt dir, was in der Nähe noch versteckt ist.",
	"Tipp: Auf der Tafel am Eingang einer Zone steht, wofür es dort einen Stamm extra gibt.",
	"Tipp: Alle paar Zonen schläft ein berühmter Riese neben dem Weg. Weck ihn mit der Axt, aber er wehrt sich!",
	"Tipp: In den Zonen 5, 10, 15 und 20 wartet ein Rastlager. Dort kannst du dein Holz verkaufen.",
	"Tipp: Regenzeit: Bäume wachsen schneller nach, aber Holz wird nass und bringt unterwegs 15 % weniger. Im Holzhof trocknet es.",
	"Tipp: Trockenzeit: Holz ist leicht (2 Stämme mehr in den Rucksack) und bringt 10 % mehr Geld.",
	"Tipp: Alle drei Tage kommt eine Händler-Karawane mit Eseln und Lamas an den Camp-Rand. Sie hat seltene Waren und kauft eine Holzsorte doppelt so teuer.",
]


func _ready() -> void:
	megawelt = _teil("res://megawelt.gd", "Megawelt")
	posten = _teil("res://posten.gd", "Posten")
	ww = _teil("res://wegweiser.gd", "Wegweiser")
	klima = _teil("res://klima.gd", "Klima")
	karawane = _teil("res://karawane.gd", "Karawane")
	spaet = _teil("res://spaetzonen.gd", "Spaet")
	insel = _teil("res://insel.gd", "Insel")
	wald = _teil("res://waldzonen.gd", "Wald")
	ecken = _teil("res://ecken.gd", "Ecken")
	bahn = _teil("res://bahn.gd", "Bahn")
	schildinsel = _teil("res://schildinsel.gd", "Schildinsel")
	himmel = _teil("res://himmel.gd", "Himmel")
	verborgen = _teil("res://verborgen.gd", "Verborgen")
	grossmomente = _teil("res://grossmomente.gd", "Grossmomente")
	main.grossmomente = grossmomente
	neu = _teil("res://waldneu.gd", "Waldneu")
	blick = _teil("res://wegblick.gd", "Wegblick")


func _teil(pfad: String, n: String) -> Node:
	var t: Node = load(pfad).new()
	t.name = n
	t.set("main", main)
	t.set("d", self)
	add_child(t)
	return t


func bauen() -> void:
	posten.bauen()
	ww.bauen()
	klima.bauen()
	karawane.bauen()
	insel.bauen()
	wald.bauen()
	bahn.bauen()


## Bäume und Gras wachsen nicht auf Außenposten, Wegweisern und dem Karawanen-Platz
func frei_halten(p: Vector3) -> bool:
	return posten.frei_halten(p) or ww.frei_halten(p) or karawane.frei_halten(p) or preload("res://affendorf.gd").frei(p) or spaet.frei_halten(p)


func target(pos: Vector3) -> Array:
	for t in [grossmomente, himmel, karawane, posten, ww, spaet, insel, ecken, wald, bahn, neu, schildinsel, verborgen]:
		var r: Array = t.target(pos)
		if not r.is_empty():
			return r
	return []


func prompt(t: Array) -> String:
	return t[1].prompt(t)


func use(t: Array) -> void:
	t[1].use(t)


## Verkaufs-Preis je Weg: nasses Holz (Regenzeit, nicht im Holzhof) und großes Lager am Außenposten
func preis_mult(quelle: String, pos: Vector3) -> float:
	return klima.nass_mult(quelle) * posten.bonus_mult(quelle, pos)


func headless() -> bool:
	return DisplayServer.get_name() == "headless"


## gemeinsame Hilfe: schaut die Kamera des lokalen Spielers auf den Weltpunkt?
func schaut(ziel: Vector3, reich: float, genau := 0.82) -> bool:
	var lp = main.local_player
	if lp == null or lp.cam == null or main.overlay_kind != "" or main.build_mode:
		return false
	if main._flat(lp.global_position).distance_to(main._flat(ziel)) > reich:
		return false
	return main.interact.blick(ziel, self) > genau


func teil(mesh: String, parent: Node3D, pos := Vector3.ZERO, ry := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(GLB, mesh)
	mi.position = pos
	mi.rotation.y = ry
	mi.visibility_range_end = 260.0
	parent.add_child(mi)
	return mi


func schild(text: String, parent: Node3D, pos: Vector3, size: int, col: Color, ry := 0.0) -> Label3D:
	var l := Label3D.new()
	l.font = main.font_bold
	l.text = text
	l.font_size = size
	l.pixel_size = 0.0045
	l.modulate = col
	l.outline_size = 0
	l.position = pos
	l.rotation.y = ry
	l.visibility_range_end = 120.0
	parent.add_child(l)
	return l


func selbsttest() -> Array:
	var f := []
	var sicher: Dictionary = main.prog.duplicate(true)  # Tests zählen Holz/XP: danach alles wie vorher
	f.append_array(klima.selbsttest())
	f.append_array(posten.selbsttest())
	f.append_array(ww.selbsttest())
	f.append_array(karawane.selbsttest())
	f.append_array(spaet.selbsttest())
	f.append_array(insel.selbsttest())
	f.append_array(wald.selbsttest())
	f.append_array(ecken.selbsttest())
	f.append_array(bahn.selbsttest())
	f.append_array(schildinsel.selbsttest())
	f.append_array(neu.selbsttest())
	f.append_array(himmel.selbsttest())
	f.append_array(verborgen.selbsttest())
	f.append_array(megawelt.selbsttest())
	f.append_array(blick.selbsttest())
	main.prog = sicher
	return f


func posen() -> void:
	posten.posen()
	ww.posen()
	klima.posen()
	karawane.posen()


## --u122check: nichts darf ineinander stecken
func check() -> void:
	await get_tree().create_timer(12.0).timeout
	main.unlocked_zone = main.MAX_ZONE
	posten.zonen_bauen()
	ww.zeigen()
	await get_tree().create_timer(1.0).timeout
	var n := 0
	for k in posten.knoten:
		var nd: Node3D = posten.knoten[k].node
		main.build_all_near(nd.global_position)
		await get_tree().process_frame
		for z in main.stationen._treffer(nd, main.find_children("*", "MeshInstance3D", true, false), posten.PLATZ):
			if str(z.get_path()).contains("Wegweiser_p%d/" % k):  # der eigene Wegweiser gehört zum Posten
				continue
			print("U122CHECK posten ", k, " ", z.get_path(), " ", z.global_position)
			n += 1
		for t in main.t_pos.size():
			if main.t_state[t] == 0 and main.t_pos[t].distance_to(Vector2(nd.global_position.x, nd.global_position.z)) - main.tree_r(t) < 5.3:
				print("U122CHECK posten ", k, " baum ", main.t_pos[t])
				n += 1
	for w in ww.posts:
		for t in main.t_pos.size():
			if main.t_state[t] == 0 and main.t_pos[t].distance_to(Vector2(w.pos.x, w.pos.z)) - main.tree_r(t) < 1.6:
				print("U122CHECK wegweiser ", w.id, " baum ", main.t_pos[t])
				n += 1
	var kn: Node3D = karawane.node
	karawane.zeit_force = 0.5
	await get_tree().create_timer(0.5).timeout
	karawane._warten(karawane.phase())
	for z in await load("res://campcheck.gd").pruef(main):  # Modell gegen Modell. Die große Kiste vorher fand vor allem ihr eigenes Schild
		if "Kara" in z:
			print("U122CHECK karawane ", z)
			n += 1
	for t in main.t_pos.size():
		if main.t_state[t] == 0 and main.t_pos[t].distance_to(Vector2(kn.global_position.x, kn.global_position.z)) - main.tree_r(t) < 8.5:
			print("U122CHECK karawane baum ", main.t_pos[t])
			n += 1
	print("U122CHECK karawane ", kn.global_position, " posten ", posten.knoten.size(), " wegweiser ", ww.posts.size())
	print("U122CHECK fertig treffer=", n)
