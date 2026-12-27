# 0.0.203 · Aufsetzen nach der Rückkehr

Nach einem Unfall federn Spieler und Gegner beim Aufsetzen wie nach einem Sprung. Der bisherige Höhenzuschlag von 16 cm beim Spieler entfällt bei dieser Landung. Beim manuellen Zurücksetzen bleibt er erhalten.

## Vergleich mit der deutschen Windows-Fassung

Beim Absetzen setzt die Windows-Fassung die vertikale Geschwindigkeit auf null (0x435f90) und markiert den Wagen als fliegend (0x4362eb). Die Routine ab 0x423a10 erhöht die Fallrate je Schritt um 0,2 und zieht sie von der Höhe ab. Sobald der Fahrzeugbezugspunkt unter Fahrbahnhöhe plus fünf Einheiten geraten würde, setzt ihn die Routine auf diese Grenze. Ab 0x423b13 bestimmt die Aufprallgeschwindigkeit das Nachfedern.

Die [Rückkehr](../../game/tracks/return_path.gd) berechnet diesen Zeitpunkt einmal vorab in Karteneinheiten bei 72 Hz. Die getrennte Rundung von Geschwindigkeit und Höhe ist messbar. Bei 245 Einheiten Fallweg landet der Wagen je nach absoluter Höhe im Schritt 49 oder 50. Für die Darstellung interpoliert Godot weiterhin zwischen den Schritten.

Die lokale x86-Emulation begann mit ruhendem Wagen, gesetztem Flugstatus und konstant vorgegebener Straßenhöhe. Zwölf Läufe variierten die Straße bei fester Starthöhe, zwölf weitere verschoben Straße und Start gemeinsam. In allen 24 Läufen stimmten Landeschritt und anschließende Vertikalgeschwindigkeit mit Godot auf sechs signifikante Stellen überein.

| Abschnittsmitte | Straße | Landeschritt | Fallrate danach |
| ---: | ---: | ---: | ---: |
| 0 | 0 | 49 | −1,96 |
| 152 | 152 | 50 | −2,00 |
| 0 | 50 | 44 | −1,76 |
| 0 | 100 | 38 | 3,80 |

Bei Höhe null steigt der Wagen neun Schritte nach der Landung auf 8,64 Einheiten (18,14 cm) und berührt nach 19 Schritten wieder die Straße. [returns.gd](../../game/tests/returns.gd) prüft den Verlauf, die Übergabe an Spieler und Gegner sowie die Landung bei 36, 72 und 120 Hz.

## Grenzen

Die Versuche geben den Boden vor. Sie prüfen weder die Wahl des Zielabschnitts noch die Bodenmessung auf geneigten Straßen. Im [Kanada-Vergleich](../0.0.202/README.md) bleiben die Freigaben bei Schritt 267 und 326 mit 120 Hz. Der Abstand von rund 0,492 Sekunden weicht weiterhin von den rund 0,54 Sekunden im Windows-Mitschnitt ab. Die Freigabe des zweiten Wagens liegt vor der Landung des ersten. Originaldaten und vollständige Messreihen bleiben lokal.
