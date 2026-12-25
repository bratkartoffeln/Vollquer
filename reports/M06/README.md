# M06 · Freies Rennen in Funkenau

25.12.2026 · Vollquer 0.0.8 · Linux x86_64 · Godot 4.8-stable · Jolt mit 120 Hz · Intel Core i7-2600 · GTX 1050 Ti, NVIDIA 580.196.07, OpenGL-Kompatibilitätsmodus

[Auswahl](auswahl.png) · [Start](start.png) · [Extra-Reihe](reihe.png) · [Fahrt](fahrt.png) · [Ziel](ziel.png) · [Lauf mit Grafik](bilder.log)

## Die Demo starten

Im Projektordner öffnet `godot --path game -- --rennen` die Auswahl. Im entpackten Linux-Ordner genügt `./Vollquer`. Enter startet das freie Rennen. Shift gibt Schub, E löst ein Extra aus. [Bedienung und Paketbau](../../game/README.md)

Das lokal gebaute Archiv `build/Vollquer-0.0.8-linux-x86_64.tar.gz` enthält den Startbefehl als ausführbare Datei, das Spielpaket, die geprüfte Godot-Anwendung und die Lizenztexte. Die Anwendung lädt das Paket über `--main-pack`. Für den Start wird keine separate Godot-Installation benötigt. Das Archiv bleibt lokal. Die SHA-256-Prüfsumme dieses Builds ist `91f6ce2c04c209e64688b896553dbd15f750aa37db30e70a4a7effd8889065ea`.

## Drei Runden mit sieben Gegnern

Alle acht Wagen wurden automatisiert gesteuert. T01, Standardhilfen, Easy, Startwert 73. Im normalen Lauf fährt Sitz 0 den Kiesel, in Gegenrichtung den Wildling. Die Gegner verwenden alle drei Serienwagen. Die reduzierte Bildrate bündelt acht Physikticks je Bild. Die Aufnahmen zeigen das Spiel mit 1280 × 720 Pixeln.

| Lauf | Im Ziel | Zeit des Testfahrers | Platz | Extras genommen / eingesetzt | Service |
| --- | ---: | ---: | ---: | ---: | ---: |
| [Normal](neustart.log) | 8/8 | 2:19,392 | 4 | 4 / 3 | 2 |
| [Enter zum Neustart](neustart.log) | 8/8 | 2:19,414 | 4 | 4 / 3 | 2 |
| [Gegenrichtung](gegenrichtung.log) | 8/8 | 2:21,178 | 6 | 5 / 4 | 2 |

Vor jedem Start wurden volle Funktionsfähigkeit, leerer Slot, 50 Schub und leere Aufnahmelisten geprüft. Beim Neustart blieben Reihenangebot und Zielreihenfolge gleich. Die größte Abweichung der gemessenen Zielzeiten war 0,449 s. Aus dem entpackten Archiv wurden zusätzlich ein [Headless-Rennen](paket.log) und ein [grafischer Lauf](bilder.log) gefahren. Eine frühe Testserie wurde während des zweiten Rennens beendet. Das verlinkte Neustartprotokoll stammt aus einem vollständig wiederholten Durchgang.

## Aufprall und Barrieren

[Messwerte](aufprall.log) · Eigene ebene Prüffläche, Easy, feste Anfahrten ohne Zufall. Die Messung verwendet die Relativgeschwindigkeit am Kontaktpunkt aus dem Schritt vor der Jolt-Auflösung. Die normale Fahrbahn löst keinen Schaden aus. Pro Paar zählt das Maximum der Kontaktphase. 24 vollständige Ticks ohne Kontakt erlauben einen neuen Treffer.

| Frontal gegen die Wand, Kiesel | Antrieb | Fahrwerk | Bremsen | Speicher | Summe |
| --- | ---: | ---: | ---: | ---: | ---: |
| 20 km/h | 0,80 | 0,33 | 0,20 | 0 | 1,33 |
| 40 km/h | 7,91 | 3,30 | 1,98 | 0 | 13,18 |
| 60 km/h | 22,41 | 9,34 | 5,60 | 0 | 37,35 |

- Beim seitlichen Streifen über zwei Sekunden zählte ein Treffer. Der Wagen legte in Längsrichtung der Bande 42,07 m zurück.
- Der Kranich S startete bei 198 km/h im fünften Gang mit Schub. Bei 200 seitlich und längs versetzten Anfahrten auf die 20 cm starke Bande gab es 200 Treffer und keinen Durchbruch. Weitere 200 versetzte Segmente mit derselben Geschwindigkeit lösten die dünnen Tor- und Extra-Ebenen aus.
- In der fünf Meter breiten Engstelle blieben die acht Kiesel über 360 Ticks innerhalb der Begrenzung. Alle acht registrierten Schaden. Positionen und Geschwindigkeiten blieben endlich.

