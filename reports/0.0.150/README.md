# 0.0.150 · Schalten und Ausweichen

## Beobachtungen aus der Windows-Fassung

Bei Vollgas auf Island schalteten der Schulbus und alle fünf Gegner nach 31 Anforderungen in den zweiten Gang. Die [Motorsteuerung](../../game/tracks/handling.gd) unterscheidet jetzt, wann der neue Gang die Zugkraft verändert.

- Beim Spieler ruft die Windows-Fassung zuerst die Motorberechnung über `0x42203e` und dann die Automatik bei `0x4221dd` auf. Die neue Kraftkurve gilt ab dem nächsten Befehl.
- Die Gegner schalten bei `0x423483` vor der Motorberechnung. Beim ersten Gegner stieg die Zugkraft schon beim Schalten von 402 auf 6.522 N und beim nächsten Befehl auf 11.417 N.
- Die [Messprobe](../../game/tests/rival_motion.gd) übernimmt für alle sechs Wagen auch die Kraftreserve unmittelbar vor dem Schalten. Beim Bus bleibt diese Reserve noch einen Befehl erhalten. Alle zwölf Kraftwerte beim und nach dem Schalten stimmen auf 0,01 N mit der Aufnahme überein.

Die Windows-Fassung aktualisiert Fahrzeugmitte und Achsen bei `0x42313e` bis `0x423226` für jeden Wagen einzeln. Bei der Suche nach dem nächsten Fahrzeug ab `0x4141ea` stehen später bearbeitete Gegner noch an ihrer vorherigen Position. In Österreich macht das rund 70 cm aus. Für die eigene Bewegungsrichtung zählt außerdem die Verschiebung durch einen Zusammenstoß. Die [Gegnersteuerung](../../game/tracks/field.gd) verwendet dafür den tatsächlich zurückgelegten Weg.

## Startvergleich

Einzelrennen auf Profi mit stehendem Schulbus und den aufgezeichneten Bildzeiten bis Grün. Godot lief mit 120 Hz, die Gegner mit 72 Hz. Die Tabelle zeigt den mittleren horizontalen Abstand der fünf Gegner zu den Windows-Positionen nach rund zwei Sekunden in Metern. Bei mehreren Ablesungen desselben Bewegungsschritts zählt jeweils die letzte. Dadurch ändert sich der Vergleichswert für Österreich gegenüber [0.0.149](../0.0.149/README.md).

| Strecke | 0.0.149 | 0.0.150 |
| --- | ---: | ---: |
| Kanada | 0,166 | 0,028 |
| USA | 2,366 | 0,437 |
| Karibik | 0,329 | 0,181 |
| Brasilien | 2,472 | 0,960 |
| Österreich | 0,974 | 0,034 |
| Island | 1,393 | 0,194 |
| Japan | 0,321 | 0,076 |
| **Mittel** | **1,146** | **0,273** |

Der [Lenktest](../../game/tests/rival_clock.gd) prüft in Kanada, den USA und Österreich je einen aufgezeichneten Ausweichvorgang. Die Positionen liegen dabei weniger als 5 mm und die Lenkbefehle weniger als 0,01 Einheiten auseinander.

Die Messung beschreibt nur die Startphase. Nach 2,5 Sekunden beträgt die mittlere Abweichung noch 0,941 m gegenüber 1,811 m zuvor. In Japan steigt sie zu diesem Zeitpunkt von 0,321 auf 0,513 m. Auch die Ladezeit und weitere Fahrzeugkontakte beeinflussen den Verlauf.

## Weitere Prüfungen

Auf Island lösten alle fünf aktiven Geysire bei Spieler und Gegner einen Salto aus. Der Schulbus explodierte im [Sprungtest](../../game/tests/jumps.gd) beim Kontakt mit jeder der beiden aufsteigenden Vulkankugeln und kehrte auf die Fahrbahn zurück. Ohne Kontakt landete er unbeschädigt. Das galt auch auf der gespiegelten Strecke. Zwei lokale Netzwerkprozesse bestätigten beide Reaktionen, Zielreihenfolge und Zeiten.

Die Prüfungen für Fahrverhalten, Kontakte, Nebenwege, Rennen, Verfolgung, Meisterschaft, Zielkamera und Minikarten sowie 89 Python-Tests bestanden. Alle 927 Archiveinträge wurden lokal geprüft. Originaldaten, Messaufnahmen und spielbare Projekte bleiben außerhalb von Git.
