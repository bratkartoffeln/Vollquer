# 0.0.167 · Rückprall auf steilen Abfahrten

## Messfahrt in Lost Ruins

Im lokalen Windows-Einzelrennen mit dem Schulbus fuhr Smoke als Gegner auf Startplatz vier. Die vier Messpunkte stimmen mit den aus dem Fahrzeugmodell berechneten Abständen überein. Bei 134 km/h reichen die hinteren Messpunkte rund 6,85 m hinter den Modellursprung. Dadurch wirkt sich die Höhe der Straße hinter dem Lkw noch auf ihn aus, wenn die Vorderachse bereits im Tal ist.

Der erste aufgezeichnete Flug liegt vor der Gabelung. In allen drei Runden nahm Smoke anschließend den steilen Nebenweg. Für die drei Stufen auf der anderen Route fehlt weiterhin eine direkte Windows-Messung mit diesem Fahrzeug. Der in [0.0.166](../0.0.166/README.md) beschriebene Abstand der Reifen an diesen Stufen bleibt unverändert.

## Ursache und Änderung

Auf dem Nebenweg lag die Straße unter der Fahrzeugmitte in der ersten Runde 75,6 cm unter der mittleren Höhe der vier Messpunkte. Damit überschritt die Differenz die bisherige Grenze von 73,5 cm. Godot erkannte die Landung vier Schritte zu spät. Im Spielertest kam der Lkw dabei fast zum Stillstand.

Die [Landungsprüfung](../../game/tracks/flight.gd) sucht bei einer Abfahrt bis knapp unter den tiefsten Messpunkt. Für die zusätzliche Reichweite müssen alle vier Punkte auf gewöhnlicher Fahrbahn liegen. Die Straße unter der Mitte muss innerhalb der gemessenen Höhen liegen, zu einem der erfassten Abschnitte gehören und weniger als 12 cm vom Höhenraster abweichen. Die obere Ebene ist ausgenommen. Die Prüfung auf tragende Fahrbahn links und rechts bleibt bestehen.

Beim [Rückprall](../../game/drive/kiesel.gd) behalten die Radmessungen die zusätzliche Reichweite. Spieler und Gegner verwenden das Mittel der vier Höhen, solange es in Reichweite bleibt. Beim erneuten [Abheben](../../game/tracks/drive.gd) nimmt das Spielerfahrzeug die gemessene Neigung mit.

## Vergleich der Landungen

Der [Fahrtest](../../game/tests/crests.gd) startet die Spielerphysik mit dem jeweiligen Flugzustand des Windows-Gegners. Die erste Landung wird aus den aufgezeichneten Positionen, dem letzten Wegstück und der gespeicherten mittleren Bodenhöhe bestimmt. Die Zeiten sind in Schritten zu 1/72 Sekunde angegeben. Die erste Spalte mit Schrittzahlen zählt ab Messbeginn, die weiteren ab dem ersten Kontakt.

| Messbeginn | Erster Kontakt | Zweiter Kontakt Windows | Godot 72 Hz | Godot 120 Hz | Größter Höhenfehler beim zweiten Kontakt |
| --- | ---: | ---: | ---: | ---: | ---: |
| 26,732 s | 29 | 29 | 29 | 28,6 | 19,4 mm |
| 31,370 s | 13 | 40 | 39 | 39,8 | 40,2 mm |
| 108,503 s | 13 | 43 | 43 | 42,8 | 14,0 mm |
| 184,567 s | 12 | 40 | 39 | 39,0 | 39,3 mm |

In allen acht Durchläufen lag der erste Kontakt im erwarteten Schritt und weniger als einen Millimeter vom errechneten Punkt entfernt. Der zweite Kontakt kam bis zu einen Schritt früher. Die Höhenfehler beziehen sich nur auf die vertikale Position. Die Steuerung nach der Landung kann von der Fahrt des Gegners abweichen.

## Kontrollfahrten

Alle elf Modelle fuhren mit 6, 22 und 44 m/s Anfangsgeschwindigkeit über die drei Stufen im Regenwald. Die 6.996 protokollierten Schritte auf der normalen und 6.988 auf der gespiegelten Strecke stimmten mit 0.0.166 überein. Gleiches gilt für 16.671 Schritte auf den ersten 500 Metern in Kanada.

Alle 24 Godot-Prüfungen und 89 Python-Tests bestanden. Die Kuppen- und Gegnersprungtests liefen auch im bearbeitbaren Projekt erfolgreich. Alle 927 Dateien des lokalen ZIP-Archivs stimmen mit der Versionskopie überein. Die sieben Minikarten und die elf Motorprofile wurden mit den lokalen Originaldaten abgeglichen.
