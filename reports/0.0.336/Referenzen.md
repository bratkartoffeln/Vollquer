# Classic und Eigen auf den sieben Originalstrecken

Die **Classic-Grundmessung** stammt aus `b9fc4ac`, der Ausgangsfassung von 0.0.336. Auf dem Arbeitsstand 0.0.336 wurden die Starts und die erste Verfolgerrunde mit Classic und der unveränderten Variante Eigen erneut gefahren. Bei vorgegebenen Windows-Bildzeiten treffen beide Varianten die Positionsgrenzen für die Anfahrt des zweiten Gegners und die frühen Kontakte auf allen sieben Kursen. Beim regulären Start mit voller Ampel beträgt sein Abstand beim Kontakt in Brasilien in beiden Varianten 2,61 m. Für eine durchgängige Gegenüberstellung von Rennlinien, Zwischenzeiten und Zielzeiten fehlen die vollständigen Windows-Fahrten.

## Welche Referenzen vorliegen

Die Windows-Messpunkte stehen als Zahlen in den unten verlinkten Tests. Die deutschen Originaldaten liegen lokal unter `build/ignition/Original/`. Verwendet wurde das bereits konvertierte Projekt `build/Klassik-Godot-F5/current` mit dem verlinkten Quellcode aus `game/`. Die Konvertierung liefert Strecken, Fahrzeuge und Regeln. Sie enthält keine aufgezeichneten Fahrentscheidungen. Die CSV-Dateien unter `build/ignition/Bewegungen/` beschreiben bewegte Streckenobjekte. Die [GST-Messung](../0.0.181/README.md) unter `build/Klassik-Godot-181-Pruefung/` stammt von einem in Godot gefahrenen Schulbus.

Für **jeden der sieben Kurse** gibt es einen Einzelstart auf Profi mit dem School Bus (Modell 5, Platz 0) ohne Spielereingaben. Auf den Plätzen 1 bis 5 fahren Vegas (9), Monster (6), Banana (1), Enforcer (3) und Redneck (4). Geprüft sind die Nitrowahl aller fünf, der nächste Fahrer und die Rangierzähler, die Anfahrt von Monster sowie eine frühe Kontaktposition von Bus und Monster. Die Zuordnung gilt für dieses Startfeld. [Fleet.opponent](../../game/tracks/fleet.gd) wählt bei einem anderen Spielerwagen gegebenenfalls ein Ersatzmodell.

| Kurs | Weitere einzeln nachspielbare Windows-Situationen | Lücken |
|---|---|---|
| 0 · Moosejaw Falls | Profi, alle fünf Modelle. Kurven, Ausweichen, beide Gabelungen, Rangieren, Kuppen, zwei Schanzen, Kontakte und Rückkehr. | Keine durchgehende Folge von Entscheidungen, Kontakten und Rundenzeiten. |
| 1 · Gold Rush | Profi, Banana beim Ausweichen, Monster in der Luft, Enforcer und Monster an der Startbande. | Keine durchgehende Anfahrt des aufgezeichneten Sprungs und keine Messreihe für die Gabelungen. |
| 2 · Snake Island | Profi, die oben genannten Startpunkte und der frühe Kontakt. | Keine weitere hier wiederholbare KI-Fahrspur für die Kreuzungssprünge oder die Furt. |
| 3 · Lost Ruins | Profi, Redneck an zwei Toren, Enforcer zweimal an den Stufen. Amateur, vier Flüge des gegnerischen Smoke über die Spielerphysik. Einsteiger, Zeitfahrt des Coop über die Gegnerphysik. | Die letzten beiden Versuche messen Teile der Physik. Aus ihnen folgt keine Übereinstimmung der KI-Befehle der unteren Klassen. |
| 4 · Yodel Peaks | Profi, Banana beim Ausweichen, Redneck bei Grün. Drei Befehle des automatisch gesteuerten Schulbusses in der Ehrenrunde. | Die Ehrenrunde liefert keine reguläre Rennfahrt der fünf Gegner. |
| 5 · Cape Thor | Profi, Monster und Banana an Abzweigen, alle fünf beim Hochschalten, Monster über die seitliche Rampenkante. | Keine vollständige Folge von KI-Entscheidungen am Vulkan. |
| 6 · Tokyo Bullet | Profi, Vegas an einer Bodenwelle und Banana an der Rampe über die Spielerphysik. | Die beiden Höhenvergleiche prüfen keine freien KI-Entscheidungen. |

