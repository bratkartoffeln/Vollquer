# 0.0.42 · Leitplanken in der Klassikfassung

## Fahrversuch

In der ersten Rechtskurve von Moosejaw Falls kann der Wagen an der Felswand entlanggleiten. Trifft eine Ecke zuerst, dreht der Stoß den Wagen. Das Tempo parallel zur Wand bleibt beim Stoß erhalten. Danach wirken die Reifen weiter. Auch ein harter Leitplankentreffer allein löst keine Explosion aus.

## Messungen

Die Windows-Fassung aus dem hochgeladenen Archiv lief in einer getrennten Wine-Kopie. Für 57 einzelne Treffer in Kanada und 45 in den USA lagen Fahrzustand, Karosserie, Kanten und die unmittelbare Reaktion vor. Für jeden Treffer wurden die Geschwindigkeit, Drehung, Position und Größe des Prüfrechtecks vorgegeben. Die Godot-Fassung musste die Kanten aus der Strecke selbst auswählen.

| Größte Abweichung direkt nach dem Stoß | 102 Treffer |
|---|---:|
| Positionsänderung | 0,000002 m |
| Geschwindigkeitsänderung | 0,000341 m/s |
| Drehgeschwindigkeit | 0,000093 rad/s |

Diese Werte beschreiben jeweils einen isolierten Stoß. Die Abweichung einer ganzen Fahrt ist größer. Bei den Anfahrten aus [0.0.32](../0.0.32/README.md) lag der Aufsetzpunkt bis zu 3,51 m vom Original entfernt. Ab dem gemessenen Absprung waren es bis zu 1,22 m.

## Umsetzung

- [Leitplanken](../../game/tracks/rails.gd) erfasst beim Laden die unteren Kanten der importierten Banden, auch in den gespiegelten Godot-Szenen. Ein räumlicher Index beschränkt die Prüfung auf die Umgebung des Wagens. Die klassischen Fahrzeuge erhalten einen einzigen Stoß. Die Jolt-Form bleibt für Abfragen und die anderen Fahrzeuge verfügbar.
- Die Windows-Routine bei `0x422636` vergrößert das Prüfrechteck mit dem Faktor `1 + km/h / 220`. Die Prüfung läuft alle zwei Schritte der Flugrechnung, also 36-mal pro Sekunde. Kartenpositionen verwenden 21,76 Einheiten pro Meter. Bei der Kollision gilt eine Länge von 0,04596 m pro Einheit. Die Umrechnung um den ursprünglichen Kartenursprung berücksichtigt den kleinen Versatz zwischen beiden Koordinatensystemen.
- [Stoßberechnung](../../game/tracks/impact.gd) folgt `0x40f810` und `0x40f5a0`. Der mittlere Schnittpunkt und die längste Verbindung zwischen zwei Schnittpunkten bestimmen Hebelarm und Richtung. Der Faktor für die Drehung entspricht Hebelarm mal Masse geteilt durch 8000, begrenzt auf ±0,1. Die Berechnung berücksichtigt die Drehung vor dem Stoß und verschiebt den Wagen um 0,25 m. Entfernt sich der Berührungspunkt bereits von der Bande, bleibt der zweite Impuls aus.
- Über 5 m/s Annäherungsgeschwindigkeit spielt [Arcade FX](../../game/race/arcade_fx.gd) das lokale Geräusch aus `03_duns.pat` mit 22000 Hz. Die Lautstärke steigt je weiterem m/s um 2500 von 65536 Einheiten. Die Entfernung zum Spieler dämpft die Geräusche der Gegner.
- In Japan liegt der Mittelpunkt eines gemeinsamen Tores auf der Verkehrsinsel. Die [Gegner](../../game/tracks/field.gd) prüfen, ob auf beiden Seiten des fehlenden Belags Fahrbahn liegt. Dann fährt jeder auf seiner Seite der Insel vorbei. Die seitliche Zielposition bei 65 Prozent der halben Torbreite ist eine Annäherung.

## Prüfungen mit Godot 4.8

- [Leitplankentest](../../game/tests/rails.gd) mit vier fest hinterlegten Beispielen, lokal zusätzlich allen 102 Messungen, und allen sieben Strecken normal und gespiegelt. Die gerenderte Fahrt prüft die Lautstärke, den Bodenkontakt und die Weiterfahrt. Die Minikarte blieb sichtbar.
- [Anfahrten](../../game/tests/approach.gd) mit 25 Anfahrten und 14 Starts im Flug pro Streckenrichtung. Aus den Windows-Winkeländerungen beim Schulbus ergeben sich rund 1,20, 1,31 und 1,24 rad/s. Die alte Schätzung von über 2 rad/s war zu hoch. Ab dem gemessenen Absprung lagen die Geschwindigkeiten nach diesen drei Treffern weniger als 0,0004 m/s auseinander. Die rechte Seite des Busses ist breiter. Die Vergleichswerte für die gespiegelte Strecke sind separat geometrisch berechnet.
- [Kurven](../../game/tests/driving.gd) mit allen elf Wagen. Der Testfahrer lenkt mit Banana bei 45 m und Evac bei 48 m ein. Die bisherigen Versuche bei 47 m prüfen zusätzlich, dass beide nach einem Streifkontakt mit mehr als 130 km/h weiterfahren. Der zeitgesteuerte Versuch beginnt bei Monster 0,7 m früher, damit der erste Lenkeinschlag näher am Windows-Messpunkt liegt. Die Tastendauer bleibt bei 0,6 s.
- [Randversuche](../../game/tests/edges.gd) mit dem Schulbus an 456 Kanten in Kanada. Von 413 Kanten mit Bande ergaben 396 einen registrierten Stoß. Bei zwölf fehlte eine geeignete Anfahrt, fünf wurden verfehlt. Alle 14 Abstürze lagen an offenen Kanten. Alle Rücksetzungen gelangen. Fünf weitere Versuche an offenen Kanten blieben nach 360 Schritten uneindeutig.
- Die Tests für Kuppen, Sprünge, KI-Sprünge, Abzweigungen, Rennablauf, Fahrzeugkontakte, Quetschungen und Hindernisse bestanden. Das eigenständige Projekt und die ZIP-Datei wurden lokal mit den konvertierten Spieldaten geprüft.

## Grenzen

Die aktive Kante wird aus den importierten Banden und der Höhe am Schnittpunkt bestimmt. Der vollständige Wechsel der Oberflächenprüfungen zwischen Brücken und unteren Fahrbahnen ist noch offen. Die KI folgt weiterhin einer Fahrlinie. Ihre Reaktion nach dem Stoß hängt auch von der Rückführung auf diese Linie ab. Originaldaten, vollständige Messreihen, konvertierte Projekte und ZIP-Dateien bleiben lokal.
