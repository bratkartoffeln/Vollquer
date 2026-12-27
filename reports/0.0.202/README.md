# 0.0.202 · Warten am Rücksetzpunkt

Bei einer Explosion, einer Landung im Wasser oder einem Lawinentreffer prüft das Spiel die letzte Position auf der Rückkehrkurve. Sie liegt je nach Anfahrtsweg etwas neben oder unter dem späteren Absetzpunkt. Ist ein aktiver Wagen auf allen drei Achsen weniger als 120 Karteneinheiten entfernt, wartet der zurückkehrende Wagen dort. Nach 1/36 Sekunde folgt die nächste Prüfung.

## Vergleich mit der deutschen Windows-Version

Die lokalen Versuche führten die letzte Kurvenberechnung sowie die Abstandsprüfung in der Windows-Datei aus. Der Effektzähler beginnt dabei auf 79 von 80. Die letzte Kurvenposition ergibt sich aus dem Anteil 39/40. Horizontal wird dieser Anteil über die importierte Tabelle umgerechnet. Die Höhe folgt ihm linear. Bei der [Lawine](../0.0.201/README.md) zählt weiterhin die Höhe am Beginn der Fahrt.

| Ereignis | Kurve | Fahrzeugvergleich | Bei Belegung zurück auf 79 |
| --- | --- | --- | --- |
| Explosion | 0x42f82c | 0x42f9e1 | 0x42fbb9 |
| Wasser | 0x43189f | 0x431a54 | 0x431c3a |
| Lawine | 0x432759 | 0x43290e | 0x432af3 |

Pro Ereignis wurden vier vorgegebene Wege, drei Achsen, elf Abstände und vier Zustände des zweiten Wagens geprüft. Die Abstände umfassen die Grenze und Werte 0,01 Einheiten davor und dahinter. Vorher wichen 384 von 1.584 Entscheidungen ab. Jetzt stimmen alle 1.584 überein. Mit gespiegeltem X ergaben sich in Godot dieselben Entscheidungen. Für Rundungsfehler der Weltkoordinaten verwendet Godot eine Toleranz von 0,00004 m.

Die Windows-Routinen überspringen andere Wagen mit aktiven Unfallzuständen an den Offsets 0x354, 0x358 oder 0x35c. Das gilt auch für noch sichtbare Wagen in der Lawine. Im Duell berücksichtigt Godot den zweiten Spieler einmal an seiner tatsächlichen Position. Die Kopie für die zweite Ansicht belegt keinen weiteren Platz.

## Prüfungen und Grenzen

[returns.gd](../../game/tests/returns.gd) prüft 37 aufeinanderfolgende belegte Versuche bei 36, 72 und 120 Hz. Die Freigabe erfolgt jeweils nach insgesamt 117 Effektschritten mit nur einem Neustartsignal. Für den [früheren Kanada-Vergleich](../0.0.34/README.md) liegen die Freigaben in Godot jetzt bei den Physikschritten 267 und 326. Der Abstand steigt von 0,475 auf rund 0,492 Sekunden. Im Windows-Mitschnitt betrug er rund 0,54 Sekunden. Die Ursache des verbleibenden Zeitunterschieds ist offen.

Die isolierten Versuche belegen die Freigabeprüfung für vorgegebene Wege. Die Auswahl des Zielabschnitts, der Verlauf nach der Freigabe und das Zusammenspiel mehrerer gleichzeitig fahrender Wagen können weiterhin abweichen. Die Originaldaten und vollständigen Messreihen bleiben lokal.
