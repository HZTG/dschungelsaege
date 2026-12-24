extends RefCounted
## Prüft eine geladene Update-Datei, bevor sie das Spiel ersetzt. Jede Datei darin trägt ihre eigene Prüfsumme (MD5).
## Eine halbe oder beschädigte Datei würde sonst eingesetzt und das Spiel ginge danach nicht mehr auf.

const KOPF := 0x43504447        # "GDPC"
const DATEIEN_MAX := 100000


## Alles da und unbeschädigt? (40 MB dauern etwa eine Fünftelsekunde)
static func pck_ok(pfad: String) -> bool:
	var f := FileAccess.open(pfad, FileAccess.READ)
	if f == null or f.get_length() < 104 or f.get_32() != KOPF or f.get_32() != 2:
		return false
	f.seek(20)
	var flags := f.get_32()
	var ab := f.get_64()
	f.seek(96)
	var zahl := f.get_32()
	if flags & 1 or zahl == 0 or zahl > DATEIEN_MAX:
		return false
	var liste := []
	for i in zahl:
		var lang := f.get_32()
		if lang > 4096 or f.get_position() + lang + 36 > f.get_length():
			return false
		f.seek(f.get_position() + lang)
		liste.append([f.get_64(), f.get_64(), f.get_buffer(16), f.get_32()])
	for e in liste:
		if e[3] & 2:   # nur ein Lösch-Eintrag
			continue
		if ab + e[0] + e[1] > f.get_length():
			return false
		if e[1] == 0:
			continue
		f.seek(ab + e[0])
		var h := HashingContext.new()
		h.start(HashingContext.HASH_MD5)
		h.update(f.get_buffer(e[1]))
		if h.finish() != e[2]:
			return false
	return true


static func selbsttest() -> Array:
	var f := []
	var p := "user://update_probe.pck"
	var quelle := "user://update_probe.txt"
	var d := FileAccess.open(quelle, FileAccess.WRITE)
	d.store_string("Holz".repeat(5000))
	d.close()
	var packer := PCKPacker.new()
	packer.pck_start(p)
	packer.add_file("res://probe_a.txt", quelle)
	packer.add_file("res://probe_b.txt", quelle)
	packer.flush()
	packer = null
	if not pck_ok(p):
		f.append("update: gute Datei abgelehnt")
	var gut := FileAccess.get_file_as_bytes(p)
	var krumm := gut.duplicate()
	krumm[gut.size() - 200] ^= 1
	var nullen := gut.duplicate()
	for i in range(gut.size() / 2, gut.size()):
		nullen[i] = 0
	for x in [gut.slice(0, gut.size() / 2), krumm, nullen, "<html>Bitte anmelden</html>".repeat(20).to_utf8_buffer(), PackedByteArray()]:
		d = FileAccess.open(p, FileAccess.WRITE)
		d.store_buffer(x)
		d.close()
		if pck_ok(p):
			f.append("update: kaputte Datei angenommen (%d Bytes)" % x.size())
	for x in [p, quelle]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(x))
	return f
