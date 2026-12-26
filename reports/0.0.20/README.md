# 0.0.20 · Absturzstellen auf sieben Strecken

Geprüft wurde der Stand von 0.0.19. Die Fahrphysik und die Kollisionsflächen sind unverändert. Die lokal erzeugte Karte `build/strecken/absturz/index.html` zeigt alle 391 Kanten ohne nachgewiesene Bande am Mittelpunkt. Klicke auf einen Punkt für die Messwerte, die zugehörige PLC-Nummer und den Rücksetzpunkt. Die Streckenkoordinaten, die Karte und die Messdateien bleiben lokal.

## Wo das Auto abstürzen kann

Die Entfernungen sind Projektionen auf die importierte Hauptroute in Normalrichtung. Für Abzweigungen, übereinanderliegende Straßen und abgesetzte Flächen zeigt die Karte die genaue XYZ-Position. Eine Kante ist ein einzelner Rand eines Fahrbahndreiecks. Mehrere Kanten können zu einer einzigen gefährlichen Kurve gehören. Die Entfernungsbereiche fassen benachbarte Messstellen zusammen. Innerhalb eines Bereichs sind Lücken möglich.

| Strecke | Geprüfte Kanten | Ohne Bande am Messpunkt | Mit Absturz | Davon an Typ 80 oder 90 | Auffällige Stellen ab Start |
|---|---:|---:|---:|---:|---|
| Moosejaw Falls | 456 | 82 | 31 | 8 | 172 m rechts, 251 m links, 472–570 m, 1.166–1.221 m |
| Gold Rush | 374 | 45 | 33 | 14 | 28 m rechts, 36 m links, 944–1.085 m |
| Snake Island | 492 | 29 | 21 | 1 | 1.627–1.638 m rechts, 1.913–1.941 m |
| Lost Ruins | 469 | 21 | 14 | 2 | 536–570 m auf beiden Seiten, 1.434 m |
| Yodel Peaks | 533 | 58 | 45 | 33 | 120–130 m, 225–262 m, 2.400–2.452 m |
| Cape Thor | 401 | 43 | 35 | 16 | 52–53 m auf beiden Seiten, 964–1.096 m, 1.439–1.508 m |
| Tokyo Bullet | 559 | 113 | 106 | 47 | 7 und 20 m rechts, 2.650–2.876 m, 2.972–3.172 m |
| Gesamt | 3.284 | 391 | 285 | 121 | |

### Fahrten vom regulären Start

Der Schulbus fährt mit Vollgas und automatischer Lenkung über die normalen Eingabeaktionen. In Kanada führt volles Rechtslenken ab 157 m bei etwa 171 m zum letzten Radkontakt. Der nächste Rand liegt bei 172 m. Derselbe Lenkeinschlag ab 145 m blieb bis zum Ende dieser kurzen Kontrollfahrt ohne Explosion. Mit vollem Linkslenken ab 220 m ging bei 249 m der Kontakt verloren. In Tokio reichte Rechtslenken ab dem Start. Nach ungefähr 9 m verlor der Bus den Kontakt. In allen drei Fällen explodierte er einmal und stand anschließend wieder auf vier Rädern. Als Gegenprobe fuhr der Testfahrer in Kanada entlang der Rennlinie eine ganze Runde mit zwei Sprüngen ohne Explosion.

### Systematische Prüfung der Kanten

Die [Godot-Probe](../../game/tests/edges.gd) ermittelt die Ränder der tatsächlich geladenen Kollisionsdreiecke. Ein horizontaler Strahl 55 cm über jeder Kantenmitte prüft die Bande. Coop und School Bus fahren mit 72 km/h Anfangsgeschwindigkeit aus 5,5 m Abstand ohne Gas oder Lenkung auf die Kante zu. An den 2.893 Kanten mit Bande wird rechtwinklig getestet, sonst zusätzlich in beiden 45°-Richtungen. Bewegliche Gefahren sind abgeschaltet. Gewertet werden nur Anfahrten mit anfangs mindestens drei Radkontakten, Überquerung der getesteten Kante und einer vom Spiel gemeldeten Absturzexplosion mit letztem Kontakt weniger als 6 m vom Messpunkt entfernt.

Von 8.132 Versuchen führten 1.423 zu dieser Art Absturz. Bei allen 1.423 war der Wagen 145 Physikschritte nach der Explosion sichtbar, hatte mindestens zwei Radkontakte und war genau einmal explodiert. 269 der 285 Kanten waren für beide Fahrzeuge betroffen. Keine der 2.893 am Mittelpunkt gesicherten Kanten erfüllte bei der rechtwinkligen Anfahrt das Absturzkriterium.

77 weitere ungeschützte Kanten ergaben unter anderem Landungen, Sprunghilfen oder Bandenkontakte. An 29 Kanten gelang keine eindeutige Anfahrt oder Auswertung. Es gab 347 Einzelversuche ohne geeigneten Start, 50 verfehlte Kanten, 58 Zeitüberschreitungen und drei räumlich nicht sicher zuordenbare Explosionen. Ein negativer Test schließt einen Absturz bei anderen Geschwindigkeiten, Fahrzeugen, Anfahrwinkeln oder nach einer Kollision nicht aus. Die kurzen Prüfungen belegen auch nicht, dass jede einzelne abgesetzte Fläche vom Start aus erreichbar ist.

