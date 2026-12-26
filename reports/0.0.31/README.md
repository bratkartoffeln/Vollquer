# 0.0.31 · Anfahrt und Absprung

Die Windows-Fassung lässt den Wagen an der Kante noch beschleunigen oder ausrollen, während die Vorderachse bereits über dem Abgrund steht. In Godot bestimmt jetzt die Karosserie mit, wann der Wagen die Rampe verlässt. Das ändert vor allem die Reichweite bei wenig Anlauf.

## Vergleich mit der Windows-Fassung

In einer getrennten Arbeitskopie der hochgeladenen Daten wurden die Startpositionen vor die jeweiligen Rampen verlegt. Die Lutris-Installation blieb unverändert. Der [Vergleichstest](../../game/tests/approach.gd) beginnt an der gemessenen Position beim Loslassen des Gaspedals, mit der gemessenen Richtung und Geschwindigkeit. Die Werte in der Tabelle sind die Geschwindigkeiten beim Abheben in km/h, gerundet. Die fünf Kurse enthalten elf Fälle, darunter zwei Messungen aus 0.0.30.

| Strecke | Wagen | Windows | Godot | Ergebnis in beiden Fassungen |
| --- | --- | ---: | ---: | --- |
| Karibik | Coop | 114 | 113 | Wasser |
| Island | Coop | 144 | 147 | Landung |
| Österreich | Schulbus | 148 | 147 | Felsen |
| Österreich | Coop | 140 | 144 | Felsen |
| Brasilien | Coop | 151 | 152 | Landung |
| Brasilien | Coop | 118 | 113 | Untere Fahrbahn, Absturz |
| Island | Schulbus | 147 | 148 | Felsen |
| Island | Schulbus | 158 | 160 | Landung |
| Japan | Schulbus | 149 | 148 | Landung |
| Japan | Coop | 149 | 150 | Landung |
| Japan | Coop | 104 | 101 | Felsen |

Der Test prüft zusätzlich die horizontalen Koordinaten und das Tempo. Die größte Abweichung lag beim Absprung bei rund 0,65 m bzw. 1,41 m/s und beim Aufsetzen oder Aufprall bei 3,75 m. Auf Island erreichte der Schulbus mit kurzem Anlauf die Fahrbahn rund einen Meter vom Messpunkt entfernt. Die gespiegelten Versuche prüfen die Symmetrie mit gespiegelten Sollwerten. Sie sind keine zusätzlichen Windows-Aufzeichnungen. Die Messungen dienen auch zur Abstimmung und decken keine kompletten Rennen ab.

## Umsetzung

- Die [vier Messpunkte](../../game/tracks/flight.gd) entstehen aus den Außenmaßen des jeweiligen Karosseriemodells in `Cars.msh`. Die Windows-Fassung verwendet den Faktor 1,1 für die Abmessungen und in Längs- und Querrichtung den Faktor `1 + km/h / 220` für die Reichweite. An der Kante folgt ein zweiter Versuch mit halber Reichweite. Relevante Stellen in der mitgelieferten `Blei_win.exe` sind `0x41e3b0`, `0x41e435`, `0x422636`, `0x42464f` und `0x4252e6`.
- Die Höhenmessung läuft mit 72 Schritten pro Sekunde. Bei einem Teilkontakt geht die bisherige Höhenänderung in die fehlenden Messungen ein. Der Wechsel der Reichweite soll keinen künstlichen Sprung erzeugen. Grundlage sind die Höhenprüfung ab `0x425705`, die Neigung ab `0x425b60`, der Profilwechsel ab `0x425db5` und die Fallbewegung ab `0x423a10`.
- Der [Antrieb](../../game/drive/kiesel.gd) übernimmt beim Ausrollen die im 36-Hz-Takt aktualisierte Verzögerung. Die [Streckenphysik](../../game/tracks/drive.gd) prüft beim Sinken beide hinteren Messpunkte gegen Felsen mit Kennung 110. Sie wertet nur eine frische Höhenmessung für den Aufprall aus und merkt sich den Sektor des Treffers für die Rückkehr. Über einer weiter abfallenden Fahrbahn bleibt der Wagen auch nach 1,4 s in der Flugberechnung.
- Die Zuordnung von Kontaktflächen zu Godot-Strahlen und der Übergang zur Federung bleiben Näherungen. Beginnt eine Fahrt schon an der Kante, schätzt Godot die fehlenden sechs Höhenschritte entlang der Fahrtrichtung. Die Gegner folgen weiterhin ihrer Rennlinie.

## Fahrversuche

Die [Sprungtests](../../game/tests/jumps.gd) beginnen für die folgenden Reihen acht Meter vor der Rampenmarkierung. Alle elf Fahrzeuge fahren alle elf Rampen in beiden Spiegelvarianten. Bei jeder verfehlten Landung prüft der Test eine einzelne Explosion und die Rückkehr mit Radkontakt.

| Anfahrt | Versuche | Landungen | Abstürze |
| --- | ---: | ---: | ---: |
| 50 m/s, Gas, hoher Gang | 242 | 242 | 0 |
| 43 m/s, Gas, beide Startgänge | 484 | 458 | 26 |
| 43 m/s, ausrollen, niedriger Gang | 242 | 126 | 116 |

Bei 43 m/s mit Gas waren acht Fahrten in Österreich und 18 auf Island zu kurz. Nur an diesen beiden Rampen akzeptiert der Test bei diesem Tempo auch einen Felsentreffer. Ohne Gas verteilen sich die Abstürze auf Kanada (10), USA (16), Karibik (16), Brasilien (4), Österreich (40), Island (20) und Japan (10). Der Anstieg gegenüber 54 verfehlten Landungen ohne Gas in 0.0.30 braucht weitere Windows-Vergleiche, besonders in Kanada und den USA. Die 43 m/s sind das Anfangstempo vor der Rampe. Daraus folgt keine allgemeine Mindestgeschwindigkeit für einen Sprung.

In Kanada absolvierte der Schulbus die automatische Runde in 47,17 s mit zwei Sprüngen und ohne Explosion. Am Wasserfall betrug die Flugweite bei 34 bzw. 47 m/s Anfangstempo 27,6 bzw. 38,4 m. Bei der Unterführung führt die Anfahrt mit 27 m/s jetzt zum Felsentreffer, mit 30 m/s gleitet der Wagen noch ab.

## Prüfung und lokale Projekte

54 Python-Tests sowie Godot-Tests zu Fahrverhalten, Kuppen, Strecken, Abzweigungen, Ebenen, Rennen, Fahrzeugen, Kontakten, Turbo, Hindernissen und Rückkehr bestanden. Die elf Rampen wurden mit OpenGL gerendert. Auf der Aufnahme über dem isländischen Krater sind die Originalanzeigen und die Minikarte sichtbar.

Die geänderten Skripte und der neue Vergleichstest stimmen in `game`, `build/Klassik-Godot`, `build/Klassik-Godot-031` und der geprüften ZIP-Datei überein. Originaldaten, lokale Projekte und Bildaufnahmen bleiben außerhalb des Repositorys.

```sh
python3 -m unittest discover -s tests
godot --headless --path game --fixed-fps 15 --script tests/approach.gd
godot --headless --path game --fixed-fps 15 --script tests/jumps.gd -- --full
godot --headless --path game --fixed-fps 15 --script tests/jumps.gd -- --full --coast
godot --headless --path build/Klassik-Godot-031 --fixed-fps 15 --script tests/jumps.gd -- --full
```
