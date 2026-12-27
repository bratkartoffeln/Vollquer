# Bewegliche Hindernisse am Ende der Bahn

Ein Objekt konnte einen Physikschritt zu lange am Endpunkt seiner Bahn stehen. Durch die Addition vieler kleiner Zeitschritte lag die berechnete Phase knapp unter dem vollen Umlauf. Bei weit auseinanderliegenden Endpunkten betraf das auch die Position der Kontaktfläche.

[Moving](../../game/tracks/moving.gd) rundet jetzt vor der Restwertbildung Phasen mit weniger als einem Millionstel Schritt Abstand zur nächsten Ganzzahl. Bei 36 Hz entspricht das knapp 28 Nanosekunden. Die [Rauchquellen](../../game/tracks/mist.gd) verwenden dieselbe Berechnung. Zwischen den Wegpunkten bleibt die Bewegung interpoliert. Vom letzten Punkt aus wartet das Objekt wie bisher bis zum Bahnwechsel.

## Vergleich auf sieben Strecken

Aus den lokalen PLC- und POS-Dateien wurden die Objektursprünge und Bahnen in die isolierten Windows-Routinen für die Differenzbildung und Bewegung geladen (0x435650 und 0x435710). Die Aktualisierung der Grafik bei 0x446fd0 wurde übersprungen. Für jede der 73 Bahnen wurden zwei Umläufe ausgewertet. Die 120-Hz-Reihe enthält nur Zeitpunkte, die genau auf einen 36-Hz-Schritt fallen.

| Zeit in Godot | Positionen | Vorher über 1 mm | Größter Abstand vorher | Nachher über 1 mm |
|---|---:|---:|---:|---:|
| Schritt geteilt durch 36 | 44.894 | 0 | 0,0683 mm | 0 |
| Aufsummiert bei 36 Hz | 44.894 | 35 | 155,86 m | 0 |
| Aufsummiert bei 120 Hz | 14.949 | 17 | 377,57 m | 0 |

Nach der Änderung blieb die größte Abweichung in jeder Reihe unter 0,07 mm. Der [Regressionstest](../../game/tests/hazards.gd) prüft drei Umläufe bei beiden Physikraten sowie die Position kurz vor und nach dem Bahnwechsel. Er meldete in 0.0.193 insgesamt 108 fehlgeschlagene Prüfungen am Bahnanfang und in 0.0.194 keine.

## Gold Rush

Für den [Effektvergleich](../0.0.193/README.md) lieferten diesmal die Windows-Routinen die Koordinaten der beiden Auspuffquellen und des Wirbelsturms. Bei jeweils 1.201 Schritten mit und ohne Rauch stimmten alle drei Quellpositionen in ganzzahligen Karteneinheiten, die Zufallszustände, die Anzahl aktiver Trümmer und alle 242 Wurfpositionen überein.

Die Schritte wurden im Vergleich vorgegeben. Die zeitliche Abfolge eines vollständigen Rennens mit Gegnern und die gerenderte Darstellung sind damit weiter offen. Originaldaten und vollständige Messreihen bleiben lokal.
