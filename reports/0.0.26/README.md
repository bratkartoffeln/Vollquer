# 0.0.26 · Gegner auf Nebenwegen

## Vergleich in Moosejaw Falls

Für ein Einzelrennen in einer temporären Kopie der mitgelieferten Windows-Fassung lagen die Startmarkierungen in den PLC-Abschnitten 26 und 27. Vor der ersten Gabelung fuhren der Schulbus und die Gegner noch dicht beieinander. An der Bahnlinie nahm ein Teil des Feldes den linken Weg, während der Bus mit einem gelben Gegner rechts weiterfuhr. Die Platzierung wechselte auch während der Trennung. Die Startmarkierungen wurden danach wiederhergestellt.

In Godot wurde dieselbe Gabelung mit einem feststehenden Bus und fünf fahrenden Gegnern geprüft. Bei vorgegebener gemischter Wegwahl waren auf beiden Seiten des Grasteilers Gegner sichtbar. Die Minimap blieb eingeblendet. Das ist eine Sichtprüfung der Wegführung. Daraus lässt sich keine exakte Häufigkeit für die Wahl eines Weges ableiten.

## Daten aus der deutschen Windows-Fassung

- Die Zuordnung der sieben Strecken zu den Tabellenplätzen folgt der Initialisierung ab `0x414cf8`. Pro Strecke liest der [Importer](../../tools/local_game.py) vier Gruppen aus Abschnitt, Gewicht und Sperrkennzeichen ab `0x493770`. Das Kennzeichen verwendet bei `0x41354b` den direkten Streckenindex. Die Gewichte verwenden den umsortierten Index.
- Bei `0x4134f8` zählt der erste passende Abschnitt. Null wählt den Hauptweg und 100 den Nebenweg als Ziel. Dazwischen entscheidet der Vergleich von `Gewicht × (0,7 × Fahrerwert + 0,3) × Zufallszahl / 32768 × 0,01` mit 0,125. Der Fahrerwert stammt aus dem fünften Feld der elf 72-Byte-Datensätze ab `0x4938f8`. Godot zieht die Zahl einmal beim Eintritt in den Abschnitt. Es verwendet einen eigenen Zufallsgenerator.
- An einer gemeinsamen Einfahrt berücksichtigt die Windows-Routine ab `0x41345c` die seitliche Lage und die Orientierung der Abzweigung. [Field](../../game/tracks/field.gd) steuert den Wagen vor der Gabelung auf die gewählte Seite. Ein Anstoß kann ihn noch auf den anderen Weg bringen. Anfahrt über 32 Meter und seitlicher Zielabstand sind Näherungen. Auf einem bereits befahrenen Nebenweg gilt eine neue Entscheidung erst für folgende Gabelungen.
- Die acht Einträge pro Strecke ab `0x493818` enthalten insgesamt 27 aktive Vorgaben. Die Suche ab `0x413d73` löscht das unterste Bit des vorzeichenbehafteten Abschnitts. Negative Werte bezeichnen den Nebenweg. 500 fordert Beschleunigung vor einer Lücke. Bei normalen Tempovorgaben liefert die halbe Überschreitung in km/h einen Bremswert zwischen 0 und 50. Die Umsetzung in eine Geschwindigkeitsänderung und das Kurventempo sind noch angenähert.

## Wege und Platzierung

Die 166 Nebenwegpunkte liegen jeweils in der Mitte der beiden TRI-Torpunkte. Die [Rennlinie](../../game/tracks/racing_line.gd) verwendet die Länge jedes Weges für die Bewegung. Für die gemeinsame Platzierung überträgt sie den gefahrenen Anteil auf die Strecke zwischen Abzweigung und Einmündung der Hauptroute. Diese lineare Zuordnung ist eine Näherung. Sie gilt auch für den Spieler. Ein kürzerer Weg braucht bei gleichem Tempo weniger Zeit. Bei seitlichen Kontakten, Drehungen nach einem Treffer und der Berechnung von Hinweispfeilen bleibt die Wegwahl erhalten.

Die elf Rampen werden anhand der tatsächlichen Landepunkte zugeordnet. Damit nutzen Gegner auf Island beide kurzen Sprünge. Am ersten langen Abschnitt in Österreich bleibt der Wagen auf der Straße. Die Gegner folgen weiterhin einer vorgegebenen Linie mit seitlicher Bewegung und einer vereinfachten Flugkurve. Ihnen fehlen noch die vollständige Radphysik, die Startbeschleunigung und die genaue Turboentscheidung der Windows-Fassung.

## Lokal nachprüfen

Der vollständige Import mit `tools/local_game.py` schreibt zu jeder VQT-Datei eine VQI-Datei. Der Konverter `tools/godot_classic.py` speichert die Werte direkt in den sieben Streckenszenen. Ohne Zusatzdaten bleiben ältere Projekte auf der Hauptroute. Das lokale Projekt und die ZIP-Datei mit den Spielinhalten liegen außerhalb der Versionsverwaltung.

- 49 Python-Tests mit künstlichen Daten, darunter Dateigrenzen, Zuordnung der Tabellen und Reihenfolge der Wegpunkte.
- [Abzweigungstest](../../game/tests/forks.gd) in Godot 4.8 mit lokalem Import und im eigenständigen Projekt. Alle 15 Nebenwege in beiden Orientierungen in Ein-Meter-Schritten geprüft. Die 70 Gegnerfahrten über jeweils eine Runde erreichten das Ziel. Die Fahrzeugbewegungen liefen mit 30 Schritten je Sekunde ohne aktiven Spieler oder Hindernisse. Im normalen Rennen wählte in diesen Tests keiner der fünf Gegner den zweiten Nebenweg in Tokio. Die Geometrie wurde dort separat geprüft.
- Weitere Godot-Prüfungen für Strecken, Rennen, Fahrzeugkontakte, Kuppen, Sprünge, Ebenen, Rückkehr und Hindernisse. Im eigenständigen Projekt liefen zusätzlich Fahrzeug- und Projektprüfung. Ein paralleler Ebenentest meldete eine volle Jolt-Auftragswarteschlange. Der Test bestand und die Wiederholung im eigenständigen Projekt verlief ohne Warnung.
- Konvertierung aller sieben Strecken und elf Fahrzeuge, gerenderter Vergleich an der Gabelung und Integritätsprüfung des ZIP-Archivs.
