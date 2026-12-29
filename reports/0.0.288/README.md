# Bratwurst Blitz · 0.0.288

## Abzweigungen und Burgberg

An beiden Enden der fünf Abkürzungen fehlten Teile der seitlichen Begrenzung. In 0.0.287 endeten 40 Banden frei neben den Ein- und Ausfahrten. Die Böden der geprüften Straßen waren durchgängig. Auf den letzten rund 3,4 m der ganz angehobenen Zugbrücke reichten die Seitenwände auf 70 cm über dem Deck zu kurz.

Die neue Strecke schneidet die Straßenränder am tatsächlichen Schnittpunkt. Bordstein, feste Wand und Classic-Reifenkontakt verwenden dieselben Endpunkte. An jeder der zehn Trennspitzen prüft der vorhandene Classic-Kollisionscode zusätzlich den Fahrzeugumriss. Das greift auch dann, wenn die Räder links und rechts der Spitze auf der Straße stehen. Nur an Absprung und Landung des Talsprungs bleiben vier offene Bandenenden. Die Brücke hat genügend Seitenhöhe für den maximalen Öffnungswinkel. Die Vegetation hält Abstand zu den Abkürzungen.

Der Test `germany_junctions.gd` prüft die Seriengeometrie normal und gespiegelt. Er fährt alle fünf Abkürzungen ab und untersucht den Burgberg von der Auffahrt über die Zugbrücke bis hinter die Torausfahrt. Insgesamt bestanden 50.080 Bodenproben, 18.530 Seitenanfahrten und 120 Frontalanfahrten mit Coop und Schulbus bei 54, 100,8 und 144 km/h. Im Test `germany_clearance.gd` blieben 16.640 Straßenproben bei 9.891 Vegetationsinstanzen frei. Die Prüfung der Banden aller acht Strecken bestand in beiden Varianten.

## Wie die Gegner fahren

Die sieben importierten Strecken liefern eine Folge von Fahrpunkten mit seitlichen Grenzen, Abzweigentscheidungen und wenigen Tempovorgaben. Der Fahrer prüft, wie weit er durch die folgenden Begrenzungen sehen kann. Daraus, aus Kurven, Belag und Steigung bestimmt er Gas und Lenkung. Die alte Ausweichlogik wählte zuerst den nächsten Wagen und prüfte danach, ob er vorausfuhr. In einem dichten Feld konnte so ein Verfolger den langsameren Vordermann aus der Entscheidung verdrängen.

Auf Bratwurst Blitz lagen 329 Tempovorgaben auf 87,9 % der Hauptroute. Überschritt ein Wagen den Zielwert, nahm er Gas weg und bremste. Jetzt verteilen sich 98 Einträge auf 26,0 % der Hauptroute. Vor Sprüngen richtet die KI sich zusätzlich zur Landung aus und nimmt oberhalb von 150 km/h Tempo heraus. Die Steuerung wertet die enger gesetzten Fahrpunkte im Sechserfeld zwölfmal pro Sekunde aus. Die sieben importierten Strecken behalten sechs Entscheidungen pro Sekunde und Fahrer.

Die deutschen Gegner berücksichtigen freie Breite, vorausfahrende und seitlich versetzte Wagen. Sie halten eine gewählte Überholspur, bis der andere Wagen acht Meter zurückliegt oder die Fahrbahn zu eng wird. Bei der Bäckerei, dem Kuhstall und der Holzrutsche kann sich die KI gezielt für die Abkürzung entscheiden. Die Wahrscheinlichkeit hängt vom Wagen ab. Die Geisterbahn und den Kerker plant die KI wegen der engen Zufahrten nicht gezielt ein.

## Vergleich über eine Runde

Fünf Computergegner der Profiklasse fuhren ohne Spieler und bewegliche Hindernisse. Die mittlere Geschwindigkeit ergibt sich aus der gemeinsamen Wertungsstrecke und der Summe der fünf Zielzeiten. Die Bremsquote misst den Anteil der Fahrproben mit Bremsbefehl. Die seitliche Spanne ist der mittlere Abstand zwischen den äußersten Fahrlinien an denselben Messpunkten der Hauptroute. Der Test zählt Positionswechsel nach Parallelfahrt auf derselben Straße und überspringt Rücksetzungen, Sprünge und stehende Wagen.

| Strecke | Tempo | Bremsquote | Seitliche Spanne | Überholungen | Rücksetzungen |
|---|---:|---:|---:|---:|---:|
| Deutschland 0.0.287 | 103,9 km/h | 52,0 % | 3,54 m | 2 | 2 |
| Deutschland 0.0.288 | 148,0 km/h | 20,5 % | 3,80 m | 11 | 0 |
| Deutschland gespiegelt 0.0.287 | 104,2 km/h | 51,4 % | 3,66 m | 2 | 3 |
| Deutschland gespiegelt 0.0.288 | 142,9 km/h | 19,2 % | 4,44 m | 6 | 1 |
| Kanada | 161,9 km/h | 6,4 % | 5,20 m | 8 | 0 |
| Österreich | 172,5 km/h | 4,7 % | 4,96 m | 1 | 0 |

