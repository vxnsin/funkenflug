# Konzept

Ein eigenständiges Desktop-Spiel (Windows, Mac, Linux), gebaut mit **Godot 4**. In der 3D-Ego-Perspektive im Pixel-Look spielt man eine*n neue*n Azubi beim fiktiven Online-Händler **„BrandNeu Versand GmbH“**: In mehreren Missionen erkennt man Brandgefahren, bekämpft Brände richtig und bringt im Ernstfall alle Kolleg*innen sicher zum Sammelplatz. Modelle und Maps entstehen selbst in Blender (Export als `.glb`), Texturen, Texte und Quellcode ebenfalls. Der Quellcode erscheint offen auf GitHub.

> Hinweis: Die erste Version des Projekts war ein Minecraft-Spielmodus ([vxnsin/lass-nichts-anbrennen](https://github.com/vxnsin/lass-nichts-anbrennen)). Sie wird nicht weiterentwickelt. Handlung, Missionen und Lernziele stammen von dort, die Umsetzung ist neu. Den technischen Fahrplan beschreibt [plan.md](plan.md).

## Spielprinzip und Steuerung

- **Einzelspiel zuerst.** Alle Missionen sind allein spielbar. Ein Mehrspieler-Modus ist nur ein optionales Extra (siehe „Wenn Zeit bleibt“).
- **Ego-Perspektive:** Man läuft durch die Räume, schaut sich um und untersucht Dinge. Das Fadenkreuz in der Bildmitte markiert, worauf man zielt.
- **Interaktion:** Zielt man auf etwas Benutzbares, erscheint ein Hinweis wie „E: Melden“ oder „E: Aufheben“. Mit **E** wird benutzt, mit **linker Maustaste** gelöscht, gemeldet oder ausgewählt.

| Eingabe | Aktion |
|---|---|
| W A S D | Laufen |
| Maus | Umsehen |
| Shift | Rennen |
| Strg / C | Ducken (wichtig bei Rauch) |
| E | Benutzen, Aufheben, Tür öffnen, Gefahr melden |
| Linke Maustaste | Löscher sprühen, Auswahl bestätigen |
| Mausrad / 1–5 | Gegenstand im Schnellzugriff wechseln |
| Tab | Brandschutz-Pass und aktuelle Aufgaben |
| Esc | Pause und Menü |

- **Gegenstände:** Man trägt höchstens einen Gegenstand in der Hand (z. B. Löscher, Löschdecke, Handscanner). Es gibt kein Inventar-Management, nur einen kleinen Schnellzugriff.
- **Fehler werden erklärt, nicht bestraft.** Wer falsch handelt, sieht die Folge (z. B. Stichflamme) und bekommt danach kurz erklärt, warum. Jede Mission lässt sich wiederholen.

## Look und Oberfläche

- **Pixel-Style:** Kleine Texturen (16x16 bis 64x64) ohne Glättung, kantige Modelle, eine gemeinsame Farbpalette. Das 3D-Bild wird in niedriger Auflösung gerendert und hochskaliert. Brandschutzzeichen haben die echten Farben nach ASR A1.3 (Rot, Grün, Gelb, Blau).
- **HUD:** Fadenkreuz, Interaktionshinweis, Missionsaufgabe oben links, Timer (wo es ein Zeitlimit gibt), Anzeige des Gegenstands in der Hand. Keine Lebensanzeige, bei Rauch nur eine Warnung am Bildrand.
- **Textboxen:** Frau Funke und Löschi erklären in Dialogfeldern am unteren Rand, Infotafeln öffnen sich beim Anschauen als Lesefenster.
- **Brandschutz-Pass:** Menü mit einem Stempel pro abgeschlossener Mission. Der Fortschritt wird lokal gespeichert.
- **Menü:** Start, Missionsauswahl, Einstellungen (Lautstärke, Mausempfindlichkeit, Sprache), Credits (aus `CREDITS.md`).
- **Daten:** Missionen, Quizfragen, Gefahrenlisten und Texte liegen in `data/` (YAML), damit man sie ohne Code ändern kann. Räume sind Godot-Szenen, die aus Blender-Maps (`.glb`) entstehen.

## Lernziele

Jede Mission deckt Module des offiziellen Unterrichtskonzepts ab. So lässt sich in der Beitragsbeschreibung zeigen, dass wir das Thema verstanden haben.

| JWSL-Modul | Mission im Spiel |
|---|---|
| 1 Warum Brandschutz wichtig ist | Hub/Tutorial |
| 2 Wie entsteht ein Brand? Branddreieck | M1 Branddreieck-Labor |
| 3 Brandschutz in Betrieb und Berufsschule | Hub + M2 |
| 4 Baulicher und technischer Brandschutz | M2 Büro (Brandschutztür, Rauchmelder, Fluchtwege) |
| 5 Organisatorischer Brandschutz und Rollen | M5 Finale (Brandschutz-/Evakuierungshelfer*in) |
| 6 Verhalten im Brandfall | M5 Finale |
| 7 Erste Hilfe im Brandfall | M5 Finale (Ersthelfer*in-Rolle) |
| 8 Wie kann ein Brand gelöscht werden? | M4 Pausenküche & Feuerlöscher-Training |
| 9 Elektrische Gefahren & Lithium-Ionen-Akkus | M3 Retourenlager |

## Kampagne

**Rahmenhandlung:** Erster Ausbildungstag bei der BrandNeu Versand GmbH. Frau Funke, die Brandschutzbeauftragte, nimmt dich unter ihre Fittiche. Mit dabei ist das Maskottchen **„Löschi“**, ein kleiner Feuerlöscher mit Gesicht, der Tipps gibt. Nach jeder Mission gibt es einen Stempel im **Brandschutz-Pass**. Mit vollem Pass startet das Finale.

Grundprinzip: **Fehler werden erklärt, nicht bestraft.** Wer falsch handelt, sieht die Folge (z. B. Stichflamme) und bekommt danach kurz erklärt, warum.

### Hub – Berufsschule & Firmengelände (Tutorial)
- Start im Klassenzimmer, Missions-Tafel mit Brandschutz-Pass
- Tutorial: Flucht- und Rettungsplan lesen, Sammelplatz finden, grüne Rettungszeichen von roten Brandschutzzeichen unterscheiden
- Infotafeln: „Warum Brandschutz?“, Brandschutzordnung Teil A/B/C kurz erklärt
- Türen und Figuren, über die man zu den Missionen kommt (E zum Auswählen)
- Steuerung wird hier Schritt für Schritt eingeführt

### M1 – Das Branddreieck (Labor/Werkstatt)
- Puzzle: Drei Brände, jedes Mal muss eine Seite des Branddreiecks entfernt werden (Brennstoff, Sauerstoff, Zündquelle/Wärme). Per E das passende Objekt bedienen
- Beispiele: Deckel auf Metallbehälter (Sauerstoff), Gasventil zu (Brennstoff), Lötkolben aus und weglegen (Zündquelle)
- Abschluss: Mini-Quiz mit 3 Fragen

### M2 – Gefahren-Detektiv im Büro (Suchspiel)
- Zeitlimit (z. B. 5 Min.), 10 versteckte Gefahren finden und per **E** „melden“:
  - Mehrfachsteckdosen hintereinander gesteckt
  - Kabel mit beschädigter Isolierung
  - Brandschutztür mit Holzkeil offengehalten
  - Fluchtweg mit Kartons zugestellt
  - Feuerlöscher hinter Regal verdeckt
  - Papierstapel direkt am Heizlüfter
  - Kaffeemaschine/Wasserkocher läuft unbeaufsichtigt
  - Aufgeblähte Powerbank lädt auf dem Schreibtisch
  - Rauchmelder abgeklebt
  - Zigarettenreste im Papierkorb
- Bewertung: gefundene Gefahren, Zeit, falsch gemeldete Dinge

### M3 – Akku-Alarm im Retourenlager (E-Commerce-Bezug)
- Retouren-Annahme: Pakete öffnen und Akkus prüfen (intakt / beschädigt / gebläht). Beschädigte kommen in die **Akku-Quarantänebox**, nicht ins normale Regal
- Ladezone für Handscanner/Flurförderzeuge: falsche Ladegeräte, Laden auf Karton, ungesicherte Ladekabel finden
- Event: Ein übersehener Akku gerät in **thermisches Durchgehen**. Richtig: Abstand, Alarm auslösen, Feuerwehr rufen, Raum verlassen, Tür schließen. Nur bei sehr kleinem Gerät ein Löschversuch nach Anweisung
- Fakt im Spiel: Elektrizität ist seit Jahren für rund 30 % der vom IFS untersuchten Brände verantwortlich, Akkus mit wachsendem Anteil

### M4 – Fettbrand in der Pausenküche + Feuerlöscher-Training
- Teil A: Topf mit Öl auf dem Herd fängt Feuer.
  - Falsch (Wasser) → Fettexplosion als Effekt, danach Erklärung
  - Richtig: Herd aus, Deckel drauf oder Löschdecke, Fettbrandlöscher (Brandklasse F)
- Teil B: **Löscher-Wand**. Zu jedem Brand den passenden Löscher wählen:
  - A: Papier/Holz
  - B: Lösungsmittel
  - C: Gas
  - D: Metall
  - F: Fett
  - Elektrogerät (keine eigene Brandklasse, Löscher mit Spannungsangabe, z. B. CO₂)
- Teil C: **Handhabung**. Sicherung ziehen, mit Windrichtung, Flächenbrand von vorn nach hinten, Tropfbrand von oben nach unten, Wandbrand von unten nach oben. Stoßweise löschen, mehrere Löscher gleichzeitig statt nacheinander, auf Wiederentzündung achten. Benutzte Löscher nicht zurückhängen, sondern melden.

### M5 – Ernstfall im Logistikzentrum (Finale)
- Großbrand mit Rauchausbreitung. Rauch nimmt Sicht (Bildeffekt) und setzt eine Zeitwarnung in Gang, geduckt laufen (Strg/C) hilft.
- Rollen. Im Einzelspiel wechselt man nacheinander durch alle Aufgaben, die anderen Rollen übernehmen computergesteuerte Kolleg*innen:
  - **Brandschutzhelfer*in**: Löschversuch nur ohne Eigengefährdung
  - **Evakuierungshelfer*in**: Räume kontrollieren, Türen schließen, Personen mit eingeschränkter Mobilität helfen
  - **Ersthelfer*in**: Person mit brennender Kleidung → Löschdecke/am Boden wälzen, Notruf, Verbrennung versorgen
  - **Notruf**: Dialog mit den W-Fragen (Wo? Was? Wie viele? Wer meldet? Auf Rückfragen warten)
- Pflichtschritte: Ruhe bewahren → Druckknopfmelder → Notruf 112 → andere warnen → **kein Aufzug** → grünen Fluchtwegschildern folgen → Sammelplatz → Vollzähligkeit melden
- Ende: Feuerwehr kommt an, Auswertung (Zeit, Pflichtschritte, Fehler), Brandschutz-Pass wird zum **Abschlusszertifikat**

### Wenn Zeit bleibt
- **Mehrspieler-Finale** (optional, 2–6 Spieler*innen im LAN): Die Rollen von M5 übernehmen echte Spieler*innen
- **Quiz-Arena** (Klasse gegen Klasse) mit Fragen aus einer YAML-Datei
- Highscore-Tafel im Hub
- Englische Übersetzung

## Faktencheck

Jede Infotafel und jede Quizfrage bekommt eine Quelle. Vor dem Release prüft die Lehrkraft oder die Brandschutzbeauftragte des Ausbildungsbetriebs die Texte.

- JWSL-Unterrichtskonzept: 9 Module mit Wissensseiten und Arbeitsblättern. **Wichtigste Quelle**, Texte daran ausrichten (v. a. Wissensseiten 6, 7, 8, 9)
- ASR A2.2 „Maßnahmen gegen Brände“: Brandklassen, Löscher-Kennzeichnung, Brandschutzhelfer (in der Regel 5 % der Beschäftigten)
- DIN EN 2 Brandklassen: A fest, B flüssig, C Gase, D Metalle, F Speisefette; Elektro ohne eigene Klasse
- Brandschutzordnung Teil A (DIN 14096): Ruhe bewahren, Brand melden, in Sicherheit bringen, Löschversuch unternehmen
- IFS/GDV: Elektrizität als häufigste Brandursache (~30 %), Akku-Anteil steigt
- **Noch abgleichen** mit JWSL-Wissensseite 7: genaue Erste-Hilfe-Schritte bei Verbrennungen (Kühlen ja/wie lange)

## Quellen

- BGHW eMagazin: <https://hundertprozent.bghw.de/azubis-lass-nichts-anbrennen>
- JWSL: <https://www.jwsl.de/>, Unterrichtskonzept: <https://www.jwsl.de/lehrkraefte/unterrichtskonzept>
- DGUV Pressemitteilung: <https://dguv.de/de/mediencenter/pm/jwsl-2026-27.jsp>
- ASR A2.2 (Volltext): <https://umwelt-online.de/recht/arbeitss/arbst.vo/arbst.rl/a2_2.htm>
- Elektrizität als Brandursache: <https://www.hessenschau.de/panorama/elektrizitaet-ist-brandursache-nummer-eins-v1,kurz-technik-brandursache-100.html>
- Akkubrände: <https://www.dieversicherer.de/versicherer/wohnen/news/akkubraende-143978>
- Brandschutzordnung Teil A, Muster für Schulen: <https://nibis.de/uploads/redmey/Musterkonzepte/Arbeitsschutz_Gesundheitsmanagem/Muster-BSO-Schulen_10-2018.pdf>
