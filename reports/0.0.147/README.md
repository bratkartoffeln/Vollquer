# 0.0.147 · Bewegung während der Startampel

Nach der [Aufstellung](../0.0.146/README.md) sinken die Wagen auf ihre Reifen ab. Bei angezogener Bremse bewegen sie sich je nach Gefälle noch leicht. In den USA berühren im gemessenen Feld die Wagen drei und fünf die Leitplanke. Ohne diese Korrektur standen sie kurz vor Grün etwa 24,5 cm zu weit außen.

## Vergleich mit der Windows-Fassung

Für jeden der sechs Wagen pro Strecke wurde die letzte aufgezeichnete Position vor Grün mit der [Startphysik](../../game/tracks/field.gd) verglichen. Die Tabelle zeigt je Strecke die größte horizontale Entfernung und den größten Höhenfehler. Beide können von unterschiedlichen Wagen stammen. Die Zeit bezieht sich auf den Beginn der Ampelphase.

| Strecke | Messzeit in s | Horizontal in mm | Höhe in mm |
| --- | ---: | ---: | ---: |
| Kanada | 5,54 | 3,67 | 0,017 |
| USA | 5,55 | 1,30 | 0,006 |
| Karibik | 3,73 | 3,51 | 0,014 |
| Brasilien | 3,51 | 1,49 | 0,002 |
| Österreich | 5,53 | 8,34 | 0,446 |
| Island | 5,55 | 8,23 | 0,208 |
| Japan | 5,53 | 0,91 | 0,001 |

Die Aufzeichnung speicherte einen neuen Messpunkt, sobald sich die Position oder die Geschwindigkeit des Spielerwagens änderte. Auf den flachen Startplätzen in der Karibik und in Brasilien blieb dieser Wagen früh stehen. Für die anderen fünf Wagen liegt dort kein separater Messwert direkt vor Grün vor. Die Ladezeiten der Windows-Fassung variieren. Die Abweichungen gelten für diese Messpunkte im Einzelrennen auf Stufe Profi.

## Umsetzung

Die Windows-Fassung multipliziert die Kartenkoordinaten beim Wechsel zur Fahrphysik mit `0,04596` und auf dem Rückweg mit `21,76` (`0x41e170` und `0x42313e`). Das Produkt beträgt `1,0000896`. In Kanada verschiebt das den ersten Wagen einmalig um rund 15 cm. Die Startwerte für Wetter und Wegwahl stammen weiterhin aus der ursprünglichen Position.

Die Anfangshöhe liegt im Feld 30 und im einzelnen Zeitrennen 40 Karteneinheiten über der Höhe des Startabschnitts. Der Bezugspunkt der Wagen liegt fünf Einheiten über der Reifenebene. Die Startphysik liest die Höhen unter den vier Rädern, berücksichtigt den Fall und die Neigung in der Luft und benutzt für den Bodenkontakt die vorhandene Fahrphysik mit festgehaltenen Bremsen. Bei Grün übergibt sie Bewegung und Drehgeschwindigkeit an die [Rennsteuerung](../../game/tracks/competition.gd).

## Prüfungen

- Der [Starttest](../../game/tests/signs.gd) vergleicht alle sieben Spielerpositionen und die beiden Leitplankenkontakte. Er prüft auch den Fall in Österreich, den gespiegelten Zeitstart, die Pause und die Übergabe bei Grün. Auf Island ergaben 36, 72 und 120 Hz nach 5,5 Sekunden dieselbe Position und Ausrichtung.
- Der [Stoßtest](../../game/tests/impulses.gd) misst die Drehung seit dem Aufprall in Richtung des Drehimpulses. Der bisherige Vergleich mit der Rennlinie konnte eine Drehung übersehen, wenn der Wagen anschließend parallel zur Linie stand.
- In Godot 4.8 bestanden 17 Testskripte für Rennen, Fahrverhalten, Kontakte, Sprünge, Hindernisse und Anzeige. Zwei lokale Netzwerkprozesse bestätigten auf Island den Salto am Geysir und die Explosion beim Treffer mit einer Vulkankugel. Beide meldeten dieselbe Zielreihenfolge und dieselben Spielerzeiten.
- Alle 89 Python-Tests bestanden. Originaldaten, Aufzeichnungen und die spielbare Fassung bleiben lokal.
