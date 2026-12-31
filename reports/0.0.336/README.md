# 0.0.336 · Wie genau fahren die Gegner in Classic und Eigen?

**Für die sieben ursprünglichen Strecken ist keine allgemeine Verschlechterung gegenüber 0.0.287 nachweisbar.** Bei gleicher Aufstellung und gleichem Takt stimmen die 2.335 Stichproben der Feldsimulation bis zum Ende der ersten Runde mit 0.0.335 überein. Alle Haupt- und Nebenlinien sind unverändert. Zwei Beobachtungen erklären, warum eine Fahrt im Spiel trotzdem anders aussehen kann.

- Seit **0.0.334** läuft die Ampel erst nach dem Laden. Damit ändert sich gegenüber manchen früheren Starts, welcher Gegner bei Grün den nächsten Befehl erhält. Ein anderer Bremseinsatz beim ersten Kontakt kann schon nach zwei Sekunden die Reihenfolge verändern. Die volle sichtbare Ampel und die Kreisblende bleiben erhalten.
- Auf **Cape Thor** konnten Gegner nach einem Bandenstoß rückwärts über die Landekante rollen und dort minutenlang über der unteren Straße rangieren. Das ist bei zwei isolierten Fahrten bereits ab **0.0.160** reproduzierbar. In 0.0.336 fallen die Wagen bei fehlender Auflage und werden nach dem Aufprall regulär zurückgesetzt. Alle drei zuvor blockierten Fahrten erreichen das Ziel.

Der Vergleich von 0.0.335 und 0.0.336 umfasst 1.792 Fahrten. Classic verbessert sich von 445 auf 448 Zieleinfahrten, in Eigen bleiben alle 448 Messzeilen bytegleich. Die Windows-Daten belegen einzelne Manöver und einige Zeitbereiche. **Für die 448 Fälle je Modus fehlen durchgehende Windows-Fahrspuren. Ihr Verlauf gegenüber dem Original bleibt ungeprüft.** Die Leistungsgrenze der KI, Lenkbefehle, Nitro, Zufallsauswahl und Streckendaten bleiben unverändert. Eigenmodus und Autobahnland verwenden die bisherige Physik.

## 1. Was sich am Original messen lässt

Der [Referenzbericht](Referenzen.md) ordnet die lokal verfügbaren Messpunkte jedem Kurs, Fahrzeug und Messverfahren zu. [Moosejaw Falls](Start.md) verfolgt den ersten Stoß bis zum Rangierbefehl. Die Tests verwenden die konvertierten lokalen Daten und die bereits im Projekt hinterlegten Windows-Messpunkte. Für diese Prüfung wurde keine neue Fahrt des Windows-Spiels aufgezeichnet.

| Referenz | Befund | Bewertungsgrenze |
|---|---|---|
| Anfahrt auf allen Kursen, Profi, School Bus ohne Eingabe | Mit den vier jeweiligen Windows-Zeitstempeln bleibt der Abstand von Monster unter 2 mm. Alle 35 Nitrowahlen stimmen. | 5 mm für die horizontale Position, exakte Nitrowahl |
| Erster Kontakt Bus und Monster | Alle 14 Positionen bei gleichem Bewegungsschritt und nachgespielter Ampel liegen innerhalb der bisherigen Grenze. Mit voller Ampel liegt Monster in Lost Ruins 2,612 m vom Messpunkt entfernt. | 6 mm je Wagen bei identischen Bildzeiten |
| 22 isolierte Fahrbefehle | Gas stimmt auf ganze Prozent. Die größte Abweichung beim Lenken beträgt 0,0727 Punkte am kanadischen Nebentor −156. | 0,005 Lenkpunkte, für das einzeln ausgewiesene Tor −156 schon zuvor 0,1 |
| Verfolgung in Moosejaw Falls, drei Windows-Fahrten | Spitze nach 43,94–44,99 s, fünfter Gegner nach 48,48–49,86 s. In Godot mit voller Ampel 40,475 und 49,267 s. Die Spitze liegt **3,465 bis 4,515 s früher**. | Beobachtete Spanne. Für die Ursache fehlen die Fahrspuren. |

