# 0.0.30 · Flugbahnen und Kanten

## Messfahrten

Die deutsche Windows-Fassung aus dem bereitgestellten Archiv lief unter Wine in einer separaten Kopie. Für die Anfahrten wurde die Startlinie des Zeitrennens vor die jeweilige Rampe versetzt. In der Karibik und in Österreich wurde der befahrene Zweig in der Abschnittsliste als Hauptweg markiert. Geometrie, Fahrzeuge und Programm blieben unverändert. Die geänderten Streckendateien wurden ausschließlich für die Windows-Messung verwendet.

| Strecke | Fahrzeug | Anfahrt | Tempo in der Luft | Schritte im Vergleich | Ergebnis ab gemessenem Flugzustand in beiden Fassungen |
|---|---|---|---:|---:|---|
| Karibik, zweite Rampe | Coop | Gas losgelassen | 114 km/h | 55 | Wasser |
| Österreich, erste Rampe | Coop | Gas losgelassen | 139 km/h | 47 | Fels |
| Österreich, erste Rampe | Coop | mit Gas | 176 km/h | 52 | Landung |
| Island, zweite Rampe | Coop | Gas losgelassen | 144 km/h | 41 | Landung |
| Island, zweite Rampe | Schulbus | mit Gas | 168 km/h | 35 | Landung |

Der [Test](../../game/tests/jumps.gd) beginnt für diesen Vergleich mit dem ersten beobachteten Flugzustand. Die horizontale Verschiebung bis zum letzten Messpunkt vor dem Aufsetzen stimmt in allen fünf Fällen auf weniger als 0,001 Godot-Einheiten mit den Messwerten überein. Das gilt auch bei Aufteilung auf 120 Schritte pro Sekunde. Die Prüfung der anschließenden Landung unterscheidet Straße, Wasser und Fels und läuft zusätzlich gespiegelt. Die Spiegelvarianten sind Godot-Tests. Der Vergleich misst weder die Abweichung der kompletten Anfahrt noch den genauen Aufsetzzeitpunkt.

## Umsetzung

- Die [Flugrechnung](../../game/tracks/flight.gd) verwendet die Bewegung ab `0x40e9ee` der Windows-Fassung. Die Drehung um die Hochachse läuft weiter. Die Längsneigung nimmt je Schritt um 0,01 Radiant zu, solange sie unter 45 Grad liegt. Die Querneigung bleibt erhalten. Die beiden Neigungen bestimmen getrennt für jede Kartenachse, wie viel Strecke der Wagen bei gleicher Geschwindigkeit zurücklegt.
- Die Höhenrechnung ab `0x423a10` übernimmt die Differenz zweier Bodenhöhen. Die Radabfrage ab `0x425705` ersetzt einzelne ungültige Höhen aus dem vorherigen Zustand. In Godot liefert das [Fahrwerk](../../game/drive/kiesel.gd) die mittlere Höhe aller vier Radkontakte. Die letzte vollständige Messung wird über ein Intervall von 1/72 Sekunde interpoliert. An der Kante gilt sie nur in Reichweite der Achsen. Fehlen Messwerte, dient die Rampenneigung als Ersatz.
- Die [Streckenphysik](../../game/tracks/drive.gd) berücksichtigt die Vorderachse an der oberen Kante und beide Hinterräder beim Auftreffen auf Gelände mit der Kennung 110. Am Wasserfall in Kanada reicht ein Streifen der Straße mit nur einer Fahrzeugseite nicht mehr für eine Landung. Beim Abheben kann eine herausragende Fläche direkt unter der eigenen Rampe den Wagen nicht mehr zurückstoßen.
- Die Startneigung, die Übernahme der letzten vollständigen Radmessung, die Reichweite der Kontaktproben und die Entscheidung über ausreichenden Halt an der Kante bleiben Näherungen. Die Gegner verwenden weiter ihre Rennlinie.

## Offene Abweichungen

Bei drei zusätzlichen Versuchen begann die Godot-Fahrt am gemessenen Punkt des Gaswegnehmens mit dem dortigen Längstempo und der Fahrtrichtung von Coop. In der Karibik folgte der Sturz ins Wasser, auf Island gelang die Landung. In Österreich erreichte Coop in Godot die Fahrbahn, während er in der Windows-Fassung am Felsen abstürzte. Beim Übergang in den Flug hatte er in Godot rund 143 statt 139 km/h. Der Übergang geschieht in Godot bereits an der Wagenmitte. Die Windows-Messung zeigt noch Änderungen der Geschwindigkeit, wenn die Vorderachse schon über die Rampe hinaus ist.

Im zusätzlichen Ausrollversuch ohne Gas mit 43 m/s Anfangstempo acht Meter vor der Kante gab es 54 verfehlte Landungen bei 242 Anfahrten. Davon entfielen 6 auf die Karibik, 20 auf Brasilien, 12 auf Österreich, 2 auf Island und 14 auf Japan. Beim bisherigen Test in 0.0.29 verfehlten 22 das Ziel. Besonders für die langen Sprünge bergab in Brasilien und Japan fehlen noch entsprechende Windows-Messungen. Aus der höheren Zahl lässt sich keine generell bessere Übereinstimmung ableiten.

## Prüfungen

- Im Hauptprojekt und in `build/Klassik-Godot-030` erreichten jeweils 484 Anfahrten mit Gas die Gegenseite. Elf Rampen, elf Fahrzeuge, zwei Spiegelvarianten und beide Startgänge wurden kombiniert. Die Versuche mit Gas enden nach dem Absprung ohne weitere Beschleunigung.
- Beim kanadischen Wasserfall erreichte der Bus bei 34 bzw. 47 m/s Anfangstempo rund 30,7 bzw. 41,6 m. In der automatischen Runde fuhr der Bus in 47,23 s ohne Explosion über beide Sprünge.
- 54 Python-Tests sowie Godot-Tests zu Strecken, Kuppen, Unterführungen, Fahrzeugen, Lenkung, Kontakten, Rennen, Abzweigungen, Hindernissen, Turbo und Rückkehr bestanden. Die elf Rampen wurden mit OpenGL gerendert. Auf der Aufnahme über dem isländischen Krater sind Tacho und Minikarte sichtbar.
- Das bearbeitbare Projekt `build/Klassik-Godot` bestand Start-, Fahr-, Sprung- und Ebenentests. Die geänderten Skripte stimmen in beiden lokalen Projekten und der geprüften ZIP-Datei `build/Klassik-Godot-030.zip` mit dem Hauptprojekt überein. Die Originaldaten und die lokalen Projekte bleiben außerhalb von Git.

```sh
python3 -m unittest discover -s tests
godot --headless --path game --fixed-fps 15 --script tests/jumps.gd -- --full
godot --headless --path build/Klassik-Godot-030 --fixed-fps 15 --script tests/jumps.gd -- --full
godot --headless --path game --fixed-fps 15 --script tests/decks.gd
godot --headless --path game --fixed-fps 15 --script tests/crests.gd
```
