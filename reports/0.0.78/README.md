# 0.0.78 · Bewegliche Steine auf der USA-Strecke

Auf der Strecke mit dem Wirbelsturm stehen elf verschiebbare Steine vom Typ 152. Jeder besitzt sieben Eckpunkte, zehn Dreiecke und 15 Kanten, die jeweils zwei Flächen verbinden. Alle elf Netze sind geschlossen. Die sechs leichteren Objekte vom Typ 153 und die beiden Felsbrocken auf vorgegebenen Bewegungsbahnen sind eigene Gruppen.

## Auflage und Stoß

Die [Stoßrechnung aus 0.0.77](../0.0.77/README.md) nutzt für diese Steine die in der Windows-Fassung gesetzte Masse 25 und das Trägheitsmoment 8.000. Die feste Höhe des Drehpunkts von 15 Karteneinheiten beim Aufprall erklärt, warum unterschiedlich große und gedrehte Modelle im Boden versinken können. Bei der Messung am Start schwebte ein Stein 0,53 m über der Fahrbahn. Nach dem Ausrollen steckte eine Ecke eines anderen Steins bis zu 1,37 m im Boden. Die Angaben sind auf die sichtbare Höhe der Landschaft umgerechnet.

[Godot](../../game/tracks/moving.gd) prüft nun an allen sieben Ecken die Fahrbahnhöhe und gleicht die sichtbare Lage des Modells aus. Dabei bleibt die Höhe eines abprallenden Steins über dem Boden erhalten. Die Korrektur betrifft die Darstellung. Platzierung, physikalischer Drehpunkt und Stoßgewichte bleiben erhalten. Die Drehrichtung beim Anstoß berücksichtigt die Spiegelung. Die Korrektur der Auflage ist eine Anpassung an die Geometrie in Godot.

## Prüfung

Der [Test](../../game/tests/stones.gd) stößt jeden Stein auf beiden Streckenvarianten mit einer vorgegebenen Geschwindigkeit von 26 m/s in Fahrtrichtung an. Alle 22 Fälle ergeben einen Gegenimpuls am Fahrzeug, mindestens einen Abpraller und anschließenden Stillstand. Die Entfernung zwischen Anfang und Ende beträgt abhängig vom Gelände 2,09 bis 27,60 m. Der Abstand der tiefsten geprüften Ecke zur Fahrbahn bleibt vor dem Anstoß und nach dem Stillstand unter 2 mm. Die Endpositionen beider Richtungen stimmen nach Rückspiegelung innerhalb von 3 cm überein.

Ein Stein wurde zusätzlich einzeln mit orthogonaler Kamera gerendert. Sein Bild misst mit und ohne Höhenkorrektur des umliegenden Geländes 324 × 246 Pixel. Das Verhältnis entspricht der Originalgeometrie mit 70 × 53 Karteneinheiten. Die Prüfung umfasst die Spielmodelle und die Godot-Bewegung. Eine identische Flugbahn im laufenden Windows-Spiel ist damit nicht belegt.

86 Python-Tests sowie die Prüfungen für Steine, Streckenobjekte, Wetter, Klippen, Schattierung, Ton und das eigenständige Godot-Projekt bestanden. Die Testbilder und die ZIP-Fassung bleiben lokal.
