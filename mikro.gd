extends Node
## Runde 215: das Mikrofon. Nur an, solange auf() bis zu() läuft, sonst gibt es im Spiel keinen Eingang.
## Der Eingang wird erst beim Halten geöffnet und danach ganz geschlossen: am Handy bleibt die Ausgabe sonst im Telefon-Modus und klingt dünn.
## Eigener, stummer Bus mit AudioEffectCapture: man hört sich nie selbst, also auch kein Pfeifen.

const BUS := "Mikrofon"
const RECHT := "android.permission.RECORD_AUDIO"
const F := preload("res://tierfilter.gd")
const STILL_S := 1.3        # so lange nur Nullen: da ist kein Mikrofon

signal erlaubt(ja: bool)

var pl: AudioStreamPlayer
var fang: AudioEffectCapture
var an := false
var pegel := 0.0
var zeit := 0.0
var werte := PackedFloat32Array()
var fehler := ""             # leer = alles gut, sonst ein Satz für den Spieler
var gehoert := false
var rest := 0.0              # Bruchteil beim Umrechnen auf 11025 Hz
var summe := 0.0
var zahl := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.get_name() == "Android":
		get_tree().on_request_permissions_result.connect(func(recht: String, ja: bool):
			if recht == RECHT:
				erlaubt.emit(ja))


## Darf das Spiel? true = ja. false = Android fragt gerade, die Antwort kommt über erlaubt
func frage() -> bool:
	return OS.get_name() != "Android" or RECHT in OS.get_granted_permissions() or OS.request_permission(RECHT)


func auf() -> bool:
	fehler = ""
	werte = PackedFloat32Array()
	zeit = 0.0
	pegel = 0.0
	rest = 0.0
	summe = 0.0
	zahl = 0
	gehoert = false
	if AudioServer.get_input_device_list().is_empty():
		fehler = "Hier ist kein Mikrofon angeschlossen."
		return false
	ProjectSettings.set_setting("audio/driver/enable_input", true)  # nur in diesem Lauf, project.godot bleibt aus
	if AudioServer.get_bus_index(BUS) < 0:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, BUS)
		AudioServer.set_bus_mute(i, true)
		fang = AudioEffectCapture.new()
		fang.buffer_length = 0.5
		AudioServer.add_bus_effect(i, fang)
	fang.clear_buffer()
	pl = AudioStreamPlayer.new()
	pl.stream = AudioStreamMicrophone.new()
	pl.bus = BUS
	add_child(pl)
	pl.play()
	an = true
	return true


## Mikrofon aus. Gibt die geputzte Aufnahme zurück, leer = nichts zu hören
func zu() -> PackedFloat32Array:
	if not an:
		return PackedFloat32Array()
	_holen()
	_aus()
	return F.putzen(werte)


func _aus() -> void:
	an = false
	pegel = 0.0
	if pl:
		pl.stop()
		pl.queue_free()
		pl = null
	ProjectSettings.set_setting("audio/driver/enable_input", false)


## Umrechnen: Mittelwert über so viele Werte, wie in einen Wert bei 11025 Hz passen
func nimm(v: PackedVector2Array, mix: float) -> void:
	var je := mix / F.RATE
	var laut := 0.0
	for x in v:
		var y := (x.x + x.y) * 0.5
		laut = maxf(laut, absf(y))
		summe += y
		zahl += 1
		rest += 1.0
		if rest >= je:
			rest -= je
			if werte.size() < F.MAX_WERTE:
				werte.append(summe / zahl)
			summe = 0.0
			zahl = 0
	gehoert = gehoert or laut > 0.0
	pegel = maxf(laut, pegel * 0.8)


func _holen() -> void:
	var n := fang.get_frames_available()
	if n > 0:
		nimm(fang.get_buffer(n), AudioServer.get_mix_rate())


func _process(delta: float) -> void:
	if not an:
		return
	zeit += delta
	_holen()
	if zeit > STILL_S and not gehoert:
		fehler = "Das Mikrofon ist stumm. Schau in den Einstellungen von deinem Gerät nach, ob das Spiel es benutzen darf."
		_aus()


func voll() -> bool:
	return zeit >= F.MAX_S


func _notification(was: int) -> void:
	if an and was in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_EXIT_TREE]:
		_aus()   # Spiel ist nicht mehr vorne: sofort aus
