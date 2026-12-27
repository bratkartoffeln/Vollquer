# 0.0.115 · Antrieb und Kamera beim Salto

## Beobachtung auf Cape Thor

Bei 8 m/s Vorwärtsfahrt meldete der gegnerische Motor am Scheitel des Saltos −8 m/s. Die Längsachse des sichtbaren Wagens zeigte in diesem Moment nach hinten. Beim Spieler übersprang die Flugsteuerung während der Drehung die Motorberechnung, und die kurz zuvor gezündete Nitroladung blieb bei 100 Prozent. Auch die Zielkamera konnte sich beim Blick auf einen Gegner plötzlich umdrehen.

## Vergleich mit der deutschen Windows-Fassung

- Die Berechnung bei `0x40e5be` bis `0x40e60d` verwendet die beiden horizontalen Geschwindigkeitskomponenten und den Winkel um die Hochachse. Der Salto verändert den separaten Nickwinkel bei `0x425eaa`. Die [Flugrechnung](../../game/tracks/flight.gd) ermittelt die Geschwindigkeit für Spieler und Gegner aus dem horizontalen Winkel einschließlich der Drehung während des Flugs.
- Die Eingaberoutine bei `0x4420c0` ruft bei `0x442178` den Motor und bei `0x442180` die Turboverarbeitung auf. Die Entladung bei `0x443064` verwendet den Aktivzustand und läuft unabhängig vom Saltozähler. Die [Spielersteuerung](../../game/tracks/drive.gd) verarbeitet die Eingaben nun auch bei einem Treffer. Die Flugbahn folgt weiterhin der [belegten Bewegung](../0.0.51/README.md).
- Die beiden Abfragen bei `0x43cb00` und `0x43cc64` überspringen während der Drehung das Kopieren der Fahrzeugneigung in das Kamerafeld bei Offset `0xb0`. Die [Kamera](../../game/tracks/classic_camera.gd) behält den letzten Wert und folgt weiterhin der Höhe des Wagens. Die Zielkamera bestimmt ihre horizontale Richtung während des Saltos aus der Flugrechnung.

## Prüfung

Der [Salto-Test](../../game/tests/strikes.gd) stellt an jedem der fünf isländischen Geysire einen Gegner auf. Bei Phase 40 bleibt er auf der Straße. In Phase 41 startet der Salto. Für den Vergleich startet der Schulbus mit gleichem Tempo und derselben Ausrichtung über einen direkten Aufruf der Trefferreaktion. Der [Streckenphysiktest](../../game/tests/hazards.gd) prüft den automatischen Treffer beim Spieler gesondert.

Bei Schritt 40 des Gegners mit 72 Hz und Schritt 67 des Spielers mit 120 Hz standen beide kopfüber. Beide Motoren meldeten weiterhin 8 m/s und beide Anzeigenwerte lagen bei 50 Prozent. Die Zielkamera behielt die Richtung und die vorgegebene Neigung. Beide Wagen landeten ohne Explosion. Alle zehn Fälle auf der normalen und gespiegelten Strecke bestanden. Die Werte stammen aus kontrollierten Godot-Versuchen. Für diese zehn vollständigen Fahrten liegt keine parallele Windows-Aufzeichnung vor.

Die [Vulkankugeln](../../game/tests/traffic.gd) lösen beim Kontakt im Sprung weiterhin eine Explosion mit Rücksetzung aus. Die Prüfungen für 88 Gegnersprünge, Schanzen, Fahrzeugkontakte, Kamera, Zielansichten, Turbo, Klassikmenüs und 89 Python-Tests bestanden. Das lokale Archiv enthält 914 geprüfte Einträge. Alle sieben Minikarten stimmen mit den lokalen Streckendaten überein.
