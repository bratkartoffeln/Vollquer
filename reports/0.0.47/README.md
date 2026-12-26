# 0.0.47 · Kurvenfahrt und Rückwärtsgang der Gegner

Auf Moosejaw Falls können die Gegner in der ersten Kurve nach außen rutschen und bei einem Stoß quer zur Straße stehen bleiben. Wenn ein Wagen festhängt, stellt der Fahrer zunächst die Räder gerade und bremst. Bei niedrigem Vorwärtstempo legt die Automatik den Rückwärtsgang ein. Der Wagen setzt mit Gegenlenkung zurück, richtet die Räder erneut gerade und gibt wieder Gas.

## Was aus der deutschen Windows-Fassung stammt

- Die [Lenkung](../../game/tracks/rival_driver.gd) benutzt ab `0x444d91` für alle Gegner die zwölfte Tabellenzeile. Der [Import](../../tools/import_physics.py) liest die Werte 40 und 90 aus `0x492408` und `0x492468`. Unter 40 km/h steigt der Lenkeinschlag. Der zweite Wert bestimmt, wie stark. Die Routine ab `0x444e6c` übernimmt den Winkel direkt. Die sichtbaren Vorderräder folgen geglättet. In der Godot-Fassung lässt sich das Wertepaar in `classic/rules.tres` unter **Rival Steering** ändern.
- Der Zähler ab `0x4145d2` läuft bei mehr als 1,4 Radiant Abweichung zur Straße oder unter 25 km/h Vorwärtsgeschwindigkeit am Boden. Bei jedem Aufruf kommen im Sechserfeld sechs Schritte hinzu. Wird der Weg frei, endet die Zählung. Auf Abschnitten in den USA, in Österreich und auf Island zieht die KI ein begonnenes Manöver länger durch.
- Die Windows-Aufzeichnungen zeigen die erste Geradeausstellung bei 48 Schritten. Von 54 bis 96 beträgt der Betrag des Lenkbefehls mindestens 70. Bei 102 steht die Lenkung wieder gerade. Bei fortgesetzter Blockade beginnt die Zählung nach 156 Schritten erneut. Das Bremspedal erhält das 1,5-Fache der angeforderten Gasstellung, höchstens 100 Prozent. Über den Rückwärtsgang entscheidet die Automatik bei 2 m/s.
- Die [Fahrzeugbewegung](../../game/tracks/field.gd) verwendet die [Kraftrechnung](../../game/tracks/handling.gd) des Spielers mit den Werten für Masse, Achsabstand, Längs- und Seitenhaftung der Gegner. Der Wagen behält die Bewegung und Drehung nach einem Stoß. Die Lenkeingabe wirkt über die Räder. Für die Steigung und Querneigung werden die vier Höhen im Fahrbahnraster ausgewertet.

## Vergleich mit Messfahrten

Drei Aufzeichnungen in einer separaten Wine-Kopie des hochgeladenen Spiels enthielten sechs Rangiermanöver. Eine weitere Fahrt mit dem School Bus gegen fünf Gegner in der Profi-Klasse lieferte zusätzlich die tatsächlichen Lenkwinkel der Physikkörper.

Der [Godot-Test](../../game/tests/rival_motion.gd) übernimmt für jede Bodenmessung ab Sekunde zwei den gespeicherten Lenkbefehl, den Zähler, den Belag und das vorzeichenbehaftete Tempo. Von 2.757 Ablesungen lagen 2.570 weniger als 0,000001 Radiant und 2.725 weniger als 0,02 Radiant vom gemessenen Winkel entfernt. Beim Rangieren lagen 129 von 133 unter 0,02 Radiant. Mehrere Ablesungen können zum selben Fahrbefehl gehören.

Zwei kurze Fahrten beginnen mit gemessener Geschwindigkeit, Drehung und Zugkraft. Die Lenk- und Pedalbefehle bleiben während des jeweiligen Intervalls konstant. Die Neigung wird zwischen den beiden Messpunkten interpoliert. Die Tabelle zeigt die Abweichung am Ende der freien Bewegung in Schritten von 1/72 Sekunde.

| Wagen | Bewegung | Schritte | Position | Richtung | Geschwindigkeit |
|---|---|---:|---:|---:|---:|
| Banana | Einlenken | 10 | 0,35 cm | 0,0023° | 0,064 m/s |
| Redneck | Rückwärts mit Gegenlenkung | 16 | 2,75 cm | 0,083° | 0,289 m/s |

Diese Werte gelten für die kurzen Abschnitte mit vorgegebenen Eingaben. Über eine volle Runde beeinflussen auch die Entscheidungen der Fahrer, Kollisionen und die Abtastzeitpunkte den Verlauf.

## Tests und verbleibende Annäherungen

Der Blockadetest hält einen Fahrer bis zum ersten Rückwärtsbefehl an. Nach dem Lösen fährt er zurück und beschleunigt wieder vorwärts. In zusätzlichen Rundentests mit 30 und 120 Hz erreichten alle fünf Gegner auf jeder der sieben Strecken das Ziel. Bei der Landung wird der vorherige Versatz nur einmal berücksichtigt. In diesen Läufen gab es am Boden keinen horizontalen Schritt über 90 m/s mal Schrittzeit zuzüglich 55 cm für Kontaktkorrekturen.

63 Python-Tests und 15 Godot-Tests liefen fehlerfrei. Dazu gehörten die Kollisionen beim Start, 88 Sprungversuche sowie die Rundentests normal und gespiegelt. Die eigenständige Fassung bestand die Messwiederholung und acht Godot-Tests. Im gerenderten Rennen blieben die Minikarte und die Anzeigen sichtbar. Das ZIP enthält die geprüften Änderungen.

Die Straßenlinie liefert weiterhin Fortschritt und Basishöhe. Aus den Torbreiten ergibt sich eine zusätzliche seitliche Begrenzung. An Sprüngen und bei der Rückkehr zur Straße gibt es noch Richtungskorrekturen. Ältere Importe ohne KI-Tabellen folgen weiterhin ihrer bisherigen Linie. Die vollständigen Messreihen und konvertierten Spieldaten bleiben lokal.
