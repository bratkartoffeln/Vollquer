# 0.0.13 · Fahrdaten, Streckenobjekte und Wetter

## Ausgelesene Werte

Die Tabellen aus der deutschen Windows-Fassung und der lokalen 3dfx-Fassung ergaben nach dem Import zwei bytegleiche Dateien mit je 880 Bytes. Der [Leser](../../tools/import_physics.py) liest die Dateien als Daten. Er übernimmt zehn wiederkehrende Oberflächenwerte und elf Sätze mit je drei Koeffizienten und zwei Kennlinien mit jeweils vier Wertepaaren. Vollquer interpretiert die drei Werte als Haftfaktor, Masse und Turbostärke. Die Bezeichnungen, Einheiten und Umrechnung sind erschlossen. Die relative Kraft wird mit der [gemessenen Anfahrkurve](../0.0.12/README.md) und dem Tempo des Schulbusses skaliert. Lenkhilfe, Federung, Gangwechsel und Grenzen für die Beschleunigung bleiben Vollquer-Regeln.

Die SRF-Einträge verweisen auf eine Teilmenge der PLC-Abschnitte und die Dreiecke im MSH. Die Einträge liefern die befahrbaren Flächen, die Materialnummer kommt aus dem zugehörigen Dreieck. Vollquer nutzt den letzten Dezimalwert der Materialnummer als Index in der wiederkehrenden Tabelle. Jedes Rad prüft seinen eigenen Untergrund. Als Referenz dient der Schulbus am Start in Kanada.

## Bewegungen

Die 73 POS-Bahnen werden jeweils dem zugehörigen Objekt zugeordnet. Vollquer interpoliert Position und Drehung mit angenommenen 30 Schritten pro Sekunde. Für Objekte mit gesondert markierten Kontaktflächen zählt dieser Teil des Modells. Bei den übrigen Objekten wird die Ausdehnung des Meshes verwendet. Kleine Objekte der Typen 150 bis 154 werden weggeschleudert und nach vier Sekunden zurückgesetzt. Bei einem Lawinen- oder Felskontakt fährt der Wagen für 1,2 Sekunden platt und mit vertauschter Lenkung. Ein Zugtreffer löst eine Explosion mit anschließender Rückkehr aus.

Der [Streckenbeschreibung im Handbuch](https://cdn.akamai.steamstatic.com/steam/apps/577990/manuals/ignition_manual_en.pdf?t=1668618699#page=7) zufolge gibt es Blitze in Kanada und Vulkane in Island. Vollquer nutzt für die Blitze sieben hoch liegende Platzierungen als Anhaltspunkte und für die Lava fünf sichtbare Krater. Nebel entsteht in den tieferen Bereichen Brasiliens. Auswahl der Zonen, Vorwarnzeit, Blitzwirkung und Eruptionsablauf sind eigene Regeln. Sie lassen sich in [weather.gd](../../game/tracks/weather.gd) ändern.

## Prüfungen am 26.12.2026

26 Python-Tests, Datenabgleich, Godot-Grundtest, Fahrverhalten, Kontakte und das dreirundige Arcade-Rennen bestanden. Getestet wurden die folgenden Skripte im entpackten Linux-Paket, einschließlich der Grafikprüfung für die Hindernisse.

- `tests/fleet.gd` prüft elf Starts. Der Schulbus erreichte nach 0,5 bis 2,5 Sekunden 25, 107, 124, 159 und 169 km/h. Die maximale Differenz zu den fünf Referenzwerten beträgt sieben Tacho-Einheiten.
- `tests/tracks.gd` prüft alle sieben Strecken, auch mit `-- --fleet` und separat mit den alten VQT1-Daten.
- `tests/hazards.gd` prüft alle 73 Bahnen, 148 bewegliche Kleinobjekte, die Kontaktflächen in Japan, Zug, Lawine, Hütchen, Nebel, Blitz und Lava. Die relativen Haftwerte am Start betrugen 1,0 in Kanada, 0,875 in Österreich und 1,125 in Japan.

Die Tests decken ausgewählte Situationen ab. Das genaue Verhalten des Originalprogramms lässt sich aus diesen Messungen nicht vollständig bestätigen.
