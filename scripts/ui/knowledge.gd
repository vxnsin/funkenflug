class_name Knowledge
extends RefCounted
## Wissensseiten im Brandschutz-Pass. Jede Seite wird durch eine Mission freigeschaltet (mission = Index, -1 = sofort da).
## Fachliche Grundlage: Unterrichtskonzept "Jugend will sich-er-leben" (DGUV) zum Thema Brandschutz.

const PAGES: Array = [
	{"id": "grundregeln", "mission": -1, "titel": "Verhalten im Brandfall",
		"text": "1. Ruhe bewahren.\n2. Brand melden: Notruf 112 oder Druckknopfmelder.\n3. In Sicherheit bringen: gefährdete Personen warnen, Fluchtwegen folgen, keinen Aufzug benutzen.\n4. Löschversuch unternehmen, aber nur, wenn du dich dabei nicht selbst gefährdest.\n\nMenschenleben gehen immer vor Sachwerten."},
	{"id": "branddreieck", "mission": 0, "titel": "Das Branddreieck",
		"text": "Ein Feuer braucht drei Dinge gleichzeitig: einen brennbaren Stoff, Sauerstoff und Wärme (Zündquelle). Fehlt eines davon, erlischt das Feuer.\n\n- Brennstoff entziehen: Gasventil schließen, brennbares Material wegräumen.\n- Sauerstoff entziehen: Deckel drauf, Löschdecke, Schaum.\n- Wärme entziehen: mit Wasser kühlen.\n\nDarauf beruht jedes Löschmittel."},
	{"id": "brandgefahren", "mission": 1, "titel": "Brandgefahren im Büro",
		"text": "Die meisten Brände entstehen durch Kleinigkeiten:\n- Mehrfachsteckdosen nicht hintereinander stecken.\n- Beschädigte Kabel und Geräte sofort aus dem Verkehr ziehen und melden.\n- Heizlüfter und Ladegeräte nie auf oder neben Papier.\n- Brandschutztüren nie mit einem Keil offen halten.\n- Rauchmelder nie abkleben.\n- Fluchtwege, Notausgänge und Feuerlöscher immer frei halten."},
	{"id": "akkus", "mission": 2, "titel": "Lithium-Ionen-Akkus",
		"text": "Akkus können durch Beschädigung, Hitze, Überladen oder falsche Ladegeräte in Brand geraten. Dabei entstehen giftige Gase, und der Brand kann sich immer wieder neu entzünden.\n\n- Aufgeblähte, beschädigte oder heiße Akkus nicht mehr benutzen.\n- Sie gehören in eine Quarantänebox (zum Beispiel mit Sand oder Vermiculit).\n- Nur passende, geprüfte Ladegeräte verwenden.\n- Nicht unbeaufsichtigt auf brennbaren Flächen laden."},
	{"id": "fettbrand", "mission": 3, "titel": "Fettbrand und Löschmittel",
		"text": "Brennendes Fett oder Öl niemals mit Wasser löschen! Das Wasser verdampft schlagartig und reißt das brennende Fett mit: Es entsteht eine Stichflamme (Fettexplosion).\n\nRichtig: Herd ausschalten, Deckel oder Löschdecke drauf, Fettbrandlöscher (Brandklasse F) benutzen.\n\nBrandklassen:\nA feste Stoffe · B Flüssigkeiten · C Gase · D Metalle · F Speisefette und -öle.\nBei Elektrogeräten erst den Strom abschalten und einen Löscher wählen, der für Spannung zugelassen ist, zum Beispiel CO2."},
	{"id": "notruf", "mission": 4, "titel": "Notruf und Erste Hilfe",
		"text": "Notruf 112. Die W-Fragen:\n- Wo ist es passiert?\n- Was ist passiert?\n- Wie viele Verletzte?\n- Wer meldet?\n- Warten auf Rückfragen. Nicht selbst auflegen!\n\nBei Verletzten: Eigenschutz beachten, Verletzte aus dem Gefahrenbereich bringen, Notruf, Erste Hilfe leisten. Brennende Kleidung mit einer Decke ersticken oder die Person auf dem Boden rollen lassen. Brandwunden mit handwarmem Wasser kühlen, nicht mit Eis."},
	{"id": "fluchtwege", "mission": 5, "titel": "Fluchtwege und Zeichen",
		"text": "Grüne Rettungszeichen zeigen den Weg nach draußen. Rote Zeichen markieren Brandschutzeinrichtungen wie Feuerlöscher und Druckknopfmelder.\n\n- Der Flucht- und Rettungsplan zeigt: Wo bin ich? Wo sind Fluchtwege, Löscher und der Sammelplatz?\n- Notausgänge müssen sich jederzeit ohne Schlüssel von innen öffnen lassen.\n- Im Brandfall nie den Aufzug benutzen.\n- Ist ein Weg verraucht, den zweiten Fluchtweg nehmen.\n- Am Sammelplatz melden, damit niemand vermisst wird."},
	{"id": "brandschutzhelfer", "mission": 6, "titel": "Brandschutzhelfer und Löschtechnik",
		"text": "Brandschutzhelfer sind Beschäftigte, die für die Brandbekämpfung im Entstehungsstadium ausgebildet sind. Sie helfen auch bei der Räumung.\n\nRichtig löschen:\n- Mit dem Wind (bzw. Luftzug) im Rücken löschen.\n- Flächenbrände von vorn nach hinten ablöschen.\n- Tropf- und Fließbrände von oben nach unten.\n- Mehrere Löscher gleichzeitig statt nacheinander einsetzen.\n- Nach dem Löschen auf Rückzündung achten.\n- Benutzte Löscher nicht zurückhängen, sondern melden."},
	{"id": "raeumung", "mission": 8, "titel": "Räumung und Ordnungsdienst",
		"text": "Brandschutz gilt auch in der Berufsschule. Bei Alarm:\n- Ruhe bewahren, alles liegen lassen, keine Taschen und Jacken holen.\n- Ordnungsdienst: Fenster schließen, Mitschüler*innen warnen, die nichts gehört haben (z. B. mit Kopfhörern).\n- Die Lehrkraft nimmt die Klassenliste mit.\n- Wer zuletzt geht, schließt die Tür (nicht abschließen).\n- Am Sammelplatz durchzählen. Fehlt jemand, sofort der Lehrkraft melden. Nie selbst zurück ins Gebäude!"},
	{"id": "verbrennungen", "mission": 9, "titel": "Erste Hilfe bei Verbrennungen",
		"text": "- Eigenschutz: Herd aus, Gefahr beseitigen.\n- Kleine Verbrennungen sofort etwa 10 Minuten mit handwarmem, fließendem Wasser kühlen. Kein Eis, kein eiskaltes Wasser.\n- Keine Hausmittel wie Butter, Mehl oder Zahnpasta.\n- Brandblasen nicht öffnen.\n- Keimfrei abdecken (Brandwunden-Kompresse), locker verbinden.\n- Brennende Kleidung: Person stoppen, Löschdecke von oben nach unten überwerfen oder am Boden wälzen lassen.\n- Bei großen Verbrennungen Notruf 112 und die Person warm halten (Rettungsdecke)."},
	{"id": "brandmeldeanlage", "mission": 7, "titel": "Brandmeldeanlage und Alleinarbeit",
		"text": "Eine Brandmeldeanlage erkennt Rauch oder Hitze über automatische Melder. Die Brandmeldezentrale zeigt an, welcher Melder ausgelöst hat. Sie kann die Feuerwehr direkt alarmieren.\n\n- Einen ausgelösten Melder nie selbst zurücksetzen.\n- Wer allein arbeitet, muss im Notfall Hilfe holen können.\n- Die Feuerwehr an der Zufahrt erwarten und einweisen.\n- Bei elektrischen Anlagen erst den Strom abschalten (zum Beispiel über den Not-Aus)."},
]


static func unlocked(p: Dictionary) -> bool:
	var m: int = p["mission"]
	return m < 0 or bool(Game.stamps[m])


static func unlocked_count() -> int:
	var n := 0
	for p: Dictionary in PAGES:
		if unlocked(p):
			n += 1
	return n
