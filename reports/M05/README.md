# M05 · Sieben Gegner auf dem Kranbogen

Vollquer 0.0.7 · 25.12.2026 · Godot 4.8-stable · Jolt mit 120 Hz · Linux

[Auswahl](auswahl.png) · [Startfeld](start.png) · [Fahrt](feld.png) · [Ergebnis](ziel.png) · [Einzelwerte als CSV](feld.csv) · [Messprotokoll](feld.log)

## Abnahme auf T01

Pro Richtung treten sieben Club-Fahrer in 20 Dreirundenrennen an. Der automatisierte Kiesel auf Sitz 0 fährt mit und steht im Protokoll. Für die Quote zählen die Sitze 1 bis 7. Alle Wagen nutzen Easy. Die Uhr läuft ab Grün. Die Frist endet 30 Sekunden nach der ersten Zielquerung zum Abschluss der dritten Runde.

**Alle 280 Gegner erreichten das Ziel innerhalb der Nachlaufzeit.** Die geforderten 95 Prozent wurden in beiden Richtungen erreicht.

| Richtung | Ziel | Mittlere Zeit | Mittleres Tempo | Überholungen | Werkhalle / Gießhof |
| --- | ---: | ---: | ---: | ---: | ---: |
| Normal | 140/140 | 140,187 s | 79,88 km/h | 413 | 203 / 217 |
| Gegenrichtung | 140/140 | 139,104 s | 80,05 km/h | 385 | 198 / 222 |

## Engstellen und Rücksetzungen

In der Vorprüfung verlor ein Kranich S an der Weiche bei Knoten 9 in beiden Richtungen den Anschluss. In der Gegenrichtung geriet er an die Spitze der Trennbande. Auf der Hinfahrt drehte er sich nach der Zusammenführung. Die Fahrer ordnen sich jetzt vor der Weiche auf der Seite ihres Asts ein. Sie reduzieren das Tempo und verzichten dort auf neue Spurwechsel. Bei hoher Gierrate nimmt der Hecktriebler Gas zurück. Acht anschließende Proberennen blieben ohne Stau und Reset. Sie zählen separat von der Wertungsserie.

Ein Stau ist hier ein Fahrer, der zwei Sekunden lang keinen messbaren Fortschritt macht. Das kann auch einen einzelnen Dreher erfassen. Dann versucht der Fahrer zu rangieren. Erst nach fünf Sekunden fordert er über die reguläre Eingabe eine Rücksetzung an. Der Rennleiter prüft den letzten bestätigten Anker und dessen Ausweichplätze. Für alle gelten 1,5 s Sperre und insgesamt 2 s Kollisionsschutz.

| Knoten | Richtung | Staus | Rücksetzungen | Beobachtung |
| --- | --- | ---: | ---: | --- |
| 5 | Normal | 1 | 0 | Startwert 6, Kai, Ziel in 142,862 s |
| 9 | Gegenrichtung | 1 | 0 | Startwert 19, Enno, Ziel in 145,968 s |
| Alle übrigen | Beide | 0 | 0 | Keine Ereignisse |

Beide Fahrer kamen aus eigener Kraft weiter. Kein Knoten fiel zweimal auf.

## Wie die Gegner fahren

- Beide Wege werden in Fahrtrichtung ungefähr alle zwei Meter abgetastet. Aus Krümmung und Belag entsteht ein Geschwindigkeitsprofil. Zwei rückwärts gerechnete Durchgänge berücksichtigen die Bremswege auch über die Ziellinie.
- Der Startwert bestimmt die Reaktionszeit um 0,24 s, das Zieltempo von 90 bis 95 Prozent des Profils und die Route je Runde. Der Vorausblick beträgt 10 m plus 0,45 m je m/s. Alle 0,1 s prüfen die Fahrer drei Linien mit 1,2 s Vorschau und halten einen Wechsel mindestens 0,5 s. Das gewählte Auto behält seine Seriendaten.
- Im CSV stehen die Zeiten auf der gewählten linken, mittleren und rechten Linie in Physikticks. Das mittlere Tempo bezieht sich auf die regulären Fahrticks ohne Rangiermanöver. Eine Überholung zählt, wenn ein Fahrer auf der normierten Sektorskala von mehr als 0,02 Rückstand auf mehr als 0,02 Vorsprung wechselt. Das schließt Positionswechsel über unterschiedliche Wege ein. W steht für Werkhalle und G für Gießhof. Leere Knotenfelder bedeuten kein Ereignis.
- Die Platzierung wird zwischen den Toren zehnmal je Sekunde aktualisiert. Der Rennleiter wertet Torüberquerungen weiterhin in jedem Physiktick aus. Im Ziel werden die Wagen aus der Kollision genommen.

