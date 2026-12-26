# 0.0.95 · Karosserien und Radpositionen der Klassikfahrzeuge

## Messungen an der Windows-Fassung

Die Windows-Fassung richtet die Karosserie beim Laden an der Unterkante aus (`0x41d27c`). Sie übernimmt für jede Radgruppe den Abstand zum Ursprung der Karosserie in den beiden horizontalen Achsen (`0x41d393`, `0x41d39f`). Die Höhe der Radpunkte bleibt beim Einsetzen erhalten (`0x426630`). Beim Lenken ändern sich nur horizontale Radkoordinaten (`0x43d771` und `0x43d82e`). Die fünf Teile erhalten beim Zeichnen dieselben Ortskoordinaten (`0x43d603`, `0x43d9c5`). Der Bezugspunkt auf ebener Straße liegt fünf Einheiten über der Fahrbahn (`0x423ac2`).

In der separaten Wine-Kopie wurden die geladenen Grenzen der elf Karosserien und die horizontalen Versätze der 44 Radgruppen ausgelesen. Beim Schulbus, bei Smoke und bei Monster wurden zusätzlich die Platzierungen der fünf gezeichneten Teile am kanadischen Start kontrolliert. Beim Bus lagen sie zu allen drei Messzeitpunkten jeweils am selben Ort. Der erste Versuch, den Lkw zu wählen, startete noch den Bus. Die Modellnummer bestätigte die Auswahl nach der Korrektur der Menüfolge.

## Umsetzung

Der [Fuhrpark](../../game/tracks/fleet.gd) berechnet die Positionen aus den editierbaren Teilen. Der frühere Bezugspunkt in der Mitte der vier Radgruppen verschob den Schulbus um zehn Einheiten nach vorn, Smoke um 18,5. Der neue Bezugspunkt gilt auch für die Abfragen unter den Rädern, die Außenmaße bei Hindernissen, die KI, den Geisterwagen und die Darstellung nach dem Plattdrücken. Die Kontaktberechnung zwischen Rennwagen verwendete bereits den Ursprung der Karosserie. Die Federung der Vollquer-Fahrzeuge und die historische Fahrzeugauswahl bleiben erhalten.

Die beiden Ansichten im [Duell](../../game/classic/duel.gd) übernehmen auch den Lenkeinschlag der Vorderräder des jeweils anderen Fahrers. Im Rennen bleiben die vier Radnaben auf Höhe der Karosserieunterkante. Die niedrige Godot-Ansicht mit G hebt das ruhende Modell um den unter der Straße liegenden Reifenanteil an und zentriert die Kamera auf seine Außenmaße. Die Abfragen für Bodenkontakt bleiben dabei stehen. Beim Weiterfahren stellt Godot die ursprüngliche Höhe wieder her.

## Bildvergleich

Oberkante der gelben Busfläche in der Bildmitte bei stehendem Fahrzeug in Kanada, in Pixeln ab dem oberen Rand des Spielbilds. Die Windows-Aufnahmen wurden auf 720 Pixel Bildhöhe umgerechnet. Bei 320 × 200 gehören die beiden schwarzen Ränder von je 100 Pixeln nicht zum Spielbild.

| Grafikmodus | Windows | Godot 0.0.94 | Godot 0.0.95 |
| --- | ---: | ---: | ---: |
| 320 × 200 | 504,0 | 488 | 504 |
| 640 × 480 | 520,8 | 502 | 522 |
| 800 × 600 | 526,8 | 507 | 528 |

Bei 800 × 600 beginnt der dunkle Vorderreifenbereich von Smoke auf Höhe 556, in Godot bei 557. Bei Monster reicht der dunkle Bereich in beiden Fassungen von 538 bis 679. Diese Stichproben prüfen die Lage im Bild. Die genaue Übereinstimmung in Bewegung und auf Steigungen bleibt offen. Die Form der ergänzten Auspuffrohre ist weiterhin geschätzt. Die lokale Bildsammlung liegt unter `build/Klassik-Godot-095-Pruefung/`.

## Prüfungen

- Ein getrennter Vergleich der Godot-Positionen und lokalen Geometriegrenzen mit den Berechnungen aus `Cars.plc` und `Cars.msh` ergab bei allen 55 Teilen Abweichungen unter 0,00001 Modelleinheiten. Das umfasst die fünf Grundteile je Wagen. Zusätze wie die Auspuffrohre gehören nicht zu diesen Messwerten.
- [Fahrzeugtest](../../game/tests/fleet.gd) mit Spieler, KI und Geisterwagen für alle elf Modelle vor und nach der freien Ansicht. [Duelltest](../../game/tests/native.gd) für beide Blickrichtungen und [Prüfung der Unterkante des platten Busses](../../game/tests/squash.gd).
- Alle elf Wagen passierten die erste kanadische Kuppe ohne Explosion. Der Schulbus fuhr die ganze Runde mit zwei Rampen und landete bei beiden Sprüngen. 528 Prüfungen der Fahrzeugkanten an Verkehrshindernissen je Streckenrichtung und 88 KI-Sprungversuche bestanden. Der erste Aufruf von `edges.gd` ohne Modus endete mit Rückgabewert 1. Der Aufruf mit `-- --drives` bestand mit vier Fahrversuchen.
- In der Nebenwegprüfung erreichten alle fünf KI-Wagen das Ziel auf allen sieben Kursen, jeweils normal und gespiegelt. Die Prüfung umfasst die erste gültige Runde.
- 50 verschiedene Godot-Testskripte und 88 Python-Tests bestanden. Sieben der Skripte wurden auch mit Grafik und sieben im editierbaren Projekt ausgeführt. Beim ersten Durchlauf im editierbaren Projekt wurde der Prozess während `native` mit Signal 15 beendet. Der separate Wiederholungslauf bestand. Alle zehn geänderten Projektdateien und 912 Einträge im lokalen Archiv wurden verglichen.
