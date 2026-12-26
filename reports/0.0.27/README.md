# 0.0.27 · Turbo und Gegnerantrieb

## Fahrvergleich in Kanada

Für die Messungen lief das bereitgestellte deutsche Windows-Spiel in einer temporären Kopie unter Wine. Das Einzelrennen und die Zeitrennen starteten an der regulären Ziellinie. Die Geschwindigkeiten sind gerundete Tachoablesungen. Im [Godot-Test](../../game/tests/turbo.gd) steuert die normale Eingabe den Schulbus. Das Tempo wird aus der Geschwindigkeit des Fahrzeugs bestimmt.

| Versuch | Windows | Godot 4.8 |
|---|---:|---:|
| Turbo aus dem Stand ohne Gas, höchster beobachteter Wert | 71 km/h | 72 km/h |
| Turbo auf der Startgeraden, direkt vor dem Zünden | 125 km/h | 126 km/h |
| Mit Gas und Turbo, höchster beobachteter Wert vor der ersten Kurve | 254 km/h | 251 km/h |

Die Werte dienten zur Abstimmung. Insbesondere unmittelbar nach dem Zünden beschleunigt der Bus in Godot schneller als in den Vergleichsbildern. Die letzte Messung hängt auch davon ab, wann der Wagen die äußere Begrenzung erreicht. In einer zweiten Windows-Fahrt mit späterem Zünden lag der höchste abgelesene Wert bei 232 km/h.

Im Einzelrennen unter Wine lagen nach rund zwei Sekunden mindestens zwei Gegner vor dem Bus. Sein Tacho zeigte zu diesem Zeitpunkt rund 178 km/h. Bei drei Sekunden waren hinter einem Gegner Turbosterne zu sehen. Im Godot-Test lagen die fünf Gegner nach zwei Sekunden bei 126 bis 135 km/h, der Bus bei 166 km/h. Der erste Gegner zündete nach rund 3,46 Sekunden. Die Startreihenfolge und das frühe Überholen weichen noch ab. Gasbeginn, Wagenreihenfolge und Gegnerverhalten lassen sich aus den Einzelbildern nur eingeschränkt vergleichen.

## Turbo

Die Routine ab `0x443064` zieht bei aktivem Turbo 2,5 Einheiten je Schritt ab. Nach 40 Schritten ist die Ladung verbraucht. Zum Wiederaufladen liest sie bei `0x4432c2` den Wert des gewählten Wagens aus der Tabelle ab `0x4924a0`. Der [Impuls](../../game/tracks/turbo.gd) läuft mit 36 Schritten je Sekunde. Das entspricht dem beobachteten Verlauf der Anzeige. Beim Bus dauern Entladung und anschließendes Laden zusammen rund 8,06 Sekunden. Ein gehaltener Tastendruck verbraucht weiterhin nur eine Ladung.

Der Schub nutzt die Restladung, den Turboeintrag des Motors und den zusätzlichen Term unter 20 m/s aus `0x443102` bis `0x4431a2`. Die Fortschreibung des Kraftanteils übernimmt den Faktor 0,8 aus `0x442b0f`. Ohne Gas ersetzt ein geschwindigkeitsabhängiger Widerstand den vorherigen Kraftanteil. Die Umrechnung für Jolt, die Begrenzung auf 54 m/s² zusätzlichen Schub und die getrennte Behandlung des normalen Antriebs sind angenähert. Der Impuls pausiert während der bisherigen Sprunglogik. Andere Vollquer-Fahrmodi behalten ihre eigenen Turboregeln.

## Gegner und Klassen

- Die Abfrage bei `0x423425` kennzeichnet computergesteuerte Wagen. Für diese verwendet die Windows-Fassung bei `0x442d3d` und `0x4431a7` die zwölfte Kennlinie und Turbostärke. Die Masse bei `0x41e05e` und der Ladewert bleiben modellspezifisch. Der [Importer](../../tools/import_physics.py) speichert die beiden Vorwärtsgänge und die Turbostärke der Gegner zusammen mit den vier Faktoren für Tempo und Haftung aus `0x492980` und `0x4929a0` in der lokalen Datei `rivals.vqa`. Im eigenständigen Projekt stehen diese Werte in `classic/rules.tres`.
- Die zweite Version von VQI ergänzt je Strecke die sechs Vorschauabstände aus `0x493760`, elf Fahrerprofile ab `0x4938f8` und die nach innen versetzten Torkanten. Die Windows-Routine ab `0x415a01` rückt die Endpunkte um je 18 horizontale Einheiten ein. Für die Oberflächenangabe aus TRI übernimmt Godot bei Werten unter 30 die letzte Ziffer. Unbekannte Werte werden als Belag null behandelt.
- Der [KI-Fahrer](../../game/tracks/rival_driver.gd) sucht wie ab `0x413915` das entfernteste sichtbare Tor. Die Richtung zum Ziel muss zwischen den beiden Kanten jedes dazwischenliegenden Tors verlaufen. Die quadrierten Winkeländerungen der Fahrtrichtung gehen ab `0x413b32` zusammen mit Fahrerprofil und Belag in die Kurvenbewertung ein. Das Gaspedal berücksichtigt außerdem Höhenunterschied und Tempo.
- Die Zündentscheidung folgt den Vergleichen ab `0x4148a3`. Sie verlangt volle Ladung, keinen Bremsbefehl und ein fahrbereites Fahrzeug. Bei freier Sicht über mehr als drei Abschnitte zählen Kurvenwert und Lenkeinschlag. Der Sonderbefehl für Sprünge in Klasse null bleibt den Sperren in Kanada und Österreich untergeordnet. Ausweichmanöver, Schaltzeiten und der Lenkwinkel sind angenähert. Die Gegner folgen noch der Rennlinie mit seitlicher Verschiebung und vereinfachter Flugbahn.

## Prüfung

50 Python-Tests. Godot-Prüfungen für den Impuls mit 30, 36, 72 und 120 Schritten pro Sekunde, alle vier Rennklassen, Gegner und Spieler, Kontakte, Rennen, Fahrverhalten, Kuppen, Sprünge, Hindernisse und das unabhängige Projekt. Im Rundentest über sieben Kurse in beiden Orientierungen erreichten alle 70 Gegner das Ziel. Die fünf Gegner je Lauf zündeten zusammen 285-mal. Die Tests fahren ohne aktiven Spieler und ohne Hindernisse. Die Aufzeichnung endet mit dem letzten Gegner, sodass schnellere Fahrer bereits eine weitere Runde begonnen haben können.

Die Konvertierung mit elf Fahrzeugen und sieben Strecken sowie die ZIP-Integritätsprüfung bestanden. Im gerenderten Hindernistest blieben Turbosterne, sinkende Ladung und Minimap sichtbar. Die ursprünglichen Spieldateien und die konvertierten Medien bleiben lokal.
