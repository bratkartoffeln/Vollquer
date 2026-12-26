# 0.0.84 · Gelände an den Sprungstellen

## Befund

Die [Sprungprüfung](../../game/tests/jumps.gd) erfasst elf Anflüge auf sieben Strecken. Der Hintergrund war in vier Aufnahmen als blaue Fläche zu sehen. Für den Vergleich wurden bei 1280 × 720 die Pixel mit dem exakten gerenderten RGB-Wert (34, 63, 80) gezählt.

| Aufnahme | 0.0.83 | 0.0.84 |
| --- | ---: | ---: |
| USA | 1.750 | 0 |
| Brasilien | 10.164 | 0 |
| Island, zweite Rampe | 4.513 | 0 |
| Japan | 2.713 | 0 |

## Darstellung

Beim Test mit vollständig deckenden Texturen blieben in Brasilien und den USA die Lücken hinter den äußeren Kanten sichtbar. Hier ergänzt eine [Kulisse](../../game/tracks/layers.gd) unterhalb des tiefsten Geländepunkts die Baumkronen und die Felsen. In der Karibik und auf Island deckt dieselbe Technik schmale Ränder an Wasser und Fels ab. Jede dieser vier Strecken nutzt eine eigene 64 × 64 Pixel große Kachel aus dem jeweiligen lokalen Atlas. Die Ebene hat zwei Dreiecke und keine Kollision. Die Ergänzung ist eine Anpassung an die breite Godot-Ansicht. Sie ist im Originalmodell nicht enthalten.

Auf Island liegen die Lücken am Krater auf Seite 12, Kachel (2, 2). In Japan liegen sie auf den Straßenflächen der Brücke auf Seite 1, Kachel (0, 0). Der [Shader](../../game/tracks/terrain.gdshader) zeichnet auf diesen beiden Kacheln Schwarz auch bei Palettenindex null. Die übrigen Aussparungen bleiben erhalten. Die Zuordnung beruht auf den betroffenen Dreiecken und dem Bildvergleich. Das Verhalten der ursprünglichen Zeichenroutine ist hier noch offen.

## Prüfung

- Für ein zweites Bild pro Rampe in der normalen und gespiegelten Ansicht wurde der Hintergrund in einer lokalen Diagnose auf Magenta gesetzt. Nach der Korrektur blieben in 22 Aufnahmen null Treffer mit Rot und Blau über 220 und Grün unter 40. Das prüft die gewählten Ansichten, keine vollständigen Runden.
- Die Godot-Tests `layers`, `jumps`, `native`, `cliffs`, `rails`, `surfaces` und `showroom` sowie 88 Python-Tests bestanden. Der [Grafiktest](../../game/tests/layers.gd) kontrolliert die zusätzlichen Ebenen und die Auswahl der deckenden Kacheln auch gespiegelt.
- In der [Fahrzeugauswahl](../0.0.82/README.md) sind beide Auspuffrohre des Lkw weiterhin sichtbar. Die Bilder der Vorschau und der Rampen liegen lokal in `build/Klassik-Godot-084-Pruefung/`.
- Alle 906 ZIP-Einträge stimmen mit dem Versionsordner überein. Das editierbare Projekt enthält die drei aktualisierten Dateien. Die sieben Minikarten wurden mit den lokalen Originaldaten verglichen.
