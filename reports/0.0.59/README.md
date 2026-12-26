# 0.0.59 · Rennstart und Streckenhinweise

Der Start beginnt mit einer Kreisblende. Die Zeitfelder zeigen bis Grün Striche und der gelbe Pfeil markiert den eigenen Wagen. Danach zeigt das HUD die hinterlegten Streckenhinweise. Die Karte aus der Streckenauswahl bleibt sichtbar.

## Was die Streckendateien vorgeben

Das oberste Byte des PLC-Abschnittsworts enthält den Hinweis. Die Windows-Fassung liest es bei `0x41b30c`. Der Import schreibt es im Format VQI4 in der Reihenfolge von Hauptstrecke und Nebenwegen. In Godot ist es als `sign_codes` in den sieben Streckenszenen editierbar. Der Wert null beendet die Anzeige. Werte ab eins wählen die jeweilige Kachel in `H_signs.pic`. Die Spiegelklasse vertauscht die Richtungen der Kachelpaare 0/1, 2/3, 4/5, 6/7 und 10/11. Alte Importe ohne diese Daten verwenden weiter die Kurvenschätzung.

| Strecke | Abschnitte | Mit Hinweis |
| --- | ---: | ---: |
| Kanada | 191 | 84 |
| USA | 170 | 92 |
| Karibik | 233 | 153 |
| Brasilien | 227 | 114 |
| Österreich | 253 | 103 |
| Island | 194 | 117 |
| Japan | 251 | 126 |
| Gesamt | 1.519 | 789 |

## Windows-Vergleich

- Die Abfrage bei `0x425097` vergleicht die beiden hinteren Messpunkte. Solange sie in verschiedenen Abschnitten liegen, bleibt der letzte bestätigte Abschnitt aktiv. Für die spätere Bodenprüfung kann die Aufstandsfläche kleiner werden. Die Hinweislogik verwendet die erste Abfrage.
- Bei `0x43fbc0` beginnt die Anzeige nach der Startfreigabe. Die ersten drei Schritte sind sichtbar. Danach wechseln vier ausgeblendete und vier sichtbare Schritte. Ab Schritt 24 bleibt die Anzeige an. Ein direkter Wechsel zwischen zwei Hinweisen setzt den Zähler nicht zurück.
- Die Richtungsprüfung bei `0x43eea3` zählt bei über 120 Grad Abweichung bis 120 hoch und sonst bis null herunter. Ab 26 und bei abnehmender Abschnittsnummer verdrängt die Falschfahrwarnung den Hinweis. Dabei ruht der Blinkzähler.
- Die Startmarkierung bei `0x437a02` prüft zwischen Schritt 60 und 130 das vierte Bit des Zählers. Der erste sichtbare Abschnitt reicht von 64 bis 71. Beide Zeitfelder benutzen das Strichzeichen aus der gelben Schrift.
- Eine Fahrt mit dem Polizeiwagen in Kanada lieferte 546 Stichproben einschließlich Wenden und Rückfahrt. Bei Abfrage am gespeicherten Fahrzeugmittelpunkt mit den jeweiligen hinteren Eckpunkten wechselte der Abschnitt neunmal um eine Probe zu früh. Mit der Position vor dem letzten Physikschritt, berechnet aus Position minus Schrittbewegung, stimmten 546 von 546 Abschnitten und Hinweiscodes. Die Messung verwendet die aufgezeichnete Position, Ausrichtung und Ausdehnung der Kontaktfläche. Sie prüft keine vollständige Fahrt mit identischen Eingaben.
- Beim gelben Rechtspfeil und der Falschfahrwarnung stimmten pro Symbol alle 2.960 untersuchten deckenden Bildpunkte mit dem Windows-Bild überein. Verglichen wurden die Pixelmitten nach Skalierung, ohne Hintergrund und transparente Ränder.
- Die Abstände der sechs Startplätze zum ersten Wagen weichen in Kanada um weniger als 0,03 Karteneinheiten ab. Die absolute Position hat noch einen gemeinsamen Versatz von rund 0,93 Einheiten. Die Blende ist an die Bildschirmdiagonale angepasst. Die Pfeilposition folgt der Godot-Kamera. Der Blinkrhythmus läuft in Godot mit festen 36 Schritten pro Sekunde.

## Prüfungen

70 Python-Tests. Der Godot-Test `tests/signs.gd` prüft alle Kurse in beiden Richtungsvarianten, die sechs Startplätze, beide Zeitfelder, den Startpfeil, sieben Messpunkte, Blinken sowie Beginn und Ende der Falschfahrwarnung. Weitere Fahrtests prüfen unter anderem Abzweigungen, Gegner, Sprünge, Kontakte, Instrumente, Effekte und Minikarten. Die Streckenszenen, Symbole, Fahrzeugdaten und die ZIP-Datei wurden lokal abgeglichen. Die Originaldaten, Mitschnitte und konvertierten Projekte bleiben außerhalb des Repositorys.
