# 0.0.175 · Federung am Regenbeginn in Kanada

Die [Fahrzeugdarstellung](../../game/tracks/classic_camera.gd) federt Nickwinkel, Rollwinkel und Höhenkorrektur für jeden Wagen einzeln ab. Die sichtbaren Räder folgen der projizierten Straße mit Verzögerung. Ein Anschlag verhindert, dass die gedämpfte Achse in die Straße eintaucht. Beim Abheben bleiben bis zu sechs Zentimeter zusätzlicher Freiraum. Nach großen Positionssprüngen oder langen Bildpausen startet die Federung ohne Restgeschwindigkeit.

Die Kreisfrequenz von 29 rad/s und der Dämpfungsgrad von 0,68 sind für Godot gewählt. Die Originaldaten bestimmen weiter die Radpositionen und das Fahrverhalten. Die zusätzliche Federung betrifft die Darstellung einschließlich Gegner und zweiter Ansicht im Duell. Sie verändert weder Kollisionskörper noch Flugbahn.

## Vergleich der Godot-Versionen

Der [Kuppentest](../../game/tests/crests.gd) folgt der Fahrlinie mit normalen Steuereingaben. Zwischen 480 und 560 m auf der ersten Strecke misst er bei 120 Hz die größte kombinierte Änderung von Nick- und Rollwinkel der Karosserie pro Schritt. Die Wettereffekte sind abgeschaltet. Für den Vergleich lief derselbe Messcode in einer Kopie von 0.0.174.

| Fahrzeug | 0.0.174 | 0.0.175 |
|---|---:|---:|
| School Bus | 11,55° | 1,25° |
| Monster | 2,35° | 0,77° |
| Bug | 7,43° | 3,34° |
| Smoke | 2,28° | 1,10° |
| Coop | 6,98° | 3,22° |
| Banana | 7,45° | 3,11° |
| Evac | 8,22° | 4,08° |
| Enforcer | 7,50° | 3,25° |
| Redneck | 8,22° | 3,52° |
| Vegas | 7,62° | 3,38° |
| Ignition | 6,28° | 2,80° |

Die Messung erfolgt nach der Modellaktualisierung. Eine frühere Messung vor diesem Schritt kombinierte die aktuelle Fahrzeugposition mit der vorherigen Radstellung. Die unabhängigen Strahlen von den Reifen zur Fahrbahn zeigen jetzt im Messabschnitt weniger als 0,02 mm rechnerisches Eintauchen. Der Test umfasst auch beide Hinterachsen von Smoke. Er misst die Unterseite der Radmodelle an den Achsen, nicht die gesamte Reifenfläche.

Die frühere Einzelmessung von 9,38° am Polizeiwagen stammt aus einem anderen Versuch. Für die Tabelle gilt die einheitliche Messreihe. Die Werte zeigen die Glättung gegenüber der Vorgängerversion. Für die sichtbare Federbewegung liegt kein entsprechender Windows-Messwert vor.

## Weitere Prüfungen

- Godot 4.8, headless mit `--fixed-fps 15` und `--script tests/<Name>.gd` im lokalen Klassikprojekt. `crests`, `camera` und `fleet` prüfen unter anderem die Kanada-Runde, die Stufen im Regenwald, die Dämpfung bei 30, 60 und 120 Hz sowie die Radpositionen.
- `approach` und `rival_jumps` vergleichen ausgewählte Anfahrten und Sprünge mit hinterlegten Windows-Messpunkten. Die 88 KI-Sprungversuche umfassen auch gespiegelte Strecken. `minimap` prüft die sieben Karten in beiden Richtungen.
- `nitro` prüft alle elf Wagen im Flug und fünf Gegner. Bei halber Ladung erscheinen 38 Sterne pro Spielerwagen, bei Smoke zusätzlich 38 Rauchpartikel. Enforcer zeigt alle acht Blaulichtphasen. Staub und Reifenspuren pausieren.
- `options` prüft die getrennt gespeicherten Musik- und Effektpegel. `music` mit `-- --mp3` prüft die sechs lokalen Titel. Musik startet auf Stufe 5 von 10.
- 89 Python-Tests mit `python3 -m unittest discover -s tests`. Spieldaten, Musik, lokale Projekte und Archive bleiben außerhalb von Git.
- Der Klassiktest `native` einschließlich Splitscreen bestand. Die Integritätsprüfung des lokalen ZIP-Archivs umfasste 938 Einträge.
