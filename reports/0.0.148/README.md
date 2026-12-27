# 0.0.148 · Rennstart der Gegner

Die fünf Gegner können bei Grün gleichzeitig losfahren. Bisher musste jeder auf seinen ersten Fahrbefehl nach der Freigabe warten. Im Vergleich auf allen sieben Strecken stimmte die Entscheidung für oder gegen Nitro bei allen 35 Gegnern mit der Windows-Fassung überein. Bei 31 von 35 stimmte auch der ganzzahlige Lenkeinschlag. Unterschiede blieben in der Karibik, in Brasilien und auf Island.

## Zeitablauf

Die Windows-Fassung lässt die [Fahrer](../../game/tracks/rival_driver.gd) ab einem Ampelwert über 170 ihre Befehle setzen (`0x42348b`). Die Bremse hält den Wagen weiterhin fest. Motor und Nitro werden erst bei Grün wirksam (`0x442ae4`, `0x44241f`). Bei sechs Wagen wird alle 1/36 Sekunde ein Platz geprüft, einschließlich des Spielers. Die Fahrer behalten ihre letzte Eingabe. Schon vor Grün zählt die Zeit, während der sie zu langsam für eine freie Fahrt sind.

Das [Starterfeld](../../game/tracks/field.gd) fährt bei der Standarddauer 400 Bewegungsschritte bis Grün. Ab Schritt 341 erteilt die KI alle zwei Schritte einen Befehl. Bei Grün folgt ein weiterer Befehl, dann verarbeiten alle Motoren die Eingaben. Bei eigener Ampeldauer werden höchstens die letzten 30 Intervalle verwendet. Die Drehung der Entscheidungsreihenfolge bleibt in Godot bei gleichem Start reproduzierbar.

Die Lenkung berücksichtigt die getrennten Winkelprüfungen der Windows-Fassung bei `0x413f91` und `0x414033`. Bei exaktem Stillstand bleibt die Fahrtrichtung maßgeblich. In der Windows-Aufzeichnung entstanden auch auf ebenen Flächen winzige Restbewegungen, etwa beim ersten Gegner in der Karibik. Bei diesem Wagen weicht der anfängliche Lenkbefehl deutlich ab.

Die Automatik löst die Bremse beim Rückwärtsrangieren bis einschließlich 2 m/s Vorwärtstempo. Schiebt ein anderer Wagen das Auto wieder schneller nach vorn, bremst es erneut. Zuvor verhinderte der eingelegte Rückwärtsgang das erneute Bremsen. Die Reihenfolge von Motorberechnung, Bremsprüfung und Gangwahl folgt `0x442178`, `0x44224a` und `0x4422fa`.

## Fahrvergleich

Einzelrennen auf Profi mit dem Schulbus ohne Fahrereingabe. Für jeden Kurs wurde eine lokale Windows-Fahrt mit zwei Läufen in Godot 4.8 verglichen. Die Messung verwendet die mittlere horizontale Entfernung der fünf Gegner zum jeweiligen Windows-Wagen in Metern. Bezug ist die zeitlich nächste aufgezeichnete Position zur genannten Rennzeit. Godot lief mit 120 Hz, die Bewegungen der Gegner mit 72 Hz.

| Strecke | 0.0.147 nach ⅙ s | 0.0.148 nach ⅙ s | 0.0.147 nach 2 s | 0.0.148 nach 2 s |
| --- | ---: | ---: | ---: | ---: |
| Kanada | 0,400 | 0,001 | 20,25 | 0,16 |
| USA | 0,393 | 0,001 | 5,73 | 3,83 |
| Karibik | 0,559 | 0,120 | 5,79 | 1,00 |
| Brasilien | 0,567 | 0,203 | 6,01 | 20,66 |
| Österreich | 0,478 | 0,115 | 21,39 | 0,90 |
| Island | 0,533 | 0,115 | 5,54 | 4,43 |
| Japan | 0,484 | 0,001 | 4,84 | 0,52 |
| **Mittel** | **0,488** | **0,079** | **9,93** | **4,50** |

Die Messung erfasst auch Auffahrstöße gegen den stehen gebliebenen Schulbus. Nach einer Sekunde sank die mittlere Abweichung von 3,98 auf 1,41 m. Die Werte hängen vom Zeitpunkt des ersten Befehls ab. Selbst zwei lokale Windows-Aufzeichnungen in Kanada lagen nach zwei Sekunden im Mittel 18,38 m auseinander.

### Offener Fall in Brasilien

Der zweite Gegner bremst nach dem ersten Stoß in Godot und setzt zurück. In der Windows-Aufnahme überschreitet er kurz vorher beim Abfragen des Tempos die Schwelle von 25 km/h. Dadurch löscht er den Rangierzähler. In einem separaten Kontrolllauf erhielt das Feld bei Grün zwei zusätzliche Bewegungsschritte. Anschließend wurden der nächste Fahrer und die Rangierzähler einmalig auf die gemessenen Werte gesetzt. Der Abstand nach zwei Sekunden betrug dann 1,25 m. Diese Vorgabe dient nur der Diagnose. Die spielbare Version verwendet für alle Strecken denselben Takt. In einer zehnsekündigen Fahrt mit dieser Version hatten alle fünf Gegner den Startbereich in Brasilien verlassen.

## Prüfungen

- Der [Starttest](../../game/tests/rival_clock.gd) prüft in Kanada die Freigabe der Zugkraft, die Lenkung und alle fünf Positionen nach ⅙ Sekunde bei 36, 72 und 120 Hz. Er prüft die Nitrowahl auf allen sieben Strecken.
- Der [Rangiertest](../../game/tests/rival_motion.gd) deckt das erneute Bremsen beim Vorwärtsschub und die Freigabe auf dem nächsten Motorschritt ab.
- Die beiden lokalen Netzwerkprozesse bestätigten auf Island Salto am Geysir, Explosion bei Kugelkontakt sowie übereinstimmende Zeiten und Plätze. Die Minikarten aller sieben Kurse und 89 Python-Tests bestanden. Originaldaten, Testprojekte und Aufzeichnungen bleiben lokal.
