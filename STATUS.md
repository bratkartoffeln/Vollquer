# Projektstand

Vorbereitung am 25.12.2026. Die Daten- und Technikprobe wurden unter Linux mit Python und Godot 4.8-stable ausgeführt. Alle acht Datenprüfungen und der unabhängige Jolt-/ENet-Kurztest bestanden. M00 ist am 25.12.2026 abgeschlossen: Das eigenständige Grundprojekt unter `game/` wurde mit Godot 4.8-stable, Jolt und 120 Hz eingerichtet und geprüft. M01 ist ebenfalls abgeschlossen. M02 ist technisch umgesetzt. Die Abnahme durch Menschen steht noch aus. M03 und M04 sind abgeschlossen. M05 und M06 haben die automatische Abnahme bestanden. Die erste Linux-Demo liegt vor. Die menschliche Einschätzung der Club-Schwierigkeit steht aus.

Am 26.12.2026 wurde [0.0.11 · Streckenimport](reports/0.0.11/README.md) als optionale Freifahrt für sieben Kurse geprüft. Die importierten Daten bleiben lokal. M07 ist weiterhin offen.

Die [Arcade-Version 0.0.10](reports/0.0.10/README.md) ist jetzt die Voreinstellung im Rennmenü.

Die [Version 0.0.12](reports/0.0.12/README.md) ergänzt elf lokale Fahrzeugmodelle und ein angenähertes Fahrmodell für diese Wagen. Die [Version 0.0.13](reports/0.0.13/README.md) liest die Fahrtabellen aus, spielt die Bewegungsbahnen ab und ergänzt Hindernisse und Wetter.

[0.0.14 · Klassik und Rennserie](reports/0.0.14/README.md) richtet eine geprüfte lokale Spielfassung mit der mitgelieferten Windows-Engine ein. Die Godot-Version ergänzt vier Einzelspielermodi, Originalanzeigen und Streckeneffekte. Eine vollständige Neuentwicklung aller Originalsysteme ist offen.

[0.0.15 · Godot-Konvertierung](reports/0.0.15/README.md) erzeugt ein lokal editierbares, eigenständig exportierbares Godot-Projekt. Die vier Einzelspielermodi und das lokale Duell laufen ohne Wine. Die Projektdateien mit konvertierten Spieldaten sind lokal. Der Netzwerkmodus bleibt offen.

[0.0.16 · Klassik-Fahrphysik](reports/0.0.16/README.md) trennt den Antrieb importierter Fahrzeuge vom Fünfgangmodell. Die erste Rechtskurve in Kanada wurde mit allen elf Wagen ohne Leitplankenkontakt durchfahren. Die Lenkung bleibt eine Annäherung.

[0.0.17 · Strecke und Fahrzeugkontakte](reports/0.0.17/README.md) ergänzt Kontakte zwischen KI-Fahrzeugen und gleicht die Kollisionsberechnung in Einzelrennen und lokalem Duell an. Die Tests umfassen sieben Startfelder, Hindernisse sowie die Unterscheidung zwischen Dachlage und Absturz.

[0.0.18 · Bodenkontakt an Kuppen](reports/0.0.18/README.md) korrigiert das Abheben auf normalen Fahrbahnabschnitten. Alle elf Klassik-Wagen bestehen den kanadischen Kuppentest. Der Schulbus schafft die ganze Runde mit beiden Sprüngen.

[0.0.19 · Gewitter und Fahrspuren](reports/0.0.19/README.md) ergänzt das Blitzmodell, die Gewitterzone und den Vulkantakt aus der deutschen Windows-Fassung. Im lokalen Duell sehen beide Fahrer dieselben Blitze, Bremsspuren und Turbosterne.

[0.0.20 · Absturzstellen](reports/0.0.20/README.md) prüft 3.284 Fahrbahnkanten. Für 285 Kanten ist ein Absturz nachgewiesen. Die Zuordnung von Begrenzungen und die Rücksetzlogik der Windows-Fassung sind untersucht. Die Fahrphysik blieb in dieser Untersuchung unverändert.

[0.0.21 · Streckenränder und Rückkehr](reports/0.0.21/README.md) ergänzt 241 Begrenzungen, die Rückkehr zwei Abschnitte weiter auf der Hauptroute und die Rundenprüfung nach Abschnittsvierteln. Die Originaldaten bleiben lokal. Für die vollständige Rekonstruktion sind unter anderem Nebenwege und die Behandlung mehrerer Fahrbahnebenen offen.

[0.0.22 · Nebenwege](reports/0.0.22/README.md) rekonstruiert die Streckentabelle der Windows-Version mit 1.353 Haupt- und 166 Nebenwegabschnitten. Die Rückkehr prüft den Platz für die Karosserie. Die Sprünge über weitere Fahrbahnlücken, die KI-Wegwahl und die Ebenenlogik sind noch zu untersuchen.

[0.0.23 · Sprünge auf Abzweigungen](reports/0.0.23/README.md) ergänzt sechs Rampenpaare auf drei Kursen. Die Sprungziele stammen aus der rekonstruierten Streckentabelle. Die Flugbahn und die Reaktion auf einen schrägen Absprung sind weiterhin angenähert.

[0.0.24 · Flugbahn und Landung](reports/0.0.24/README.md) überträgt den Fallschritt der Windows-Fassung auf die elf Rampen. Der Schulbus schafft die Kanada-Runde mit beiden Sprüngen. Am Wasserfall wurden auch Fehlversuche und Rückkehr geprüft. Seitliche Kollisionen im Flug, die Ebenenwahl an Brücken und die Wegwahl der Gegner bleiben offen.

[0.0.25 · Felsen und Unterführungen](reports/0.0.25/README.md) ergänzt im Flug die Abfrage der markierten Flächen auf allen sieben Strecken. Fehlversuche an der kanadischen Holzrampe führen zur Rückkehr auf dem unteren Weg. Die seitliche Ablenkung, die Darstellung der blauen Sterne und die Unterscheidung der Absturzarten sind angenähert. Der Ebenenzustand außerhalb der Sprünge und die Wegwahl der KI bleiben offen.

[0.0.26 · Gegner auf Nebenwegen](reports/0.0.26/README.md) ergänzt alle 15 Abzweigungen und 27 Tempovorgaben aus den lokalen Spieldateien. In 14 Testläufen erreichten alle 70 Gegner das Ziel. Die KI fährt noch auf vorgegebenen Linien. Startbeschleunigung, Turbowahl und Sprünge der Gegner bleiben offen.

[0.0.27 · Turbo und Gegnerantrieb](reports/0.0.27/README.md) ergänzt die sechs Sichtweiten, Fahrerprofile, den separaten KI-Antrieb sowie die klassenabhängigen Tempo- und Haftwerte aus der Windows-Fassung. Im Vergleich auf der kanadischen Startgeraden erreicht der Schulbus mit Turbo ähnliche Spitzenwerte. Das Feld sortiert sich beim Start noch anders. Schaltzeitpunkte, seitliche Ausweichbewegungen und Sprünge der Gegner bleiben angenähert.

[0.0.28 · Automatik und Rennstart](reports/0.0.28/README.md) korrigiert die Zuordnung der Motoren und den Klassenfaktor anhand direkter Vergleichsfahrten. Die neu berechneten Kennlinien stimmen mit den geprüften Windows-Tabellen überein. Im kanadischen Zeitrennen lagen die fünf Messwerte des Busses höchstens 3 km/h auseinander. Beim Überholen und beim Auffahren im Sechserfeld weichen Abstände und Geschwindigkeiten noch ab.

[0.0.29 · Lenkung und Reifenhaftung](reports/0.0.29/README.md) nutzt die Lenkwerte der Windows-Fassung und die Abstände der Räder zur Karosserie. Die gemessenen Kurvenfahrten mit Bus und Monster weichen an sechs Messpunkten um höchstens 1,41 m ab. Die Sprungprüfung mit Gas besteht auf allen elf Rampen jeweils normal und gespiegelt. Ohne Gas erreichten 22 von 242 Anfahrten das bisherige Testziel nicht. Der Vergleich dieser Landungen mit Windows und der Seitenkontakte im Feld ist noch offen.

[0.0.30 · Flugbahnen und Kanten](reports/0.0.30/README.md) gleicht fünf Flugbahnen ab dem gemessenen Flugzustand mit der Windows-Fassung ab. Die Prüfung mit Gas in beiden Gängen besteht bei 484 Anfahrten. Beim Ausrollen verfehlen 54 von 242 Anfahrten die Landung. Beim direkten Vergleich mit Coop auf der ersten Österreichrampe landet der Wagen in Godot noch zu weit. Die genaue Übergabe vom letzten Radkontakt an die Flugbewegung und der Vergleich weiterer Strecken bleiben offen.

[0.0.31 · Anfahrt und Absprung](reports/0.0.31/README.md) vergleicht elf Anfahrten von Coop und Schulbus direkt mit der Windows-Fassung. Landung und Absturz stimmen in diesen Fällen überein. Die Aufsetzpunkte weichen bis zu 3,75 m ab. Die übrigen Fahrzeuge und die Sprünge in Kanada und den USA brauchen weitere Vergleichsfahrten ohne Gas.

[0.0.32 · Leitplanken und Landungen](reports/0.0.32/README.md) ergänzt 14 Windows-Vergleiche aus Kanada und den USA. Alle 25 Anfahrten auf sieben Strecken enden wie im Original. Die stärkste Abweichung beim Aufsetzen beträgt 3,50 m, ab dem gemessenen Flugzustand auf den beiden neuen Kursen 1,21 m. Offene Punkte sind die Wirkung der Steigung unter Last, die exakte Eingabeverzögerung und das Fahrverhalten der Gegner an Sprüngen.

[0.0.33 · Gegner an Sprungschanzen](reports/0.0.33/README.md) nutzt Karosserieproben, Schwerkraft, Neigung und Leitplankenkontakt auch für die Gegner. Zwei Flugbahnen aus der Windows-Fassung und 88 Versuche auf den elf Rampen wurden geprüft. Die Wahl der Absprungrichtung und die Rückkehr zur Rennlinie bleiben Näherungen.

[0.0.34 · Rückkehr nach einem Unfall](reports/0.0.34/README.md) korrigiert die in 0.0.25 angenommene Rückkehr auf die untere Straße. Die Originaldaten liefern die Rückkehrkurve. Im unveränderten Kanada-Rennen wurden sechs Unfälle auf zwei Nebenwegen erfasst. Die Messungen am zweiten Sprung zeigen, dass der Abschnitt der oberen Rampe im Flug erhalten bleibt. Die Flugbahnen einzelner Explosionsteilchen und die Federung beim Absetzen bleiben angenähert.

[0.0.35 · Wasserunfälle](reports/0.0.35/README.md) trennt Gischt und Explosion anhand der Kontaktfläche, liest die Bildfolge und den Wasserklang aus den lokalen Daten und prüft beim Absetzen die Kanten mit ganzzahligen Kartenkoordinaten. Die Karibikmessung bestätigt den seitlichen Versatz um 90 cm. Die Darstellung der Wasseroberfläche weicht noch vom Original ab.

[0.0.36 · Streckenfarben und Animationen](reports/0.0.36/README.md) nutzt auf allen sieben Strecken die Schattierungstabellen für 3.594 Dreiecke und liest die Bildfolgen aus den Abschnitten vom Typ 250. Die Karibikprüfung zeigt 16 verschiedene Wellenbilder und die anschließende Wiederholung. Überschneidungen mehrerer durchscheinender Flächen bleiben angenähert.

[0.0.37 · Kamera und Rennstart](reports/0.0.37/README.md) liest die Kameravorgaben für 1.519 Abschnitte aus den PLC-Dateien. Die Klassikansicht verwendet die Bewegungsregeln der Windows-Fassung und gibt das Rennen nach 200 Takten mit Originalgrafik und Ton frei. Die Sicht unter Brücken und die Übergänge an Gabelungen sind noch angenähert.

[0.0.38 · Reifengeräusche und Spuren](reports/0.0.38/README.md) nutzt zwei Rollkanäle und fünf Rutschgeräusche aus dem Archiv. Der Belag unter dem linken Hinterrad, die Geschwindigkeit und der Schlupf steuern die Wiedergabe. Die Tonhöhen wurden in Kanada und Japan mit der Windows-Fassung verglichen. Die räumliche Mischung der Gegner bleibt offen.

[0.0.39 · Motoren und Drehzahlmesser](reports/0.0.39/README.md) verbindet beide Motorinstrumente je Wagen mit der Drehzahl, dem Gang und dem Schlupf. Die Lautstärke der fünf Gegner folgt dem Abstand zum Spieler. Die Kurven und die 22 Tonaufnahmen bleiben lokal bearbeitbar. Die Gesamtlautstärke und der Schlupf der Gegner sind angenähert.

[0.0.40 · Fahrzeugkontakte](reports/0.0.40/README.md) rekonstruiert den Trefferpunkt und die Änderungen von Geschwindigkeit und Drehung beider Wagen. Die unmittelbare Reaktion stimmt bei 93 gemessenen Kontakten in Kanada bis auf Rundungsfehler mit der Windows-Fassung überein. Das Einordnen der Gegner danach und die Darstellung der Splitter sind angenähert.

