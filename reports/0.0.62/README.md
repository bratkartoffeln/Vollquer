# 0.0.62 · Ausrollen und Streckenergebnisse

## Messfahrt

Im Einzelrennen auf der ersten Strecke fuhr der Schulbus mit der bereitgestellten deutschen Windows-Fassung über drei Runden auf Platz fünf. Die Auswertung verfolgte die Positionen, Zeitfelder und Zielzustände der sechs Fahrzeuge und die Anzeige bei 800 × 600 Pixeln. Wine lief mit einer separaten Kopie. Messungen und Originalgrafiken bleiben lokal.

| Platz | Fahrer | Sekunden im Zeitfeld | Anzeige |
| --- | --- | ---: | --- |
| 1 | Monster | 129,660 | 02:09:65 |
| 2 | Banana | 138,406 | 02:18:40 |
| 3 | Enforcer | 138,605 | 02:18:60 |
| 4 | Vegas | 139,813 | 02:19:81 |
| 5 | Spieler im Schulbus | 140,461 | 02:20:46 |
| 6 | Redneck | 143,169 | 02:23:16 |

Die Windows-Fassung zieht bei `0x440884` zuerst die ganzen Sekunden ab und schneidet erst nach der Multiplikation mit 100 die Nachkommastellen ab. Der erste Eintrag zeigt den Unterschied durch die binäre Darstellung der Zahl. Auch die laufenden Uhren verwenden jetzt diese Reihenfolge.

## Fahrt nach dem Ziel

Die Zeit des Spielers blieb bei 140,461 Sekunden stehen. Währenddessen erreichte Redneck 2,708 Sekunden später die Ziellinie. Die [Platzierung](../../game/tracks/field.gd) erfasst daher den Zielzeitpunkt für jeden Wagen einzeln. Wer noch unterwegs ist, hat bis zum Zielkontakt Striche im Zeitfeld. Die Rennzeit bleibt stehen, während sich das Feld weiterbewegt.

Beim Schulbus stieg das Tempo bis zum 16. Schritt des 36-Hz-Zählers noch leicht. Ab Schritt 17 fiel es ab. Nach rund 48 Schritten stand der Bus. Godot lässt den Wagen zunächst geradeaus weiterfahren und bremst ihn dann mit der vorhandenen Reifenphysik ab. Das verhindert auch ein versehentliches Einlegen des Rückwärtsgangs.

Die Windows-Fahrt ergab einen Weg von rund 45,50 Metern im Maßstab der Konvertierung. Bei einer eigenständig gefahrenen Godot-Zeitfahrtrunde waren es 43,77 Meter. Die Eingangsgeschwindigkeiten und das übrige Feld waren unterschiedlich. Ein direkter Vergleich der Bremskräfte bei identischen Bedingungen steht aus. Die Ausrollzeit für die Gegner ist vom beobachteten Bus abgeleitet.

## Ergebnistabelle

Der [Importer](../../tools/import_overlay.py) liest die Abzeichen und Platznummern aus `N_sysgfx.pic`, die Rahmen aus `menubkg.dat`, die beiden Schriften aus `red_lite.lft` und `small.LFT` sowie die Fahrerkürzel und deutschen Texte aus der lokalen Windows-Datei. Der Streckenimport behält die Farbnummern für die jeweilige PAN-Tabelle. Die [Anzeige](../../game/tracks/results.gd) baut die Zeilen von links nach rechts auf. Die Aufnahme entspricht ungefähr zehn Bildpunkten pro Schritt und einer neuen Zeile alle 33 Schritte.

Der [Anzeigetest](../../game/tests/results.gd) setzt die gemessenen Zielzeiten und die Reihenfolge der sechs Autos. Beim Vergleich der Godot-Aufnahme mit dem Windows-Bild stimmten alle 42.621 geprüften deckenden Pixel der Tabelle überein. Ausgenommen waren die durchscheinenden Ränder und die Szene hinter der Tabelle. Für die sieben Strecken wurden die Kameraansichten gerendert. Die erhöhte Kamera ist eine Annäherung. Die Minimap bleibt wie gewünscht sichtbar.

Die neue Tabelle gilt für das Einzelrennen. Meisterschaft, Verfolgung, Zeitrennen und Duell haben weiterhin ihre eigenen Ergebnisansichten. Eine originalgetreue Wiederholung im Hintergrund steht noch aus.

## Prüfungen und offener Punkt

72 Python-Tests und 18 Godot-Prüfungen im neu erzeugten Projekt bestanden. Das bearbeitbare Projekt und das ZIP wurden mit der Testfassung verglichen. Beim Beenden nach einem Fensterstart meldete Godot noch belegte Audioressourcen. Der Vergleich mit `--verbose` nach zehn Bildern zeigte für 0.0.61 und 0.0.62 jeweils zwei Motor- und zwei Reifensamples. Die Ursache ist noch offen.
