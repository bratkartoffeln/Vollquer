# 0.0.166 · Landung am Gefälle

## Vergleich in Lost Ruins

In einem Einzelrennen der lokalen Windows-Fassung fuhr der Enforcer in Runde zwei und drei über die Stufen vor Streckenmeter 1020. Die Fahrzeugabmessungen an Platz vier stimmen mit dem Polizeiwagen überein. Beide Male war er beim ersten aufgezeichneten Flugzustand rund 192 km/h schnell.

Der [Gegnertest](../../game/tests/rival_jumps.gd) beginnt jeweils bei diesem Flugzustand. Die Bewegung in der Ebene ergibt sich aus dem letzten Wegstück und der Neigung, die Drehgeschwindigkeit aus zwei aufeinanderfolgenden Richtungen. Der erste Bodenkontakt liegt zwischen zwei Aufzeichnungen. Seine Position lässt sich aus dem zuletzt zurückgelegten Weg und dem gespeicherten Mittel der vier Bodenhöhen bestimmen. Der Test prüft den Zeitpunkt und den Ort des Kontakts sowie die Höhe nach einem, drei, fünf, sieben und neun weiteren Schritten bei 72 Hz.

| Fahrt | Schritte ab Messbeginn bis zum Kontakt | Größter Höhenfehler 0.0.165 | Größter Höhenfehler 0.0.166 |
| --- | ---: | ---: | ---: |
| Runde 2 ab 75,432 s | 24 | 141,0 mm | 8,2 mm |
| Runde 3 ab 131,645 s | 26 | 171,5 mm | 3,7 mm |

Beide Versionen setzen im erwarteten Schritt und weniger als einen Millimeter vom errechneten Landepunkt entfernt auf. Zuvor addierte die [Gegnersteuerung](../../game/tracks/field.gd) anschließend die Auslenkung der Federung zur Höhe der Fahrlinie. In Runde zwei stieg das Fahrzeug dadurch innerhalb eines Schrittes um fast sechs Zentimeter, obwohl es weiter sinken sollte. Bei einer Landung mit gültigen Bodenmessungen übernimmt der Wagen jetzt die bereits berechnete Höhe. Die Ausrichtung kann sich weiterhin allmählich an die Strecke anpassen. Die Lenkung und der Motor laufen nach der Landung selbständig weiter. Deshalb sind die späteren Messpunkte auch von der gefahrenen Linie abhängig.

## Spielerfahrzeug

Der [Spielertest](../../game/tests/crests.gd) wiederholt den Flug der dritten Runde mit der Spielersteuerung. Nach dem Aufsetzen sinkt der Wagen im ersten vollständigen Schritt um 8,65 cm mit 6,23 m/s. Die [Radaufhängung](../../game/drive/kiesel.gd) verglich die künftige Karosseriehöhe mit der früheren Achshöhe. So ergab sich ein scheinbarer Abstand von 26 cm bei 25 cm Federweg. Zum gleichen Zeitpunkt beträgt der Abstand nur rund 14 cm. Die zusätzliche Prüfung beim Aufsetzen setzt weiterhin vier Radkontakte und einen erreichbaren Höhenwert voraus.

Bei 72 Hz sank der Höhenfehler in diesem Schritt von 15,8 mm auf unter 0,01 mm, bei 120 Hz von 7,3 mm auf unter 0,01 mm. Beide neuen Fahrtests schlagen mit 0.0.165 fehl. Die Messfahrt stammt von einem Gegner. Sie prüft die gemeinsame Vertikalbewegung und liefert keinen direkten Vergleich der Spielereingaben.

## Grenzen des Vergleichs

Beim Lkw Smoke liegt in einer gesonderten Godot-Fahrt die Mitte der tiefsten Reifenunterkante beim rechnerischen Aufsetzen noch etwa 1,04 m über der sichtbaren Straße. Bei rund 134 km/h reichen die hinteren Messpunkte 6,85 m hinter den Modellursprung. Bei der letzten Messung im Flug lagen sie im Mittel rund 1,41 m höher als die vorderen. Der Mittelwert aller vier Punkte liegt dadurch noch über der Straße unter dem Wagen. Für diese Fahrt fehlt ein Windows-Messwert mit demselben Lkw. Die Höhe wurde hier nicht künstlich abgesenkt.

Alle elf Modelle fuhren mit 6, 22 und 44 m/s Anfangsgeschwindigkeit über die Stufen, jeweils in der normalen und gespiegelten Strecke. Die protokollierten 6.996 und 6.988 Schritte stimmen mit 0.0.165 überein, ebenso die 16.671 Schritte auf den ersten 500 Metern in Kanada. Diese Kontrollfahrten prüfen auf Nebenwirkungen. Die beiden aufgezeichneten Flugbahnen des Enforcer prüfen die Änderung selbst.

Alle 24 Godot-Prüfungen und 89 Python-Tests bestanden. Die beiden geänderten Fahrtests liefen auch im bearbeitbaren Projekt erfolgreich. Alle 927 Dateien der lokalen ZIP-Datei stimmen mit der Versionskopie überein. Die sieben Minikarten und elf Motorprofile wurden mit den lokalen Originaldaten abgeglichen.
