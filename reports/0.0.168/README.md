# 0.0.168 · Bodenkontakt zwischen zwei Sprüngen

## Die drei Stufen auf der Hauptroute in Lost Ruins

In der [vorigen Messung](../0.0.167/README.md) fuhr der Lkw als Gegner über den Nebenweg. Diesmal fuhr Smoke in der lokalen Windows-Fassung als Spielerfahrzeug über die Hauptroute. Zwischen zwei kurzen Flügen berührt er die Fahrbahn für etwa vier Schritte zu je 1/72 Sekunde. Die Höhe sinkt dabei kontinuierlich weiter.

Die Messpunkte hinter der Hinterachse stehen noch auf dem höheren Abschnitt, während die Vorderachse bereits über der Stufe ist. Beim ersten Kontakt liegt das Mittel der vier Höhen rund 55 cm über der Straße unter der Fahrzeugmitte, beim zweiten rund 43 cm. Godot setzte bisher an der richtigen Stelle auf, zog den Wagen danach aber zu schnell nach unten. Beim nächsten Abheben sprang er dadurch nach oben.

Die [Federung](../../game/drive/kiesel.gd) folgt nun dem sinkenden Mittelwert, solange alle Räder Kontakt melden und der nächste Höhenwert innerhalb des Federwegs liegt. Die [Prüfung der Bodenhöhen](../../game/tracks/flight.gd) beschränkt die zusätzliche Reichweite auf gewöhnliche Fahrbahn mit vier gültigen Messpunkten. Die obere Brückenebene und die verkleinerte Messfläche sind ausgenommen. Wenn die Auflage nach einer Lücke wiederkehrt, darf eine absinkende Messfläche den Wagen nicht abrupt nach oben versetzen.

## Vergleich der Höhen

Der [Fahrtest](../../game/tests/crests.gd) startet beide Flüge unabhängig mit den gemessenen Ausgangswerten. Ort und Zeitpunkt der Landung ergeben sich aus dem letzten Wegstück und der gespeicherten mittleren Bodenhöhe. Die Höhe wird nach 1, 3, 5 und 7 Schritten ab dem ersten Kontakt sowie nach 1, 3, 5 und 8 Schritten ab dem zweiten verglichen. Zwischen den Godot-Schritten wird nur der Messwert interpoliert. Die Tabelle zeigt den größten absoluten Fehler der jeweils vier Höhen.

| Messbeginn | Tempo | Schritte bis Kontakt | Godot | 0.0.167 | 0.0.168 |
| --- | ---: | ---: | ---: | ---: | ---: |
| 52,760 s | 154,2 km/h | 17 | 72 Hz | 200,54 mm | 0,003 mm |
| 53,075 s | 147,3 km/h | 11 | 72 Hz | 345,04 mm | 0,315 mm |
| 52,760 s | 154,2 km/h | 17 | 120 Hz | 128,65 mm | 0,170 mm |
| 53,075 s | 147,3 km/h | 11 | 120 Hz | 297,02 mm | 0,295 mm |

Beide Kontakte lagen bei beiden Frequenzen weniger als einen Millimeter vom errechneten Landepunkt entfernt. Nach dem ersten Kontakt hebt Smoke wieder ab, nach dem zweiten bleibt er im Messzeitraum am Boden. Die Zahlen beschreiben die physikalische Fahrzeughöhe. Für den sichtbaren Reifenabstand bei der [anderen Anfahrt mit 134 km/h](../0.0.166/README.md) ist weiterhin ein eigener Vergleich nötig.

## Tempo bei Berührung der Stufenkante

Bei einer Landung am Ende eines Physikschritts bleibt kein Weg für die restliche Zeit übrig. Jolt konnte die dazugehörige Geschwindigkeit von null in den nächsten Schritt übernehmen, sobald das Heck die Fahrbahn berührte. Bei reinem Fahrbahnkontakt übernimmt Godot jetzt wieder die horizontale Geschwindigkeit aus der Landung. An steilen Kanten müssen der Kontakt hinter dem Wagen liegen und die Bewegung von der Fläche wegführen. Andere Fahrzeuge und Banden sind ausgenommen.

Die Gegenprobe mit Bug an derselben Kante liefert 38,71 m/s beim Wegfahren und 0 m/s bei umgekehrter horizontaler Bewegung. Beide Male liegen zwei Kontakte vor.

## Kontrollfahrten

Alle elf Modelle fuhren mit 6, 22 und 44 m/s Startgeschwindigkeit ab Streckenmeter 980 bis 1040, jeweils auf der normalen und gespiegelten Strecke. Bei den 54 Landungen nach Kuppenflügen fiel das Tempo im ersten vollen Schritt zuvor sechsmal unter 3 m/s. Jetzt lag das Minimum bei 31,98 m/s. Gemessen wurde der horizontale Weg pro Zeitschritt.

In den 6.584 und 6.576 protokollierten Schritten gab es pro Richtung einen Höhenanstieg über acht Zentimeter. Beide betreffen Coop mit drei Radkontakten um Meter 1012, einmal 8,3 cm und einmal 10,0 cm. Für diese Anfahrt fehlt ein eigener Windows-Vergleich. In Kanada wurden mit allen elf Fahrzeugen außerdem die ersten 500 Meter geprüft. Die tiefste gemessene Reifenmitte lag dort 6,45 mm unter der sichtbaren Straße.

Alle 24 Godot-Prüfungen und 89 Python-Tests bestanden. Die Kuppenprüfung lief zusätzlich im bearbeitbaren Projekt. Die 927 Dateien im lokalen ZIP-Archiv wurden mit der geprüften Version verglichen, die sieben Minikarten und elf Motorprofile mit den lokalen Originaldaten.