[0.0.41 · Plattgedrückte Fahrzeuge](reports/0.0.41/README.md) ergänzt Landungen auf anderen Wagen und korrigiert die Dauer, das Aufspringen und die Radstellung bei einem Felsentreffer. Die Windows-Vergleichsfahrt fand in einer getrennten Testkopie von Gold Rush statt. Die Rauchdarstellung und das Verhalten auf abschüssiger Fahrbahn bleiben angenähert.

[0.0.42 · Leitplanken](reports/0.0.42/README.md) rekonstruiert den Stoß an festen Kanten und den zugehörigen Klang. 102 einzelne Treffer aus Windows-Rennen in Kanada und den USA wurden auf den importierten Strecken nachgespielt. Die Auswahl der aktiven Kanten, die KI-Fahrlinie an Verkehrsinseln und die Anfahrt vor Sprüngen bleiben teilweise angenähert.

[0.0.43 · Fahrbahnebenen](reports/0.0.43/README.md) nutzt die SRF-Raster aller sieben Strecken bei Sprüngen und Landungen. In 5.694 von 5.697 verglichenen Zuständen stimmen alle vier Flächenkennungen mit der Windows-Fassung überein. Bei vollständigen Anfahrten weicht der Aufprallpunkt noch um bis zu 3,51 m ab.

[0.0.44 · Reifenhaftung](reports/0.0.44/README.md) nutzt das Fahrbahnraster auch beim Fahren. Bei 7.398 Messungen in Kanada und Österreich stimmen Belagmittelwert, Längs- und Seitenhaftung für die aufgezeichneten Kennungen mit der Windows-Fassung überein. Das Fahrwerk und die Linienwahl der KI bleiben angenähert.

[0.0.45 · Kurvenbremsung](reports/0.0.45/README.md) ergänzt die Hangkräfte und korrigiert die Gegenkraft beim Einlegen des Rückwärtsgangs. Beim Bremsen mit anschließender Rückwärtsfahrt in Kanada lagen School Bus und Monster am Ende rund 41 und 26 cm vom gemessenen Punkt entfernt.

[0.0.46 · Gegnersteuerung](reports/0.0.46/README.md) ergänzt die geteilten Zufahrten an 33 Toren und den Eingabetakt der Windows-Fassung. In zwei kanadischen Testfahrten traf die Einzelprüfung 783 von 873 Gasbefehlen exakt. 596 Lenkbefehle wichen weniger als einen Punkt ab. Die gefahrene Linie und das Verhalten beim Festfahren bleiben angenähert.

[0.0.47 · Kurvenfahrt der Gegner](reports/0.0.47/README.md) verbindet die Fahrbefehle mit der Reifenphysik und der Rückwärtsautomatik. In Kanada stimmten 2.725 von 2.757 gemessenen Lenkwinkeln bis auf 0,02 Radiant überein. Die zusätzliche Begrenzung am Fahrbahnrand und die Richtungskorrekturen bei Sprüngen bleiben Annäherungen.

[0.0.48 · Sprünge im Drift](reports/0.0.48/README.md) erhält die tatsächliche Bewegung der Gegner beim Abheben und die Drehung aller Wagen beim Aufsetzen. Beim Nachspielen eines gemessenen kanadischen Flugs lag der erste Bodenkontakt 1,9 cm vom Windows-Messpunkt entfernt. Die Anfahrt und die Fahrbahnhöhe nach dem Landen bleiben Annäherungen.

[0.0.49 · Kuppen und Leitplanken](reports/0.0.49/README.md) ergänzt freie Flüge für Spieler und Gegner ab 25 Höheneinheiten über der Ruhelage. In Kanada schafften alle elf Wagen die ersten 235 Meter ohne Explosion. Bei zwei nachgespielten Flügen lag der erste Bodenkontakt rund 69 cm vom ersten aufgezeichneten Bodenpunkt entfernt.

[0.0.50 · Gegner und Fahrzeugkontakte](reports/0.0.50/README.md) übernimmt für die Gegner den festen Physiktakt der Windows-Fassung. Im Vergleich ohne Spieler und aktive Streckenereignisse stimmten auf sieben Kursen alle 2.742 Stichproben bei 30, 72 und 120 Aufrufen pro Sekunde überein. Das Spiel wertet die Zieldurchfahrt des Spielers auch zwischen zwei Gegnerschritten aus.

[0.0.51 · Salto und Bewegungsbahnen](reports/0.0.51/README.md) korrigiert die Bezugspunkte und den Takt der 73 beweglichen Objekte. Blitz, Lava und Wirbelsturm lösen physikalische Flüge aus. Zwei Abschnitte einer im Original aufgezeichneten Drehung wurden mit den gemessenen Startwerten nachgerechnet. Der Netzwerkmodus und der vollständige Vergleich aller Spielabläufe mit dem Original bleiben offen.

[0.0.52 · Zugkreuzung und Vulkane](reports/0.0.52/README.md) trennt die Zeit der beweglichen Objekte von den Vulkanausbrüchen. Bei der Wiedergabe einer kanadischen Originalfahrt wurden dieselben drei von sechs Wagen vom Zug getroffen. Die Abweichung betrug höchstens einen Schritt bei 36 Hz.

[0.0.53 · Feuerbälle, Splitter und Rauch](reports/0.0.53/README.md) ersetzt die gezeichnete Explosion durch Teilchen an der Unfallstelle. Mit den aufgezeichneten Startwerten stimmten alle 3.496 gemessenen relativen Positionen der 60 Splitter aus vier Zugtreffern überein. Zufallsfolge und exakte Bildwirkung bleiben offen.

[0.0.54 · Klippen, Rückprall und rollende Brocken](reports/0.0.54/README.md) prüft die Oberfläche an den Fahrzeugecken vor einem Bandentreffer. Bei 3.284 untersuchten Kanten gab es 34 zusätzliche direkte Abstürze. Der Rückprall kann einen zweiten Flug auslösen. 25 Fels- und Schneebrocken drehen sich mit einheitlichem Maßstab. Die genaue Flugbahn nach jedem Stoß bleibt offen.

[0.0.55 · Reifen, Nitro und Streckengrafik](reports/0.0.55/README.md) übernimmt die Lenkbewegung der Räder, getrennte Auslöser für Vorder- und Hinterachse, Reifenrauch und elf Nitrogeräusche. Spuren folgen der Reifenbreite. Schilder, Zugschatten, Instrumentenglas und Sternmasken wurden in Godot geprüft. Die Deckkraft der Effekte bleibt angenähert.

[0.0.56 · Explosionen, Polizeilicht und Nebel](reports/0.0.56/README.md) nutzt die SHD-Indizes der Strecke für überlagerte Feuerbälle und Rauch. 66 Quellen erzeugen lokale Wolken. Der Grafikatlas enthält 68 Bild- und Schriftdateien und 31 Tabellen. Sehr dunkle Farbtöne, die Verdeckung und die Zufallsfolge können noch abweichen.

[0.0.57 · Instrumentenglas und Turboanzeige](reports/0.0.57/README.md) übernimmt die PAN-Tabellen der sieben Strecken und die Schaltbilder der Windows-Fassung. Im Vergleich mit der Tabellenrechnung stimmten alle 104.895 geprüften Pixel der Turboanzeige überein. Die Minimap bleibt sichtbar.

[0.0.58 · Streckenkarten und überlagerte Effekte](reports/0.0.58/README.md) verbindet die sieben Menükarten mit den Fahrzeugpositionen im Spiel. Die Zuordnung von Yodel Peaks und Cape Thor wurde korrigiert. Der gemeinsame Zeichenlauf für Partikel berücksichtigt Überlagerungen. Sehr dunkle Farbtöne weichen bei der 3D-Ausgabe noch ab.

[0.0.59 · Rennstart und Streckenhinweise](reports/0.0.59/README.md) ergänzt die Kreisblende, den Startpfeil und die Warnzeichen aus 789 Streckenabschnitten. Bei einer Kanada-Fahrt stimmten alle 546 anhand der aufgezeichneten Fahrzeugpositionen geprüften Abschnitte und Hinweiscodes. Der absolute Startpunkt weicht noch um knapp eine Karteneinheit ab.

[0.0.60 · Rundenzählung und Platzierung](reports/0.0.60/README.md) wertet die originalen Fahrbahnabschnitte aus. Bei 2.595 von 2.599 Messungen in Kanada stimmten alle sechs Plätze direkt mit der Windows-Fassung überein. Vier Messungen zeigten dort noch die vorherige Reihenfolge. Die fünf Gegner schlossen auf jedem Kurs und seiner Spiegelvariante eine gültige Runde ab.

[0.0.61 · Rundenzeiten und Zieleinlauf](reports/0.0.61/README.md) ergänzt drei Zeitzeilen, die Siegerkränze und den Neustart mit J. Beim Vergleich mit einer Kanada-Aufnahme stimmten alle 7.820 geprüften deckenden Pixel der Zeitangaben überein. Ausrollen und Ergebnistabelle weichen noch ab.

[0.0.62 · Ausrollen und Streckenergebnisse](reports/0.0.62/README.md) trennt die Zielzeiten aller Fahrer und baut im Einzelrennen die Tabelle zeilenweise auf. Für die gemessene Platzierung aus Kanada stimmten 42.621 geprüfte deckende Bildpunkte der Tabelle überein. Die erhöhte Kamera und das Abbremsen sind angenähert.

[0.0.63 · Zielkamera und Platzierungen](reports/0.0.63/README.md) ergänzt im Einzelrennen und in der Meisterschaft die Frontansicht der noch fahrenden Wagen. Die hohe Kamera blickt nach der letzten Zieldurchfahrt auf die Ziellinie. Für Kanada und Japan verwendet sie die importierte Position, auf fünf Kursen einen angepassten Blickwinkel.

[0.0.64 · Meisterschaft und Punkte](reports/0.0.64/README.md) ergänzt getrennte Ansichten für Zeiten, Streckenpunkte und Gesamtstand, die Qualifikation unter den ersten drei, drei zusätzliche Versuche und die umgekehrte Startreihenfolge. Die Bildschirme für die Wiederholung und den Serienabschluss sind eigene Darstellungen.

[0.0.65 · Wiederholung und Spielende](reports/0.0.65/README.md) ergänzt den deutschen Dialog für verpasste Qualifikationen, die Reifenanzeige, „Game Over“ und die Kreisblende. Die Kamera am Ziel und die Dauer der Blende sind angenähert.

[0.0.66 · Siegerehrung](reports/0.0.66/README.md) ergänzt die zwölf Pokale, den Aufstieg nach Bestätigen des Gesamtstands und die automatische Fahrt während der Siegerehrung. Die Steuerung dieser Fahrt ist angenähert. Die Wirkung des Abschlussvermerks für Gold in der Spiegelklasse bleibt offen.

[0.0.67 · Pausenmenü](reports/0.0.67/README.md) ergänzt die deutschen Schaltflächen, die J/N-Rückfragen und die Reifen der Meisterschaft im Einzelspiel. Bei der Pause bleiben Anzeigen, Kamerablick und Fahrzeugpose erhalten. Die CD-Auswahl hat keine Musikwiedergabe.

[0.0.68 · Zieleinlauf und Hauptmenü](reports/0.0.68/README.md) hält die Frontkamera bis zur Zieldurchfahrt beim beobachteten Wagen. Die Platzierung aktualisiert sich unabhängig davon. Die lokale Konvertierung liest jetzt das deutsche Hauptmenü, die Rennmodi und den Hintergrundfilm ein. Das Netzwerkspiel bleibt offen.

[0.0.69 · Rekorde](reports/0.0.69/README.md) übernimmt die 14 Rekordlisten des lokalen Profils und ergänzt die deutschen Rekordmeldungen und die Rückfrage beim Beenden. Neue Zeiten bleiben im Godot-Spielstand.

[0.0.70 · Wagen und Strecken](reports/0.0.70/README.md) ergänzt die rotierenden Menümodelle und die Streckenliste. Der Fortschritt schaltet bis zu elf Wagen und sieben Kurse frei. Die freie Fahrt bleibt uneingeschränkt.

[0.0.71 · Deutsche Optionen](reports/0.0.71/README.md) ergänzt die deutschen Menüs mit getrennten Spielerprofilen und gespeichertem Spiel-, Grafik- und Tonverhalten. Die 18 verglichenen Optionsgrafiken stimmen vor der Farbumrechnung mit der Windows-Ausgabe überein. CD-Wiedergabe und der Praxisabgleich mit einem Lenkrad bleiben offen.

[0.0.72 · Gangwahl und Schaltton](reports/0.0.72/README.md) ergänzt die Gangwahl vor dem Start und korrigiert das Ausrollen in R. Der Schulbus wich beim Rückwärtsstart und Ausrollen um weniger als 1 km/h von den beiden Windows-Messpunkten ab. Ein Fehlschlag im gerenderten Ausscheidungstest ließ sich im Wiederholungslauf nicht reproduzieren.

[0.0.73 · Verfolgermodus](reports/0.0.73/README.md) ergänzt die Ausscheidungsregel, die Positionsleiste und die Zuschaueransicht. Der stehende Schulbus schied im Kanada-Test rund 15 Sekunden später aus als in der Windows-Fassung. Der Abstand zwischen den KI-Fahrzeugen bleibt zu prüfen.

[0.0.74 · Landekurve](reports/0.0.74/README.md) korrigiert Bandentreffer bei weiten Sprüngen und die zusätzliche Drehung beim Aufsetzen. Im Kanada-Test schied der Bus nach 52,13 s aus. Die Streuung der Gegnerzeiten bleibt größer als in der Windows-Fassung.

