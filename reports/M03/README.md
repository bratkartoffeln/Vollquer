# M03 · Kranbogen · 0.0.4

Am 25.12.2026 bestanden alle vier Streckenfahrten auf T01. [Rohdaten](track.log) · [Start unter dem Kran](start.png) · [K1 im Debugmodus](tor.png) · [Weiche](weiche.png) · [Werkhalle](service.png)

## Messbedingungen

Linux, Intel Core i7-2600, Godot 4.8.stable.official.6b1d9928d, Jolt mit 120 Hz, 30 simulierte Bilder/s. Die vier Aufnahmen stammen aus einem separaten Grafiklauf mit 1280 × 720, OpenGL Compatibility, GeForce GTX 1050 Ti und NVIDIA 580.196.07. Bei der Aufnahme pausiert der Testfahrer kurz die Eingabeaktualisierung, sodass sich Tickzahlen leicht unterscheiden können. Die Tabelle folgt dem Headless-Lauf.

Der [Testfahrer](../../game/tests/track.gd) steuert den Kiesel 73 mit Easy, Serienwerten und Standardhilfen über die Eingabeaktionen der Startszene. Er beginnt aus dem Stand auf Platz 1, folgt der vorgegebenen Mittellinie und regelt auf 54 km/h. Kein Zufall in der Steuerung. Saatwert 73 für die dekorativen Schotterkörner.

| Route | Länge in m | Ast in m | Tore in Reihenfolge | Radkontakte ab Startlinie min. | Schotterticks vorne links |
| --- | ---: | ---: | ---: | ---: | ---: |
| Werkhalle | 1.063,719 | 271,730 | 4 | 4 | 0 |
| Gießhof | 1.002,707 | 210,718 | 4 | 4 | 1.467 |
| Werkhalle in Gegenrichtung | 1.063,719 | 271,730 | 4 | 4 | 0 |
| Gießhof in Gegenrichtung | 1.002,707 | 210,718 | 4 | 4 | 1.433 |

In Gegenrichtung fährt der Wagen vorwärts von einem gespiegelten Startfeld aus. Die vier Tore drehen sich um und wechseln ihre Reihenfolge. Der größte Abstand zwischen Wagenposition und nächstem abgetastetem 3D-Punkt lag bei 1,543 m. Der Test prüft die Durchfahrt an den Torebenen. Die Rennwertung folgt in M04.

## Geometrie und Gegenproben

- Der [Streckenbau](../../game/drive/kranbogen.gd) verwendet dieselben 64 Intervalle je Segment wie die Längenberechnung. Die Endpunkte der Nebenlinie sind beim Abtasten doppelt gesetzt. Der Asphalt ist 13 m breit, der Schotter 10 m.
- Die Schotterkanten schneiden die innere Asphaltkante viermal. An den Schnittpunkten unterteilt der Generator die Asphaltdreiecke und übernimmt deren Eckpunkte und Höhen für den Gießhof. Auf den ersten und letzten 18 m der geschnittenen Außenkanten gleicht er den Höhenunterschied zum Entwurf weich aus. Die vorgegebenen Mittellinien bleiben unverändert.
- 2.240 Fahrbahndreiecke und 2.182 Randkanten. Jede innere Kante besitzt genau eine umgekehrte Partnerkante. Nur Außenkanten tragen Randstreifen und Banden. Die größte Steigung beträgt 7,74 %. Jolt-Strahlen trafen an jedem Mittellinienpunkt Boden und an den Dreiecksschwerpunkten keine zweite Fahrbahn. Alle acht Startplätze beider Richtungen wurden an je vier Ecken geprüft.
- Elf Negativfälle überprüfen unter anderem eine fehlende Rückkehr, überspringbare oder doppelte Tore, falsche Servicezuordnung, Breiten und überlappende Startplätze.
- Die ebene Naht am Start wurde 50-mal pro Richtung mit seitlichen Abständen von −4,5 bis +4,5 m überfahren. Nach 5 m Ausrollen aus 120,21 km/h lagen an der Naht 120,01 km/h an. Alle 100 Durchfahrten hatten vier Kontakte auf Asphalt im Prüfbereich von ±2 m. Dieser Test gilt für die ebene Startnaht. Die beiden Weichen wurden in den vier Streckenfahrten geprüft.
- Wagen- und Modellwechsel auf T01 sowie die Rückkehr zum Schotterprüfstand gelangen. Der isolierte Paketlauf lieferte dasselbe Streckenprotokoll wie das Quellprojekt.

## Reproduktion

Vom Repository-Hauptordner mit Godot 4.8-stable als `godot`. Hier lag die ausführbare Datei unter `/tmp/vollquer-tools/Godot_v4.8-stable_linux.x86_64`. XDG-Konfiguration, Daten und Cache lagen für die Tests unter `/tmp/vollquer-{config,data,cache}`.

```sh
python3 tools/import_design.py --check
python3 -m unittest discover -s tests -v
godot --headless --path probe --script prueflauf.gd
godot --headless --path game --quit-after 120
godot --headless --path game --quit-after 120 -- --kranbogen
godot --headless --path game --fixed-fps 60 --script tests/headless.gd
godot --headless --path game --fixed-fps 120 --script tests/compare.gd -- --quick
godot --headless --path game --fixed-fps 60 --script tests/course.gd
python3 tools/check_starters.py
godot --headless --path game --fixed-fps 30 --script tests/track.gd
godot --disable-render-loop --path game --fixed-fps 30 --script tests/track.gd -- "$PWD/reports/M03"
godot --headless --path game --export-pack Linux /tmp/vollquer-tools/vollquer-m03.pck
godot --headless --path /tmp/vollquer-isolated --main-pack /tmp/vollquer-tools/vollquer-m03.pck --fixed-fps 60 --script res://tests/headless.gd
godot --headless --path /tmp/vollquer-isolated --main-pack /tmp/vollquer-tools/vollquer-m03.pck --fixed-fps 30 --script res://tests/track.gd
```

Alle Befehle endeten mit Code 0. Beide Designdateien waren bytegleich. Elf Python-Tests, 218 Godot-Prüfungen, 20 Kurzläufe beider Fahrmodelle sowie Acht, Rampe, Drift und Rückwärtsfahrt bestanden. Die unabhängige Probe erreichte 240 Ticks, acht Landungen und 7.680 Bodentreffer mit lokalem ENet. Die M02-Auswertung las die vorhandenen Messreihen erneut.

**Grenzen.** Der menschliche Vergleich aus M02 steht aus. Die Fahrprüfung auf T01 belegt den Kiesel 73 allein. Brücken, Hochgeschwindigkeitsaufpralle mit Schub, volle Starterfelder, physisches Gamepad, Windows, Internet und Zielhardwareleistung wurden hier nicht geprüft. Die Werkhalle markiert den Servicepunkt. Reparaturen und Schub sind noch deaktiviert.