Die Überholungen im Rennen können Berührungen enthalten. Beim deutschen Profi-Lauf blieb eines der elf Manöver auch im Umkreis von fünf Metern frei von gemeldeten Fahrzeug- oder Bandenkontakten. Gespiegelt sowie in den beiden Referenzläufen gelang das keinem Manöver. Das sind einzelne reproduzierbare Testläufe. Zeiten und Zweikämpfe variieren mit Startfeld, Abkürzungen und Hindernissen.

Im kontrollierten Autobahntest startet der schnellere Wagen mit 108 km/h 28 m hinter dem auf 61,2 km/h begrenzten Vordermann. In einem zweiten Versuch folgt sechs Meter dahinter ein weiterer Wagen. Alle zehn Versuche mit zwei oder drei Autos in den vier Spielklassen und der zusätzlichen gespiegelten Profi-Kontrolle endeten ohne Kontakt mit mindestens sechs Metern Vorsprung. In der alten Fassung gab es beim Dreierfeld in beiden Profi-Varianten je zwei Kontakte.

## Fahrtests und Spielmodi

Alle elf Fahrzeugmodelle absolvierten in beiden Varianten je eine durchgehende automatisierte Spielerrunde und einen KI-Lauf. Die Spielerfahrten nutzten dieselben Eingaben für die Zielgeschwindigkeit wie in 0.0.287. Die 176 einzelnen Sprungversuche und die Vergleichsfahrten durch beide Arme aller fünf Gabelungen bestanden ebenfalls. In zwei Dreirundenrennen mit aktiven Hindernissen erreichten jeweils alle fünf Computergegner das Ziel. Ihre Gesamtzeiten lagen bei 321,53 bis 359,24 Sekunden und gespiegelt bei 325,68 bis 359,75 Sekunden.

Die Modustests prüfen die Einzelspielermodi und die geteilte Ansicht mit verkürztem Start und Zieleinlauf. Für den LAN-Test wurde der zweite Prozess nach der Bereitschaftsmeldung des ersten gestartet. Die beiden lokalen Prozesse meldeten nach einer vollständigen Runde dieselbe Reihenfolge und dieselben Spielerzeiten von 103,15 und 113,09 Sekunden. Der Test umfasst keine Verbindung zwischen getrennten Rechnern.

Die 93 Python-Tests und die Godot-Prüfungen für KI-Eingaben, Bewegung, Takt, Sprünge, Rennwertung, Meisterschaft und Zeitfahren bestanden. Beim Beenden einzelner bestehender KI-Tests und der Meisterschaft meldet Godot weiterhin belegte Grafikressourcen. Die neuen Deutschlandtests endeten ohne diese Meldungen.

## Bildzeiten

Auf der GeForce GTX 1050 Ti im Eigenmodus bei 1280 × 720, ohne VSync und mit fünf Gegnern erreichte Deutschland in den ersten acht Sekunden nach dem Start 92,8 FPS. 95 % der Bilder dauerten höchstens 16,99 ms. Vier Bilder lagen über 33,3 ms, das längste bei 82,88 ms. Im selben Aufbau erreichte Kanada 95,9 FPS und Österreich 85,4 FPS. Eine frühere Messung für Deutschland bei parallelen Fahrtests ergab 84,6 FPS. Die Messungen betreffen den Rennstart und erlauben keine Aussage über die langsamste Stelle der gesamten Runde.

## Nachstellen

Nach einem [Classic-Import](../../game/classic/README.md) mit Godot 4.8 aus dem Projektordner starten. Die Bildprüfung benötigt eine Grafikausgabe. Türkis markiert die aktiven Banden, Magenta die zusätzlich geprüften Kanten der Trennspitzen.

```bash
gd="$HOME/.local/bin/godot4.8"
project=build/Klassik-Godot-288
export XDG_DATA_HOME="$(mktemp -d)"
for test in germany_junctions germany_clearance germany_attractions germany_modes rails competition rival_inputs rival_motion rival_clock rival_jumps; do
    "$gd" --headless --path "$project" --fixed-fps 120 --script "tests/$test.gd"
done
"$gd" --headless --path "$project" --fixed-fps 120 --script tests/germany_rivals.gd -- --classes --compare
"$gd" --headless --path "$project" --fixed-fps 120 --script tests/germany_driving.gd -- --field --full
"$gd" --headless --path "$project" --fixed-fps 120 --script tests/germany_driving.gd -- --lap --full
for track in 0 4 7; do
    "$gd" --path "$project" --resolution 1280x720 --disable-vsync --audio-driver Dummy --script tests/frame_times.gd -- "$track" tag 8 eigen
done
"$gd" --path "$project" --resolution 960x540 --fixed-fps 30 --audio-driver Dummy --script tests/germany_views.gd -- "$PWD/build/Klassik-Godot-288-Vergleich" eigen spiegel banden 1148 1266 1632 1824 2742 2960 3932 4026 4135 4172 4230 4480 5190 5406
```
