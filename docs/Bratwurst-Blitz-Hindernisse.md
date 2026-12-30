# Autobahnland – Aktionen für die Fahrzeuge

Stand 0.0.299. Die Einträge gelten für Spieler und Computergegner. Die Nummern bleiben für die weitere Abstimmung gleich. Die früheren Fahrgeschäfte und Ritter entfallen. Die freigewordenen Nummern 05, 06, 22, 35–41 und 44 bleiben unbesetzt.

## Hindernisse und Fahrbahneffekte

Ein kurzer Treffer nimmt dem Fahrzeug einmalig 22 % seines horizontalen Tempos. Es kann sofort wieder beschleunigen. Die halbe Drehung dauert 0,62 s und endet mit dem Heck in der bisherigen Fahrtrichtung. Beim Herausschieben bleibt der Wagen sichtbar, bis er die Straße verlassen hat. Erst dort folgen der normale Feuerball und die Rücksetzung. Ein fallender Fels nutzt den bestehenden Platt-Effekt. Beläge behalten zusätzlich ihre bisherige Haftung.

Die Prozentwerte auf Belägen beziehen sich auf die Reifenhaftung auf Asphalt. Die 40 Leitbaken bleiben nach einem Treffer bis zum nächsten Rennstart liegen und blinken weiter. Die übrigen losen Hindernisse stehen nach fünf Sekunden wieder an ihrem Platz.

| Nr. | Hindernis | Aktion |
|---|---|---|
| 01 | Baustellenbaken (40) | Kurz verlangsamen |
| 02 | Mülltonnen (3) | Kurz verlangsamen |
| 03 | Obstwagen | Kurz verlangsamen, Obstkisten fallen herunter |
| 04 | Bäckereitor | Kurz verlangsamen |
| 07 | Fässer vom Lieferwagen | Kurz verlangsamen |
| 08 | Transportkisten am Salzstadel (4) | Kurz verlangsamen |
| 09 | Nasse Bohlen auf der Salzbrücke | 50 % Haftung, kurz verlangsamen, einmal je Durchfahrt |
| 10 | Gülletraktor mit Anhänger | Über den Fahrbahnrand schieben, dann Explosion und Rücksetzung |
| 11 | Güllespur | Zeitweise 40 % Haftung auf der betroffenen Straßenseite, kurz verlangsamen |
| 12 | Kühe an der Viehtrift (4) | Kurz verlangsamen |
| 13 | Zinken des Heuwenders | Über den Fahrbahnrand schieben, dann Explosion und Rücksetzung |
| 14 | Rollender Heuballen | 81 % Tempo, Seitenstoß und Drehung |
| 15 | Weidezaun am Kuhstall | 97 % Tempo, Zaun zerbricht |
| 16a | Schlamm auf der Strecke | 55 % Haftung, kurz verlangsamen |
| 16b | Nasse Bergstraße, nasses Holz und feuchte Weide | 68 % Haftung, kurz verlangsamen |
| 17 | Holzlader auf der Forstquerung | Sofortige Explosion am Trefferort und Rücksetzung, auch bei leerer Rückfahrt |
| 18 | Zugbrücke | Winkel bis 10°, die Brücke verändert den Absprung |
| 19 | Fallgitter | Über den Fahrbahnrand schieben, dann Explosion und Rücksetzung |
| 20 | Burgtor am Nebenweg | 97 % Tempo, Tor zerbricht |
| 21 | Steinschlag an der Talabfahrt | Nur der erste Treffer von oben drückt den Wagen platt. Nach dem Aufprall rollt der Stein ohne weitere Wirkung aus. |
| 23 | Holzrutsche | 76 % Lenkwirkung, zusätzlicher Schub bergab bis 162 km/h |
| 24 | Last am Holzgreifer | Über den Fahrbahnrand schieben, dann Explosion und Rücksetzung |
| 25 | Rollender Baumstamm, treibt anschließend flussabwärts | 81 % Tempo, Seitenstoß und Drehung |
| 26 | Sägemehl | 60 % Haftung, kurz verlangsamen |
| 27 | Roboterarme | Sofort um 180° drehen und abhängig vom Tempo beim Treffer weiterrutschen |
| 28 | Lackierstation mit Sprühnebel | Vorübergehend weinrot, dunkelgrün, kupferfarben, blau oder silbern lackieren. |
| 29 | Waschanlage mit Wassernebel | Kurz verlangsamen und Lack sowie Schmutz abwaschen |
| 49 | Kombis auf der Mittelspur und der Raststättenzufahrt (3) | Bei Auffahrunfällen auf das Tempo des Vordermanns abbremsen, bei Streifkontakt seitlich abdrängen |
| 50 | Lkw rechts und auf der Raststättenzufahrt (4) | Wie bei 49. Die KI prüft beim Überholen auch den Platz neben den Lkw. |

## Weitere mögliche Auslöser

Diese Objekte haben bisher keinen eigenen Stoß oder Einfluss auf die Fahrleistung. Bei einigen trennt eine Bande das Fahrzeug vom Objekt.

| Nr. | Objekt oder Ereignis | Gewünschte Aktion |
|---|---|---|
| 30 | Gegenverkehr auf der Autobahn | |
| 31 | Blitzer | Kurzer roter Vollbildblitz ohne Einfluss auf das Fahrverhalten. |
| 32 | Bagger mit beweglicher Schaufel | |
| 33 | Schlammspuren der Baufahrzeuge an der Ausfahrt | |
| 34 | Rathausuhr | |
| 42 | Hühner | |
| 43 | Kuhbürsten | |
| 45 | ICE mit Oberleitung und Vorbeifahrgeräusch | |
| 46 | Wasserrad | |
| 47 | Karosserien am Fließband und Schweißfunken | |
| 48 | Wechselnde TÜV-Meldungen | |

Die sieben Sprungstellen, Fahrbahnränder, Leitplanken und Kontakte zwischen Rennwagen verwenden die allgemeine Fahrphysik. Weitere reguläre Beläge sind Beton (98 % Haftung), Kopfsteinpflaster (90 %), trockenes Holz (88 %) und Schotter (80 %). Häuser, geparkte Fahrzeuge, Bäume und Schilder gehören zur Kulisse.

Die aktuellen Werte stehen bei den [Fahrzeugreaktionen](../game/classic/germany/reaction.gd), der [Trefferlogik](../game/classic/germany/attractions.gd), den [Fahrbahndaten](../game/classic/germany/course.gd) und der [Lackierung](../game/classic/germany/spray.gd).
