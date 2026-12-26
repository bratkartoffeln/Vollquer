# 0.0.85 · Lichtschein in Tokyo Bullet

Die [bisher offenen 17 Markierungen](../0.0.77/README.md) vom Typ 354 gehören zu den Lichtern an der Japan-Strecke. Die Abschnitte 318 bis 333 und 449 der PLC-Datei setzen die Positionen. Zu jedem Eintrag gehören drei Dreiecke für den schmalen Mast.

## Nachweis in der Windows-Fassung

Die Ladefunktion zählt den Typ bei `0x41ba40`. Nach Abzug von 350 wählt der Zweig für den Wert 4 bei `0x41bfcd` das Modell an `0x4983e0`. Die Schritte bis `0x41c09e` platzieren den Effekt 80 Einheiten über der PLC-Höhe. Die Skalierung bei `0x43e6f3` bis `0x43e721` verwendet den Faktor 500 je Achse.

In einer separaten Kopie der hochgeladenen Daten wurden vier dieser Einträge zum Start versetzt. Die Windows-Aufnahme zeigt vier helle Kreise. Bei gleichen Positionen und geleerter erster Kachel von `GENERAL/LIGHT.TEX` verschwanden alle vier Lichtkreise. Die Masten und die übrigen Straßenlampen blieben sichtbar. Der Vergleich betrifft die 64 × 64 Pixel ab (0, 0). Die installierte Fassung und die Eingabedateien des Godot-Imports blieben unverändert.

## Umsetzung und Grenzen

- Der [Import](../../tools/import_levels.py) übernimmt alle Positionen einschließlich Höhenversatz. In der [Godot-Szene](../../game/classic/convert.gd) sind die Lichtpunkte unter `Flares` separat verschiebbar. Die Masten bleiben im Gelände.
- Der [Zeichenpfad](../../game/tracks/trails.gd) verwendet dieselbe Maske wie das erste Bild der blinkenden Hütchen. Die Lichter stehen dauerhaft an und nutzen die [SHD-Tabelle](../0.0.56/README.md) der Strecke.
- Die Spitzen der Masten ragen 30 bis 32 Einheiten über den Lichtmittelpunkt hinaus. Die [Tiefenprüfung](../../game/tracks/compositor.gd) berücksichtigt diesen Überstand. Die kleine Zugabe von fünf Zentimetern und die Sichtweite des Godot-Effektzeichners sind Näherungen. Die genaue Verdeckung in der Windows-Fassung wurde nicht für alle Blickwinkel vermessen.
- Für den Blick unter der Hochstraße und am kanadischen Bahnübergang ergänzen zwei weitere lokale Texturen die [Kulisse](../0.0.84/README.md). Die Kollisionsflächen bleiben unverändert.

## Prüfungen

Alle 17 Positionen der importierten Szene wurden mit der PLC-Datei verglichen. Der [Godot-Test](../../game/tests/mist.gd) prüft in beiden Streckenrichtungen die Anzahl und die beiden äußeren Einträge der Liste. Für alle 17 Lichter vergleicht er in der normalen Richtung die Bildmitte bei ein- und ausgeschaltetem Licht. In zwei weiteren Ansichten verdecken Hochstraße und Gebäude den Lichtkern. Alle 19 Bildvergleiche bestanden.

Die 88 Python-Tests und die Godot-Prüfungen `mist`, `layers`, `native`, `jumps`, `hazards`, `nitro` und `showroom` bestanden. Die Rohfassung und das editierbare Projekt wurden zusätzlich mit `mist` geprüft. Alle 906 Einträge im lokalen ZIP stimmen mit dem Versionsordner überein. Bilder und Originaldaten bleiben lokal.
