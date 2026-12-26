# 0.0.102 · Zieleinlauf und Gelände

## Meisterschaft

Beim Start mit einem gespeicherten Spielerkürzel erzeugten die Optionen die persönliche Grafik für die [Ergebnistafel](../../game/tracks/results.gd) schon vor dem Laden der ersten Strecke. Damit übersprang die Tafel auch das Einlesen der zwölf Zeichenbreiten. Beim Zeichnen der ersten Ziffer brach die Darstellung ab. Die sechs gemessenen Zielzeiten und die Reihenfolge lagen im Test bereits vollständig vor.

Die Tafel übernimmt die Breiten jetzt unabhängig davon, wann die Grafik erstellt wurde. Der [Zielkameratest](../../game/tests/spectator.gd) lädt vor dem Start ein eigenes Kürzel aus einer Testdatei. Er prüft die Breiten, die Zeilen der sechs Ankünfte, einen Überholvorgang, zwei gleichzeitige Ankünfte und die anschließende Punktevergabe. Die Frontkamera bleibt bis zur Ankunft beim beobachteten Fahrer. Nach dem letzten Wagen ist die Zielübersicht zu sehen. Enter führt von den Zeiten zu den Streckenpunkten und bei Qualifikation weiter zur Gesamtwertung.

Im separaten Grafiktest mit Godot 4.8 brach die vorherige Fassung beim ersten Zeitfeld ab. Die korrigierte Fassung zeichnete alle sechs Zeilen und beide Punkteübersichten ohne Skriptfehler. Der Test gibt die Zielübertritte vor und lässt die KI zwischen zwei Messpunkten selbst fahren.

## Gelände

Die [Geländeberechnung](../../game/tracks/layers.gd) prüft für eine Naht nur den verwendeten Ausschnitt der Texturkachel. In Kanada kommen acht weitere Dreiecke hinzu, in den USA 22 und in der Karibik 21. An der kanadischen Holzrampe und der Feldkurve sank die Zahl sichtbarer Testpixel ohne Geländeabschluss von 67 und 99 jeweils auf null.

Die Wasserfläche der Karibik endet an mehreren Stellen innerhalb des Breitbildausschnitts. 1.708 zusätzliche Dreiecke auf Meereshöhe setzen die offene Wassertextur fort. Die Berechnung schneidet vorhandene Flächen aus jeder neuen Zelle aus. Zwei Stichproben prüfen, dass nach dem Ausschneiden genau ein Dreieck den jeweiligen Punkt bedeckt. Eine zusätzliche geometrische Prüfung fand keine Überlappungen der neuen Dreiecke mit den übrigen deckenden Dreiecken auf Meereshöhe innerhalb der verwendeten Toleranz von 0,2 mm.

Der [Shader](../../game/tracks/terrain.gdshader) behandelt den Palettenindex null auf ausgewählten Dreiecken in Island und Japan als Schwarz. Dadurch schließen sich unter anderem Stellen am Hallendach und an tiefliegenden Tunnelabschlüssen. Andere Flächen derselben Kacheln können transparent bleiben. Fahrbahn, Kollisionsgrenzen und offene Klippen bleiben unverändert.

## Farbprüfung

Der [Kameratest](../../game/tests/terrain_scan.gd) fährt die Linien einschließlich Abzweigungen in Abständen von höchstens sechs Metern ab. Die Tabelle zählt magentafarbene Pixel über alle ungespiegelten Bilder bei 480 × 270 Pixeln, jeweils mit ausgeblendetem Geländeabschluss. Die Vergleichsbilder stammen aus 0.0.99.

| Strecke | Ansichten | Vorher | Jetzt |
| --- | ---: | ---: | ---: |
| Kanada | 376 | 1.861 | 1.273 |
| USA | 323 | 5.451 | 5.451 |
| Karibik | 437 | 574.738 | 5.646 |
| Brasilien | 495 | 19.525 | 19.525 |
| Österreich | 575 | 13.982 | 13.982 |
| Island | 419 | 57.783 | 3.874 |
| Japan | 564 | 80.424 | 17.900 |

Mit aktiviertem Geländeabschluss blieb die Farbe in allen 3.189 regulären und 3.189 gespiegelten Ansichten verdeckt. Randbereiche und weitere Öffnungen sind weiterhin auf diesen Abschluss angewiesen. Die Stichproben decken keine beliebigen Kamerawinkel ab.

## Weitere Prüfungen

- Godot 4.8 mit den Tests `layers`, `spectator`, `results`, `competition`, `options`, `native`, `time_trial` und `pursuit`. Die ersten drei liefen zusätzlich im editierbaren Projekt.
- 88 Python-Tests sowie Abgleich der 914 Archiveinträge mit dem lokalen Projekt. Minikarten aller sieben Strecken und die elf Fahrzeugsätze sind enthalten.
- Klassikdaten, Testbilder, Spielstände und Pakete bleiben lokal.