## Wiederholen

Aus dem Projektordner. Die beiden Zahlen hinter `--` geben die erste Laufnummer und die Anzahl an. Die Nummern 0 bis 19 gelten für die Normalrichtung, 20 bis 39 für die Gegenrichtung. Beide verwenden die Startwerte 1 bis 20. Kleinere Abschnitte lassen sich in separaten Dateien protokollieren.

```sh
godot --headless --path game --fixed-fps 30 --script tests/club.gd
godot --headless --path game --fixed-fps 15 --script tests/field.gd -- 0 20 > /tmp/normal.log 2>&1
godot --headless --path game --fixed-fps 15 --script tests/field.gd -- 20 20 > /tmp/gegen.log 2>&1
python3 tools/check_field.py /tmp/normal.log /tmp/gegen.log --csv /tmp/feld.csv
python3 tools/check_field.py reports/M05/feld.log
```

Die Serie lief in mehreren Prozessen. Nach abgebrochenen Prozessen wurden nur vollständige Ergebniszeilen übernommen und die offenen Läufe mit ihren ursprünglichen Startwerten wiederholt. Die Auswertung weist doppelte oder fehlende Läufe, fehlerhafte Felder und überschrittene Nachlaufzeiten zurück. Lauf 16 wurde aus dem isolierten Linux-Paket gefahren. Die reduzierte Bildrate bündelt acht Physikticks pro Bild. Im Headless-Betrieb entfallen die sichtbaren Karosserien der Gegner.

## Weitere Prüfungen

```sh
python3 -m unittest discover -s tests -v
python3 tools/import_design.py --check
python3 tools/check_starters.py
godot --headless --path probe --script prueflauf.gd
godot --headless --path game --quit-after 120
godot --headless --path game --quit-after 120 -- --rennen
godot --headless --path game --fixed-fps 60 --script tests/headless.gd
godot --headless --path game --fixed-fps 60 --script tests/headless.gd -- --car V99
godot --headless --path game --fixed-fps 120 --script tests/compare.gd -- --quick
godot --headless --path game --fixed-fps 60 --script tests/course.gd
godot --headless --path game --fixed-fps 30 --script tests/handling.gd
godot --headless --path game --fixed-fps 30 --script tests/track.gd
godot --headless --path game --fixed-fps 30 --script tests/race.gd
godot --path game --disable-render-loop --fixed-fps 15 --script tests/field.gd -- 0 1 "$PWD/reports/M05"
godot --headless --path game --export-pack Linux /tmp/vollquer-tools/vollquer-m05.pck
godot --headless --path /tmp/vollquer-isolated --main-pack /tmp/vollquer-tools/vollquer-m05.pck --fixed-fps 30 --script res://tests/club.gd
godot --headless --path /tmp/vollquer-isolated --main-pack /tmp/vollquer-tools/vollquer-m05.pck --fixed-fps 60 --script res://tests/headless.gd
godot --headless --path /tmp/vollquer-isolated --main-pack /tmp/vollquer-tools/vollquer-m05.pck --fixed-fps 15 --script res://tests/field.gd -- 16 1
```

Alle 15 Python-Tests und die lokale ENet-Probe mit 7.680 Bodentreffern bestanden. Die Grundprüfung bestand mit 218 Prüfungen im Projekt und im Paket. Auch die 20 Kurzläufe, die drei Starter, das Handling, die Streckenprüfung und die Solorennen bestanden. Beim parallelen Start mehrerer Prüfläufe meldete Jolt vorübergehend einen vollen Auftragspuffer. Die betroffenen Prüfungen liefen anschließend nacheinander ohne Warnung durch.

Der kurze Club-Test prüft einen künstlich blockierten Fahrer, die Bremsprofile, den manuellen Eingabepfad, Neustart und Wechsel zur Zeitfahrt. Die Serie testet zusätzlich falsche Sitze und Ticks, NaN und gleichzeitige Aktionen. Die Python-Tests prüfen die Auswertung einschließlich der 95-Prozent-Grenze. V99 wird absichtlich mit Exitcode 1 abgelehnt.

Die vier Bilder stammen aus einem separat gerenderten Dreirundenrennen. Eine menschliche Bewertung der Schwierigkeit und der Unterscheidbarkeit der drei Starter steht aus. Die Wertungsserie gilt für die trockene T01 mit dem Standardradmodell. Schub, Schaden und Extras folgen in M06.
