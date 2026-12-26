# 0.0.36 · Wellen, Wirbelsturm und Licht

## Vergleich mit der Windows-Fassung

Am zweiten Sprung in der Karibik verdeckte bisher eine gleichmäßig helle Fläche das dunkle Wasser. Unter der Oberfläche 78 liegt hier die blau strukturierte Fläche 79. Die obere Textur bestimmt, wie stark die untere Farbe aufgehellt wird. Die weiße Gischt bei einem Wasserunfall ist ein [eigener Effekt](../0.0.35/README.md).

Für den Vergleich lief die deutsche Windows-Fassung aus dem hochgeladenen Archiv unter Wine. In der Testkopie war die Startmarkierung in der Karibik wie bei der vorherigen Messung zur Rampe verschoben. Bei stehendem Monster stieg der Animationszähler in 2,998 Sekunden von 153 auf 207. Das entspricht 18 Schritten pro Sekunde. Im festen Wasserausschnitt ergaben 420 Bildproben 16 verschiedene Zustände. Die Ausgabe unter Wine zeigte etwa 7,4 Bilder pro Sekunde und übersprang daher einzelne Schritte. In den USA lagen zwischen zwei Schritten rund 0,54 bis 0,57 Sekunden.

## Welche Daten das Spiel übernimmt

Die Windows-Fassung verarbeitet Abschnitte vom Typ 250 ab `0x41fff0`. Die Routine ab `0x401a50` ermittelt die Ausgangskachel. Ab `0x401f00` verschiebt sie die Texturkoordinaten und wechselt die Texturseite. Der Zähler bei `0x434195` verwendet die sieben Intervalle bei `0x498418`. Der [Import der vollständigen Fassung](../../tools/local_game.py) liest die Werte aus der EXE. Beim Import des reinen Streckenarchivs gelten die gleichen Intervalle als Vorgaben.

| Strecke | Schattierte Dreiecke | Takte je Schritt bei 36 Hz | Schritte bis zur Wiederholung aller Folgen |
| --- | ---: | ---: | ---: |
| Kanada | 24 | 6 | 4 |
| USA | 381 | 20 | 8 |
| Karibik | 925 | 2 | 16 |
| Brasilien | 782 | 4 | 56 |
| Österreich | 404 | 12 | 1 |
| Island | 119 | 9 | 4 |
| Japan | 959 | 12 | 1 |

In Brasilien laufen Folgen mit 4, 7 und 8 Schritten gleichzeitig. Österreich und Japan enthalten keine Folge vom Typ 250. Die [Umsetzung in Godot](../../game/tracks/layers.gd) folgt der Rennzeit. Mehrfach eingetragene Kacheln verlängern die Standzeit eines Bildes. Bei den geprüften Strecken liegen die drei Eckpunkte jedes animierten Dreiecks in derselben 64-Pixel-Kachel.

Der [Streckenimport](../../tools/import_levels.py) ordnet jeder COL-Palette diejenige Konvertierungstabelle zu, welche die Farben der Palette mit dem kleinsten Gesamtfehler zurückliefert. Für Dreiecke mit den Kennungen 19 und 23 im unteren Byte verwendet der [Shader](../../game/tracks/shade.gdshader) die Textur als Maske. Null lässt den Hintergrund unverändert. Für die anderen Werte wählt der Shader über die Hintergrundfarbe und den Maskenwert eine Farbe aus der SHD-Tabelle. In der Karibik wird so der Hintergrundindex 104 bei Maskenwert 46 zum Index 105 und bei 52 zum Index 118.

Die lokalen VQS-Dateien enthalten die Farbtabellen, Masken, Kachelfolgen und Zuordnungen zu den Dreiecken. Im eigenständigen Projekt liegen sie als Godot-Ressourcen unter `geometry/*_layers.res`. Die Trennung der sichtbaren Flächen erfolgt beim Laden. So behält der Wirbelsturm in den USA seine zwei Kontaktflächen neben den 124 schattierten Dreiecken.

## Prüfung und offene Unterschiede

- 60 Python-Tests bestanden. Beide Archive ergaben für jede Strecke identische VQS-Daten. Alle sieben VQT-Dateien mit Geometrie und Kontaktdaten blieben bytegleich zum vorherigen Stand.
- Der [Godot-Test](../../game/tests/layers.gd) prüfte die sieben Strecken in beiden Richtungen der Spiegelung. Bei fester Kamera in der Karibik waren 16 gerenderte Bilder unterschiedlich. Das 17. entsprach exakt dem ersten. Zusätzlich liefen die Prüfungen für Wasserunfälle, Rückkehr, Hindernisse, Fahrbahnebenen, Strecken und das eigenständige Spiel mit lokalem Duell.
- Die beiden lokalen Projekte und die geprüfte ZIP-Datei stimmen bei allen 13 geänderten Projektdateien, den sieben neuen Ressourcen sowie Gischt, Wasserklang und Rückkehrkurve überein. Originaldaten, konvertierte Projekte und Aufnahmen bleiben lokal.

Die Bildprüfung lief unter Godot 4.8 mit OpenGL Compatibility auf einer GeForce GTX 1050 Ti. Die Kosten der zusätzlichen Bildschirmkopie auf schwächeren Rechnern sind offen. Godot liest je Ansicht einmal die deckenden Flächen aus. Mehrere übereinanderliegende Masken beeinflussen sich deshalb noch nicht gegenseitig. Die Rückrechnung von RGB auf einen Palettenindex kann ähnliche Farben verwechseln. Die Taktmessung belegt die Geschwindigkeit in der Karibik und den USA. Ein pixelgenauer Vergleich aller Strecken steht noch aus.

```sh
python3 -m unittest discover -s tests
godot --headless --path game --fixed-fps 15 --script tests/layers.gd
mkdir -p /tmp/vollquer-bilder
godot --path build/Klassik-Godot-036 --fixed-fps 15 --script tests/layers.gd -- /tmp/vollquer-bilder
godot --path build/Klassik-Godot-036
```
