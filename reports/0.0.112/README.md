# 0.0.112 · Absprung und erster Bodenkontakt

## Schulbus auf „Anfänger“ in Kanada

An der ersten Schanze über die Querstraße scheitert der Bus ohne Nitro und mit zu spät gezündetem Nitro am Gegenhang. Mit früherem Nitro schafft er es hinüber. Am Wasserfall gelingen beide Vergleichsfahrten. Das entspricht den sechs [Messfahrten](../../game/tests/approach.gd) in der Windows-Fassung.

Die Tabelle zeigt den waagerechten Abstand zwischen Godot und den Windows-Messpunkten. Die letzte Spalte bezieht sich auf den ersten Aufprall oder die erste Landung.

| Anfahrt | Ergebnis | Erster erfasster Flugzustand | Kontakt |
| --- | --- | ---: | ---: |
| Querstraße ohne Nitro | Absturz | 2,5 cm | 23,6 cm |
| Querstraße, spätes Nitro | Absturz | 5,3 cm | 20,3 cm |
| Querstraße, früheres Nitro | Landung | 5,9 cm | 23,4 cm |
| Querstraße, langes Nitro | Landung | 8,5 cm | 30,5 cm |
| Wasserfall ohne Nitro | Landung | 0,2 cm | 30,1 cm |
| Wasserfall mit Nitro | Landung | 58,5 cm | 47,8 cm |

Die Aufzeichnung enthält nur jeden zweiten oder dritten Windows-Schritt. Bei drei Fahrten lagen zwischen dem letzten angetriebenen Schritt und der ersten Aufnahme im Flug bereits 1/72 Sekunde. Das lässt sich aus der unveränderten Geschwindigkeit, der Fahrzeugneigung und dem zurückgelegten Weg ermitteln. Bei der schnellsten Fahrt über die Querstraße sind das 81 cm. Der Rückgang von knapp 90 auf 8,5 cm Abweichung gegenüber [0.0.111](../0.0.111/README.md) erklärt sich hier überwiegend durch den korrigierten Messzeitpunkt.

## Ablauf am Übergang

Die Windows-Fassung prüft die Bodenhöhe, bewegt den Wagen bei `0x42286b` und setzt anschließend bei `0x42288f` den Flugzustand. Beim Übergang hatte die [Bodenprüfung](../../game/tracks/flight.gd) die Schwerkraft bereits für den letzten angetriebenen Schritt berücksichtigt. Die zusätzliche Änderung der Fallrate um 0,2 entfällt. Mit den aufgezeichneten Bewegungsdaten stimmen bei fünf Fahrten Höhe und Fallrate auf drei Nachkommastellen in den Einheiten des Spiels überein. Beim Wasserfall mit Nitro fehlt ein Zwischenwert an der Kante.

In [Godot](../../game/tracks/drive.gd) beginnt der Flug auf allen drei Achsen am selben Messzeitpunkt. Die Restzeit bis zum Ende des vorigen Physikschritts zählt zur Flugbahn. Bewegung und Eingaben setzen beim Wechsel von Jolt zur Flugberechnung einen Schritt früher ein. Beim Ausrollen gilt die bisherige Motorbremskraft bis zur nächsten Aktualisierung mit 36 Hz.

In Österreich kann das Heck die Felskante treffen, während beide vorderen Messpunkte schon über der oberen Straße liegen. Die Kennungen der vier Messpunkte waren in einer Windows-Fahrt 110, 110, 14 und 14. Bei solchen Übergängen ohne untere Straße prüft Godot den Kontakt vor der nächsten waagerechten Bewegung.

## Prüfungen und Grenzen

- Bei 25 Anfahrten nach dem Loslassen des Gaspedals, jeweils normal und gespiegelt, betrugen die größten Abweichungen 0,275 m/s im Tempo, 0,606 m am Absprung und 0,919 m beim ersten Kontakt.
- Der [Rampentest](../../game/tests/jumps.gd) umfasst elf Fahrzeuge, elf Schanzen und beide Richtungen. Bei 50 m/s im hohen Gang mit Gas gelangen alle 242 geraden Sprünge. Bei 43 m/s mit Gas in zwei Gängen waren 46 von 484 Versuchen zu kurz, beim Ausrollen 142 von 242.
- In der Karibik startet der Coop im niedrigen Gang acht Meter vor der zweiten Kante mit 43 m/s. Auf der ungespiegelten Strecke landet er bei 120 Hz knapp und fällt bei 72 Hz ins Wasser. Beim Abheben beträgt der Unterschied rund 0,23 m/s. Mit 42,9 m/s fällt er auch bei 120 Hz ins Wasser. Für diesen künstlichen Grenzfall fehlt eine Windows-Messfahrt. Das Spiel läuft mit 120 Hz.
- [Geysire](../../game/tests/hazards.gd) lösen beim Ausbruch einen Salto mit anschließender Landung aus. Ein Treffer durch eine der beiden [Vulkankugeln](../../game/tests/traffic.gd) über dem Krater löst auch im Flug eine Explosion mit Rücksetzung aus. Beide Prüfungen liefen mit der geänderten Flugberechnung.
- Beim [Rundentest](../../game/tests/rival_clock.gd) erreichten alle fünf Gegner auf allen sieben Strecken bei 30, 72 und 120 Hz das Ziel. Ohne Spieler und Hindernisse gab es je Durchlauf eine Rücksetzung in der Karibik.
- 89 Python-Tests bestanden. Alle 914 Einträge des lokalen Archivs und die sieben Minikarten wurden geprüft. Originaldaten und Messaufnahmen bleiben lokal.
