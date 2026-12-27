# 0.0.105 · Mit Gas über die Schanze

## Auswertung der deutschen Windows-Fassung

Die lokal bereitgestellte `Blei_win.exe` wurde mit `objdump -d -Mintel -j .text` untersucht. Die Adressen gelten für diese Windows-Ausgabe. Für den Vergleich wurden die gespeicherten Zustände aus sechs Zeitfahrten des Schulbusses auf „Anfänger“ in Kanada ausgewertet.

| Stelle | Beobachtung |
| --- | --- |
| `0x422636` und `0x4226c6` | Geschwindigkeit bestimmt die Länge des Messrechtecks. Die Abfrage der Fahrbahn liefert auch die Neigung. |
| `0x422852` und `0x422862` | Die horizontale Bewegung erhält den bisherigen Flugzustand aus dem Fahrzeugdatensatz bei Offset `0x270`. |
| `0x40e590` und `0x40e9ee` | Im Flug bleibt die horizontale Geschwindigkeit ohne Kollision erhalten. Die Drehung läuft weiter. |
| `0x40e98c` und `0x40ea68` | Am Boden und im Flug verkürzen Längs- und Querneigung den zurückgelegten Weg für beide Kartenachsen getrennt. |
| `0x42286b` und `0x423ac2` | Nach der horizontalen Bewegung folgt die Höhenprüfung. Die Ruhehöhe liegt fünf Einheiten über dem Bodenmittel. |
| `0x42288f` bis `0x4228a5` | Übersteigt die Fahrzeughöhe das Bodenmittel um mehr als 30 Einheiten, setzt das Spiel den Flugzustand. Für die Unterkante bleiben 25 Einheiten oder 0,525 m. |

Aus der aktuellen Fahrzeugrichtung `(x, z)`, dem Tangens der Längsneigung `p` und dem Tangens der Querneigung `b` ergibt sich für X der Faktor `1 / sqrt(1 + (p*x + b*z)²)`. Für Z tauschen x und z die Plätze. Die Geschwindigkeit bleibt in Motoreinheiten erhalten. Für die Bewegung über einen Schritt gelten 1/72 Sekunde, 21,76 Karteneinheiten pro Meter und der Kartenmaßstab 0,045.

An 110 gespeicherten Zuständen lag der Abstand zwischen dem so berechneten Weg eines Schrittes und dem gespeicherten Weg jeweils unter 0,001 mm. Ohne die Neigung summierten sich die Einzelabweichungen auf rund 76 cm. In allen sechs Fahrten blieb der horizontale Geschwindigkeitsvektor bei den vier folgenden überprüften Flugmessungen unverändert. Dieser Vergleich prüft die Formel mit aufgezeichneten Eingaben. Die vollständigen Fahrversuche haben größere Abweichungen.

## Spielbare Fassung

[Spieler](../../game/drive/kiesel.gd) und [Gegner](../../game/tracks/field.gd) verwenden die Projektion auf der Schanze auch unter Gas. Bei der letzten Bodenbewegung des Spielers endet die Kraftwirkung an der nächsten 72-Hz-Grenze. Eine einzelne fehlende Radmessung unterbricht den Antrieb an der Kante nicht mehr. Die [Fluglogik](../../game/tracks/flight.gd) prüft den Höhenabstand jetzt auch bei noch messbarer Fahrbahn auf markierten Rampen. Das trat beim schnellen Test in Brasilien in beiden Spiegelvarianten auf.

| Schulbus, erster erfasster Flugzustand | Windows in m/s | Godot in m/s | Ergebnis in beiden Fassungen |
| --- | ---: | ---: | --- |
| Kreuzung ohne Nitro | 36,72 | 36,70 | Fels |
| Kreuzung mit spätem Nitro | 39,49 | 39,74 | Fels |
| Kreuzung mit früherem Nitro | 43,28 | 43,51 | knappe Landung |
| Kreuzung mit langem Anlauf und Nitro | 60,13 | 60,32 | Landung |
| Wasserfall ohne Nitro | 36,98 | 36,97 | Landung |
| Wasserfall mit Nitro | 59,23 | 59,01 | Landung |

Der größte Tempofehler sank von 0,82 auf 0,25 m/s. Die Position weicht noch um bis zu 0,84 m ab, die Turboladung um bis zu fünf Prozentpunkte. Godot aktualisiert den Spieler mit 120 Hz. Die Eingangszustände und Tastenfolgen bilden einzelne gemessene Anfahrten nach. Die Geschwindigkeiten sind keine allgemeingültigen Mindestwerte.

## Grenzfälle und Prüfungen

Der [Sprungtest](../../game/tests/jumps.gd) startet den Wagen acht Meter vor der Kante. Mit 50 m/s im hohen Gang gelangen alle 242 Versuche. Bei 43 m/s in beiden Gängen waren 45 von 484 Anfahrten zu kurz, zuvor 32. Davon entfielen 22 auf Österreich, 20 auf Island, zwei auf die USA und eine auf die Karibik.

Drei bisher als sichere Landung geprüfte Fälle betreffen den Coop im niedrigen Gang. Sein Motor verzögert bei diesem Starttempo. Eine getrennte Rechnung mit den importierten Streckendaten, derselben Antriebs- und Kontaktlogik und einem festen Schritt von 1/72 Sekunde ergab beim Absprung 37,39 m/s in den USA und 37,49 m/s in der Karibik. Die Tests prüfen jetzt Tempo, Fallrate und den jeweiligen Ausgang. In den USA trifft der Wagen auf der normalen und der gespiegelten Strecke den Fels. In der Karibik fällt er auf dem normalen Kurs ins Wasser und landet auf der gespiegelten Strecke knapp auf der Fahrbahn. Jeder Fehlversuch muss genau eine Explosion und eine erfolgreiche Rückkehr auslösen. Für diese künstlichen Startzustände fehlen identische Windows-Fahrten.

- [Anfahrten](../../game/tests/approach.gd) mit den sechs zusätzlichen Messfahrten, Einzelwegen aus Windows und Messpunkten knapp unter und über der Abhebegrenze. Die 25 bisherigen Anfahrten ab Gaswegnahme blieben im geprüften Bereich.
- Godot 4.8 mit vollständiger Sprungserie, 88 KI-Sprüngen, Kuppen, Verkehr, Fahrzeugkontakten und Meisterschaft.
- Fünf Gegner beendeten auf allen sieben Strecken eine Runde. Die Stichproben bei 30, 72 und 120 Hz stimmten auf jedem Kurs überein. Das prüft die zeitliche Stabilität der Godot-Fassung. Die KI-Fahrlinien unter Windows können abweichen.
- 88 Python-Tests sowie Abgleich der 914 Archiveinträge, sieben Minikarten und lokaler Klangproben. Originaldateien, Disassembly und Messreihen bleiben lokal.
