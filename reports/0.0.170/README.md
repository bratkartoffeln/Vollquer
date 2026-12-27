# 0.0.170 · Ruhigere Karosserie an den Stufen

## Ursache und Änderung

Bei der [vorigen Messung](../0.0.169/README.md) bewegte sich Redneck an der zweiten Stufe in Lost Ruins physikalisch nach unten, während die sichtbare Karosserie nach oben sprang. Ein einzelnes Vorderrad lag noch an der oberen Kante. Um diesen Reifen über der Straße zu halten, hob die Darstellung das ganze Modell samt Hinterachse an. Beim Verlassen der Kante fiel die Korrektur schlagartig weg.

Die [Ausrichtung des Modells](../../game/tracks/classic_camera.gd) ermittelt jetzt an den steilen Stufen für jeden Reifen die Höhe an neun Punkten längs der Fahrtrichtung. Die Werte nahe am Reifen erhalten mehr Gewicht. Der Unterschied zwischen den Achsen bestimmt, wie weit der Wagen kippen darf. Danach wird an den gedrehten Radpositionen geprüft, wie weit das Modell noch angehoben werden muss. Das schließt beide Hinterachsen von Smoke ein.

Die Abstände der Messpunkte, die Gewichtung und die Begrenzung auf 0,125 Radiant gegenüber den simulierten Radwinkeln sind Anpassungen für Godot. Die Ausrichtung nutzt die vorhandene Erkennung steiler Stufen. Die Flugbahn, das Nachfedern der Karosserie, die Kameraführung und die Kollisionen bleiben unverändert.

## Vergleich mit der Vorversion

Elf Fahrzeuge fuhren ab Meter 980 mit 6, 22 und 44 m/s Startgeschwindigkeit bis Meter 1040, jeweils auf der normalen und gespiegelten Strecke. Die protokollierten Positionen, Drehungen und Flugzustände stimmten in allen 13.160 Schritten überein. Die folgenden Werte betreffen den Ursprung der sichtbaren Karosserie. Die Pixelwerte sind mit der Spielkamera für 720 Pixel Bildhöhe an den Enden der Physikschritte berechnet. Beim Spielen kommen interpolierte Zwischenbilder hinzu.

| Messung bei 120 Hz | 0.0.169 | 0.0.170 |
| --- | ---: | ---: |
| Redneck, Aufwärtsbewegung bei Meter 1009,7 | 14,39 cm | 6,91 cm |
| Dieselbe Bewegung in der Projektion | 2,95 px | 0,43 px |
| Redneck, Abwärtsbewegung beim Verlassen der Kante in der langsameren Anfahrt | 56,51 cm | 9,77 cm |
| Dieselbe Bewegung in der Projektion | 6,09 px | 0,83 px |
| Aufwärtsbewegungen über 8 cm auf beiden Streckenvarianten | 58 | 10 |
| Abwärtsbewegungen über 25 cm auf beiden Streckenvarianten | 99 | 26 |
| Größte Änderung der Karosserieneigung längs der Fahrtrichtung | 4,33° | 4,64° |

Einzelne schnelle Neigungswechsel bleiben bestehen. Die größte gemessene Eindringtiefe an einer Reifenmitte lag bei 0,12 mm oder weniger. Die Messung erfasst keine einzelnen Ecken der polygonalen Räder. In Kanada ergaben die ersten 500 Meter bei allen elf Fahrzeugen dieselben 16.571 Messwerte wie zuvor.

## Abgleich mit den Radwinkeln der Windows-Fassung

Für beide [Coop-Fahrten](../0.0.169/README.md) wurden je 13 aufgezeichnete Fahrzeugzustände mit Position, Fahrtrichtung und Radwinkeln in die Godot-Ausrichtung eingesetzt. Die geschätzte Bodenfreiheit ergibt sich aus der Differenz zur mittleren Straßenhöhe. Verglichen wurde die zusätzliche Drehung der Radebene gegenüber den eingegebenen Winkeln. Der Mittelwert sank von 3,31° auf 2,76°, das Maximum von 9,74° auf 7,16°. Die zusätzliche Höhe der Darstellung betrug im Mittel 13,6 statt 13,2 cm, im Maximum 70,9 statt 76,9 cm. Das ist ein Vergleich der Geometrie mit den aufgezeichneten Zuständen. Eine Messung der sichtbaren Radpositionen im Windows-Bild steht noch aus.

Die [Fahrzeugprüfung](../../game/tests/fleet.gd) verwendet zwei Paare aufeinanderfolgender Positionen aus den Redneck-Fahrten. Sie prüft Höhenänderung, Radneigung, Bodenfreiheit und Übereinstimmung von Spieler und Gegner. Mit der Vorversion schlugen beide Höhenprüfungen und zwei Winkelprüfungen fehl.

Alle 24 Godot-Prüfungen und 89 Python-Tests bestanden. Die Fahrzeugprüfung lief zusätzlich im bearbeitbaren Projekt. Die 927 Dateien im lokalen ZIP-Archiv wurden mit der Versionskopie verglichen, die sieben Minikarten und elf Motorprofile mit den lokalen Originaldaten.