Die Klassen bezeichnen die jeweiligen Testeinstellungen. Bei kurzen Auszügen fehlen teilweise weitere Angaben zum Windows-Lauf. Spiegelbilder in den Fahrtests sind aus den normalen Punkten berechnet. Es gibt hier keine unabhängigen Vergleichsfahrten für Klasse 3. Die beiden [isolierten Rampenflüge](../0.0.33/README.md) in Kanada und den USA stammen aus Messkopien mit vorverlegten Startplätzen.

## Start und erster Kontakt in Classic

Die Zeitstempel in [rival_clock.gd](../../game/tests/rival_clock.gd) stammen aus [0.0.149](../0.0.149/README.md). `loaded_starts` und [impulses.gd](../../game/tests/impulses.gd) verwenden über [recorded_start](../../game/tests/course.gd) vier Windows-Zeitstempel pro Kurs bis einschließlich Grün. Die Feldphysik läuft mit 72 Hz. Die Gegenprobe mit vollständiger Ampel läuft wie der reguläre Start seit 0.0.334 ohne Anrechnung der Ladezeit. Beide verwenden Godot mit 120 Physikschritten je Sekunde. Eine zusätzliche Wiederholung der vollen Ampel über `res://classic/main.tscn` und `go(false)` ergab auf allen sieben Strecken dieselben Messwerte wie `Drive`.

Die **35 Entscheidungen über Nitro** bei Grün stimmen in Classic bei beiden Ampelabläufen mit `green_light` überein. In Kanada zünden die Plätze 2, 3 und 5, in der Karibik 2 bis 5, in Österreich Platz 4 und in Japan 1 bis 4. In den USA, Brasilien und Island zündet kein Gegner. [signs.gd](../../game/tests/signs.gd) bestätigt außerdem die letzte Busposition vor Grün innerhalb von 12 mm und die beiden Z-Positionen an der US-Startbande innerhalb von 5 mm.

Die Tabelle zeigt **horizontale Abstände in Millimetern** für Monster. Die Messzeit läuft ab Grün. Bei voller Ampel ist zu allen sieben Messzeiten Schritt 12 abgeschlossen. Der Vergleich am selben Schritt trennt den Versatz um bis zu zwei Bewegungsschritte von der Abweichung der Fahrt. Für den Vergleich mit den Windows-Bildzeiten galt bereits vor der Messung eine Grenze von 5 mm.

| Kurs | Zeit in ms | Windows-Schritt | Mit Windows-Zeiten | Volle Ampel zur Messzeit | Volle Ampel im Windows-Schritt |
|---|---:|---:|---:|---:|---:|
| Kanada | 171 | 12 | 0,208 | 0,838 | 0,838 |
| USA | 170 | 12 | 0,032 | 1,157 | 1,157 |
| Karibik | 170 | 13 | 0,061 | 126,174 | 0,343 |
| Brasilien | 170 | 14 | 0,092 | 196,465 | 0,414 |
| Österreich | 168 | 13 | 0,199 | 124,528 | 32,735 |
| Island | 170 | 13 | 1,951 | 113,542 | 22,440 |
| Japan | 168 | 12 | 0,048 | 1,581 | 1,581 |

Bei oder kurz nach einem frühen Kontakt vergleicht `grid_hits` die XZ-Positionen beider Kollisionskörper im **gleichen Feldschritt**. Die Grenze des vorhandenen Tests beträgt 6 mm pro Wagen bei vorgegebenen Windows-Zeiten. Alle 14 Messpunkte bestehen. Für die zusätzliche Gegenprobe mit voller Ampel zeigt die Tabelle die Abstände zu denselben Sollwerten.

