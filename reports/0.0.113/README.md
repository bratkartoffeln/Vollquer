# 0.0.113 · Motorkraft und Anfahrt zur Schanze

## Karibik

Der Coop startet im niedrigen Gang acht Meter vor der zweiten Kante mit gehaltenem Gas. In [0.0.112](../0.0.112/README.md) fiel er bei 43 m/s mit 72 Hz ins Wasser und landete mit 120 Hz. Jetzt landet er bei beiden Frequenzen. Die Abhebegeschwindigkeiten liegen 0,008 m/s auseinander, die Absprungpunkte rund 1,5 mm.

| Starttempo | 72 Hz in Godot | 120 Hz in Godot |
| ---: | --- | --- |
| 42,8 m/s | Wasser | Wasser |
| 42,9 m/s | Landung | Landung |
| 43,0 m/s | Landung | Landung |

Die drei [Versuche](../../game/tests/jumps.gd) verwenden künstliche Startwerte auf der normalen Strecke. Eine identische Windows-Fahrt fehlt. Die Ergebnisse gelten für diese Anfahrt. Im Spiel bleibt der Physiktakt bei 120 Hz.

## Reihenfolge in der Windows-Fassung

Die lokale deutsche Windows-Fassung liest bei `0x40e56e` die bisherige Motorkraft und speichert bei `0x40e60d` das Tempo vor der Bewegung. Nach jedem zweiten Schritt bereitet sie den nächsten Motorwert vor. Die Abfrage bei `0x42340e` und der Wechsel bei `0x42355e` steuern diesen Takt. Der Aufruf bei `0x4234cc` folgt der Fahrzeugbewegung bei `0x422862`. Die Kennlinie verwendet bei `0x44276f` das zuvor gespeicherte Tempo.

Beim ersten Nitroimpuls vor dem kanadischen Wasserfall war im Schulbus bereits ein Kraftwert von 20,5445 m/s² gespeichert. Aus der gleichzeitigen Geschwindigkeitsänderung ergaben sich nach Abzug der Hangbeschleunigung noch 0,0863 m/s². Der höhere Wert wirkte erst im Anschluss.

- Der [Motor](../../game/tracks/handling.gd) ermittelt das Tempo in der Mitte des 36-Hz-Intervalls. Für die [Gegner](../../game/tracks/rival_driver.gd) liegt die Messung direkt auf einem der beiden 72-Hz-Schritte.
- Beim [Spieler](../../game/drive/kiesel.gd) kann die Motorkraft mitten in einem Jolt-Schritt wechseln. Die Reifenhaftung begrenzt beide Anteile einzeln. Für die Vorwärtsfahrt wird die Wegdifferenz zwischen zwei Schrittweiten über die Geschwindigkeitsänderung angenähert. Die Korrektur setzt freie Räder und mehr als 1 m/s Vorwärtstempo voraus.
- Beim Eintritt in den [Schanzenbereich](../../game/tracks/drive.gd) bleibt der Zeitpunkt der Bodenmessung an den Motortakt gekoppelt. Der Abstand zur Schanze bestimmt damit die Aktivierung der Messung, aber nicht mehr ihren Takt.

## Vergleichsfahrten

Die [sechs Schulbusfahrten auf Anfänger](../../game/tests/approach.gd) in Kanada haben denselben Ausgang wie in der Windows-Fassung. Der erste erfasste Flugpunkt liegt bei allen sechs Fahrten weniger als 6,1 cm vom Messpunkt entfernt. Am Wasserfall mit Nitro sinkt die Abweichung von 58,5 auf 4,4 cm. Bei den vier Zwischenmessungen dieser Anfahrt unterscheidet sich das Tempo um höchstens 0,0007 m/s. Beim ersten Kontakt nach dem Flug beträgt die größte Abweichung der sechs Fahrten 41,2 cm.

Bei der kurzen Brasilien-Fahrt stieg die Neigung zwischen den letzten beiden Aufnahmen von 0,000301 auf 0,110301 Radiant. Der letzte Schritt mit Antrieb und ein freier Schritt erklären diesen Unterschied. Das gespeicherte Tempo entspricht bereits der Fluggeschwindigkeit. Der Test vergleicht den ersten erfassten Flugpunkt jetzt einen Schritt nach dem Abheben.

Bei 25 Anfahrten nach Gaswegnahme stimmen Landung oder Absturz auch gespiegelt mit der jeweiligen Referenz überein. Der größte Abstand beim ersten Kontakt beträgt auf der normalen Strecke 0,89 m. Auf der gespiegelten USA-Strecke landet der Coop nach einer Anfahrt mit 46,5927 m/s rund 1,30 m vom gespiegelten Windows-Messpunkt entfernt. Damit ist der größte Abstand in der Spiegelprüfung gegenüber zuvor 0,92 m gestiegen. Für die Spiegelprüfung wird nur die Strecke gespiegelt. Die Messpunkte des Fahrzeugs sind leicht asymmetrisch.

Bei zwei kurzen [Fahrmanövern der Gegner](../../game/tests/rival_motion.gd) sank der Positionsfehler von 3,5 auf 1,2 mm und von 27,5 auf 7,9 mm. Die Messungen umfassen zehn beziehungsweise 16 Bewegungsschritte.

## Weitere Prüfungen

- Elf Fahrzeuge, elf Schanzen, beide Richtungen. Bei 50 m/s im hohen Gang mit Gas gelangen alle 242 geraden Sprünge. Bei 43 m/s mit Gas in zwei Gängen waren 46 von 484 Versuchen zu kurz, beim Ausrollen 144 von 242.
- Die [Kuppenfahrt](../../game/tests/crests.gd) prüft den Bandenkontakt mit Nitro direkt nach dem Laden der Strecke. Der Schulbus landet danach wieder auf der Straße. In einer eigenen Runde ohne Nitro absolviert er beide markierten Sprünge.
- Im [Rundentest](../../game/tests/rival_clock.gd) erreichten alle fünf Gegner auf allen sieben Strecken bei 30, 72 und 120 Hz das Ziel. Bei diesen Fahrten ohne Spieler und Hindernisse gab es keine Rücksetzung mehr, auch in der Karibik.
- [Geysire](../../game/tests/hazards.gd) und [Vulkankugeln](../../game/tests/traffic.gd) lösen weiterhin Salto beziehungsweise Explosion mit Rücksetzung aus.
- 89 Python-Tests bestanden. Alle 914 Einträge des lokalen Archivs und die sieben Minikarten wurden geprüft. Originaldaten und Aufzeichnungen bleiben lokal.
