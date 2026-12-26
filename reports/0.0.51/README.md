# 0.0.51 · Salto, Wirbelsturm und bewegliche Hindernisse

Auf Gold Rush schwebte die Kontaktfläche des Wirbelsturms in Godot am Anfang der Bewegung rund sieben Meter über der Straße. Ein früherer Test setzte den Wagen direkt auf diese Fläche und konnte den Fehler deshalb nicht entdecken. Der [neue Test](../../game/tests/hazards.gd) ermittelt die Fahrbahn unter dem Sturm am 48. Wegpunkt, stellt den Wagen auf die Straße und prüft Anheben, Drehung und Landung. Ein Wagen zwei Meter darüber wird nicht erfasst.

## Originaldaten und Bewegung

Die deutsche Windows-Fassung bildet ab `0x435650` Differenzen zwischen benachbarten POS-Einträgen. Der letzte Schritt führt zum ersten Punkt zurück. Die Routine ab `0x435710` zieht die Differenz von der aktuellen Objektposition ab. Die Drehung stammt dabei vom Ausgangspunkt des Schritts. Der Aufruf ab `0x41780b` verwendet 0,036 Schritte pro Millisekunde.

Für die [Godot-Umsetzung](../../game/tracks/moving.gd) ergibt sich daraus die Position `PLC + POS[i] − POS[0]`. Der erste Punkt des editierbaren Motion-Pfads liegt am Objektursprung. Dadurch bleibt die Bewegung beim Verschieben des gesamten Objekts erhalten. Die 73 Bewegungsbahnen werden mit 36 Schritten pro Sekunde abgetastet. Zwischen den Schritten interpoliert Godot. Bei weit auseinanderliegenden Endpunkten wartet das Objekt am letzten Punkt bis zum Neustart des Pfads.

Bei allen 613 erfassten Zuständen des Wirbelsturms in der lokalen Windows-Fassung entsprach der Versatz gegenüber dem durch den Drehwinkel identifizierten Folgepunkt den Kartenwerten (71, −297, −17). Es gab auch wiederholte Zustände. Die Höhenkorrektur beträgt −6,237 m. Bei Objekt 332 auf Snake Island betrug der gemessene Versatz (−1081, −17, −662). Die [Prüfung](../../game/tests/strikes.gd) enthält Stichproben beider Karten.

## Treffer und Weiterfahrt

Die Zuordnung ab `0x42489f` führt Blitz und aktiven Krater zur selben Reaktion. Bei `0x4260c2` beginnt der Drehsprung und die Fallrate sinkt um acht Einheiten bis mindestens −10. Der Zähler beginnt bei eins. Ab dem zweiten Schritt gilt der Winkel `Zähler × 0,078` im Bogenmaß. Nach Schritt 80 wird die Drehung zurückgesetzt. Die Berechnung ab `0x425e62` läuft unabhängig vom Höhenprofil der Straße.

Der Wirbelsturm prüft die Lage über der Straße und entnimmt ab `0x4262c0` zwei Werte dem Zufallsgenerator. Der erste gibt einen Aufwärtsimpuls von 4,5 bis knapp 7,5 Einheiten. Der zweite erhöht in Godots Koordinaten die Winkelgeschwindigkeit um 2,5 bis knapp 4 Radiant je Sekunde. Die [Flugrechnung](../../game/tracks/flight.gd) verwendet wie die Routine bei `0x446220` jeweils 14 Bit. Die Folge der Zufallszahlen ist in Godot eigenständig.

Für gezielte Treffer wurden in einer separaten Kopie der kanadischen Strecke Objekte der Typen 301 und 302 auf der Startgeraden platziert. Das Spielprogramm blieb unverändert. Die Messung erfasste Fahrzeugzustände vor und nach den Treffern. Beim Sturm ergaben die beiden abgeleiteten Zufallswerte 1425 und 14600 nach zwei Schritten eine Fallrate von −4,323678 und eine Drehgeschwindigkeit von 3,836670 Radiant je Sekunde in Godot-Richtung.

Beim Blitz änderten sich Tempo und Drehrate während mehrerer Kontakte im Feld. Der Vergleich spielt deshalb zwei Abschnitte mit jeweils konstanter horizontaler Geschwindigkeit nach. Von Schritt 42 bis 62 sowie von 68 bis 78 wichen die mit den gemessenen Anfangswerten berechneten Endpunkte jeweils weniger als 0,01 mm von der Aufzeichnung ab. Das belegt die Rechnung zwischen den Kontakten. Für die gesamte Unfallfolge einschließlich der Kollisionen steht ein solcher Vergleich noch aus.

Beim separaten Godot-Versuch auf der Startgeraden mit 144 km/h legte der Spieler während des Saltos 28,68 m in 1,10 Sekunden zurück. Der Gegner fuhr nach dem simulierten Lavatreffer ebenfalls weiter. Bei beiden Fahrern bestimmen Straße und Geschwindigkeit den Landepunkt. Ein Salto zählt nicht für die Rampenstatistik. Das lokale Duell nutzt dieselbe horizontale Ausrichtung der Kontaktflächen. Die Minikarte bleibt sichtbar.

## Prüfungen und offene Punkte

63 Python-Tests und 22 Godot-Tests im Basisprojekt bestanden. Beim parallelen Lauf meldete Jolt im Ebenentest vorübergehend zu viele Aufträge. Der Einzeltest bestand ohne Warnung. Auch im konvertierten und im editierbaren Projekt wurden die Hindernisse getestet. Im Grafiktest mit OpenGL waren der umgedrehte Wagen, der Sturm und die Minikarte sichtbar.

```sh
godot --headless --path game --fixed-fps 15 --script tests/strikes.gd
godot --headless --path game --fixed-fps 15 --script tests/hazards.gd
```

Der Startzeitpunkt der Bewegungsbahnen relativ zur Ampel, die Kontaktgrenzen anderer Hindernisse und die genaue Drehung bei einer vorzeitigen Landung sind noch nicht vollständig abgeglichen. In Godot richtet sich der Wagen beim Aufsetzen an der Straße aus. Die Messungen decken einzelne Situationen ab. Eine vollständige Übereinstimmung der Spielabläufe ist damit noch nicht belegt.
