# 0.0.104 · Regenwaldschanze und Sicht auf den Wagen

## Brasilien, Lost Ruins

Zwei Zeitfahrten mit dem Coop in der Windows-Fassung dienen als Vergleich für die große Schanze vor dem Ziel. Die Geschwindigkeiten beziehen sich auf das Abheben. Sie sind Beispiele für zwei Anfahrten und keine allgemeine Mindestgeschwindigkeit.

| Messung | Windows | Godot mit Anfahrt |
| --- | ---: | ---: |
| Langer Sprung, Landung im Gefälle | 42,02 m/s | 42,03 m/s |
| Anstieg nach dem ersten Kontakt | 72,3 cm | 74,9 cm |
| Anstieg nach dem zweiten Kontakt | 25,6 cm | 23,0 cm |
| Kurzer Sprung, Unfall auf der unteren Straße | 32,87 m/s | 32,76 m/s |

In der Ebene weicht der erste Aufsetzpunkt beim langen Sprung um rund 65 cm ab, die Unfallstelle beim kurzen um rund 3 cm. Nach dem zweiten Kontakt zählt weiterhin nur eine Rampenlandung. Der Test in `tests/approach.gd` prüft jetzt auch die kleinere zweite Aufwärtsbewegung, jeweils mit Anfahrt und aus dem gemessenen Flugzustand, auf der normalen und der gespiegelten Strecke. Für diese Schanze war keine eigene Anpassung der Federung nötig.

## Motor und Nitro im Flug

Während normaler Sprünge laufen Motor, Gangwechsel, Lenkvorgabe sowie Verbrauch und Nachladen des Turbos weiter. Ohne Kollision bleiben die horizontale Fluggeschwindigkeit und die Drehgeschwindigkeit erhalten. Gegner verbrauchen einen bereits gezündeten Turbo weiter. Der Flug löst bei ihnen keine neue Zündung aus.

Beim Schulbus am kanadischen Wasserfall sinkt die Ladung im Test wie in der Windows-Aufzeichnung von 50 auf 0 Prozent und steigt bis zum Vergleichspunkt wieder auf 1,6 Prozent. Das horizontale Tempo bleibt bei 59,23 m/s. Bei sechs zusätzlichen Anfahrten lag die Abweichung am ersten Flugmesspunkt bei bis zu 0,83 m/s und fünf Prozentpunkten Ladung.

## Sicht und Gelände

In einer separaten Testkopie lief die unveränderte Windows-Programmdatei. Für einzelne Versuche wurden Startpunkte, Nebelquellen oder das Startbanner versetzt. Der Bus verschwindet hinter dichtem Nebel, kanadischen Holzbalken und der oberen Fahrbahn in Japan. Auch mehrere Sekunden unter der Brücke blieb die Fahrbahn geschlossen. Für diese Fälle war kein kreisförmiger Ausschnitt erkennbar. Andere Kameras oder Spielversionen können sich anders verhalten.

In Klassik ist die runde Sichtöffnung deshalb standardmäßig abgeschaltet. Für eine eigene Variante lässt sie sich über die boolesche Godot-Projekteinstellung `vollquer/classic/cutaway` für feste Flächen einschalten. Die Effektschicht bleibt davon unabhängig. Die drei eigenen Vollquer-Fahrzeuge behalten ihre bisherige Sichtöffnung im Gelände.

Am Wegweiser der Karibik weichen die Eckhöhen und die seitliche Ausrichtung der Pfosten leicht voneinander ab. Der Import ordnet die Dreiecke anhand gemeinsamer Diagonalen und der vier identischen Ecken der Vorder- und Rückseite zu. Bei schiefen Tafeln muss jede Seite eine eigene Texturkachel verwenden. Der Vergleich über sieben Strecken erkennt 124 statt 108 Tafeln und erhält die bisherigen Treffer. Auf gespiegelten Kursen bleibt die Beschriftung mitgespiegelt.

## Monstertruck

Die einheitliche Nabenhöhe ließ die Räder auf waagerechtem Boden vorne um 49,5 cm und hinten um 36 cm einsinken. Die Darstellung nutzt nun die Unterkante des jeweiligen Radmodells. Die Karosserie folgt dem Mittelwert von 42,75 cm. Das gilt auch für Gegner und Geistwagen. Federwege, Messpunkte und Kollisionsvolumen bleiben gleich.

## Prüfungen

- Godot 4.8 mit allen elf Fahrzeugen und allen sieben Strecken, normal und gespiegelt. Die vollständige Sprungserie und die Gegnerprüfungen bestanden. Bei 43 m/s waren 32 von 484 Versuchen in Österreich und Island zu kurz. Ein bestandener Test verlangt dort keinen erfolgreichen Sprung bei jedem Anfahrtswinkel und Gang.
- Grafiktest mit OpenGL über alle Strecken, einschließlich der Tafelseiten, der Wasseranimation und der Verdeckung von Effekten durch Wände. Sichtvergleich der Brücke mit und ohne Ausschnitt.
- 88 Python-Tests und Abgleich der beiden lokalen Projekte mit dem Archiv. Originaldaten, Messaufnahmen und Bilder bleiben lokal.
