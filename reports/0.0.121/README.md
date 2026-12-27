# 0.0.121 · Meisterschaft zu zweit

Wählt **Mehrspieler → Split-Screen → Meisterschaft**. Nach dem letzten erfolgreichen Rennen öffnet **Enter** auf der Gesamtwertung eine gemeinsame Abschlusstafel. Sie zeigt zuerst den Spieler mit mehr Punkten. Bei gleicher Punktzahl steht Spieler 1 oben. Für den Pokal zählt der Gesamtplatz unter allen sechs Fahrern. Ein weiteres **Enter** führt ins Hauptmenü. Am Controller übernimmt **A** dieselbe Funktion.

## Vergleich mit der Windows-Fassung

Die Windows-Fassung wählt bei `0x42135a` für zwei Fahrer die Seite 8. Die [Duellsteuerung](../../game/classic/duel.gd) übersprang diese Seite bisher. Die Automatik der Ehrenrunde und der Klassenaufstieg gehören zum [Einzelspieler](../0.0.66/README.md). In der laufenden Zweispieler-Testkopie blieben beide Automatikmarken aus.

Der Aufbau der [Abschlusstafel](../../game/tracks/results.gd) folgt `0x43b820`. Das Spiel sortiert die Fahrer bei `0x43ba01` und zeichnet die Pokale bei `0x43babc` und `0x43bd3c`. Godot verwendet die bereits importierten Pokale, Platznummern, roten Rahmen und Schriftzeichen. Die Minimap bleibt sichtbar.

In einer separaten Windows-Testkopie wurden die letzte Etappe, Zieleinfahrten und bisherigen Punkte der Profiklasse vorgegeben. Verglichen wurde die vollständige Tafel mit 320 × 480 Palettenindizes vor der Ausgabe auf den Bildschirm. Die 3D-Szene, die Minimap, der separate Eingabehinweis und die Skalierung gehören nicht zu diesem Vergleich.

| Spieler 1 | Spieler 2 | Pokale von oben nach unten | Abweichende Pixel |
| --- | --- | --- | ---: |
| 32 Punkte, Platz 4 | 39 Punkte, Platz 1 | Gold | 0 |
| 38 Punkte, Platz 2 | 37 Punkte, Platz 3 | Silber, Bronze | 0 |
| 40 Punkte, Platz 1 | 40 Punkte, Platz 2 | Gold, Silber | 0 |
| 13 Punkte, Platz 5 | 8 Punkte, Platz 6 | keine | 0 |

## Prüfungen

Der [Szenentest](../../game/tests/native.gd) führt mit vorgegebenen Zielüberfahrten durch das letzte Rennen der Profiklasse. Er prüft die Platznummern, den Goldpokal für Spieler 2, Platz vier ohne Pokal, den unveränderten Einzelspielerstand und die Rückkehr zum Menü. Ein separater Test löste die Zielüberfahrten für alle 25 Etappen der vier Klassen aus. Auch die Wiederholungsversuche und das Ausscheiden wurden geprüft.

Die Godot-Tafel wurde mit der Minimap gerendert. Die Vergleichsbilder, die Testkopie und alle Originaldaten bleiben lokal. Alle 914 Einträge des Archivs wurden mit dem Testprojekt verglichen.