| Kurs | Schritt | Bus mit Windows-Zeiten, mm | Monster mit Windows-Zeiten, mm | Bus mit voller Ampel, mm | Monster mit voller Ampel, mm |
|---|---:|---:|---:|---:|---:|
| Kanada | 32 | 1,869 | 0,143 | 6,411 | 0,647 |
| USA | 38 | 1,157 | 0,182 | 235,467 | 1.092,515 |
| Karibik | 35 | 1,304 | 0,043 | 2,538 | 0,292 |
| Brasilien | 48 | 0,755 | 0,464 | 1.016,911 | 2.612,083 |
| Österreich | 32 | 5,345 | 0,270 | 19,186 | 236,764 |
| Island | 30 | 3,993 | 1,928 | 21,479 | 600,084 |
| Japan | 38 | 3,180 | 0,478 | 22,855 | 37,320 |

Die Werte mit Windows-Zeiten stammen aus `impulses.gd`. Beim separaten Durchlauf in [abgleich.gd](abgleich.gd) ergibt sich für den kanadischen Bus 1,862 mm. Die Tests haben unterschiedliche Vorläufe.

Die drei späteren Ausweichbefehle in `rival_clock.gd → passing` haben die Grenzen 5 mm und 0,01 Lenkpunkte. Die Werte nach dem Schrägstrich geben jeweils den absoluten Lenkfehler auf der Skala von −100 bis 100 an.

| Kurs | Schritt | Modell | Windows-Zeiten, mm / Punkte | Volle Ampel, mm / Punkte |
|---|---:|---|---:|---:|
| Kanada | 102 | Enforcer | 0,244 / 0,00035 | 2,273 / 0,01175 |
| USA | 91 | Banana | 0,135 / 0,00028 | 370,495 / 4,81605 |
| Österreich | 113 | Banana | 0,429 / 0,00225 | 798,260 / 21,61241 |

### Was der erste Fahrer verändert

Im regulären Lauf ist nach Grün auf allen sieben Strecken Platz 3 als Nächstes dran. Zwei Gegenproben in [abgleich.gd](abgleich.gd) belassen die volle Ampelzeit und alle 400 Bewegungen am Start. In `switch` ändert sich unmittelbar **nach** der Freigabe nur `decision_slot`. In `phase` verschiebt der Test schon **vor** der Freigabe den Beginn der Fahrerfolge. Hierfür versetzt er die Zähler `grid_steps` und `grid_delay` gegensinnig um ganze Entscheidungsintervalle. So bleiben auch die Befehle und Rangierzähler vor Grün mit der gewählten Reihenfolge vereinbar. Beide Versuche übernehmen den nächsten Fahrer aus der jeweiligen Aufnahme. Es werden keine Fahrzeugpositionen oder Befehle aus der Aufnahme gesetzt.

| Kurs | Nächster Platz in der Aufnahme | Monster am Kontakt, volle Ampel, mm | Nur nächster Platz geändert, mm | Ganze Folge verschoben, mm |
|---|---:|---:|---:|---:|
| Kanada | 3 | 0,647 | 0,647 | 0,647 |
| USA | 1 | 1.092,515 | 1,530 | 1,530 |
| Karibik | 3 | 0,292 | 0,292 | 0,292 |
| Brasilien | 1 | 2.612,083 | 54,956 | 54,956 |
| Österreich | 2 | 236,764 | 1.178,931 | 33,153 |
| Island | 4 | 600,084 | 874,297 | 12,601 |
| Japan | 4 | 37,320 | 1.175,658 | 37,320 |

Der einzelne Wechsel nach Grün verschlechtert den Kontaktvergleich auf drei Strecken. Mit verschobener Folge sinkt der Fehler auf vier Kursen, auf drei bleibt er gleich. Auch dann liegen Brasilien, Österreich, Island und Japan über 6 mm. Der Versuch erklärt einen Teil der Differenz. Der nächste Fahrer hängt in der Windows-Fassung von den Bildzeiten ab. Aus je einer Aufnahme lässt sich keine allgemeine Reihenfolge pro Strecke ableiten.

## Die gleichen Starts in Eigen

[abgleich.gd](abgleich.gd) fährt mit `-- varianten` 28 Starts auf 0.0.336. Jeder Kurs läuft je einmal mit den vier Windows-Zeitstempeln und einmal mit allen 400 Bewegungen der regulären Ampel in Classic und in Eigen. Das Testprofil wechselt über die [Startoption](../../game/classic/variants.gd). Beide Varianten verwenden Profi, denselben Bus, dieselben fünf Gegner, denselben Startwert 2601 plus Kursnummer, keine Spielereingaben und den Geschwindigkeitsfaktor 1,0. Die Windows-Vergleichswerte sind dieselben wie oben. Für die neu gestalteten Fahrbahnen von Eigen gibt es keine eigenen Windows-Aufnahmen. Eigene JSON-Regeln und die Zusatzstrecke Deutschland sind hier nicht einbezogen.

