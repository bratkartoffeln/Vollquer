# 0.0.94 · Projektion der Klassik-Kamera

Unter „Optionen“ → „Grafik“ bestimmt die Auflösung jetzt auch den Bildausschnitt. Die [Kamera](../../game/tracks/classic_camera.gd) behält die vertikale Projektion beim Wechsel zwischen Breitbild und geteiltem Bildschirm bei. Instrumente, Minimap, Fahrzeugbewegung und Kollisionsformen bleiben unverändert.

## Messung

Vier Zeitrennen in einer separaten Wine-Kopie des hochgeladenen Spiels lieferten die folgenden Werte. Der Schulbus stand am Start von Moosejaw Falls. Die Messungen bei ungefähr 80, 215, 320 und 405 Spieltakten ergaben innerhalb jeder Einstellung dieselben Werte. Bei 800 × 600 wurden die kleinste und größte Bildgröße geprüft.

| Modus | Brennweite X in Pixeln | Brennweite Y in Pixeln | Tiefenzuschlag in Karteneinheiten | Vertikaler Blickwinkel |
| --- | ---: | ---: | ---: | ---: |
| 320 × 200 | 200 | 164 | 25 | 62,75° |
| 640 × 480 | 425 | 425 | 10 | 58,91° |
| 800 × 600 | 550 | 550 | 10 | 57,22° |

Die Windows-Fassung setzt diese Werte bei `0x43dfac`, `0x43e0df` und `0x43e213`. Ab `0x437628` liest sie die Werte der aktiven Kamera. Bei `0x44a3eb` und `0x44a91f` erhöht sie die Tiefe vor der Division. Godot verschiebt dafür die Kamera entlang ihrer Blickachse zurück. Das entspricht der Berechnung für Punkte vor der ursprünglichen Kamera. Unmittelbar am Auge unterscheidet sich die Behandlung durch die Nahgrenze. In der niedrigsten Auflösung behält Godot quadratische Bildpunkte und den vertikalen Bildausschnitt bei. Im Breitbild ist seitlich mehr zu sehen.

Die fünf Einheiten zwischen Boden und Fahrzeugbezugspunkt gehen jetzt mit dem Höhenmaßstab der dargestellten Strecke ein. In Kanada ergab sich vor dem Tiefenzuschlag eine Kamerahöhe von 224,29 statt 221,62 Einheiten. Die Windows-Aufnahme ergab 224,24.

## Bildvergleich

Bei der stehenden Startansicht wurden Farbwerte an Stichproben im gemeinsamen Bildbereich verglichen. Die Messung suchte die kleinste mittlere absolute Farbdifferenz bei kleinen Verschiebungen und Skalierungen beider Achsen. HUD-Bereiche wurden weitgehend ausgelassen. Bei 320 × 200 ging der Unterschied zwischen horizontaler und vertikaler Brennweite in die Umrechnung ein.

| Auflösung | Gefundener Maßstab X / Y vorher | Nachher |
| --- | --- | --- |
| 320 × 200 | 1,131 / 1,121 | 0,996 / 1,000 |
| 640 × 480 | 1,023 / 1,023 | 0,995 / 1,003 |
| 800 × 600 | 0,986 / 0,986 | 0,998 / 1,001 |

Der Zielwert ist 1. Diese Stichproben beschreiben die Größe der Szene an dieser Stelle. Die Oberkante des Schulbusses liegt bei 800 × 600 im Godot-Bild noch rund 20 Pixel höher, bezogen auf 720 Pixel Bildhöhe. Die Windows-Laderoutine bei `0x41d27c` richtet die Karosserie an der Unterkante aus und bestimmt bei `0x41d393` die Radpositionen relativ zur Karosserie. Der bisherige Import verwendet den Mittelwert der vier Naben als Bezugspunkt. Die Folgen für alle elf Wagen sind noch zu prüfen.

Für den Zieleinlauf aus [0.0.93](../0.0.93/README.md) wurde die Kamera mit dem aufgezeichneten Spieltakt 5638,5 eingestellt. Der Vergleich mit ausgeblendetem Geisterbus zeigte bei der alten Projektion im ersten erzwungenen Bild 197 veränderte Pixel, in den vier weiteren Bildern jeweils 1.129. Mit der neuen Projektion waren es zuerst 210 und anschließend zweimal 1.194. Der erste Einzelbildabruf unterschätzt die Sichtbarkeit. Der Geistershader blieb unverändert. Die genaue Ursache des ersten Bildes ist offen.

## Prüfungen

Der [Kameratest](../../game/tests/camera.gd) prüft in jedem Modus zwei Entfernungen nach vorn und hinten. Er kontrolliert die drei Ergebnisansichten pro Kurs und die Sichtbarkeit des Zielpunkts auf der ersten Seite für alle sieben Kurse einschließlich ihrer Spiegelvarianten. Der [Optionentest](../../game/tests/options.gd) prüft die Kamerawahl nach dem Laden. Die Windows-Bildmessung bezieht sich auf Kanada. Auf den übrigen Strecken ist die exakte Übereinstimmung der Zielkamera offen.

32 verschiedene Godot-Testskripte und 88 Python-Tests bestanden. Sieben Grafiktests liefen mit Godot 4.8 und sechs Skripte zusätzlich im editierbaren Projekt. Beim ersten Durchlauf benötigte eine Testvariable eine explizite Typangabe. Der Kameratest bestand nach der Korrektur. Das Skript `native` wurde im editierbaren Projekt einmal mit Signal 15 beendet und bestand beim separaten Wiederholungslauf. Die fünf geänderten Projektdateien und alle 912 Archiveinträge wurden verglichen.

Die Vergleichsbilder liegen lokal in `build/Klassik-Godot-094-Pruefung/`. Das Git-Repository enthält weder Originaldaten noch Aufzeichnungen.
