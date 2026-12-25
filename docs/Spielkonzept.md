# Vollquer – Nachtschicht in Funkenau

Spielkonzept und technische Spezifikation. Die Abschnittsnummern entsprechen den Seiten der PDF-Fassung.

- [02 · Eine Runde vor Feierabend](#s02)
- [03 · Vom Start bis zum Fotofinish](#s03)
- [04 · Sehen, lenken, reagieren](#s04)
- [05 · Eine Stadt in einer Nacht](#s05)
- [06 · Zwölf Autos, zwölf Fahrstile](#s06)
- [07 · Warum ein Auto ausbricht](#s07)
- [08 · Ein Treffer hat eine Richtung](#s08)
- [09 · Schub oder Werkzeug?](#s09)
- [10 · Bauteile mit Konsequenzen](#s10)
- [11 · Sechs Viertel, zwölf Rundkurse](#s11)
- [12 · Kranbogen](#s12)
- [13 · Die letzte Nachtschicht](#s13)
- [14 · Was ein Rennabend einbringt](#s14)
- [15 · Ein Gegner darf sich verschätzen](#s15)
- [16 · Vier Pokale und eigene Serien](#s16)
- [17 · Von der Linie zum Rennen](#s17)
- [18 · Acht Plätze, eine Wertung](#s18)
- [19 · Welche Engine passt?](#s19)
- [20 · Ein Rennen, mehrere Ansichten](#s20)
- [21 · Woran wir das Spiel messen](#s21)
- [22 · Die erste fahrbare Runde](#s22)
- [23 · Von der Demo zur Werkstatt](#s23)
- [24 · Die vollständige Saison](#s24)
- [25 · So beginnt die Umsetzung](#s25)
- [26 · Quellen und offene Fragen](#s26)

<a id="s02"></a>
## 02 · Eine Runde vor Feierabend

Drei Kurven vor dem Ziel zieht ein Kurzbus mit dir gleich. Dein Kleinwagen hat einen krummen Querlenker. Nimmst du die schnelle Schotterspur oder die Werkstattgasse, damit du in der letzten Kehre wieder voll einlenken kannst?

### Vollquer – Nachtschicht in Funkenau

Ein dreidimensionales Rennspiel aus schräger Vogelperspektive. Acht sehr unterschiedliche Fahrzeuge kämpfen auf kurzen Rundkursen um die beste Linie. Wer spät bremst, kann innen vorbeiziehen. Wer dabei zu viel Bremskraft abruft, hat weniger Haftung zum Lenken übrig.

### Die wichtigste Entscheidung fällt auf der Strecke

Jede Runde hat eine Werkstattgasse. Sie kostet Weg und beseitigt einen Teil des Schadens. Ein intaktes Auto lädt dort stattdessen Schub nach. Die andere Route spart Meter, fordert aber Reifen und Fahrwerk. Hinter der Gabelung müssen beide Linien echte Überholchancen bieten.

| Was zuerst zählt | Spielbarer Zwischenstand | Ziel der Vollversion |
| --- | --- | --- |
| Fahrgefühl | Kleinwagen, Coupé und Buggy | 12 eigenständige Fahrzeuge, 8 Teileplätze |
| Rennen | Kranbogen, 3 Runden, 7 Bots | 12 Kurse, 6 Rückrichtungen, 4 Pokale |
| Fortschritt | Freies Rennen mit Neustart | 6 Kapitel, 30 Aufträge, 14 Bauteile |
| Gemeinsam fahren | Erster Netztest nach dem Einzelrennen | 2–8 Menschen, KI, eigener Server, Streckentausch |

### Lesepfad

Seiten 3–10 erklären das Fahren, Seiten 11–18 Strecken, Karriere und Mehrspieler. Ab Seite 19 folgen Technik und Prüfkriterien. Die Arbeitsaufträge stehen auf den Seiten 22–25, die Quellen auf Seite 26.

### Plattform und Umfang

Windows und Linux mit Tastatur oder Gamepad bilden den ersten Zielmarkt. Alle Rennen und die Karriere funktionieren offline. Eine offene Welt und ein öffentlicher Ranglistendienst bleiben außerhalb der ersten Version. Die Werkstatt verbindet die Stadtteile über eine Veranstaltungskarte.

Planungsstand 1.0 vom 25. Dezember 2026. Namen, Umfang, Messziele und Balancewerte sind Entwürfe. Der technische Kurztest ist auf Seite 19 separat ausgewiesen.

<a id="s03"></a>
## 03 · Vom Start bis zum Fotofinish

Ein Standardrennen soll ungefähr zwei bis fünf Minuten dauern. Der Spieler soll die nächste Kurve bereits sehen, während er noch entscheidet, wie er aus der aktuellen herausbeschleunigt.

### Vor dem Start

Schnelles Rennen öffnet Fahrzeug, Kurs und Regeln auf einem Bildschirm. Die Vorschau zeigt beide Routen, Beläge, Gefahren und den Leistungsdeckel. Einen ungeeigneten Aufbau kann man als passende Serienvariante leihen. Nach drei Lichtsignalen gibt der Rennleiter Gas und Lenkung frei. Die erste Runde beginnt beim Startsignal.

| Abschnitt | Verbindliche Regel |
| --- | --- |
| Runden zählen | Nur die Folge K1, K2, K3, K4 und Ziellinie in Fahrtrichtung zählt am Kranbogen. Die erste Querung vor K1 zählt nie. Der umgekehrte Kurs hat eigene Tore und Startplätze. |
| Abkürzungen | Legale Äste sind Teil des Streckengraphen. Mehr als 1 s komplett außerhalb des erlaubten Korridors blendet eine Warnung ein. Nach 3 s oder bei ausgelassenem Pflichtsektor folgt die Rücksetzung. |
| Zurücksetzen | Letzter sicherer Anker vor dem nächsten Pflichttor, 1,5 s Stillstand bei laufender Uhr. Für höchstens 2 s ohne Fahrzeugkontakt. Bei Überlappung freien Ersatzanker nutzen. Keine Extras, bis der Wagen wieder greifbar ist. |
| Position | Runde, bestätigter Sektor und normierter Fortschritt im Sektor. Beide Äste laufen zwischen Teilung und Zusammenführung von 0 bis 1. Keine globale Suche nach dem nächsten Straßenpunkt. |
| Zieleinlauf | Den Schnitt der vorderen Messmarke mit der Torebene zwischen zwei Ticks interpolieren. Bei exakt gleicher Zeit entscheidet die Reihenfolge am letzten Tor, dann der Startplatz. |
| Nachlauf | 30 s nach dem ersten Zieleinlauf endet der Lauf. Übrige Fahrer werden nach Fortschritt als DNF (nicht im Ziel) sortiert und erhalten keine Punkte. Zeitfahrt hat keine Nachlaufregel. |

### Noch eine Runde

Ergebnis mit Zeitabstand, bester Runde, Schaden und Gründen für Strafen. Eine Taste wiederholt offline mit derselben Konfiguration. Die zweite öffnet die Werkstatt mit dem zuletzt gefahrenen Auto.

<a id="s04"></a>
## 04 · Sehen, lenken, reagieren

Die Kamera folgt der Straße weich voraus. Ein driftendes Heck darf die Fahrtrichtung auf dem Bildschirm nicht plötzlich umdrehen.

### Kamera im Standardprofil

Perspektivische Kamera, 54° Blickwinkel unter der Horizontalen, vertikales Sichtfeld 48°. Höhe von 24 auf 38 m mit der Geschwindigkeit erhöhen. Wagen bei etwa 62 % der Bildhöhe halten. Blickziel entlang der Route um 6–24 m vorziehen. Einen Bremswarnpfeil einblenden, wenn die nächste Kehre noch außerhalb des Bildes liegt.

### Drift, Sprung und Verdeckung

Gierwinkel aus geglätteter Bewegungsrichtung und Streckentangente ableiten, Drehgeschwindigkeit auf 90°/s beschränken. Beim Rückwärtsfahren den letzten Vorwärtswinkel halten. Über Kuppen die Straßenhöhe filtern, den Horizont beim Überschlag stabilisieren. Verdeckende Dächer und Baumkronen ausblenden. Optional feste Nordrichtung.

| Aktion | Tastatur | Gamepad |
| --- | --- | --- |
| Gas und Bremse | W / S oder ↑ / ↓ | RT / LT |
| Lenkung | A / D oder ← / → | Linker Stick |
| Handbremse | Leertaste | A |
| Schub halten | Umschalt links | RB |
| Power-up einsetzen | E | X |
| Rückblick halten | Q | LB |
| Rücksetzen, 0,7 s halten | R | Y |
| Pause oder Online-Menü | Esc | Menü |

### Eingaben mit Rückmeldung

Digital von neutral bis Volleinschlag in 0,18 s, Rücklauf in 0,12 s. Analog mit 8 % einstellbarer Totzone beginnen. Unter 2 km/h nach 0,35 s gehaltenem Bremsbefehl in den Rückwärtsgang wechseln. Vorwärtsfahrt hat erst nach Neutralstellung wieder Vorrang. Alle Belegungen sind änderbar.

### Barrierefreiheit

Text und Symbole skalierbar, getrennte Regler für Kameradrehung, Wackeln, Vibration und Blitze. Lenkhilfe und automatische Beschleunigung einzeln schaltbar. Online pausiert das Rennen beim Öffnen des Menüs nicht.

<a id="s05"></a>
## 05 · Eine Stadt in einer Nacht

Am Anfang steht die Sonne tief über den Kranbahnen. Nach dem Finale geht sie hinter dem Sendemast auf. Jedes Viertel soll an Farbe, Geräusch und Straßenrand zu erkennen sein.

### Form und Maßstab

Kompakte 3D-Karosserien mit kräftigen Radläufen, klaren Dachformen und eigenem Lichtband. Ein übergroßer Gepäckträger kennzeichnet den Kurierwagen, vier runde Dachlüfter den Bus. Die Silhouette muss noch aus 38 m Höhe lesbar sein. Kollisionskörper folgen dem Chassis. Antennen, Spiegel und Ladung bleiben Dekoration.

### Farb- und Lichtregie

Die Gießerei beginnt in warmem Kupfer, die Altstadt erhält cremefarbene Fassaden, der Forst tiefes Grün. Weißer Staub kündigt den Tagebau an, blaues Streiflicht das Stauwerk. Auf dem letzten Pass setzen bernsteinfarbene Tore Punkte in den Schnee. Streckenposten stehen hinter den Banden.

| Anzeige | Ort und Verhalten |
| --- | --- |
| Position und Runde | Links oben groß „3/8“ und „2/3“. Im Zeitfahren steht hier das Delta zum persönlichen Geist. |
| Richtung und Gefahr | Am oberen Rand nur die nächste Kurve, ein Gefahrensymbol und die Restdistanz. Keinen Pfeil mitten auf der Ideallinie platzieren. |
| Minikarte | Rechts oben. Beide Äste und der Schraubenschlüssel sind immer sichtbar. Dreiecke markieren Gegner, ein Ring das eigene Auto. |
| Schub und Item | Unten rechts neben dem Tempo. Getrennte Formen für Akku und Einmalgegenstand. Bei Sperre bleibt die Restdauer lesbar. |
| Schaden | Unten links vier Bauteilsymbole mit Schraffur und Zahlen. Beim Treffer kurz die betroffene Seite und die messbare Folge nennen. |

### Was der Spieler hört und fühlt

Motor nach Last und Drehzahl mischen. Schlupf löst Reifenquietschen aus, Kies prasselt in die Radhäuser. Der Bus lässt beim Bremsen Luft ab, der Elektrosprinter pfeift beim Beschleunigen. Ein kurzer Doppelklick bestätigt die Reparatur. Gefahren immer akustisch und grafisch ankündigen. Musik getrennt regelbar, nur eigene oder passend lizenzierte Aufnahmen verwenden.

<a id="s06"></a>
## 06 · Zwölf Autos, zwölf Fahrstile

Für das erste Rennen stehen Kleinwagen, Coupé und Buggy bereit. Die übrigen Fahrzeuge bringen neue Stärken und Schwächen mit. Jeder Wagen soll sich auch ohne Blick auf die Werte erkennen lassen.

| Wagen und Typ | Antrieb | kg / kW | km/h | PI | Fahrverhalten |
| --- | --- | --- | --- | --- | --- |
| Kiesel 73 · Kleinwagen | FWD | 860 / 86 | 169 | 390 | Dreht eng ein, schiebt bei Vollgas über die Vorderachse. |
| Kranich S · Sportcoupé | RWD | 1150 / 130 | 198 | 435 | Schnell auf der Geraden. Das Heck reagiert früh auf Gas. |
| Wildling · Geländebuggy | AWD | 1020 / 106 | 162 | 415 | Langer Federweg, gute Landungen, viel Luftwiderstand. |
| Linie Acht · Kurzbus | RWD | 2750 / 210 | 151 | 380 | Träge beim Einlenken, stabil im Gedränge. |
| Eilfracht · Kastenwagen | FWD | 1640 / 151 | 174 | 400 | Viel Zug untenherum, verlangt frühes Bremsen. |
| Bergwacht · Einsatzkombi | AWD | 1580 / 191 | 203 | 470 | Traktionsstark am Kurvenausgang, schwer beim Umsetzen. |
| Hofhund · Abschleppwagen | RWD | 2300 / 206 | 163 | 410 | Robuste Front, leichtes Heck auf losem Boden. |
| Mücke R · Roadster | RWD | 770 / 102 | 184 | 465 | Leichtfüßig im Slalom, empfindlich bei Kontakt. |
| Dreckspatz · Rallyeauto | AWD | 1230 / 178 | 193 | 505 | Kurze Gänge, guter Antritt nach einer Kehre. |
| Presswerk · Monstertruck | AWD | 2980 / 349 | 171 | 475 | Große Räder schlucken Kanten, hoher Schwerpunkt. |
| Zweiklang · Mittelmotor-GT | RWD | 1310 / 232 | 227 | 550 | Liegt ruhig in langen Bögen, reagiert auf Lastwechsel. |
| Lichtbogen · Elektrosprinter | AWD | 1640 / 285 | 218 | 570 | Sofortiges Drehmoment, feste Übersetzung, schwere Batterie. |

FWD bezeichnet Frontantrieb, RWD Heckantrieb und AWD Allradantrieb. Die Geschwindigkeit ist das Ziel auf ebener Strecke ohne Schub. PI steht für Leistungsindex und begrenzt die Startzulassung.

### Ein Vergleich vor dem ersten Kauf

Der Kiesel soll 100 km/h in 8,3 s erreichen, der Kranich in 7,1 s und der Wildling in 7,8 s. Auf losem Untergrund soll der Buggy den Sprint gewinnen. Radstände, Beschleunigungsziele und Freischaltungen stehen im Datenkatalog.

<a id="s07"></a>
## 07 · Warum ein Auto ausbricht

Ein Reifen hat begrenzte Haftung. Wer gleichzeitig hart bremst und scharf einlenkt, verlangt zu viel. Dieses Prinzip verbindet realistische Reaktionen mit gut dosierbarer Arcade-Steuerung.

### Vier Kontaktstellen pro Wagen

Das Chassis hat Masse, Trägheit, Radstand und Schwerpunkt. Pro Rad den Boden entlang der Federung abtasten, die eigene Karosserie ausschließen und die Geschwindigkeit am Kontaktpunkt auswerten. Federweg und Dämpfung liefern eine positive Radlast. Bei fehlendem Bodenkontakt fallen Reifenkräfte weg. Eine sanfte Flugstabilisierung darf nur das Drehmoment verändern.

### Kraftaufbau pro Physikschritt

Aus Gaspedal, Drehmomentkurve, Gang, Achsübersetzung und Wirkungsgrad das Radmoment ableiten. Drehzahl des Rads integrieren. Umfangsgeschwindigkeit und Längstempo liefern den Schlupf, die seitliche Geschwindigkeit den Schräglaufwinkel. Bei Schrittgeschwindigkeit den Nenner begrenzen und in einen ruhenden Haltemodus überblenden.

### Vereinfachtes Startmodell

Fz = max(0, k · Einfederung + c · Einfedergeschwindigkeit). Den Betrag aus Längs- und Querkraft gemeinsam auf µ · Fz begrenzen. Kräfte am Radkontakt anwenden, damit Bremsnicken und Lastwechsel entstehen. Bereits simulierte Lastverlagerung kein zweites Mal addieren.

| Belag | Startwert µ | Spürbare Wirkung |
| --- | --- | --- |
| Asphalt, trocken | 1,00 | Kurzer Bremsweg, direkter Aufbau der Seitenkraft |
| Beton / Pflaster | 0,94 / 0,85 | Etwas längere Bremszone in der Stadt |
| Asphalt, nass | 0,76 | Früher vom Gas gehen und weicher einlenken |
| Schotter / Lehm | 0,68 / 0,60 | Mehr Schlupf und höherer Rollwiderstand |
| Holz, nass / Schnee | 0,56 / 0,45 | Stark verringerte Seitenführung |

### Hilfen und Grenzen

Automatik mit getrennter Hoch- und Rückschaltschwelle. ABS reduziert Bremsmoment bei Blockierneigung. Traktionskontrolle nimmt Antriebsmoment zurück. Gegenlenkhilfe nur bei erkennbarem Ausbrechen, nie zum Folgen der Strecke. Bei 120 km/h den maximalen Lenkwinkel zunächst von 32° auf 11° reduzieren. Alle Zahlen werden im Fahrversuch kalibriert.

<a id="s08"></a>
## 08 · Ein Treffer hat eine Richtung

Eine schrammende Leitplanke hinterlässt Lackspuren. Ein harter Einschlag vorne links kann dagegen den Antrieb und das Fahrwerk beeinträchtigen. Der Wagen soll bis zur nächsten Werkstattgasse fahrbar bleiben.

### Schaden aus dem Aufprall ableiten

Pro Kontaktpaar die relative Annäherung entlang der Kontaktnormalen unmittelbar vor dem Stoß in m/s bestimmen. Die stärkste Berührung der Kontaktphase zählt einmal. Erst nach 0,2 s Trennung neu werten. Räder auf regulärer Fahrbahn lösen keinen Karosserieschaden aus. Bei Mehrfachkontakt den von Jolt geschätzten Impuls nur ergänzend nutzen [4].

### Startformel für den Prototyp

D = min(45, 0,20 × max(0, v_n − 3)²) × Schutzfaktor. Das ergibt bei 20, 40 und 60 km/h senkrecht gegen die Wand rund 1,3 / 13,2 / 37,4 Punkte vor Schutz. Einen Kontakt auf die betroffenen Zonen verteilen, dann jede Zone auf 0 bis 100 begrenzen.

| System | Typische Verteilung | Folge bei 100 Punkten |
| --- | --- | --- |
| Antrieb | Front 60 %, Heck 30 % | 20 % weniger Motormoment |
| Fahrwerk | Front 25 %, Seite 65 % | 12 % weniger maximale Seitenkraft |
| Bremsen | Front 15 %, Seite 20 %, Heck 20 % | 15 % weniger Bremsmoment |
| Schubspeicher | Seite 15 %, Heck 50 % | 40 % weniger Laderate |

### Bei der nächsten Kurve spürbar

Nach 60 Punkten Fahrwerkschaden bleiben 92,8 % der möglichen Seitenkraft. Repariert der Service davon 25 Punkte, sind es wieder 95,8 %. Im HUD wechselt das Fahrwerksymbol von Orange auf Gelb und zeigt den neuen Wert an.

### Reparieren und weiterfahren

Folgen linear skalieren. Ab 30 Punkten sichtbare Delle, ab 60 Flattern oder Funken, ab 85 Warnanzeige. Die Servicegasse baut 25 Punkte ab, zuerst am stärksten beschädigten System, Rest weiterverteilen. Bei Gleichstand gilt die Tabellenreihenfolge. Kein Rennausfall durch Schaden im Standardmodus.

### Grenzfälle

Fährt ein Wagen über das Dach, folgt nach 2 s Stillstand die normale Rücksetzung. Schaden und aufgesammelte Extras bleiben erhalten. Zwischen Läufen repariert die Werkstatt gratis. Im Zeitfahren und bei deaktiviertem Schaden haben Kollisionen keine bleibenden Folgen. Lose Karosserieteile bleiben rein optisch.

<a id="s09"></a>
## 09 · Schub oder Werkzeug?

Der wiederaufladbare Schub gehört fest zum Auto. Daneben bleibt Platz für ein einziges aufgesammeltes Extra. So kann man eine Reparatur aufheben und trotzdem aus einer Kehre heraus beschleunigen.

### Schub ohne Zufall

Start mit 50 von 100 Einheiten. Halten kostet 40 pro Sekunde und erhöht das verfügbare Antriebsmoment um 35 %. Haftgrenze und Drehzahlbegrenzer bleiben aktiv. Eine Sekunde nach dem Loslassen lädt der Speicher am Boden oberhalb von 20 km/h wieder 2 Einheiten pro Sekunde. In der Luft pausiert der Schub. Die Werkstattgasse liefert bei intaktem Wagen 35 Einheiten.

| Extra | Wirkung | Zeitpunkt oder Gegenmittel |
| --- | --- | --- |
| Schubkapsel | Füllt 45 Energie bis zum Limit. | Erst Schub nutzen, dann nachladen. |
| Flicken | Entfernt 20 Schadenspunkte im stärksten betroffenen System. | Bei null Schaden bleibt er im Slot. |
| Prallschutz | Fängt ein Angriffsmittel ab oder halbiert den nächsten Stoßschaden. | Ablauf abwarten oder mit kleinem Angriff auslösen. |
| Klebepad | Nach 0,6 s scharf. Erster Gegner verliert für 1 s 15 % Seitenhaftung. | Seitlich ausweichen oder Schild. |
| Luftstoß | Kegel nach vorn, 12 m, halber Winkel 25°. Nächstes Ziel erhält bis 2 m/s seitlich. | Deckung, Abstand oder Schild. |
| Funkstille | Sperrt den Schub des vordersten sichtbaren Ziels im 20°-Halbkegel bis 18 m. | Aus der Linie fahren oder Schild. |
| Profilband | Auf losem Grund 12 % mehr Haftung, gedeckelt bei trockenem Asphalt. | Auf festem Boden wirkungslos. |
| Windfang | Mindert den Luftwiderstand um 30 %. | Vor einer Geraden einsetzen. |

### Verteilung und Gegenwehr

Je Reihe drei Symbole auf getrennten Spuren. Gleiche Auswahl für alle, aus dem Rennstartwert je Runde und Reihe abgeleitet. Pro Fahrer und Reihe höchstens ein Extra je Runde. Ein voller Slot lässt die Reihe unberührt. Für jeden Fahrer die genommene Reihe ausblenden. Bei Überlappung zählt zuerst der frühere Schnitt, dann die kleinere ID.

Keine Angriffe in den ersten 5 s. Luftstoß nur auf ein sichtbares Ziel, Funkstille auf das am weitesten vorn platzierte gültige Ziel. Verfehlt ein gerichtetes Extra sein Ziel, bleibt es erhalten. Nach einem Treffer schützt eine 2-s-Sperre gegen weitere negative Effekte. Keine Fallen im Service, am Start oder an Rücksetzpunkten.

<a id="s10"></a>
## 10 · Bauteile mit Konsequenzen

Eine kurze Achsübersetzung lässt den Wagen aus engen Kurven springen, kann aber auf der Zielgeraden zu früh in den Begrenzer führen. Vor dem Kauf ist eine Probefahrt mit dem eigenen Vergleichsgeist kostenlos.

| Bauteil | Credits | +PI | Wirkung gegenüber Serie |
| --- | --- | --- | --- |
| Straßensatz | 900 | 20 | +7 % Haftung auf festem Belag, −8 % auf losem |
| Stollensatz | 900 | 18 | +10 % auf losem Boden, −5 % auf festem |
| Sportbeläge | 1100 | 14 | +14 % Bremsmoment, 2 Prozentpunkte mehr hinten |
| Asphaltkit | 1400 | 15 | +15 % Federrate, Karosserie 25 mm tiefer |
| Langhub | 1400 | 14 | +18 % Federweg, Karosserie 35 mm höher |
| Kurze Achse | 1200 | 12 | +10 % Achsübersetzung, früher am Drehzahllimit |
| Lange Achse | 1200 | 8 | −7 % Achsübersetzung, weniger Zug am Rad |
| Drehmomentkit | 1900 | 32 | +10 % mittleres Drehmoment, +12 kg |
| Leistungsstufe | 3100 | 50 | +16 % Drehmoment bei hoher Drehzahl, +22 kg |
| Sperre | 1750 | 18 | +0,22 Sperrgrad, +6 kg, schiebt eher geradeaus |
| Leichtbau | 2600 | 34 | −6 % Grundmasse, +12 % Aufprallschaden |
| Schutzrahmen | 1550 | 4 | −22 % Aufprallschaden, +45 kg |
| Großer Speicher | 1850 | 16 | +25 Einheiten Kapazität, +18 kg |
| Schnelllader | 1650 | 14 | +35 % Laderate, −15 Einheiten Kapazität |

### Acht Einbauplätze

Reifen, Bremsen, Fahrwerk, Antrieb, Motor, Differenzial, Karosserie und Speicher. Pro Platz gilt genau eine Variante oder Serie. Der PI ist die Summe aus Fahrzeugwert und eingebauten Teilen. Leistungswerte immer vom Serienzustand neu aufbauen. Prozentuale Massenänderungen vor festen Kilogramm addieren. Lack, Felgenfarbe und Startnummer verändern den PI nicht.

### Beispiel für die Klasse bis 460

Der Kranich S startet mit 435 PI. Straßenreifen ergeben 455 und lassen ihn zu. Die kurze Achse würde ihn auf 467 bringen. Vor dem Umbau zeigt das Menü die betroffenen Veranstaltungen und bietet das letzte zulässige Setup an.

<a id="s11"></a>
## 11 · Sechs Viertel, zwölf Rundkurse

Eine markante Silhouette kündigt die nächste Schlüsselstelle an. Alle Kurse haben eine Gabelung mit Service auf der längeren Linie. Die folgenden Längen beziehen sich auf die Hauptroute.

| Kurs | Meter | Belag | Blickfang und Entscheidung |
| --- | --- | --- | --- |
| T01 Kranbogen * | 1064 | Asphalt | Gelber Kran, weite Startkurve. Werkhalle mit Service oder Schotter durch den Gießhof. |
| T02 Schmelzwerk | 1280 | Beton | Dampf vor der Doppelkehre. Unter dem Rohr hindurch oder zum Service am Kühlturm. |
| T03 Bachgasse * | 1120 | Pflaster | Torhaus, Brunnen und Straßenbahnschienen. Enger Torbogen oder breite Marktumfahrung. |
| T04 Ringdepot | 1490 | Asphalt | Eine leere Tram quert nach Warnsignal. Lange Bahnsteigseite oder holprige Wartungsrampe. |
| T05 Fichtengrat * | 1620 | Schotter | Serpentinen und ein Aussichtsturm. Forstweg über eine Kuppe oder Talstraße. |
| T06 Sägewerk | 1360 | Holz | Nasse Bohlen hinter der Halle. Sprung über den Bach oder ebene Holzbrücke. |
| T07 Salzstufe * | 1710 | Schotter | Helle Terrassen, dunkle Förderbänder. Steile Abfahrt innen oder befestigter Außenbogen. |
| T08 Kipplader | 1540 | Lehm | Ein Muldenkipper kreuzt nach gelbem Blinklicht. Bodenwellen im Abbau oder Weg zur Waage. |
| T09 Uferstrom * | 1830 | Asphalt | Nasser Damm und Schleusentore. Schmale Staumauer oder weiter Kraftwerksbogen. |
| T10 Turbinenhof | 1440 | Beton | Fahrbahn auf zwei Höhen im Maschinenhaus. Bodenrinne unter der Brücke oder obere Galerie. |
| T11 Antennenweg * | 1940 | Schnee | Waldschatten, Funkmast und geräumte Kehren. Schneise im Tiefschnee oder geräumter Pass. |
| T12 Flutlichtfinale | 2080 | Asphalt | Vom Sendeturm durch einen Tunnel ins Stadion. Sprung zum Innenfeld oder Steilkurve an der Tribüne. |

* Für diese sechs Kurse ist auch die Gegenrichtung vorgesehen. T01 ist aus den Entwurfsdaten berechnet. Alle weiteren Längen sind Planwerte. Die Belagsspalte nennt den prägenden Untergrund.

### Gefahren mit Vorwarnung

Blinklicht, Ton und Sperrmarkierung beginnen mindestens 3 s vor einer Querung. Eine Spur bleibt frei. Die Bewegung läuft auf der Rennuhr und wird im Zeitfahren deaktiviert. Für die Gegenrichtung müssen Anfahrt, Warnung und sichere Linie eigens geprüft werden.

<a id="s12"></a>
## 12 · Kranbogen

Unter dem gelben Portalkran geht es nach Osten. Nach der ersten Kehre liegt die Entscheidung direkt vor der Windschutzscheibe. Der asphaltierte Außenbogen führt zur Werkstatt, innen kürzt man über den Gießhof ab.

![Streckenplan Kranbogen](Kranbogen.svg)

[Bauplan in Metern](../design/kranbogen.json) · [Datenvertrag](Datenvertrag.md)

| Linie | Strecke | Zwischen den Weichen | Fahrziel |
| --- | --- | --- | --- |
| Werkhalle | 1.064 m | 272 m, Asphalt, 13 m breit | Ruhig einlenken und den Servicepunkt treffen. |
| Gießhof | 1.003 m | 211 m, Schotter, 10 m breit | Vor der Einfahrt abbremsen, früh gerade stellen. |

### Wann lohnt sich die Abkürzung?

Bei durchschnittlich 90 km/h benötigt der Außenbogen rund 10,9 s. Der Gießhof muss dazu im Mittel knapp 70 km/h zulassen. Der Vorteil der Reparatur kommt noch hinzu. Das ist eine Rechnung für den Abgleich beider Linien, keine gefahrene Zeit.

Der Bauplan enthält 14 Knoten, eine Nebenlinie mit fünf Punkten und vier Kontrolltore. Die acht Startplätze liegen in vier Reihen von 12 bis 36 m vor der Linie. Nach K2 beginnt die Teilung. Beide Wege treffen sich vor K3. Die beiden Reihen mit Extras liegen vor K1 und zwischen K3 und K4.

<a id="s13"></a>
## 13 · Die letzte Nachtschicht

Der Werkscup von Funkenau endete vor Jahren mitten im Finale mit einem Stromausfall. Jetzt öffnet eine alte Lehrwerkstatt für eine Nacht ihre Tore. Sechs Teams müssen mitziehen, damit morgens im Stadion wieder ein Rennen stattfinden kann.

### 01   Das offene Tor  /  Mira mit Eilfracht

Mira will den Werkhof eigentlich schon abschließen. Wer die Kurierfahrerin auf ihrer letzten Runde besiegt, bekommt den Schlüssel bis Sonnenaufgang. Jetzt gibt es Straßen- und Stollenreifen.

### 02   Der letzte Wagen  /  Cem mit Linie Acht

Cem fährt die letzte Schicht der Linie Acht. Er leiht dem Team die Zeitmessung aus dem Depot, wenn es den Fahrplan schlägt. Der Laden führt nun Sportbeläge.

### 03   Kein Empfang  /  Jule mit Bergwacht

Jule verliert im Funkloch den Kontakt zum Werkhof. Die Crew markiert die Waldkehren mit reflektierenden Tafeln und gewinnt die Bergwacht als Streckenposten. Das Asphaltkit und das Langhubfahrwerk werden verfügbar.

### 04   Staubzeichen  /  Enno mit Presswerk

Enno baut aus Abraum eine Rampe und wettet auf seinen Monstertruck. Auf der Nebenstrecke über die Lkw-Waage kann ein leichter Wagen ihn bei der Landung abfangen. Enno spendiert der Werkstatt das Werkzeug für Sperrdifferenziale.

### 05   Licht an  /  Bo mit Zweiklang

Bo bietet Strom fürs Flutlicht. Am alten Schaltpult entdeckt er das defekte Relais, das den letzten Cup lahmlegte. Die Crew setzt es instand. Die Werkstatt bietet nun zwei Leistungsstufen für den Motor an.

### 06   Die Nachtschicht  /  Rika mit Lichtbogen

Rika hat den alten Cup nach dem Stromausfall abgebrochen. Diesmal fährt sie selbst mit. Im Ziel übergibt sie der Werkstatt die Leitung der nächsten Saison. Als Andenken gibt es die Lackierung der Nachtschicht.

### Die eigene Meisterschaft als Epilog

Nach dem Abspann fragt Mira per Funk, wo der nächste Cup beginnt. Direkt aus der Werkstatt kann man einen eigenen Kurs zeichnen, ihn mit sieben Computerfahrern abnehmen und für Freunde als erstes Rennen eines privaten Pokals freigeben. Der Abspann bleibt ohne Editor und ohne Internet erreichbar.

<a id="s14"></a>
## 14 · Was ein Rennabend einbringt

Pro Kapitel stehen vier Vorläufe offen. Drei verschiedene Erfolge schalten das Duell frei. Wer keine Zeitfahrt mag, kann über die drei Feldrennen weiterkommen. Alle 30 Aufträge bleiben wiederholbar.

| Kapitel | Kurs A / B | PI bis | Ziel auf A | Neue Fahrzeuge nach Sieg |
| --- | --- | --- | --- | --- |
| Gießerei | T01 / T02 | 460 | 56 s | Linie Acht, Eilfracht |
| Altstadt | T03 / T04 | 490 | 61 s | Bergwacht, Hofhund |
| Forst | T05 / T06 | 520 | 83 s | Mücke R, Dreckspatz |
| Tagebau | T07 / T08 | 555 | 90 s | Presswerk, Zweiklang |
| Stauwerk | T09 / T10 | 595 | 88 s | Lichtbogen |
| Sendekamm | T11 / T12 | 640 | 102 s | Finaldesign |

### Fünf Veranstaltungen pro Kapitel

Auf A zählt im Auftakt Platz 5 oder besser. Die fliegende Zeitfahrt auf A verlangt eine gültige Runde innerhalb des Tabellenwerts. Auf B gilt Platz 4, auf A in Gegenrichtung Platz 3. Im Duell auf B zählt nur der Sieg. Alle Läufe außer der Zeitfahrt gehen über drei Runden. Im Duell fehlen Items, Schub und Service bleiben aktiv.

### Startkapital und Einkauf

1.200 Credits, drei Starter. Beide Reifensätze sind als Probeteile für den Hof verfügbar. Im Laden gibt es zunächst Antrieb, Karosserie und Speicher. Nach dem ersten Duell werden die Reifen auch für Rennen kaufbar. Weitere Gruppen folgen der Geschichte. Freigeschaltete Wagen kosten nichts. Ein Teilkauf gilt für die ganze Garage, Wechsel und Rückbau sind gratis.

### Keine Sackgasse durch Fehlkäufe

Jeder Vorlauf zahlt beim ersten Erfolg 1.000 Credits, ein Duell 2.000. Danach bringt ein erneuter Erfolg 300. Niederlagen kosten nichts. Nach 24 Pflichtabschlüssen stehen vor Ausgaben 31.200 Credits zur Verfügung, nach allen 30 sind es 37.200. Für den Einstieg gibt es keine Mindestleistung. Über dem Limit kann man auf Serie zurückbauen.

### Speichern nach dem Zieleinlauf

Pro Profil die Veranstaltung, eindeutige Lauf-ID, Belohnung und Freischaltungen in einer Transaktion sichern. Eine doppelte Ergebnisnachricht darf nichts erneut gutschreiben. Drei Setups pro Auto, fortsetzbare Pokale und eine letzte gültige Sicherung vor jeder Migration vorhalten.

<a id="s15"></a>
## 15 · Ein Gegner darf sich verschätzen

Ein Fahrer mit Vorsprung bremst vor derselben nassen Kurve wie der Spieler. Schwierigkeit entsteht durch Linienwahl, Reaktionszeit und Fehler. Die KI nutzt dieselben Eingaben, Fahrzeugwerte und Regeln.

### Planen, bevor die Kurve beginnt

Den Streckengraphen in Abständen von etwa 2 m abtasten. Aus der Krümmung und der lokalen Haftung eine Zielgeschwindigkeit ableiten. Ausgehend von engen Stellen rückwärts mit dem verfügbaren Bremsweg begrenzen. Vorausblick bei 10 m starten und pro m/s Tempo um 0,45 m verlängern. Bei Kuppen und nassem Belag früher bremsen.

### Überholen und ausweichen

Alle 0,1 s die mittlere, linke und rechte Fahrlinie für 1,2 s voraus abschätzen. Fahrzeugbreite, bevorstehende Engstelle und gegnerische Bewegung einbeziehen. Nur bei freier Lücke wechseln, die Wahl mindestens 0,5 s halten. Bei Überlappung seitlich Platz lassen. Gefahren lösen sofortige Korrekturen aus.

| Stufe | Reaktionszeit | Kurventempo¹ | Verhalten |
| --- | --- | --- | --- |
| Einsteiger | 0,38 s | 82–88 % | Bremst früh und lässt Platz. Nutzt Extras auf Geraden. |
| Club | 0,24 s | 90–95 % | Fährt auf Lücke, plant Reparaturen und spart Schub. |
| Profi | 0,13 s | 96–100 % | Sucht einen besseren Kurvenausgang und verteidigt eine Linie. |

¹ Anteil des berechneten sicheren Zieltempos. Fehler über einen Rennstartwert reproduzierbar streuen. Keine unsichtbaren Leistungsboni. Spieler dürfen einen freiwilligen Anfängerassistenten wählen.

### Rivalen mit erkennbarem Verhalten

Mira nimmt den Gießhof, Cem hält die Innenlinie, Jule vermeidet harte Landungen. Enno lädt für Sprünge, Bo fährt lange Bögen und Rika spart Schub für den Schluss. Alle vergleichen erwartete Fahrzeit mit Schaden, Servicegewinn und Verkehr. Bei 2 s ohne Fortschritt erst rangieren, nach 5 s die reguläre Rücksetzung nutzen.

### Messbare Abnahme

20 Rennen je Richtung mit sieben Bots und einem automatisierten Testfahrer. Mindestens 95 % der Bot-Starts erreichen das Ziel innerhalb der Nachlaufzeit. Kein wiederkehrender Stillstand am selben Knoten. Schwierigkeit zusätzlich mit Menschen testen.

<a id="s16"></a>
## 16 · Vier Pokale und eigene Serien

Jede Meisterschaft besteht aus drei Läufen zu je drei Runden. Das Auto bleibt für die Serie fest. Vor jedem Lauf darf man Reifen, Übersetzung und weitere Teile innerhalb des Limits neu abstimmen.

| Pokal | Läufe in Reihenfolge | PI bis | Extras |
| --- | --- | --- | --- |
| Feierabend | Kranbogen / Bachgasse / Schmelzwerk | 460 | An |
| Walzkante | Fichtengrat / Ringdepot / Sägewerk | 520 | Aus |
| Hochwasser | Salzstufe / Uferstrom / Kipplader | 580 | An |
| Nachtschicht | Turbinenhof / Antennenweg / Flutlichtfinale | 640 | An |

### Punkte bis zum letzten Platz

Von Platz 1 bis 8 gibt es 15, 12, 10, 8, 6, 4, 2 und 1 Punkt. Ausfall und Aufgabe bringen 0. Bei Gleichstand erst Siege, dann zweite, dritte und weitere Plätze zählen. Bleibt Gleichstand, entscheidet die bessere Platzierung im letzten gemeinsamen Lauf, danach die feste Startnummer.

### Beispiel für einen Gleichstand

Mira fährt 1–3–2, Cem 2–1–3. Beide erreichen 37 Punkte und haben dieselbe Anzahl an Siegen, zweiten und dritten Plätzen. Mira gewinnt durch Platz 2 im letzten Rennen.

### Startaufstellung und Unterbrechungen

Lauf eins startet in ausgeloster, gespeicherter Reihenfolge. Danach gehen die vier Bestplatzierten des letzten Laufs untereinander in umgekehrter Reihenfolge ins Rennen. Der Rest startet nach Ergebnis. Zwischen Läufen lokal oder auf dem Server speichern. Ein abgebrochener, noch ungewerteter Lauf beginnt beim Fortsetzen neu.

### Freies Spiel

Einzelrennen mit 1–9 Runden, Probefahrt ohne Zeitdruck und Zeitfahren mit persönlichem Geist. Dort starten alle mit 50 Energie an der Messlinie, ohne Items, Schaden oder bewegliche Hindernisse. Eine Rücksetzung macht die Runde ungültig. Geister sind positionsbasierte Aufzeichnungen ohne Kollision. Zeiten nach Kursversion, Richtung, Regeln und Setup trennen.

### Eigener Pokal

2–8 freigegebene Läufe zusammenstellen, KI-Stärke und PI-Limit festlegen, Schub, Extras und Schaden pro Serie schalten. Freies Spiel, Pokale und Online-Lobbys nutzen den kompletten Leihfuhrpark samt Teilen. Die Story behält ihren eigenen Geldstand.

<a id="s17"></a>
## 17 · Von der Linie zum Rennen

Der Editor erzeugt dieselben Kursdaten wie die offiziellen Strecken. Ein Entwurf darf unfertig gespeichert werden. Erst eine erfolgreiche Prüfung macht ihn für Rennen mit anderen verfügbar.

| Schritt | Werkzeuge und sichtbares Ergebnis |
| --- | --- |
| 1  Straße zeichnen | Thema auswählen, Punkte setzen und schließen. Verschieben, teilen, löschen und einrasten lassen. Beim Ziehen ändern sich Radius, Länge, Breite, Höhenprofil und Steigung live. |
| 2  Höhe bauen | Seitenansicht für Rampen, Brücken, Überhöhung und Tunnel. Fahrbahn, Bande und Kollisionsfläche gemeinsam erzeugen. Separate Ebenen an Kreuzungen sichtbar machen. |
| 3  Wege aufteilen | Zwei Punkte für Ausfahrt und Einmündung wählen. Einen zweiten Ast ziehen. Service und Schotter zuordnen. Zeit und Länge beider Wege gegenüberstellen. |
| 4  Rennen bestücken | Startfeld mit acht Plätzen, gerichtete Tore, Rücksetzpunkte, Items, Warnlichter und Deko aus einem Objektkatalog setzen. Kamera und KI-Linie als Vorschau einschalten. |
| 5  Testen | Direkt ab markiertem Punkt losfahren. Ungültige Tore und zu enge Kurven auf der Karte markieren. Mit einer Taste an derselben Stelle weiterbauen. |
| 6  Freigeben | Eine gültige Runde fahren, beide Äste mit Bots prüfen und einen Lauf mit acht Startern beenden. Titel, Richtung und Vorschau einfrieren. Jede Änderung erzeugt eine neue Version. |

### Was die Freigabe verhindert

Kein geschlossener Hauptweg, Abzweig ohne Rückkehr, überspringbares Pflichttor, Gegenverkehr auf derselben Spur, verdeckte Startfelder, fehlender Bodenkontakt oder zu niedrige Brücke. Startgrenzen für Version 1 sind 9–24 m Breite, 5 m lichte Höhe, 18 % Steigung außerhalb markierter Rampen und mindestens vier Pflichttore. Kollision an der Weiche als gemeinsame Fläche bauen.

### Bearbeiten ohne Datenverlust

Werkzeugwechsel bewahrt die Auswahl. Mindestens 100 Aktionen für Rückgängig und Wiederholen, Autospeicherung je Minute und vor jeder Testfahrt. Gespeichert werden nur bekannte Bauteil-IDs, Transformationswerte und Streckendaten. Der Empfänger erzeugt Straße, KI und Kollision selbst. Unbekannte Dateiversionen klar ablehnen.

<a id="s18"></a>
## 18 · Acht Plätze, eine Wertung

Eine private Lobby verbindet zwei bis acht Menschen. Leere Plätze können Computerfahrer übernehmen. Ein dedizierter Linux-Server führt das Rennen auch dann weiter, wenn der Spieler, der es organisiert hat, die Verbindung verliert.

### Vom Beitritt zur Startampel

Zunächst direkter Beitritt per Adresse und UDP-Port über ENet [5]. Der Server muss für alle Teilnehmer erreichbar sein. Eine öffentliche Lobbyliste, Spielersuche und Vermittlungsserver sind spätere Erweiterungen. Vor dem Start Protokollversion, Streckendaten, Richtung, Regeln und zugelassene Teile abgleichen. Nach dem Bereitsignal startet ein gemeinsamer Servertick.

| Übertragung | Vertrag für den Prototyp |
| --- | --- |
| Eingabe, 60 Hz | Client sendet Tick, Sequenz, Lenkwert, Gas, Bremse, Tasten und letzte Eingaben redundant. Der Server verwirft veraltete oder ungültige Werte. Item-Befehl über eigene Aktions-ID genau einmal werten. |
| Simulation, 120 Hz | Der Server berechnet Fahrzeuge, Bots, Regelzustand, Schaden und Zielfolge. Er akzeptiert keine fertigen Positionen, Zeiten oder Guthaben von Spielern. |
| Zustand, 20 Hz | Pro Auto Pose, Geschwindigkeit, bestätigte Eingabe und veränderliche Werte. Lokales Auto vorhersagen und nach Bestätigung korrigieren. Gegner mit zunächst 100 ms Puffer interpolieren. |
| Ereignisse | Start, bestätigte Extras, Treffer, Zieleinlauf und Ergebnisse zuverlässig auf getrenntem Kanal. Ereignis-ID gegen Duplikate. Bei Wiederbeitritt vollständigen Zustand neu übertragen. |

### Wenn die Verbindung abreißt

Bei 0,25 s Eingabestille Gas lösen und stabilisieren. Ab 2 s übernimmt ein Bot. Den Platz 60 s für dieselbe Sitzung reservieren. Danach fährt der Bot außer persönlicher Wertung zu Ende. Neue Fahrer warten bis zum nächsten Lauf. Beim Serverausfall keine Teilwertung buchen.

### Eigene Strecken im Netz

Nur geprüfte, versionierte Daten bis 1 MiB, 512 Kontrollpunkte und 2.000 Objekte. Größe und Zahlenbereiche vor der Verarbeitung prüfen. Keine Skripte, Pakete, freien Pfade oder externen URLs laden. Alle Beteiligten bestätigen dieselbe Inhaltsprüfsumme. Der Server validiert den Kurs erneut.

<a id="s19"></a>
## 19 · Welche Engine passt?

Empfehlung für den ersten Prototyp ist Godot 4.8-stable mit Jolt und typisiertem GDScript. Der Fahrzeugcontroller bleibt austauschbar. Der erste Vergleich gilt Easy Vehicle Physics und Godot Advanced Vehicle.

| Kandidat | Belegtes Angebot | Entscheidung für Vollquer |
| --- | --- | --- |
| Godot 4.8 und Jolt [1–6] | Freie 3D-Engine unter MIT. Jolt ist integriert. ENet und Betrieb ohne grafische Oberfläche sind dokumentiert. | Als Basis wählen. Eigene Regeln und Werkzeuge gemeinsam nutzen. VehicleBody3D hat laut Dokumentation Grenzen bei realistischer Physik. |
| Easy Vehicle Physics [7] | MIT. Raycast-Fahrwerk, Lenkhilfen, ABS und Sperrdifferenzial. Autor empfiehlt mindestens 120 Hz. | Erster Kandidat wegen Tastatur und Fahrhilfen. Oberfläche für Einzelradkräfte, Schaden und Zustandskorrektur testen. |
| Advanced Vehicle [8] | MIT-Code, separate Mediendaten. Front-, Heck- und Allrad, zwei Reifenmodelle, Differenziale. | Gegenprobe für Reifen und Lastwechsel. Aufwand für Abstimmung, Kosten je Tick und Wartbarkeit vergleichen. |
| Stunt Rally 3 [9] | Eigenständiges Rennspiel mit 3D-Splines, Gelände, Editor und Meisterschaften. | Gute Referenz für den Streckenbau. Ein Umbau beträfe Kamera, Karriere und Netzlogik. |
| SuperTuxKart [10] | Eigenständiger Kart-Racer mit Extras, Pokalen, Geschichte und Online-Modus. | Referenz für lesbare Items und Spielmodi. Das gewünschte Fahrmodell müsste eigens entstehen. |
| TORCS [11] | Modularer Simulator mit Fahrerschnittstelle und automatischen Rennläufen ohne Grafik. | Vorbild für wiederholbare KI-Tests. Für Werkstatt, Streckeneditor und Präsentation wäre ein eigener Spielaufbau nötig. |

### Tatsächlich geprüft am 25.12.2026

Godot 4.8.stable.official.6b1d9928d, Linux, Jolt bei 120 Hz. Acht Quader landeten auf der Testfläche. Vier Strahlen je Körper trafen über 240 Schritte insgesamt 7.680-mal den Boden. Zwei lokale ENet-Teilnehmer tauschten eine Nachricht aus. Exitcode 0.

Die beiden Fahrzeugbibliotheken wurden anhand ihrer Projektseiten beurteilt. Ihr Betrieb unter 4.8, acht fahrende Autos, tatsächliche Tickkosten und eine Verbindung über das Internet sind noch zu testen.

<a id="s20"></a>
## 20 · Ein Rennen, mehrere Ansichten

Spieler, KI und Netzwerk liefern denselben Eingabetyp. Der Rennleiter verarbeitet Regeln unabhängig von Kamera, Ton und Menü. Offline läuft die autoritative Instanz im selben Prozess wie die Darstellung.

| Baustein | Verantwortung und Schnittstelle |
| --- | --- |
| VehicleModel | Seriendaten, Teile und Schaden in aktuelle Parameter übersetzen. InputFrame anwenden. Radlast, Schlupf, Gang, Schub und Zustand für Tests und Netzwerk bereitstellen. |
| TrackBuilder | Kursdaten auf Gültigkeit prüfen. Fahrband, Kollision, Höhenebenen und Graph gemeinsam erzeugen. Die Physik liest den Belag aus Abschnitt und Kontaktposition. |
| RaceDirector | Zustände Lobby, Laden, Start, Rennen, Nachlauf, Ergebnis. Gerichtete Tore, Routenwahl, Zeit und Rücksetzung verarbeiten. Ergebnis pro Lauf-ID nur einmal erzeugen. |
| RaceEffects | Reihen mit Extras, Schadenszonen, Sperren und Servicebesuche nach Tick verarbeiten. Gültige Aktions-IDs nach Verarbeitung vermerken. |
| Driver / Transport | Lokale Geräte, Bot oder Netz liefern identische Wertebereiche. Eingaben serialisieren und serverseitig kontrollieren. Die Anzeige folgt dem bestätigten oder lokal vorausberechneten Zustand. |
| ProfileStore | Versionierte Garage, Credits, Pokale und Fortschritt. Temporäre Datei prüfen, vorherigen Stand sichern, dann atomar ersetzen. Speicherfehler sichtbar machen. |
| Presentation | Fahrzeugmodell, Kamera, Ton, Anzeigen, Menü und Editoroberfläche. Keine Auswertung von Rennregeln aus Animationen oder Bildrate. |

### Reihenfolge je Physikschritt

Eingaben für den Tick auswählen, Effekte und Parameter aufbauen, Kräfte anwenden. Nach dem Physikschritt Kontakte und durchquerte Tore auswerten, dann den Rennzustand veröffentlichen. Schnitte mit schmalen Triggern zwischen alter und neuer Position prüfen. Die Darstellung interpoliert unabhängig [12].

Keinen bitgenauen Gleichlauf verschiedener Rechner voraussetzen. Für die virtuelle Vergleichsfahrt regelmäßig Position und Orientierung speichern. Bei unbekannten Datenversionen Fehlermeldung statt stiller Neuinitialisierung. Für jedes fremde Paket Herkunft, Revision, Lizenztext und Medien getrennt dokumentieren.

<a id="s21"></a>
## 21 · Woran wir das Spiel messen

Diese Grenzwerte sind Abnahmekriterien für die Entwicklung. Sie werden erst nach einem protokollierten Versuch zu Messwerten. Jede Messung nennt Build, Hardware, Einstellungen, Kurs, Fahrer und Startwert.

| Versuch | Bedingung und erwartetes Ergebnis |
| --- | --- |
| Eingabe und Zeit | Mit derselben Eingabespur bei 30, 60 und 144 Bildern/s fahren. Bei 120 Physikschritten/s dürfen 0–100-Zeit und Bremsweg ab 100 km/h um höchstens 2 % voneinander abweichen. |
| Kurven und Sprünge | Jeden Starter zehnmal auf Asphalt und Schotter bremsen. Serienreifen müssen auf Schotter länger brauchen. In der Luft keine Reifenkräfte. Mittlere Beschleunigungszeiten auf Asphalt innerhalb ±10 % der Fahrzeugziele. |
| Fugen und Brücken | 100 Überfahrten bei 120 km/h über ebene Modulnaht. Je 50 Überfahrten oben und unten. Kein falscher Belag, kein fremdes Tor, kein Abheben an der Naht. Zusammenhängende Kollisionsflächen verwenden [4]. |
| Höchsttempo | 200 versetzte Anfahrten auf 20 cm starke Bande mit Schub. Kein Durchfahren. Kontinuierliche Kollision und separate Schnittprüfung für dünne Tore und Extras testen. |
| Karambolage | Wandtests mit 20, 40 und 60 km/h, 2 s Schleifen und acht Wagen in einer Engstelle. Frontschaden steigt monoton, ein Kontakt zählt nur einmal, keine ungültigen Zahlen. |
| Online | Acht Clients, 20 min, 100 ms Umlaufzeit, ±20 ms Schwankung, 2 % Verlust. Identische Endwertung, bei 100 konkurrierenden Anfragen je gültiger Aktions-ID genau eine Gutschrift. 95 % der Korrekturen bei freier Fahrt unter 0,5 m, am gleichen Tick verglichen. |
| Leistung | Ziel auf RTX 3060 Ti und 32 GB RAM bei 1080p mit acht Wagen. Nach Aufwärmen 10 min messen. 95 % der Bildzeiten ≤16,7 ms. Separat im Serverlauf 95 % der Tickzeiten ≤6 ms bei 8,33 ms Budget. CPU und Treiber mitprotokollieren. |

### Spieltest mit Menschen

Fünf neue Fahrer probieren je drei Runden ohne Erklärung. Mindestens vier finden die Werkstattgasse und setzen ein Extra ein. Mindestens drei beschreiben einen Unterschied zwischen Kleinwagen und Buggy, ohne die Fahrzeugwerte gesehen zu haben.

<a id="s22"></a>
## 22 · Die erste fahrbare Runde

M00–M05 bringen das Projekt von einer leeren Testfläche bis zum ersten Feldrennen. Am Ende müssen sieben Bots dieselbe Strecke mit denselben Regeln wie der Mensch fahren.

### [M00 · Grundprojekt und Prüfläufe](../prompts/M00.md)

Godot 4.8, Jolt und 120 Hz in einem eigenen Spielprojekt einrichten. Startszene, Eingaben, Datenimport und Testlauf anlegen.

**Abnahme** — Die Startszene lädt ohne Fehler. Ungültige IDs scheitern verständlich. Beide mitgelieferten Prüfungen laufen erfolgreich.

### [M01 · Fahrmodelle vergleichen](../prompts/M01.md)

Kiesel 73 auf einer Testfläche mit Asphalt, Schotter, Kreisbahn und Rampe fahren. Beide Bibliotheken hinter derselben Schnittstelle vergleichen.

**Abnahme** — Mit gleicher Masse und Eingabespur Sprint, Bremsweg, Kreisfahrt und Tickkosten für einen und acht Wagen protokollieren. Entscheidung begründen.

### [M02 · Drei Wagen und Kamera](../prompts/M02.md)

Kiesel, Kranich und Wildling mit Antrieben, Fahrhilfen, Kamera und frei belegbaren Eingaben spielbar machen.

**Abnahme** — Der Asphalt- und Schottervergleich besteht. Keine Kamerasprünge bei Drift und Rückwärtsfahrt. Menschen können die drei Wagen unterscheiden.

### [M03 · Kranbogen bauen](../prompts/M03.md)

Straße, Serviceast, Gießhof, vier Tore und Startfeld aus dem T01-Bauplan erzeugen. Einen gelben Kran als Landmarke aufstellen.

**Abnahme** — Die Mittellinien ergeben gerundet 1.064 und 1.003 m. Beide Abzweige sind nahtlos und in beiden Fahrtrichtungen befahrbar.

### [M04 · Erstes vollständiges Rennen](../prompts/M04.md)

Startampel, Runden, Rücksetzung, Zeitmessung, Ziel und Neustart implementieren. Einen lokalen Geist aufzeichnen.

**Abnahme** — Beide Wege zählen. Rückwärtsfahrt, ausgelassenes Tor und die erste Startlinienquerung schenken keine Runde.

### [M05 · Das erste Fahrerfeld](../prompts/M05.md)

Sieben Bots mit Bremspunkten, Seitenlinien, Ausweichmanövern und Wiederanlauf in ein Dreirundenrennen integrieren.

**Abnahme** — 20 Läufe pro Richtung auf T01. Mindestens 95 % der Bot-Starts erreichen das Ziel. Staus nach Knoten auswerten.

<a id="s23"></a>
## 23 · Von der Demo zur Werkstatt

M06 liefert die erste zusammenhängende Demo. Direkt danach folgt der Netztest, bevor das Team in zahlreiche Fahrzeuge und Strecken investiert.

### [M06 · Kontakt, Schub und Extras](../prompts/M06.md)

Vier Schadenszonen, Service, Schub und alle acht Extras integrieren. Freies Rennen als erste spielbare Demo verpacken.

**Abnahme** — Eine komplette Partie mit sieben Bots ist wiederholbar. Tests für Treffer, Immunität, Doppelaufnahme und Luftphase bestehen.

### [M07 · Erste Netzpartie](../prompts/M07.md)

Headless-Server und zwei Clients über Loopback fahren lassen. Serverseitig Regeln, Kontakte und Ziele entscheiden.

**Abnahme** — Beide Clients sehen dieselbe Endwertung. Wiederholte Item-Befehle lösen keine zweite Wirkung aus.

### [M08 · Online-Fahrgefühl absichern](../prompts/M08.md)

Vorhersage, Korrektur und Interpolation unter künstlicher Verzögerung prüfen. Privatbeitritt über eine erreichbare Serveradresse ergänzen.

**Abnahme** — Der 20-Minuten-Netztest besteht. Reale Internetverbindung separat mit zwei unabhängigen Anschlüssen nachweisen.

### [M09 · Werkstatt und Profil](../prompts/M09.md)

Alle Teile, acht Plätze, Vorschau, Probefahrt, PI-Prüfung, Guthaben und Speichermigration umsetzen.

**Abnahme** — Kranich mit 455 PI ist zulässig, mit 467 nicht. Zehn Ein- und Ausbauten ändern keine Basiswerte. Fehlerhafte Saves sind rückholbar.

### [M10 · Erstes Storykapitel](../prompts/M10.md)

Schmelzwerk, Werkstattszene, vier Vorläufe und Miras Duell bauen. Reifen und zwei Fahrzeuge als Freischaltung testen.

**Abnahme** — Jede Kombination aus drei Vorläufen öffnet das Duell. Vier Pflichtabschlüsse bringen 5.000 Credits, ein erneuter Erfolg nur 300.

### [M11 · Editor und Validierung](../prompts/M11.md)

Werkzeuge für Straßen, Abzweige, Beläge, Objekte und Höhen einbauen. Lokale Testfahrt, Rückgängig und Wiederholen anbieten.

**Abnahme** — T01 lässt sich öffnen, ändern, testen, zurücknehmen und laden. Ein unpassierbarer Tunnel oder fehlendes Pflichtziel verhindert die Freigabe.

<a id="s24"></a>
## 24 · Die vollständige Saison

M12–M17 erweitern die geprüfte Basis. Neue Inhalte in kleinen Gruppen abnehmen. Ein fehlender Internet- oder Hardwaretest bleibt im Protokoll offen.

### [M12 · Stadt und Fuhrpark ausbauen](../prompts/M12.md)

Die zehn fehlenden Kurse und neun zusätzlichen Fahrzeuge in kleinen, einzeln überprüfbaren Gruppen liefern.

**Abnahme** — Zwölf Kurse, sechs Rückrichtungen und zwölf fahrbare Modelle decken den Katalog ab. Jede Variante hat Botprotokoll und eigene Vorschau.

### [M13 · Die Nachtschicht abschließen](../prompts/M13.md)

Übrige Kapitel, Rivalenprofile, Schwierigkeiten und Epilog integrieren. Guthaben und Zeitziele mit Fahrdaten abgleichen.

**Abnahme** — Alle 30 Aufgaben sind erreichbar. Der Pfad über 24 Abschlüsse funktioniert ohne Teilezwang. Verpasste Aufgaben bleiben spielbar.

### [M14 · Meisterschaften](../prompts/M14.md)

Vier feste und frei konfigurierbare Pokale offline und online mit Startaufstellung und Zwischenständen umsetzen.

**Abnahme** — Der Gleichstand mit je 37 Punkten geht an Mira. DNF zählt null. Fortsetzen vergibt keine Punkte doppelt.

### [M15 · Private Lobbys und Kurstausch](../prompts/M15.md)

Bereitschaft, Reconnect, Bot-Übernahme, Streckentransfer und Versionsvergleich vollständig integrieren.

**Abnahme** — Zwei bis acht Spieler können eigene Kurse fahren. Ungültige Datensätze scheitern vor Rennstart. Der Rennstand bleibt beim Wiederbeitritt erhalten.

### [M16 · Inszenierung und Bedienbarkeit](../prompts/M16.md)

Platzhalter durch eigene Modelle, Licht, Geräusche und Menüs ersetzen. Optionen und Zugänglichkeit abschließen.

**Abnahme** — Bildschirmtexte bleiben bei 720p und 1080p lesbar. Vollständiger Lauf per Gamepad. Testpersonen erkennen Service und Gegenmittel.

### [M17 · Veröffentlichungsprüfung](../prompts/M17.md)

Windows- und Linux-Client sowie Linux-Server bauen. Komplette Testmatrix, Leistungsprofil und Wiederherstellung dokumentieren.

**Abnahme** — Frische Installation, lokales Rennen, Profilwechsel, eigener Kurs und Online-Pokal erfolgreich. Keine ungeklärten kritischen Fehler.

<a id="s25"></a>
## 25 · So beginnt die Umsetzung

Das ZIP in einen eigenen Projektordner entpacken und diesen in Codex öffnen. Der folgende Text ist auch als reine Textdatei enthalten. Das Paket enthält die Spezifikation und Prüfläufe. Das Spiel entsteht ab M00.

### Erster Auftrag

Arbeite im entpackten Projektordner von Vollquer. Lies README.md, STATUS.md, docs/Spielkonzept.md und den Auftrag prompts/M00.md. Setze jetzt M00 vollständig um. Nutze Godot 4.8-stable mit Jolt, 120 festen Physikschritten je Sekunde und typisiertem GDScript. Lege das eigentliche Spiel in game/ an. Bewahre die unabhängige Technikprobe in probe/ und den Datenkatalog in design/.

Prüfe zuerst die vorhandenen Dateien und respektiere bestehende Änderungen. Arbeite mit eigenen Platzhaltern. Übernimm keine Fahrzeuge, Strecken, Medien oder Programmteile aus kommerziellen Vorbildern. Halte fremde Bibliotheken, Revisionen und Lizenzen nachvollziehbar.

Führe die Tests des Auftrags tatsächlich aus. Bei einem Fehler untersuche die Ursache, korrigiere sie und teste erneut. Markiere fehlende Praxistests ausdrücklich als offen. Dokumentiere in STATUS.md geänderte Dateien, Startbefehl, Ist-Ergebnisse, offene Punkte und den nächsten Auftrag. Schließe nach M00 mit einem kurzen Prüfbericht ab.

### Folgeauftrag

Lies README.md und STATUS.md. Bearbeite den ersten offenen Meilenstein in prompts/ vollständig nach dessen Abnahmekriterien. Berücksichtige die genannten Abschnitte des Spielkonzepts. Erhalte bestehende Funktionen und prüfe sie erneut. Protokolliere Messergebnisse und offene Nachweise. Beende die Arbeit nach diesem Meilenstein.

### Die beiden mitgelieferten Prüfungen

Beide Befehle im entpackten Hauptordner starten. Python ab 3.10 benötigt keine Zusatzpakete. Für den zweiten Befehl muss Godot 4.8 als godot erreichbar sein. Unter Windows kann der volle Pfad zur Konsolenversion eingesetzt werden.

```sh
python -m unittest discover -s tests -v
godot --headless --path probe --script prueflauf.gd
```

Erwartet werden acht bestandene Datenprüfungen und eine OK-Zeile mit 240 Ticks, acht Landungen und 7.680 Bodentreffern. Ein erfolgreicher Prüflauf ist noch keine Abnahme des Fahrmodells.

<a id="s26"></a>
## 26 · Quellen und offene Fragen

Die verlinkten Projektseiten und Dokumentationen begründen die Technikwahl. Strecken, Figuren, Formeln, Ziele für die Spielbalance und Prüfschwellen sind eigene Entwürfe. Abruf am 25. Dezember 2026.

1. [Godot 4.8-stable](https://godotengine.org/download/archive/4.8-stable/) – Verwendeter Ausgangsstand. Für Exporte passende Vorlagen festschreiben.
2. [Godot-Lizenz](https://godotengine.org/license/) – MIT-Lizenz, Hinweise zur Weitergabe und zu eingebundenen Komponenten.
3. [VehicleBody3D](https://docs.godotengine.org/en/stable/classes/class_vehiclebody3d.html) – Hinweis der Engine-Dokumentation zu Grenzen bei realistischer Fahrzeugphysik.
4. [Jolt in Godot](https://docs.godotengine.org/en/stable/tutorials/physics/using_jolt_physics.html) – Integriertes Backend, Kanten zwischen Körpern und geschätzte Kontaktimpulse.
5. [Netzwerk in Godot](https://docs.godotengine.org/en/stable/tutorials/networking/high_level_multiplayer.html) – ENet, UDP, Übertragungsarten, Kanäle und Erreichbarkeit des Hosts.
6. [Dedizierte Server](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_dedicated_servers.html) – Headless-Start und Export für Maschinen ohne Grafikoberfläche.
7. [Easy Vehicle Physics](https://github.com/DAShoe1/Godot-Easy-Vehicle-Physics) – Projekt von DAShoe1. Fahrhilfen, Jolt-Hinweise und empfohlener Physiktakt.
8. [Godot Advanced Vehicle](https://github.com/Dechode/Godot-Advanced-Vehicle) – Projekt von Dechode. Reifenmodelle, Differenziale, Takt und Medienhinweise.
9. [Stunt Rally 3](https://github.com/stuntrally/stuntrally3/blob/main/Readme.md) – Spiel, Gelände, Spline-Straßen und Streckeneditor.
10. [SuperTuxKart](https://supertuxkart.net/Discover) – Spielmodi, Grand Prix, Netzwerk und Power-ups.
11. [TORCS](https://torcs.sourceforge.net/) – Modulare Fahrerschnittstelle und automatische Rennen.
12. [Physikinterpolation](https://docs.godotengine.org/en/stable/tutorials/physics/interpolation/physics_interpolation_introduction.html) – Unterschied zwischen Darstellung und festen Simulationsschritten.

### Was der erste Fahrzeugvergleich klären muss

Welche Bibliothek funktioniert unverändert mit Godot 4.8? Welche gibt genügend Rad- und Antriebszustände für Schadensmodell und Netzkorrektur frei? Welche bleibt mit acht Fahrzeugen im Zeitbudget? Die Entscheidung fällt in M01 anhand der Messprotokolle.

### Eigenständiger Entwurf

Der Fuhrpark greift vertraute Fahrzeugklassen auf. Formen, Namen, Lackierungen und Strecken sind eigene Entwürfe. Fremdprojekte dienen dem Vergleich. Das Paket enthält weder deren Spieldaten noch deren Fahrzeugbibliotheken.
