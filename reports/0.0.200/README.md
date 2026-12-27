# 0.0.200 · Felskontakte und Lawinenfahrt

In Gold Rush und Lost Ruins können vier rollende Felsen den Wagen plattdrücken. Auf Yodel Peaks lösen 14 der 19 sichtbaren Schneebrocken die Lawinenfahrt aus. Fünf weitere Brocken bleiben in Classic sichtbar und durchfahrbar. Die optionale Kantenregel in Eigen berücksichtigt weiterhin alle 19 Modelle.

## Kontaktprüfung

Die deutsche Windows-Version prüft bei 0x4287f3 die Objekttypen 300 bis 349. Damit entfallen die fünf Schneemodelle vom Typ 357. Die Typen 303 und 304 verwenden die gleiche Projektion wie der [Verkehr](../0.0.198/README.md). Auch für sie prüft Godot jetzt die Wagenmitte an der letzten abgeschlossenen Position. Der Höhenabstand zum Objekt muss unter 190 Karteneinheiten liegen.

Die emulierten Routinen 0x435650 und 0x435710 lieferten die Positionen und Winkel. Für jedes der 23 Modelle lief die Kontaktprüfung ab 0x4287dd mit einem vorausgewählten Objekt. Die 16.652 Proben verteilen sich auf die Schritte 1, 52, 107 und 319. Sie umfassen Modellpunkte, Nachbarpositionen und Höhen an beiden Grenzen.

| Vergleich mit Windows | Abweichungen vorher | Abweichungen jetzt |
| --- | ---: | ---: |
| Normal | 6.979 | 0 |
| Gleiche Vorgaben in Godot gespiegelt | 6.957 | 0 |

## Bewegung nach dem Treffer

Bei Typ 304 setzt Windows ab 0x424956 die Reaktion 3 und erzeugt ab 0x426001 den Effekt 10. Dessen Routine 0x431fb0 verschiebt den Wagen unabhängig von der Bahn des Schneebrockens. Die Bewegung läuft für die Zählerstände 0 bis 30. Bei 36 Schritten pro Sekunde dauert sie rund 0,86 Sekunden.

Der isolierte Vergleich ab 0x43215e erfasst alle 31 Positionen und beide Winkeländerungen. X und Z nehmen um jeweils 255 Karteneinheiten zu. Y steigt zunächst um 40 und endet 170 Einheiten unter der Ausgangshöhe. Pro Schritt kommen 0,25 Radiant Neigung und 0,2 Radiant Rollwinkel in den Windows-Koordinaten hinzu. Godot interpoliert zwischen den Schritten. Die Spiegelung von X und Rollwinkel ist aus der Streckenspiegelung abgeleitet.

[traffic.gd](../../game/tests/traffic.gd) prüft die Kontakte, die alternative Kantenregel und die Bewegung eines Gegners. [hazards.gd](../../game/tests/hazards.gd) prüft am Spieler den Weg vom Treffer bis zur Explosion und Rückkehr. Die Auswahl gleichzeitig naher Objekte, Verdeckung im Schnee und der genaue Ablauf nach dem Ausblenden sind durch die isolierten Vergleiche nicht belegt. Originaldateien und Messreihen bleiben lokal.
