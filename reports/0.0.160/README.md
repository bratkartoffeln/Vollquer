# 0.0.160 · Kurzes Abheben an Bodenwellen

## Was die Windows-Fassung macht

In Japan hebt sich der Vegas mit Fahrzeugindex 1 bei 26,573 Sekunden um 13,72 Karteneinheiten über die mittlere Auflage seiner vier Messpunkte. Bei 26,741 Sekunden setzt er wieder auf. Während dieser Zeit bleibt der Schalter für den freien Flug aus. Die Höhenberechnung bei `0x423a10` setzt die Aufwärtsbewegung fort und erhöht die Fallrate je Schritt um 0,2. Erst über 25 Einheiten Abstand schaltet `0x42288f` in den freien Flug. Die fünf Einheiten zwischen Unterkante und Fahrzeugursprung sind dabei bereits abgezogen.

Der [Kuppentest](../../game/tests/crests.gd) spielt zwölf Schritte mit den gemessenen mittleren Fahrbahnhöhen nach. Alle sechs Vergleichspunkte stimmen auf 0,0001 Karteneinheiten mit der Aufzeichnung überein. Das prüft den Höhenverlauf bei gleicher Eingabe. Die Fahrspur einer ganzen Runde kann abweichen.

## Warum der Wagen am Boden zu kleben schien

Die [Federung](../../game/tracks/flight.gd) berechnete bereits kleine Sprünge. An gewölbten Stellen liegt die sichtbare Straßenmitte oft höher als der Mittelwert der vier Messpunkte. Die [Ausrichtung](../../game/tracks/classic_camera.gd) hob den Wagen dort nur bis auf die Straße. Die zusätzliche Höhe der Federung ging dabei teilweise verloren.

Die Darstellung berücksichtigt jetzt den Abstand aus der Federung beim Anheben und Neigen des Modells. Bereits sichtbarer Abstand wird angerechnet. Spieler und Gegner verwenden zwischen den Messzeitpunkten interpolierte Werte. Das gilt auch im lokalen Duell. Die Regeln für Beschleunigung, Lenkung, Schanzen und große Kuppenflüge sind unverändert.

Für [Reifengeräusche](../../game/race/arcade_fx.gd), Staub und Spuren gilt eine Toleranz von einer Karteneinheit gegen Flackern. Diese Grenze ist eine eigene Wahl. Die verlängerten Messstrahlen können währenddessen weiterhin die Straße erreichen. Der [Reifentest](../../game/tests/tyres.gd) prüft das Aussetzen und Wiedereinsetzen von Rollton und Quietschen in Kanada und Japan.

## Vergleich am Schulbus

Auf den ersten 500 Metern in Kanada wurden bei 120 Hz 231 Schritte mit mehr als 0,02 Abstand in den komprimierten Physikkoordinaten erfasst. Bei 90 davon lag die Straßenmitte auf oder über der berechneten Unterkante. Separate Strahlen durch die sichtbaren Laufflächen prüfen den Abstand jedes Rades im Maßstab der Darstellung.

| Auswahl der Schritte | Alle vier Räder mehr als 2 cm frei in 0.0.159 | In 0.0.160 |
| --- | ---: | ---: |
| 90 Schritte mit höherer Straßenmitte | 35 | 82 |
| 415 bis 435 m mit mehr als 0,1 Höhe aus der Federung | 11 von 29 | 29 von 29 |

Auf der gesamten Kanada-Runde gab es vier große Kuppenflüge und zwei Schanzensprünge. Die drei kurzen Vergleichsfahrten mit aufgezeichneten Buspositionen bleiben bei 72 und 120 Hz unter einem Millimeter Höhenabweichung.

## Lose Gegenstände

Die Windows-Fassung verwendet bei `0x429a8d` den bei `0x41e3a2` vergrößerten Karosserieumriss. [Spieler und Gegner](../../game/tracks/moving.gd) verwenden ihn jetzt auch für lose Gegenstände. Die Typen 150, 152, 153 und 154 prüfen Treffer mit 36 Hz. Sie behalten nach dem Stillstand die Werte des letzten Stoßes für den nächsten Treffer. Die [Prüfung in Japan](../../game/tests/hazards.gd) enthält zwei aufeinanderfolgende Treffer desselben Hütchens.

Bei 32 aufgezeichneten Würfen mit vorgegebenen Startgeschwindigkeiten stimmten 3.264 von 3.279 Folgepositionen bis auf 2 mm. Bei 31 Würfen stimmte der Endpunkt oder das Verschwinden außerhalb der Strecke. Bei einem Wurf wich der Endpunkt um 3,1 cm ab. An einer gemeinsamen Dreieckskante wurde eine andere Fläche abgefragt.

## Prüfungen

89 Python-Tests und 23 Godot-Prüfungen bestanden. Das lokale ZIP wurde mit allen 927 Dateien verglichen. Originaldaten, vollständige Aufzeichnungen und Pakete bleiben lokal.
