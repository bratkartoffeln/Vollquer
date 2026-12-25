# M02 · Drei Wagen und Kamera · 0.0.3

Die drei Starter sind auf dem Prüfgelände fahrbar. Mit F1, F2 und F3 wechselst du zwischen dem gelben Kleinwagen, dem roten Coupé und dem grünen Buggy. Die [Bedienung](../../game/README.md) beschreibt die fünf Stationen, die [Fahrhilfen und Tastenbelegung](belegung.png) sowie die zuschaltbaren Radwerte.

## Messungen vom 25.12.2026

Linux x86_64, Intel Core i7-2600, Godot 4.8.stable.official.6b1d9928d, Jolt mit 120 Hz, Easy, Serienaufbau mit ABS, Traktionskontrolle und Gegenlenkhilfe. Die Katalogwerte bestimmen Masse, Antriebsart, Radstand und Leistung. Der [Controller](../../game/drive/kiesel.gd) enthält die ergänzten Startwerte. V01 hat Frontantrieb, V02 Heckantrieb, V03 verteilt 48 % des Moments nach vorn. Der Buggy hat 34 cm Federweg und einen Abschlag von 12 % am Antrieb als vorläufige Annahme für Allrad und grobe Reifen. Die Datenquellen in design/ blieben unverändert.

| Wagen | 0–100 Asphalt | Ziel | 0–100 Schotter | Bremsweg Asphalt | Bremsweg Schotter |
| --- | ---: | ---: | ---: | ---: | ---: |
| Kiesel 73 | 8,032 s | 8,3 s | 10,050 s | 55,558 m | 78,275 m |
| Kranich S | 7,107 s | 7,1 s | 9,983 s | 57,649 m | 78,828 m |
| Wildling | 7,866 s | 7,8 s | 7,800 s | 55,609 m | 78,100 m |

Die Mittelwerte stammen aus je zehn Durchgängen mit drei gleichzeitig fahrenden Autos und ohne Zufall. Die Asphaltzeiten liegen innerhalb ±10 % der Ziele. In allen zehn Durchgängen gewann der Wildling auf Schotter und jeder Wagen benötigte dort mehr Bremsweg. Die [Eingabespur](trace.json) wurde über die InputMap synthetisch aufgezeichnet. Je Segment enthält sie die Tickzahl und die Änderungen von Gas, Bremse, Lenkung und Handbremse. Jeder Sprint startet aus dem Stand mit Vollgas. Die getrennte Vollbremsung beginnt mit 100 km/h und passender Raddrehzahl und endet beim ersten Tick unter 0,5 km/h. Gemessen wird der Weg entlang der Geraden. Der Fahrer legt im Bremsversuch keinen Rückwärtsgang ein.

Bei der jeweils ersten Wiedergabe mit [30](fps30.log), [60](fps60.log) und [144](fps144.log) simulierten Bildern pro Sekunde betrug die Spanne für alle vier Messgrößen 0,000 %. Die Grenze liegt bei 2 %. In jeder Zeile stehen Durchgang, Belag, Einheit und die Werte für V01 bis V03. Die real erreichbare Renderleistung bleibt offen.

## Kurven, Rampe und Kamera

Der [automatisierte Fahrer](../../game/tests/course.gd) betätigt die Aktionen der Startszene. Alle drei Wagen passierten beide Schleifen der Acht. Der größte Abstand zum jeweiligen Referenzpunkt betrug 3,51 / 4,01 / 3,89 m bei 6,5 m halber Straßenbreite. Nach 104 / 105 / 104 Ticks ohne Bodenberührung landeten alle drei mit vier Kontakten. Es wurden keine Reifenkräfte an freien Rädern festgestellt. Der Wildling fuhr rückwärts 3,80 m bei gleichbleibendem Kamerawinkel. Beim Handbremsversuch mit anschließendem Dreher blieb die Kamera mit maximal 13,50°/s unter der Begrenzung auf 90°/s. [Fahrtprotokoll](course.log)

