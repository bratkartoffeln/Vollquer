# 0.0.76 · Felskontakt, Kreuzungsschanze und Modelle

## Welche Kanten fehlen?

Der Abgleich umfasst die in den sieben Originalrastern (SRF) referenzierten Dreiecke und die daraus erzeugten Godot-Kollisionskörper. Der [Ebenentest](../../game/tests/decks.gd) zählt die tatsächlich geladenen Flächen je Kennung, normal und gespiegelt. Die Spalten für Banden zählen Segmente. Als erhöht zählt ein Segment, wenn beide Enden auf der oberen Fahrbahn mit Kennung 10 bis 19 liegen.

| Kurs | Banden am Boden | Davon erhöht | Zusätzliche Fangkanten im Sprung | Dreiecke 80 und 90 | Fels 110 | Wasser 131 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Kanada | 409 | 37 | 0 | 2.484 | 309 | 26 |
| USA | 356 | 10 | 0 | 2.217 | 102 | 0 |
| Karibik | 473 | 35 | 3 | 3.539 | 25 | 102 |
| Brasilien | 457 | 32 | 0 | 2.862 | 402 | 34 |
| Österreich | 512 | 29 | 0 | 3.380 | 113 | 0 |
| Island | 378 | 24 | 0 | 2.437 | 322 | 0 |
| Japan | 547 | 24 | 0 | 2.448 | 43 | 14 |

Geprüft wurden auch die zwischen Straßenbelag und Begrenzung geteilten Kanten. Bei einer einzigen angrenzenden Fahrbahnfläche und mindestens 10 cm Länge in der Draufsicht fehlte keine weitere Kante, die den befahrbaren Weg frei lässt. Innenkanten, senkrechte Streifen und quer über die Fahrlinie laufende Kanten bleiben frei. Diese Prüfung erfasst keine Lücke, die bereits in der Originalgeometrie auf beiden Seiten fehlt.

In der Karibik liegen zwei äußere Kanten und ein kurzes Verbindungsstück zwischen den Landestellen in Abschnitt 231. An ihnen trifft Kennung 80 auf 131. Beide Enden liegen auf der oberen Fahrbahn. Da unter dem Sprung Wasser liegt, fand die bisherige Suche am Straßenrand diese Kanten nicht. Die [Flugrechnung](../../game/tracks/flight.gd) nutzt sie beim Steigen und Sinken für Spieler und Gegner. Auch über der markierten Landefläche bleibt die zugehörige Bande bei hohen Sprüngen aktiv. Der untere Weg löst diesen Kontakt nicht aus.

Der [Sprungtest](../../game/tests/jumps.gd) fährt mit Coop und 50 m/s Anfangstempo jeweils 20 und 24 Grad nach außen. Alle acht Anfahrten auf beiden Rampen einschließlich Spiegelrichtung enden nach Bandenkontakt auf der Fahrbahn. Die vier ungespiegelten Anfahrten gingen zuvor daneben. Ein zu kurzer Sprung führt weiter ins Wasser. Bei einem schrägen Anlauf wird ein Höhensprung über 35 Karteneinheiten in einem Messschritt nicht mehr als Steigung für den Absprung gewertet.

## Felsen und normale Leitplanken

Beim Durchqueren einer steilen Fläche 110 löst der Wagen jetzt den Absturz am Trefferpunkt aus. Das gilt auch bei einem Fall ohne markierte Schanze. Bei einer knappen Landung hat eine erreichbare obere Straße unter der Vorderachse weiterhin Vorrang. Gewöhnliche Begrenzungen 80 und 90 lenken den Wagen ab. Der Ebenentest prüft einen kurzen Fall gegen einen echten Felsen pro Kurs und Richtung sowie die Rückkehr nach den Sprüngen in Kanada. Der Test der Rückkehrsterne berücksichtigt die Dauer des Schutzes und die Lebenszeit des letzten Sterns.

Die Dreiecke stammen aus den Originaldaten. Die Entscheidung über einen sofortigen Absturz, die Höhenfenster und die Zuordnung der drei Kanten zur Flugphase sind Anpassungen in Godot. Die Windows-Routine bei `0x40f810` arbeitet mit horizontalen Schnittpunkten. Die genaue Auswahl der Kanten im Original ist noch nicht für jeden Sprung im laufenden Spiel bestätigt.

## Modellprüfung

Die Prüfung verglich die Dreieckskanten in 2.237 nichtleeren Abschnitten. Davon sind 1.542 Streckenabschnitte, 248 Kulissen, 188 Markierungen oder Animationsabschnitte, 204 bewegliche Objekte mit mehreren Dreiecken, elf Karosserien und 44 Radgruppen. Eine offene Kante allein beweist keinen Fehler. Schilder, Effektflächen und Radkästen können absichtlich offen sein. Die lokale Tabelle `build/Klassik-Godot-076-Bilder/Modellpruefung.csv` enthält die Befunde vor der Korrektur.

- Beim kanadischen Zug sind die 18 Schattenflächen bereits vorhanden. Die vier Hovercrafts besitzen jeweils einen offenen Rand aus acht Punkten. Der [Renderer](../../game/tracks/layers.gd) ergänzt daraus sechs Dreiecke je Boden und behandelt Schwarz auf der Schürze als deckend. Die 20 Effektflächen pro Modell und die Kontaktgeometrie bleiben erhalten. Die Unterseite ist eine geometrische Ergänzung.
- Banana fehlten zwei Dreiecke pro linkem Reifen. An beiden Vorderreifen von Monster schloss ein Streifen eine Karteneinheit oberhalb der Seitenwand ab. Der [Flottentest](../../game/tests/fleet.gd) prüft nun, dass jede Kante aller 44 Radgruppen genau zwei Dreiecke verbindet.
- Alle elf Wagen wurden von oben und unten gerendert. Die Karosserien bleiben unverändert. Bei den übrigen Streckenobjekten mit offenen Kanten steht eine Sichtprüfung jedes einzelnen Modells noch aus.

Die [Tonprüfung](../0.0.75/README.md) und die Minikarten bleiben enthalten. Die privaten Modelle, Aufnahmen und Testbilder liegen nur lokal.