[0.0.75 · Tonprüfung](reports/0.0.75/README.md) ordnet 112 von 130 Dateien einem aktiven Abspielweg zu. 15 Zuordnungen sind offen. Die Liste trennt diese von zwei stummen Reifenklängen und der doppelten Sirenenaufnahme.

[0.0.76 · Streckenkanten und Modelle](reports/0.0.76/README.md) prüft die Kontaktflächen auf sieben Kursen in beiden Richtungen. Acht schräge Anfahrten in der Karibik gelingen. Die Hovercrafts haben geschlossene Böden. Alle 44 Radgruppen bestehen den Kantentest.

[0.0.77 · Schnee, Regen und Streckenobjekte](reports/0.0.77/README.md) ergänzt Niederschlag nach Streckenabschnitt, Spritzwasser pro Rad und das Abprallen von 148 beweglichen Gegenständen. Die sieben Strecken erhalten zusammen 338 zusätzliche Dreiecke an schmalen Geländenähten. Alle 14 Klippentests bestehen. [115 von 130 Tondateien](reports/0.0.77/tondateien.csv) sind einem Abspielweg zugeordnet.

[0.0.78 · USA-Steine](reports/0.0.78/README.md) prüft alle elf verschiebbaren Steine vor dem Anstoß und nach dem Ausrollen. Alle 22 Anstöße einschließlich Spiegelrichtung bestehen die Prüfung auf Gegenimpuls, Abprallen und Bodenauflage.

[0.0.79 · Warnlichter und Verkehr](reports/0.0.79/README.md) ergänzt die Lichtmasken der Hütchen, die Kontakte mit Traktor und Lokfront, Geländenähte und belagabhängige Geräusche. Die [Tonliste](reports/0.0.79/tondateien.csv) kennzeichnet die eigenen Zuordnungen.

[0.0.80](reports/0.0.80/README.md) prüft die Fahrzeugkanten an zwölf Verkehrshindernissen. Die Mittelpunktprüfung bleibt zum Vergleich verfügbar. Die Holzstreben in Gold Rush sind korrigiert. Die Karibikdaten enthalten keine eigene Drehbewegung für die Heckgebläse.

[0.0.81](reports/0.0.81/README.md) übernimmt beim Aufsetzen die vor der Bewegung gemessene mittlere Fahrbahnhöhe. Spieler und Gegner lösen Kontakte an der Landebande im 72-Hz-Takt auf.

[0.0.82](reports/0.0.82/README.md) ergänzt beide Auspuffrohre in der großen und kleinen Vorschau von Smoke. Die Position folgt den Kabinenecken beider Modelle. Die Höhe bleibt wie im Rennen geschätzt.

[0.0.83](reports/0.0.83/README.md) korrigiert die Anfahrt am Gefälle, den zweiten Flug nach der Landung und einen falschen Sprungimpuls an der senkrechten Rampenkante in der Karibik. Bei 25 Anfahrten sank die größte horizontale Abweichung vom gemessenen Aufprallpunkt von 3,414 auf 1,705 m.

[0.0.84](reports/0.0.84/README.md) behebt sichtbare Lücken an den Rampen mit lokalen Texturen. Die Prüfung umfasst elf Sprungstellen normal und gespiegelt. Die zusätzlichen Flächen haben keine Kollision.

[0.0.85](reports/0.0.85/README.md) ordnet die 17 japanischen Markierungen vom Typ 354 dem Lichtschein zu. Die Grafik wurde in einer isolierten Windows-Kopie geprüft. Alle 17 Lichtpunkte und zwei verdeckte Ansichten wurden in Godot verglichen.

[0.0.86](reports/0.0.86/README.md) trennt Motorkraft und Radblockade bei gleichzeitigem Gasgeben und Bremsen. Die Automatik prüft die Schwelle von 2 m/s im Getriebetakt. Die Vergleichsfahrten stammen aus dem kanadischen Zeitfahren mit dem Schulbus.

[0.0.87](reports/0.0.87/README.md) ergänzt den Startturbo in den ersten 0,25 Sekunden nach Grün. Der Antrieb von Spieler und Gegnern übernimmt die kombinierte Kraft aus Motor und Turbo in den nächsten Motorschritt. Der Vergleich mit der deutschen Windows-Fassung umfasst Gaswechsel, Auslaufen des Schubs und automatische Gangwechsel.

[0.0.88](reports/0.0.88/README.md) ergänzt die Aufholhilfe für menschliche Fahrer und die Kraftberechnung beim Rückwärtsrutschen. Fünf Messfahrten mit der Windows-Fassung decken 2.290 Zeitpunkte und 1.091 Kraftvergleiche ab. Im geteilten Bildschirm fehlen noch die vier KI-Wagen der gemessenen Rennen.

[0.0.89](reports/0.0.89/README.md) ergänzt die vier KI-Wagen im lokalen Duell. Die Startfelder zweier Fahrzeugpaare stimmen mit der Windows-Fassung überein. Alle sieben Kurse wurden normal und gespiegelt am Start geprüft. Die weiteren Mehrspielermodi und das Netzwerkspiel stehen aus.

[0.0.90](reports/0.0.90/README.md) ergänzt alle vier lokalen Rennmodi im Splitscreen. In Kanada haben beide Wagen eine Runde mit automatisierten Fahrereingaben beendet. Alle 25 Meisterschaftsläufe wurden mit vorgegebenen Zieleinläufen geprüft. Das Netzwerkspiel und der vollständige Vergleich der Mehrspieler-Zielsequenzen mit der Windows-Fassung stehen aus.

[0.0.91](reports/0.0.91/README.md) übernimmt die Streckenfolgen der vier Klassen für Einzelspieler und Splitscreen. Die Windows-Vergleichsläufe beginnen in Kanada, Brasilien, Österreich und auf der gespiegelten Strecke in Island. Die gemeinsame Pause zeigt die verbleibenden Versuche und fragt vor Neustart und Abbruch nach. Beide Minikarten bleiben sichtbar.

[0.0.92](reports/0.0.92/README.md) ergänzt im Einzelzeitrennen den Geisterwagen über die gesamte Distanz. Die Windows-Fassung las die in Godot aufgezeichnete Fahrt und zeigte an sechs geprüften Zeitpunkten die gespeicherten Positionen und Winkel. Die Prüfung deckt den Start in Kanada ab. Weitere Strecken und die komplette Zielwertung im Zeitrennen stehen für den direkten Windows-Vergleich aus.

[0.0.93](reports/0.0.93/README.md) ergänzt im Einzelzeitrennen die Streckenergebnisse mit Geistersymbol, Fahrerkürzeln und Gesamtzeiten. Die Windows-Fassung spielte die in Godot aufgezeichneten drei Runden in Kanada bis ins Ziel ab. Weitere Kurse und der genaue Einblendzeitpunkt bei einer deutlich langsameren Geisterfahrt sind noch offen.

[0.0.94](reports/0.0.94/README.md) gleicht die Klassik-Kamera an die drei Windows-Grafikmodi an. Die Verfolgungskamera und die Zielkamera wurden in Kanada mit Aufnahmen verglichen. Alle sieben Kurse und ihre Spiegelvarianten zeigen die Ziellinie in der Ergebnisansicht. Die Position der Karosserie relativ zur Fahrbahn erfordert noch einen eigenen Abgleich.

[0.0.95](reports/0.0.95/README.md) richtet Karosserien und Räder aller elf Klassikfahrzeuge am gemeinsamen Bezugspunkt der Windows-Fassung aus. In der Startansicht von Kanada weicht die Oberkante des Schulbusses in den drei Grafikmodi um höchstens 1,2 Pixel bei 720 Pixeln Bildhöhe ab. Der direkte Bildvergleich umfasst Schulbus, Smoke und Monster. Die Minimap bleibt erhalten.

[0.0.96](reports/0.0.96/README.md) prüft den Schulbus auf „Anfänger“ an der kanadischen Schanze über der Straße. In der Windows-Fassung explodierte der Bus bei drei gezielten Landungen auf der unteren Fahrbahn. Mit Nitro erreichte er die obere Strecke. Die Sprungweite ergibt sich aus der Anfahrt und der Flugbahn. Bei der Landung auf schrägen Flächen erfasst die Bodenprüfung nun auch den letzten Teil eines angebrochenen Physikschritts.

[0.0.97](reports/0.0.97/README.md) vergleicht fünf kurze und schräge Sprünge des Schulbusses in Kanada ab dem ersten gemessenen Flugzustand. Beim Übergang zwischen der unteren Fahrbahn und der Böschung berücksichtigt Godot die vier Höhenmessungen vor der horizontalen Bewegung. Die Aufprallpunkte dieser fünf Flugbahnen liegen bei Spieler und Gegner unter einem Millimeter vom Windows-Wert entfernt. Die Messung gilt für den Flug ab den vorgegebenen Startwerten. Die Abweichung der Anfahrt und die rund 42 cm beim schnelleren Felsaufprall aus 0.0.96 bleiben offen.

[0.0.98](reports/0.0.98/README.md) berücksichtigt den Übergang von Fels zur oberen Straße. Damit sinkt beim Schulbus der bisherige Fehler von 42 cm am Gegenhang in Kanada auf unter einen Millimeter ab dem gemessenen Flugzustand. Zwei weitere Windows-Fahrten zeigen einen Aufprall bei 139,8 km/h und eine knappe Landung bei 153,4 km/h. Die Geschwindigkeiten beziehen sich auf die ersten Messpunkte im Flug. Die Anfahrt bleibt eine Näherung.

[0.0.99](reports/0.0.99/README.md) ergänzt 802 Dreiecke für Geländespalten und die offene Rückwand in Kanada. Ein Höhenraster deckt die äußeren Ränder aller sieben Strecken ab. Bei 6.378 Kamerapositionen einschließlich der Spiegelvarianten war kein magentafarbener Hintergrund mehr sichtbar. Ohne das Raster bleiben offene Bereiche. Der Schulbus behält die fünf Kanten der Originalreifen. Die Karosserie sitzt 18 cm höher, Fahrphysik und Kollisionsgrenzen bleiben gleich.

[0.0.100](reports/0.0.100/README.md) korrigiert den Aufprall des Coop an der kanadischen Kreuzung und zwei verfrühte Gegnerkontakte in den USA. Bei allen 14 gemessenen Flugbahnen aus diesen beiden Ländern stimmen der Kontaktschritt und die Bodenhöhe bei Spieler und Gegner mit der Windows-Aufzeichnung überein. Vier Landungen liegen zwischen zwei aufgezeichneten Positionen. Mit Anfahrt bleiben bis zu 1,71 m Abweichung.

[0.0.101](reports/0.0.101/README.md) berücksichtigt Neigung und Messabstand beim Ausrollen vor Rampen. Der Test übernimmt zusätzlich den Anfahrtszustand aus den Aufzeichnungen. In den 25 ungespiegelten Fahrten auf sieben Strecken beträgt der größte Tempofehler beim Abheben 0,30 m/s. Die Anfahrt mit gehaltenem Gas und Nitro ist noch nicht entsprechend vermessen.

[0.0.102](reports/0.0.102/README.md) korrigiert die Ergebnisanzeige nach dem Laden eines eigenen Spielerkürzels. Alle sechs Zeiten und beide Punktetafeln wurden im Meisterschaftstest geprüft. In 6.378 Kameraansichten der sieben Strecken einschließlich Spiegelung blieb die Testfarbe verdeckt. Einige Öffnungen außerhalb der Fahrbahn benötigen weiterhin den Geländeabschluss.

[0.0.103](reports/0.0.103/README.md) lässt den Rennsound während der Kamerafahrt nach dem Ziel weiterlaufen. Auch beim Wechsel von zwei Ansichten zur gemeinsamen Kamera bleiben die Motoren hörbar. Der Test misst die Tonspur des jeweils gezeigten Fahrzeugs und prüft das Verstummen in der Übersicht.

[0.0.104 · Regenwaldschanze und Sicht auf den Wagen](reports/0.0.104/README.md) vergleicht zwei Anfahrten und beide Rückpralle in Brasilien mit der Windows-Fassung. Im Flug laufen Motor und Nitro für Spieler und Gegner weiter. Neue Grafikprüfungen decken schräge Tafeln, die Radaufhängung des Monstertrucks und die optionale Sichtöffnung in Klassik ab.

[0.0.105 · Mit Gas über die Schanze](reports/0.0.105/README.md) gleicht die Anfahrt unter Gas und Nitro mit den Bewegungsroutinen der deutschen Windows-Fassung ab. Die Prüfung umfasst sechs aufgezeichnete Schulbusfahrten und die Schanzen aller sieben Strecken. Bei Grenzfällen im niedrigen Gang sind jetzt mehr Anfahrten zu kurz.

[0.0.106 · Ton auf der Ziellinie und Rückprall am Gefälle](reports/0.0.106/README.md) schließt die Tonlücke zwischen Zieleinfahrt und Frontkamera. Der Fahrversuch mit dem Coop prüft jetzt auch die beiden Rückpralle eines Gegners am Gefälle in Brasilien.

[0.0.107 · Rundenzahl und höhere Auflösungen](reports/0.0.107/README.md) integriert die vierte Spieloption in die vorhandenen Menüspalten. Die neuen Auflösungen und die Wirkung der vier Grafikschalter wurden im Renderer geprüft.