Die Tabelle beschreibt **Classic**. Auch **Eigen** hält mit Windows-Zeiten alle 21 Positionsgrenzen ein. Dort stimmen 33 von 35 Nitrowahlen. Enforcer in Kanada und Redneck in Japan zünden zusätzlich. Bei der Verfolgung liegen Erster und Fünfter in Eigen mit 43,433 und 50,067 s beide außerhalb der beobachteten Windows-Spanne. Das [Experiment mit dem Reifenraster](Referenzen.md#was-das-fahrbahnraster-verändert) isoliert den Grund für die Nitrowahl. Es erklärt noch keine vollständige Runde.

### Zuordnung der Windows-Belege

„Start“ steht jeweils für die fünf Profi-Gegner mit Schulbus als Spieler, wie im [Referenzbericht](Referenzen.md) aufgeschlüsselt. Die Zahlen in Klammern sind Modellnummern. Die weiteren Punkte gelten nur für das genannte Manöver. Die Aufstellungen der Rundenmatrix in Abschnitt 3 haben andere Spielerwagen. Keine Zeile dieser Matrix hat einen vollständigen Windows-Gegenlauf. Ein Zeit- oder Physikwert allein lässt die KI-Entscheidungen ungeprüft.

| Kurs | Einsteiger | Amateur | Profi | Spiegel |
|---|---|---|---|---|
| Moosejaw Falls | Ergebnisse (5, 6) | ungeprüft | Start, Manöver (9, 6, 1, 3, 4), Verfolgung, Ergebnisse | ungeprüft |
| Gold Rush | Startplätze nach Meisterschaftslauf | ungeprüft | Start, Ausweichen, Sprung und Bande (1, 6, 3) | ungeprüft |
| Snake Island | ungeprüft | ungeprüft | Start | ungeprüft |
| Lost Ruins | Physik (0) | Physik (8) | Start, Tore und Stufen (4, 3) | ungeprüft |
| Yodel Peaks | ungeprüft | ungeprüft | Start, Ausweichen (1, 4), Ehrenrunde (5) | ungeprüft |
| Cape Thor | ungeprüft | ungeprüft | Start, Schalten, Abzweige (1, 6), seitlicher Abflug (6) | ungeprüft |
| Tokyo Bullet | ungeprüft | ungeprüft | Start, Höhen über Spielerphysik (9, 1) | ungeprüft |

**Messgenauigkeit.** Für wiederholbare Einzelmanöver gelten die bereits in 0.0.335 festgelegten Grenzwerte. Sie sind in [Referenzen.md](Referenzen.md) je nach Abtastung, bekannten Anfangswerten und Messgröße getrennt ausgewiesen. Für die Verfolgungszeiten liefert die Hundertstelsekunde der Aufzeichnung eine Rundungsgrenze von ±0,005 s. Eine Ablesung im nächsten 72-Hz-Bewegungsschritt fügt höchstens 0,0139 s hinzu. Selbst mit diesem Aufschlag an beiden Enden der beobachteten Streuung bleibt die Spitze außerhalb, die Ausscheidung innerhalb. Drei Läufe erlauben keine allgemeine Sollzeit. Die [bereits dokumentierten zwei Windows-Starts](../0.0.148/README.md) in Kanada lagen nach zwei Sekunden im Mittel 18,38 m auseinander. Diese Differenz ist keine pauschale Toleranz für Lenkung oder Kontakt.

Die Vorgabe der aufgezeichneten Zeiten dient der Diagnose. Ein Austausch des nächsten Fahrers allein verschlechtert die Kontaktwerte in Yodel Peaks, Cape Thor und Tokyo Bullet. Es gibt keinen Beleg für einen festen Fahrerturnus je Strecke. Die einzelnen Zeitabweichungen rechtfertigen daher weder geänderte Fahrerwerte noch künstliche Verzögerungen.

## 2. Vergleich zwischen Vollquer-Versionen

Ausgangsstand ist `b9fc4ac` (0.0.335). [Historie und Prüfwerte](Historie.md) behandeln die 1.353 Hauptpunkte, 166 Nebenpunkte, 15 Abzweigungen und 78.168 Abfragen der Lenkziele und Höhen je geprüftem Projekt. Die Zielabfragen erfassen auch die geänderte Suche von 0.0.325. Auf allen sieben Kursen stimmen die Ergebnisse mit 0.0.153 überein.

Für den Rundenvergleich arbeitet [vergleich.gd](vergleich.gd) mit der unveränderten Funktion `simulate` aus [rival_clock.gd](../../game/tests/rival_clock.gd). Fünf Gegner auf Profi, Schulbusplatz ausgeblendet, ohne Ampel und bewegte Hindernisse, mit Banden und gegenseitigen Kontakten. Beginn am ersten Bewegungsschritt, Startwert 2601 plus Kursnummer. Alle zwölf Schritte speichert der Test Reihenfolge, Entscheidungsplatz, Position und Orientierung, Längs- und Quergeschwindigkeit, Drehgeschwindigkeit, Fortschritt, Abschnitt, Wegmaske, Sprung, Nitrostarts, Rangierzähler, Sichtbarkeit sowie Stoß- und Rücksetzzähler. Kriterium ist **Bytegleichheit** bei identischem Godot-Build. Angegeben ist der Anfang der gemeinsamen SHA-256-Prüfsumme der gesamten Messreihe.

| Kurs | Stichproben 287 / 335 / 336 | Stoßmeldungen | Rücksetzungen | Prüfsumme |
|---|---:|---:|---:|---|
| Moosejaw Falls | 291 / 291 / 291 | 92 | 0 | `7c52f1b6eb9c` |
| Gold Rush | 219 / 219 / 219 | 65 | 1 | `2fc4345838fb` |
| Snake Island | 314 / 314 / 314 | 151 | 0 | `fb2307bfad85` |
| Lost Ruins | 364 / 364 / 364 | 135 | 0 | `9830974c24eb` |
| Yodel Peaks | 369 / 369 / 369 | 62 | 0 | `885b6c496307` |
| Cape Thor | 402 / 402 / 402 | 158 | 0 | `ace1a2be49bb` |
| Tokyo Bullet | 376 / 376 / 376 | 50 | 0 | `6cf110aa164d` |

In [Gold Rush](Historie.md) springt Vegas mit Nitro bei 302,83 km/h über die Landestelle hinaus. Entfernt man die übrigen Gegner unmittelbar vor dem letzten Stoß, bleibt der Fehlsprung in Schritt 1435 erhalten. Ohne Nitro landet er sicher. Eine vergleichbare Windows-Fahrt fehlt. Der Versuch begründet keine Nitroänderung.

**Bildtakt und Cache.** In 0.0.335 lieferte `rival_clock.gd` auf allen sieben Strecken bei 30, 72 und 120 Hz dieselben Stichproben. Der Dreifachvergleich bestätigt in 0.0.336 auf allen sieben Kursen für jeden Modus identische Stichproben bei allen drei Frequenzen. Die Eigen-Prüfung mit demselben Zeitplan liefert je Frequenz 2.291 Stichproben. Zusätzlich hat [cache.gd](cache.gd) in Moosejaw Falls das erste Bild mit sichtbarer Ampel und kleiner Kreisöffnung ausgegeben. Vor der Freigabe waren Streckenuhr und Gitterbewegung null. Alle sechs Grafikstarts erreichten die Lichtphasen bei 0, 334, 500 und 667 Physikschritten und 400 Bewegungen vor Grün. Bei Grün und in den folgenden 144 KI-Schritten waren die aufgezeichneten Fahrwerte bytegleich (`887014232430`). Kalt bedeutet hier je ein neues Profil samt leerem Grafikcache, warm ein zweiter Godot-Prozess mit denselben Verzeichnissen. Der separate Szenencache-Versuch im selben Prozess steht in [Start.md](Start.md). Für Eigen ergibt die kontrollierte Wiederholung bei allen sechs Grafikstarts ebenfalls die gleiche Messreihe (`22f3805110b4`). In einem vorherigen Kaltlauf bei 30 Hz kam der erste Stoß erst in Schritt 40 statt 20. Die Eingabe war in diesem ersten Versuch nicht protokolliert. Die Ursache bleibt offen. Die Frequenzen sind vorgegebene Zeitschritte, keine Messung der tatsächlich erreichbaren FPS.

## 3. Rennsimulation in Classic

[Die 448 Einzelwerte](Runden.csv) decken alle 28 Kurs-Klasse-Paare ab. Pro Paar fährt jedes der sechs verfügbaren KI-Modelle einmal allein. Zwei reguläre Startfelder ergeben weitere zehn Gegnerfahrten. Die Nummern entsprechen [Fleet](../../game/tracks/fleet.gd). Ignition (10) bleibt zunächst am Spielerplatz. Für den zweiten Lauf besetzt der Spieler das erste reguläre Modell, sodass die Reserve dessen Platz 1 übernimmt. Dieser Aufbau prüft jeden wählbaren Gegner, ohne ein Fahrzeug doppelt aufzustellen.

| Klasse | Platz 1 | Platz 2 | Platz 3 | Platz 4 | Platz 5 | Reserve | Windows-Abdeckung |
|---|---|---|---|---|---|---|---|
| 0 Einsteiger | Banana 1 | Enforcer 3 | School Bus 5 | Coop 0 | Evac 2 | Monster 6 | Einzelne Physik- und Ergebniswerte, reguläre KI-Spur ungeprüft |
| 1 Amateur | Monster 6 | Banana 1 | Redneck 4 | Smoke 8 | Bug 7 | Enforcer 3 | Einzelne Flugwerte, reguläre KI-Spur ungeprüft |
| 2 Profi | Vegas 9 | Monster 6 | Banana 1 | Enforcer 3 | School Bus 5 | Redneck 4 | Auf allen Kursen Startdaten mit Spieler 5 und daher Redneck auf Platz 5. Weitere Messpunkte je Modell in [Referenzen.md](Referenzen.md) |
| 3 Spiegel | Vegas 9 | Monster 6 | Banana 1 | Enforcer 3 | School Bus 5 | Redneck 4 | Keine unabhängige Windows-Spiegelaufnahme, ungeprüft |

**Ablauf.** Einzel- und Feldfahrt beginnen nach voller Ampel mit denselben sechs Befehlsplätzen. Das Skript setzt den globalen Startwert auf 2601 plus Kursnummer. Beim regulären Start initialisiert [Competition](../../game/tracks/competition.gd) die Generatoren für Abzweige, Kollisionen und Wetter jeweils aus der X-Position des Spielerplatzes. Das Spielfeld läuft mit 72 Hz. In der Einzelfahrt sind die anderen Körper ausgeblendet und die Hindernisse abgeschaltet. Die Banden bleiben aktiv. Im Feld laufen die reguläre 120-Hz-Physik, fünf Gegner, der Spieler ohne Eingabe und die Streckenhindernisse. Andere Kontakte und Fahrer können die Folge der Zufallsabfragen ändern. Gleiche Startwerte garantieren keine gleichen Entscheidungen.

| Kurs | Ziel 335 → 336 | Median allein, s | Median im Feld, s | Rücksetzungen allein / Feld | Überholungen | Stoßmeldungen im Feld |
|---|---:|---:|---:|---:|---:|---:|
| Moosejaw Falls | 64 → 64 | 46,413 | 49,900 | 0 / 19 | 25 | 623 |
| Gold Rush | 64 → 64 | 34,706 | 39,428 | 0 / 24 | 11 | 421 |
| Snake Island | 64 → 64 | 51,538 | 53,227 | 0 / 0 | 19 | 717 |
| Lost Ruins | 64 → 64 | 59,859 | 62,775 | 1 / 3 | 10 | 783 |
| Yodel Peaks | 64 → 64 | 58,546 | 59,087 | 4 / 18 | 24 | 518 |
| Cape Thor | 61 → 64 | 61,344 | 61,581 | 14 / 14 | 23 | 678 |
| Tokyo Bullet | 64 → 64 | 64,838 | 66,268 | 0 / 2 | 19 | 494 |

Die Mediane der Tabelle enthalten in 0.0.336 je 24 Einzel- und 40 Feldfahrten. Auf Cape Thor erreichten in 0.0.335 nur 22 bzw. 39 Wagen das Ziel, mit Median 60,414 bzw. 61,525 s unter den Angekommenen. Auf den übrigen sechs Kursen bleiben sämtliche Spalten gleich. Die 56 Feldaufstellungen lieferten insgesamt 131 Überholungen, 4.234 Stoßmeldungen, 23.107 Bandengeräusche und 36 Hindernisgeräusche.

| Klasse | Ziel 335 → 336 | Median allein 335 → 336, s | Median im Feld 335 → 336, s |
|---|---:|---:|---:|
| Einsteiger | 111 → 112 | 67,081 → 66,838 | 68,059 → 68,059 |
| Amateur | 112 → 112 | 59,303 → 59,303 | 59,823 → 59,823 |
| Profi | 110 → 112 | 53,414 → 53,463 | 53,414 → 53,588 |
| Spiegel | 112 → 112 | 52,247 → 52,247 | 53,338 → 53,338 |

Die zusätzliche Zeit eines vormals ausgefallenen Wagens verändert den Median. Der Vergleich über alle Kurse ist keine Aussage über das Tempo jedes einzelnen Modells.

Die folgende Auswertung nimmt je Klasse die 42 Einzel- und 70 Feldfahrten aus 0.0.336. Für jede Fahrt wird der seitliche Abstand zur jeweiligen Streckenlinie gemessen. Die Tabelle zeigt den Median der einzelnen 95. Perzentile sowie der Bremsanteile und mittleren Kurvengeschwindigkeiten. Die letzte Spalte zählt die erkannten Überholungen in den 14 Feldern je Klasse.

| Klasse | Seitenabstand allein / Feld, m | Bremsanteil allein / Feld, % | Kurventempo allein / Feld, km/h | Überholungen |
|---|---:|---:|---:|---:|
| Einsteiger | 6,22 / 6,25 | 1,59 / 1,72 | 125,4 / 122,0 | 35 |
| Amateur | 6,29 / 6,43 | 2,20 / 2,34 | 149,7 / 145,0 | 31 |
| Profi | 7,06 / 6,89 | 2,56 / 2,80 | 171,2 / 165,7 | 19 |
| Spiegel | 6,73 / 7,60 | 2,70 / 2,63 | 173,8 / 167,2 | 46 |

Die Spiegelklasse fährt mit denselben Modellen wie Profi und folgt den gespiegelten Lenkzielen. Trotzdem ergeben sich andere Überholungen und Seitenabstände. Die beiden Läufe sind eigenständige Simulationen. Eine unabhängige Windows-Spiegelmessung zum Bewerten dieser Differenz fehlt.

### Was die CSV misst

- `finish` und `quarters` geben die Zielzeit und das erste Erreichen von 25, 50 und 75 Prozent des gemeinsamen Wegmaßes in Sekunden an. Die Tausendstel dienen der Ausgabe. Das Messraster beträgt 1/72 s. Die Zielzeit stammt aus der Rennuhr abzüglich der noch nicht simulierten Restzeit. Die Viertelzeiten beginnen mit Schritt null des Felds. Nach der Ampel bleiben 667/120 − 200/36 = 0,002778 s Rest, um die die Zielzeit kleiner als die reine Schrittzeit ist. Abbruch nach 180 s ohne Ziel.
- `branches` fasst die bei gültigen Spurwerten befahrenen Nebenwege als Bitmenge zusammen (1, 2, 4 in Streckenreihenfolge). `p95_m` ist das 95. Perzentil des absoluten Seitenabstands zwischen Wagenmitte und Mittellinie des aktuellen Asts am projizierten Fortschritt. Der Messwert enthält Ausweichen und die Breite der Tore. Er ist kein Fehlermaß gegenüber einer Windows-Spur.
- `steer` ist der mittlere Betrag des Lenkwerts, `gas_pct` die mittlere Gasstellung und `brake_pct` der Anteil der Messungen mit Bremsbefehl einschließlich Rangieren. `corner_kmh` mittelt das Tempo entlang der Strecke bei Kurvenwert ab 1,1. `samples` zählt die dafür verwendeten Messungen ab 1 m/s längs der Strecke, ohne Rückkehr und mit `flight.jump < 0`. Bei einem Abfedern oder einer Lawinenfahrt kann der Flugindex trotz fehlenden Bodenkontakts negativ sein. `avoid_ticks` zählt davon die Schritte mit aktivem Ausweichen.
- `nitro` zählt Aktivierungen. `jumps` zählt Wechsel in den Flug, auch über Kuppen und bei einem Fall. `resets` enthält die vorzeichenbehafteten Lenkabschnitte zu Beginn der Rücksetzungen.
- Im Feld stehen die letzten vier Spalten auf allen fünf Zeilen der jeweiligen Aufstellung. [auswertung.py](auswertung.py) zählt sie einmal. `passes` erfasst unter KI-Paaren nach 80 m einen Wechsel von über 5 m Vorsprung zu über 5 m Rückstand oder umgekehrt. Dazwischen müssen beide Wagen auf demselben Ast weniger als 1,5 m längs und über 1,8 m seitlich getrennt sein. Die Beobachtung endet bei über 25 m Abstand, einem anderen Ast, aktivem Flugindex, Rückkehr, Plattdrücken, Ziel oder Geschwindigkeiten unter 8 m/s. Kontakte zwischen den beiden Wagen sind möglich. `bumps`, `rails` und `hazard_sounds` zählen einzelne Signale. Mehrere Signale können zu demselben Kontakt gehören. Nicht jedes Hindernis erzeugt ein Geräusch.

## 4. Die drei blockierten Fahrten auf Cape Thor

[Insel.md](Insel.md) enthält den historischen Kreuzversuch mit den Messpunkten von 0.0.159 und 0.0.160 sowie die geometrische Ursache. Die Änderung setzt an der ersten Schanze bei Rückwärtsfahrt ohne aktive Rampe an. Alle vier Auflageproben müssen die tiefer gelegene Straße melden und die Höhenabfrage muss einen unmittelbaren Kontakt ausschließen. Die bestehende Flugphysik übernimmt die Bewegung. Für den Spieler, andere Strecken und den Eigenmodus ist diese Bedingung inaktiv. Eine Vorwärtslandung allein löst sie ebenfalls nicht aus.

| Classic, Wagen | Klasse, Versuch | Spieler, Platz der KI | Erster geänderter Schritt | Aufprall | Ziel 335 → 336, s |
|---|---|---|---:|---:|---:|
| Enforcer | Einsteiger, allein | 10, 2 | 2.345 | 2.396 | Abbruch → 65,594 |
| Vegas | Profi, allein | 10, 1 | 2.339 | 2.388 | Abbruch → 64,733 |
| Redneck | Profi, Feld | 9, 1 | 2.412 | 2.461 | Abbruch → 61,442 |

**Einzelfahrten.** Die Probe [insel.gd](insel.gd) verlangt die erfolgreiche erste Landung, den Verlust der Auflage, einen Fall von mehr als 3 m, Aufprall an der unteren Straße, genau eine reguläre Rücksetzung und Zieleinfahrt innerhalb von 180 s. Das Höhenfenster von 5 cm deckt zwei Einheiten der [Fahrphysik](../../game/tracks/flight.gd) von je 0,021 m mit Rundungsreserve ab. Der Abstand zur Straße ist bei Fallbeginn in beiden Fällen größer als 5 m. Die Grenze trennt sicher zwischen Kontakt und Schweben. Es gibt keine gemessene Windows-Zielzeit für diese Fälle.

**Feld.** Die Spuren von Redneck stimmen bis Schritt 2.411 überein. Dann wechseln die Bodencodes von `[110,21,21,21]` auf viermal 21. Bei −28,714 m/s liegt die untere Straße 5,099 m tiefer. In 0.0.335 steigt die Wagenhöhe im nächsten Schritt von 4,095 auf 4,208 m. In 0.0.336 bleibt sie beim Start des Falls zunächst 4,095 m, der Flugindex wechselt von −1 auf 0. Alle anderen erfassten Werte stimmen in diesem Schritt überein. Bei −1,012 m beginnt die Rücksetzung auf Fels (viermal 110). Die Zielforderung in [feld.gd](feld.gd) erfasst damit auch den Fall im Verkehr.

Im selben Feld ändert Enforcer auf Platz 4 seinen Lenkwert erstmals in Schritt 2.704 und erreicht das Ziel in 62,664 statt 65,164 s. Banana auf Platz 3 weicht bei Position, Weg und Geschwindigkeit ab Schritt 3.129 ab und benötigt 65,219 statt 60,775 s. Monster und School Bus bleiben in den erfassten Fahrwerten gleich. Nur die gemeinsamen Ereignissummen ändern sich auch in ihren CSV-Zeilen. Insgesamt ändern sich [sieben von 448 Zeilen](Abweichungen335.csv), davon fünf Zielzeiten. Die sieben alten Zeilen ersetzen beim Nachrechnen jeweils die Zeile mit demselben Kurs, derselben Klasse, Versuchsart und Aufstellung in `Runden.csv`.

**Gegenprobe.** In [rival_jumps.gd](../../game/tests/rival_jumps.gd) bleibt Monster beim aufgezeichneten seitlichen Verlassen der Schanze höchstens 0,330 mm von den vier Windows-Positionen entfernt, bei 5 mm zulässiger Abweichung. Für die geometrisch gespiegelten Punkte sind es 0,490 mm. Für den Rückwärtsfall selbst fehlt eine Windows-Fahrt. Entsprechend bleibt die exakte Übereinstimmung der Flugbahn mit Windows ungeprüft.

## 5. Eigenmodus mit frischem Standardprofil

Die Eigen-Prüfung umfasst dieselben Strecken, Aufstellungen und Schwierigkeitsstufen, einschließlich Spiegelklasse. Sie schließt individuell geänderte oder aus älteren Spielständen übernommene Fahrzeugeinstellungen aus. Die [Analyse der Fahrbahnen](Historie.md) und die [Startmessungen](Referenzen.md) trennen das Reifenraster von den Lenkzielen.

Die [448 Einzelwerte in Eigen](Eigen.csv) verwenden dieselben Messspalten wie Classic. Alle 168 Einzel- und 280 Feldfahrten enden in beiden Versionen mit einer Zieleinfahrt. **Die CSV-Dateien aus 0.0.335 und 0.0.336 sind bytegleich** (SHA-256 beginnt mit `8f6c43168c65`). Sämtliche Mediane und Ereignisse der beiden Tabellen gelten für beide Versionen. Die 56 Felder liefern 186 Überholungen und 4.595 Stoßmeldungen.

| Kurs | Ziel 335 → 336 | Median allein, s | Median im Feld, s | Rücksetzungen allein / Feld | Überholungen | Stoßmeldungen im Feld |
|---|---:|---:|---:|---:|---:|---:|
| Moosejaw Falls | 64 → 64 | 45,546 | 51,094 | 0 / 20 | 41 | 710 |
| Gold Rush | 64 → 64 | 34,456 | 40,088 | 0 / 22 | 10 | 512 |
| Snake Island | 64 → 64 | 52,081 | 53,567 | 0 / 2 | 30 | 634 |
| Lost Ruins | 64 → 64 | 60,178 | 62,671 | 1 / 3 | 19 | 779 |
| Yodel Peaks | 64 → 64 | 57,983 | 60,324 | 3 / 11 | 19 | 509 |
| Cape Thor | 64 → 64 | 56,914 | 59,352 | 9 / 17 | 26 | 896 |
| Tokyo Bullet | 64 → 64 | 64,935 | 67,615 | 1 / 2 | 41 | 555 |

| Klasse | Median allein / Feld, s | Seitenabstand allein / Feld, m | Bremsanteil allein / Feld, % | Kurventempo allein / Feld, km/h | Überholungen |
|---|---:|---:|---:|---:|---:|
| Einsteiger | 67,025 / 68,657 | 6,23 / 6,33 | 1,65 / 1,68 | 123,6 / 122,2 | 52 |
| Amateur | 57,844 / 60,393 | 6,66 / 6,75 | 2,32 / 2,32 | 150,1 / 146,7 | 34 |
| Profi | 52,900 / 53,893 | 7,36 / 6,96 | 2,71 / 2,92 | 170,8 / 166,5 | 63 |
| Spiegel | 51,990 / 53,386 | 7,00 / 7,70 | 2,55 / 2,61 | 175,7 / 167,6 | 37 |

**Erste Abweichung auf Moosejaw Falls.** Banana auf Platz 1, Einsteiger, Spieler Ignition, allein. Bei Schritt 18 unterscheiden sich im direkten Vergleich der Modi erstmals die mittlere Auflage um rund 1,55 µm, die Höhe um 1,67 µm und das Längstempo um weniger als 0,000001 m/s. Ab Schritt 22 unterscheidet sich die Lenkung. Der erste unterschiedliche Nitrozähler folgt in Schritt 1.174, der Bremsbefehl in Schritt 2.050. Die erste Viertelzeit ist gleich (13,319 s), im Ziel stehen 53,081 s in Classic und 57,122 s in Eigen.

In einer separaten Kopie des Projekts wurde für die Gegenprobe allein der Aufruf von `road_cache.gd` für die gerundete Fahrbahn übersprungen. In Eigen stimmen dann alle 24.102 protokollierten Zeilen der sechs Einzelfahrten mit Classic überein (SHA-256 beginnt mit `5df64cd0b8a0`). Das belegt den Einfluss der Fahrbahn auf diese Gruppe. Die gerundeten Straßen bleiben im Spiel erhalten.

**Cape Thor.** Die drei in Classic blockierten Konstellationen passieren im Eigenmodus die Stelle in beiden Versionen ohne Eingriff. Enforcer erreicht allein nach 63,233 s das Ziel, Vegas nach 54,844 s und Redneck im Feld nach 54,136 s. Diese Läufe erlauben keine Aussage über das Verhalten bei einer künstlich erzwungenen Rückwärtsfahrt.

## 6. Reproduktion und Abnahme

Alle Aufrufe starten im Repository-Stamm. Verwendet wurden Linux x86-64, Python 3, Godot 4.8 stable `6b1d9928d` und der lokale [konvertierte Spielbestand](../../game/classic/README.md). Die Quellstände verwenden dieselben konvertierten Spieldaten aus `build/Klassik-Godot-332`. Die Tests spielen keine Daten ins Benutzerprofil des Spiels ein. Den Ausgabepfad für jeden Durchgang frisch anlegen.

**Ohne Installation des Spiels** lassen sich die 28 Kurs-Klasse-Paare je Modus, die Zuordnung aller sechs Modelle und die Zeiten aus den mitgelieferten Daten kontrollieren.

```bash
d=$PWD/reports/0.0.336
python3 "$d/auswertung.py" --vorher "$d/Abweichungen335.csv"
python3 "$d/auswertung.py" "$d/Eigen.csv"
```

**Projektstände für die Wiederholung.** Das folgende Beispiel setzt die konvertierten Daten über die Links des lokalen F5-Projekts ein. Es ändert weder den Checkout noch dieses Projekt. Die historischen Quellen kommen aus Git. Für die aktuelle Fassung dient das Verzeichnis `game` des zu testenden Stands.

```bash
set -eu
gd=$HOME/.local/bin/godot4.8
d=$PWD/reports/0.0.336
w=$(mktemp -d)
export XDG_DATA_HOME="$w/data" XDG_CONFIG_HOME="$w/config" XDG_CACHE_HOME="$w/cache"
assets=$PWD/build/Klassik-Godot-F5/current
for v in 287 335 336; do
    mkdir "$w/projekt$v"
    case $v in
        287) rev=f5c4c80 ;;
        335) rev=b9fc4ac ;;
        336) rev= ;;
    esac
    teile=(project.godot classic drive race scripts scenes data tracks tests vendor)
    if [ -n "$rev" ]; then
        git archive --format=tar "$rev:game" "${teile[@]}" | tar -xf - -C "$w/projekt$v"
    else
        (cd game && cp -r "${teile[@]}" "$w/projekt$v/")
    fi
    for pfad in .godot assets cars geometry levels classic/rules.tres \
            tracks/materials.webp.import classic/germany/preview.png.import; do
        ln -s "$(realpath "$assets/$pfad")" "$w/projekt$v/$pfad"
    done
done
projekt=$w/projekt336
```

**Gezielter Fehlertest und Takt.** [Start.md](Start.md) enthält die Grafikstarts und die historische Ampelprobe. [Referenzen.md](Referenzen.md) führt die Windows-Vergleiche mit den jeweiligen Tests auf. [Historie.md](Historie.md) beschreibt die Prüfung der Lenkziele. [Insel.md](Insel.md) enthält die Prüfung der fehlerhaften Ausgangsfassung.

```bash
for v in 287 335 336; do
    "$gd" --headless --path "$w/projekt$v" --fixed-fps 120 \
        --script "$d/vergleich.gd" -- "$w/vergleich$v"
done
diff -qr "$w/vergleich287" "$w/vergleich335"
diff -qr "$w/vergleich335" "$w/vergleich336"
testlauf=("$gd" --headless --path "$projekt" --fixed-fps 120)
"${testlauf[@]}" --script "$d/vergleich.gd" -- "$w/vergleichEigen" --eigen
"${testlauf[@]}" --script "$d/varianten.gd"
"${testlauf[@]}" --script "$d/insel.gd" -- clock --ziel
"${testlauf[@]}" --script res://tests/rival_clock.gd -- 0 1 2 3 4 5 6
for test in rival_inputs rival_motion rival_jumps impulses returns forks competition; do
    "${testlauf[@]}" --script "res://tests/$test.gd"
done
```

**Vollständige Matrix.** Die letzte Zahl begrenzt die gleichzeitig laufenden Prozesse. Mit 1 laufen sie nacheinander. Die alte Classic-Fassung schreibt die einzelnen Messdateien auch bei Abbruch einer Fahrt. Nur dort sind drei fehlende Ziele in den Dateien `solo50`, `solo52` und `field52` zu erwarten. Die Prüfung aller Zuordnungen erfolgt anschließend über `--vorher`.

```bash
bash "$d/runden.sh" "$gd" "$w/projekt335" "$w/alt" 6 || test "$?" = 123
bash "$d/runden.sh" "$gd" "$projekt" "$w/neu" 6
python3 "$d/auswertung.py" "$w/neu" --vorher "$w/alt"
cmp "$d/Runden.csv" "$w/neu/Runden.csv"
for v in 335 336; do
    bash "$d/runden.sh" "$gd" "$w/projekt$v" "$w/eigen$v" 6 --eigen
done
python3 "$d/auswertung.py" "$w/eigen336" --vorher "$w/eigen335"
cmp "$d/Eigen.csv" "$w/eigen336/Runden.csv"
```

**Spurvergleich.** Für Redneck ist der fehlgeschlagene Zieltest in 0.0.335 beabsichtigt. Die zweite Gegenprobe ändert ausschließlich eine weitere temporäre Projektkopie.

```bash
for v in 335 336; do
    "$gd" --headless --path "$w/projekt$v" --fixed-fps 120 --script "$d/feld.gd" \
        -- 5 2 field "$w/rot$v.csv" "$w/spur$v.csv" || test "$v" = 335
done
python3 "$d/spur.py" "$w/spur335.csv" "$w/spur336.csv" --spieler 9
cp -r "$projekt" "$w/probe"
sed -i 's/preload("road_cache.gd").build(level)/pass/' "$w/probe/tracks/drive.gd"
"${testlauf[@]}" --script "$d/feld.gd" -- 0 0 solo "$w/c.csv" "$w/klassik.csv"
"${testlauf[@]}" --script "$d/feld.gd" -- 0 0 solo "$w/e.csv" "$w/eigen.csv" --eigen
"$gd" --headless --path "$w/probe" --fixed-fps 120 --script "$d/feld.gd" \
    -- 0 0 solo "$w/g.csv" "$w/gegenprobe.csv" --eigen
python3 "$d/spur.py" "$w/klassik.csv" "$w/eigen.csv" --spieler 10 --platz 1
cmp "$w/klassik.csv" "$w/gegenprobe.csv"
```

### Prüfergebnis und Grenzen

- In 0.0.336 bestehen `rival_inputs`, `rival_motion`, `rival_clock`, `rival_jumps`, `impulses`, `returns`, `forks` und `competition`. Die erste Wiederholung von `rival_jumps` konnte im zwischenzeitlich neu aufgebauten F5-Pfad die Island-Szene nicht öffnen. Im separaten Projekt mit festen Verweisen auf die konvertierten Daten bestanden alle 88 Fälle. [varianten.gd](varianten.gd) prüft beim Streckenwechsel die Freigabe der Korrektur. Sie ist ausschließlich für Classic auf Cape Thor aktiv, einschließlich der Spiegelklasse. Autobahnland war nur Teil dieser Abgrenzungsprüfung.
- Die Quellstände 0.0.287, 0.0.335 und 0.0.336 schreiben dieselben sieben Dateien aus [vergleich.gd](vergleich.gd). Beim Beenden von 0.0.287 meldet Godot noch 37 Instanzen und 34 Ressourcen in Benutzung. Das tritt auch beim zweiten Versuch aus dem Git-Archiv nach Ausgabe der Prüfsummen auf. Der aktuelle Stand und 0.0.335 zeigen diese Meldungen nicht.
- Die 56 Messdateien der Classic-Wiederholung sind vollständig. Während dieses Laufs wurde das Shellskript für Eigen erweitert, weshalb der anschließende Aufruf der Auswertung abbrach. Die separate Auswertung aller Dateien ergibt dasselbe Byteergebnis wie die zuerst aus den unveränderten Kursen und den neu gefahrenen Cape-Thor-Läufen zusammengesetzte Matrix. Die SHA-256-Anfänge der vollständigen Classic-CSV sind `b8869db3f8c1` für 0.0.335 und `540eba75b62b` für 0.0.336. Die Übergabe der Parameter und das Zusammenführen im fertigen Shellskript wurden mit den 56 gespeicherten Dateien erneut geprüft.
- Offen bleiben der erste unkontrollierte Kaltstart in Eigen, die genaue Ursache des abweichenden Feldabstands in der kanadischen Verfolgung und die im Referenzbericht bezeichneten Windows-Lücken. Die Messungen rechtfertigen keine pauschale Veränderung an Gas, Bremse, Lenkung, Nitro oder Überholen.
