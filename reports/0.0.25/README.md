# 0.0.25 · Felsen und Unterführungen

## Vergleich an der kanadischen Holzrampe

Zwei Fahrten mit dem Schulbus im Zeitrennen der mitgelieferten Windows-Fassung. In einer temporären Kopie standen die Startmarkierungen in den Abschnitten 120 und 121. Durch frühes Gaswegnehmen erreichte der Bus die Rampe laut Tacho mit rund 60 bzw. 76 km/h. Beide Male explodierte er unterhalb der oberen Fahrbahn vor dem Holzverbau. Anschließend stand der Bus mit blauen Sternen auf einem tiefer gelegenen Erdweg. Der exakte Rücksetzabschnitt lässt sich am Bildschirm nicht ablesen.

Bei vergleichbaren Anfahrten in Godot mit 61 und 77 km/h schlägt der Bus auf der unteren Straße bzw. am Hang auf. Beide Treffer gehören zum unteren Streckenabschnitt 71. Die vorhandene Rücksetzlogik wählt Abschnitt 73. Dort steht der Bus nach der Explosion mit Bodenkontakt. Bei 91 km/h lenkt ein steiler Felskontakt die Bewegung ab. Alle drei Versuche wurden auch gespiegelt gefahren.

## Daten und Logik

Die Windows-Routine ab `0x424ec3` unterscheidet Kontaktflächen anhand der oberen 16 Bits der Dreiecksflags. Die Werte 10 bis 19 setzen den Zustand bei `+0x274`. Die Werte 0 bis 9 löschen ihn unter einer Höhenbedingung. Bei der Landung ab `0x423b90` spielt dieser Zustand für 20 bis 29 sowie 110 bis 130 eine Rolle. Die zweite Verzweigung ab `0x423c6d` behandelt unter anderem 131 als eigenes Ereignis. Am Wasserfall in Kanada tragen die tiefer gelegenen Flächen im Flussbett die Kennung 131.

Der [Importer](../../tools/import_levels.py) ergänzt VQT6 um ein 32-Bit-Wort pro sichtbarem oder als Mesh gespeichertem Dreieck. Das unterste Byte gibt die relevante Kennung aus der SRF-Auswahl an. Bei 110 und 131 enthalten die oberen Bits zusätzlich die um eins erhöhte Abschnittsnummer, sofern der Abschnitt zur Streckentabelle gehört. Null steht jeweils für keine Zuordnung. Abgesehen von der Versionskennung stimmen alle älteren Felder auf allen sieben Strecken bytegenau mit 0.0.24 überein.

| Kennungen | Dreiecke | Verwendung in Godot |
|---|---:|---|
| 10–19 | 379 | Oberer Weg an der Rampe |
| 20–29 | 318 | Untere Fahrbahn |
| 80 und 90 | 19.367 | Kontakt mit steilen Flächen |
| 110 | 1.316 | Gelände unter oder neben einer Brücke |
| 131 | 176 | Absturzfläche wie am kanadischen Wasserfall |

[Level](../../game/tracks/level.gd) baut aus den markierten Dreiecken getrennte Kollisionskörper für Strahlabfragen. Sie beeinflussen weder die Radaufhängung noch die Jolt-Kollisionen des Chassis. [Drive](../../game/tracks/drive.gd) prüft den Weg der Wagenunterseite zwischen zwei Physikschritten. Bei steilen Flächen bleibt die Bewegung entlang des Felsens erhalten. Bei einem Fehlversuch hat der getroffene untere Abschnitt Vorrang vor der Absprungrampe. Die blauen Sterne verwenden die fünf Formen aus DIVSPR.TEX und eine nach den Referenzbildern gewählte Farb- und Transparenzskala.

Die Abfrage am Wagenmittelpunkt, die Steilheitsgrenze, der Rückstoß von acht Prozent sowie die Dauer und Verteilung der Sterne sind Näherungen. Der Ebenenzustand gilt bisher für die elf Sprünge. Die getrennten Ereignisse des Originals für 110 und 131 nutzen in Godot noch denselben Explosionsablauf. Ältere Projekte ohne Kontaktkennungen behalten ihre bisherige Fluglogik.

## Prüfungen

- 48 Python-Tests bestanden. Der neue Test prüft den transparenten Rand und den hellen Kern der Sterne.
- Im Basisprojekt und im neu konvertierten Projekt bestanden je 242 reguläre Sprünge mit allen elf Wagen auf allen elf Rampen in beiden Spiegelvarianten. Der [Ebenentest](../../game/tests/decks.gd) prüft zusätzlich die Fahrbarkeit der unteren Straße, je vier Fehlversuche pro Spiegelvariante, die Rückkehr auf die Fahrbahn und das Ausblenden der Sterne.
- Der Schulbus fuhr in beiden Projekten die kanadische Runde ohne Explosion mit zwei Landungen. Die Godot-Tests für Rückkehr, Rennen und Hindernisse sowie der Streckentest im Basisprojekt und die Fahrzeugkontakte im eigenständigen Projekt bestanden.
- Die eigenständige Fassung wurde frisch konvertiert und die ZIP-Datei geprüft. Im bestehenden lokalen Projekt wurden die Kontaktkennungen nur nach Abgleich der Terrain-Meshes ergänzt. Start, Ebenen, Sprünge mit dem Bus und Kanada-Runde bestanden dort ebenfalls. Eine OpenGL-Aufnahme der Rückkehr zeigte blaue Sterne und die Minikarte.

```sh
python3 -m unittest discover -s tests
godot --headless --path build/Klassik-Godot-025 --fixed-fps 15 --script tests/decks.gd
godot --headless --path build/Klassik-Godot-025 --fixed-fps 15 --script tests/jumps.gd -- --full
godot --headless --path build/Klassik-Godot-025 --fixed-fps 15 --script tests/crests.gd
```
