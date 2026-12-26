# 0.0.33 · Gegner an Sprungschanzen

## Im Rennen

Die fünf Gegner heben an den elf Rampen der sieben Strecken von der Fahrbahn ab. Bisher folgten sie einem festen Bogen zwischen zwei Punkten der Rennlinie. Auf der zweiten kanadischen Rampe lag die Linie am Absprung rund 3,4 Meter unter der Kante. Jetzt bestimmen die Höhe an vier Karosserieecken, das Tempo und die Neigung beim Abheben die Flugbahn. Auch ein Gegner kann am Felsen scheitern, ins Wasser fallen oder auf der tieferen Fahrbahn aufschlagen.

Bei einem Zusammenstoß in der Luft ändert sich die horizontale Geschwindigkeit. Die Fallbewegung läuft weiter. Gegner hinterlassen im Flug keine Bremsspuren. Nach einem Absturz erscheint die Explosion aus dem lokal importierten Grafikbogen. Die Minikarte und die Anzeigen bleiben sichtbar.

## Vergleich mit der deutschen Windows-Fassung

Die beiden Rennen liefen mit je sechs Fahrzeugen auf Profi unter Wine. In der separaten Messkopie lagen die Startmarkierungen wie in [0.0.32](../0.0.32/README.md) näher an den Rampen. Der Schulbus wurde mit Gas gefahren. Die fünf Gegner steuerte die Windows-Fassung.

Beim zweiten kanadischen Sprung waren alle fünf Gegner in der Luft. Ihre Fallrate nahm pro Simulationsschritt um 0,2 Höheneinheiten zu. Der Neigungswinkel wuchs bis zur Begrenzung um 0,01 Radiant pro Schritt. Für die genaue Prüfung wurden zwei ungestörte Flüge mit annähernd konstanter horizontaler Geschwindigkeit ausgewählt.

| Kurs und Gegner | Letzter Messpunkt in der Luft nach | Landung in Godot nach | Abstand zum ersten gemessenen Bodenpunkt |
| --- | ---: | ---: | ---: |
| Moosejaw Falls, Vegas | 65 Schritten | 67 Schritten | 0,04 m |
| Gold Rush, Monster | 67 Schritten | 68 Schritten | 0,54 m |

Der [Vergleichstest](../../game/tests/rival_jumps.gd) beginnt beim ersten erfassten Flugzustand. Er übernimmt Position, Tempo, Ausrichtung, Neigung und Fallrate. Die Drehgeschwindigkeit ergibt sich aus der Änderung der Richtung im gemessenen Flug. Der letzte erfasste Punkt in der Luft lag in beiden Fällen weniger als einen Millimeter vom berechneten Punkt entfernt. Die nächste Positionsmessung unter Windows folgte zwei Simulationsschritte später. Beide Landungen liegen in diesem Intervall. Der Abstand zum ersten Bodenpunkt enthält daher auch den Unterschied des Messzeitpunkts.

Diese zwei Vergleiche prüfen die Bewegung ab dem gemessenen Flugzustand. Sie zeigen noch nicht, ob die Godot-Gegner selbstständig mit demselben Tempo und Winkel abheben. Die gespiegelten Vergleichswerte sind rechnerisch abgeleitet.

## Umsetzung und Grenzen

- [Flugphysik](../../game/tracks/flight.gd) teilt die Höhenabfragen, die Berechnung des Falls bei 72 Hz, die horizontale Bewegung und den Kontakt der vorderen Karosserieecken mit Leitplanken zwischen Spieler und Gegnern.
- [Gegner](../../game/tracks/rival_flight.gd) schätzen die Reichweite bis zur Höhe des Landepunkts. Die Richtung darf am Absprung um bis zu 0,28 Radiant zum erwarteten Ziel auf der gewählten Route korrigiert werden. Dieser Winkel, die Rückkehr zur Rennlinie innerhalb einer Drittelsekunde und die Behandlung steiler Felskontakte sind Näherungen.
- [Rennfeld](../../game/tracks/field.gd) und [Rennablauf](../../game/tracks/competition.gd) berücksichtigen horizontale Kontaktimpulse auch beim vorübergehend von der normalen Fahrzeugphysik getrennten Spieler. Die bestehende Kollisionsberechnung bleibt eine Annäherung. Nach einer Fehllandung wartet ein Gegner 1,25 Sekunden und fährt drei Meter hinter dem weiter erreichten Punkt aus Landetor und bisherigem Fortschritt weiter. Die Originalentscheidung für den Rücksetzpunkt ist noch offen.
- Die Rennlinie führt die Gegner außerhalb der Sprünge weiterhin. Freie Sprünge durch Zusammenstöße auf der Anfahrt und die komplette Lenklogik der Windows-Gegner fehlen noch.

## Prüfung und lokale Ausgabe

Der Rampentest umfasst je elf Sprünge in beiden Streckenvarianten mit 30 und 120 Aktualisierungen pro Sekunde. Bei konstanten 50 m/s landeten die Gegner in allen 44 Versuchen. Bei 22 m/s scheiterten alle 44 Versuche und die Fahrer kehrten auf ihrem jeweiligen Weg ins Rennen zurück. Das sind Testgeschwindigkeiten, keine aus dem Original abgeleiteten Grenzwerte. Ein zusätzlicher Test prüft den Kontakt zwischen Spieler und Gegner in der Luft, einen Blitz und das Unterbrechen von Bremsspuren.

54 Python-Tests sowie die Godot-Prüfungen für Gegner, Sprünge, Anfahrten, Kuppen, Ebenen, Rennen, Abzweigungen, Hindernisse, Kontakte, Fahrzeuge, Fahrverhalten, Rückkehr und Turbo bestanden. Die Streckenprüfung lief in `game`. Die native Ausgabe bestand den Starttest. Alle elf Sprungstellen und die Explosion an der kanadischen Unterführung wurden mit OpenGL gerendert. Auf den Aufnahmen sind Instrumente und Minikarte sichtbar.

Die acht Skripte und zwei neuen Godot-Kennungen stimmen in `game`, `build/Klassik-Godot`, `build/Klassik-Godot-033` und dem geprüften Archiv `build/Klassik-Godot-033.zip` byteweise überein. Originaldateien, Rohmessungen, Bilder und spielbare Projekte bleiben lokal.

```sh
python3 -m unittest discover -s tests
godot --headless --path game --fixed-fps 15 --script tests/rival_jumps.gd
godot --headless --path build/Klassik-Godot-033 --fixed-fps 15 --script tests/forks.gd
godot --path build/Klassik-Godot-033
```
