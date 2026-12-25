# Fahrgefühl · 0.0.5

Am 25.12.2026 mit Godot 4.8-stable und Jolt bei 120 Hz unter Linux auf einem Intel Core i7-2600 geprüft. Der [Testfahrer](../../game/tests/handling.gd) benutzt die Serienwagen mit Standardhilfen. Alle Manöver sind ohne Zufallseingaben reproduzierbar.

## Vergleich mit 0.0.4

Die [Ausgangsversion](before.log) lief in einer separaten Kopie von `787994a` mit demselben Testskript. `-- --baseline` aktiviert dort die Kontaktzählung. Der Lauf verfehlte erwartungsgemäß die neuen Zielwerte und endete mit Code 1. Die [neue Version](handling.log) bestand im Quellprojekt und im exportierten Linux-Paket mit identischen Ausgaben.

| Manöver mit Easy | 0.0.4 | 0.0.5 |
| --- | ---: | ---: |
| Kiesel, 25 km/h, effektiver Radius | 10,2 m | 6,1 m |
| Kiesel, 90 km/h, Drehung nach 250 ms | 3,8° | 7,7° |
| Kiesel, 90 km/h, Kursänderung nach 1 s | 16,5° | 37,3° |
| Kranich, 90 km/h, Kursänderung nach 1 s | 15,3° | 34,7° |
| Wildling, 90 km/h, Kursänderung nach 1 s | 15,4° | 34,9° |
| Kiesel, 35° rechts zur Bande, Weg längs in 1 s | 4,2 m | 18,2 m |
| Kiesel, 2 s zur Bande gelenkt, Weg längs | 25,4 m | 44,3 m |

Beim Einlenken gelten die Geschwindigkeiten zu Versuchsbeginn. Eine Sekunde voller Lenkeinschlag bei halbem Gas liefert die Drehung der Karosserie, die Kursänderung der Geschwindigkeit und den effektiven Radius aus Weg durch Kursänderung im Bogenmaß. Das stärkere Einlenken kostet Tempo. Der Kiesel fuhr nach einer Sekunde aus 90 km/h noch 79,6 km/h, zuvor 87,0 km/h.

**Erste Kehre auf T01.** Ab Knoten 1 mit 85 km/h, 13 m Vorausschau und gleichem Regler bis K2. Beim Kiesel, Kranich und Wildling sank die Zahl der Physikticks mit Karosseriekontakt von 253, 330 und 324 auf jeweils null. Der maximale Abstand des Fahrzeugursprungs zum nächsten 3D-Abtastpunkt lag bei 0,84, 0,82 und 0,90 m.

**Bande.** Anfahrt mit 80 km/h und halbem Gas auf der Startgeraden bei X = −40 m. Pro Wagen jeweils links und rechts 15°, 35°, 60° und 90° bezogen auf die X-Achse. Die Bande ist dort leicht gekrümmt. 18 schräge Anfahrten ergaben nach einer Sekunde Vortrieb entlang der Bande. Nach allen sechs frontalen Anfahrten fuhren die Wagen innerhalb von zwei Sekunden wieder vorwärts. Weitere Versuche prüften zwei Sekunden Lenken zur Bande, anschließendes Weglenken und Ausrollen ohne Gas.

## Abstimmung und Grenzen

Die lokale Bleifuss-Fun-Installation enthält im Ghosts-Ordner keine gespeicherte Vergleichsfahrt. Die Beschreibung des Fahrgefühls und die unterschiedlichen Haftungs- und Driftprofile im [Ignition-Handbuch](https://manualzz.com/doc/31493418/virgin-interactive-ignition-video-game-user-manual) dienten als Orientierung. Alle Zahlen stammen aus Vollquer. Ein direkter Fahrvergleich mit dem Original und eine menschliche Abnahme stehen aus.

- Volleinschlag in rund 0,115 s, Rücklauf in rund 0,075 s. Lenkwinkel je nach Tempo von 39° bis 12°. Diese Abstimmung ersetzt die Startwerte aus dem Spielkonzept.
- Die zusätzliche Seitenführung hängt von Radlast, Untergrund, Längskraft und Tempo ab. Sie setzt am jeweiligen Achsabstand auf Schwerpunktshöhe an. Die Grundkräfte der Reifen wirken weiter am Kontaktpunkt. Bei gezogener Handbremse entfällt die zusätzliche Führung. Die beiden Radmodule blieben unverändert.
- Nur die statische Bande hat die neue Gleitreaktion. Beim Streifen begrenzt sie die Drehung und lenkt die Bewegung leicht von der Wand weg. Die Korrektur erhöht das horizontale Tempo nicht. Nach einem Frontalstopp unterstützt sie das Eindrehen unter Gas. Die Lenkvorgabe hat Vorrang vor der Kursrichtung.
- M06 umfasst Schadenswertung, Schub und Kollisionstests. Versuche mit Schub und mit acht sich berührenden Fahrzeugen bleiben dafür offen.

## Prüfungen

```sh
python3 tools/import_design.py --check
python3 -m unittest discover -s tests -v
godot --headless --path probe --script prueflauf.gd
godot --headless --path game --quit-after 120 -- --kranbogen
godot --headless --path game --fixed-fps 60 --script tests/headless.gd
godot --headless --path game --fixed-fps 120 --script tests/compare.gd -- --quick
godot --headless --path game --fixed-fps 60 --script tests/course.gd
godot --headless --path game --fixed-fps 30 --script tests/track.gd
godot --headless --path game --fixed-fps 30 --script tests/handling.gd
godot --headless --path game --fixed-fps 60 --script tests/starters.gd -- "$PWD/reports/M02/trace.json"
godot --headless --path game --export-pack Linux /tmp/vollquer-tools/vollquer-005.pck
godot --headless --path /tmp/vollquer-isolated --main-pack /tmp/vollquer-tools/vollquer-005.pck --fixed-fps 30 --script res://tests/handling.gd
```

Alle obigen Prüfungen bestanden. 11 Python-Tests, 218 Godot-Prüfungen, 20 Kurzläufe, lokale Jolt-/ENet-Probe, [Acht und Rampe](course.log), [vier T01-Routen und 100 Nahtüberfahrten](track.log). Die Eingabespur für Sprint und Bremsung wurde auch mit 30 und 144 simulierten Bildern/s wiedergegeben. Alle drei Ausgaben stimmten überein.