Eigen stimmt bei beiden Ampelabläufen in **33 von 35 Nitrowahlen** mit der Aufzeichnung überein. Zusätzlich zünden der Enforcer in Kanada auf Platz 4 und der Redneck in Japan auf Platz 5. Die nächste Fahrerposition stimmt je Ampelablauf auf allen sieben Kursen mit Classic überein.

Die Tabelle zeigt **Eigen gegen Windows** in Millimetern in den oben angegebenen Schritten. Für die Anfahrt stehen die Abstände von Monster in drei Spalten. Für den frühen Kontakt stehen Bus und Monster in dieser Reihenfolge nebeneinander. Bei Windows-Zeiten liegen alle sieben Anfahrten unter 5 mm und alle 14 Kontaktpositionen unter 6 mm.

| Kurs | Anfahrt mit Windows-Zeiten | Volle Ampel zur Messzeit | Volle Ampel im Windows-Schritt | Kontakt mit Windows-Zeiten | Kontakt mit voller Ampel |
|---|---:|---:|---:|---:|---:|
| Kanada | 0,661 | 1,173 | 1,173 | 1,563 / 0,809 | 6,105 / 0,794 |
| USA | 0,813 | 1,711 | 1,711 | 3,784 / 0,709 | 230,922 / 1.102,462 |
| Karibik | 1,655 | 124,234 | 1,655 | 0,675 / 2,354 | 1,976 / 2,354 |
| Brasilien | 0,092 | 196,468 | 0,413 | 0,761 / 2,171 | 1.016,911 / 2.611,868 |
| Österreich | 0,464 | 125,035 | 33,233 | 5,726 / 0,733 | 18,455 / 237,801 |
| Island | 2,029 | 113,580 | 22,658 | 4,133 / 1,948 | 21,675 / 600,171 |
| Japan | 0,050 | 1,407 | 1,407 | 0,496 / 1,032 | 7,495 / 4,626 |

Beim Ausweichen mit Windows-Zeiten liegt nur Banana in den USA innerhalb beider Classic-Grenzen. In Kanada überschreitet der Enforcer die 5 mm und die 0,01 Lenkpunkte. In Österreich liegt Banana innerhalb der Positionsgrenze und außerhalb der Lenkgrenze.

| Kurs | Schritt | Modell | Windows-Zeiten, mm / Punkte | Volle Ampel, mm / Punkte |
|---|---:|---|---:|---:|
| Kanada | 102 | Enforcer | 253,492 / 0,04087 | 251,586 / 0,02453 |
| USA | 91 | Banana | 2,811 / 0,00640 | 370,554 / 4,81742 |
| Österreich | 113 | Banana | 3,275 / 0,03621 | 805,135 / 21,63851 |

### Was das Fahrbahnraster verändert

Für den direkten Vergleich erfasst das Skript beim Grünbild und bei jedem weiteren Bewegungsschritt die Position des Buskörpers, die Modellfolge, den nächsten Fahrer sowie Position, Längsgeschwindigkeit, Lenkung, Gas, Bremse, aktives Nitro und Rangierzähler der fünf Gegner. Es endet je Kurs am letzten der obigen Messpunkte zwischen Schritt 30 und 113. Das ergibt **925 verglichene Zustände**. In Brasilien, Österreich und Island umfasst das Grünbild mit den Windows-Zeiten bereits einen Bewegungsschritt. In allen übrigen Fällen beginnt die Zählung mit Schritt 0. Die Zustände zwischen den Windows-Messpunkten dienen ausschließlich dem Vergleich der beiden Godot-Varianten.

In jedem Zustand weicht mindestens ein Wert zwischen Eigen und Classic ab. Die Tabelle zeigt je Kurs und Ampelablauf den größten horizontalen Abstand eines Gegners zu seinem Gegenstück in der anderen Variante. Die Schritte beziehen sich auf das Feld nach Grün. In den USA liegt das größte Delta bei voller Ampel für Monster in Schritt 91. Der Windows-Punkt für diesen Schritt gehört zu Banana.