[0.0.108 · Freie Fahrt im Einzelspielermenü](reports/0.0.108/README.md) ersetzt den Zusatzknopf im Hauptmenü durch eine fünfte Zeile unter „Einzelspieler“. Die freie Fahrt verwendet die Fahrzeug- und Streckenauswahl der Rennmodi.

[0.0.109 · Island und Regenwaldschanze](reports/0.0.109/README.md) blendet die fünf Kontaktflächen über den Geysiren aus und prüft beide Vulkankugeln auch im Flug. In Brasilien erreichen im Vergleichslauf alle fünf Gegner den Boden ohne vorzeitige Explosion.

[0.0.110 · Dampf und Effektgrößen](reports/0.0.110/README.md) übernimmt die Größenberechnung der Windows-Fassung für Dampf, Rauch, Nitrosterne, Leuchten und Explosionsbilder. Bei drei Vergleichsaufnahmen des Geysirs wich die sichtbare Breite um höchstens einen Pixel ab.

[0.0.111 · Steigungen und Landungen am Gegenhang](reports/0.0.111/README.md) berücksichtigt die Längs- und Querneigung bei der Fahrt auf gewöhnlichen Straßen. Spieler und Gegner können nach einer Kuppe schon im Steigflug wieder aufsetzen. In Brasilien entfiel dadurch eine fehlerhafte Rücksetzung.

[0.0.112 · Absprung und erster Bodenkontakt](reports/0.0.112/README.md) korrigiert die Fallrate an der Schanzenkante und den ersten Flugschritt. Bei sechs Fahrten mit dem Schulbus in Kanada stimmen Landung oder Absturz mit der Windows-Fassung überein. Ein künstlicher Grenzfall in der Karibik hängt weiter vom Physiktakt ab.

[0.0.113 · Motorkraft und Anfahrt zur Schanze](reports/0.0.113/README.md) gleicht den Zeitpunkt der Motorberechnung für Spieler und Gegner an die Windows-Fassung an. Der Karibik-Test ergibt jetzt bei 72 und 120 Hz denselben Ausgang. Auf der gespiegelten USA-Strecke liegt ein Aufsetzpunkt 1,30 m vom gespiegelten Messwert entfernt.

[0.0.114 · Polizeisirene](reports/0.0.114/README.md) ergänzt beim Enforcer die zweite Stimme mit 22.100 Hz und einer Wiederholung. Der Pegel beider Stimmen zusammen ist auf die bisherige Lautstärke eines Nitroeffekts begrenzt.

[0.0.115 · Antrieb und Kamera beim Salto](reports/0.0.115/README.md) korrigiert die Geschwindigkeitsmessung der Gegner, den Nitroverbrauch des Spielers und die Kameraführung. Der Test umfasst alle fünf Geysire auf Island, jeweils normal und gespiegelt.

[0.0.116 · Splitter und Staub](reports/0.0.116/README.md) unterscheidet die Trümmer bei Salto, Fahrzeugkontakt, Explosion und Wirbelsturm. Auf Island wurden alle fünf Geysire und 60 Sprünge über den Vulkan geprüft. Alle 22 Kugeltreffer führten zur Explosion mit Rücksetzung.

[0.0.117 · Lenkung und Bremsweg](reports/0.0.117/README.md) entfernt einen zusätzlichen Eingabetakt beim Lenken. Beim Monstertruck sank die größte horizontale Abweichung im kurzen Einlenkversuch mit 120 Hz von 20,8 auf 3,7 cm. Der Übergang in die Rückwärtsfahrt bleibt angenähert.

[0.0.118 · Vulkansprung und Rückwärtsgang](reports/0.0.118/README.md) prüft in beiden Streckenrichtungen den Sprung über den Vulkan. Bei 22 von 60 Anfahrten traf der Schulbus eine Kugel und kehrte nach der Explosion auf alle vier Räder zurück. Motor und Automatik nutzen bei der Richtungswahl denselben Geschwindigkeitswert.

[0.0.119 · Lenkung beim Richtungswechsel](reports/0.0.119/README.md) gleicht die Drehung und den Weg beim Rückwärtsrollen an die Windows-Fassung an. Die neuen Fahrtests prüfen je fünf Messpunkte für Schulbus und Monstertruck sowie die sichtbaren Radwinkel am Bus. Beim längeren Bremsversuch bleibt eine größere Abweichung beim Monstertruck.

[0.0.120 · Bremsen nach der Ziellinie](reports/0.0.120/README.md) übernimmt die platzabhängigen Bremszeitpunkte der Windows-Fassung für Spieler und Gegner. Die Tests auf Island bestätigen den Salto am Geysir und die Explosion beim Kontakt mit einer Vulkankugel.

[0.0.121 · Meisterschaft zu zweit](reports/0.0.121/README.md) ergänzt die gemeinsame Abschlusstafel. Alle vier verglichenen Tafeln der Profiklasse stimmen in den Palettenindizes mit der Windows-Fassung überein. Die Minimap bleibt rechts oben sichtbar.

[0.0.122 · Ehrenrunde](reports/0.0.122/README.md) nutzt während der Siegerehrung im Einzelspieler die Streckentore und Tempovorgaben der Gegnersteuerung. Der Schulbus erreicht in Österreich wieder das gemessene Spitzentempo. Bei engen Kurven weicht der Lenkeinschlag noch ab.

[0.0.123 · Kurven und Sprünge über das Ziel](reports/0.0.123/README.md) nutzt die hinteren Kontaktpunkte für die automatische Wegwahl. Bei 185 von 199 aufgezeichneten Befehlen stimmt der Abschnitt mit der Windows-Fassung überein. In Brasilien zählen auch Zieleinläufe während des Sprungs.

[0.0.124 · Lenkung an Gabelungen](reports/0.0.124/README.md) gleicht 2.408 Lenkbefehle in Kanada mit der Windows-Fassung ab. Bei kürzester Sicht sank der mittlere absolute Lenkfehler von 44,01 auf 8,79 Punkte. Die getrennten Wirkungen von Geysiren und Vulkankugeln wurden auf Island erneut geprüft.

[0.0.125 · Rückkehr auf die Hauptstrecke](reports/0.0.125/README.md) gleicht die Streckentore aller sieben Kurse mit der Windows-Fassung ab. Auf den beiden kanadischen Nebenwegen sank der mittlere absolute Lenkfehler bei 185 Einzelbefehlen von 12,50 auf 1,68 Punkte.

[0.0.126 · Wegwahl vor Abkürzungen](reports/0.0.126/README.md) prüft den geplanten Weg beim nächsten Fahrbefehl. In einer kanadischen Windows-Fahrt änderte sich bei neun von 15 wiederholten Entscheidungen die Wahl. Auf Island sind Salto am Geysir und Explosion bei Kontakt mit einer Vulkankugel erneut in beiden Streckenrichtungen geprüft.

[0.0.127 · Lenken nach Fahrzeugkontakten](reports/0.0.127/README.md) trennt die Bewegung der Gegner vom nächsten Lenkbefehl. In 193 von 214 kurzen Vergleichsfahrten in Kanada lag der Lenkfehler unter einem Punkt. Zuvor waren es 156.

[0.0.128 · Gegner im Flug und Vulkansprung](reports/0.0.128/README.md) prüft sechs Fahrbefehle über der kanadischen Kreuzung. Auf Island lösen die fünf aktiven Geysire einen Salto aus. Ein Treffer mit einer aufsteigenden Vulkankugel führt zur Explosion und Rücksetzung.

[0.0.129 · Landung und Bandenkontakt](reports/0.0.129/README.md) korrigiert die Lenkung nach dem Aufsetzen und das seitliche Rutschen der Gegner bis zur Bande. Bei zehn Landungen in Kanada stimmt der Abschnitt an allen 34 verglichenen Messpunkten mit der Windows-Aufzeichnung überein.

[0.0.130 · Leitplanken beim Fahren](reports/0.0.130/README.md) prüft den Straßenrand vor der Bewegung und berechnet den Stoß nach der Bewegung im selben Schritt. Der Vergleich umfasst 102 einzelne Treffer aus Kanada und den USA. Die getrennten Reaktionen auf die fünf Geysire und beide Vulkankugeln wurden in beiden Streckenrichtungen bestätigt.

[0.0.131 · Breite Kurven und Abzweige](reports/0.0.131/README.md) erhält die Seitwärtsbewegung der Gegner auf befahrbarem Untergrund. In 29 kurzen Fahrsituationen in Kanada, in denen die bisherige Breitenbegrenzung eingriff, sank die mittlere Abweichung in der horizontalen Ebene von 49,3 auf 1,1 cm.

[0.0.132 · Fahrzeugkontur an der Bande](reports/0.0.132/README.md) gleicht die Fahrbahn- und Bandenmessung für Spieler und Gegner ab. Bei 1.759 kurzen Vergleichsfahrten in Kanada sinkt der größte Fehler der horizontalen Geschwindigkeit von 8,82 auf 2,25 m/s. Die drei neuen Tests prüfen in beiden Streckenvarianten auch den Zeitpunkt des Kontakts.

[0.0.133 · Anfahrt zur Sprungschanze](reports/0.0.133/README.md) korrigiert die Neigung und Höhe der Gegner auf den Rampen. Der neue Fahrtest vergleicht drei Anfahrten in Kanada und verfolgt einen Wagen vom Rampenanfang bis über die querende Straße.

[0.0.134 · Kuppen und Brücken](reports/0.0.134/README.md) prüft 20 kanadische Fahrabschnitte mit fünf Gegnern. Die neun aufgezeichneten Übergänge in den freien Flug werden im jeweiligen Messintervall erkannt. Zwei zusätzliche Fahrversuche prüfen die Höhe ohne zwischenzeitliche Positionskorrekturen.

[0.0.135 · Federung vor dem Abheben](reports/0.0.135/README.md) vergleicht den Schulbus bei 72 und 120 Hz mit drei kurzen Fahrten in Kanada. An sieben Messpunkten bleibt der Höhenfehler unter einem Millimeter. Bei der separaten Brückenanfahrt bleiben bis zu 15,3 cm Abweichung.

[0.0.136 · Brückenanfahrt und Geysire](reports/0.0.136/README.md) gleicht die Höhenmessung und den Leitplankenkontakt auf der Brücke in Kanada ab. Bei 120 Hz sank der mittlere Höhenfehler an 38 Messpunkten von 15,8 auf 1,4 cm. Die Island-Tests prüfen den Salto an allen fünf Geysiren und die Explosion beim Sprung in eine aufsteigende Vulkankugel.

[0.0.137 · Lenkung am Hang und Abprall](reports/0.0.137/README.md) trennt die Lenkrichtung von der Neigung der Karosserie. In Kanada sank der mittlere Höhenfehler bei 120 Hz an den 38 bisherigen Messpunkten auf 0,76 mm. Bei 51 zusätzlichen Messpunkten mit längerer Anfahrt und angenommener Nitro-Ladung lag er bei 12,24 mm. Der gespiegelte Karibiksprung besteht den Test bei beiden Physikraten.

[0.0.138 · Reifenhaftung nach dem Abprall](reports/0.0.138/README.md) trennt die Arcade-Schäden von der Klassikfassung. Bei den 51 längeren Brückenmessungen sank der mittlere horizontale Abstand zur Windows-Aufzeichnung bei 120 Hz von 25,01 auf 3,48 mm. Offen bleibt der längere Verlust des Radkontakts bei einzelnen frühen Nitrostarts in Kanada. Die Geysire und beide aufsteigenden Vulkankugeln auf Island wurden in beiden Richtungen geprüft.

[0.0.139 · Querrutschen und Kuppenflug](reports/0.0.139/README.md) korrigiert die drei auffälligen Nitrofahrten aus 0.0.138. Auf der kanadischen Startgeraden blieb der Bus bei 16 Nitrostartpunkten normal und gespiegelt außerhalb der berechneten Flüge höchstens einen Physikschritt ohne ausreichenden Radkontakt. Ein weiterer Test vergleicht den Abprall, das anschließende Abheben und den Treffer durch den Enforcer mit einer Windows-Aufzeichnung. Die genaue Eingabe und der Zwischenzustand des Gegners sind geschätzt.

[0.0.140 · Landung nach einem seitlichen Treffer](reports/0.0.140/README.md) korrigiert die doppelte Bewegung beim Übergang vom Flug zur Bodenphysik. Im kanadischen Vergleich mit Anfahrt und angesetztem Enforcer-Treffer sinkt der Abstand sechs Bewegungsschritte nach dem Aufsetzen bei 120 Hz von 9,8 auf 1,9 cm. In Brasilien vergleicht der Test die beiden Rückpralle des Coop zu den aufgezeichneten Zeitpunkten. Die Anfahrten auf allen sieben Strecken weichen beim Aufprall teils noch um mehr als einen Meter ab.

[0.0.141 · Landung am Kraterrand](reports/0.0.141/README.md) korrigiert die Landung auf Island und den Zeitpunkt von Fels- und Wasserkontakten. In 25 Windows-Vergleichen auf sieben Strecken beträgt der größte horizontale Abstand beim Aufprall mit Anfahrt 28 cm. Die gespiegelten Gegenproben sind abgeleitet und weichen bis zu 1,19 m ab.

[0.0.142 · Netzwerkrennen](reports/0.0.142/README.md) ergänzt das Einzelrennen für zwei Spieler im LAN mit vier KI-Fahrzeugen. Zwei lokale Prozesse beendeten eine vollständige Kanada-Runde mit identischen Ergebnissen. In Island wurden der Salto am Geysir und die Explosion an der Vulkankugel gleichzeitig geprüft. Ein Test auf zwei getrennten Rechnern steht aus.

