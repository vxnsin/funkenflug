<p align="center">
  <img src="docs/assets/wordmark.svg" alt="Lass nichts anbrennen" width="420">
</p>

<p align="center">
  Ein eigenständiges Spiel, in dem man Brandschutz spielend lernt. Gebaut mit Godot, Modelle und Maps aus Blender.
</p>

---

> **Status: Planung.** Das hier ist der Nachfolger von
> [lass-nichts-anbrennen](https://github.com/vxnsin/lass-nichts-anbrennen), der Minecraft-Version.
> Die Minecraft-Version wird nicht weiterentwickelt. Konzept, Missionen und Texte übernehmen wir von dort.

Du fängst als Azubi bei der erfundenen BrandNeu Versand GmbH an und lernst in Missionen, wie Brände entstehen,
wo im Büro die Gefahren stecken und welcher Löscher zu welchem Brand gehört. Wer falsch handelt, sieht die
Folge und bekommt erklärt, warum. Bestraft wird niemand.

Beitrag der Klasse WEC10A zum Kreativwettbewerb „Jugend will sich-er-leben“ 2026/27 (Einsendeschluss 28.02.2027).

## Plan

Der Fahrplan steht in [docs/plan.md](docs/plan.md). Das Spielkonzept in [docs/konzept.md](docs/konzept.md).

## Aufbau

```
project.godot  Godot-Projekt liegt direkt im Repo-Wurzelordner
scenes/      Godot-Szenen
scripts/     GDScript
assets/      Blender-Dateien, exportierte Modelle (.glb), Texturen, Audio
data/        Missionen, Quizfragen und Map-Grundrisse (YAML, teils noch aus der Minecraft-Version)
docs/        Konzept, Plan, Wettbewerbsregeln
```

## Lizenz

Code: [MIT](LICENSE). Eigene Modelle, Texturen, Sounds und Texte: [CC BY 4.0](LICENSE-ASSETS).
Fremde Assets: Lizenz laut [CREDITS.md](CREDITS.md).

## KI-Nutzung

Der Wettbewerb verlangt, den Einsatz von KI offenzulegen. Bei Planung und Code hilft Claude (Anthropic).
Idee, Konzept, Entscheidungen und Prüfung liegen beim Projektteam.

## Modelle neu erzeugen

Alle Modelle in `assets/models/` kommen aus einem Blender-Skript (Blender 5.x):

```bash
Blender -b -P tools/blender/generate_models.py
```

Es schreibt pro Modell eine `.glb` (Ursprung Mitte am Boden, 1 Einheit = 1 m) und `assets/blender/props.blend`.
Ein einzelnes Modell: `... generate_models.py -- tuer_brandschutz`. Neue Modelle kommen als Funktion mit
`@model("kategorie_name")` ins Skript.
