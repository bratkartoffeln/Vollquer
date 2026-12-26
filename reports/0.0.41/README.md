# 0.0.41 · Plattgedrückte Fahrzeuge

Auf Gold Rush und Lost Ruins können Felsbrocken einen Wagen plattdrücken. Landet ein anderer Fahrer direkt auf dem Wagen, kann das auch auf den übrigen Strecken passieren. Die Räder stehen nach außen, dunkler Rauch steigt auf und die Lenkung ist für rund 2,76 Sekunden vertauscht. Wenn noch ein anderer Wagen über der Stelle steht, dauert der Zustand länger. Beim Aufspringen ist die Lenkung wieder normal. Die Minikarte bleibt sichtbar.

## Vergleich in Gold Rush

Für drei Messfahrten mit dem Schulbus unter Wine wurde in einer temporären Kopie der hochgeladenen Daten die Bewegungsbahn des ersten Felsbrockens kurzzeitig über den Start verlegt. Die Installation, das Archiv und die Strecken des konvertierten Spiels blieben unverändert. Die geänderte Testposition macht den Treffer reproduzierbar. Sie erlaubt keine Aussage darüber, wie oft man auf der normalen Strecke getroffen wird.

Bei gedrückter Rechtstaste wechselte das Lenksignal von −100 auf +100, als der Zustand endete. Der Zähler beginnt bei 1 und soll bei 200 zurückgesetzt werden. In einer Aufzeichnung war der letzte beobachtete Wert 199. Die Differenz von 199 Schritten bei 72 Hz entspricht 2,764 Sekunden. Godot benötigt dafür 332 Schritte bei 120 Hz. Die Gegner korrigieren ihre Lenkrichtung bereits vorher. Dafür verwendet die Windows-Routine bei `0x414599` eine Schwelle von 32,4 minus neunmal dem Klassenindex.

| Messgröße | Windows-Fassung | Godot |
| --- | ---: | ---: |
| Gesteuerte Richtung während des Treffers | links | links |
| Richtung danach bei derselben Taste | rechts | rechts |
| Anstieg nach dem Aufspringen in Höheneinheiten | rund 87,12 | 87,02 |
| Fahrzeugbreite als Faktor | 1,6 | 1,6 |
| Karosseriehöhe als Faktor | 0,2 | 0,2 |
| Fahrzeuglänge als Faktor | 1,2 | 1,2 |

Die Höhe im Windows-Versuch stieg von 97,75 auf 184,87 Einheiten. Die Routine zieht beim Aufspringen sechs Einheiten von der Fallgeschwindigkeit ab, wenn der Wagen am Boden ist. Das Flugmodell erhöht die Fallgeschwindigkeit anschließend um 0,2 pro Schritt. Der Godot-Test beginnt im Stand. Steigungen, die Rückkehr zur Radaufhängung und das Aufspringen der KI auf ihrer Fahrlinie bleiben Näherungen.

## Kontakt und Darstellung

Die [Kontaktroutine](../../game/tracks/contact.gd) prüft in beiden horizontalen Richtungen einen Abstand unter 25 Karteneinheiten und in der Höhe unter 70 Einheiten. Die geringere nach unten gerichtete Geschwindigkeit bestimmt, wer plattgedrückt wird. Bei Gleichstand ist es der zweite Wagen. Ein bereits plattgedrücktes Fahrzeug bleibt von weiteren Wagenkontakten ausgenommen. Die Freigabe wartet auf einen Abstand von mindestens 30 Karteneinheiten in einer horizontalen Richtung. Diese Regeln stammen aus der Auswertung von `0x422a69` und `0x42647e`. Sie wurden in Godot in beiden Landereihenfolgen und im lokalen Duell geprüft.

Die [Verformung](../../game/tracks/squash.gd) betrifft die Karosserie. Die Radmitten rücken um die Hälfte ihres seitlichen Abstands nach außen. Im Windows-Modell werden die Koordinaten jedes Punkts ganzzahlig gerundet. Godot skaliert das vorhandene Modell. Die [Effekte](../../game/tracks/trails.gd) verwenden acht Bilder aus DARKSMOK.TEX. Deckkraft, Größe und zeitlicher Verlauf des Rauchs sind angenähert. Der Klang beim Plattdrücken stammt aus 06_mos.wav, beim Aufspringen aus 07_omos.wav. Beide Aufnahmen und alle Rauchbilder bleiben lokal.

## Prüfungen

- [Felsentreffer, Lenkung, Erholung, Fahrzeugkontakte und Duell](../../game/tests/squash.gd) in Godot 4.8, zusätzlich gerendert mit Ton.
- Fahrproben mit 88 KI-Sprüngen, Sprüngen des Spielers, Streckenhindernissen, Abzweigungen, Startfeldern und Rückkehr nach einem Absturz.
- Erneuter Vergleich der 93 isolierten Zusammenstöße aus Kanada mit den Messungen von 0.0.40.
- Konvertierung aller elf Fahrzeuge und sieben Strecken. Prüfung der Audiodaten, des Alphakanals und der geänderten Skripte im neuen Projekt, im bearbeitbaren Projekt und im ZIP-Archiv.