[0.0.143 · Gewitter in Kanada](reports/0.0.143/README.md) nutzt beim Blitzeinschlag die Abschnittsnummer des Fahrzeugs und die Höhe aus den Streckendaten. Für 592 vorgegebene Fälle lag der Abstand zur nachgerechneten Windows-Formel unter 0,015 mm. Zufallsfolge und Farbmischung bleiben angenähert.

[0.0.144 · Geysirdampf und Wirbelsturm](reports/0.0.144/README.md) korrigiert die doppelte Staubdarstellung in den USA. Die Rauchoption wurde in sieben Bildpaaren geprüft. Bei 2.125 Folgezuständen isländischer Dampfwolken stimmten Größe und Animationsbild mit der Windows-Aufzeichnung überein. Die Zufallsfolge eines ganzen Rennens bleibt offen.

[0.0.145 · Wegwahl der Gegner](reports/0.0.145/README.md) trennt den geplanten vom befahrenen Weg. Mit den Zufallswerten der Windows-Aufzeichnung stimmten alle 44 Entscheidungen in Kanada. Auf Island bestätigten beide Netzwerkansichten den Salto am Geysir und die Explosion beim Kontakt mit einer aufsteigenden Vulkankugel.

[0.0.146 · Startaufstellung](reports/0.0.146/README.md) korrigiert die Startpositionen anhand der Fahrbahndreiecke und der Richtung des ersten Windows-Abschnitts. Bei 42 Startplätzen lag die größte horizontale Abweichung direkt nach dem Aufstellen bei 0,032 mm.

[0.0.147 · Startampel](reports/0.0.147/README.md) berechnet die Bewegung der Wagen bei angezogener Bremse in Schritten von 1/72 Sekunde. Bei 42 Messpunkten während der Startampel betrug die größte horizontale Abweichung zur Windows-Fassung 8,34 mm.

[0.0.148 · Rennstart der Gegner](reports/0.0.148/README.md) gleicht die ersten Fahrbefehle mit der Windows-Fassung ab. Die Nitrowahl stimmt bei 35 von 35 Gegnern, der ganzzahlige Lenkeinschlag bei 31. Beim stehenden Schulbus in Brasilien fällt das Rangiermanöver nach einem Auffahrstoß noch anders aus.

[0.0.149 · Zeitsteuerung beim Start](reports/0.0.149/README.md) trennt Ladezeit, Fahrzeugbewegung und Rennuhr. Mit denselben Bildzeiten wie in den Windows-Aufnahmen stimmen die Rangierzähler aller 35 Gegner bei Grün. In Brasilien fährt der zweite Gegner im Vergleichslauf nach dem Stoß weiter. Bei kürzerer Ladezeit kann er weiterhin zurücksetzen.

[0.0.150 · Schalten und Ausweichen](reports/0.0.150/README.md) gleicht die Zugkraft beim Gangwechsel und die Lenkung im Startfeld mit der Windows-Fassung ab. Die Positionsabweichung nach zwei Sekunden sank im Vergleichslauf auf allen sieben Strecken. Bei späteren Kontakten weichen die Fahrwege weiterhin ab.

[0.0.151 · Auffahrkontakte](reports/0.0.151/README.md) gleicht die Kontaktzeit von Spieler und Gegnern ab. In den sieben aufgezeichneten Starts lag der mittlere Positionsfehler der Gegner nach zwei Sekunden bei 120 Hz bei 13,7 cm. Auf Island nahm er leicht zu. Spätere Zusammenstöße weichen weiterhin ab.

[0.0.152 · Gas an Abzweigungen](reports/0.0.152/README.md) trennt die Steigungsberechnung vom Lenkziel. Bei 1.016 einzeln geprüften Fahrsituationen auf Cape Thor stimmen alle Gasbefehle und 1.013 ganzzahlige Lenkeinschläge mit der Windows-Aufnahme überein. Geysire und Vulkankugeln wurden auch über die lokale Netzwerkverbindung geprüft.

[0.0.153 · Gewitter und Kamera](reports/0.0.153/README.md) bestätigt Blitze auch nach beiden Sprüngen in Kanada. Die Kamera übernimmt den vertikalen Stoß der Explosion. Die Startmessung über sieben Kurse ergab nach zwei Sekunden im Mittel 8 cm Abweichung für die 35 Gegner. Das gemeldete gelegentliche Ruckeln während der Fahrt bleibt offen.

[0.0.154 · Begrenzungen und Landung](reports/0.0.154/README.md) ergänzt 16 Randstücke auf vier der sieben Kurse. Die Debuganzeige unterscheidet importierte und ergänzte Kanten. Für alle elf Modelle wurden die Radpositionen an der Landung im Regenwald geprüft. Die Kamera berücksichtigt die Zeit zwischen Physikschritten. Wie flüssig sich die Fahrt auf unterschiedlichen Rechnern anfühlt, bleibt im Spiel zu prüfen.

[0.0.155 · Eisrampe und Kollisionsanzeige](reports/0.0.155/README.md) korrigiert die Reibung am Unterboden der Klassikfahrzeuge. Die Debuganzeige wertet die Fahrbahnebene aus. Am Wasserfall in Brasilien stimmen die zwölf getesteten Randstücke in beiden Spiegelvarianten mit den Fahrversuchen überein. Ergänzte Begrenzungen wirken auch auf zurückspringende Gegner.

[0.0.156 · Felswand und Kreuzungen](reports/0.0.156/README.md) ergänzt elf Randstücke in Brasilien, den USA, Österreich und Island. Zwei Wasserfallpassagen sind normal und gespiegelt geprüft.

[0.0.157 · Bodenwellen und lose Steine](reports/0.0.157/README.md) korrigiert die Fahrzeugneigung, den Drehstoß an losen Gegenständen und die Wasserkante in Kanada. Die vier Randstücke neben den Steinen in Gold Rush sind mit dem Bus in beiden Spiegelvarianten geprüft. Bei Warnlichtern und Sternen scheint mehr vom Hintergrund durch.

[0.0.158 · Steintreffer und Bodenwellen](reports/0.0.158/README.md) vergleicht sieben Flugbahnen aus Gold Rush mit der Windows-Fassung. Die losen Felsen reagieren auf Folgetreffer und drehen sich beim Abflug. Für die sichtbare Neigung berücksichtigt das Spiel benachbarte Dreiecke derselben Fahrbahnebene.

[0.0.159 · Federung und Kraterrand](reports/0.0.159/README.md) übernimmt den gemessenen Verlauf der Karosserieneigung bei Steigungswechseln. Die Seitenbegrenzung auf Island hält auch am Übergang von der Landefläche zur normalen Fahrbahn. Der Sprung über den Krater bleibt frei.

[0.0.160 · Kurzes Abheben an Bodenwellen](reports/0.0.160/README.md) erhält den von der Federung berechneten Abstand über Kuppen. Die große Flugschwelle bleibt unverändert. Lose Streckenobjekte nutzen den Karosserieumriss und denselben 36-Hz-Takt für Stoß und Flug.

[0.0.161 · Federung vor dem Absprung](reports/0.0.161/README.md) verbindet die Höhenberechnung der Rampe mit der Bewegung des Spielerwagens. Der Vergleich mit der Windows-Fassung umfasst eine Bodenwelle und eine Schanze in Japan bei 72 und 120 Hz. Die Streckenangabe zur Messfahrt in 0.0.159 und 0.0.160 ist berichtigt.

[0.0.162 · Radkontakt auf Schanzen und beim Rückprall](reports/0.0.162/README.md) berücksichtigt den Bodenabstand der Gegner auf Rampen und beim Nachspringen. Die Prüfung umfasst die Schanzenkanten aller sieben Strecken in beiden Varianten, zwei japanische Vergleichsfahrten und den Rückprall in Brasilien.

[0.0.163 · Radaufstand in Senken](reports/0.0.163/README.md) korrigiert die sichtbare Höhe und Neigung der Wagen bei abrupten Steigungswechseln. Die Messung umfasst alle elf Modelle auf den ersten 500 Metern in Kanada. Die physikalische Bewegung bleibt unverändert.

[0.0.164 · Stufen im Regenwald](reports/0.0.164/README.md) prüft den Radaufstand und die Neigung an den drei Gefällestufen in Brasilien mit allen elf Fahrzeugen. Die Physik blieb in den Vergleichsfahrten gleich. Beim Übergang aus dem freien Flug ist noch ein abrupter Wechsel der Karosserieneigung messbar.

[0.0.165 · Neigung beim Aufsetzen](reports/0.0.165/README.md) glättet den Übergang vom Kuppenflug zur Bodenberechnung für Spieler und Gegner. Bei den 54 Übergängen im Regenwald änderte sich die Karosserieneigung pro Schritt um weniger als 2,5° je Achse. Die Abweichung zwischen dem ersten rechnerischen Bodenkontakt und der sichtbaren Straße bleibt zu prüfen.

[0.0.166 · Landung am Gefälle](reports/0.0.166/README.md) prüft zwei Kuppenflüge des Enforcer in Lost Ruins anhand der Windows-Fassung. Die Gegner übernehmen nach der Landung die Höhe der Federung. Beim Spieler stimmt die Sinkgeschwindigkeit im ersten Schritt nach dem Aufsetzen bei 72 und 120 Hz mit der dritten Runde überein. Für Smoke fehlt an der Stufe weiterhin eine direkte Vergleichsfahrt.

[0.0.167 · Rückprall auf steilen Abfahrten](reports/0.0.167/README.md) prüft vier Flüge von Smoke in Lost Ruins bei 72 und 120 Hz. Beim zweiten Kontakt weicht die Höhe höchstens 4,1 cm ab. Der Lkw nahm in der Windows-Fassung den anderen Weg an der Gabelung. Für die drei Stufen selbst bleibt der direkte Vergleich offen.

[0.0.168 · Bodenkontakt zwischen zwei Sprüngen](reports/0.0.168/README.md) vergleicht zwei Flüge des vom Spieler gesteuerten Smoke auf der Hauptroute in Lost Ruins. Bei 72 und 120 Hz liegt die Abweichung der Fahrzeughöhe an acht Messpunkten jeweils unter 0,32 mm. Der sichtbare Abstand der Reifen bei einer anderen Anfahrt mit 134 km/h bleibt gesondert zu prüfen.

[0.0.169 · Coop an der Stufenkante](reports/0.0.169/README.md) prüft zwei Anfahrten aus der Windows-Fassung. Die physikalische Höhe weicht an den untersuchten Punkten um höchstens 0,97 mm ab. Beim sichtbaren Fahrzeugmodell gibt es weiterhin abrupte Höhenänderungen.

[0.0.170 · Ruhigere Karosserie an den Stufen](reports/0.0.170/README.md) verteilt die sichtbare Höhenkorrektur auf Vorder- und Hinterachse. In 66 Fahrten im Regenwald sank die Zahl der Aufwärtsbewegungen über acht Zentimeter pro Physikschritt von 58 auf 10. Die physikalische Position und der Flugzustand stimmten in allen 13.160 Schritten mit der Vorversion überein. Einzelne schnelle Neigungswechsel bleiben messbar.

[0.0.171 · Nachfedern nach der Landung](reports/0.0.171/README.md) berücksichtigt den Federweg an den einzelnen Rädern. An 40 Messpunkten aus zwei Windows-Fahrten mit Coop sank die mittlere Abweichung der sichtbaren Karosserieneigung von 1,40° auf 0,16°. Beim Bus und bei Vegas begrenzen die niedrigen Radkästen die Bewegung stärker. Der physikalische Bodenkontakt bleibt unverändert.

[0.0.172 · Skischanze und Zieleinlauf](reports/0.0.172/README.md) ergänzt die Nebenrampe in Österreich und automatisches Ausrollen auf allen sieben Strecken. Menü und Fahrzeugvorschau folgen der gewählten Auflösung einschließlich „Monitor“. Die sechs Musiktitel liegen ausschließlich lokal. Die Landepunkte weichen bei schneller Anfahrt noch um wenige Meter von der Windows-Messung ab.

[0.0.173 · Anlauf auf der österreichischen Schanze](reports/0.0.173/README.md) korrigiert den Bodenkontakt, die Neigung und den Geschwindigkeitsverlust an der Kante. In der schnellen Vergleichsfahrt liegt die erste Landung jetzt bei 72 und 120 Hz im gemessenen Windows-Bereich. Bei einer weiteren Fahrt verbleibt nach dem Rückprall eine Abweichung von bis zu 0,89 m entlang der Z-Achse.

[0.0.174 · Seitlicher Absprung auf Island](reports/0.0.174/README.md) korrigiert die seitliche Bewegung der Gegner auf vermessenen Rampen. Der zweite Gegner erreicht im Vergleichsversuch die untere Straße und wird zurückgesetzt. Alle 35 Gegner beendeten die separate Rundenprüfung auf sieben Kursen.

[0.0.175 · Federung in Kanada](reports/0.0.175/README.md) reduziert beim Schulbus die größte Neigungsänderung im Messabschnitt von 11,55° auf 1,25° pro Schritt. Die zusätzliche Dämpfung ist eine Anpassung der Darstellung. Der Bericht hält die Vergleichswerte aller elf Wagen sowie die Nitro- und Tonprüfungen fest.