Die Aufnahmen entstanden während dieser Fahrt mit der GTX 1050 Ti, NVIDIA 580.196.07, OpenGL Compatibility, 1280 × 720. Der Blickwinkel beträgt 54° unter der Horizontalen bei 48° vertikalem Sichtfeld. Die Sichtweiten sind geometrisch aus Höhe und Bildwinkel berechnet und bezeichnen den Abstand vom Wagen bis zum oberen Bildrand auf ebener Fahrbahn in Blickrichtung.

| [Langsamer Bogen](langsam.png) | [Schneller Bogen](schnell.png) |
| --- | --- |
| ![36 km/h](langsam.png) | ![72 km/h](schnell.png) |
| 36,0 km/h, Kamera 27,1 m hoch, 31,4 m Sicht | 71,8 km/h, Kamera 30,2 m hoch, 34,9 m Sicht |

Vor der Abstimmung drehte der Hecktriebler auf Schotter weg. Die Traktionskontrolle begrenzt das Antriebsmoment jetzt anhand der letzten Radlast und der Haftung. Die erste Buggy-Abstimmung war zu schnell. Achsübersetzung und Verluste wurden angepasst. Die erste automatisierte Fahrt bremste für die engen Kurven zu spät und beendete die Rampenmessung noch in der Luft. Der Fahrer bremst jetzt vor diesen Kurven, und die Messzeit schließt die Landung ein. Die Grenzwerte blieben gleich.

## Befehle ab Projektwurzel

```sh
python3 -m unittest discover -s tests -v
godot --headless --path probe --script prueflauf.gd
godot --headless --path game --quit-after 120
godot --headless --path game --fixed-fps 60 --script tests/headless.gd
godot --headless --path game --fixed-fps 30 --script tests/compare.gd -- --quick
godot --headless --path game --fixed-fps 30 --script tests/starters.gd -- "$PWD/reports/M02/trace.json" --record --full > reports/M02/fps30.log
godot --headless --path game --fixed-fps 60 --script tests/starters.gd -- "$PWD/reports/M02/trace.json" > reports/M02/fps60.log
godot --headless --path game --fixed-fps 144 --script tests/starters.gd -- "$PWD/reports/M02/trace.json" > reports/M02/fps144.log
python3 tools/check_starters.py
godot --headless --path game --fixed-fps 60 --script tests/course.gd
godot --disable-render-loop --path game --fixed-fps 60 --script tests/course.gd -- "$PWD/reports/M02"
godot --headless --path game --export-pack Linux /tmp/vollquer-tools/vollquer-m02.pck
godot --headless --path /tmp/vollquer-isolated --main-pack /tmp/vollquer-tools/vollquer-m02.pck --fixed-fps 60 --script res://tests/headless.gd
```

Die Aufzeichnung erfolgte einmal vor der Messreihe. Zum Wiederholen mit der gespeicherten Spur kann `--record` entfallen. Die Grafikprüfung löst das Rendern gezielt für die Aufnahmen aus. Das Paket wurde aus einem separaten Verzeichnis gestartet. Alle 218 Regressionstests bestanden im Projekt und im Paket, ebenso die 11 Python-Tests, der M01-Kurzlauf mit 20 Kombinationen und die Referenzprobe mit lokalem ENet, 240 Ticks, acht Landungen und 7.680 Treffern. Der Parcourstest prüft zusätzlich Belegung, Speichern, einzelne Radwerte, Rückwärtsgang und Neutralstellung.

## Offene Nachweise

Die menschliche Unterscheidbarkeit am Fahrverhalten ist noch offen. Für den Fahrversuch dieselbe Strecke mit F1, F2 und F3 fahren und Unterschiede beim Einlenken, Beschleunigen und Fahren auf Schotter beschreiben. Physisches Gamepad, Windows und die Leistung auf der Zielhardware wurden nicht geprüft.
