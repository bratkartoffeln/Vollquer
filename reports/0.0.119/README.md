# 0.0.119 · Lenkung beim Richtungswechsel

## Messwerte aus der deutschen Windows-Fassung

Bei `0x42329c` liest die Windows-Fassung die Längsgeschwindigkeit aus dem Fahrzeugkörper bei `+0x98`. Sie multipliziert den Betrag mit 3,6 und speichert das Ergebnis bei `+0x118` des Fahrzeugzustands. Die Lenkung bei `0x444d61` und die Schlupfprüfung ab `0x442845` lesen diese Geschwindigkeit in km/h. Die gespeicherten Werte erklären alle sieben geprüften Lenkwinkel des Schulbusses bis zum Einlegen des Rückwärtsgangs in Kanada.

Die [Lenkung](../../game/tracks/handling.gd) benutzt jetzt den Messzeitpunkt des Motors. Die 2-km/h-Grenze beim Rückwärtsrutschen der Hinterachse bezieht sich ebenfalls auf diesen Wert. Beim Gasgeben beeinflusst sie die Wahl der Motorkraft und die Reifenspuren.

Für die sichtbaren Vorderräder glättet die Windows-Fassung bei `0x444d0c` den Winkel separat. Die [Radmodelle](../0.0.55/README.md) verwenden den Wert bei `0x43d6ff`. Beim Schulbus ergab voller Lenkeinschlag nacheinander 4°, 7,6°, 10,84°, 13,756°, 16,3804° und 18,74236°. Der [Fahrtest](../../game/tests/driving.gd) prüft in Godot beide Vorderräder bei jedem Physikschritt mit 72 und 120 Hz. Die Hinterräder bleiben gerade.

## Gas geben und rechts einlenken

Der Wagen rollt rückwärts, der niedrige Vorwärtsgang ist schon eingelegt. Die Versuche starten an den gemessenen Positionen in Kanada mit der aufgezeichneten Geschwindigkeit, Drehung, Lenkstellung und Motorkraft. Es folgen fünf Messpunkte im Abstand von jeweils 1/12 Sekunde ohne nachträgliche Positionskorrektur.

Für den [Fahrzeugkörper](../../game/drive/kiesel.gd) mit 120 Hz wird jetzt auch der rückwärts zurückgelegte Weg an die 72 Bewegungen pro Sekunde der Windows-Fassung angepasst. Ändert sich die Lenkung innerhalb eines Schritts, addiert Godot die beiden Drehwinkel. Bei rollenden Rädern wird das Tempo zu Beginn der Bewegung berücksichtigt. Beim Rutschen und bei begrenzter Drehbeschleunigung wirkt die am Ende erreichte Drehrate auf den Weg. Die Anpassungen der Schrittweite sind eine Näherung für Jolt.

| Größte horizontale Abweichung | 0.0.118 bei 120 Hz | 0.0.119 bei 120 Hz | 0.0.119 bei 72 Hz |
| --- | ---: | ---: | ---: |
| Schulbus | 4,69 cm | 0,86 cm | 0,0011 cm |
| Monstertruck | 3,38 cm | 0,65 cm | 0,0020 cm |

Die maximale Abweichung der Ausrichtung bei 120 Hz sank beim Schulbus von 0,312° auf 0,042° und beim Monstertruck von 0,171° auf 0,027°. Die Werte gelten für diesen kurzen Richtungswechsel.

## Weitere Fahrten und Grenzen

Beim [schnellen Einlenken des Monstertrucks](../0.0.117/README.md) sank die größte horizontale Abweichung bei 120 Hz von 3,67 auf 2,28 cm. Alle elf Wagen passierten die erste Rechtskurve mit den im Test hinterlegten Einlenkpunkten ohne Bandenkontakt.

Beim längeren [Bremsversuch](../0.0.118/README.md) mit dem aufgezeichneten Eingabetakt sank der letzte Positionsfehler des Busses von 8,7 auf 4,8 cm. Beim Monstertruck stieg er von 4,2 auf 6,3 cm. Der reguläre Eingabetakt im Spiel bleibt bei 36 Hz.

25 Godot-Testreihen und 89 Python-Tests bestanden. Die Fahr-, Brems- und Minikartentests liefen zusätzlich im bearbeitbaren Godot-Projekt. Alle 914 Einträge des lokalen Archivs wurden mit dem Testprojekt verglichen. Originaldaten und Aufzeichnungen bleiben lokal.
