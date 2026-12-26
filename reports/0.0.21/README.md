# 0.0.21 · Streckenränder, Rückkehr und Rundenprüfung

## Änderungen in der Klassik-Fassung

Die SRF-Dateien des lokalen Windows-Spiels verweisen auf Fahrbahn und Umgebung im MSH. Die Kontaktbehandlung der Originalfassung berücksichtigt unter anderem die Flächentypen 80 und 90. Die bisherige Umwandlung erkannte nur längs verlaufende, exakt gemeinsame Kanten. Dadurch ging zum Beispiel in Kanada an der ersten Kuppe rechts die Fahrbahn in einen ungesicherten Abgrund über.

Der [Import](../../tools/import_levels.py) ergänzt 130 Begrenzungen an gemeinsamen Kanten. An weiteren 111 Kanten findet er die passenden SRF-Flächen trotz versetzter oder unterschiedlich aufgeteilter Dreiecke. Dazu prüft er fünf Stellen entlang der Kante und sucht jeweils 16 cm außerhalb der Straße, bei Lücken nochmals in 50 und 90 cm Abstand. Alle fünf Proben müssen auf derselben Höhe mit weniger als 1,5 m Abweichung eine Kontaktfläche ergeben. Die Toleranzen und die Umsetzung als gleitende Godot-Bande sind Annäherungen. An Kreuzungen mit der Hauptroute oder bei angrenzenden bedingten Oberflächen 110 und 131 entstehen keine zusätzlichen Banden. Die Suche läuft einmal beim Import.

Die [Rückkehr](../../game/tracks/level.gd) folgt der Logik ab `0x435880` aus der gelieferten Blei_win.exe. Nach einer Explosion sucht das Spiel das Dreieck des letzten gespeicherten Radkontakts. Auf der Hauptroute wählt es zwei Abschnitte weiter das Mittel aller Dreiecksecken mit Flächenkennung unter 40. Geteilte Eckpunkte zählen mehrfach. Am Streckenende geht es zum ersten Abschnitt. Eine Bodenprobe in Zielhöhe und der zweite Versuch mit 90 cm seitlichem Versatz verhindern eine Verwechslung der Fahrbahnen bei Brücken. Bei fehlendem Boden, auf Nebenwegen oder beim manuellen Zurücksetzen gilt der bisherige sichere Punkt. Auf gespiegelten Strecken kehrt sich der Versatz um.

VQT4 speichert die Zugehörigkeit jedes Straßendreiecks und die berechneten Mittelpunkte. Das eigenständige Godot-Projekt speichert die Abschnittsnummern bei den jeweiligen Kollisionskörpern und die Mittelpunkte als editierbaren Pfad `Recovery`. VQT1 bis VQT3 und ältere Szenen behalten ihre bisherigen Rücksetzpunkte.

Die [Rundenprüfung](../../game/tracks/field.gd) verlangt wie bei `0x425188` nacheinander den Eintritt ins zweite, dritte und vierte Viertel der Abschnittsliste. Die Breite ist die abgerundete Anzahl der Abschnitte geteilt durch vier. Die Zielüberfahrt folgt weiter der kontinuierlichen Projektion auf die Rennlinie. Die originale Prüfung des exakten letzten Abschnitts, die Zustände für übereinanderliegende Fahrbahnen und die Nebenwegtabelle bleiben offen.

## Vergleich der Fahrversuche

In der eigenständigen Godot-Fassung wurden alle 8.132 Versuche von [0.0.20](../0.0.20/README.md) wiederholt. Strecke, Kantenendpunkte, Fahrzeug, Anfahrwinkel und Geschwindigkeit wurden für jeden Versuch abgeglichen. Der erste Lauf im Basisprojekt mit 7.144 Versuchen hat die schrägen Anfahrten an neuen Banden ausgelassen. Er ergab dieselben 67 Kanten mit Absturz. Die ausführliche Karte liegt lokal in `build/strecken/vergleich21/index.html`.

