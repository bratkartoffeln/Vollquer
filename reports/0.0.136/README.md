# 0.0.136 · Brückenanfahrt und Geysire

## Island im normalen und gespiegelten Kurs

Beim [Geysirtest](../../game/tests/strikes.gd) steht der Schulbus jeweils am Ort des Ausbruchs. Im letzten ruhigen Schritt bleibt er unbehelligt. Im ersten aktiven Schritt muss die Kollisionserkennung des Spiels den Salto auslösen. Der Test rief dafür bisher direkt die Saltofunktion auf. An allen fünf Stellen drehen sich Spieler und Gegner kopfüber und landen ohne Explosion.

Beim [Sprung über den Vulkan](../../game/tests/jumps.gd) landet der Bus auf freier Flugbahn. Für jede der beiden aufsteigenden Kugeln gibt es eine eigene Anfahrt. Alle vier Treffer führten zur Explosion in der Luft und zur Rückkehr auf die Fahrbahn. Der [Kontakttest](../../game/tests/traffic.gd) prüft zusätzlich die Dachhöhe aller elf Fahrzeugmodelle und die Reaktion eines Gegners.

## Moosejaw Falls

Bei Schräglage verschob sich der Ausgangspunkt der [Leitplankenprüfung](../../game/tracks/drive.gd) seitlich gegenüber den Radmessungen. Nun verwenden beide dieselbe senkrechte Projektion und denselben [Messzeitpunkt](../../game/tracks/flight.gd). Nach einem Stoß verschiebt sich auch der Bezugspunkt für die nächste Bewegung um den vollen Abstand zur Bande.

Beim Wechsel auf engere Messpunkte kann sich die mittlere Straßenhöhe sprunghaft ändern. Die [Federung](../../game/drive/kiesel.gd) berücksichtigt die neue Höhe bei vier Radkontakten innerhalb des Federwegs. Nach der Bewegung übernimmt sie die berechnete Vertikalgeschwindigkeit, sofern keine Karosseriekollision dazwischenkam. So wird die Höhenkorrektur selbst nicht zum Absprungimpuls. Bei größeren Abweichungen bleibt die Dämpfung an den Achsen aktiv.

### Vergleich mit der Windows-Aufzeichnung

Der separate Brückenversuch in [0.0.135](../0.0.135/README.md) unterschätzte die Beschleunigung des Busses. Aus der Geschwindigkeitsänderung längs der Fahrzeugachse ergeben sich nach Abzug der Hangbeschleunigung rund 46 m/s². Für den neuen Vergleich startet der Bus an der Straßenneigung mit voller Zugkraft an der Haftgrenze und einem Seitenhaftungsfaktor von 1,3. Antriebskraft und Fahrstufe sind aus der Bewegung geschätzt. Beide Versionen wurden mit denselben Startbedingungen neu gemessen.

Bei 19 sich überlappenden Anfahrten in den Abschnitten 75 bis 77 wurden die Positionen nach sechs und zwölf Bewegungsschritten zu je 1/72 Sekunde verglichen. Die Werte beziehen sich auf je 38 Messpunkte pro Physikrate. Gemessen wurde nach der Korrektur des Bandenkontakts.

| Abweichung in cm | 72 Hz bisher | 72 Hz neu | 120 Hz bisher | 120 Hz neu |
|---|---:|---:|---:|---:|
| Absoluter Höhenfehler im Mittel | 15,27 | 1,50 | 15,82 | 1,36 |
| Größter Höhenfehler | 32,95 | 16,83 | 34,73 | 12,73 |
| Horizontaler Abstand im Mittel | 3,86 | 1,07 | 4,73 | 1,86 |
| Größter horizontaler Abstand | 24,64 | 24,53 | 11,67 | 5,35 |

Der [dauerhafte Test](../../game/tests/crests.gd) prüft eine der 19 Anfahrten mit Wechsel der Messfläche und seitlichem Abprall. Bei beiden Physikraten liegt der Höhenfehler an beiden Prüfpunkten unter einem Millimeter. Einzelne andere Anfahrten weichen noch deutlich stärker ab. Der Vergleich beschreibt kurze Fahrten auf dieser Brücke und erlaubt keine Aussage zur Genauigkeit einer ganzen Runde.

## Lokale Prüfung

31 Godot-Testreihen und 89 Python-Tests bestanden. Das Testarchiv enthält 914 mit dem lokalen Projekt verglichene Einträge. Die sieben Minikarten stimmen mit den lokalen Streckendaten überein. Originaldaten, vollständige Aufzeichnungen und Testpakete bleiben lokal.
