# 0.0.158 · Steintreffer und Bodenwellen

## Gold Rush

In einem Einzelrennen der lokalen Windows-Fassung unter Wine trafen die Gegner siebenmal lose Felsen vom Typ 152. Ein Stein bewegte sich beim ersten Treffer horizontal 5,16 m und bei einem weiteren 38,72 m. Anlaufgeschwindigkeit, Drehung des Fahrzeugs und Stoßrichtung waren unterschiedlich. Aus den Messungen ergibt sich keine feste Wurfweite.

Die [Bewegung der Felsen](../../game/tracks/moving.gd) berücksichtigt vier Details der Windows-Fassung.

- Die Prüfung der Fahrzeugumrisse gegen den Stein erfolgt wie die Bewegung des Steins mit 36 Hz. Ein früherer Kontakt an einer Ecke kann eine andere Stoßrichtung ergeben.
- Die Windows-Fassung speichert bei `0x429e5c` die horizontale Bewegung und Drehung für den nächsten Stoß. Beim Ausrollen ab `0x42a52c` setzt sie nur die laufende Flugbewegung und die sichtbare Drehung zurück. Der nächste Treffer bezieht die gespeicherten Werte ein.
- Bei `0x429f2e` liefert die ganzzahlige Aufprallgeschwindigkeit den Drehwinkel für alle drei Achsen. Dadurch überschlägt sich der Felsen auch bei einem mittigen Treffer.
- Die Berechnung ab `0x42a8e6` spiegelt nur die Bewegung in die Fläche hinein. Bei einem Stein, der die Fläche schon wieder verlässt, hatte eine zweite Spiegelung den Ruhepunkt um 8,65 m verschoben.

### Vergleich

Mit den gemessenen Startpositionen und Abfluggeschwindigkeiten lagen die sieben Endpunkte in Godot jeweils weniger als einen Millimeter vom Windows-Wert entfernt. Alle 661 aufgezeichneten Folgepositionen ließen sich in der richtigen Reihenfolge mit dieser Toleranz zuordnen. Die Aufzeichnung übersprang einzelne Schritte. Eine zeitlich vollständige Übereinstimmung vom Lenken bis zum Stillstand ist damit offen.

Der [Steintest](../../game/tests/stones.gd) berechnet für zwei aufeinanderfolgende Treffer auf denselben Felsen auch den horizontalen Abflug aus dem Kontaktwinkel, den Hebelarmen und der Bewegung vor dem Stoß. Der Test verwendet die gemessene vertikale Startgeschwindigkeit anstelle der Zufallsziehung. Bei 36 und 120 Hz, jeweils normal und gespiegelt, stimmen die beiden Ruhepositionen auf zwei Millimeter. Weitere Versuche prüfen alle elf Felsen, seitliche und mittige Bustreffer sowie die Auflage des gedrehten Modells. Die Prüfung kurzer Abpraller berücksichtigt die Schwerkraft im Aufprallschritt.

Die Masse der Felsen bleibt bei 25. Die Regeln für Hütchen und für große Felsbrocken auf vorgegebenen Bahnen bleiben erhalten.

## Unebene Fahrbahn

An der Strecke in Gold Rush konnte das Höhenraster bei einem einzelnen Messpunkt eine Wand melden. In Österreich wechselte die Höhe am Übergang zweier Fahrbahnflächen. Die [Darstellung](../../game/tracks/classic_camera.gd) verbindet die Neigungen benachbarter Dreiecke abhängig vom Abstand zu deren Kanten. Für diese Darstellung ist der Radius von 2,6 m gewählt. Übereinanderliegende Fahrbahnen bleiben getrennt. Die Steuerung, die Schwerkraft und die Berechnung des Absprungs sind unverändert.

Der Vergleich verwendet dieselben 88.375 Schritte von höchstens 20 cm auf den Mittellinien der sieben Kurse wie [0.0.157](../0.0.157/README.md). Der größte einzelne Neigungswechsel sank in Gold Rush von 17,32 auf 1,97 Grad und in Österreich von 14,47 auf 1,49 Grad. Die Zahl der Wechsel über vier Grad sank von 40 auf null. Der höchste Wert lag bei 3,75 Grad im Regenwald. Diese Stichprobe erfasst weder alle Fahrspuren noch die Bildrate.

Der [Kameratest](../../game/tests/camera.gd) prüft die kritischen Abschnitte in beiden Spiegelrichtungen, zwei übereinanderliegende Fahrbahnen und die freie Fluglage. Die Radprüfung umfasst alle elf Modelle.

## Prüfungen

89 Python-Tests und 18 Godot-Prüfungen bestanden. Sie umfassen unter anderem Steintreffer, Fahrzeugkontakte, Gegnerbewegung, Sprünge, Minikarten, Menü und geteilten Bildschirm. Das lokale ZIP wurde mit allen 927 Dateien verglichen. Die Originaldaten, die Windows-Aufzeichnung und die Testbilder bleiben lokal.
