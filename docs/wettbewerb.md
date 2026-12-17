# Wettbewerb

Beitrag zum JWSL-Kreativwettbewerb 2026/27 („Jugend will sich-er-leben“, Jahresthema *Brandschutz in
Ausbildung und Beruf*). **Einsendeschluss: 28.02.2027.**

## Vorgaben

| Vorgabe | Was das für uns heißt |
|---|---|
| Format frei, **Spiele ausdrücklich erlaubt** | Eigenständiges Spiel (Godot) ist zulässig |
| Video/Audio max. **2 Minuten** | Trailer/Gameplay-Video ≤ 2:00, Videoformular nötig |
| Upload max. **3 GB** (oder per Post an Landesverband) | Release-ZIPs: Desktop-Export für Windows, Mac und Linux + Anleitung + Video |
| Eigenständigkeitserklärung: **keine geschützten Elemente Dritter** | Keine gekauften Assets. **Creative-Commons-Material ist erlaubt** (laut Absprache), sofern die Lizenz es zulässt und es in `CREDITS.md` sowie in der Beitragsbeschreibung genannt wird (Regeln siehe unten). JWSL-/DGUV-Logo **nicht** ins Spiel einbauen, außer nach Rückfrage |
| **KI-Tools angeben**, eigene Leistung deutlich machen | In Beitragsbeschreibung Punkt 5 notieren, wofür KI genutzt wurde (z. B. Planung, Code-Hilfe) |
| Musikformular kennt nur: keine / JWSL-Musik / eigene | **Musik** (Hintergrundmusik, Trailer) nur eigene oder JWSL-Stücke. Für **Soundeffekte** (Alarm, Sirene, Sprühen) sind CC-Sounds okay |
| Zeit laut Formular: **8 Deutschstunden** | Im Unterricht vor allem Texte, Modelle und Programmieren außerhalb |
| DGUV darf Beitrag veröffentlichen/ändern | Passt zu einer offenen Lizenz auf GitHub |

## Lizenzregeln für fremde Assets

| Lizenz | Nutzen? | Pflicht |
|---|---|---|
| **CC0** / Public Domain | ✅ bevorzugt | Nichts, trotzdem in `CREDITS.md` eintragen |
| **CC BY** | ✅ | Urheber*in, Titel, Link, Lizenz nennen |
| **CC BY-SA** | ✅ mit Vorsicht | Wie CC BY. Veränderte Version muss unter derselben Lizenz stehen, also Asset-Lizenz des Repos daran ausrichten |
| **CC BY-NC** | ⚠️ vermeiden | Nur nicht-kommerziell. Kollidiert evtl. mit der Veröffentlichung durch die DGUV |
| **CC BY-ND** | ❌ | Keine Bearbeitung erlaubt, also nicht kürzen, schneiden oder umfärben |
| „Kostenlos“ ohne Lizenzangabe, YouTube-Rips, fremde Asset-Pakete ohne Lizenz | ❌ | Rechtlich unklar |

- **Gute Quellen:**
  - freesound.org (nach Lizenz filtern, CC0/CC BY)
  - Kenney.nl (CC0)
  - OpenGameArt.org (Lizenz pro Datei prüfen)
  - Pixabay Sounds (eigene Pixabay-Lizenz, Nutzung erlaubt)
- **`CREDITS.md`** im Repo: eine Zeile pro Asset mit Datei im Projekt, Titel, Urheber*in, Quelle-URL, Lizenz und Änderungen. Die Liste wird auch im Spiel angezeigt (Menüpunkt „Credits“) und kommt in die Beitragsbeschreibung (Abschnitt „Genutzte Quellen und Medien“)
- Vor dem Export prüft ein Skript, ob jede fremde Datei in `assets/` einen Eintrag in `CREDITS.md` hat. So rutscht nichts Unlizenziertes ins Spiel (Skript noch zu bauen)

## Vorführung in der Klasse

- Das Spiel läuft als Desktop-Export auf Windows, Mac und Linux, ohne Installation weiterer Programme und ohne Account. Ein Laptop mit Beamer genügt
- Auf Schulrechnern darf man oft keine Programme starten. Vorher mit der Schul-IT klären oder den eigenen Laptop mitbringen
- Ein optionales Mehrspieler-Finale bräuchte offene Ports im Schulnetz. Darum ist das Einzelspiel die Hauptvariante
- Fallback für die Einreichung ist der **2-Minuten-Trailer**. Jury und Klasse sehen damit alles, auch ohne das Spiel zu starten

## Weitere Regeln für das Repo

- Keine Namen von Mitschülern, Lehrkräften oder Mailadressen ins öffentliche Repo, nur ins Wettbewerbsformular
- Enthält das Spiel CC-BY-SA-Material, müssen auch die eigenen Assets unter CC BY-SA 4.0 stehen
- Kreativwettbewerb: <https://www.jwsl.de/lehrkraefte/kreativwettbewerb>, CC-Lizenzen: <https://creativecommons.org/licenses/?lang=de>
