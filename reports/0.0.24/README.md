# 0.0.24 · Flugbahn und Landung

## Vergleich mit der Windows-Fassung

Für die Testfahrten lief eine Kopie aus dem bereitgestellten Archiv unter Wine. In der Kopie von Canada.plc wurden nur die Markierungen für die Startlinie versetzt. Am Wasserfall begann das Zeitrennen bei Abschnitt 90, an der Holzrampe bei 119. Fahrzeug, Geometrie und Programm blieben unverändert. Der versetzte Start kann die Falschfahreranzeige auslösen. Die folgenden Werte sind Tachoablesungen aus Einzelbildern.

| Schulbus in Kanada | Beobachtung |
|---|---|
| Wasserfall mit Gas | Im Flug blieb die Anzeige bei rund 171 km/h. Der Bus erreichte die Straße hinter dem Wasserfall. |
| Wasserfall nach frühem Gaswegnehmen | Der Bus flog mit rund 77 km/h zu kurz, verlor fast das gesamte Tempo am Felsen und explodierte im Wasser. |
| Holzrampe ohne Lenken | Bei rund 170 km/h verfehlte der Bus die obere Straße. Im Tal folgte eine Explosion. |
| Holzrampe mit Turbo ohne Lenken | Bei rund 218 km/h traf der Bus ebenfalls seitlich auf den Felsen und gelangte auf die untere Straße. |

## Umsetzung

Die [Fahrlogik](../../game/tracks/drive.gd) benutzt die elf importierten Rampenpaare für die Erkennung der Fahrtrichtung. Sobald unter der Wagenmitte die Straße endet, liefert die Neigung unmittelbar hinter dem Wagen den Höhenunterschied pro Schritt. Der Flug übernimmt auch die seitliche Geschwindigkeit. Die frühere Ausrichtung auf den Zielpunkt entfällt.

Die Windows-Fassung verwendet für die horizontale Bewegung bei 0x40e9b7 und 0x40ea99 einen Schritt von 1/72 Sekunde. Bei 0x4230ff rechnet sie mit 21,76 Koordinateneinheiten pro Meter. Der [Streckenimport](../../tools/import_levels.py) skaliert diese Einheiten horizontal mit 0,045 und vertikal mit 0,021.

Die Routine bei 0x423a10 begrenzt den übernommenen Höhenunterschied bei langsamer Fahrt und abruptem Gefälle. Pro Schritt steigt die Fallgeschwindigkeit um 0,2 und wird dann von der Höhe abgezogen. Nach n Schritten beträgt der Höhenverlust daher `n × d + 0,1 × n × (n + 1)` bei anfänglicher Abwärtsgeschwindigkeit d. Godot wertet diese Formel auch zwischen den Schritten aus. Beim Aufsetzen auf eine Fahrfläche federn die importierten Fahrzeuge ab einer Fallgeschwindigkeit über acht Einheiten mit einem Fünftel zurück. Die Vollquer-Fahrzeuge verwenden dafür ihre eigene Federung.

Die senkrechte Bodenabfrage, die Toleranz an der Kante, die Neigung der Karosserie und die Übergabe an die allgemeine Sturzerkennung nach 1,4 Sekunden sind Anpassungen an Godot. Die Wagen können auf einer tieferen Straße landen. Der seitliche Aufprall auf den Felsen im Flug und die Wahl der richtigen Kollisionsebene sind noch offen. Aus den Messungen ergibt sich keine allgemeine Mindestgeschwindigkeit für alle Rampen.

## Prüfungen

- Der [Sprungtest](../../game/tests/jumps.gd) prüft in beiden Projekten jeweils 242 Anfahrten mit 43 m/s Anfangstempo acht Meter vor der Kante. Alle elf Fahrzeuge erreichten auf allen elf Rampen in beiden Spiegelvarianten die Gegenseite und hatten 40 Physikschritte später Radkontakt. Nach 0,25 Sekunden wurden Höhe und Weg mit 18 Einzelschritten verglichen. Gang und Turboladung blieben bei der Landung erhalten.
- Je Projekt gab es zehn zusätzliche Fahrten am Wasserfall. Bei 34 und 47 m/s Anfangstempo vier Meter vor der Kante wurden rund 33,7 und 47,4 Meter bis zum ersten Messpunkt nach der Landung erreicht. Bei 22 m/s oder 0,4 Radiant seitlicher Abweichung folgten Explosion und Rückkehr. Bei 0,1 Radiant gelang die Landung. Beide Spiegelvarianten ergaben dasselbe Bild.
- Der [Rundentest](../../game/tests/crests.gd) schaffte Kanada mit dem Schulbus ohne Explosion in 47,53 Sekunden über beide Rampen. Die übrigen zehn Fahrzeuge passierten die erste Kuppe ebenfalls. Der [Streckentest](../../game/tests/tracks.gd) prüft den Kontakt der Vollquer-Fahrzeuge kurz nach dem Aufsetzen, bevor sie die nächste Kuppe erreichen.
- 47 Python-Tests sowie Godot-Prüfungen für Fahrzeuge, Kontakte, Rennen, Streckenphysik, Rückkehr und das eigenständige Projekt bestanden. Beim parallelen Lauf meldete Jolt einmal eine volle Auftragswarteschlange. Der einzelne Fahrzeugtest lief ohne Warnung durch.
- Alle elf Sprünge wurden unter OpenGL gerendert. Auf beiden kanadischen Aufnahmen waren Tacho und Minikarte sichtbar. Das neue lokale Projekt und die ZIP-Datei liegen unter `build/Klassik-Godot-024` und `build/Klassik-Godot-024.zip`. Die ZIP-Prüfung war fehlerfrei. Auch das temporäre Importverzeichnis unter `build` fällt nun unter den Git-Ausschluss.

```sh
python3 -m unittest discover -s tests
godot --headless --path game --fixed-fps 15 --script tests/tracks.gd
godot --headless --path build/Klassik-Godot-024 --fixed-fps 15 --script tests/jumps.gd -- --full
godot --headless --path build/Klassik-Godot-024 --fixed-fps 15 --script tests/crests.gd
```
