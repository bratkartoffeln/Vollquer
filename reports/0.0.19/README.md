# 0.0.19 · Gewitter, Hindernisse und Fahrspuren

## Was aus der deutschen Windows-Fassung stammt

Die Untersuchung nutzt das bereitgestellte Archiv lokal. Git enthält den Konverter, die Spiellogik, Tests mit synthetischen Daten und diese Beschreibung. Die ausführbare Datei, Modelle, Texturen, Sounds und erzeugten Projekte bleiben lokal.

- In Kanada gehören die früher verwendeten Platzierungen 408 bis 413 zu Geräuschquellen. Die Wetterprüfung in `Blei_win.exe` bei 0x434520 grenzt das Gewitter auf Streckenindizes größer 45 und kleiner 120 ein. Ab 0x43507c wird der Zufallswert mit 200 skaliert und auf eine ganze Zahl gekürzt. Bei null wird der aktuelle oder einer der nächsten drei Abschnitte gewählt. Sein PLC-Ursprung wird um bis zu 100 Einheiten pro horizontaler Achse versetzt. Bei der vorhandenen Skalierung entspricht das 4,5 m.
- Der lokale Import liest das Modell des Blitzes aus dem Datenbereich der Windows-Datei. Von 22 Dreiecken sind 20 sichtbar und zwei als Kontaktflächen markiert. Der Blitz hat Typ 301 und bleibt sechs Schritte aktiv. Im konvertierten Projekt liegen die Abschnittsursprünge unter `Storm`, das Modell unter `geometry/bolt.res`. Die beiden Gewittergeräusche stammen aus den kanadischen PAT-Dateien.
- Die fünf isländischen Krater vom Typ 305 starten mit um je acht Schritte versetzten Zählern. Die Prüfung ab 0x42b936 ergibt 40 Ruheschritte und 15 Ausbruchsschritte. Die Kontaktprüfung verwendet pro horizontaler Achse 80 Einheiten Abstand vom Zentrum. Ein Treffer wird in der Windows-Fassung derselben Reaktion wie Typ 301 zugeordnet. In Godot löst beides einen Salto aus. Der amerikanische Wirbelsturm hat Typ 302 und eine eigene Reaktion.
- Die fünf goldenen Sternbilder stammen aus `GENERAL/DIVSPR.TEX`, Zeilen 84 bis 116. Der Import setzt sie in freien Platz der vorhandenen Anzeigetextur. Index null bleibt durchsichtig. Die untere Bildfolge aus `SMOKE.TEX` bildet die Rauchwolken am Krater.

## Umsetzung und Grenzen

Godot wertet die Wetterlogik mit 30 Schritten pro Sekunde aus. Der nächstgelegene Punkt der importierten Rennlinie bestimmt den Abschnitt. Ein Strahl prüft die tatsächliche Fahrbahnhöhe am Einschlagort. In einer Ansicht ist höchstens ein Blitz gleichzeitig aktiv. Beide Duellansichten verwenden dieselben Fahrerpositionen und denselben Zufallsstart. Die konkrete Zufallsfolge, Flugkurven, Trefferhöhen, Partikel und Gegnerreaktionen sind Annäherungen. Der Salto dauert 0,84 Sekunden. Ein Wirbelsturm dreht den Wagen zweimal und lässt ihn zurück auf die Straße. Die KI folgt weiterhin der Rennlinie, kann aber von Lawinen mitgerissen, von Felsen geplättet und von Blitzen oder Kratern hochgeschleudert werden.

Die Spielerautos zeichnen an den hinteren Radkontakten zwei dunkle Streifen. Bei der KI wird die Höhe unter der Hinterachse beim Bremsen abgetastet. Die Spuren verblassen nach fünf bis acht Sekunden. Pro Ansicht werden höchstens 480 Spurstücke und 160 Sterne gespeichert. Diese Werte und die Verteilung der Sterne sind in Godot gewählt. Die Effekte funktionieren unabhängig vom Turbogeräusch. Die Minikarte bleibt sichtbar.

## Prüfungen

- 37 Python-Tests einschließlich Dateigrenzen, Trennung von Blitzmodell und Trefferflächen sowie Zuschnitt der Sternbilder.
- Godot 4.8 mit 120 Hz im konvertierten Projekt. `hazards`, `contacts`, `competition`, `fleet`, `handling`, `crests` und `native` bestanden. Im Basisprojekt bestanden zusätzlich die Durchläufe von `tracks`, `mishaps`, `hazards`, `contacts` und `competition`.
- Der Gewittertest prüft die Bereichsgrenzen, einen zufälligen Einschlag auf der gespiegelten Strecke und einen gezielten Treffer mit anschließender Landung. Der Duelltest vergleicht Zeitpunkt und Position des Blitzes. Die Tests erzwingen einzelne Treffer, um die Wirkungen reproduzierbar zu prüfen.
- Der Bremstest erzeugte 82 Spurstücke mit Fuß- und Handbremse. Gerenderte Testfahrten mit OpenGL auf einer GTX 1050 Ti zeigten die Spuren, Turbosterne, Blitz, Lava und Minikarte. Die Tests messen keine Mindestbildrate.

```sh
python3 -m unittest discover -s tests
godot --headless --path build/Klassik-Godot --fixed-fps 15 --script tests/hazards.gd
godot --headless --path build/Klassik-Godot --fixed-fps 15 --script tests/contacts.gd
```
