# 0.0.43 · Fahrbahnebenen bei Sprüngen

An der Auffahrt in der Karibik können die Vorderräder bereits auf dem oberen Weg stehen, während die Hinterräder noch auf der Zufahrt rollen. Die Klassikfassung prüft die vier Ecken der Karosserie einzeln und merkt sich die Ebene beim Absprung. Eine tiefer liegende Straße unter dem Wagen wechselt die Ebene während des Flugs nicht automatisch.

## Aus den Streckendaten

Der [Importer](../../tools/import_levels.py) erhält die Reihenfolge der beiden Listen pro SRF-Zelle und verknüpft 78.792 Streifen aus sieben Strecken mit ihren PLC- und MSH-Flächen. Die lokalen Dateien mit der Endung `.vqh` werden im [Godot-Projekt](../../game/classic/README.md) zu Ressourcen unter `geometry`. Bei älteren Importen ohne Raster oder ausgeschaltetem `Use Surface Grid` bleiben die Kollisionsabfragen der Szene verfügbar.

Das [Raster](../../game/tracks/surface_grid.gd) folgt der Flächenauswahl der Windows-Fassung bei `0x412e70`. Die ganzzahlige Lage bestimmt die Kandidaten. Höher gelegene Flächen bekommen einen quadratischen Abstandswert. Für die Höhe auf dem gewählten Dreieck zählt danach der ungerundete Messpunkt. Auf gespiegelten Strecken wird die X-Koordinate vor dem Runden zurückgespiegelt.

Die [Flugrechnung](../../game/tracks/flight.gd) verwendet die geschwindigkeitsabhängige Ausdehnung des Wagens. Bei einer Kennung über 19 wiederholt sie die Abfrage mit halbem Abstand zur Mitte. Kennungen von 10 bis 19 markieren den oberen Weg. Bei 0 bis 9 wird er erst in Bodennähe verlassen. Fallen einzelne Messpunkte aus, wird die bisherige Höhenbewegung fortgeschrieben. An steilen Felswänden und beim Übergang zwischen Fels und Straße bleibt die Entscheidung über den Aufprall eine Näherung. Die normale Radaufhängung arbeitet weiter mit Godot.

## Vergleich mit der Windows-Fassung

Der [Rastertest](../../game/tests/surfaces.gd) prüft feste Messpunkte in beiden Richtungen, übereinanderliegende Flächen und die Auffahrt in der Karibik. Zusätzlich verglich ich lokal aufgezeichnete Fahrzustände aus dem hochgeladenen Spiel. Ein Treffer verlangt vier gleiche Kennungen für denselben Wagen.

| Strecke | Treffer | Verglichen |
|---|---:|---:|
| Kanada | 1.267 | 1.268 |
| USA | 1.226 | 1.226 |
| Karibik | 1.438 | 1.438 |
| Brasilien | 354 | 355 |
| Österreich | 488 | 489 |
| Island | 361 | 361 |
| Japan | 560 | 560 |
| Gesamt | 5.694 | 5.697 |

In sechs Messreihen wurde die Position vor der letzten Bewegung aus Geschwindigkeit, Neigung und Richtung ermittelt. Wiederholte Zustände innerhalb einer Datei und Rücksetzphasen wurden ausgespart. In der Karibik lief eine separate Messung mit sechs Wagen. Von 6.117 unterschiedlichen Zuständen wurden die 1.438 verglichen, deren mittlere Prüfhöhe und gespeicherte Bodenhöhe um höchstens 0,001 Originaleinheiten auseinanderlagen. Damit hängt diese Auswahl bereits von der Höhenrechnung ab. Die Ursache der drei abweichenden Kennungen bleibt offen.

## Fahrversuche

- [Anfahrten](../../game/tests/approach.gd) mit 25 Ausgangszuständen und 14 zusätzlichen Starts im Flug, jeweils normal und gespiegelt. Alle 78 Versuche erreichten das erwartete Ergebnis. Der Aufprallpunkt wich mit Anfahrt um bis zu 3,51 m und ab dem gemessenen Absprung um bis zu 1,22 m ab.
- [Streckenränder](../../game/tests/edges.gd) in Kanada mit dem School Bus. Die 413 Versuche an geschützten Kanten ergaben 396 Leitplankentreffer, zwölf fehlende Startpositionen und fünf verfehlte Kanten. Alle 14 Abstürze lagen an offenen Rändern. Fünf weitere Versuche dort blieben unentschieden. Eine ausschließliche Prüfung der Ecken ließ an schmalen Banden sieben zusätzliche Abstürze zu. Deshalb prüft das Spiel am Boden weiterhin die gesamte Kante.
- Alle 102 aufgezeichneten Leitplankentreffer und 88 KI-Sprünge bestanden die bisherigen Prüfungen. Die Tests für Kurven, Kuppen, Abzweigungen, Rennen, Hindernisse, Flug und Rückkehr liefen fehlerfrei.
- Die gerenderte Rückkehr in Kanada zeigte den Bus mit blauen Sternen und die Minikarte. Das editierbare Projekt, die eigenständige Fassung und das ZIP enthalten dieselben sieben Raster. Originaldateien und Messreihen bleiben lokal.
