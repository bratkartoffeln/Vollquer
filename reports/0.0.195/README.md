# Gold Rush – Reihenfolge von Effekten und Bewegung

Der [vorige Vergleich](../0.0.194/README.md) prüfte die Bewegungsbahnen und die Effekte am selben vorgegebenen Wegpunkt. Die übergeordnete Schleife der deutschen Windows-Version ruft bei 0x4177d2 zuerst die Effekte auf. Erst bei 0x417830 verändert sie die Objektpositionen. Bei mehreren Effektschritten im selben Bild bleiben die Quellen deshalb am vorherigen Punkt. Mit der neuen zeitlichen Zuordnung änderten sich im Vergleich bei 28 ms alle 242 Wurfpositionen.

## Zwei Uhren

- Die [Rennlogik](../../game/tracks/competition.gd) verarbeitet das erste Bild bereits beim Laden. Bei 3 Sekunden Ladezeit gibt 0x420c3d für die Effekte höchstens 300 ms frei. Das entspricht 10 vollständigen Schritten und einem Rest von 0,8. Die Ampel und die Bewegungsbahnen verwenden die längere Zeit.
- Der [Effekttakt](../../game/tracks/weather.gd) berücksichtigt die unterschiedlichen Schleifenbedingungen. 0x4177df wiederholt den Durchlauf bei einem Rest größer als eins. Die Bahn läuft bei 0x41781d bereits ab eins weiter. Bei ganzen Millisekunden wird wie unter Windows zuerst mit 0,036 multipliziert. Bei 3.000 ms liegt das Ergebnis knapp unter 108. Die erste Gruppe von Effekten entsteht am Ursprung, die folgende an Punkt 107.
- Beim Wechsel auf Grün hält [Drive](../../game/tracks/drive.gd) den zuletzt verarbeiteten Bahnpunkt fest. Nach 3 Sekunden Ladezeit war das bei 28 ms Bildabstand Punkt 199, bei 40 ms Punkt 198. Die Effekte standen gleichzeitig bei Schritt 103 bzw. 102.
- Für feinere Physikschritte, Zeitkorrekturen im Netzwerk und große Zeitsprünge verwendet Godot die absolute Zeit. Die Zwischenbilder der Modelle bleiben interpoliert. Die Mindestdauer von 1,5 Sekunden für die sichtbare Startampel bleibt erhalten.

## Prüfung

Für die lokale Messung liefen die Zeitberechnung ab 0x420b60, die beiden Schleifen ab 0x4176a8 und die POS-Routinen mit den lokalen PLC- und POS-Dateien. Am Eintritt in 0x434100 wurden die drei Quellpositionen erfasst. Der Reset der Rennuhr im ersten Bild ab 200 Startschritten wurde vorgegeben. Die Grafik und unabhängige Fahrzeugaufrufe liefen dabei nicht mit.

| Ladezeit | Bildabstände | Geprüfte Effektschritte | Abweichende Quellpositionen |
|---|---|---:|---:|
| Ohne Startampel | 28, 40 und 50 ms | 3.603 | 0 |
| 3 Sekunden mit Startampel | 28 und 40 ms | 2.402 | 0 |

Jede Reihe umfasst die ersten 1.201 Effektschritte. Bei 28 ms ohne Ampel wurden zusätzlich die Auspuff- und Sturmaufrufe mit Startwert 1988 und beiden Rauchoptionen nachgespielt. Zufallszustände, aktive Trümmer und 122 bzw. 120 Wurfpositionen stimmten überein. Dabei wird wie in [0.0.193](../0.0.193/README.md) die erfolgreiche Zuteilung von Effektplätzen angenommen. Ein vollständiges Rennen einschließlich der Kontakte mit allen Gegnern bleibt separat zu prüfen.

[traffic.gd](../../game/tests/traffic.gd) prüft den ersten Wurf bei 36 und 120 Hz, die Ladezeit und beide Haltepunkte bei Grün. Der lokale Netzwerktest auf Island prüft Salto, Explosion und Zielreihenfolge mit zwei Godot-Prozessen. Originaldaten und vollständige Messreihen bleiben lokal.
