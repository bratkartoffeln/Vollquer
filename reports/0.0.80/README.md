# 0.0.80 · Fahrzeugkanten, Wasserturm und Hovercrafts

## Was zählt im Original als Treffer?

Die deutsche Windows-Fassung übergibt bei `0x424829` bis `0x424852` eine einzige Fahrzeugposition an `0x4286a0`. Bei der Zugprüfung begrenzt `0x42885a` zunächst den Höhenabstand auf weniger als 190 Einheiten. Ab `0x4288b5` wird die Wagenmitte mit den auf die X/Z-Ebene projizierten Dreiecken verglichen. Die rollenden Steine auf Island haben bei `0x424795` einen eigenen Test mit 30 Einheiten je Achse.

Zwischen zwei Rennwagen zählen dagegen [die vier Kanten der jeweils um zehn Prozent vergrößerten Karosserie](../0.0.40/README.md). Die feste Vorprüfung von rund 7,83 m zwischen den Ursprüngen konnte bei zwei entgegengesetzt ausgerichteten Bussen einen Kontakt übersehen. Jetzt entscheiden die tatsächlichen Ausdehnungen und der bisherige Höhenabstand.

## Geändertes Fahrverhalten

Für Spieler und Gegner zählt bei Verkehrshindernissen jetzt der gedrehte Fahrzeugumriss einschließlich der Räder. Das umschließende Rechteck berücksichtigt den versetzten Ursprung jedes Modells. Der Test prüft die Projektion der einzelnen Hindernisdreiecke und lässt die gemalten Schatten aus. Beim Flugzeug zählen nur die fünf markierten Flächen. Am Traktor zählt das sichtbare Modell. Im Vergleichsmodus bleibt dessen in 0.0.79 ergänzte Kontaktplatte aktiv.

Auch Wirbelsturm, Vulkansteine und heiße Krater berücksichtigen die Kanten. Nach einer Landung hebt der Wirbelsturm denselben Wagen erst wieder an, wenn dieser die Fläche verlassen hat und wieder hineinfährt. Die Prüfung erfolgt pro Simulationsschritt. Die Fahrzeugkontur ist ein Rechteck, keine Prüfung einzelner Karosseriedreiecke.

Für den Vergleich lässt sich in `classic/rules.tres` die Option `Original Obstacle Centres` einschalten. Danach die Strecke neu laden.

### Aufzeichnung am Bahnübergang

Die [Kanada-Aufzeichnung](../0.0.52/README.md) umfasst 4.480 Zeitpunkte und 23.204 geprüfte Fahrzeugpositionen. Die Werte sind Schritte zu je 1/36 Sekunde. Für die Kantenprüfung wurde die Fahrtrichtung aus den Positionsänderungen geschätzt. Beim Driften kann die Ausrichtung abweichen.

| Wagen | Windows | Mittelpunkt in Godot | Kanten in Godot |
| --- | ---: | ---: | ---: |
| 1 | 365 | 365 | 363 |
| 3 | 384 | 383 | 379 |
| 4 | 354 | 353 | 351 |

Die Wagen 2, 5 und 6 blieben in allen drei Fällen unbeschädigt.

## Holzstreben und Heckgebläse

In Gold Rush wurde die Holztextur von Seite 8, Kachel (0, 2) als Lichtmaske behandelt. Jetzt schreiben 44 Dreiecke an vier Stellen die tatsächliche Holzfarbe und die Tiefe. Palettenindex 0 bleibt ausgespart. Die Änderung betrifft ausschließlich diese Kachel im statischen USA-Gelände. Der Wirbelsturm behält seine 124 Effektflächen.

Die vier Hovercrafts auf Snake Island haben in den Abschnitten 332 bis 335 jeweils zwei achteckige Flächen aus je acht Dreiecken und vier weitere Dreiecke für die Streben. Die 400 POS-Einträge je Boot verändern nur X und Z. Die beiden verwendeten Maskenkacheln auf Seite 2 bei (0, 2) und (3, 1) gehören nicht zur 16-teiligen Texturfolge des Abschnitts 315. Die vier mitbewegten Markierungen 407 gehören zum Bootsgeräusch. In diesen Daten gibt es keine separat rotierenden Flügel. Eine zusätzliche Animation im Programmcode ist damit nicht ausgeschlossen. Das Gebläse bleibt unverändert.

## Prüfungen

- 88 Python-Tests und die Godot-Prüfungen für den Projektstart, Verkehr, Streckengefahren, Fahrzeugkontakte, Stoßantwort, verschiebbare Steine und Grafikschichten.
- Elf Fahrzeugmodelle gegen zwölf Verkehrshindernisse, jeweils vier Seiten normal und gespiegelt. Alle 1.056 Fälle mit drei Zentimetern Abstand und drei Zentimetern Überdeckung bestanden.
- Für 93 aufgezeichnete Fahrzeugkontakte betrug die größte Abweichung 0,000004 m bei der Position, 0,000086 m/s bei der Geschwindigkeit und 0,000015 rad/s bei der Drehgeschwindigkeit.
- Bildvergleich des Wasserturms, Heckansicht der Hovercrafts und Prüfung des lokalen ZIP-Archivs. Die Bilder, Messreihen und Spieldaten bleiben lokal.