## Service, Schub und Extras

[Systemtests](systeme.log) · Die Kombination aus Lauf, Sitz, Runde und Reihe identifiziert jede Aufnahme. Der Service hat eine eigene Reihe. Bei der gemeinsamen Kante zweier Spuren entscheidet die kleinere Extra-ID. Ein voller Slot lässt die Reihe frei. Ein im aktuellen Tick aufgenommenes Extra kann frühestens im nächsten Tick eingesetzt werden. Gleichzeitiger Reset hat Vorrang. Schub und Einsatz sind zusammen möglich.

Geprüft wurden alle acht Extras, Front-, Seiten- und Hecktreffer, stärkster Kontakt, die Reparatur mehrerer Zonen in Tabellenreihenfolge, der Schutz vor Angriffen am Start sowie nach einem Treffer und beim Reset. Weitere Fälle waren Schilder, Zielwahl, verfehlte Angriffe, Vorlauf und Lebensdauer des Pads, die Ladepause, der kombinierte Tastendruck und 45 Ticks in der Luft ohne Schubverbrauch oder Reifenkräfte. Beim Dachtest wurde der Zähler direkt vor die Zwei-Sekunden-Grenze gesetzt. Slot und Schaden blieben erhalten.

Für die erste Demo gelten 10 m Abstand beim Ablegen einer Falle zu Startboxen, Toren und Service, 1,65 m Auslöseradius und unter 0,6 m/s als Stillstand auf dem Dach. Ein Club-Fahrer mit mehr als 15 Punkten an einem System wählt bei der nächsten Rundenplanung die Werkhalle. Die Ergebnisspalte Schaden zeigt die Summe der vier verbleibenden Werte.

## Befehle

```sh
python3 -m unittest discover -s tests -v
python3 tools/import_design.py --check
python3 tools/check_starters.py
python3 tools/check_field.py reports/M05/feld.log
godot --headless --path probe --script prueflauf.gd
godot --headless --path game --quit-after 120
godot --headless --path game --fixed-fps 60 --script tests/headless.gd
godot --headless --path game --fixed-fps 120 --script tests/compare.gd -- --quick
godot --headless --path game --fixed-fps 60 --script tests/course.gd
godot --headless --path game --fixed-fps 30 --script tests/handling.gd
godot --headless --path game --fixed-fps 30 --script tests/track.gd
godot --headless --path game --fixed-fps 30 --script tests/race.gd
godot --headless --path game --fixed-fps 30 --script tests/club.gd
godot --headless --path game --fixed-fps 15 --script tests/field.gd -- 19 2
godot --headless --path game --fixed-fps 30 --script tests/impact.gd
godot --headless --path game --fixed-fps 30 --script tests/equipment.gd
godot --headless --path game --fixed-fps 15 --script tests/demo.gd
godot --headless --path game --fixed-fps 15 --script tests/demo.gd -- --reverse --once
python3 tools/package_demo.py /tmp/vollquer-tools/Godot_v4.8-stable_linux.x86_64
mkdir -p /tmp/vq-m06-final /tmp/vq-m06-view
tar -xzf build/Vollquer-0.0.8-linux-x86_64.tar.gz -C /tmp/vq-m06-final
demo=/tmp/vq-m06-final/Vollquer-0.0.8-linux-x86_64/Vollquer
"$demo" --headless --quit-after 120
"$demo" --headless --fixed-fps 30 --script res://tests/club.gd
"$demo" --headless --fixed-fps 30 --script res://tests/equipment.gd
"$demo" --headless --fixed-fps 15 --script res://tests/demo.gd -- --once
"$demo" --minimized --disable-render-loop --disable-vsync --fixed-fps 15 --script res://tests/demo.gd -- /tmp/vq-m06-view --once
```

15 Python-Tests, der Datenabgleich, die lokale ENet-Probe mit 7.680 Bodentreffern, 218 Grundprüfungen, 20 Fahrzeugkurzläufe, Prüfgelände, Handling, Strecke und Solorennen bestanden. Der Menütest wurde für die zusätzliche Moduszeile angepasst und bestand danach. Für Club pur liefen zwei neue Rennen, eines je Richtung. Die 40 vorhandenen M05-Läufe wurden zusätzlich neu ausgewertet.

## Offene Nachweise

Es gibt noch kein Protokoll mit fünf neuen Fahrern. Für den Test fährt jede Person drei Runden ohne Erklärung. Je Person sind der selbstständig gefundene Service, der Einsatz eines Extras und die beschriebene Unterscheidung zwischen Kleinwagen und Buggy zu dokumentieren. Ziel sind mindestens vier Personen für Service und Extra sowie drei für die Unterscheidung. Die Schwierigkeit von Club, reale Gamepads, Windows und Leistung auf der Zielhardware bleiben ungeprüft.
