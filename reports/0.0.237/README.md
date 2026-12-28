# 0.0.237 · HD-Texturen für den Eigenmodus

Der lokale Import erzeugt unter `assets/hd/` 48 komprimierte Godot-Ressourcen mit rund 237 MiB. Dazu gehören 32 Farbbilder, sieben Streckenmasken, sechs Anzeigen und drei Effektmasken. Die Originaldaten und die erzeugten Dateien bleiben außerhalb von Git.

Das Spiel wählt die HD-Daten, wenn im Eigenmodus Breite und Höhe über 800 × 600 liegen. Die erste passende Einstellung ist 1280 × 720. Bei einem Wechsel zurück zu 800 × 600 oder darunter verwendet das Spiel die Originale. Classic behält seine bisherige Darstellung.

## Verfahren

Der Renderer verdreifacht beide Bilddimensionen. Er filtert die Farbbilder mit Lanczos und rekonstruiert diagonale Kanten anhand der Nachbarpixel. Streckenkacheln werden einzeln verarbeitet. Palettenmasken verwenden nur vorhandene Indizes, damit transparente Bereiche und Farbwechsel erhalten bleiben. Die Geometrie der Fenster bleibt gleich. Die Minimap verwendet die ursprünglichen Linien für die Positionsberechnung. Dynamische Namensfelder und Videos behalten ihre eigene Darstellung.

Bei einem neuen Import über `tools/godot_classic.py` läuft der Renderer automatisch. In einem bereits konvertierten Projekt mit den aktuellen Skripten und den ursprünglichen PNG-Dateien lässt sich der Vorgang bei geschlossenem Spiel wiederholen.

```sh
godot --headless --path build/Klassik-Godot-237 --script classic/render_hd.gd
```

## Prüfung unter Linux mit Godot 4.8

- hd_textures, hd_pack, minimap, layers, results, showroom, options und night bestanden.
- OpenGL-Aufnahmen von Hauptmenü, Fahrzeugauswahl, Streckenauswahl und Rennstart geprüft. Rückwechsel auf 800 × 600 im selben Prozess getestet.
- Paketvorbereitung für Windows unter Linux bestanden. Keine Sichtprüfung unter Windows.