[0.0.176 · Aufprall auf der unteren Straße](reports/0.0.176/README.md) prüft die Vulkanfahrt mit dem Spielerwagen. Bei 120 Hz entfällt der Rücksprung von 31,3 cm mit Spielerwerten und 33,5 cm mit Gegnerwerten. Der Aufprall bleibt im 67. Originalschritt.

[0.0.240 · HD-Oberfläche](reports/0.0.240/README.md) – Skalierbare Schrift, Auswahlmenüs und Rennanzeigen für den Eigenmodus.

[0.0.237 · HD-Texturen](reports/0.0.237/README.md) – Vorberechnete Texturen für sieben Strecken, Fahrzeuge, Menüs, Anzeigen und Effekte im Eigenmodus oberhalb von 800 × 600.

[0.0.236 · Startampel](reports/0.0.236/README.md) – Farbiger Lichtschein im Eigenmodus mit stärkerer Nachtbeleuchtung.

[0.0.235 · Hafenlichter](reports/0.0.235/README.md) – Beleuchtete Krankabine, rotes Warnlicht und sechs Positionslichter auf Cape Thor.

[0.0.234 · HD-Texturen](reports/0.0.234/README.md) – Sieben Strecken und Fahrzeuge mit dreifacher Texturauflösung je Achse im Eigenmodus.

[0.0.233 · Cape Thor](reports/0.0.233/README.md) – Elf Hafenlaternen mit warmen Lichtkegeln im Eigenmodus bei Nacht.

[0.0.232 · Gewitter in Kanada](reports/0.0.232/README.md) ergänzt im Eigenmodus bei Nacht ein kurzes, blauweißes Blitzlicht auf der gesamten ersten Strecke.

[0.0.231 · Cape Thor](reports/0.0.231/README.md) ergänzt im Eigenmodus die nächtliche Lavabeleuchtung und korrigiert die Fensterzuordnung am Frachter.

[0.0.230 · Lichtkegel beim Salto](reports/0.0.230/README.md) richtet das Nachtlicht von Spieler und Gegnern während der Drehung an der Karosserie aus.

[0.0.229 · Nachtlicht und Goldseilbahn](reports/0.0.229/README.md) ergänzt im Eigenmodus Explosions- und Sternenlicht auf allen Nachtstrecken, Feuerschein im Regenwald sowie bewegte und beleuchtete Goldladungen auf Gold Rush.

[0.0.228 · Regenwald](reports/0.0.228/README.md) ergänzt im Eigenmodus bewegtes Laub, glimmende Kohlen bei Tag und brennende Lagerfeuer und Feuerschalen bei Nacht.

[0.0.227 · Lagerfeuer](reports/0.0.227/README.md) ergänzt im Eigenmodus warmes, flackerndes Licht an den Feuerstellen der brasilianischen Nachtstrecke.

[0.0.226 · Wasserfälle](reports/0.0.226/README.md) öffnet im Eigenmodus die Talseite der nassen Fahrbahn in Brasilien.

[0.0.225 · FISH-Schild](reports/0.0.225/README.md) korrigiert die Seitenwahl am Dach der Karibik-Hütte in beiden Modi.

[0.0.224 · Schilder und Fahnen](reports/0.0.224/README.md) korrigiert die Seitenwahl der Tafeln in beiden Modi sowie die wehenden Karibik-Fahnen im Eigenmodus.

[0.0.223 · Leuchtturmkurve](reports/0.0.223/README.md) schließt die Nähte am Felsen und Dach in beiden Modi und begrenzt das Nachtlicht auf die beiden horizontalen Kegel.

[0.0.222 · Inselwind](reports/0.0.222/README.md) ergänzt im Eigenmodus die Windbewegung auf der Karibik-Karte und beleuchtet die FISH-Hütte.

[0.0.221 · Inselbeleuchtung](reports/0.0.221/README.md) ergänzt die Karibik in Eigen bei Nacht um die rotierende Doppellinse, acht Dachlichter, 37 Laternen und vier Scheinwerferpaare.

[0.0.220 · Blinkhütchen bei Nacht](reports/0.0.220/README.md) korrigiert die Überlagerung mit dem Nebel im Eigenmodus.

[0.0.219 · Höhennebel](reports/0.0.219/README.md) ersetzt in Eigen 104 weitere flache Wolkenflächen durch bewegten 3D-Nebel.

[0.0.218 · Stadtbeleuchtung](reports/0.0.218/README.md) ergänzt im Eigenmodus Fenster auf fünf weiteren Karten sowie Ampeln, Laternen und Lkw-Leuchten in den USA.

[0.0.217 · Fahrzeugbeleuchtung](reports/0.0.217/README.md) verbindet die elf Rennwagen in Eigen mit der Beleuchtung der jeweiligen Strecke.

[0.0.216 · Höhennebel](reports/0.0.216/README.md) ersetzt in Eigen die flachen Wolken über der österreichischen Schneekarte.

[0.0.215 · Österreich bei Nacht](reports/0.0.215/README.md) ergänzt in Eigen Fensterlicht, Laternen und beleuchtete Gondeln.

[0.0.214 · Volumetrischer Rauch](reports/0.0.214/README.md) ergänzt Eigen auf allen sieben Karten. Classic behält die bisherigen Rauchbilder.

[0.0.212 · Nachtlicht an Steigungen und bei Effekten](reports/0.0.212/README.md) korrigiert die Lichtkegel in Kanada für Eigen bei Nacht. Explosionen und Sterne beleuchten die Umgebung passend zur Animation.

[0.0.211 · Fensterlicht in Kanada](reports/0.0.211/README.md) ergänzt im Eigenmodus 82 beleuchtete Fenster mit weichen Schatten bei Nacht.

[0.0.210 · Aufsprung und Nachtverkehr](reports/0.0.210/README.md) behebt das Überspringen der Leitplanke nach dem Plattmodus in Classic und Eigen. Die zusätzliche Nachtbeleuchtung gilt nur für Eigen.

[0.0.209 · Tag und Nacht in Eigen](reports/0.0.209/README.md) ergänzt Nachtfahrten auf allen sieben Strecken, Scheinwerfer und eine Tagesansicht für Tokio.

[0.0.208 · Fahrzeugbeleuchtung in Eigen](reports/0.0.208/README.md) ergänzt die Heckbeleuchtung aller elf Fahrzeuge und den roten und blauen Lichtschein am Polizeiwagen.

[0.0.207 · Blaue Sterne bei der Rückkehr](reports/0.0.207/README.md) gleicht 1.800 Zustände der Sterne mit der Windows-Fassung ab.

[0.0.206 · Ausrichtung nach einem Unfall](reports/0.0.206/README.md) prüft 3.028 Zielwinkel und 1.080 Zwischenwinkel einschließlich Spiegelung.

[0.0.205 · Rückkehr an Abzweigungen und vor dem Ziel](reports/0.0.205/README.md) prüft 1.519 Abschnittsnummern und 1.514 gültige Ziele auf sieben Strecken.

[0.0.204 · Zwei Wagen am selben Rücksetzpunkt](reports/0.0.204/README.md) prüft den Abstand der Freigaben bei vertauschten Startplätzen und gespiegelter Strecke.

[0.0.203 · Aufsetzen nach der Rückkehr](reports/0.0.203/README.md) vergleicht Landeschritt und Federung mit 24 Läufen der Windows-Routine.

[0.0.202 · Warten am Rücksetzpunkt](reports/0.0.202/README.md) vergleicht 1.584 Entscheidungen mit den Windows-Routinen und prüft die Wartezeit bei drei Physiktakten.

[0.0.201 · Rückkehr nach der Lawine](reports/0.0.201/README.md) gleicht 49 Zwischenpositionen mit Windows ab. Lawinenfahrt und Rückkehr dauern zusammen 80 Schritte bis zur Freigabe bei freiem Ziel.

[0.0.200 · Felsen und Lawinenfahrt](reports/0.0.200/README.md) vergleicht 16.652 Kontaktproben und die Bewegung nach einem Lawinentreffer mit der Windows-Version.

[0.0.199 · Wirbelsturm](reports/0.0.199/README.md) vergleicht 13.468 Kontaktproben und 21 Höhenprüfungen mit den Windows-Routinen. Die optionale Kantenregel in Eigen bleibt erhalten.

[0.0.198 · Verkehrskontakte](reports/0.0.198/README.md) vergleicht 16.340 Proben an zwölf Objekten mit der Windows-Routine. Der Zeitversatz bei zwei Wagen am Bahnübergang bleibt offen.

[0.0.197 · Vulkansteine](reports/0.0.197/README.md) vergleicht 6.174 Kontaktpunkte und zwei Flugbahnen mit der Windows-Routine. Die Kantenprüfung bleibt über die Variantenregeln verfügbar.

[0.0.196 · Eigen und Classic](reports/0.0.196/README.md) trennt die Erweiterungen nach Variante. Der Grafiktest auf Snake Island zeigt Schnee und Nachtfilter nur in Eigen. Weitere Strecken und Fahrzeuge sind als Katalogeinträge vorbereitet, aber noch nicht spielbar.

[0.0.195 · Effekte und Rennuhr](reports/0.0.195/README.md) prüft die Positionen der drei beweglichen Quellen auf Gold Rush über 6.005 Effektschritte mit und ohne Ladezeit. Alle geprüften Koordinaten stimmen mit den isolierten Windows-Routinen überein.

[0.0.194 · Bewegungsbahnen](reports/0.0.194/README.md) vergleicht alle 73 Bahnen mit den Windows-Routinen. Bei 36 und 120 Hz blieb der Abstand an den geprüften Zeitpunkten unter 0,07 mm.

[0.0.193 · Rauch und Trümmer](reports/0.0.193/README.md) prüft beide Rauchoptionen über je 1.201 Schritte. Zufallszustand, Anzahl aktiver Trümmer und 242 Wurfpositionen stimmen im isolierten Vergleich überein.

[0.0.192 · Wirbelsturm in Gold Rush](reports/0.0.192/README.md) prüft 8.192 Treffer und einen vollständigen Umlauf mit acht vorgegebenen Kontakten. In allen 1.201 Schritten stimmt der Zufallszustand mit den isolierten Windows-Routinen überein.

[0.0.191 · Intro und Spielvarianten](game/classic/README.md) speichert die Startauswahl und trennt Spielstände und Geister nach Variante. Ein lokaler Test mit Sprint bestätigte eine Runde und den KI-Faktor 1,15 nach dem Wechsel.

[0.0.190 · Explosionen und Kamerastoß](reports/0.0.190/README.md) vergleicht 7.040 Schritte und 1.024 Splitter mit der deutschen Windows-Fassung. Auch bei abgeschaltetem Rauch bleibt der nächste Zufallswert im Test erhalten.

[0.0.189 · Flugbahnen von Steinen und Hütchen](reports/0.0.189/README.md) prüft 4.096 Würfe und 2.048 Höhenabfragen. Die Aufwärtsgeschwindigkeiten stimmen bei identischer Zufallsfolge mit dem Original überein.

[0.0.188 · Splitter und lose Hindernisse](reports/0.0.188/README.md) vergleicht 384 Splitter mit der Windows-Routine. Alle 2.304 Werte für Flug und Drehung stimmen bei gleichen Eingaben überein.

[0.0.187 · Automatik nach einem Stoß und im Flug](reports/0.0.187/README.md) prüft 20.440 Fälle für Bremsen und Gangvorgabe an der deutschen Windows-Fassung. Auch bei gespiegelten Koordinaten stimmen die Entscheidungen überein. Der Bremstest deckt einen Vorwärtsschub bei eingelegtem Rückwärtsgang ab.

[0.0.184 · Eigene Streckennamen und Rennvorgaben](reports/0.0.184/README.md) prüft 18 Seiten der Kursauswahl, die Kartenränder und die Übernahme der Einstellungen ins Rennen.

[0.0.182 · Getriebe pro Fahrzeug](reports/0.0.182/README.md) ergänzt eigene Gangkurven und Schaltzeiten für Spieler und KI. In der Standardkonfiguration stimmen 7.000 Zugkraftwerte und 10.584 Schaltfälle mit den emulierten Windows-Routinen überein.

[0.0.181 · Geisterwagen im Originaltakt](reports/0.0.181/README.md) prüft 10.092 Fahrpunkte einer vollständigen Drei-Runden-Aufzeichnung. Die emulierten Windows-Routinen und Godot stimmen bei 21.600 Posen einschließlich der Wiederholungen am Ziel und bei 64.800 Platzvergleichen überein.

[0.0.180 · Zielkameras und Ergebnistabelle](reports/0.0.180/README.md) ergänzt die beiden Tasten aus der deutschen Original-Readme. Alle 21 festen Kameras sind auch auf den gespiegelten Kursen auswählbar. Im Netzwerk wechselt jeder die Ansicht unabhängig.

[0.0.179 · Steigungswechsel auf Schanzen](reports/0.0.179/README.md) korrigiert Hangbeschleunigung und Weg für den Rest eines Physikschritts. Die Anfahrtsprüfung berücksichtigt den letzten Motorbefehl vor dem Ausrollen. Eine eigenständige Windows-Messung der gespiegelten USA-Schanze fehlt.

[0.0.178 · Lenken an der Schanzenkante](reports/0.0.178/README.md) teilt gelenkte Rampenfahrten bei 120 Hz an den 72-Hz-Grenzen des Originals. Der Vergleich in Cape Thor prüft die Messfahrt mit Gegnerwerten und vergleicht den Spieleraufprall bei beiden Taktraten.

