extends "res://freunde217.gd"
## Runde 219 "Verrückt": gemeinsame Helfer für knopf, kopierer, sofa, redetag, erzaehler und verkehrt. Modelle: art/verrueckt219.py
## Bleibendes steht in prog.verr219 {Art: {Schlüssel: Zahl}}. Der Host schreibt, merke() schickt es allen.
## Die drei Orte im Wald kommen nacheinander (REIHE219), damit nicht alles auf einmal ruft.

const GV := "verrueckt219"
const Neu219 := preload("res://verr219.gd")
## [Modul, ab Zone, Satz zum ersten Mal]
const REIHE219 := [
	["knopf", 1, "Im Wald steht ein großer roter Knopf. Auf dem Schild steht: Nicht drücken! Folgt den Pfeilen am Boden."],
	["sofa", 3, "Im Wald steht ein Sofa mit Motor. Es hat vier Plätze und keine Bremse. Folgt den Pfeilen am Boden!"],
	["kopierer", 3, "Im Wald steht ein Kopierer, der Leute kopiert. Die Kopie arbeitet für dich. Sagt sie. Folgt den Pfeilen am Boden!"],
]
const ERST9_S := 150.0
const ABST9_S := 330.0

static var takt9 := 0.0          # Host: Zeit bis zur nächsten Sache


func offen() -> bool:
	return alle or probe or stand("da").has(str(get_meta("wo", "")))


## Alle anderen Orte der Zone suchen sich zuerst einen Platz, je Aufruf einer (sonst fände die große Fest-Wiese keinen mehr)
func _finden() -> bool:
	var fp: Dictionary = main.prog.get_or_add("fk_platz", {})
	if multiplayer.is_server() and not fp.has(str(node.name)):
		for m in fk.module:
			if m.get("wild") == wild and m.has_method("_finden") and not m is Neu219 and not fp.has(str(m.node.name)) and int(m.such_ab) <= Time.get_ticks_msec():
				m._finden()
				return false
	if super():
		return true
	if multiplayer.is_server() and wild < int(main.unlocked_zone):   # alles voll: eine Zone weiter ist bestimmt noch Platz
		wild += 1
		such_ab = 0
	return false


## Host, von knopf.gd aus: der nächste Ort kommt
func naechste(delta: float) -> void:
	if alle or not main.tutor.fertig() or main.anfangs_ruhe():
		return
	takt9 += delta
	if takt9 < (ERST9_S if stand("da").is_empty() else ABST9_S):
		return
	for r in REIHE219:
		if not stand("da").has(r[0]) and int(main.unlocked_zone) >= int(r[1]):
			takt9 = 0.0
			merke("da", r[0], 1)
			main._send_team(0, r[2])
			in_sek(4.0, func(): fk.wegvogel.zu_ort.rpc(r[0]))   # erst muss der Host den Platz gefunden haben
			return


func stand(art: String) -> Dictionary:
	var d = main.prog.get("verr219", {}).get(art, {})
	return d if d is Dictionary else {}


## Host
func merke(art: String, k: String, v: int) -> void:
	main.prog.get_or_add("verr219", {}).get_or_add(art, {})[k] = v
	gemerkt.rpc(art, stand(art))


@rpc("authority", "call_remote", "reliable")
func gemerkt(art: String, d: Dictionary) -> void:
	main.prog.get_or_add("verr219", {})[art] = d


## Host: Geld fürs Team, höchstens einmal am Camp-Tag je Spieler
func lohn(s: int, was: String, geld: float, satz: String) -> void:
	if not fk.heute_frei(s, was, 1):
		main._tell(s, main.tr(satz))
		return
	fk.heute_plus(s, was)
	var g: float = fk.preis(geld)
	main.money += g
	main._tell(s, "%s  +%s Geld" % [main.tr(satz), main.fmt(g)])


func neu219(mesh: String, eltern: Node3D, pos := Vector3.ZERO, gr := 1.0) -> MeshInstance3D:
	return ding(mesh, eltern, pos, gr, GV)


## Ist heute dieser verrückte Tag? (sondertag.gd)
func heute(art: String) -> bool:
	return fk.sondertag.an == art


## Spricht aus einem Ding heraus (Sprechblase neben dem Knoten)
func rede(n: Node3D, h: float, text: String, s := 3.0) -> void:
	if headless or not is_instance_valid(n):
		return
	if not n.has_meta("fig"):
		n.set_meta("fig", {"n": n})
	sagt(n.get_meta("fig"), h, tr(text), s)


func huepf(n: Node3D, hoch := 0.12) -> void:
	var y := n.position.y
	var tw := n.create_tween()
	tw.tween_property(n, "position:y", y + hoch, 0.09).set_ease(Tween.EASE_OUT)
	tw.tween_property(n, "position:y", y, 0.12).set_ease(Tween.EASE_IN)
