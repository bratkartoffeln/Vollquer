# 0.0.32 · Leitplanken und Landungen

## Was sich beim Fahren ändert

Am zweiten Sprung in Kanada kann der Schulbus mit der Vorderseite an der Leitplanke entlanggleiten, während das Heck noch über dem Abgrund hängt. In den USA konnte bei einem zu kurzen Sprung die Straßenoberkante aus der Höhenmessung verschwinden. Der Wagen fiel dann bis unter die Straße. Die Messung erfasst jetzt auch die obere Fahrbahn vor der Fahrzeugnase und den Felsen hinter der Kante. Beim Ausrollen fließt die Rampenneigung in die Geschwindigkeit ein.

## Vergleich mit der Windows-Fassung

Die mitgelieferte Windows-Fassung lief unter Wine in einer separaten Kopie. Nur dort wurden die Startmarkierungen für die Zeitrennen vor die kanadische Unterführung und den Sprung in den USA verlegt. Die lokalen Originaldateien und die Lutris-Installation blieben unverändert.

Der [Fahrtest](../../game/tests/approach.gd) spielt jede Anfahrt ab der Position, Geschwindigkeit und Fahrtrichtung beim Loslassen des Gaspedals nach. Die folgende Tabelle enthält die 14 neuen Messungen. Die Geschwindigkeit beim Abheben in km/h ist aus den horizontalen Geschwindigkeitskomponenten berechnet. Die angezeigte Tachozahl kann um einen Simulationsschritt versetzt sein.

| Strecke | Fahrzeug | Abhebetempo unter Windows | Ergebnis in beiden Fassungen |
| --- | --- | ---: | --- |
| Kanada | Coop | 85, 110 | Felsen |
| Kanada | Coop | 134 | Landung |
| Kanada | Schulbus | 140 | Leitplanke, dann Felsen |
| Kanada | Schulbus | 144, 153 | Leitplanke, dann Landung |
| Kanada | Evac | 139 | Landung |
| USA | Coop | 113, 124 | Felsen |
| USA | Coop | 138 | Landung |
| USA | Schulbus | 142 | Landung |
| USA | Banana | 126 | Felsen |
| USA | Banana | 142 | Landung |
| USA | Evac | 121 | Felsen |

Mit den elf bisherigen Vergleichsfahrten stimmen bei 25 Anfahrten auf sieben Strecken Landung oder Absturzursache überein. Zwölf neue Messungen dienten zur Abstimmung. Bei den anschließend erhobenen Evac-Fahrten lag der Aufsetzpunkt in Kanada rund 0,12 m und der Aufprall in den USA rund 0,28 m vom gemessenen Ort entfernt. Das sind einzelne Stichproben. Sie belegen keine allgemeinen Tempogrenzen.

- Ab dem Gaswegnehmen lagen die größten Abweichungen bei 0,80 m am Absprung, 2,10 m/s beim Tempo und 3,50 m beim Aufsetzen. Beim US-Schulbus steigt das Tempo im Original kurz nach dem Loslassen noch an. Die Godot-Testfahrt startet ohne den vorherigen Motorbefehl. Die ursprünglichen elf Fälle behalten die Grenze von 2 m/s. Für die neuen Fälle prüft der Test 5 % des Anfangstempos. Der US-Schulbus überschreitet die alte Grenze um 0,10 m/s.
- Ein zweiter Durchgang setzt die 14 neuen Fahrten direkt im ersten gemessenen Flugzustand an. Die maximale Ortsabweichung beim Aufsetzen oder Absturz beträgt dann 1,21 m. Der Test prüft für den Bus in Kanada zudem genau einen Leitplankenkontakt, die Drehrichtung und die Geschwindigkeitskomponenten nach dem Streifen.
- Alle 39 Versuche laufen zusätzlich gespiegelt. Die gespiegelten Sollwerte sind aus den 25 Originalfahrten abgeleitet.

## Technische Grundlage und Grenzen

