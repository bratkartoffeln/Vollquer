# 0.0.240 · HD-Oberfläche

Unter **Optionen → Grafik-Optionen → Auflösung** im Eigenmodus 1280 × 720 oder höher einstellen. Bei der Monitoreinstellung müssen Breite und Höhe jeweils über 800 und 600 Pixeln liegen. Classic verwendet bei jeder Auflösung die bisherige Darstellung.

## Gestaltung und Anpassung

- `game/classic/lettering.gd` definiert die Buchstaben, Ziffern, Umlaute und Satzzeichen als Pfade. Gold, Bronze, Hellblau, Weiß und Grau kennzeichnen die Zustände der rot und blau eingefassten Schaltflächen. Die Breiten der lokalen Menüschrift bestimmen weiterhin die Platzierung. Bei freien Hinweisen mit unbekannten Sonderzeichen übernimmt die Systemschrift.
- `game/classic/menu_art.gd` zeichnet Titelschild, Fahrzeugwahl, elf Embleme und die Ampel. Die Balkenlängen stammen aus der lokalen Fahrzeugvorschau.
- `game/tracks/dashboard.gd` zeichnet Instrumente, Nitro, Gangwahl und die 16 Warn- und Richtungstafeln. Die Anzeige folgt den bestehenden Werten, Schaltwegen und Blinkphasen.
- Godot erzeugt die Grafik aus den Vektorformen mit achtfacher Abtastung und speichert sie während des Spiels im Arbeitsspeicher. Menü, Netzwerk, Rekorde, Pause, Ergebnisse und Siegerehrung nutzen dieselbe Schrift.

Pokale, Lorbeerkränze und Platzierungen werden ebenfalls neu gezeichnet. Videos, Streckenillustrationen der Minimap und einzelne kleine Sprites wie die Verfolger-Markierungen stammen weiterhin aus dem lokalen Import. Die Minimap behält ihre Positionsberechnung. Keine Originaldateien oder Aufnahmen im Repository.

## Prüfungen

Godot 4.8 unter Linux. Die Tests hd_pack, hd_textures, options, records, showroom, instruments, pursuit, results, championship, network, native, minimap und start_glow bestanden. Zwei lokale Netzwerkprozesse durchliefen Lobby, Fahrt und Ziel. OpenGL-Aufnahmen zeigen unter anderem Menü, Fahrzeugwahl, Pause, Instrumente, Warnungen und die Ergebnisanzeige für zwei Spieler. Der HD-Test prüft auch den Rückwechsel auf 800 × 600 und Classic bei 1920 × 1080. Windows wurde nicht getestet.