| Strecke | Kanten mit Absturz vorher | Jetzt | Stellen ab Start in Metern, gerundet |
|---|---:|---:|---|
| Moosejaw Falls | 31 | 7 | 352, 876, 974, 1.188, 1.220–1.221 |
| Gold Rush | 33 | 7 | 899–905, 1.068–1.085 |
| Snake Island | 21 | 13 | 1.638, 1.913–1.941, 2.162 |
| Lost Ruins | 14 | 9 | 536–549, 1.434, 1.854, 1.881, 2.486 |
| Yodel Peaks | 45 | 9 | 972, 1.577, 2.400–2.452 |
| Cape Thor | 35 | 15 | 406, 964–1.061, 1.360–1.365, 1.444, 1.814 |
| Tokyo Bullet | 106 | 7 | 267, 1.065, 1.363–1.364, 2.505, 2.598 |
| Gesamt | 285 | 67 | |

Bei 1.146 der 1.423 früheren Abstürze registrierte das Spiel jetzt Bandenkontakt. 277 Abstürze wiederholten sich, elf traten bei anderen Anfahrten auf. Auf Snake Island führte die rechtwinklige Anfahrt bei 1.916 m an Typ 131 erstmals zu einem bestätigten Absturz. Diese Kante gehört zu einem Nebenweg. Bei allen 288 zugeordneten Abstürzen war der Wagen 145 Physikschritte nach der Explosion sichtbar, hatte mindestens zwei Radkontakte und war genau einmal explodiert. Bei 211 stimmte die Rückkehr bis auf fünf Zentimeter mit dem aus der getesteten Kante abgeleiteten Vergleichspunkt überein. Das Spiel verwendet den letzten Radkontakt, der auch zu einem Nachbarabschnitt oder Nebenweg gehören kann.

347 Versuche ohne sicheren Start, 34 verfehlte Kanten, 30 Zeitüberschreitungen und eine räumlich nicht eindeutig zuordenbare Explosion begrenzen die Aussagekraft. Die Tests messen Godot mit abgeschalteten beweglichen Hindernissen. Ob die verbleibenden Absturzstellen im Original unter denselben Bedingungen zu einem Unfall führen, ist offen.

## Weitere Prüfungen

- Bei vier Fahrten ab Start blieb der Schulbus ohne Explosion, darunter Rechtslenken ab 157 m und Linkslenken ab 220 m in Kanada sowie Rechtslenken direkt am Start in Tokio. Auf der regulären Kanada-Runde gelangen beide Sprünge ohne Explosion. Alle elf Fahrzeuge bewältigten die erste Kuppe.
- Auf allen sieben Strecken und ihren Spiegelvarianten trafen jeweils 1.352 von 1.353 Zielen Fahrbahn in der erwarteten Höhe. In Österreich bei PLC 234 bleibt der sichere Rücksetzpunkt aktiv. Der Test umfasst auch den Fall, dass beim Schulbus in Brasilien nur die Hinterachse vor der Startlinie Kontakt hat.
- Godot 4.8 mit Jolt bei 120 Hz bestand die Tests für Rennen, Fahrverhalten, Fahrzeugkontakte, Gefahren, Rückkehr, Direkteinstieg und Duell. In parallelen Messläufen meldete Jolt vereinzelt Wartezeiten wegen ausgelasteter Auftragswarteschlangen. Alle Läufe endeten erfolgreich. Das Menü und eine Fahrt wurden mit OpenGL geprüft. Das Projekt-ZIP bestand den Archivtest. 43 Python-Tests bestanden.

```sh
python3 -m unittest discover -s tests
python3 tools/check_edges.py --godot /pfad/zu/godot --baseline build/strecken/absturz --output build/strecken/vergleich21
godot --headless --path build/Klassik-Godot --fixed-fps 15 --script tests/edges.gd -- --drives
godot --headless --path build/Klassik-Godot --fixed-fps 15 --script tests/recovery.gd
```

Der zweite Befehl nutzt das Basisprojekt mit aktuellem VQT4-Import und den alten Messdateien. Ohne frühere Messdateien die Option `--baseline` samt Pfad weglassen. Für die vollständige Gegenprobe wurden die [Godot-Tests](../../game/tests/edges.gd) direkt im eigenständigen Projekt ausgeführt. Die privaten Spieldaten sind im Repository nicht enthalten.
