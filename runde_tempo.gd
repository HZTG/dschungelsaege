extends RefCounted
## Wie lang eine neue Runde dauert. Alle Zahlen dafür stehen hier und hängen nur an der Runde. In Runde 1 ist alles mal 1.
## Gemessen mit dem Prüf-Spieler (--simrunden): ohne diese Regeln war Runde 2 nach fünf Stunden vorbei, das Ziel sind 10 bis 14.
## Runden-Level: fängt in jeder Runde bei 1 an und öffnet die Hecken. Das Holzfäller-Level bleibt, daran hängen die Werte-Punkte.

const ERFAHRUNG := 0.95       # so viel vom Bedarf des Holzfäller-Levels braucht das Runden-Level in Runde 2. Mit den mitgebrachten Äxten und Punkten gemessen: 1.25 waren 18 Stunden
const ERFAHRUNG_MEHR := 0.05  # und so viel kommt in jeder weiteren Runde dazu, damit keine schneller ist als die davor
const PREIS := 20             # Axt, Rucksack, Mühle, Upgrades: Runde 2 mal 20, Runde 3 mal 40. Die goldenen Blätter wachsen genauso


static func erfahrung(runde: int) -> float:
	return 1.0 if runde < 2 else ERFAHRUNG + ERFAHRUNG_MEHR * (runde - 2)


static func preis(runde: int) -> int:
	return 1 if runde < 2 else PREIS * (runde - 1)