- Der [Antrieb](../../game/drive/kiesel.gd) berücksichtigt beim Ausrollen an Rampen die Längskomponente der Schwerkraft. Die Windows-Routinen bei `0x4227e4` und `0x40e75f` verwenden den Sinus der Neigung, den Faktor 9,81 und bei einem mittleren Belagwert bis 0,4 den vierfachen Faktor. Bei der Übertragung unter Motorlast verfehlten zwei zusätzliche Anfahrten mit Gas im niedrigen Gang die Gegenseite. Die Berechnung bei Gas und Turbo bleibt bis zu entsprechenden Vergleichsfahrten unverändert.
- Die [Flugberechnung](../../game/tracks/flight.gd) prüft den Höhenunterschied zum vorigen 72-Hz-Schritt. Der Vergleich bei `0x423bc0` verwendet 35 Höheneinheiten. Damit ein Übergang zwischen Godot-Dreiecken allein keinen Unfall auslöst, verlangt die Umsetzung auch Felskontakt. Bei der Abfrage über der Landekante beginnt der Strahl oberhalb der oberen Fahrbahn. Der untere Weg bleibt befahrbar.
- Die [Streckenphysik](../../game/tracks/drive.gd) prüft die vorderen Karosserieecken gegen die importierten Banden, sobald die obere Fahrbahn in Reichweite ist. Bei Kontakt ändert sich die Bewegung entlang der Flächennormalen. Die Richtung der Drehung folgt dem Geschwindigkeitswechsel. Die Faktoren 0,92 und 8 sowie die Regel für den Kontakt an der hinteren Ecke derselben Seite sind Näherungen aus den Busfahrten. Die Gegner verwenden weiterhin ihre Rennlinie.

## Weitere Prüfungen

Bei 50 m/s im hohen Gang landeten alle 242 Anfahrten mit Gas. Bei 43 m/s mit Gas in beiden Startgängen waren wie zuvor 26 von 484 Versuchen zu kurz. Beim Ausrollen ab 43 m/s verfehlten 126 von 242 Fahrten die Gegenseite, zuvor 116. Es gab 16 Fehllandungen in Kanada, 18 in den USA, 18 in der Karibik, vier in Brasilien, 40 in Österreich, 20 auf Island und zehn in Japan. Der Test verlangt vor jeder Rückkehr einen erkannten Aufprall und genau eine Explosion. Wie viele dieser 242 Anfahrten unter Windows scheitern, ist noch offen.

Bei der kanadischen Unterführung trifft der Wagen im Test mit 30 m/s Anfangstempo den Felsen. Bei 32 m/s gleitet er zunächst seitlich ab. Die normale Kanada-Runde im neu erstellten Projekt dauerte 47,13 s mit zwei Sprüngen und ohne Explosion.

54 Python-Tests und die Godot-Prüfungen für Fahrverhalten, Kuppen, Strecken, Abzweigungen, Ebenen, Rennen, Fahrzeuge, Kontakte, Turbo, Hindernisse und Rückkehr bestanden. Die elf Rampen wurden mit OpenGL gerendert. Auf der Aufnahme über der kanadischen Unterführung sind Minikarte und Instrumente sichtbar.

Die sechs geänderten Skripte wurden in `game`, `build/Klassik-Godot`, `build/Klassik-Godot-032` und im geprüften Archiv `build/Klassik-Godot-032.zip` byteweise verglichen. Die Originaldaten, Bildaufnahmen und spielbaren Projekte bleiben lokal.

```sh
python3 -m unittest discover -s tests
godot --headless --path game --fixed-fps 15 --script tests/approach.gd
godot --headless --path game --fixed-fps 15 --script tests/decks.gd
godot --headless --path game --fixed-fps 15 --script tests/jumps.gd -- --full
godot --headless --path game --fixed-fps 15 --script tests/jumps.gd -- --full --coast
godot --headless --path build/Klassik-Godot-032 --fixed-fps 15 --script tests/jumps.gd -- --full
```
