extends RefCounted
## Update 185: was am Mega-Baum zu tun ist. Eine Zeile je Aufgabe, dazu Opas Sätze und die Briefe.

## Stufe -> Aufgaben der Reihe nach (7: je nach Entscheidung)
const STUFEN := {1: ["tor", "wurzel", "lift"], 2: ["keil", "bernstein", "lift"], 3: ["balken", "tier", "lift"], 4: ["baum", "stufe", "lift"], 5: ["ast", "lift", "schau"], 6: ["wahl"]}
const FAELLEN := ["kerbe", "saege", "spalt"]
const STEHEN := ["heim"]

## n = wie viele Teile, sek = Sekunden Hacken je Teil (allein), schlag = Hammerschläge oder Züge je Teil, name = auf der Leiste, ziel = was zu tun ist
const ART := {
	"tor": {"n": 5, "sek": 12.0, "name": "Wurzelgitter", "titel": "DAS WURZELTOR", "ziel": "Vorne am Stamm ist ein Tor aus Wurzeln. Hackt es auf!"},
	"wurzel": {"n": 5, "sek": 15.0, "name": "Wurzelstrang", "titel": "DIE WURZELHÖHLE", "ziel": "Fünf Wurzeln halten das Harz-Herz fest. Hackt sie durch!"},
	"keil": {"n": 4, "sek": 14.0, "name": "Keil", "titel": "DIE HARZKAMMER", "ziel": "Holt Keile aus der Kiste, setzt sie in die leuchtenden Risse und hackt sie hinein. Dann läuft das Harz ab."},
	"bernstein": {"n": 3, "sek": 22.0, "name": "Bernstein", "titel": "DER WEG IST ZU", "ziel": "Auf der Rampe liegen Brocken aus Bernstein. Hackt den Weg frei!"},
	"balken": {"n": 4, "schlag": 8, "name": "Balken", "titel": "DIE KAPUTTE BRÜCKE", "ziel": "Draußen am Stamm fehlen vier Stücke vom Weg. Holt Balken aus der Stadt und hämmert sie fest."},
	"tier": {"n": 4, "name": "Tiere", "titel": "DIE STADT DER TIERE", "ziel": "Die Tiere trauen sich nicht nach Hause. Tragt jedes zu seinem Pilzhaus."},
	"baum": {"n": 5, "sek": 12.0, "name": "Baum auf dem Ast", "titel": "DER AST-WALD", "ziel": "Auf dem Riesenast wächst ein ganzer Wald. Fällt fünf Bäume für die neue Treppe, jeder reißt noch einen mit."},
	"stufe": {"n": 4, "schlag": 12, "name": "Treppe", "titel": "DIE TREPPE ZUR KRONE", "ziel": "Holt Stämme vom Stapel und baut die Treppe bis in die Krone."},
	"ast": {"n": 3, "sek": 26.0, "name": "Sturm-Ast", "titel": "ÜBER DEN WOLKEN", "ziel": "Hier oben schlagen drei wilde Äste um sich. Hackt sie ab!"},
	"lift": {"n": 1, "schlag": 10, "name": "Korb-Aufzug", "titel": "DER KORB-AUFZUG", "ziel": "Baut hier einen Halt für den Korb-Aufzug. Dann müsst ihr den Weg nie wieder laufen."},
	"schau": {"n": 1, "name": "", "titel": "DA IST ETWAS", "ziel": "Der Sturm hält den Atem an. In der Krone bricht die Borke auf. Schaut hinein!"},
	"wahl": {"n": 0, "name": "", "titel": "IHR ENTSCHEIDET", "ziel": "Fällen oder stehen lassen? Fahrt nach unten und stellt euch alle zusammen in einen Kreis."},
	"kerbe": {"n": 3, "sek": 29.0, "name": "Fallkerbe", "titel": "DIE FALLKERBE", "ziel": "Hackt die große Kerbe in den Stamm. Dorthin fällt er dann."},
	"saege": {"n": 1, "schlag": 48, "name": "Riesensäge", "titel": "DIE RIESENSÄGE", "ziel": "Zieht an der Riesensäge, immer schön langsam im Takt."},
	"spalt": {"n": 3, "sek": 16.0, "name": "Fällkeil", "titel": "DER LETZTE SCHLAG", "ziel": "Er wackelt schon. Schlagt hinten die Fällkeile hinein!"},
	"heim": {"n": 5, "schlag": 16, "name": "Zuhause", "titel": "EIN ZUHAUSE", "ziel": "Macht aus jeder Etage ein Zuhause. Der Korb bringt euch überall hin."},
}
const HINWEIS := {
	"keil": "Hol erst einen Keil aus der Kiste und setz ihn in einen leuchtenden Riss.",
	"": "Hier ist nichts zu hacken. Der goldene Pfeil zeigt dir, wo es weitergeht."}
const ETAGE_N := ["Wurzelhöhle", "Harzkammer", "Stadt der Tiere", "Ast-Wald", "Krone"]
const HEIM_N := ["die große Tafel", "das warme Harzbad", "die Lichter der Stadt", "die Hütte auf dem Ast", "euren Platz in der Krone"]
const OPA_SAGT := ["Opa: Na. Ihr seid ja wirklich ganz oben angekommen.", "Opa: Die zwei da, das sind Hauke und ich. Da waren wir sechs.",
	"Opa: Den Baum haben wir gepflanzt. Jeden Tag eine Kanne Wasser.", "Opa: Dann ist Hauke in den Schnee gezogen. Und ich habe auf den Baum aufgepasst.",
	"Opa: Darum habe ich ihn nie gefällt. Den einen nicht.", "Opa: Jetzt ist er alt, und du bist dran. Entscheidet ihr. Ich bin nicht böse, egal was."]
const BRIEF := {
	"faellen": "Na, das hat gerumst! Das hat Hauke bestimmt bis in den Schnee gehört.\n\nAus so einem Baum wird ein gutes Schiff. Fahrt hin und grüßt ihn von mir. Neben der Kiste wächst schon ein neuer Trieb. Den gieße ich.\n\nEuer Opa Ewald",
	"stehen": "Ihr habt ihn stehen lassen. Ich habe da was im Auge.\n\nDie Tiere bleiben, und oben ist jetzt mehr los als im Camp. Nehmt die abgebrochenen Äste für ein Schiff und grüßt Hauke im Schnee von mir.\n\nEuer Opa Ewald"}
