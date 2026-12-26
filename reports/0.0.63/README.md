# 0.0.63 · Zielkamera und Platzierungen

Im Einzelrennen und in der Meisterschaft bleibt die Kamera nach dem eigenen Zieleinlauf zunächst für 120 Schritte bei 36 Hz am eigenen Wagen. Danach fährt sie dem bestplatzierten Wagen voran, der noch unterwegs ist. Ein goldener Ring auf der Minimap markiert ihn. Auf der Strecke bleiben Hindernisse, Nitro und Bremsspuren aktiv. Nach der letzten Zieldurchfahrt wechselt der Blick nach oben. Wer als Letzter ankommt, sieht nach der eigenen Zielsequenz direkt diese Ansicht.

Die Tabelle nimmt nur gewertete Wagen auf. Jede neue Zeile wird von links nach rechts aufgedeckt. Bei fast gleichzeitigen Ankünften wartet die nächste Zeile auf die vorige. Die Meisterschaft vergibt die Punkte einmal pro Rennen nach der tatsächlichen Reihenfolge. Wer die Wartezeit mit **Enter** überspringt, übernimmt für noch offene Plätze die laufende Reihenfolge. Es werden keine Zielzeiten ergänzt. Im Einzelrennen bleiben **J** und **N** verfügbar.

## Abgleich mit der lokalen Windows-Fassung

Bei einer Einsteigerfahrt in Kanada kam der Bus nach 164,810 Sekunden auf Platz fünf ins Ziel. Die Kamera zeigte den roten Wagen von vorn. Die ersten fünf Zeiten erschienen noch während seiner Fahrt. Erst bei 175,862 Sekunden kam der sechste Wagen ins Ziel. Das Bild wechselte sofort zur Übersicht und die letzte Zeile lief ein.

Die Routine bei `0x438060` wählt anhand von Rang und Zielstatus den nächsten Fahrer. Die [Rennlogik](../../game/tracks/competition.gd) wartet bei Überholmanövern 21 Schritte, um schnelle Wechsel zu vermeiden. Sobald der gezeigte Fahrer im Ziel ist, wechselt die Ansicht sofort. Der genaue Umschaltzeitpunkt zwischen zwei noch fahrenden Gegnern ist angenähert.

Der [Importer](../../tools/import_overlay.py) liest für jede Strecke die erste der drei festen Ansichten ab `0x4984d0`. [Godot](../../game/tracks/classic_camera.gd) übernimmt Position, Blickwinkel und die leichte Höhenbewegung aus der Berechnung bei `0x4371ec`. In Kanada und Japan liegt die Ziellinie im Bild. Auf den übrigen fünf Strecken zeigt die erste Ansicht andere Teile der Strecke. Dort bleibt die erhöhte Kamera relativ zum Ziel ausgerichtet. Die Punkteübersicht der Meisterschaft ist eine eigene Darstellung.

## Prüfungen

- Der [Kameratest](../../game/tests/spectator.gd) prüft Frontansicht, Minimap, Zeitstopp, spätes Eintreffen, mehrere Ankünfte im selben Schritt, Überholen, Neustart und Punktevergabe.
- Bei einer gefahrenen Godot-Runde in Kanada mit Hindernissen erreichte der Bus das Ziel nach 60,73 Sekunden. Nach 64,33 Sekunden kam der letzte Gegner an. Ein weiterer Lauf mit vorgezogenem Spielerziel zeigte alle fünf selbstfahrenden Gegner und endete mit sechs gewerteten Wagen.
- Beim Vergleich mit den Windows-Aufnahmen stimmten alle 36.665 geprüften deckenden Bildpunkte der fünfzeiligen Tabelle und alle 42.621 der vollständigen Tabelle einer weiteren Fahrt überein. Dieser Vergleich umfasst weder Transparenzränder noch die 3D-Szene.
- 73 Python-Tests und 19 Godot-Prüfungen im neu erzeugten Projekt bestanden. Vier Prüfungen liefen zusätzlich mit Grafik und sechs im bearbeitbaren Projekt. Die geänderten Projektdateien und die Instrumentenressource stimmen in Testfassung, bearbeitbarer Fassung und ZIP überein.

Die Originaldateien und Vergleichsbilder bleiben lokal.
