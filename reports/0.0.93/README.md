# 0.0.93 · Zielwertung im Zeitrennen

Nach dem Ausrollen erscheint die [Streckentabelle](../../game/tracks/results.gd) mit der Minimap. Beim ersten Versuch oder mit ausgeschaltetem Geist erscheint nur die eigene Zeit. Sonst stehen beide Fahrerkürzel, das eigene Fahrzeugsymbol und das Geistersymbol neben den Gesamtzeiten. **J** wiederholt das Zeitrennen. **N** öffnet das Menü.

## Vergleich mit der deutschen Windows-Fassung

In einer getrennten Wine-Kopie lief die in [0.0.92](../0.0.92/README.md) aufgezeichnete Fahrt des Schulbusses in Kanada über drei Runden. Sie dauert 142,50 Sekunden und enthält 10.260 Schritte. Das installierte Spiel und sein Profil blieben unverändert.

- Bei stehendem Spieler stimmten an 5.029 von 5.052 abgelesenen Zeitpunkten die drei Koordinaten und drei Winkel unmittelbar mit dem jeweiligen GST-Eintrag überein. 22 Zustände passten zum zwei Schritte älteren Eintrag, einer zum drei Schritte älteren. Es gab keine weiteren Abweichungen in den Stichproben. Bei Schritt 10.260 und noch bei Schritt 10.406 stand der Geist an der Zielposition.
- Im zweiten Lauf erhielt der Geist das Kürzel VQT. Der mit Tasteneingaben gefahrene Schulbus PL1 erreichte das Ziel nach 142,223 Sekunden. Die Windows-Tabelle zeigte PL1 mit 02:22:22 vor VQT mit 02:22:50. Die Spieluhr und die Geisterwiedergabe liefen nach dem Ziel weiter. **J** startete erneut mit leerem Aufzeichnungszähler.
- Aus den importierten Bildausschnitten und der gemessenen Reihenfolge wurde die Tabelle für 800 × 600 zusammengesetzt. Alle 18.793 geprüften deckenden Pixel stimmten mit dem Windows-Bildpuffer überein. Die Prüfung umfasst Überschrift, Platzierungen, Symbole, Namen, Zeiten und Wiederholungsfrage. Sie umfasst weder die Transparenzen noch die 3D-Szene.
- Für den visuellen Vergleich in Godot wurden die gemessenen Zeiten und die Position des ausgerollten Busses vorgegeben. Die Minimap bleibt zusätzlich sichtbar. Die Kamerahöhe und die Sichtbarkeit des Geists weichen im Vergleichsbild ab. Bei einem zweiten Bild mit ausgeblendetem Geist änderten sich 197 Pixel an der Ziellinie.

## Wertung

Die [Rennlogik](../../game/tracks/competition.gd) übernimmt die bisherige Zeit vor dem Speichern der besseren Fahrt. Der Vergleich bei `0x439f10` setzt den Spieler nur bei einer schnelleren Fahrt nach oben. Der Geist erhält das zwölfte Symbol aus `N_sysgfx.pic` und sein eigenes Kürzel. Die zusätzliche Zeile verändert weder die Teilnehmerliste noch die Kollisionsberechnung. Die Routine bei `0x43c079` vergleicht die Zeit des Geists in ganzen Sekunden mit der laufenden Rennuhr. Ein deutlich späterer Zieleinlauf wurde in Godot getestet. Die genaue Verzögerung ist unter Wine noch zu prüfen.

Die [Wiedergabe](../../game/tracks/time_trial.gd) läuft nach der eigenen Zieldurchfahrt unabhängig von der Aufzeichnung weiter. Nach fünf Minuten endet die Anzeige entsprechend der Abfrage bei `0x417695`. Der gemeinsame Splitscreen behält seine eigene Wertung ohne Einzelspieler-Geist.

## Prüfungen

- Der [Zeitfahrtest](../../game/tests/time_trial.gd) fährt drei Runden und prüft zusätzlich einen schnelleren und einen langsameren Geist, Gleichstand, deaktivierte Wiedergabe, die bisherige Zeit bei einer Verbesserung, Neustart und Rückkehr ins Menü.
- 32 verschiedene Godot-Testskripte und 88 Python-Tests bestanden. Sechs Godot-Tests liefen zusätzlich im editierbaren Projekt. Die Grafikprüfungen umfassten Zeitrennen, Einzelrennen und Fahrzeugauswahl.
- Die vier Aufnahmen von Smoke stimmen mit 0.0.91 überein. Die beiden Rohre ragen über das Fahrerhaus. Ihre Höhe ist wie in [0.0.82](../0.0.82/README.md) geschätzt.
- Die sechs geänderten Projektdateien stimmen zwischen Quellcode, editierbarem Projekt und Versionsordner überein. Alle 912 Archiveinträge wurden geprüft. Originaldaten, GST und Vergleichsbilder in `build/Klassik-Godot-093-Pruefung/` bleiben lokal.
