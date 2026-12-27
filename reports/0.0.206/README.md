# 0.0.206 · Ausrichtung nach einem Unfall

Classic übernimmt den Winkel der Windows-Fassung beim Absetzen. In sechs Kursen kann der Wagen kurz vor der Ziellinie quer oder sogar fast rückwärts aufsetzen. Wer in Eigen stets der Straße folgen möchte, kann in [eigen.json](../../game/classic/README.md) den Wert `"original_return_heading": false` setzen. Classic bleibt davon unberührt.

## Ausrichtung am Ziel

Beim Aufbau der [Abschnittstabelle](../0.0.205/README.md) verwendet die deutsche Windows-Fassung bei 0x41692b die Differenz zweier aufeinanderfolgender Mittelpunkte. Am Ende von sechs Kursen kommt derselbe Abschnitt mehrfach vor. Bei gleichen Punkten ergibt sich in der emulierten Routine nach der Umrechnung bei 0x435880 ein Winkel von 3π/2. Das entspricht in Godot der Richtung −Z. Bei 0x436066 schreibt die Routine diesen Winkel in den Fahrzeugzustand. Auf Snake Island fehlt die Wiederholung.

| Kurs | Ausgangsnummern | Unterschied zur Straßenrichtung |
| --- | --- | ---: |
| Moosejaw Falls | 174, 175 | 77,9° |
| Gold Rush | 138, 139 | 96,4° |
| Lost Ruins | 203, 204 | 178,4° |
| Yodel Peaks | 201, 202 | 26,2° |
| Cape Thor | 173, 174 | 130,2° |
| Tokyo Bullet | 237, 238 | 44,9° |

[Level](../../game/tracks/level.gd) wählt die Richtung nur beim Absetzen. Die Richtungsdaten für die Startaufstellung, die Kamera und die Streckenhinweise bleiben erhalten. Die lokale Prüfung verglich die 1.514 gültigen Ausgangsfälle mit der emulierten Winkelauswahl und prüfte zusätzlich die gespiegelten Werte. Alle 3.028 Vergleiche lagen innerhalb von 0,00001 Radiant. In einem weiteren Godot-Lauf hatten die Wagen auf allen sieben Strecken und ihren Spiegelvarianten 55 Physikschritte nach dieser Landung vier Radkontakte.

## Drehung auf dem Rückweg

Die Routinen für Explosion (0x42f908), Wasser (0x43197b) und Lawine (0x432835) vergleichen den Zielwinkel mit demselben Winkel abzüglich einer Umdrehung. Bei einem Wechsel von 6,2 auf 0,12 Radiant dreht sich der Wagen deshalb fast vollständig. In der Gegenrichtung nimmt er den kurzen Weg. [ReturnPath](../../game/tracks/return_path.gd) berechnet die Drehung vor der Spiegelung.

Sechs Startwinkel, sechs Zielwinkel und fünf Zeitpunkte pro Effekt ergaben 540 Vergleiche. Vorher lagen 135 davon außerhalb der Toleranz von 0,00001 Radiant. Jetzt liegen alle innerhalb der Toleranz, ebenso die 540 gespiegelten Stichproben. Der Test verwendet vorgegebene Winkel und waagerechte Karosserien. Die Neigung bei Überschlägen und die fünf ungültigen Zielindizes aus 0.0.205 sind damit nicht verifiziert. Die Originaldaten bleiben lokal.
