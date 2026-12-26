# 0.0.49 · Kuppen und Leitplanken

Auf Moosejaw Falls fährt der Schulbus mit normaler Beschleunigung über die erste Kuppe. Zündet man auf der Steigung den Turbo, kann der Bus bis zur Kurvenaußenseite fliegen und an der Leitplanke abprallen. Auch unter der Brücke und auf der Steigung vor der zweiten Rampe können Wagen kurz abheben. Das gilt für [Spieler](../../game/tracks/drive.gd) und [Gegner](../../game/tracks/field.gd).

## Befund in der deutschen Windows-Fassung

Die Berechnung ab `0x423a10` setzt den Wagen auf die mittlere Fahrbahnhöhe plus fünf Höheneinheiten. Die Fallrate wächst je Schritt um 0,2. Bei Bodenkontakt übernimmt die Physik den Höhenunterschied der beiden letzten Messungen mit den bekannten Geschwindigkeitsgrenzen. Ab `0x42288f` schaltet die Physik in den Flugzustand, sobald die Höhe des Wagens den Mittelwert der Fahrbahn um mehr als 30 Einheiten übersteigt. Über der normalen Lage bleiben damit 25 Einheiten, in Godot 52,5 cm.

In der isolierten Wine-Kopie des hochgeladenen Spiels wurden in Kanada die Körperhöhe, die beiden letzten mittleren Fahrbahnhöhen, Fallrate, Flugstatus und Bewegung aller sechs Fahrer aufgezeichnet. Beim ersten Gegner änderte sich in der ersten Kurve die Geschwindigkeit von rund 86,6 auf 43,7 m/s, während der Wagen mehr als vier Meter über der Straße war. Gleichzeitig drehte er sich stark. Das deckt sich mit einem seitlichen Aufprall.

Die [Höhenabfrage](../../game/tracks/flight.gd) folgt vier Karosserieecken im SRF-Raster mit 72 Schritten pro Sekunde. Die [Radaufhängung](../../game/drive/kiesel.gd) berücksichtigt die beginnende Aufwärtsbewegung. Die Leitplankenprüfung verwendet im Kuppenflug die darunterliegende Fahrbahnhöhe. An den elf markierten Rampen gilt weiterhin die eigene Prüfung für die obere Ebene. Die normale Straße unter einer Brücke bleibt befahrbar.

## Vergleich der Messpunkte

Der [Test](../../game/tests/rival_jumps.gd) spielt 26 aufeinanderfolgende Fahrbahnhöhen aus Abschnitt 60 ein. Der Wagen hebt im letzten Schritt ab. Die berechnete Fallrate beträgt −1,7029 gegenüber −1,7028 im Original. Die Unterseite liegt bei −3,27442 m gegenüber −3,27443 m. Dieser Teil prüft die Höhenrechnung mit vorgegebenen Höhenwerten.

Zwei weitere Vergleiche beginnen am gemessenen ersten Flugpunkt und verwenden die importierte Strecke. Die jeweils letzte Messung in der Luft und die erste am Boden liegen zwei Simulationsschritte auseinander.

| Ort | Letzte Messung in der Luft | Abstand zu diesem Punkt | Aufsetzen in Godot | Abstand zum ersten gemessenen Bodenpunkt |
|---|---:|---:|---:|---:|
| Unter der Brücke | Schritt 31 | 0,008 mm | Schritt 32 | 0,686 m |
| Vor der zweiten Rampe | Schritt 36 | 0,061 mm | Schritt 37 | 0,693 m |

Die Landungen liegen im erfassten Zeitfenster. Zwischen Messungen ist der genaue Aufsetzpunkt der Windows-Fassung unbekannt. Die Spiegelprüfung verwendet rechnerisch gespiegelte Messwerte. Die Anfahrten im freien Rennen sind weiterhin Näherungen.

## Fahrtests

- Im [Kuppentest](../../game/tests/crests.gd) erreichten alle elf Wagen ohne Explosion die ersten 235 Meter. Der Schulbus fuhr in 47,23 Sekunden eine Runde ohne Fallen mit sechs Kuppenflügen und zwei Rampenlandungen. In der zusätzlichen Turbofahrt erreichte er auf der Steigung 242 km/h, prallte in der Luft an der Bande ab und landete wieder. Die gerenderte Fahrt zeigt den Richtungswechsel, die Instrumente und die Minikarte.
- Im [Rampentest](../../game/tests/jumps.gd) kann kurz nach der Landung die nächste Kuppe folgen. Trat nach 40 Physikschritten noch ein solcher Flug auf, prüft der Test den Radkontakt vor und nach diesem Flug. Der zweite Kontakt muss innerhalb von 60 weiteren Physikschritten erfolgen.
- Auf allen sieben normalen Strecken fuhren jeweils fünf Gegner eine Runde ohne Wetter und bewegliche Hindernisse. Mit 30 Hz gab es 162 Kuppenflüge, 46 Rampensprünge und drei Rücksetzungen. Mit 120 Hz waren es 161 Kuppenflüge, 48 Rampensprünge und sieben Rücksetzungen. Alle 70 Fahrten erreichten das Ziel. Die unterschiedlichen Rücksetzungen zeigen, dass der Rennverlauf weiterhin von der Schrittweite abhängt.
- Die Höhenrechnung setzt bei Lücken, Wechseln der Abtastbreite und Sprüngen der Fahrbahnhöhe über 35 Einheiten neu an. Diese Schutzmaßnahmen sowie die Zuordnung der Leitplanke zur Fahrbahnebene sind Annäherungen in Godot. Bei Strecken ohne SRF-Raster bleiben die bisherigen Radstrahlen und die markierten Rampen aktiv.

63 Python-Tests und 22 Godot-Tests liefen im Arbeitsprojekt durch. Das erzeugte Projekt bestand elf zusätzliche Godot-Tests, das bearbeitbare Projekt drei. Bei parallelen Testläufen meldete Jolt beim Starttest eine volle Warteschlange. Der Test bestand und die Wiederholung ohne die übrigen Starttests blieb ohne Warnung. Alle acht geänderten Skripte wurden zwischen dem Arbeitsprojekt, den beiden Klassikprojekten und dem ZIP byteweise verglichen.

Die vollständigen Messreihen, Bilder und konvertierten Spieldaten bleiben lokal.
