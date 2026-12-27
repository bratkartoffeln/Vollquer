# 0.0.137 · Lenkung am Hang und Abprall

## Was sich beim Fahren ändert

Auf der kanadischen Brücke drehte sich der Schulbus beim Ausrichten an der Fahrbahn leicht um die Hochachse. Eine Abweichung von rund 0,001 Radiant reichte bei einer Anfahrt für einen zusätzlichen Leitplankenkontakt. Dadurch versetzte es den Bus um rund 24,5 cm. Der [Spielerwagen](../../game/drive/kiesel.gd) behält beim Einfedern jetzt die berechnete Lenkrichtung und Drehgeschwindigkeit. Bei einer physischen Kollision bleibt die Reaktion von Jolt erhalten.

Die Federung vergleicht die Höhe der Achsen und der vier Messpunkte zum selben Zeitpunkt. Beim Wechsel von 72 auf 120 Bewegungsberechnungen pro Sekunde berücksichtigt die Wegberechnung auch die seitliche Beschleunigung. Die [Leitplankenprüfung](../../game/tracks/drive.gd) ermittelt Geschwindigkeit und Drehung zum Kontaktzeitpunkt. Für die verbleibende Zeit bis zum nächsten Physikbild wirkt der Stoß schon auf Weg und Richtung.

## Schulbus auf der Brücke in Moosejaw Falls

Die 19 kurzen Anfahrten verwenden die Ausgangszustände aus dem [vorigen Vergleich](../0.0.136/README.md). Jeweils nach sechs und zwölf Bewegungsschritten wurde die Position mit der Windows-Aufzeichnung verglichen. Alle Angaben in der Tabelle sind Millimeter.

| Abweichung an je 38 Messpunkten | 72 Hz bisher | 72 Hz neu | 120 Hz bisher | 120 Hz neu |
|---|---:|---:|---:|---:|
| Absoluter Höhenfehler im Mittel | 15,03 | 0,02 | 13,57 | 0,76 |
| Größter Höhenfehler | 168,25 | 0,26 | 127,28 | 6,75 |
| Horizontaler Abstand im Mittel | 10,68 | 0,54 | 18,63 | 3,47 |
| Größter horizontaler Abstand | 245,30 | 3,16 | 53,55 | 38,50 |

### Längere Anfahrt mit und ohne Nitro

Der kurze Versuch startet mit hoher Antriebskraft im unteren Gang. Bei einer längeren Fahrt sinkt die Kraft bereits nach 16 Schritten unter die Haftgrenze. Deshalb gibt es einen zweiten Vergleich im hohen Gang mit aktivem Nitro. Am frühesten Startpunkt sind 97,5 Prozent Ladung angenommen. Die späteren Starts berücksichtigen den Verbrauch von 2,5 Prozentpunkten je Motorschritt. Die Aufzeichnung belegt die Bewegung des Wagens. Die genaue Eingabe und Anfangsladung sind geschätzt.

Für 51 zusätzliche Messpunkte je Physikrate lief der Bus jeweils 18 bis 48 Schritte ohne Eingriff in seine Position. Bei 120 Hz ergeben sich folgende Mittelwerte.

| Mittlere Abweichung | 0.0.136 ohne Nitro | 0.0.137 ohne Nitro | 0.0.136 mit Nitro | 0.0.137 mit Nitro |
|---|---:|---:|---:|---:|
| Höhe | 5,25 cm | 4,71 cm | 3,35 cm | 1,22 cm |
| Horizontaler Abstand | 29,08 cm | 28,51 cm | 5,03 cm | 2,50 cm |

Auch mit Nitro weichen einzelne Messpunkte noch um bis zu 13 cm in der Höhe und 19,3 cm in der Ebene ab. Ohne Nitro beträgt der horizontale Abstand nach 48 Schritten beim frühesten Start 1,64 m. Die höhere Genauigkeit der kurzen Anfahrten lässt sich daher nicht auf eine ganze Runde übertragen.

Der [Fahrtest](../../game/tests/crests.gd) übernimmt drei kurze Anfahrten und die längste Fahrt mit Nitro. Bei Letzterer prüft er acht Positionen bis zum Ende der 48 Schritte. Zwei weitere Fahrten zünden den Turbo bei 98 und 101 Metern auf der kanadischen Startgeraden. Damit prüft der Test den Kontakt auf der Straße und den Abprall im Flug.

## Karibik und Island

An der zweiten gespiegelten Karibikrampe lag die berechnete Unterseite bei 120 Hz nur 0,0125 mm unter der Fahrbahn. Diese Abweichung liegt im Bereich der Rundung der Ortskoordinaten. Die [Flugberechnung](../../game/tracks/flight.gd) setzt die Unterseite bei einer solchen Berührung auf die Oberfläche und behält die Aufwärtsgeschwindigkeit. Im synthetischen Versuch mit 43 m/s im unteren Gang betrug die Fallrate beim Absprung danach −2,427 bei 120 Hz und −2,428 bei 72 Hz. Die bisherigen Testgrenzen für den Sprung gelten weiter.

Auf Island lösten die fünf aktiven Geysire den Salto aus. Beide Vulkankugeln führten beim Treffer im Aufstieg zur Explosion und Rücksetzung. Die Versuche liefen normal und gespiegelt.

## Lokale Prüfung

31 Godot-Testreihen und 89 Python-Tests bestanden. Bei vier Fahrten am Fahrbahnrand in Kanada und Japan kehrte der Bus ohne Explosion auf die Straße zurück. Alle 914 Einträge des lokalen Archivs wurden mit dem Projekt verglichen. Die sieben Minikarten entsprechen den lokalen Streckendaten. Spieldaten, vollständige Messreihen und Testpakete bleiben lokal.
