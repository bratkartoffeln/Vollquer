# 0.0.178 · Lenken an der Schanzenkante

In Cape Thor wechselt beim seitlichen Absprung die Richtung des Reifenschlupfs. Ein Physikschritt in Godot kann Teile zweier Bewegungsschritte des Originals enthalten. Bei gelenkten Rampenfahrten mit rollenden Rädern berechnet das Spiel deshalb für beide Teile die Reifenkräfte und die Drehung getrennt. Jolt erhält die zeitlich gemittelte Geschwindigkeit für den Weg. Der nächste Schritt beginnt mit der tatsächlichen Endgeschwindigkeit.

## Vergleich mit der Windows-Fahrt

Der Test in `game/tests/rival_jumps.gd` fährt mit Monster und den Motor- und Haftwerten des aufgezeichneten Gegners. Er prüft die Positionen nach den Originalschritten 10, 12, 59 und 67 aus [0.0.176](../0.0.176/README.md). Die gespiegelte Fahrt nutzt dieselben gespiegelten Referenzpunkte.

| Größter Abstand | Vorher bei 120 Hz | Jetzt bei 120 Hz | Kontrolle bei 72 Hz |
|---|---:|---:|---:|
| Normal | 93,856 mm | 3,838 mm | 0,397 mm |
| Gespiegelt | 93,887 mm | 3,836 mm | 0,518 mm |

Bei 120 Hz gilt jetzt eine Grenze von 10 mm. Mit den regulären Spielerwerten vergleicht der Test die Aufprallpunkte bei 72 und 120 Hz miteinander. Sie liegen in beiden Richtungen weniger als 5 mm auseinander. Für dieses Profil fehlt eine eigene Windows-Aufzeichnung.

Eine erste Fassung veränderte auch gerade Anfahrten. Dabei stieg der größte Aufprallfehler der ungespiegelten Anfahrten von 0,28 auf 1,21 m. Ohne Lenkeinschlag bleibt deshalb die bisherige Berechnung erhalten. Die Millimeterwerte gelten nur für den beschriebenen Sprung.
