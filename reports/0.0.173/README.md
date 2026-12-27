# 0.0.173 · Anlauf auf der österreichischen Schanze

## Was den Bus gebremst hat

Die [Vergleichsfahrt aus 0.0.172](../0.0.172/README.md) führte über die Eisstraße in Yodel Peaks. Schon auf der steilen Abfahrt davor setzte der Bus zu spät auf. Die Straße unter der Fahrzeugmitte lag beim ersten Kontakt mehr als 73,5 cm unter dem Mittel der vier Messpunkte. Für diese Nebenroute fehlt eine Nummer der Fahrlinie. Daher griff die Prüfung für steile Abfahrten hier bisher nicht.

Die [Bodenprüfung](../../game/tracks/flight.gd) akzeptiert den größeren Höhenabstand jetzt auch auf dem oberen Schneestreifen. Alle vier Messpunkte und die Mitte müssen auf derselben Schneeoberfläche mit Code 19 liegen. Die Höhe der Fahrbahn unter der Mitte muss innerhalb der gemessenen Höhen liegen und zum Höhenraster passen. Nach der Landung bleiben die Messstrahlen der Räder in Reichweite. Die untere Querstraße erfüllt diese Bedingungen nicht.

Beim Übergang auf die kurze Rampe ermittelt das Spiel die vorigen Fahrbahnhöhen noch einmal. Wenn der Wagen gerade gelandet ist, würde das die Neigung um mehrere Schritte auf einmal ändern. Deshalb behält er für den nächsten Schritt die nach dem Aufprall erreichte Neigung.

Kurz vor dem Absprung streifte der Unterboden die letzten Schneeflächen. Bei 120 Hz bremste Jolt den Wagen dabei mehrfach zusätzlich. Die [Fahrzeugphysik](../../game/drive/kiesel.gd) behält bei reinem Fahrbahnkontakt an dieser Kante die horizontale Geschwindigkeit aus der Reifenrechnung bei. Die vertikale Reaktion bleibt erhalten. Bei einem Treffer mit einer Bande oder einem anderen Fahrzeug greift die Korrektur nicht.

## Vergleich mit der lokalen Windows-Fassung

Die Werte bezeichnen Positionen auf der Z-Achse in Metern. Die schnelle Fahrt startet im Anlauf bei rund 111 km/h. Im Windows-Protokoll liegt der erste Bodenkontakt am Gegenhang zwischen zwei Messungen.

| Fahrt | Absprungtempo | Erste Landung am Gegenhang | Nach dem Rückprall |
|---|---:|---:|---:|
| Windows | 130,46 km/h | −331,95 bis −332,67 | −352,57 |
| Godot 0.0.172 mit 120 Hz | 125,39 km/h | −330,01 | −349,11 |
| Godot 0.0.173 mit 72 Hz | 131,96 km/h | −332,58 | −352,87 |
| Godot 0.0.173 mit 120 Hz | 131,23 km/h | −332,43 | −352,32 |

Beim langsameren Versuch beginnt die Simulation während des ersten kurzen Flugs mit den gemessenen Geschwindigkeitskomponenten und der Neigung des Busses. In 0.0.172 verfehlte der Bus in diesem Versuch den Gegenhang. In 0.0.173 bleibt er nach dem ersten Aufsetzen auf dem Schnee und erreicht mit 125,45 bzw. 125,30 km/h den Sprung. Er landet bei −329,00 bzw. −328,95 m. Windows meldet −329,004 m. Die Rückstoßrate beträgt bei beiden Taktraten rund −3,75 Einheiten pro Schritt.

Ein separater Kontrolllauf aus einem dritten Windows-Mitschnitt beginnt im Flug bei 113,72 km/h. Der Bus landet in Godot bei −331,05 bzw. −331,14 m gegenüber −331,60 m im Mitschnitt. Nach dem Rückprall beträgt der Abstand zum aufgezeichneten Punkt noch 0,54 bzw. 0,89 m. Die Werte hängen auch davon ab, in welchem Schritt die Messung nach dem Kontakt erfolgt. Die Ergebnisse beziehen sich auf den Schulbus und die geprüften Anfahrten.

## Prüfungen

Der [Fahrtest](../../game/tests/crests.gd) prüft beide Anfahrten bei 72 und 120 Hz auf der normalen und der gespiegelten Strecke. Er kontrolliert die kurzen Flüge im Anlauf, den Bodenkontakt auf der Abfahrt, das Absprungtempo und den Aufprall am Gegenhang. Die Prüfung der schnellen Fahrt erfasst zusätzlich das erneute Aufsetzen. Die kurzen Anläufe mit Absturz oder Landung bleiben in [cliffs.gd](../../game/tests/cliffs.gd) abgedeckt.
