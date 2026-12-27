# 0.0.106 · Ton auf der Ziellinie und Rückprall am Gefälle

## Zieleinfahrt

Das Rennen wechselt auf der Linie in den Ergebniszustand. Die Kamera begleitet den eigenen Wagen danach für bis zu 120 Schritte bei 36 Hz. Während dieser 3,33 Sekunden schaltete die [Rennansicht](../../game/tracks/drive.gd) die Fahrgeräusche ab. Die Prüfung in Version 0.0.103 setzte mit der Tonmessung erst beim nächsten Fahrer ein.

Solange das Auto ausrollt, laufen die Motoren, die Reifengeräusche und der Streckenton weiter. Die Motordrehzahl folgt der automatischen Fahrt mit Gas und anschließend der Bremsung. Beim Umschalten übernimmt der beobachtete Wagen. In der abschließenden Übersicht verstummen die Motoren. Bei der Ehrenfahrt bleibt der eigene Wagen hörbar.

Der [Zielkameratest](../../game/tests/spectator.gd) misst beide Motorkanäle getrennt vom übrigen Ton über einen virtuellen Audioausgang von Godot. Bei der ersten Prüfung auf der alten Fassung betrug die Motorspitze im Meisterschaftslauf 3,30 Sekunden nach der Zieleinfahrt null. Mit der Änderung ergaben sich folgende Spitzenwerte des Stereosignals über jeweils 110 ms. Die Werte hängen vom Ausschnitt der Tonschleife ab.

| Lauf | Kameraziel | Messwert |
| --- | --- | ---: |
| Einzelrennen auf der Linie | Eigener Wagen | 0,175 |
| Einzelrennen nach 3,30 Sekunden | Eigener Wagen | 0,194 |
| Einzelrennen nach dem Wechsel | Wagen 4 | 0,174 |
| Meisterschaft nach 0,10 Sekunden | Eigener Wagen | 0,175 |
| Meisterschaft nach dem Wechsel | Wagen 1 | 0,189 |
| Meisterschaft nach dem nächsten Wechsel | Wagen 2 | 0,296 |

## Rückprall der Gegner

Nach der ersten Landung konnte die Berechnung einer neuen Kuppe den laufenden Rückprall überschreiben. Die [Gegner](../../game/tracks/field.gd) verwenden jetzt das Mittel der vier Fahrbahnproben, solange die Messung plausibel ist. Ab mehr als 0,525 m Abstand zur Fahrbahn geht der Rückprall mit der bestehenden Fallrate, Neigung und Drehgeschwindigkeit in freien Flug über. Die Schwelle und das Abklingen der Längsneigung stammen aus der deutschen Windows-Fassung bei `0x42288f` und `0x425c3b`.

Der [Test](../../game/tests/rival_jumps.gd) spielt eine Windows-Zeitfahrt des Coop auf „Anfänger“ ab einem bekannten Flugzustand über die Gegnersteuerung nach. In Brasilien berührt der Wagen die Straße in Schritt 94 und 172. Er hebt in Schritt 98 und 177 wieder ab. Der Abstand zur Aufnahme beträgt beim zweiten Kontakt rund 1,7 cm und zwölf Schritte später 2,3 cm. Die Spiegelvariante nutzt rechnerisch gespiegelte Koordinaten. Die Prüfung isoliert die Fahrphysik und bewertet keine Lenkentscheidungen der KI. Beim kanadischen Kurvensprung dient die gemessene Position zwei Schritte nach der Landung als Referenz.

## Gegenprüfungen

- Im Duell prüft der [Splitscreen-Test](../../game/tests/native.gd) die beiden eigenen Motoren beim Zieleinlauf und den beobachteten Gegner nach dem Wechsel. Eine erste Stichprobe meldete einen stummen Gegner. Die Ursache dieser Einzelmessung ließ sich im Nachlauf nicht belegen. Die Prüfung unterscheidet jetzt die Rücksetzung nach einer Explosion von der Weiterfahrt und verlangt ein Motorsignal, sobald der Wagen wieder fährt.
- Im [Rundentest](../../game/tests/rival_clock.gd) kamen auf allen sieben Strecken alle fünf Gegner ins Ziel. Bei 30, 72 und 120 Hz waren alle verglichenen Zustände identisch. Ohne Spieler und Streckenereignisse gab es pro Durchlauf fünf Rücksetzungen in Brasilien und eine auf Island. In 0.0.105 waren es vier beziehungsweise null. Die veränderten Fahrwege und Kontakte lassen sich aus diesem Test allein keinem einzelnen Sprung zuordnen.
- 13 Godot-Prüfskripte ohne Fenster, 88 KI-Sprünge und 88 Python-Tests liefen erfolgreich. Die sieben Minikarten und alle 914 Archiveinträge wurden lokal geprüft. Originaldateien und Aufnahmen bleiben außerhalb des Repositorys.
