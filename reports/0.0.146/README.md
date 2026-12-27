# 0.0.146 · Startaufstellung

Die bisherige Aufstellung folgte in Kurven der Rennlinie. Auf der brasilianischen Strecke stand dadurch ein Auto gut fünf Meter neben seinem Platz. Die Windows-Fassung stellt alle Wagen parallel auf. Die [Aufstellung in Godot](../../game/tracks/field.gd) benutzt jetzt den Mittelpunkt und die Richtung des Abschnitts unmittelbar vor der Ziellinie.

## Messung

Die Werte stammen aus einer separaten lokalen Windows-Kopie. Erfasst wurden die sechs Positionen und Richtungen direkt nach der Initialisierung. Verglichen wurde die horizontale Entfernung der Fahrzeugmitten in Godot mit den aufgezeichneten Positionen, jeweils der größte Wert pro Kurs. Die letzte Spalte zeigt den ganzzahligen Startwert für die Wegwahl aus der ersten X-Koordinate.

| Strecke | 0.0.145 in m | 0.0.146 in mm | Startwert |
| --- | ---: | ---: | ---: |
| Kanada | 0,193 | 0,006 | 28087 |
| USA | 2,727 | 0,007 | 26365 |
| Karibik | 0,567 | 0,032 | 20197 |
| Brasilien | 5,215 | 0,014 | 28823 |
| Österreich | 0,832 | 0,023 | 22669 |
| Island | 2,076 | 0,011 | 26525 |
| Japan | 0,738 | 0,009 | 25136 |

Die größte Abweichung der Richtung betrug weniger als 0,000001 Radiant. Alle sieben Startwerte stimmen mit den aus der Windows-Position berechneten Werten überein. Das Zeitrennen wurde zusätzlich in Kanada mit einem mittig aufgestellten Wagen geprüft.

## Berechnung und Grenzen

Die Routinen bei `0x41d85a` und `0x41d962` lesen den Ursprung des Abschnitts an Tabellenposition null. Die erste Reihe liegt 200 Karteneinheiten zurück, jede weitere 180 dahinter. Die beiden Wagen stehen jeweils 60 Einheiten links und rechts der Mitte. Das entspricht 9 m Abstand zum Abschnittsmittelpunkt, 8,1 m Reihenabstand und 5,4 m Spurabstand. Der einzelne Wagen im Zeitrennen hat keinen Seitenversatz.

Der [Streckenlader](../../game/tracks/level.gd) gewinnt diesen Ursprung aus den Fahrbahndreiecken. Er mittelt ihre Eckpunkte in lokalen Kartenkoordinaten und schneidet Nachkommastellen vor dem Weltversatz ab. Die sieben so ermittelten Mittelpunkte stimmen mit den PLC-Daten überein. Die getrennte Rundung an Rücksetzpunkten bleibt erhalten. Bei älteren Importen ohne passende Geometrie bleibt die bisherige Aufstellung verfügbar.

Die Messung gilt für den Augenblick des Aufstellens. Godot bestimmt die Höhe über der Fahrbahn und hält die Autos bis Grün fest. In Windows können sich die Wagen während der Ampelphase schon etwas bewegen. Die gespiegelten Strecken wurden anhand der gespiegelten Geometrie geprüft. Die 42 direkten Windows-Messungen stammen aus der normalen Fahrtrichtung.

## Prüfungen

Der [Starttest](../../game/tests/signs.gd) prüft 84 Plätze in beiden Varianten auf Position, Ausrichtung und Fahrbahn unter dem Startpunkt. Auf allen 14 Kursvarianten beendeten fünf Gegner eine gültige Runde. Die Tests für die Meisterschaft, den geteilten Bildschirm, die Minikarte, Turbo, Fahrzeugkontakte, Sprünge, Wetter und die elf Fahrzeuge bestanden. Der lokale Netzwerktest auf Island meldete auf beiden Seiten den Salto am Geysir und die Explosion an der Vulkankugel. Außerdem liefen 89 Python-Tests erfolgreich. Die Spieldaten und Aufzeichnungen bleiben lokal.
