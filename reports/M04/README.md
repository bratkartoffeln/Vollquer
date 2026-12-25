# M04 · Erstes vollständiges Rennen · 0.0.6

25.12.2026 unter Linux mit Godot 4.8-stable, Jolt bei 120 Hz und Intel Core i7-2600. Der Testfahrer nutzt den Kiesel 73 mit Easy, Serienwerten und Standardhilfen. Solltempo 72 km/h, 12 m Vorausschau und Eingaben über die Aktionen der Startszene. Kein Zufall in der Fahrsteuerung. Die Physik stammt aus 0.0.5.

[Auswahl](auswahl.png) · [Startampel](ampel.png) · [Runde](fahrt.png) · [Ziel](ziel.png) · [Persönlicher Geist](geist.png)

## Fahrversuche

| Richtung | Modus | Weg | Gesamtzeit |
| --- | --- | --- | ---: |
| Normal | Zeitfahrt | Werkhalle | 0:55,714 |
| Normal | Einzelrennen | Gießhof | 0:53,189 |
| Gegenrichtung | Zeitfahrt | Werkhalle | 0:55,713 |
| Gegenrichtung | Einzelrennen | Gießhof | 0:53,172 |
| Normal | Zeitfahrt | Werkhalle, dann Gießhof | 1:45,761 |

Der Zeitfahrer startet an der Messlinie, das Einzelrennen auf dem ersten Startplatz. Die Zeiten sind deshalb nur zwischen Läufen mit gleicher Startart direkt vergleichbar. Die letzte Protokollzeile mit Index 1791 umfasst beide Äste nacheinander. Alle Fahrten erreichten das Ziel ohne Rücksetzung. Die Ausgaben des [Headless-Laufs](race.log) bei 30 und 60 simulierten Bildern/s und des isolierten Pakets stimmten überein. Für die [Grafikprüfung](graphics.log) wurden 1280 × 720, OpenGL Compatibility und eine GeForce GTX 1050 Ti mit NVIDIA 580.196.07 verwendet.

## Regeln und Gegenproben

- Der [Rennleiter](../../game/race/director.gd) ermittelt die Überquerung einer begrenzten Torebene durch die vordere Messmarke zwischen zwei Physikschritten. Rückwärtsquerungen, Treffer neben oder über einem Tor und die erste Startlinienquerung schenkten keine Runde. Zwei synthetische Tore wurden im selben Schritt in der Reihenfolge des Schnittzeitpunkts erfasst.
- Ein ausgelassenes Tor löste die Rücksetzung aus. Die bereits bestätigte Torfolge blieb erhalten. Der Korridortest nutzte 359 Schritte außerhalb und löste im 360. Schritt aus. Im Fahrversuch wurde die 180 Schritte lange Sperre bei laufender Uhr samt Freigabe und Ende des 240-Schritte-Kontaktschutzes geprüft. Ein belegter Anker ergab in der Regelprobe einen um 3 m versetzten Ersatzanker.
- Bei der ersten Umsetzung löste das Einfedern an der Messlinie fälschlich eine Rücksetzung aus. Der Rennleiter berücksichtigt jetzt die Startzone. Die Tests für den stehenden Start, das Losfahren und die manuelle Rücksetzung bestanden anschließend.
- Im synthetischen Fotofinish lagen zwei Zieleinläufe rund 0,00208 ms auseinander. Bei zeitgleichem Schnitt entschieden erst die letzte Torzeit und dann der Startplatz. Der Nachlauf endete nach 30 s. Die zwei verbliebenen Fahrer wurden nach Fortschritt als DNF eingeordnet. Die Zeitfahrt lief ohne Nachlauf weiter. Das Ergebnis wurde pro Lauf nur einmal erzeugt.
- Der [Geist](../../game/race/ghost.gd) speichert die Position und Orientierung mit 30 Proben pro Sekunde und einer interpolierten Zielpose. Die kürzere gültige Runde ersetzte die ältere. Geprüft wurden Laden, Wiedergabe, langsamere Zeit, ungültige Runde, fremde Dateiversion und Neustart ohne alte Ergebnisse. Tests verwenden ein eigenes Verzeichnis. Die Speicherung ist auf 15 Minuten pro Runde begrenzt.

## Reproduktion

Vom Repository-Hauptordner mit Godot 4.8-stable als `godot`. Auf dem Testrechner lag die Engine unter `/tmp/vollquer-tools/Godot_v4.8-stable_linux.x86_64`. XDG-Konfiguration, Daten und Cache lagen für die Tests unter `/tmp/vollquer-{config,data,cache}`.

```sh
python3 tools/import_design.py --check
python3 -m unittest discover -s tests -v
godot --headless --path probe --script prueflauf.gd
godot --headless --path game --quit-after 120
godot --headless --path game --quit-after 120 -- --rennen
godot --headless --path game --fixed-fps 60 --script tests/headless.gd
godot --headless --path game --fixed-fps 120 --script tests/compare.gd -- --quick
godot --headless --path game --fixed-fps 60 --script tests/course.gd
godot --headless --path game --fixed-fps 30 --script tests/track.gd
godot --headless --path game --fixed-fps 30 --script tests/handling.gd
godot --headless --path game --fixed-fps 30 --script tests/race.gd
godot --headless --path game --fixed-fps 60 --script tests/race.gd
godot --disable-render-loop --path game --fixed-fps 30 --script tests/race.gd -- "$PWD/reports/M04"
godot --headless --path game --export-pack Linux /tmp/vollquer-tools/vollquer-m04.pck
godot --headless --path /tmp/vollquer-isolated --main-pack /tmp/vollquer-tools/vollquer-m04.pck --fixed-fps 60 --script res://tests/headless.gd
godot --headless --path /tmp/vollquer-isolated --main-pack /tmp/vollquer-tools/vollquer-m04.pck --fixed-fps 30 --script res://tests/race.gd
```

Alle aufgeführten Prüfungen endeten mit Code 0. Die 11 Python-Tests, 218 Godot-Prüfungen, 20 Kurzläufe, die Fahrphysik- und Streckenprüfungen sowie die lokale ENet-Probe mit 7.680 Bodentreffern bestanden.

**Grenzen.** Rennen sind lokal und solo. Das Fotofinish und die Mehrfahrerregeln wurden mit künstlichen Messmarken geprüft. Sieben Gegner folgen in M05, Schub und Schaden in M06. Die 50 Energieeinheiten der Zeitfahrt sind bis dahin inaktiv. Eine menschliche Abnahme der drei Wagen, physische Gamepads, Windows und Netzpartien sind offen.
