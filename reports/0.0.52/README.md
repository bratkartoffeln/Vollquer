# 0.0.52 · Zugkreuzung und Vulkane

## Testfahrt

In Kanada am Bahnübergang mit der Fahrzeugnase knapp an den Zug heranfahren. Für den Treffer zählt die Mitte des Wagens. Auf Cape Thor werfen die fünf Krater den Wagen nur während der heißen Phase hoch. Die letzten Rauchwolken steigen weiter auf, während der Wagen schon wieder gefahrlos über den Krater fahren kann.

## Vergleich mit der lokalen Windows-Fassung

Die Messungen stammen aus einer separaten Kopie der hochgeladenen Daten. In Kanada wurden 4.480 Zeitpunkte erfasst, auf Island 3.293 für die Startphase und weitere 3.814 für den Rauch. Die Adressen beziehen sich auf die deutsche Blei_win.exe.

Die Bewegungsroutine bei `0x4177f6` vergleicht den vorigen Stand mit der Rennuhr. Beim Wechsel auf Grün nach 200 Schritten setzt `0x420c70` über `0x41f850` die Uhr zurück. Die Bewegungsbahnen bleiben bei Schritt 199 stehen und laufen mit Schritt 200 der Rennzeit weiter. Der erste rollende Stein auf Island steht bei Grün auf Punkt 56 seiner 143 Punkte. Die Krater stehen gleichzeitig bei 35, 43, 51, 4 und 12. Ihr Takt läuft durch. Alle Werte beziehen sich auf 36 Schritte je Sekunde.

Für den Zug prüft `0x4288b5` die Wagenmitte in der horizontalen Projektion der markierten Flächen. Der Höhenabstand muss unter 190 Karteneinheiten liegen. Für die rollenden Steine auf Island gilt der eigene Test bei `0x424795` mit 30 Einheiten je Achse.

| Wagen in Speicherreihenfolge | Erster Treffer unter Windows | 0.0.51 | 0.0.52 |
| --- | ---: | ---: | ---: |
| 1 | 365 | 360 | 365 |
| 3 | 384 | 374 | 383 |
| 4 | 354 | 350 | 353 |

Die Wiedergabe prüfte 23.204 Fahrzeugpositionen bis zum ersten aufgezeichneten Treffer je Wagen oder bis zum Ende der Aufzeichnung. Wagen 2, 5 und 6 blieben in allen drei Fassungen verschont. Von 4.480 Zugpositionen lagen 4.475 bei vorgegebenem Bewegungsschritt innerhalb eines Millimeters, fünf um einen Schritt versetzt. Der Vergleich verwendet die aufgezeichneten Fahrzeugmitten und Bewegungsindizes. Er misst die Kontaktprüfung. Bei einer frei gefahrenen Runde können die Gegner den Übergang zu anderen Zeiten erreichen.

## Rauch und Treffer

Die Abfrage bei `0x42b955` lässt Phase 40 aus. Gefährlich sind 41 bis 54 von 55 Phasen. In den geraden Phasen von 42 bis 54 erzeugt `0x42b9c5` jeweils eine Wolke. Die Wolke steigt 20 Schritte lang mit zehn Höheneinheiten pro Schritt. Für alle 18.055 erfassten Zustände mit Lebensdauer 20 war der Bildzähler gleich Alter mal 399. Die oberen Bits ab Bit 10 wählen eines der acht Bilder der lokalen Rauchtextur. Die Wolken nutzen die ermittelten Wertebereiche für Versatz, Drift, Größe und Wachstum. Die Zufallsfolge, die Bildschirmgröße der Wolken und die glühenden Partikel bleiben Annäherungen.

## Prüfungen

- 63 Python-Tests und 24 Godot-Testskripte im Quellprojekt bestanden.
- `tests/traffic.gd` prüft Startampel, Pause, Neustart, Zugkontakte auf der normalen und gespiegelten Strecke, Steine, alle 55 Kraterphasen und die Rauchbilder.
- Sieben Strecken und elf Fahrzeuge neu konvertiert. Zehn Tests in der eigenständigen Fassung, vier im aktualisierten Arbeitsprojekt und der Grafiktest mit Zug, Lawine und Lava bestanden.
- ZIP auf Lesbarkeit geprüft und die acht aktualisierten Projektdateien mit Quellstand und beiden lokalen Projekten verglichen. Originaldateien, Messreihen und konvertierte Projekte bleiben lokal.
