# 0.0.169 · Coop an der Stufenkante

Bei den [Kontrollfahrten der Vorversion](../0.0.168/README.md) hob sich Coop auf der Abfahrt in Lost Ruins innerhalb eines Physikschritts um 8,3 cm, auf der gespiegelten Strecke um 10,0 cm. Der Wagen bewegte sich dabei noch abwärts. Das Straßendreieck unter der Karosserie lag höher als das Mittel der vier Messpunkte. Jolt schob den Wagen aus dem Dreieck heraus.

Die [Fahrphysik](../../game/drive/kiesel.gd) übernimmt beim Aufsetzen die sinkende Höhe der Federung, wenn der Bodenkontakt den Wagen darüber hebt. Die Korrektur ist auf den Federweg und die ersten Messungen der Landung begrenzt. Sie setzt vier gültige Messpunkte auf gewöhnlicher Fahrbahn voraus. Bei einem Rückprall, an der oberen Brückenebene, bei einem frontalen Treffer an einer steilen Kante oder bei Kontakt mit Banden und anderen Fahrzeugen greift sie nicht.

## Zwei Fahrten in der Windows-Fassung

Coop fuhr in zwei Einzelspielerläufen über die Hauptroute. In beiden sank der Wagen nach dem Aufsetzen weiter. Der [Fahrtest](../../game/tests/crests.gd) übernimmt die Ausgangswerte der beiden Flüge und vergleicht jeweils vier Höhen ab Bodenkontakt. Bei der ersten Fahrt ergibt sich der Kontakt aus dem letzten Wegstück und der vorherigen mittleren Fahrbahnhöhe. Bei der zweiten liegt eine Messung direkt beim Kontakt vor. Die Spalten rechts zeigen die jeweils größte absolute Abweichung der physikalischen Höhe.

| Messbeginn | Tempo | Schritte bis Kontakt bei 72 Hz | Godot | 0.0.168 | 0.0.169 |
| --- | ---: | ---: | ---: | ---: | ---: |
| 32,911 s | 136,4 km/h | 17 | 72 Hz | 22,90 mm | 0,78 mm |
| 28,913 s | 131,2 km/h | 18 | 72 Hz | 68,70 mm | 0,96 mm |
| 32,911 s | 136,4 km/h | 17 | 120 Hz | 23,47 mm | 0,62 mm |
| 28,913 s | 131,2 km/h | 18 | 120 Hz | 71,21 mm | 0,92 mm |

## Kontrollfahrten und Grenzen

Alle elf Fahrzeuge fuhren mit 6, 22 und 44 m/s Startgeschwindigkeit von Meter 980 bis 1040 auf der normalen und gespiegelten Strecke. In den 13.160 Schritten gab es keinen Anstieg der physikalischen Position um mehr als acht Zentimeter pro Schritt. Bei 54 Landungen betrug das niedrigste horizontale Tempo im ersten vollen Schritt 31,98 m/s. Die 16.571 Messungen auf den ersten 500 Metern in Kanada blieben gegenüber der Vorversion unverändert. Der separate Rückpralltest am Gefälle in Brasilien ergab 0,977 m.

Die Position des sichtbaren Modells kann sich weiterhin abrupt ändern. Bei Redneck stieg der Ursprung des Modells bei Meter 1009,7 um 14,4 cm in einem Physikschritt. Das trat bereits vor der Korrektur auf. Für die optische Wirkung sind zusätzlich die Ausrichtung, die Radpositionen und die Interpolation zwischen den Schritten zu prüfen.

Alle 24 Godot-Prüfungen und 89 Python-Tests bestanden. Die Kuppenprüfung lief zusätzlich im bearbeitbaren Projekt.