| Kurs | Mit Windows-Zeiten, mm | Modell und Schritt | Volle Ampel, mm | Modell und Schritt |
|---|---:|---|---:|---|
| Kanada | 347,291 | Monster 70 | 347,447 | Monster 70 |
| USA | 247,332 | Monster 86 | 1.927,370 | Monster 91 |
| Karibik | 5,505 | Redneck 35 | 6,039 | Redneck 35 |
| Brasilien | 14,742 | Enforcer 48 | 22,326 | Enforcer 48 |
| Österreich | 7,390 | Vegas 66 | 12,830 | Vegas 104 |
| Island | 3,638 | Banana 30 | 5,080 | Enforcer 1 |
| Japan | 143,523 | Redneck 38 | 143,379 | Redneck 38 |

Eigen verwendet für die [abgerundeten Fahrbahnen](../../game/tracks/road_curves.gd) auch ein angepasstes Raster unter den Rädern. Schon beim [Aufstellen der Fahrzeuge](../../game/tracks/field.gd) geht diese Messung in die Bewegung und damit in die Lenkung ein. Für die beiden zusätzlichen Nitroeinsätze verlangt [Driver.request](../../game/tracks/rival_driver.gd) unter anderem einen Betrag der Lenkung unter 6,75.

| Kurs und Fahrer | Lenkung mit Windows-Zeiten in Classic / Eigen | Lenkung bei voller Ampel in Classic / Eigen |
|---|---:|---:|
| Kanada, Enforcer | −7,692 / −5,912 | −7,687 / −5,906 |
| Japan, Redneck | 22,867 / 1,966 | 22,861 / 1,947 |

Die separate Gegenprobe `-- raster` ersetzt in Eigen nur für die Reifenabfragen der sechs Wagen ab dem ersten Ampelschritt das Raster durch `res://geometry/canada_surface.res` bzw. `res://geometry/japan_surface.res`. Die abgerundete Straße bleibt geladen. Bei voller Ampel stimmen nun in Kanada alle 103 und in Japan alle 39 erfassten Zustände mit Classic exakt überein. Beide zusätzlichen Nitroeinsätze entfallen. Diese Gegenprobe gilt für die kurzen Startabschnitte. Sie verändert weder die Installation noch die Standardregeln.

## Fahrbefehle und kurze Bewegungen in Classic

[rival_inputs.gd](../../game/tests/rival_inputs.gd) setzt Position, Ausrichtung, Bewegungswinkel, Geschwindigkeit und Nachbarschaft für jeden Befehl neu. Die 22 ungespiegelten Befehle treffen das Gas in **22 von 22 Fällen** auf ganze Prozent. Die Tabelle enthält die unveränderten Grenzwerte und den jeweils größten absoluten Lenkfehler.

| Kurs | Modell und Tor | Fehler in Punkten | Grenze |
|---|---|---:|---:|
| Kanada | Vegas 4, 5, 8, 154, −161 · Monster 65, 30 · Banana −34 · Enforcer 15, 17, −34, 32, 155, −42, −43 · Redneck 53 | 0,000529 | < 0,005 |
| Kanada | Monster −156 | 0,072703 | < 0,1 |
| Brasilien | Redneck 205, 80 | 0,000397 | < 0,005 |
| Island | Monster 75, 113 · Banana 84 | 0,001191 | < 0,005 |

Bei den sechs kanadischen Grundfällen und acht Anfahrten gilt zusätzlich eine Abweichung des Seitenverhältnisses unter 0,001. Das korrekte Lenkziel an einer Gabelung belegt für sich noch keinen tatsächlich befahrenen Arm.

