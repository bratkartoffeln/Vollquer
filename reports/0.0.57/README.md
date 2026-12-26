# 0.0.57 · Instrumentenglas und Turboanzeige

## Durchsicht im Original

Die untersuchte deutsche Windows-Fassung kombiniert zwei Palettenindizes. Für die [Explosion und andere Partikel](../0.0.56/README.md) liest sie die SHD-Tabelle. Für die Instrumente lädt sie bei `0x418e80` eine eigene PAN-Tabelle. Im laufenden Spiel in Kanada stimmten die 65.536 Bytes mit der PAN-Datei der Strecke überein. Ab `0x446337` landet der Maskenwert im hohen Byte und der bisherige Bildpunkt im niedrigen Byte. Bei `0x446345` folgt der Tabellenzugriff.

```text
index = PAN[256 * maske + hintergrund]
farbe = COL[index]
```

Der [Shader](../../game/tracks/panel.gdshader) lässt ausgesparte Pixel frei. Die Masken 1 bis 5 verdunkeln das Bild, 6 bis 9 bilden die Lichtreflexe. Rahmen und Schrift haben feste Farben. Die [Importfunktion](../../tools/import_overlay.py) übernimmt 35 Bildausschnitte, die Positionen, die Masken der hochauflösenden Anzeige und die Farben aller sieben Strecken.

## Reihenfolge und Animation

- Bei 800 × 600 Pixeln füllt das Original die Spalten 762 bis 790 bis einschließlich Zeile 443 von unten. Die oberste Zeile ist der ganzzahlige Teil von 444 minus Ladestand. Die Routinen bei `0x43f7e3` und `0x43f84a` verwenden die PAN-Zeile 215. Sie ergibt auf allen Strecken den Index 216. Über diese Farbe wird das Glas gelegt.
- Bei voller Ladung leuchtet das Blitzsymbol sieben von 15 Schritten. Während des Schubs und unter 20 Prozent wechselt es bei jedem der 36 Schritte pro Sekunde. Dazwischen bleibt es aus. Der Schaltknauf bewegt sich über neun Bilder mit den Zielpositionen 0, 4 und 8. Die zugehörigen Routinen beginnen bei `0x43fa61` und `0x43f5b4`.
- Die [Anzeige](../../game/tracks/panel.gd) ordnet beide Seiten im Breitbild an den Außenkanten an. Die Minimap bleibt erhalten. In der Freifahrt rücken die Instrumente für die Tastenhinweise nach oben. Bei älteren lokalen Importen ohne PAN-Daten bleibt die bisherige Darstellung verfügbar.

## Prüfung und Grenzen

Von 419 ausgelesenen Bildern eines Turbovorgangs in Kanada zeigten 392 den vollständigen Rahmen der Anzeige. Bei 386 stimmte jeder geprüfte Füllpixel mit dem gleichzeitig gelesenen Fahrzeugwert überein. Die übrigen sechs zeigten jeweils in der obersten Zeile noch den vorigen Bildstand. Alle 162 betroffenen Pixel stimmten in der Folgeaufnahme wieder. Der Schaltknauf passte in 392 Fällen, das Blitzsymbol in 391.

Der [Godot-Test](../../game/tests/instruments.gd) vergleicht pro Strecke drei Bilder mit 0, 55 und 100 Prozent Ladung bei zwei Grautönen mit der lokalen PAN-Tabelle. Alle 104.895 geprüften Pixel stimmten überein. Im Rennen muss Godot die erste Hintergrundfarbe aus RGB in die Palette zurückübersetzen. Das kann bei wechselndem Licht und überlappenden Effekten Abweichungen verursachen. Die Messung belegt die Tabellenrechnung unter den Testbedingungen.

69 Python-Tests, neun Godot-Testreihen im neuen Projekt und sieben im bearbeitbaren Projekt bestanden. Zusätzlich wurden Instrumente, Motoren, Hindernisse und Nitro mit Grafik gerendert und das ZIP geprüft.

## Grafikatlas

```sh
python3 tools/graphic_atlas.py build/ignition/Original build/Grafikatlas-057
```

In der lokalen `index.html` führen „Explosion“ und „Instrumente“ zu den entsprechenden Grafiken. Bei H_pan1 verändert der Regler die gelbe Füllung unter dem Glas. Ein Klick öffnet die Detailansicht. Die Maus zeigt Maskenwert, Hintergrund, Zielindex und Farbe. Die Originaldaten und die erzeugten Dateien bleiben lokal.
