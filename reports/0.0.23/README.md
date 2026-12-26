# 0.0.23 · Sprünge auf Abzweigungen

Die neue Abschnittstabelle macht sechs weitere Fahrbahnlücken erkennbar. An allen sechs Stellen tragen die Absprungflächen wie bei den fünf bekannten Sprüngen Kennungen zwischen 10 und 19. Die beiden Wege auf Snake Island führen über das Wasser und kreuzen sich in der Luft. Der zugehörige Landepunkt ergibt sich aus der Reihenfolge des jeweiligen Wegs.

| Strecke | Absprung → Landung in der PLC-Datei | Lücke in Fahrtrichtung |
|---|---|---:|
| Snake Island | 103 → 104 | 23,8 m |
| Snake Island | 122 → 123 | 26,5 m |
| Yodel Peaks | 77 → 79 | 24,9 m |
| Yodel Peaks | 181 → 182 | 27,4 m |
| Cape Thor | 102 → 103 | 20,5 m |
| Cape Thor | 154 → 155 | 17,0 m |

Der [Importer](../../tools/import_levels.py) prüft den Abschnittstyp der Fahrbahn, den nächsten Abschnitt auf demselben Weg, den Abstand seiner Tore und den freien Bereich zwischen den Dreiecken in Fahrtrichtung. Bei einem Torabstand zwischen 25 und 80 Metern muss die Lücke mindestens zehn Meter lang sein. Die Erkennung erfolgt nur beim Konvertieren. Im eigenständigen Projekt lassen sich die Ziele unter Jumps bearbeiten. Die Dateien der anderen vier Kurse blieben beim Vergleich der VQT-Daten bytegleich.

Die Rampenpaare sind aus den gelieferten Daten abgeleitet. Die Schwellen für die Erkennung und die automatische Flugkurve sind Godot-Annahmen. Seitliche Abweichungen, die erforderliche Anfahrgeschwindigkeit und das Scheitern eines Sprungs wurden noch nicht mit den entsprechenden Fahrten in der Windows-Fassung abgeglichen.

## Prüfungen

- Der [Sprungtest](../../game/tests/jumps.gd) setzt das Auto acht Meter vor der Rampe mit 22 m/s auf die geladene Fahrbahn. Er prüft Absprung, Ziel, Landungszähler und Radkontakt nach 40 weiteren Physikschritten. Im Basisprojekt und im eigenständigen Godot-Projekt gelangen jeweils 242 von 242 Fahrten mit elf Wagen über elf Rampen in Normal- und Spiegelvariante. Zusätzlich wurden alle elf Sprünge mit dem Schulbus unter OpenGL gerendert. Die Minikarte blieb sichtbar.
- Die 3.372 Anfahrten der geänderten Strecken aus [0.0.22](../0.0.22/README.md) wurden mit Coop und Schulbus wiederholt. Bei 49 früheren Abstürzen begann jetzt ein Sprung. Dazu zählt die rechtwinklige Anfahrt bei 1.916 m auf Snake Island mit beiden Fahrzeugen. Die Kantenprobe endet beim Absprung. Die separate Sprungprobe prüft die Landung.
- Die Karte in `build/strecken/absturz23/index.html` verbindet diese Fahrten mit den unveränderten Messungen der übrigen vier Kurse. Über alle sieben Kurse ergeben sich damit 54 Kanten mit Absturz gegenüber 67 zuvor. Alle 239 erfassten Abstürze endeten mit erfolgreicher Rückkehr. Die Karte enthält lokale Spieldaten und wird nicht veröffentlicht.
- 47 Python-Tests sowie die Godot-Prüfungen für Strecken, Kuppen, Rückkehr, Rennen und Gefahren bestanden. Das eigenständige Projekt wurde konvertiert und auf Direkteinstieg und Duell geprüft. Das ZIP bestand den Archivtest.

```sh
python3 -m unittest discover -s tests
godot --headless --path game --fixed-fps 15 --script tests/tracks.gd
godot --headless --path build/Klassik-Godot --fixed-fps 15 --script tests/jumps.gd -- --full
python3 tools/check_edges.py --godot /pfad/zu/godot --baseline build/strecken/absturz --output build/strecken/absturz23
```

Der letzte Befehl wiederholt die gesamte Messreihe unter Verwendung der Vergleichswinkel von 0.0.20. Wenn diese Daten fehlen, die Option `--baseline` mit ihrem Pfad weglassen.
