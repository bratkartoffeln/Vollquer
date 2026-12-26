# 0.0.96 · Schulbus an der kanadischen Straßenkreuzung

## Was bei einem zu kurzen Sprung passiert

In der Windows-Fassung explodiert der Schulbus beim Aufsetzen auf der querenden Straße. Die anschließende Rückkehr bringt ihn auf den oberen Weg hinter der Schanze. Auf der unteren Route lässt sich die Stelle regulär durchfahren.

Für die Messung lief das Zeitrennen auf „Anfänger“ in einer separaten Wine-Kopie. Die Startmarkierungen lagen für die kurzen Versuche vor der Anfahrt und für die schnellen Versuche weiter zurück vor dem Wasserfall. Die ausführbare Datei und die Rampengeometrie blieben unverändert. Die Tabelle nennt das Tempo in Fahrtrichtung beim ersten erfassten Flugzustand. Die Messwerte bestimmen keine allgemeingültige Mindestgeschwindigkeit.

| Windows, km/h | Ergebnis | Kennungen der vier Messpunkte beim ersten erfassten Kontakt |
| ---: | --- | --- |
| 42,9 | Explosion auf der unteren Straße | 21, 21, 21, 21 |
| 52,1 | Explosion auf der unteren Straße | 21, 21, 21, 21 |
| 55,7 | Explosion auf der unteren Straße | 21, 21, 21, 21 |
| 132,2 | Explosion am Gegenhang | 110, 110, 10, 10 |
| 216,5 mit Nitro | Landung hinter der Kreuzung | 10, 10, 0, 0 |

Beim Aufsetzen prüft die Windows-Fassung ab `0x423b90` die Kennung am ersten hinteren Messpunkt. Für die Gruppe 20 bis 29 und einen gesetzten Zustand des oberen Wegs (`+0x274`) setzt sie bei `0x423bd6` den Explosionsstatus (`+0x354`). In allen drei kurzen Versuchen waren diese Bedingungen erfüllt. Beim Versuch mit 42,9 km/h lag der Bus nach der Rückkehr bei x ≈ −86,42 m und z ≈ −18,59 m auf Kennung 10. Das korrigiert die frühere Zuordnung zum unteren Weg im [Bericht 0.0.25](../0.0.25/README.md). Die Bilder des Versuchs mit 52,1 km/h liegen lokal unter `build/Klassik-Godot-096-Pruefung/`.

## Vergleich mit Godot

Bei eigenständigen Fahrten vom regulären Start mit dem Motorprofil für ein Fahrzeug erreichte der Bus die Schanze mit 128,2 km/h ohne Nitro und 214,3 km/h mit Nitro. Im ersten Fall traf er den Gegenhang, im zweiten landete er auf dem oberen Weg. Die Lenkbewegungen und Anfahrten unterscheiden sich zwischen den Fassungen. Die Simulation entscheidet anhand der Flugbahn und der Kontaktflächen. Eine besondere Nitrobedingung wurde nicht eingebaut.

Der [Anfahrttest](../../game/tests/approach.gd) spielt zusätzlich die aufgezeichneten Flugzustände ab. Bei 55,7 km/h erkannte Godot viermal Kennung 21 und meldete „Sprung verfehlt“. Der horizontale Abstand zum Windows-Messpunkt betrug 9,2 cm, beim Felsaufprall 41,8 cm und bei der Landung mit Nitro weniger als 1 cm. Die [Ebenentests](../../game/tests/decks.gd) prüfen die Rückkehr auf den oberen Weg und die reguläre Durchfahrt unten auf der normalen und der gespiegelten Strecke.

Am Wasserfall kam ein unabhängiger Fehler zum Vorschein. Die Karosserie konnte zwischen den 72-Hz-Messungen unter die mittlere Fahrbahnhöhe sinken. Auf schrägem Gelände begann der nächste Prüfstrahl dann schon unter der Kollisionsfläche. Die [Bodenprüfung](../../game/tracks/flight.gd) erfasst jetzt bei einer solchen Überschneidung den vollständigen Höhenbereich um den Messwert. Die zulässige Höhendifferenz, die Prüfung der seitlichen Radkontakte und die Trennung der Ebenen bleiben erhalten. Zwei Flüge aus der Windows-Fassung und der zuvor fehlgeschlagene Godot-Versuch prüfen diese Landung.

## Prüfungen

- 88 Python-Tests und 24 verschiedene Godot-Testskripte bestanden. Der Kameratest lief nach Abbruch des Sammellaufs einzeln durch.
- Bei 43 m/s Anfangstempo gab es auf allen sieben Strecken insgesamt 484 Sprungversuche mit Gas und 242 mit Gaswegnahme. 33 bzw. 127 Sprünge fielen zu kurz aus. Beide Testreihen endeten ohne Prüffehler. Dazu kamen 88 KI-Sprünge.
- 912 Archiveinträge mit dem lokalen Projekt verglichen. Die sieben Minikarten, die Fahrzeugprofile und die geprüften Geräuschdateien sind enthalten. Originaldateien, Mitschnitte und konvertierte Projekte bleiben lokal.
