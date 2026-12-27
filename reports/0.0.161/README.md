# 0.0.161 · Federung vor dem Absprung

## Der Übergang zur Schanze

Die vier Messpunkte der [Sprungberechnung](../../game/tracks/flight.gd) ermitteln auf der Rampe bereits die Höhe der Fahrzeugunterkante und die Fallrate. Bisher regelte die [Radaufhängung](../../game/drive/kiesel.gd) die Höhe des Spielerwagens in dieser Phase unabhängig davon. Wenn die vorderen Radstrahlen über die Kante hinausreichten, konnte die Hinterachse allein den Wagen weiter hochdrücken. Beim Wechsel in den freien Flug sprang er dann auf die berechnete Höhe zurück.

Der Wagen übernimmt nun die Höhe am Ende des jeweiligen Physikschritts. Die gemessene Fallrate bleibt dabei unabhängig von der Höhenkorrektur. Die Darstellung und die Reifenwirkungen berücksichtigen ebenfalls den kurzen Abstand zur Fahrbahn. Die Schwelle für den freien Flug bleibt bei 25 Höheneinheiten.

Bei steilen Anfahrten kann die verkürzte Messfläche deutlich unter dem Wagen liegen. Im ersten Versuch störte das zwei Busfahrten und die Erkennung zu kurzer Sprünge. Daher greift die Korrektur nur innerhalb einer Höheneinheit (0,021 m in der Physik) um die aus der aktuellen Geschwindigkeit erwartete Höhe. Diese Toleranz ist eine Entscheidung für die Godot-Umsetzung. Außerhalb davon bleibt die bisherige Dämpfung aktiv.

## Windows-Vergleich

Die Messfahrt zur Karosserieneigung und zum kurzen Abheben in [0.0.159](../0.0.159/README.md) und [0.0.160](../0.0.160/README.md) fand in Japan statt. Die frühere Zuordnung zu Kanada war falsch. Für den Wagen mit Index 1 stimmen bei 686 von 696 ausgewählten Messpaaren mit wechselnder Bodenhöhe die Werte des Vegas in Japan auf weniger als 0,001 Karteneinheiten mit der Aufzeichnung überein. Mit der kanadischen Fahrbahn gab es an denselben Koordinaten keine Übereinstimmung. Der getrennte Schulbustest in Kanada bleibt gültig.

Der [Fahrtest](../../game/tests/crests.gd) setzt beide Wagen je einmal mit der aufgezeichneten Ausgangslage auf die japanische Strecke. Nach sechs und zwölf Windows-Schritten vergleicht er Höhe und vertikale Geschwindigkeit. Lenkwinkel und anfänglicher Antrieb sind geschätzt. Die Angaben sind absolute Abweichungen in den komprimierten Physikkoordinaten.

| Wagen und Stelle | Physiktakt | Höhenfehler nach 6 Schritten | Höhenfehler nach 12 Schritten | Größter Geschwindigkeitsfehler vertikal |
| --- | ---: | ---: | ---: | ---: |
| Banana an der Rampe, 0.0.160 | 72 Hz | 11,33 mm | 53,79 mm | 0,919 m/s |
| Banana an der Rampe, 0.0.161 | 72 Hz | 0,07 mm | 0,82 mm | 0,019 m/s |
| Banana an der Rampe, 0.0.160 | 120 Hz | 11,58 mm | 54,41 mm | 0,929 m/s |
| Banana an der Rampe, 0.0.161 | 120 Hz | 0,07 mm | 0,82 mm | 0,019 m/s |
| Vegas an der Bodenwelle, beide Versionen | 72 und 120 Hz | unter 0,01 mm | bis 2,10 mm | 0,030 m/s |

Die kurze Flugphase des Vegas bei 188 km/h stimmt bereits im vorherigen Stand gut mit den Messpunkten überein. Aus diesen beiden Fahrten lässt sich keine allgemeine Änderung der Schwerkraft ableiten.

## Prüfungen

Der Schulbus hat die Kanada-Runde mit vier Kuppenflügen und zwei erfolgreichen Rampensprüngen abgeschlossen. Die Tests für die Anfahrten mit und ohne Nitro, die Landungen und den Rückprall in Brasilien verwenden die bisherigen Grenzwerte.

Alle 23 Godot-Tests und 89 Python-Tests bestanden. Die Kuppen- und Anfahrtsprüfungen liefen auch im bearbeitbaren Projekt erfolgreich durch.

Die lokale Projektkopie und das ZIP-Archiv wurden mit 927 Einträgen geprüft. Der Abgleich umfasst unter anderem die sieben Minikarten und Oberflächenraster sowie die elf Fahrzeugprofile. Aufzeichnungen, importierte Spieldaten und Spielpakete bleiben lokal.