[0.0.177 · Originalvorspann](reports/0.0.177/README.md) ergänzt die sechs CDP-Abschnitte und die zugehörige Tondatei. Alle 362 Bilder stimmten vor der Überblendung mit der Ausgabe des emulierten Windows-Decoders überein.

## Arbeitsliste

- [x] [M00 · Grundprojekt und Prüfläufe](prompts/M00.md)
- [x] [M01 · Fahrmodelle vergleichen](prompts/M01.md)
- [ ] [M02 · Drei Wagen und Kamera](prompts/M02.md)
- [x] [M03 · Kranbogen bauen](prompts/M03.md)
- [x] [M04 · Erstes vollständiges Rennen](prompts/M04.md)
- [x] [M05 · Das erste Fahrerfeld](prompts/M05.md)
- [x] [M06 · Kontakt, Schub und Extras](prompts/M06.md)
- [ ] [M07 · Erste Netzpartie](prompts/M07.md)
- [ ] [M08 · Online-Fahrgefühl absichern](prompts/M08.md)
- [ ] [M09 · Werkstatt und Profil](prompts/M09.md)
- [ ] [M10 · Erstes Storykapitel](prompts/M10.md)
- [ ] [M11 · Editor und Validierung](prompts/M11.md)
- [ ] [M12 · Stadt und Fuhrpark ausbauen](prompts/M12.md)
- [ ] [M13 · Die Nachtschicht abschließen](prompts/M13.md)
- [ ] [M14 · Meisterschaften](prompts/M14.md)
- [ ] [M15 · Private Lobbys und Kurstausch](prompts/M15.md)
- [ ] [M16 · Inszenierung und Bedienbarkeit](prompts/M16.md)
- [ ] [M17 · Veröffentlichungsprüfung](prompts/M17.md)

## Nachweise je Auftrag

Datum und Version, geänderte Dateien, Startbefehl, Testbefehle samt Ergebnis, offene Praxistests, getroffene Entscheidungen und nächster Schritt. Nur bestandene Aufträge abhaken.


## M00 · Abgeschlossen am 25.12.2026

**Version und Ergebnis:** Godot `4.8.stable.official.6b1d9928d`, Jolt aktiv, 120 Hz. Die konfigurierte Startszene lädt fehlerfrei. Ungültige IDs werden verständlich abgelehnt. Alle M00-Abnahmekriterien bestanden. [Vollständiger Prüfbericht mit Befehlen, Ist-Ausgaben und Renderaufnahme](reports/M00/README.md).

**Geänderte/neu angelegte Dateien:**

- `game/project.godot`, `game/scenes/start.tscn`: eigenes Spielprojekt, Jolt/120 Hz, Eingaben, Startszene.
- `game/scripts/start.gd`, `runtime_check.gd`, `design_data.gd` sowie zugehörige `.gd.uid`-Dateien: sichtbare Testfläche, Kamera, Debugfeld, Laufzeitprüfung und validierter Datenloader.
- `game/data/katalog.json`, `game/data/kranbogen.json`, `tools/import_design.py`: bytegleiche, reproduzierbare Kopien der unveränderten Designquellen unter `res://data/`.
- `game/tests/headless.gd`, `capture.gd`, zugehörige `.gd.uid` und `invalid.json`: In-Game-Test, Daten-Negativfälle und Renderprüfung; `tests/test_import.py`: Importtests.
- `game/export_presets.cfg`: Linux-Paketprüfung mit expliziter JSON-Aufnahme; `game/README.md`: Start, Import und Tests.
- `docs/Abhaengigkeiten.md`, `docs/licenses/Godot-LICENSE.txt`, `Godot-COPYRIGHT.txt`: Engine-Version, Herkunft, Prüfsummen und Lizenztexte.
- `reports/M00/`: Prüfbericht, neun Textprotokolle und `start.png`; `.gitignore`: Godot-/Python-Caches; `README.md` und `STATUS.md`: aktueller Einstieg und Übergabe.

Bestehende Änderungen wurden erhalten. `probe/`, `design/`, die ursprünglichen acht Datenprüfungen und die Auftragsdateien bleiben inhaltlich unverändert. Keine Fahrzeugbibliothek und keine fremden Medien übernommen.

**Startbefehl vom Hauptordner:**

```sh
python3 tools/import_design.py
/tmp/vollquer-tools/Godot_v4.8-stable_linux.x86_64 --path game
```

Die Test-Engine liegt temporär unter `/tmp`; für dauerhafte Nutzung Godot 4.8-stable bereitstellen. Mit Godot im PATH lautet der Start `godot --path game`. Die zehn Aktionen aus Spielkonzept 04 sind in der Input Map hinterlegt. Esc beendet die Testszene.

**Tatsächlich ausgeführte Prüfungen:**

- Python: `python3 -m unittest discover -s tests -v` → 11/11 bestanden (8 vorhandene, 3 neue).
- Unabhängige Probe: `godot --headless --path probe --script prueflauf.gd` → Exit 0, 240 Ticks, 8 Landungen, 7.680 Bodentreffer, ENet lokal.
- Spiel: `godot --headless --path game --script tests/headless.gd` → 208 Prüfungen, 0 Fehler, einschließlich 23 Datenmutationen, defektem JSON, fehlender Datei, Eingaben, Kamera, Debugfeld und Bodenkollision.
- Negativaufruf mit `-- --car V99` → erwarteter Exit 1 und Meldung mit unbekannter ID.
- Direkter Headless-Start mit `--quit-after 120` sowie Editorimport → Exit 0, keine Fehler.
- Grafikstart und tatsächliche Sichtprüfung der gespeicherten Aufnahme → Testfläche/Debugfeld bei 1280 × 720 sichtbar, GTX 1050 Ti / OpenGL Compatibility.
- PCK-Export und Start aus leerem `/tmp/vollquer-isolated` → dieselben 208 Prüfungen bestanden; Daten benötigen keinen Zugriff auf `design/`.

Hier wurde `godot` durch den oben angegebenen vollständigen Engine-Pfad ersetzt. Die XDG-Konfigurations-, Daten- und Cacheverzeichnisse lagen für die abschließenden Editor-/Grafik-/Paketprüfungen unter `/tmp`. Lokale UDP-/Editor-/Anzeigezugriffe wurden nach Sandboxfehlern mit erlaubtem Zugriff erneut erfolgreich ausgeführt. Ein anfangs fehlerhafter numerischer Arrayvergleich im Loader wurde korrigiert und erneut getestet. Details und tatsächliche Ausgaben stehen im Prüfbericht.

**Offene Praxistests/Grenzen:** Physisches Gamepad, Windows-Start, eigenständige Client-Exporte und weitere Hardware wurden nicht geprüft. Keine Fahrmodell-, Internet- oder Leistungsmessung. Noch kein Fahrzeugcontroller und kein Optionenmenü; Eingaben vorerst im Godot-Projekt umbelegbar. Die unabhängige Probe ist kein Fahrmodellnachweis.

**Entscheidung und nächster Auftrag:** M00 beendet. Als Nächstes [M01 · Fahrmodelle vergleichen](prompts/M01.md); noch keine Fahrzeugbibliothek ausgewählt.

## M01 · 25.12.2026 · Version 0.0.2

Der Kiesel 73 fährt mit beiden Radmodellen. Start vom Hauptordner mit `godot --path game` oder `/tmp/vollquer-tools/Godot_v4.8-stable_linux.x86_64 --path game`. Die Tasten 1–4 wählen Asphalt, Schotter, Kreisbahn und Rampe. Tab wechselt das Fahrmodell. Der [Prüfbericht](reports/M01/README.md) enthält die vollständigen Testbefehle, [Messwerte](reports/M01/results.md) und [Rohdaten](reports/M01/runs.log).

**Entscheidung.** Easy ist wegen des kleineren Integrationsumfangs und der geringen Sprintstreuung der Standard für M02. Advanced bleibt als Gegenprobe verfügbar. Beide nutzen den eigenen Antrieb und ihre jeweiligen Aufhängungs- und Reifenmodule mit identischen Eingaben. Godot 4.8.stable.official.6b1d9928d, Jolt, 120 Hz, 860 kg, Frontantrieb.

**Ergebnisse.** Je zehn Wiederholungen von fünf Manövern mit einem und acht Wagen für zwei Modelle ergaben 200 bestandene Läufe. Easy / Advanced erreichten 100 km/h im Median in 7,750 / 8,475 s. Die Bremswege betrugen 46,24 / 58,48 m auf Asphalt und 73,09 / 90,07 m auf Schotter. Effektiver Kreisradius 31,97 / 16,14 m. Median der p95-Controllerzeit im Sprint mit acht Wagen 0,863 / 0,925 ms. Keine Abweichung von Sprint und Asphaltbremsung bei simulierten 30, 60 und 144 FPS.

- `python3 -m unittest discover -s tests -v` bestand mit 11 Tests.
- `godot --headless --path probe --script prueflauf.gd` bestand mit 240 Ticks, acht Landungen, 7.680 Treffern und lokalem ENet.
- `godot --headless --path game --fixed-fps 60 --script tests/headless.gd` bestand mit 218 Prüfungen im Projekt und im exportierten PCK, einschließlich Fahren, Rücksetzen, Transfer und Ablehnung eines ungültigen Gangs oder falschen Modells.
- `godot --headless --path game --fixed-fps 30 --script tests/compare.gd` bestand ebenso wie die Auswertung über `python3 tools/compare_results.py`. Direkter Headless-Start und [Renderaufnahme](reports/M01/start.png) geprüft.

**Dateien.** Neu sind `game/drive/{kiesel,yard,visuals}.gd`, die Module und Lizenzen in `game/vendor/{easy,advanced}/`, `game/tests/compare.gd`, die zugehörigen UIDs, `tools/compare_results.py` und `reports/M01/`. Angepasst wurden `game/scripts/start.gd`, `game/tests/headless.gd`, `game/export_presets.cfg`, beide README-Dateien, `docs/Abhaengigkeiten.md` und `STATUS.md`. Der bisher lokale M00-Projektstand wird als Grundlage mitgeführt. Die Quelldaten und die Referenzprobe bleiben unverändert.

**Offen.** Physische Gamepad- und menschliche Fahrtests, Windows, reale Bildraten auf Zielhardware und Internetbetrieb sind nicht nachgewiesen. Die Lastmessung isoliert die Wagen ohne gegenseitige Kontakte. Der nächste Auftrag ist [M02 · Drei Wagen und Kamera](prompts/M02.md).

## M02 · 25.12.2026 · Version 0.0.3

**Technische Prüfungen bestanden, menschlicher Vergleich offen.** Start mit `godot --path game` oder `/tmp/vollquer-tools/Godot_v4.8-stable_linux.x86_64 --path game`. F1–F3 wechseln die drei Wagen, 5 wählt die Acht und 4 die Rampe. F4 zeigt alle Radwerte, F5–F8 schalten einzelne Räder um. Esc öffnet die [Bedienung](game/README.md).

**Dateien.** Angepasst wurden `game/drive/kiesel.gd`, `game/drive/visuals.gd` und `game/scripts/start.gd`. Neu sind `game/drive/chase.gd`, `game/drive/eight.gd`, `game/scripts/controls.gd`, `game/tests/course.gd`, `game/tests/starters.gd` mit UIDs und `tools/check_starters.py`. Beide README-Dateien, der Status und [reports/M02](reports/M02/README.md) dokumentieren die Bedienung und Prüfung. Die beiden MIT-Module aus M01 und die Entwurfsdaten blieben unverändert.

**Messungen.** Die Mittelwerte für Kiesel / Kranich / Wildling lagen bei 8,032 / 7,107 / 7,866 s auf Asphalt. Auf Schotter gewann der Wildling alle zehn Sprints. Der Bremsweg auf Asphalt lag bei 55,56 / 57,65 / 55,61 m, auf Schotter bei 78,27 / 78,83 / 78,10 m. Die feste Eingabespur ergab bei simulierten 30, 60 und 144 FPS dieselben Zeiten und Wege im jeweiligen ersten Lauf. Jolt blieb auf 120 Hz. Alle drei Wagen durchfuhren die Acht und landeten mit vier Radkontakten. Die Rückwärtsfahrt hielt den Kamerawinkel, der Driftversuch blieb unter 90°/s. Die beiden Kurvenaufnahmen und die [Fahrtwerte](reports/M02/course.log) sind im Bericht verlinkt.

**Tests.** `python3 -m unittest discover -s tests -v` bestand mit 11 Tests. `godot --headless --path probe --script prueflauf.gd` bestand mit 7.680 Treffern und lokalem ENet. Der direkte Spielstart, 218 Godot-Prüfungen im Quellprojekt und im isolierten Linux-Paket sowie die 20 M01-Kurzläufe bestanden. `godot --headless --path game --fixed-fps 60 --script tests/course.gd` und `python3 tools/check_starters.py` bestanden ebenfalls. [Vollständige Befehle und Rohdaten](reports/M02/README.md).

**Nächster Schritt.** Rückmeldung aus dem Fahrversuch zur Unterscheidbarkeit der drei Wagen dokumentieren. M02 bis dahin offen lassen. Anschließend folgt [M03 · Kranbogen bauen](prompts/M03.md). Physisches Gamepad, Windows und Leistung auf Zielhardware sind weiterhin ungeprüft.

