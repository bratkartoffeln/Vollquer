# 0.0.189 · Flugbahnen von Steinen und Hütchen

## Abflug und Drehung

Bei einem erfolgreichen Treffer ruft die deutsche Windows-Fassung ab `0x429ee8` einmal `0x446220` auf. Die Aufwärtsgeschwindigkeit beträgt zwei plus zweimal den gezogenen 14-Bit-Bruchteil. Die beweglichen Gegenstände der Typen 150, 152, 153 und 154 nutzen in Vollquer jetzt dieselbe Zufallsfolge wie die sechs Splitter eines harten Fahrzeugkontakts. Eine trennende Bewegung verbraucht keinen Wert.

Für den lokalen Vergleich liefen die Originalroutinen ab `0x429ed2` und `0x42a01e` in Unicorn. 4.096 aufeinanderfolgende Würfe begannen mit Zufallsstartwert 77, Höhe −123,25, horizontalem Tempo 3 und Drehschritt 35 in Zehntelgrad. Jeder Wurf lief zwölf Schritte ohne Bodenkontakt. Alle 4.096 Aufwärtsgeschwindigkeiten stimmten exakt mit Godot überein. Nach zwölf Schritten lag die größte gemessene Höhendifferenz unter 0,000016 Karteneinheiten. Winkel und Drehschritt stimmten auf sechs Nachkommastellen überein.

Die ersten drei Würfe sind in [stones.gd](../../game/tests/stones.gd) hinterlegt. Bei den aufgezeichneten Doppeltreffern auf einen Stein in den USA und ein Hütchen in Japan erzeugen passende Startwerte die gemessenen Würfe. Zuvor überschrieben die Tests das Ergebnis nach dem Abflug. Die Startwerte sind synthetisch. Die Reihenfolge sämtlicher Zufallsaufrufe eines ganzen Rennens ist weiterhin offen.

In [hazards.gd](../../game/tests/hazards.gd) ergab Startwert 77 nach der Umstellung 2,0354 statt 2,4530 Einheiten pro Schritt. Dadurch verfehlte das Hütchen die erwartete Endposition. Startwert 6142 liefert den nächsten darstellbaren Wert zum bisherigen Wurf. Die Vorgaben für die Strecke nach rund einer halben Sekunde (6,59 m) und beim Stillstand (9,48 m) sowie die Toleranzen blieben gleich.

## Bodenkontakt

Die Windows-Routine ab `0x42a2b2` schneidet den Nachkommateil der Höhe vor dem Zuschlag von 150 ab. Bei −123,25 fragt sie die Höhe 27 ab. Der bisherige Ausdruck ergab 26. Bei 450 von 2.048 geprüften Viertelschritten zwischen −256 und 255,75 unterscheiden sich diese Formeln. Das bedeutet nur dann eine andere Flugbahn, wenn dadurch eine andere Fläche gewählt wird.

[Das Fahrbahnraster](../../game/tracks/surface_grid.gd) erkennt ganzzahlige Kartenhöhen auch nach der Umrechnung in Godots einfach genaue Positionswerte. Für Höhe und Abprallwinkel wird dieselbe Fläche verwendet. [Der Test](../../game/tests/surfaces.gd) prüft die Viertelschritte und zwei übereinanderliegende Flächen in beiden Spiegelvarianten. Die Flächen sind ein konstruiertes Beispiel. Die Abfrage der Fahrzeughöhe bleibt unverändert.
