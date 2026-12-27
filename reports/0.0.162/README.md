# 0.0.162 · Radkontakt auf Schanzen und beim Rückprall

## Was den Eindruck von Bodenhaftung verstärkt hat

Die [Federung](../../game/tracks/flight.gd) berechnet die Bewegung der Fahrzeugunterkante aus vier Messpunkten mit 72 Hz. Die Räder können sich schon lösen, während der Wagen noch im normalen Fahrmodus ist. Die Windows-Messung an der [Kuppe in Japan](../0.0.160/README.md) zeigt diesen Unterschied.

Auf Schanzen gab die [Gegnersteuerung](../../game/tracks/rival_flight.gd) bisher nur die Höhe des Wagens weiter. Der zusätzliche Abstand zur Fahrbahn fehlte bei der Ausrichtung des Modells. Die Darstellung interpoliert ihn jetzt zusammen mit der Position. Bei der Anfahrt gehört die letzte abgeschlossene Messung zum angezeigten Wagen. Die nächste Straßenprobe liegt bereits einen Schritt voraus.

Auch beim Nachspringen nach einer Landung berücksichtigt die Darstellung jetzt den Abstand aus der laufenden Flugbahn. Für Rollgeräusch, Quietschen und Spuren bleibt die Toleranz von einer Höheneinheit (0,021 m in der Physik) erhalten. Das vermeidet rasches Ein- und Ausschalten auf fast ebener Straße. Die Schwelle für freien Flug, Schwerkraft und Lenkung bleiben unverändert.

## Übergang an der Schanzenkante

An der kanadischen Kreuzung fiel die zusätzliche Höhe des Modells beim Überfahren der Kante in einem Schritt von 0,337 m auf null. Die Fahrzeugmitte stieg im selben Schritt nur um 0,254 m im sichtbaren Maßstab. Dadurch bewegte sich der Wagen im Bild kurz nach unten.

Die [Ausrichtung](../../game/tracks/classic_camera.gd) ermittelt beim Laden die zur Absprungrichtung passenden Außenkanten der Fahrbahn. Sie lässt die Korrektur über die Kante hinweg auslaufen. Der verwendete Abstand von 2,6 m entspricht dem bisherigen Bereich für die Neigung der Räder. In der Testfahrt beträgt die Korrektur in den Schritten 12 bis 15 nun 0,384 m, 0,264 m, 0,015 m und null. Der [Kameratest](../../game/tests/camera.gd) prüft 17 Positionen beim Überqueren der Kante und zählt die 14 Teilkanten auf allen sieben Strecken auch in der gespiegelten Variante.

## Vergleich mit Messpunkten der Windows-Fassung

Beim [kanadischen Sprung](../../game/tests/rival_jumps.gd) über die querende Straße überschreitet der Vegas ab Schritt 11 die Toleranz für den Radkontakt. Der freie Flug beginnt weiterhin bei Schritt 15. In Brasilien setzt der Wagen in den Schritten 94 und 172 auf. Die Räder lösen sich jeweils im nächsten Schritt. Bei 98 und 177 geht der Rückprall in den freien Flug über.

Eine zusätzliche lokale Prüfung hat die [beiden Ausgangslagen aus Japan](../0.0.161/README.md) mit der Gegnersteuerung nachgefahren. Die Tabelle zeigt absolute Höhenabweichungen in den komprimierten Physikkoordinaten bei geschätztem Lenkeinschlag und Antrieb.

| Fahrzeug | Nach 6 Schritten | Nach 12 Schritten |
| --- | ---: | ---: |
| Vegas an der Kuppe | unter 0,01 mm | 5,40 mm |
| Banana auf der Rampe | 0,19 mm | 1,70 mm |

Diese Stichproben prüfen den Höhenverlauf. Die Glättung am Schanzenrand und die Toleranz für die Reifenwirkungen sind Entscheidungen für Godot. Die [Tonprüfung](../../game/tests/tyres.gd) kontrolliert den Wiedergabestatus und die Lautstärke bei einem simulierten Rückprall für Spieler und Zielkamera. Ein direkter Bild- oder Hörvergleich mit der Windows-Fassung steht aus.

## Prüfergebnis

Alle 23 Godot-Prüfungen und 89 Python-Tests bestanden. Die Prüfungen für Kamera, Gegnersprünge und Reifengeräusche bestanden auch im bearbeitbaren Projekt. Das lokale ZIP-Archiv stimmt in allen 927 Dateien mit dem Versionsordner überein. Die sieben Minikarten und elf Fahrzeugprofile wurden mit den lokalen Daten abgeglichen. Die Spieldaten und Aufzeichnungen bleiben lokal.