## M03 · 25.12.2026 · Version 0.0.4

**Abgeschlossen.** Der Auftrag zum Fortfahren wurde als Freigabe für den Streckenbau bei weiterhin offener menschlicher Abnahme von M02 verstanden. Start mit `godot --path game -- --kranbogen`. Die Tasten 6 und 7 wählen Normal- und Gegenrichtung. F9 zeigt Tore, Belag und Tangente.

**Dateien.** Neu sind `game/drive/kranbogen.gd`, `game/drive/circuit.gd` und `game/tests/track.gd` samt UIDs. Angepasst wurden `game/scripts/{design_data,start,controls}.gd`, `game/drive/{kiesel,visuals}.gd`, beide README-Dateien und dieser Status. Die Quelldaten blieben unverändert. [Prüfbericht, Befehle und vier Aufnahmen](reports/M03/README.md) · [Fahrprotokoll](reports/M03/track.log).

**Ergebnisse.** `godot --headless --path game --fixed-fps 30 --script tests/track.gd` bestand im Projekt und im isolierten Linux-Paket. Die Strecken messen 1.063,719 m über die Werkhalle und 1.002,707 m durch den Gießhof. Der Kiesel 73 durchfuhr beide Äste in beiden Richtungen mit vier Radkontakten und jeweils vier Toren. Die ebene Startnaht bestand 100 Überfahrten bei 120,01 km/h. Elf Negativfälle bestanden. Die Grafikprüfung lief auf einer GTX 1050 Ti.

**Regression.** `python3 -m unittest discover -s tests -v` bestand mit elf Tests. `godot --headless --path probe --script prueflauf.gd` bestand mit 7.680 Treffern und lokalem ENet. Beide direkten Spielstarts, 218 Godot-Prüfungen, 20 Kurzläufe, die M02-Fahrtests auf dem Prüfgelände und die Auswertung der bestehenden M02-Messdaten bestanden.

**Offen.** Den menschlichen Fahrvergleich für M02 nachtragen, sobald Rückmeldung vorliegt. Die T01-Runden wurden automatisiert mit einem einzelnen Kiesel gefahren. Der Servicepunkt hat noch keine Reparaturfunktion. Der nächste Entwicklungsauftrag ist [M04 · Erstes vollständiges Rennen](prompts/M04.md).

## Fahrphysik · 25.12.2026 · Version 0.0.5

Zwischenstand nach M03. Die Lenkung, Seitenführung, Gegenlenk- und Traktionshilfe sowie das Gleiten an Leitplanken wurden in `game/drive/kiesel.gd` und `game/drive/circuit.gd` angepasst. Neu sind `game/tests/handling.gd` mit UID und der [Prüfbericht samt Vorher-Nachher-Messungen](reports/0.0.5/README.md). Die Bedienung ist in `game/README.md` ergänzt.

Start mit `godot --path game -- --kranbogen`. Prüfung mit `godot --headless --path game --fixed-fps 30 --script tests/handling.gd`. Bei der Anfahrt auf K1 mit 85 km/h kamen alle drei Starter bis K2 ohne Bandenkontakt durch. Bei 24 absichtlichen Bandentreffern gelang die Weiterfahrt. Der neue Test bestand auch aus dem isolierten Linux-Paket.

Die menschliche Abnahme von M02 bleibt offen. Der nächste Meilenstein ist weiterhin M04. M06 behandelt Schäden, Schub und die Belastungsprüfungen für Barrieren.

## M04 · 25.12.2026 · Version 0.0.6

**Abgeschlossen.** Mit `godot --path game -- --rennen` oder Taste 8 das Rennmenü öffnen. Zeitfahrt mit persönlichem Geist oder Einzelrennen wählen, dann mit Enter starten. Die Fahrphysik von 0.0.5 bleibt erhalten. Der menschliche Fahrzeugvergleich aus M02 steht weiterhin aus.

**Dateien.** Neu sind `game/race/{director,session,ghost,display}.gd`, `game/tests/race.gd` und die zugehörigen UIDs. Angepasst wurden `game/scripts/{start,controls}.gd`, beide README-Dateien und dieser Status. [Prüfbericht mit Befehlen und Aufnahmen](reports/M04/README.md) · [Messprotokoll](reports/M04/race.log).

**Ergebnis.** `godot --headless --path game --fixed-fps 30 --script tests/race.gd` bestand ebenso wie die Wiederholung mit 60 FPS und der isolierte Paketlauf. In beiden Richtungen erreichte der Kiesel das Ziel über beide Äste. Die Zeitfahrt über zwei Runden mit Astwechsel dauerte 1:45,761. Die erste Querung, Rückwärtsfahrten und ausgelassene Tore gaben keine Runde. Doppelquerung, Fotofinish, Nachlauf, Anker, Rücksetzung, Geist und Neustart bestanden.

**Regression.** `python3 -m unittest discover -s tests -v` bestand mit elf Tests. `godot --headless --path probe --script prueflauf.gd` bestand mit 7.680 Treffern und lokalem ENet. Auch die direkten Starts, 218 Godot-Prüfungen, die 20 Kurzläufe und die Fahrtests bis 0.0.5 bestanden.

**Nächster Schritt.** [M05 · Das erste Fahrerfeld](prompts/M05.md). Aktuell fährt ein Spieler allein. Mehrfahrerfälle wurden mit simulierten Überquerungen geprüft. Die menschliche Probefahrt zum Vergleich der drei Wagen bleibt offen.

## M05 · 25.12.2026 · Version 0.0.7

**Fahrerfeld.** `godot --path game -- --rennen` oder Taste 8 öffnet die Auswahl. Enter startet standardmäßig drei Runden im Club mit sieben Gegnern. Beim Neustart bleibt der Startwert erhalten. Wer zurück zur Auswahl geht, erhält einen neuen. Die Kamera zeigt das gesamte Feld und markiert den eigenen Wagen. Im Rennen sind Platz und Nachlauf sichtbar. Das Ergebnis enthält alle acht Zeiten, Bestzeiten und Rücksetzungen. Zeitfahrt und Einzelrennen bleiben spielbar.

**Dateien.** Neu sind `game/race/{input_frame,line,club}.gd`, `game/tests/{club,field}.gd` mit UIDs, `tools/check_field.py`, `tests/test_field.py` und [reports/M05](reports/M05/README.md). Angepasst wurden `game/race/{director,session,display}.gd`, `game/drive/visuals.gd`, `game/scripts/start.gd`, `game/tests/race.gd`, beide README-Dateien und dieser Status. Die Fahrphysik und Streckendaten blieben unverändert.

**Messungen.** 20 Dreirundenrennen pro Richtung mit automatisiertem Testfahrer. In beiden Richtungen erreichten jeweils 140 von 140 Gegnern innerhalb des Nachlaufs das Ziel. Der Kranich S musste einmal an Knoten 5 und einmal an Knoten 9 rangieren. Kein Fahrer brauchte eine Rücksetzung. [Einzelwerte](reports/M05/feld.csv) und [Staus nach Knoten](reports/M05/README.md#engstellen-und-rücksetzungen).

**Prüfungen.** `godot --headless --path game --fixed-fps 30 --script tests/club.gd` bestand einschließlich des blockierten Fahrers. Die Serie lässt sich mit `godot --headless --path game --fixed-fps 15 --script tests/field.gd -- 0 40` wiederholen. `python3 tools/check_field.py reports/M05/feld.log` prüft die gespeicherten Läufe. `python3 -m unittest discover -s tests -v` bestand mit 15 Tests, `godot --headless --path probe --script prueflauf.gd` mit 7.680 Bodentreffern und lokalem ENet. Beide direkten Starts, 218 Godot-Prüfungen, 20 M01-Kurzläufe, Prüfgelände, Handling, T01 und M04 einschließlich Geist bestanden. Der isolierte Linux-Pakettest umfasste die Grundprüfungen, den Club-Test und ein vollständiges Feldrennen. Die vier Spielaufnahmen wurden geprüft. [Befehle und Grenzen](reports/M05/README.md#weitere-prüfungen).

**Offen.** Die Schwierigkeit im Club und die Unterscheidbarkeit der drei Wagen aus M02 müssen noch von Menschen bewertet werden. Nächster Entwicklungsauftrag ist [M06 · Kontakt, Schub und Extras](prompts/M06.md).

## M06 · 25.12.2026 · Version 0.0.8

**Freies Rennen.** Mit `godot --path game -- --rennen` oder 8 die Auswahl öffnen. Enter startet drei Runden gegen sieben Club-Gegner. Shift hält den Schub, E löst ein Extra aus. Das HUD zeigt vier Schadenszonen, Ladung, Slot, aktive Sperren und die Werkhalle. Club pur, Zeitfahrt und Einzelrennen bleiben erhalten. Die portable Linux-Demo liegt lokal unter `build/Vollquer-0.0.8-linux-x86_64.tar.gz`. Nach dem Entpacken im Paketordner `./Vollquer` starten. [Bedienung und Paketbau](game/README.md#linux-demo)

**Dateien.** Neu sind `game/race/{systems,equipment,instruments}.gd`, `game/tests/{impact,equipment,demo}.gd` samt UIDs, `tools/package_demo.py` und [reports/M06](reports/M06/README.md). Änderungen an `game/drive/kiesel.gd`, `game/race/{director,session,display,club}.gd`, `game/scripts/start.gd`, `game/tests/{club,field}.gd`, beiden README-Dateien, diesem Status und `.gitignore`. Die Radbibliotheken und der Katalog sind unverändert.

**Abnahme.** Die beiden Läufe mit Startwert 73 und der Lauf in Gegenrichtung endeten mit jeweils acht von acht Wagen im Ziel. Beim Neustart blieben Reihenangebot und Platzierung gleich. Die Zielzeiten wichen um höchstens 0,449 s ab. 200 von 200 Anfahrten auf eine 20 cm starke Bande mit Schub blieben ohne Durchbruch. Der Frontaufprall verursachte bei 20, 40 und 60 km/h insgesamt 1,33, 13,18 und 37,35 Punkte. Zwei Sekunden Streifen zählten einmal. Acht Wagen in der Engstelle, alle Extras, Service, Schutzfristen, Doppelaufnahme, kombinierte Eingaben, Dachreset und Luftphase bestanden.

**Prüfungen.** `python3 -m unittest discover -s tests -v` bestand mit 15 Tests, `godot --headless --path probe --script prueflauf.gd` mit 7.680 Treffern und lokalem ENet. Im Spiel liefen `godot --headless --path game --fixed-fps 30 --script tests/impact.gd`, derselbe Aufruf für `tests/equipment.gd` sowie `godot --headless --path game --fixed-fps 15 --script tests/demo.gd`. Die bisherigen Kurz- und Fahrprüfungen, zwei Club-Rennen und das entpackte Paket einschließlich eines gerenderten Rennens bestanden. [Befehle, Messungen und Aufnahmen](reports/M06/README.md)

**Offen.** Der Versuch mit fünf neuen Fahrern steht aus. Das betrifft auch den Fahrzeugvergleich aus M02 und die Schwierigkeit aus M05. Windows, physisches Gamepad und Zielhardware bleiben ungeprüft. Nächster Entwicklungsauftrag ist [M07 · Erste Netzpartie](prompts/M07.md).

## Fahrgefühl · 25.12.2026 · Version 0.0.9

**Arcade** ist eine Zwischenversion nach M06. Mit `godot --path game -- --rennen` und Enter starten. Shift kurz drücken für Turbo, in der Kurve die Leertaste für einen Drift antippen. Der bisherige Modus „Freies Rennen“ bleibt über ← erreichbar. Alle acht Fahrer nutzen im Arcade-Modus die neue Lenkung, Haftung und Schublogik. Kamera, Richtungstafeln, Spuren und Fahrton dienen der Orientierung.

**Prüfung** mit Godot 4.8 und Jolt bei 120 Hz. Der Kiesel erreichte 100 km/h in 4,29 s. Bei 90 km/h und halbem Gas änderte sich sein Kurs in einer Sekunde um 60,9°. Zwei simulierte Tastaturrunden über die Spielereingabe blieben ohne Kontakt oder Reset. In den drei automatisierten Feldrennen kamen alle 24 Starter ins Ziel. [Testablauf, Aufnahmen und Linux-Paket](reports/0.0.9/README.md).

Die persönliche Beurteilung von Fahrgefühl und Schwierigkeit bleibt offen. Der nächste reguläre Auftrag ist [M07 · Erste Netzpartie](prompts/M07.md).

## Arcade auf dem Kranbogen · 25.12.2026 · Version 0.0.10

Die Arcade-Rennen haben drei Sprungflächen mit rollenden Kabeltrommeln und eine Schrottpresse im Gießhof. Treffer drücken die Karosserie flach und vertauschen kurz die Lenkung. Nach einer Explosion wird der Wagen wieder auf der Straße abgesetzt. Die Regeln gelten für das gesamte Feld. Das freie Rennen behält die bisherigen Regeln.

Die Testfahrten in beiden Richtungen, die Sprung- und Unfalltests sowie der Grafikvergleich sind im [Prüfbericht](reports/0.0.10/README.md) dokumentiert. In der Stichprobe sank die Zahl der Zeichenaufrufe im Median von 902 auf 86. Schwächere Hardware, das physische Gamepad und menschliche Spieltests bleiben offen. [M07](prompts/M07.md) bleibt der nächste reguläre Auftrag.
