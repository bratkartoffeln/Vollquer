# 0.0.122 · Automatische Ehrenrunde

Bei der Siegerehrung im Einzelspieler fährt der eigene Wagen mit dem normalen Spielerantrieb weiter. Die [Steuerung](../../game/tracks/drive.gd) ermittelt Gas, Bremse und Lenkrichtung mit der [Fahrerroutine](../../game/tracks/field.gd) aus Sichtweite, Fahrbahn, Kurven und Tempovorgaben. Sie aktualisiert die Drehzahl und lässt die Wertung stehen. Für ältere Importe ohne Fahrertabellen bleibt die einfache Linienfahrt erhalten.

## Vergleich mit der Windows-Fassung

Für den Versuch auf der Österreichstrecke wurde in einer isolierten lokalen Kopie der Meisterschaftsabschluss vorgegeben. Die beiden Messungen über 20 und 15 Sekunden zeigen die automatische Fahrt des Schulbusses in der Profiklasse. Es wurde keine vollständige Meisterschaft gefahren.

Bei `0x439ad5` wird die Automatik eingeschaltet. Ab `0x423482` schaltet der Wagen automatisch. `0x4234b7` ruft für den aktuellen Fahrer die Gegnersteuerung auf. Die übrigen Fahrzeuge behalten ihren letzten Befehl. Bei sechs Wagen erhält jeder Fahrer sechsmal pro Sekunde einen neuen Befehl. Die Initialisierung der Fahrerprofile beginnt bei `0x414d5c` mit dem zweiten Wagen. Das leere Profil des ersten Fahrers und der fahrzeugspezifische Lenkfaktor ab `0x41413f` erklären den Unterschied zu einem gegnerischen Schulbus.

Die zweite Messung enthält Nitroanforderungen, aber die Ladung blieb bei 100 Prozent und der Turbo inaktiv. Die Ehrenrunde startet daher keinen neuen Schub. Das gilt auch bei gedrückter Turbotaste.

## Genauigkeit

Beim isolierten Vergleich mit vorgegebenem Streckenabschnitt und ohne Ausweichmanöver stimmte der Gaswert bei 182 von 199 erfassten Befehlen überein, die Bremse bei 195. Der ganzzahlige Lenkbefehl stimmte 67-mal exakt. Bei 134 Befehlen betrug die Abweichung des ungerundeten Lenkwerts weniger als zwei Prozentpunkte. Fahrzeugposition und Befehle wurden während der laufenden Simulation gelesen. Die Messzeitpunkte sind nicht exakt an den Entscheidungstakt gekoppelt.

In einer separaten 20-Sekunden-Fahrt aus der ersten Messposition erreichte der Bus in Godot rund 51,5 m/s. Die Windows-Messung ergab 51,46 m/s. Der bisherige Sollwert auf Geraden lag bei 36 m/s. Der genaue Verlauf in engen Kurven und an Verzweigungen bleibt offen.

## Prüfungen

[Fahrbefehle](../../game/tests/rival_inputs.gd) prüft zwei aufgezeichnete Situationen und die fünf Schritte zwischen zwei Entscheidungen. [Rennen](../../game/tests/competition.gd) prüft fünf Sekunden Fahrt bei laufendem Motor, gedrückter Turbotaste und unveränderter Wertung.

Die [Geysirtests](../../game/tests/strikes.gd) und [Vulkansprünge](../../game/tests/jumps.gd) auf Island bestätigen die getrennten Wirkungen in beiden Fahrtrichtungen. Ein aktiver Geysir löst einen Salto aus. Wer beim Sprung über den Vulkan eine der beiden aufsteigenden Kugeln trifft, explodiert und wird zurückgesetzt. Ohne Treffer ist eine normale Landung möglich.

15 Godot-Testreihen und 89 Python-Tests bestanden. Alle 914 Einträge des lokalen Archivs wurden mit der Testfassung verglichen. Originaldaten, Messaufnahmen und Spielpakete bleiben lokal.
