# 0.0.88 · Aufholhilfe und Rückwärtsrutschen

Wer beim Gasgeben zurückliegt, erhält pro Wagen vor sich 1.500 N mehr Zielkraft bei Vollgas. Auf Platz sechs sind das 7.500 N. Davon wirken im ersten Motorschritt 20 Prozent, also 1.500 N. Die Reifenhaftung begrenzt die tatsächlich übertragene Kraft. Ein Überholmanöver ändert den Zuschlag erst bei der nächsten Abfrage.

## Rennuhr und Platzierung

Die deutsche Windows-Fassung legt bei `0x41df66` den Anfangswert 1 und bei `0x41df7d` den Zeitpunkt 0 fest. Bei `0x442919` bis `0x4429ff` entfallen die Zuschläge für Computerfahrer und im Zeitrennen. Sonst bestimmt der aktuelle Rang den Wert, sobald seit der letzten Messung mehr als 182 Schritte bei 36 Hz vergangen sind. Der Zähler beginnt mit der Startampel. Die erste Abfrage fällt bei regulärer Ampeldauer in die Rot-Gelb-Phase, die zweite etwa 4,6 Sekunden nach Grün. Der [Rennablauf](../../game/tracks/competition.gd) verwendet dafür die Spielzeit. Die Uhr steht in der Pause. Eine Rückkehr nach einem Unfall erhält den Wert, eine neue Startaufstellung setzt ihn zurück.

Bei der ersten Messfahrt mit dem Schulbus lag der Fahrer bei Schritt 182,304 vorn. Bei Schritt 364,680 war er Sechster. In der zweiten Fahrt fiel der Fahrer von Platz eins auf sechs, holte einen Wagen ein und erhielt bei Schritt 547,848 den Zuschlag für Platz fünf. Die [Motorrechnung](../../game/tracks/handling.gd) addiert ihn wie bei `0x442ab0` zum Kennlinienwert und zur Kraftreserve, bevor das Pedal und die vorherige Kraft einfließen. Die fahrzeugspezifischen Korrekturen der KI bleiben erhalten.

## Bewegung nach einer Kollision

Bei `0x4231be` und `0x42334c` wird die Bewegung des hinteren Achsmittelpunkts mit der Fahrzeugrichtung verglichen. Bewegt er sich über 90 Grad entgegen der Fahrtrichtung und liegt der Betrag des Längstempos über 2 km/h, verwendet der Motor bei Vorwärtsgas den ersten Wert der aktuellen Gangkurve. Der Vergleich bei `0x44281f` löst auch den kurzen Schlupf der Räder aus. Der [Wagen](../../game/drive/kiesel.gd) nutzt die Position der Hinterräder aus dem jeweiligen Modell. In 22 der unten verglichenen Intervalle bewegte sich die Hinterachse bei positivem Längstempo rückwärts.

## Vergleich mit der Windows-Fassung

Die fünf Fahrten liefen in einer isolierten Kopie der bereitgestellten Dateien mit dem Schulbus in Klasse 2. Bei mehreren Messungen mit gleicher Uhrzeit zählt der letzte Stand. Die beiden ersten Fahrerplätze wurden mit aufgezeichneter Uhr und Platzierung geprüft. Alle übrigen Computerfahrer hatten durchgehend den Zuschlag null.

| Fahrt | Zeitpunkte mit geprüftem Zuschlag | Verglichene Kräfte des Schulbusses |
| --- | ---: | ---: |
| Einzelrennen, verzögertes Gasgeben | 683 | 316 |
| Einzelrennen, Platzwechsel | 516 | 275 |
| Verfolgermodus | 393 | 66 |
| Geteilter Bildschirm, Meisterschaft | 366 | 257 |
| Geteilter Bildschirm, Einzelrennen | 332 | 177 |
| Gesamt | 2.290 | 1.091 |

Die Kraftprüfung umfasst geänderte Werte nach dem Start bei durchgetretenem Gas ohne aktiven Turbo und mit höchstens 1,3 Schritten Zeitabstand. In 16 Intervallen überschritt die Uhr zwei Schrittgrenzen. Die Rechnung verwendet die vorherige Kraft, Gang, Kraftreserve, Tempo, Verschiebung der Hinterachse und Fahrzeugrichtung aus der Aufzeichnung. Der Zuschlag wird aus der Platzierung und der Rennuhr neu berechnet. Alle 1.091 Vergleiche lagen innerhalb von 0,01 N. Das prüft einzelne Kraftwerte bei gegebenem Fahrzeugzustand. Die tatsächliche Fahrt hängt auch von Kollisionen, Untergrund und der unterschiedlichen zeitlichen Auflösung ab.

Im [lokalen Duell](../../game/classic/duel.gd) haben beide Spieler eine eigene Aufholhilfe. In der Windows-Fassung starteten in beiden gemessenen Mehrspielerrennen zusätzlich vier Computerfahrer. In Godot fahren aktuell zwei Wagen. Deshalb sind im Duell nur die Zuschläge für Platz eins und zwei erreichbar. Die Minikarte bleibt in beiden Ansichten sichtbar.

## Prüfungen

[Motortests](../../game/tests/turbo.gd) prüfen sechs gemessene Kräfte, die Bewegungsrichtung der Hinterachse, den Zeitpunkt des Rangwechsels und das Zurücksetzen. Die [Rangtests](../../game/tests/standings.gd) prüfen die umgekehrte Startaufstellung in der Meisterschaft, die Pause, die Verfolgung und das Zeitfahren. Der [Menü- und Duelltest](../../game/tests/native.gd) prüft beide Spieler nach Grün.

88 Python-Tests und 24 Godot-Tests ohne Grafik bestanden. Vier Prüfungen liefen zusätzlich im bearbeitbaren Projekt und zwei mit Grafik. Alle 906 Archivdateien stimmen mit dem Versionsordner überein. Die sieben Minikarten wurden mit den Originaldaten verglichen. Spieldaten, Messfahrten und Bilder bleiben lokal.
