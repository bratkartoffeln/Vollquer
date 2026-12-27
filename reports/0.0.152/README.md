# 0.0.152 · Gas an Abzweigungen

An Tor 84 auf der Hauptspur von Cape Thor gab ein Gegner in Godot 40 Prozent Gas und lenkte mit 74 von 100 nach rechts. Bei gleicher Anfahrt in der Windows-Fassung gab er 32 Prozent Gas und lenkte mit 92. Die neue Fassung trifft diese beiden Werte auch auf der gespiegelten Strecke mit umgekehrtem Lenkeinschlag.

## Was die Fahrer berechnen

Die Windows-Fassung wählt das Lenkziel bei `0x413631` und `0x415f60`. Für die Steigung rechnet sie bei `0x413aaa` und `0x413bcc` separat. Sie addiert die Sichtweite zur Abschnittsnummer und liest die Höhe in der aktuellen Spalte der Straßentabelle. So kann der Fahrer schon eine Abzweigung anpeilen, während die Steigung noch aus der Hauptstraße kommt. Die [Streckenberechnung](../../game/tracks/racing_line.gd) ermittelt diese Höhen für die sechs möglichen Sichtweiten.

Kurze Nebenstraßen hinterlassen leere Einträge. Die Windows-Fassung schreibt für jeden davon bei `0x41581a` ein einzelnes Byte mit Wert 1. Die Höhenabfrage liest trotzdem vier Bytes ab Position sechs. Bei den acht leeren Einträgen auf Island ergaben sich so die Rohwerte 257, 1 und sechsmal 0. Godot berechnet diese Werte aus der Anzahl verbleibender Einträge und nimmt wie in der Aufnahme Nullen am Ende an. Die kanadischen Vergleichsfälle an den Abschnitten −42 und −43 prüfen den längeren Leerbereich.

Der [Import](../../tools/local_game.py) erhält das Byte `0xeb` aus dem ersten TRI-Eintrag des Abschnitts 199 auf Island. Es kommt unter den 1.519 geprüften Toren einmal vor. Die Windows-Fassung liest es bei `0x413ad9` als −21. Der so gelesene Wert für die Kurvenberechnung liegt praktisch bei null. Der [Fahrer](../../game/tracks/rival_driver.gd) verwendet dafür direkt null. Die Reifen behalten ihren regulären Fahrbahnbelag. Ältere Importe, die die Kennung bereits durch null ersetzt haben, benötigen für diesen Effekt einen erneuten Import. Die lokalen Projekte sind aktualisiert.

## Vergleich auf Island

Einzelrennen auf Profi mit dem Schulbus und fünf Gegnern. Die Aufnahme umfasst rund 78 Sekunden Rennzeit. Für den Vergleich wurde jeder Fahrbefehl einzeln mit der gemessenen Fahrzeuglage, Bewegungsrichtung, Geschwindigkeit, Wegwahl und dem nächsten Nachbarn ausgewertet. Das gespeicherte Verhältnis der Abstände zu den Straßenrändern musste innerhalb von 0,0001 zur aktuellen Position passen. Ausgeschlossen wurden Flug, plattgedrückte Wagen sowie Fälle mit einem Rangierzähler ab 40. Die Vollgaszonen an den Sprüngen gelten in beiden Versionen.

| Übereinstimmung mit Windows | 0.0.151 | 0.0.152 |
| --- | ---: | ---: |
| Gas in ganzen Prozent | 997 von 1.016 | 1.016 von 1.016 |
| Ganzzahliger Lenkeinschlag | 1.011 von 1.016 | 1.013 von 1.016 |

Drei Lenkbefehle weichen weiterhin ab. Der Einzelvergleich misst keine über eine Runde aufgelaufenen Positionsfehler. Die 35 Startvergleiche auf sieben Kursen zeigten nach zwei Sekunden wie zuvor einen mittleren Abstand von 13,7 cm.

## Gegenproben

- Der [Eingabetest](../../game/tests/rival_inputs.gd) prüft die Anfahrten auf Island und in Kanada auch gespiegelt. Im [Rundentest](../../game/tests/forks.gd) fahren fünf Gegner auf jeder der 14 Streckenvarianten ohne Hindernisse.
- [Geysire](../../game/tests/hazards.gd) lösen beim Ausbruch einen Salto aus. [Vulkankugeln](../../game/tests/traffic.gd) lösen bei Kontakt auch im Sprung eine Explosion mit Rücksetzung aus. Geprüft wurden beide Kugeln und die Dachhöhen aller elf Modelle. Zwei lokale Netzwerkprozesse bestätigten beide Ereignisse und dieselbe Zielreihenfolge.
- Die 89 Python-Tests und die Prüfung der sieben Minikarten bestanden. Das lokale Testarchiv enthält 927 geprüfte Einträge. Spieldaten und Aufzeichnungen bleiben lokal.
