# 0.0.74 · Landekurve in Kanada

Die Windows-Fassung lässt die Wagen auf Moosejaw Falls auch mehrere Meter über der Landekurve an der Bande abprallen. Zwei Gegner sprangen mit rund 301 und 333 km/h ab. Beide stießen in der Luft gegen die Bande und kamen auf der Straße auf. Mit denselben Startwerten verfehlten in 0.0.73 beide die Landung.

Die [Flugrechnung](../../game/tracks/flight.gd) prüft nun auch die gewöhnliche Straße hinter der markierten Landestelle. Bei einer passenden Fahrbahnhöhe zählt die Bande dieser Straße. Die bisherige Prüfung der oberen Fahrbahn bleibt erhalten. Der Abstand zur Landemarke und das Höhenfenster sind Näherungen. Nach dem Aufsetzen behält die KI die Drehung aus der Fahrzeugphysik. Zuvor konnte die Ausrichtung an der Fahrbahn zusätzlich um bis zu 0,074 Radiant in einem Schritt drehen.

## Messungen

Aus der freien Flugbahn vor dem ersten Kontakt wurden die anfängliche Bewegung und die Neigung ermittelt. Die spätere Bewegung dient zum Vergleich. Bei drei Stichproben an der Bande lag der Positionsfehler unter 0,1 mm. Die Abweichung vom ersten aufgezeichneten Bodenpunkt war größer.

| Test in Kanada | Wagen 2 | Wagen 4 |
| --- | ---: | ---: |
| Gegner mit 72 Hz | 0,83 m | 0,53 m |
| Spieler mit 120 Hz | 1,26 m | 0,80 m |

Der [Test](../../game/tests/rival_jumps.gd) prüft auch die Spiegelrichtung. Weitere Wagenkontakte während des Flugs lassen sich durch das Nachspielen eines einzelnen Fahrzeugs nur eingeschränkt vergleichen. In einer zweiten Aufzeichnung wichen die Flugbahnen nach solchen Bewegungsänderungen stärker ab.

Beim [Verfolgungsrennen](../0.0.73/README.md) mit stehendem Schulbus und Startwert 2601 fuhr der erste Gegner nach 41,48 s über die Linie. Der Bus schied nach 52,13 s aus, zuvor nach 64,56 s. Die drei Windows-Vergleiche lagen bei 48,48 bis 49,86 s. Das Feld ist also weiterhin weiter auseinander. Der letzte Gegner gewann nach 205,33 s.

## Prüfung

Alle fünf Gegner schlossen auf sieben Kursen in beiden Richtungen eine gültige Runde ab. Der [Streckentest](../../game/tests/forks.gd) wartet nun bei allen Wagen sowohl auf die gezählte Runde als auch auf die zurückgelegte Strecke. Auf der gespiegelten Karibik fehlten bei einem Wagen nach der Rundenzählung noch 14,34 m bis zum letzten Streckentor, in Japan 9,96 m. Die Zeitgrenze blieb gleich.

84 Python-Tests, 88 Rampenversuche und die Godot-Prüfungen für Anfahrt, Kuppen, Leitplanken, Gegnersteuerung, Kontakte, Rennen und Minimap bestanden. Die sieben Minikarten und die geänderten Skripte wurden im editierbaren Projekt, der Testfassung und dem lokalen ZIP abgeglichen. Die Originaldaten bleiben lokal.
