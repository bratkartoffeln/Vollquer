# 0.0.131 · Breite Kurven und Abzweige

## Fahrbahn unter dem Wagen

Die [Gegner](../../game/tracks/field.gd) verloren bei der Fahrt über die interpolierte Torbreite hinaus ihre nach außen gerichtete Geschwindigkeit. In den kanadischen Windows-Aufnahmen fuhren sie in derselben Situation mit allen vier Messpunkten auf der Straße weiter. Die Torbreite dient jetzt als Rückfalllösung, wenn die Messpunkte keine zuverlässige Fahrbahnhöhe liefern. Die eigentlichen [Banden](../0.0.130/README.md) bleiben aktiv.

Die Höhe der Wagen folgt auf durchgehend befahrbarem Boden dem Mittel der vier Höhen vor der Bewegung. Die Messung muss in Reichweite der bisherigen Höhe liegen. Die eigenen Abläufe für Rampen, Nachfedern, Rücksetzung und das Aufspringen nach dem Plattdrücken bleiben erhalten.

## Welche Straße gilt nach einer Gabelung?

Auf der USA-Strecke bog ein Gegner auf die Nebenstrecke ab. Die Wegberechnung blieb auf der Hauptstrecke und ermittelte damit einen großen seitlichen Versatz. Beim ersten ausschließlich zu einem Arm gehörenden Abschnitt kann jetzt die übereinstimmende Messung beider hinteren Ecken den gefahrenen Weg korrigieren. Die Projektion auf diesen Abschnitt ändert die Wegstrecke, der Wagen selbst fährt von seiner tatsächlichen Position aus weiter. Die Wahl der nächsten Abzweigung bleibt bestehen. Der [Test](../../game/tests/rival_motion.gd) prüft beide Arme, widersprüchliche Messpunkte und die gespiegelte Strecke.

## Vergleich mit der Windows-Fassung

Aus zwei lokalen Aufzeichnungen in Kanada wurden 1.759 kurze Fahrten mit ein bis drei Bewegungsschritten ohne Fahrzeugkontakt ausgewertet. Für die isolierte Bewegung waren Position, Richtung, Geschwindigkeit und Lenkwinkel vorgegeben. Die Antriebskraft wurde aus der gemessenen Geschwindigkeitsänderung geschätzt. Die Teilmenge enthält die 29 Fälle, bei denen sich die horizontale Bewegung um mehr als 0,0001 m oder die Geschwindigkeit um mehr als 0,0001 m/s änderte. Sie liegen in den Abschnitten 84 und 88.

| Mittlere Abweichung | 0.0.130 | 0.0.131 |
|---|---:|---:|
| Horizontale Position, alle 1.759 Fahrten | 1,55 cm | 0,76 cm |
| Höhe, alle 1.759 Fahrten | 12,23 cm | 6,59 cm |
| Horizontale Position, 29 Fälle | 49,26 cm | 1,11 cm |
| Höhe, 29 Fälle | 58,71 cm | 10,57 cm |
| Geschwindigkeitsvektor, 29 Fälle | 13,47 m/s | 0,50 m/s |

Die kurze Fahrt von Startplatz fünf in Abschnitt 88 ist als Test hinterlegt. Nach zwei Schritten betrug die horizontale Abweichung rund 1,6 mm. In einer anderen Situation bei Abschnitt 55 verbleiben 46 cm und 16,14 m/s Abweichung. Für die großen seitlichen Wege auf Schnee und Eis in Österreich fehlt noch ein direkter Windows-Vergleich. Aus den Kurzfahrten lässt sich keine Genauigkeit für ganze Rennen ableiten.

## Prüfungen

27 Godot-Testreihen und 89 Python-Tests bestanden. Die Rundenprüfung mit zusätzlicher Messung des seitlichen Abstands erfasste alle sieben Strecken in beiden Richtungen. Je fünf Gegner erreichten das Ziel mit gewerteter Runde. Die Tests umfassen außerdem 88 Sprunganfahrten, Fahrzeugkontakte, Rücksetzungen, die Geysire und Vulkankugeln auf Island sowie die Minikarten. Alle 914 Einträge des Testarchivs wurden lokal verglichen. Originaldaten und vollständige Messfahrten bleiben lokal.