| Test und Fall | Gemessene Abweichung | Bisherige Grenze |
|---|---|---|
| [rival_motion.gd](../../game/tests/rival_motion.gd), Kanada, Banana, zehn Schritte | 1,204 mm · 0,000016 rad · 0,03548 m/s | < 10 mm · < 0,001 rad · < 0,05 m/s |
| Derselbe Test, Redneck, 16 Schritte rückwärts | 7,929 mm · 0,000505 rad · 0,02662 m/s | wie oben |
| Derselbe Test, Island, Schaltanforderung 31 | Alle zwölf Kraftwerte für den Bus und die fünf Gegner innerhalb der Grenze | < 0,01 N je Wert |
| [rails.gd](../../game/tests/rails.gd), Kanada, Banana an Tor 55 | 1,043 mm · 0,06211 m/s | < 3 mm · < 0,1 m/s |
| Derselbe Test, Redneck an Tor 72 | 55,575 mm · 1,67397 m/s | < 60 mm · < 1,8 m/s |
| Derselbe Test, Redneck an Tor 73 | 4,329 mm · 0,44191 m/s | < 8 mm · < 0,5 m/s |
| [impulses.gd](../../game/tests/impulses.gd), Kanada, vier isolierte Stöße mit Bus, Monster, Enforcer und Coop | Maximal rund 0,000001 m · 0,000013 m/s · 0,000007 rad/s | jeweils < 0,001 |
| [returns.gd](../../game/tests/returns.gd), Kanada, Redneck und Vegas an den Nebenwegen | Acht Punkte der Rückkehrbewegung innerhalb der Grenze | < 2 mm je Punkt |

Die Abweichung an Tor 72 trat bereits in [0.0.132](../0.0.132/README.md) auf. Der Versuch schätzt die anfängliche Antriebskraft. In beiden Schritten bleibt der Wagen ohne Bandenkontakt.

### Wiederholung der Fahrbefehle und Bewegungen in Eigen

Auf 0.0.336 liefen `rival_inputs.gd` und `rival_motion.gd` zusätzlich mit dem unveränderten Eigen-Profil. Beide endeten ohne Fehler. Alle 22 einzeln angesetzten Fahrbefehle bestehen die Gas- und Lenkgrenzen. Die sechs im Protokoll ausgegebenen kanadischen Grundfälle liefern dieselben Werte wie in Classic. Ebenso stimmen die Abweichungen für die beiden kurzen Bewegungen von Banana und Redneck mit den obigen Zahlen überein. Alle zwölf isländischen Kraftwerte liegen innerhalb der bisherigen Grenze.

Für Redneck in der weiten kanadischen Kurve misst `rival_motion.gd` nach zwei Schritten in beiden Varianten rund 1,57 mm horizontal, 0,023 mm in der Höhe und 0,00332 m/s Abweichung. Die Grenzen liegen bei 10 mm, 40 mm und 0,1 m/s. Beim synthetischen Freifahren kommt Vegas in beiden Varianten wieder vorwärts. Der Rückweg beträgt 29,4371 m in Classic und 29,4379 m in Eigen. Für diesen letzten Versuch gibt es keinen Windows-Sollwert.

## Schanzen und Kuppen in Classic

- [rival_jumps.gd](../../game/tests/rival_jumps.gd) misst im freien Flug für Vegas in Kanada nach 65 Schritten 0,031 mm und für Monster in den USA nach 67 Schritten 0,046 mm Abstand. Die Grenze liegt bei 20 mm. Die nächste Windows-Probe spannt zwei Bewegungsschritte auf. Die Grenze für den ersten Bodenpunkt liegt deshalb bei 0,6 m.
- In Kanada liegen Vegas, Monster und Enforcer nach dem Aufsetzen am Wasserfall maximal 24,663 mm neben ihren Messpunkten. Die Grenzen sind 35 mm und 0,03 rad/s. Beim Enforcer mit drei Bandentreffern ist der erste gespeicherte Bodenpunkt bereits einen Schritt im Rückprall. Zwischen dem Aufsetzen in Schritt 74 und diesem Punkt liegen 0,887 m bei einer Grenze von 1 m.
- In Brasilien setzt der Enforcer nach 24 und 26 Schritten jeweils weniger als 1 mm vom berechneten Landepunkt entfernt auf. Die größten Höhenfehler der fünf Folgeproben betragen 8,197 und 3,686 mm bei einer Grenze von 10 mm.
- Auf Island erreicht Monster die untere Straße in Schritt 67 und wird zurückgesetzt. Der größte Abstand an den vier Prüfpunkten beträgt 0,330 mm bei einer Grenze von 5 mm.
- [crests.gd](../../game/tests/crests.gd) spielt über die Spielerphysik zwei kurze japanische Abschnitte nach. Für Vegas und Banana bei 72 und 120 Hz bleiben die Fehler nach sechs und zwölf Originalschritten bei höchstens 2,099 mm und 0,02914 m/s vertikal. Die Grenzen liegen bei 4 mm und 0,05 m/s. Beim [Smoke in Brasilien](../0.0.167/README.md) beträgt der größte Höhenfehler am zweiten Kontakt 40,155 mm bei einer Grenze von 50 mm.

