extends Node
## Freunden beitreten mit einem kurzen, immer gleichen Code: auch übers Internet, ohne Router-Einstellung.
## (Platzhalter: die Verbindung kommt gleich, die Namen hier unten bleiben so)

signal stand(text: String, laeuft: bool)   # Fortschritt beim Beitreten; laeuft=false: fertig oder gescheitert
signal freunde_neu                         # Liste unten hat sich geändert

var main: Node


## Der eigene Code, bleibt für immer gleich, z. B. "KQ3-7XB"
func mein_code() -> String:
	return "KQ3-7XB"


## [{code, name, an (spielt gerade), spieler, version}], wer gerade spielt zuerst
func freunde() -> Array:
	return []


func vergessen(_code: String) -> void:
	freunde_neu.emit()


## code: Freundes-Code, alter 7er-Code oder IP
func beitreten(_code: String) -> void:
	stand.emit("Suche deinen Freund ...", true)


func abbrechen() -> void:
	stand.emit("", false)
