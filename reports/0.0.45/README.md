# 0.0.45 · Bremsen in der Kurve

Halte bei der Anfahrt auf die erste Rechtskurve in Kanada kurz nach dem Einlenken die Bremse gedrückt. Der Wagen rutscht in seiner bisherigen Bewegungsrichtung weiter. Die Karosserie dreht sich dabei. Mit weiter gehaltener Bremse schaltet die Automatik bei niedrigem Vorwärtstempo auf Rückwärtsfahrt.

## Was aus der Windows-Fassung stammt

- Die [Fahrphysik](../../game/tracks/handling.gd) berechnet die Längs- und Seitenkräfte ab `0x40e560`. Die Cosinuswerte von Steigung und Querneigung verringern die Radlast. Bei rollenden Rädern wird zuerst die Karosserie gedreht, dann wirken Antrieb und Hangkräfte. Anschließend wird die Querbewegung entsprechend der verfügbaren Haftung abgebaut.
- Bei blockierten Rädern ergibt sich die Zieldrehgeschwindigkeit aus der seitlichen Bewegung vor der Drehung. Die Bremse wirkt gegen die bisherige Bewegungsrichtung. Steigung und Querhang wirken auch bei blockierten Rädern weiter. Auf Flächen mit einem Belagwert bis 0,4 vervierfacht sich der Einfluss des Gefälles.
- Die [Bodenabfrage](../../game/tracks/flight.gd) berechnet die Neigung aus denselben vier Messpunkten wie beim Sprung. Eine Felsfläche oder eine zu weit entfernte Fahrbahn unter einem Messpunkt soll das Auto nicht zur Seite kippen. Als Ersatzhöhe dient in der Bodenfahrt hier die Höhe des Wagenbodens.
- Die [Automatik](../../game/drive/kiesel.gd) prüft den Übergang in den Rückwärtsgang im Takt der Eingaben bei 36 Hz. Die Schwelle bei `0x44224a` liegt bei 2 m/s entlang der Karosserie. Solange der Wagen nach dem Wechsel noch vorwärts rollt, nähert sich die Zugkraft je Eingabeschritt um ein Fünftel dem Wert −25.000 an. Dieser Wert steht bei `0x442a50`. Die frühere Umsetzung verwendete −100.000.

## Messungen

Die Testfahrten liefen in einer eigenen Wine-Kopie des hochgeladenen deutschen Spiels, im Profi-Zeitrennen auf Moosejaw Falls. Der [Bremsversuch](../../game/tests/braking.gd) prüft zwei unterschiedliche Dinge.

Zuerst fährt die spielbare Godot-Szene ab dem in Windows gemessenen Bremsbeginn mit denselben Tasteneingaben weiter. Es gibt keine nachträgliche Positionskorrektur. Die Tabelle zeigt die Abweichung am Ende der jeweils knapp 1,2 Sekunden langen Fahrt und den Zeitpunkt, zu dem die Rückwärtsfahrt gewählt wird. Die Windows-Zeitpunkte sind auf den nächsten Godot-Physikschritt gerundet.

| Wagen | Position am Ende | Richtung am Ende | Rückwärtsgang Windows / Godot bei 120 Hz |
|---|---:|---:|---:|
| School Bus | 0,413 m | 1,11° | 68 / 67 |
| Monster | 0,265 m | 1,22° | 82 / 84 |

Dann prüft der Test die Kraftrechnung getrennt. Hierfür werden der Anfangszustand, der gemessene Lenkwinkel und die aktuelle Zugkraft je Intervall vorgegeben. Die Neigung wird zwischen den beiden Aufzeichnungen interpoliert. Die Zahl der 72-Hz-Schritte ist aus Weg und Geschwindigkeiten abgeleitet. Von 225 Intervallen zwischen Sekunde 2 und 5,2 hatten 218 zwei Schritte und sieben drei Schritte. In 44 Intervallen blockierten die Räder. Die größte Abweichung der Geschwindigkeit betrug 0,000073 m/s, die der Drehgeschwindigkeit 0,000013 rad/s. Sechs Fälle sind als fester Test hinterlegt.

Die Einzelwerte gelten für die isolierte Rechnung. In der laufenden Godot-Szene arbeitet Jolt mit 120 Hz. Die Federung, die Abtastzeitpunkte und die Position der Messpunkte beeinflussen den weiteren Verlauf. Die Ergebnisse lassen sich deshalb nicht auf eine komplette Runde übertragen.

## Weitere Prüfungen

- 63 Python-Tests sowie Godot-Tests zu Reifen, Antrieb, Kuppen, Flug, Landung, Wasser, Gegnern, Kontakten und Hindernissen. Alle elf Fahrzeuge durchfuhren die erste kanadische Testkurve ohne Berührung.
- An den kanadischen Streckenrändern gab es 14 Abstürze, alle an offenen Kanten. Sieben Versuche blieben dort unentschieden. Von 413 Versuchen an geschützten Kanten trafen 395 die Bande, sechs verfehlten sie und zwölf hatten keine Startposition.
- Im gerenderten Test blieben Minikarte und Bremsspuren sichtbar. Die Spieldaten, die vollständigen Messreihen und die konvertierten Fassungen bleiben lokal.