Die 88 zusätzlichen Rampenversuche in `rival_jumps.gd` kombinieren elf Schanzen mit zwei Richtungen, zwei Tempi und zwei Taktraten. Sie sind synthetische Funktionsprüfungen. Auch die Vergleiche zwischen Godot-Taktraten, die Kontaktgrenzen in [contacts.gd](../../game/tests/contacts.gd) und die Modellwahl für vier Klassen in [turbo.gd](../../game/tests/turbo.gd) zählen nicht als unabhängige Windows-Fahrten.

## Eine frei gefahrene Runde im Verfolgermodus

Für Moosejaw Falls nennt [0.0.73](../0.0.73/README.md) drei Windows-Fahrten auf Profi mit dem Schulbus ohne Eingabe. [verfolgung.gd](verfolgung.gd) wiederholt diese Konstellation in Godot mit Startwert 2601, aktiven Hindernissen und voller Ampelzeit. Bis zur ersten Ausscheidung fährt das Feld frei. Die Uhr wird beim Wechsel der Rundenzahl abgelesen. Der erste Gegner führt, beim fünften scheidet der Bus aus. Die Messung endet nach diesem ersten Durchgang.

| Lauf | Spitze, s | Bus ausgeschieden, s | Abstand, s |
|---|---:|---:|---:|
| Windows 1 | 43,94 | 49,86 | 5,92 |
| Windows 2 | 44,24 | 49,45 | 5,21 |
| Windows 3 | 44,99 | 48,48 | 3,49 |
| Classic mit voller Ampel | 40,475 | 49,267 | 8,792 |
| Eigen mit voller Ampel | 43,433 | 50,067 | 6,633 |
| Classic mit übersprungener Ampel | 43,550 | 47,258 | 3,708 |

Bei voller Ampel in **Classic** überquert Banana die Linie 3,47 bis 4,52 s früher als die jeweilige Windows-Spitze. Es folgen Enforcer (44,067 s), Monster (47,000 s), Vegas (47,125 s) und Redneck (49,267 s). Der Zeitpunkt der ersten Ausscheidung liegt in der beobachteten Windows-Spanne, der Abstand zwischen erstem und fünftem Gegner darüber. Der bestehende [Verfolgertest](../../game/tests/pursuit.gd) setzt im Modus `--live` die Restzeit der Ampel auf null. In diesem Lauf blieb nach 214,2 s nur noch Redneck übrig.

Mit **Eigen** führt Vegas 0,507 s vor der schnellsten Windows-Spitze. Es folgen Monster (45,458 s), Redneck (45,958 s), Enforcer (47,958 s) und Banana (50,067 s). Der Bus scheidet 0,207 s später als im spätesten der drei Windows-Läufe aus. Der Abstand von 6,633 s zwischen dem ersten und fünften Gegner ist aus den ungerundeten Uhrwerten berechnet. Er liegt 0,713 s über dem größten beobachteten Windows-Abstand.

Die drei Windows-Läufe liefern einen beobachteten Bereich. Für Rundenzeiten gibt es hier keine vorgegebene Toleranz. Kontaktverlauf, Bildzeiten und Zufallsfolge der drei Originalfahrten sind nicht vollständig gespeichert. Aus den unterschiedlichen Ergebnissen lässt sich kein allgemeiner Faktor für die KI-Geschwindigkeit ableiten.

## Weitere belegte Zielzeiten

Für Kanada existieren außerdem Ergebnislisten mit aktivem Spieler. Die Tests setzen die Zeiten und Positionen zur Prüfung der Wertung. Um diese Rennen als Fahrt zu wiederholen, fehlten die zugehörigen Eingaben und Kontakte.

