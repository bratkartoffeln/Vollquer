# Vollquer 0.0.9 · Fahrversuch auf dem Kranbogen

Im [Rennmenü](auswahl.png) startet **Enter** den Arcade-Modus. Für den direkten Vergleich wählt **←** das freie Rennen aus Version 0.0.8. Für beide Varianten stehen drei Wagen, sieben Gegner und beide Fahrtrichtungen zur Verfügung.

[Turbo im Startduell](turbo.png) · [Drift an K1](drift.png) · [Messprotokoll](fahrversuch.txt)

## Vorbild und Umsetzung

Die installierte Readme von Bleifuss Fun enthält keine nutzbaren Fahrparameter. Der [GameStar-Test vom November 1997, Seite 4 des PDF](https://download.gamestar.de/public/33800/33881/11_1997_sport.pdf#page=4) beschreibt einen kurzen Turboschub mit Ladepause und Warnschilder vor Richtungswechseln. Diese beiden Prinzipien wurden in Vollquer erprobt. Alle Zahlen unten sind eigene Messungen mit Vollquer. Das Referenzspiel wurde nicht gefahren.

- Die Lenkung erreicht ihren Anschlag in etwa 78 ms. Eine zusätzliche Kraft am Schwerpunkt hilft beim Richtungswechsel ab zwei belasteten Radkontakten. Die Steuerung braucht keine Streckendaten. Bei hohem Tempo und starkem Lenkeinschlag baut der Wagen etwas Geschwindigkeit ab.
- Die Handbremse lässt das Heck beim Einlenken ausschwenken. Die Hilfe klingt nach dem Loslassen ab. Auf dem Schotter hat der Wildling die höchste seitliche Unterstützung.
- **Shift** löst am Boden einen 0,9 s langen Impuls aus. Der Speicher startet voll. Ohne Schaden braucht er anschließend 5 s Bodenkontakt zum Nachladen. Angriffe, Schaden und Extras beeinflussen den Vorrat auch im Arcade-Modus. Alle acht Fahrer haben dieselbe Schubregel.
- Die Kamera blickt etwas in Fahrtrichtung der nächsten Kurve und öffnet beim Turbo den Bildwinkel. Pfeile, Reifenspuren, Turboeffekt und synthetische Fahrgeräusche laufen lokal. **Esc → Fahrton** schaltet die Motor-, Reifen- und Windgeräusche um.

## Ergebnisse auf Linux mit Godot 4.8, Jolt, 120 Hz und Radmodell Easy

| Wagen | 0–100 km/h bisher → Arcade | Kursänderung bisher → Arcade | Tempo am Kurvenausgang in Arcade | Maximaler Driftwinkel |
| --- | --- | --- | --- | --- |
| Kiesel 73 | 8,03 → 4,29 s | 35,3 → 60,9° | 87,9 km/h | 18,3° |
| Kranich S | 7,09 → 4,01 s | 35,1 → 58,4° | 88,5 km/h | 18,4° |
| Wildling | 7,86 → 4,24 s | 34,8 → 55,4° | 87,9 km/h | 15,7° |

Anfahrt mit 90 km/h, dann eine Sekunde voller Lenkeinschlag bei halbem Gas. Der Kurs ist die Richtung des Geschwindigkeitsvektors. Der separate Driftversuch nutzt 44 Ticks Handbremse. Beim Turboversuch aus 60 km/h erreicht der Kiesel nach einer Sekunde mit 100 ms Tastendruck 112,8 km/h. Im freien Rennen mit derselben kurzen Eingabe sind es 73,7 km/h. Das ist ein Vergleich der Bedienung. Im freien Rennen lässt sich der Schub länger halten.

Alle drei Wagen durchfuhren den Testabschnitt K1–K2 ohne Kontakt. Beim absichtlichen Streifen der Bande legten sie in zwei Sekunden 47,2 bis 49,4 Meter zurück.

**Spielereingabe.** Ein Testskript steuerte Sitz 0 über die normalen Aktionen mit digitalen Eingaben in 125-ms-Schritten für Lenkung und Pedale. Das Skript kennt die Straße und nutzt einen Turbo und die Handbremse. Der Kiesel schaffte eine Runde vorwärts in 37,81 s, in Gegenrichtung in 37,92 s. In beiden Richtungen gab es weder Kontakt noch Reset.

**Feldrennen.** Startwert 73, alle acht Plätze automatisiert, drei Runden. Im normalen Rennen, nach Neustart und in Gegenrichtung kamen jeweils alle acht Fahrer ins Ziel. Das bisherige freie Rennen bestand ebenfalls. Der Test mit Grafik auf einer GTX 1050 Ti umfasste auch die Anzeige im Pausenmenü. Die Beurteilung von Spielspaß, Klang, Schwierigkeitsgrad und physischem Gamepad durch Menschen steht aus.

## Wiederholen

```sh
godot --headless --path game --fixed-fps 30 --script tests/arcade.gd
godot --headless --path game --fixed-fps 15 --script tests/keys.gd
godot --headless --path game --fixed-fps 15 --script tests/keys.gd -- --reverse
godot --headless --path game --fixed-fps 15 --script tests/demo.gd -- --arcade
godot --headless --path game --fixed-fps 15 --script tests/demo.gd -- --arcade --once --reverse
godot --headless --path game --fixed-fps 15 --script tests/demo.gd -- --once
```

Die 15 Python-Tests, der Datenabgleich und die lokale Jolt-/ENet-Probe bestanden. Auch Projektstart, 218 Grundprüfungen, 20 kurze Vergleichsläufe, Handling, Prüfgelände, Strecke, Rennen, Club, Kontakt und Extras liefen fehlerfrei.

Das [Linux-Paket](../../game/README.md#linux-demo) wurde lokal gebaut, in einem separaten Ordner entpackt und mit Fahrversuch, Tastaturrunde in Gegenrichtung und einem gerenderten Dreirundenrennen geprüft. Das Archiv bleibt im lokalen Ordner `build/`.

SHA-256 des geprüften Archivs `ca1cc71f477444eff3dd8df7429ea5a478a8cc5bbb2cf3637ba51affd6684e43`.