## Welche Regeln aus dem Original ableitbar sind

Die Befunde beziehen sich auf die bereitgestellte deutsche Windows-Version. Die Adressen dienen zum Wiederfinden in genau dieser Fassung.

1. **Vier Untergrundabfragen.** Die Abfrage ab `0x412e70` liefert bei fehlender Fläche −1, sonst die Oberflächenkennung aus dem oberen Teil des Dreiecksflags. Bei `0x42523b` und nach einer weiteren Abfrage bei `0x42563c` setzen vier negative Befunde gemeinsam das Explosionssignal. Einzelne fehlende Befunde können durch gespeicherte Werte ersetzt werden. Bei vier Kennungen über 40 läuft ein Zähler, solange ein zusätzlicher Fahrzeugzustand inaktiv ist. Beim sechsten aufeinanderfolgenden Durchlauf wird die Explosion angefordert. Der Zähler wird zurückgesetzt, wenn die Bedingung entfällt. Die genaue Zeit in Sekunden ist damit noch nicht belegt.
2. **Begrenzungen und Ebenen.** Bei `0x424ec3` bis `0x425041` aktivieren unter anderem 80 und 90 eine Kontaktbehandlung. Die Werte 10 bis 19 setzen einen Zustand, den 0 bis 9 unter einer Höhenbedingung aufheben. Dieser Zustand beeinflusst unter anderem 110 und 131. Bei `0x423b90` spielt er auch für bestimmte Landungen eine Rolle. Die Bedeutung als Ebenenwechsel ist eine Arbeitshypothese. Godot baut aktuell bei seitlich ausgerichteten Kanten mit Nachbarcode ab 78 eine Bande. Schräge und quer verlaufende Kanten bleiben oft offen. An 121 bestätigten Absturzkanten grenzt mindestens eine SRF-Fläche mit 80 oder 90 an. Das sind Prüfkandidaten für fehlende Begrenzungen. Ob jede davon im Original das Auto zurückhält, ist offen.
3. **Rückkehr auf die Strecke.** Die Routine bei `0x435880` sucht auf der Hauptroute zwei Einträge weiter und fällt am Ende auf den ersten Eintrag zurück. Sie berücksichtigt eine eigene Tabelle für Nebenwege. Ab `0x435a66` gehen alle drei Eckpunkte jeder Abschnittsfläche mit Kennung unter 40 in ein arithmetisches Mittel ein. Gemeinsame Eckpunkte zählen mehrfach. Es folgt eine Bodenabfrage mit einem zweiten Versuch 20 Originaleinheiten weiter in negativer X-Richtung. Im Godot-Maßstab entspricht das 90 cm. Die weiße Raute auf der Karte berechnet ein Vergleichsziel aus dem Abschnitt der Kante und der rekonstruierten Hauptroute. Die genaue Originalroute im Moment des Absturzes kann abweichen. Violett zeigt das tatsächlich gewählte Godot-Ziel.
4. **Rundenprüfung.** Bei `0x425188` prüft das Original nacheinander den Eintritt ins zweite, dritte und vierte Viertel der Abschnittsliste. Bei `0x424965` werden der erreichte Zustand und der letzte Abschnitt geprüft. Das ist eine Grundlage für eine robustere Rundenprüfung bei Abkürzungen und Rücksetzungen.

Für 1.353 Ausgangsabschnitte der Hauptrouten wurde das Vergleichsziel im Basisprojekt und im konvertierten Godot-Projekt geprüft. 1.347 Abfragen trafen direkt Fahrbahn auf der erwarteten Höhe. In Tokio lagen bei den Zielabschnitten 24, 31, 57, 203 und 204 weitere Flächen darüber. Ein zweiter Strahl unterhalb der oberen Fahrbahn bestätigte jeweils die untere Ebene. Bei PLC 234 in Österreich reichte auch der seitlich versetzte Versuch für einen sicheren Treffer innerhalb von 3 m Höhendifferenz nicht aus. Dort reichen die berücksichtigten Eckhöhen von etwa −14,9 bis −7,0 m. Die aktuelle Rücksetzung sollte an solchen Stellen als Rückfallmöglichkeit erhalten bleiben.

## Wiederholen

Vorausgesetzt sind der vorhandene lokale Import in `build/strecken` und der entpackte Originalordner in `build/ignition/Original`. Der Bericht verwendet Godot 4.8, Jolt und 120 Physikschritte pro Sekunde.

```sh
python3 tools/check_edges.py --godot /pfad/zu/godot
godot --headless --path game --fixed-fps 15 --script tests/edges.gd -- --drives
godot --headless --path game --fixed-fps 15 --script tests/crests.gd
python3 -m unittest discover -s tests
```

Der [Auswerter](../../tools/check_edges.py) verbindet die Fahrten anhand der dreidimensionalen Kanten mit den SRF- und MSH-Daten. Ohne `--godot` verwendet er die vorhandenen Messdateien. Die [Kartenvorlage](../../tools/edges.html) wird mit lokalen Daten gefüllt und benötigt keine Netzwerkverbindung. Die sieben Strecken und alle fünf Filter wurden in Firefox geprüft.
