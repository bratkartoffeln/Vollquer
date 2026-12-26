# 0.0.61 · Rundenzeiten und Zieleinlauf

## Vergleich mit der Windows-Fassung

Drei Einzelrennen über je drei Runden in Kanada liefen mit der bereitgestellten deutschen Fassung in einer separaten Wine-Kopie. Ein Testfahrer lenkte per Tastatur. Die Messung erfasste Fahrzeugzustand, Zeiten und den Bildspeicher. Die Daten und Bilder bleiben lokal.

Im ersten Rennen ergaben sich diese Werte für den Schulbus. Die Anzeige schneidet die Tausendstel ab.

| Messwert | Sekunden | Anzeige |
| --- | ---: | --- |
| Erste Runde | 53,515 | 00:53:51 |
| Zweite Runde | 44,587 | 00:44:58 |
| Dritte Runde | 45,651 | 00:45:65 |
| Gesamt | 143,753 | 02:23:75 |

Die Windows-Routine ab `0x43f247` setzt die Gesamtzeit auf Zeile 40 und die Runden auf 98, 124 und 150. Die [Zeitanzeige](../../game/tracks/panel.gd) verwendet diese importierten Positionen. Nach dem Ziel bleiben alle Zeiten stehen. Bei mehr als drei Runden zeigt Godot die letzten drei Zeilen an. Diese Erweiterung und die beibehaltene Minimap sind eigene Entscheidungen.

Für den Vergleich erhielt Godot dieselben Zeiten und Platz sechs. Im 1280 × 720 großen Godot-Bild wurde je ein Farbwert pro ursprünglichem Bildpunkt abgetastet. Vor der Korrektur der ungeraden Zeichenbreiten stimmten 7.259 von 7.820 deckenden Pixeln der vier Zeitangaben mit der Aufnahme bei 800 × 600 überein. Nach der Korrektur stimmten alle 7.820. Hintergrund und durchscheinende Pixel waren vom Vergleich ausgenommen. Der Test vergleicht die Darstellung vorgegebener Zeiten. Er erlaubt keine Aussage über die gefahrenen Geschwindigkeiten.

## Zielgrafik

- Die [Importfunktion](../../tools/import_overlay.py) übernimmt drei Ausschnitte mit je 89 × 84 Pixeln aus `N_sysg_2.pic`. Die Erzeugung ab `0x41f0b4` und der Zugriff bei `0x44067a` verknüpfen die Kränze mit den Plätzen. Ältere Instrumentendaten bleiben lesbar.
- Ab `0x440529` prüft das Spiel die Platzierung. Im Einzelrennen und in der Meisterschaft erscheinen Kränze für die ersten drei Plätze. In der Verfolgung erhält nur der Sieger einen Kranz. Im Zeitrennen ohne Gegner entfällt er.
- Auf Platz vier in der Einsteigerklasse erreichte der Wachstumszähler nach rund 0,68 Sekunden den Wert 25. Der zweite Zähler blieb nach rund 3,33 Sekunden bei 120 stehen. Godot vergrößert den Kranz pro Schritt um vier Prozent und verwendet das lokale Geräusch `05_swosh.wav` aus der Gruppe Div.
- Die Windows-Fahrten endeten auf den Plätzen sechs, sechs und vier. Für die drei Podiumsplätze wurden die Platzierungen im [Godot-Test](../../game/tests/podium.gd) gesetzt. Alle 13.988 deckenden Pixel der drei Kränze entsprachen den aus Grafik und Kanada-Farbtabelle berechneten Werten. Ein direkter Bildvergleich für eine Podiumsplatzierung und die genaue Synchronisation des Tons stehen noch aus.

## Bedienung und Grenzen

Im Einzelrennen startet **J** nach dem Ziel dasselbe Rennen erneut. **N** oder **Enter** führt zur Auswahl. Die bisherige Bedienung der Meisterschaft bleibt erhalten. Das Duell hat eine eigene Anzeige. Die Windows-Fassung lässt die Wagen nach dem Ziel noch ausrollen und blendet die Ergebnisse zeilenweise ein. Godot hält die Wagen weiterhin an und verwendet die bisherige Ergebnistabelle.

## Prüfungen

71 Python-Tests, der lokale Neuimport mit sieben Strecken und elf Fahrzeugen sowie 17 Godot-Prüfungen für Zeitfelder, Platzierungen, Neustart, Verfolgung, Meisterschaft und Zeitrennen. Die gerenderten Instrumente wurden auf allen Strecken bei drei Füllständen geprüft. Die lokale ZIP-Datei und das bearbeitbare Projekt wurden mit der neuen Testfassung verglichen.
