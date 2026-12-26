# 0.0.48 · Drift und Drehung bei Sprüngen

Ein Schubser auf der Rampe kann den Gegner jetzt seitlich an der Landestelle vorbeitragen. Die [Flugbahn](../../game/tracks/rival_flight.gd) ergibt sich aus der tatsächlichen Bewegung des Wagens. Die bisherige Ausrichtung auf die Rampenachse und die nachträgliche Drehung um bis zu 0,28 Radiant zum errechneten Ziel entfallen. Die Neigung der Karosserie beeinflusst weiterhin die pro Schritt zurückgelegte Strecke.

Beim Aufsetzen prüfen [Spieler](../../game/tracks/drive.gd) und Gegner, ob die Straße mindestens ein Rad auf jeder Seite trägt. Die Karosserie folgt dem Gefälle und behält dabei ihre horizontale Ausrichtung und Drehgeschwindigkeit. Das [Rennfeld](../../game/tracks/field.gd) rechnet die Geschwindigkeit am Landepunkt in Längs- und Querbewegung zur neuen Fahrbahn um. Seitlicher Versatz und Rutschen bleiben erhalten. Die Entscheidungen der Gegner über den nächsten Streckenabschnitt setzen erst nach der Landung wieder ein.

## Messfahrt auf Moosejaw Falls

In einer separaten Wine-Kopie der hochgeladenen deutschen Windows-Fassung durchfuhren alle fünf Gegner beide Rampen. Während der zehn Flüge blieben beide horizontalen Geschwindigkeitskomponenten vom ersten bis zum letzten erfassten Punkt in der Luft konstant. In neun Fällen blieb auch die Drehgeschwindigkeit konstant. Beim zehnten änderte sie sich um bis zu 0,00194 rad/s.

Beim ersten Sprung des vierten Gegners drehte sich der Wagen zwischen dem ersten erfassten Flugpunkt und der ersten Bodenmessung um 28,42 Grad. Der [Vergleich](../../game/tests/rival_jumps.gd) übernimmt den Flugzustand am Anfang dieses Intervalls. Die anfängliche Fallrate wurde aus dem Höhenunterschied bis zur letzten Messung in der Luft und der Anzahl der Schritte berechnet. Die Messung des Bodenkontakts selbst geht dabei nicht ein.

| Größe | Windows | Godot |
|---|---:|---:|
| Schritte bis zum ersten erfassten Bodenpunkt | 75 | 75 |
| Ausrichtung in Godot-Koordinaten | 1,901165 rad | 1,901166 rad |
| Drehgeschwindigkeit | −0,476121 rad/s | −0,476121 rad/s |
| Höhengewinn in den nächsten zwei Schritten | 11,24 cm | 11,24 cm |

Der Abstand der beiden Bodenpunkte beträgt 1,87 cm. Die gespiegelte Prüfung verwendet die rechnerisch gespiegelten Messwerte. Für das [Nachfedern](../../game/tracks/flight.gd) gilt die Fallrate aus der Routine ab `0x423b1c`. Oberhalb von acht Höheneinheiten je Schritt kehrt sich die Bewegung mit einem Fünftel der Geschwindigkeit um. Der Aufwärtswert ist auf 15 begrenzt. Bei kleineren Werten und genau acht wird die Rate halbiert. Die Fallrate nimmt danach pro Schritt bei 72 Hz um 0,2 zu.

## Prüfungen und Grenzen

- Der zusätzliche Anfahrttest gibt dem Wagen 3 m/s Quergeschwindigkeit, einen eigenen Winkel zur Fahrbahn und eine Drehgeschwindigkeit von −0,3 rad/s. Er prüft alle drei Größen direkt beim Abheben.
- 88 Rampenversuche decken alle elf Sprungstellen normal und gespiegelt bei 30 und 120 Hz ab. Alle 44 schnellen Versuche mit 50 m/s endeten auf der Fahrbahn. Bei 22 m/s scheiterten alle 44 Versuche und die Fahrer kehrten auf ihrem jeweiligen Weg zurück.
- In weiteren Rundentests mit fünf Gegnern auf allen sieben normalen Kursen bei 30 und 120 Hz wurden 96 Absprünge und neun Rücksetzungen gezählt. Alle 70 Fahrer erreichten das Ziel. Der separate Abzweigungstest prüft zusätzlich die gespiegelten Strecken. Diese Läufe prüfen die Fahrbarkeit ohne Wetter und bewegliche Hindernisse.
- 63 Python-Tests und 20 Godot-Tests im Arbeitsprojekt bestanden. Die eigenständige Fassung wurde zusätzlich mit neun Godot-Tests geprüft. In der gerenderten Aufnahme der zweiten kanadischen Rampe sind die Minikarte und die Instrumente sichtbar. Die sechs geänderten Skripte wurden zwischen dem Arbeitsprojekt, den beiden lokalen Klassikprojekten und dem ZIP byteweise verglichen.

Die 1,87 cm gelten für einen einzelnen Flug mit vorgegebenem Startzustand. Beim [Spielertest mit Anfahrt](../../game/tests/approach.gd) betrug die größte horizontale Abweichung am Aufprallpunkt rund 3,50 m. Die Fahrbahnhöhe nach der Landung folgt bei Gegnern weiterhin der Rennlinie mit einem kurzen Übergang vom tatsächlichen Kontaktpunkt. Die seitliche Begrenzung anhand der Torbreite bleibt eine Näherung. Die vollständige Aufzeichnung, die Originaldateien und die konvertierten Projekte bleiben lokal.
