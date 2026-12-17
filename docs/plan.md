# Plan: Godot + Blender

## Entscheidungen (zum Abnicken oder Ändern)

| Thema | Vorschlag | Warum |
|---|---|---|
| Engine | Godot 4.x (aktuelle stabile Version) | Frei, klein, exportiert für Windows, Mac und Linux |
| Sprache | GDScript | Schnell zu lernen, direkt im Editor |
| Perspektive | 3D, Ego-Perspektive | Wie in der Minecraft-Version: Räume ablaufen, Dinge anschauen und anklicken |
| Look | Pixel-Style wie in der Minecraft-Version | Kleine Texturen (16x16 bis 64x64) ohne Glättung, kantige Modelle, einheitliche Farbpalette. Die alten Texturen aus dem Minecraft-Repo lassen sich teilweise weiterverwenden |
| Modelle/Maps | Blender, Export als `.glb` | Godot importiert glTF direkt |
| Missionsdaten | YAML/JSON in `data/` | Texte, Quizfragen und Gefahren ändern ohne Code |
| Singleplayer zuerst | Multiplayer-Finale später, falls Zeit | Das Finale hat bei Einzelspiel NPC-Rollen, das reicht für die Abgabe |

Plattform: nur Desktop (Windows/Mac/Linux), kein Web-Export. Das gilt als entschieden.

## Meilensteine

1. **Setup** – Godot installieren, Projekt direkt im Repo-Ordner anlegen (damit `res://` auch `assets/` und `data/` sieht), erste leere Szene läuft.
2. **Spieler und Interaktion** – Ego-Steuerung, Raycast zum Anschauen, Taste/Klick zum Benutzen, Hinweis-UI („E: Melden“).
3. **Missionssystem** – Missionen aus `data/missions.yml` laden, Fortschritt, Brandschutz-Pass mit Stempeln, Textboxen für Erklärungen.
4. **Feuer und Rauch** – Feuer als Szene mit Brandklasse (A/B/C/D/F/Elektro), Partikel, Löschen per passendem Löscher, falsche Wahl = Folge + Erklärung.
5. **Blockout-Maps** – Hub, Labor, Büro, Küche, Lager, Logistikzentrum erst aus einfachen Quadern (graybox), damit der Ablauf spielbar ist, bevor die Kunst fertig ist.
6. **Blender-Kunst** – Möbel, Löscher, Schilder, Maps modellieren und ersetzen die Quader.
7. **Missionen** – in der Reihenfolge M1 Branddreieck, M2 Gefahren-Detektiv, M4 Fettbrand und Löscher, M3 Akku-Alarm, M5 Finale.
8. **Politur** – Sounds, Musik (nur eigene oder JWSL), Menü, Deutsch/Englisch, Faktencheck durch Lehrkraft.
9. **Abgabe** – Desktop-Export, Trailer ≤ 2 Minuten, Beitragsbeschreibung mit `CREDITS.md`. Einsendeschluss 28.02.2027.

Grobe Zeitleiste (heute ist der 17.12.2026): bis Mitte Januar Meilensteine 1–5, bis Mitte Februar 6–8, letzte Woche Abgabe.

## Blender-Workflow

- **Maßstab:** 1 Blender-Einheit = 1 Meter. Tür ca. 2 m hoch, Schreibtisch ca. 0,75 m.
- **Achsen:** Beim glTF-Export „+Y Up“ lassen, Godot rechnet richtig um.
- **Eine .blend pro Thema** in `assets/blender/` (zum Beispiel `moebel.blend`, `loescher.blend`, `map_buero.blend`), Exporte nach `assets/models/` als `.glb`.
- **Namen:** kleingeschrieben, ohne Umlaute, `kategorie_name.glb` (`moebel_schreibtisch.glb`).
- **Kollision:** Objekte mit Suffix `-col` (Godot erzeugt daraus automatisch Kollisionskörper) oder `-colonly` für unsichtbare Wände.
- **Pixel-Look in Godot:** Textur-Filter auf „Nearest“ (Projekteinstellung `default_texture_filter`), Mipmaps aus, optional das 3D-Bild in niedriger Auflösung rendern (SubViewport, z. B. 480x270) und hochskalieren. UVs in Blender pixelgenau auf das Raster legen.
- **Material:** Wenige Materialien, Farben aus einer gemeinsamen Palette. Für Brandschutzzeichen echte Farben nach ASR A1.3 (Rot Brandschutz, Grün Rettung, Gelb Warnung, Blau Gebot).
- **Maps:** Pro Raum eine Szene, Interaktionspunkte (Gefahren, Löscher, Türen) als Empties mit Namen, die Godot später durch Szenen ersetzt.
- **Lizenz:** Alles Eigene unter CC BY 4.0. Fremde Modelle (Kenney, OpenGameArt) nur CC0/CC BY und mit Eintrag in `CREDITS.md`.

## Was aus der Minecraft-Version übernommen wird

- `docs/konzept.md`: Handlung, Missionen, Lernziele, Faktencheck (unverändert kopiert, Minecraft-Teile später anpassen)
- `data/missions.yml` und `data/maps/*.yml`: Missionen, Quizfragen, Gefahrenstellen, Grundrisse als Textraster – dienen als Vorlage fürs Blockout
- `docs/alt-minecraft-texte-de.yml`: deutsche Spieltexte
- Minecraft-Modelle (`.json`) werden **nicht** übernommen, die sind für Blockmodelle gebaut und werden in Blender neu gebaut. Die Pixel-Texturen und die Farbpalette können als Vorlage für den Look dienen (liegen im alten Repo unter `content/textures`).

## Nächster Schritt für dich

1. Godot (4.x, Standard-Version, nicht .NET) von godotengine.org installieren.
2. Blender von blender.org installieren.
3. In Godot ein neues Projekt direkt im Ordner `lass-nichts-anbrennen-v2` anlegen (Renderer: Forward+ oder Mobile). Der Ordner ist nicht leer, das ist okay.
4. Sag Bescheid, dann bauen wir Meilenstein 1 und 2 und danach das erste Blender-Modell (Feuerlöscher).