| Quelle | Klasse und Spieler | Windows-Ergebnis |
|---|---|---|
| [Einzelrennen](../0.0.62/README.md), [results.gd](../../game/tests/results.gd) | Profi, School Bus | Drei Runden. Monster 129,660 s, Banana 138,406 s, Enforcer 138,605 s, Vegas 139,813 s, Bus 140,461 s und Redneck 143,169 s. |
| [Zielkamera](../0.0.63/README.md), [spectator.gd](../../game/tests/spectator.gd) | Einsteiger, School Bus | Platz fünf nach 164,810 s. Letzter Gegner nach 175,862 s. |
| [Meisterschaft](../0.0.64/README.md), [championship.gd](../../game/tests/championship.gd) | Einsteiger, School Bus und Monster in zwei Rennen | Bus auf Platz vier nach 165,712 s, Monster auf Platz drei nach 168,747 s. Die sechs USA-Startplätze nach der Monster-Fahrt sind ebenfalls hinterlegt. |

## Historische Reihen und Reproduktion

Die [873 kanadischen Befehle](../0.0.46/README.md), [2.757 Radwinkel](../0.0.47/README.md), [2.408 Änderungen der Lenkung](../0.0.124/README.md), [44 Wegentscheidungen](../0.0.145/README.md), [1.016 isländischen Befehle](../0.0.152/README.md) und [35 Positionen nach zwei Sekunden](../0.0.153/README.md) sind als frühere Ergebnisse dokumentiert. Die vollständigen Rohreihen lagen hier für die optionalen JSON-Vergleiche nicht vor. Sie gehen nicht in die neuen Trefferzahlen ein.

Aus dem Repository-Stamm mit Godot 4.8 stable `6b1d9928d`. Die 13 bestehenden Testskripte in den folgenden Befehlen liefen in der Classic-Grundmessung ohne Fehler. Die Zusatzmessungen geben die Abstände aus und verwenden dieselben in den Tests hinterlegten Werte. Ein erfolgreicher Programmlauf bestätigt den vollständigen Ablauf der Messung. Die Abweichungen zu Windows sind oben gesondert ausgewiesen. Für die Wiederholungen in beiden Varianten diente eine Kopie des 0.0.336-Projekts mit denselben konvertierten Spieldaten. `--fixed-fps 15` setzt den Bildtakt im Test. Die Physik bleibt bei 120 Hz, das Gegnerfeld bei 72 Hz.

```bash
set -e
work=$(mktemp -d)
export XDG_DATA_HOME="$work/data" XDG_CONFIG_HOME="$work/config" XDG_CACHE_HOME="$work/cache"
project=build/Klassik-Godot-F5/current
godot="$HOME/.local/bin/godot4.8"
for test in rival_inputs rival_motion rival_jumps rival_clock signs returns rails contacts turbo; do
    "$godot" --headless --path "$project" --script "res://tests/$test.gd"
done
for test in impulses crests; do
    "$godot" --headless --fixed-fps 120 --path "$project" --script "res://tests/$test.gd"
done
"$godot" --headless --fixed-fps 120 --path "$project" --script "$PWD/reports/0.0.336/abgleich.gd"
for test in results pursuit; do
    "$godot" --headless --fixed-fps 15 --path "$project" --script "res://tests/$test.gd"
done
"$godot" --headless --fixed-fps 15 --path "$project" --script res://tests/pursuit.gd -- --live
"$godot" --headless --fixed-fps 120 --path "$project" --script "$PWD/reports/0.0.336/abgleich.gd" -- varianten
"$godot" --headless --fixed-fps 120 --path "$project" --script "$PWD/reports/0.0.336/abgleich.gd" -- raster
"$godot" --headless --fixed-fps 15 --path "$project" --script "$PWD/reports/0.0.336/verfolgung.gd" -- varianten
profile=$(find "$XDG_DATA_HOME" -name profi-verfolgung-start.cfg -print -quit)
grep -q 'variant="eigen"' "$profile"
cp "$profile" "$(dirname "$profile")/serie-start.cfg"
for test in rival_inputs rival_motion; do
    "$godot" --headless --path "$project" --script "res://tests/$test.gd"
done
```
