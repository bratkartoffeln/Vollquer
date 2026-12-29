# Bratwurst Blitz und Debug-Ideallinie · 0.0.289

## Reaktionen auf Hindernisse

Die [Nummern der Hindernisse](../../docs/Bratwurst-Blitz-Hindernisse.md) gelten für die Spielerautos und die Computergegner. Die Zuordnung ist in `classic/germany/reaction.gd` hinterlegt.

| Nummern | Wirkung |
|---|---|
| 05, 10, 13, 19, 24 | Der Wagen wird in etwa 0,52 s über den näheren Rand geschoben. Erst wenn das Fahrbahnraster keine befahrbare Fläche mehr unter ihm meldet, folgen Feuerball und Rücksetzung. |
| 21 | Die fallende Wurst drückt die Karosserie beim Dachtreffer platt. Das Fahrzeug erholt sich über die bestehende Classic-Animation. Die Hüpfer der Wurst am Boden bleiben harmlos. |
| 06, 09, 17, 22, 27 | Der Wagen dreht sich innerhalb von 0,62 s um 180° und bleibt mit umgekehrter Fahrtrichtung stehen. Für denselben Auslöser gilt eine zehnsekündige Sperre, damit der Fahrer wieder anfahren kann. |
| 01, 02, 03, 04, 07, 08, 11, 12, 16, 26, 29 | Einmalig 22 % weniger horizontales Tempo beim Treffer. Der Wagen kann direkt wieder beschleunigen. Bei 16 gilt das für Schlamm, feuchte Weide und nasses Holz. Die Waschanlage reinigt weiterhin. |

Am Fallgitter geht der Schub zuerst neun Meter in Richtung Zugbrücke. So landet das Auto neben der Straße vor dem Turm. Die übrigen Hindernisse behalten ihre Wirkung. Bei ausgeschalteten Hindernissen entfallen die neuen Treffer. Im LAN bestimmt der Host die Reaktion. Beide Ansichten nutzen die übertragenen Fahrzeugpositionen, Drehwinkel und Zustände der Classic-Effekte.

## Straßen und Bahn

Die Autobahn reicht auf der Startseite mit beiden Fahrbahnen bis zum Kartenrand. Die letzte Kurve führt über die markierte Auffahrt auf die Startgerade. Auf der anderen Seite endet die Rennfahrbahn an der Baustelle. Der Abschnitt vom Start bis zur Ausfahrt wächst von rund 420 auf 492 m. Die Länge der Runde bleibt mit 4.656,75 m gleich. 30 Fahrzeuge benutzen beide Spuren des Gegenverkehrs und wechseln erst jenseits der Karte vom einen Ende zum anderen.

Die Baustelle beginnt im letzten Drittel. Das Schild mit dem Baujahr 1994 steht rechts auf eigenen Stützen. Die Gestaltung orientiert sich an der [Bautafel der DEGES](https://www.deges.de/wp-content/uploads/2021/03/2021_03_31_Buergerinfo_-Endfassung_final.pdf#page=64). Die vier Gesichter folgen dem [sächsischen Baustellenkonzept](https://www.medienservice.sachsen.de/medien/news/168917). Die Entfernungen sind auf 150, 100 und 50 m bis zum grünen Abschluss verkürzt. Die Schlammspuren der Baumaschinen sind optisch. Die [Aktionsliste](../../docs/Bratwurst-Blitz-Hindernisse.md) trennt solche Details von Hindernissen mit eigener Fahrzeugreaktion.

Nach dem Talsprung begleiten die Gleise die Straße etwa 120 m. Lok und vier Waggons folgen einzeln der Trasse. Drei Brücken führen über das Wasser. Die Trasse verläuft weiter zum Lokschuppen. Der Zug gehört zur Kulisse.

Beim Aufbau der Szene prüft der Generator die Baumkronen gegen die Dreiecke von Straßen, Bauwerken und abgestellten Fahrzeugen. Lieferbucht, Stellplätze im Ort und im Werk, Container und Hallen wurden versetzt oder angepasst. Der Heuwender steht 1,1 m weiter am Rand. Seine Zinken erreichen die Straße weiterhin.

## Ideallinie in der Debugversion

Unter „Spieloptionen → DEBUG“ erscheint zusätzlich zu den Kollisionsflächen eine Linie mit weißen Richtungspfeilen. Grün markiert freie Fahrt, Gelb Kurven, Rot die Abschnitte mit sinkender Zielgeschwindigkeit. Die Linie ist eine Empfehlung für die freie Strecke. Sie bleibt auch im Stand sichtbar. Verkehr, bewegliche Hindernisse, Turbo und aktuelle Fahrzeuggeschwindigkeit gehen nicht in die Empfehlung ein.

Die Berechnung verwendet die Fahrpunkte und Abzweige der jeweiligen Karte. Sie glättet den Weg innerhalb der verfügbaren Breite, berücksichtigt den Radstand und hält Absprung sowie Landung frei. Aus Kurvenradius, Haftung, Fahrzeugklasse und Höchstgeschwindigkeit ergibt sich ein Geschwindigkeitsprofil. Von der Kurve aus berechnet die Anzeige rückwärts den Bremsweg. Die Zugbrücke bewegt die Linie mit dem Deck. Ein Wechsel des Wagens, des Fahrprofils oder des Abzweigs aktualisiert das Liniennetz. Der Schalter verändert weder Steuerung noch Gegnerverhalten.

## Prüfungen

Godot 4.8 mit lokal erzeugten Classic-Spieldaten. Die folgenden Tests liefen über `--headless --fixed-fps 120 --script tests/<Name>.gd`.

| Test | Ergebnis |
|---|---|
| `debug_line` | Acht Kurse, jeweils normal und gespiegelt, Wagenwechsel, Klasse, Abzweige und Rückkehr. Auf Bratwurst Blitz alle elf Wagen, sieben Sprunglücken, Zugbrückenneigung und Kamerafokus auf einem Gegner. |
| `germany_motorway` | 2.828 Straßenproben und alle 30 Fahrzeuge über einen Umlauf einschließlich Kartenrändern und Ausrichtung. |
| `germany_railway` | Verlauf der Gleise, Kupplungsabstände und Bewegung in beiden Ansichten. 808 Messungen über dem Wasser mit mindestens 4,90 m Abstand in ungestauchten Landschaftskoordinaten. |
| `germany_clearance` | 16.640 Straßenproben, 9.563 Pflanzen, davon 8.003 Bäume, 50 abgestellte Fahrzeuge und das Lichtraumprofil der Eisenbahn. Keine Überschneidungen in den geprüften Bereichen. |
| `germany_junctions` | 50.080 Bodenproben, 18.530 Seitenanfahrten und 120 Frontalanfahrten ohne Fehler. |
| `germany_attractions` | Bewegungen, Kontakte, Lackierkabine und Waschanlage ohne Fehler. |
| `germany_reactions` | 176 Proben zur Zuordnung der Hindernisse, Durchfahrt, Abklingzeit und deaktivierten Hindernissen für Spieler und Gegner in beiden Streckenvarianten. |
| `germany_effects` | Herausgeschobene Autos an fünf Orten von je drei Startpositionen, Explosion erst außerhalb, Rückkehr, halbe Drehung, Tempoverlust, Abflachen und Freigabe. Zusätzlich dieselben vier Reaktionen für die KI. |
| `germany_driving --field --full` | 176 Sprünge, alle fünf Abkürzungen und 32 KI-Zieleinläufe mit aktiven Hindernissen, darunter zehn über je drei Runden. |
| `germany_rivals --compare` | Fünf Profis mit 148,0 km/h und elf Überholungen auf der normalen Strecke. Die Bedingungen und die Überholwertung stehen im [KI-Vergleich](../0.0.288/README.md). |
| `germany_modes`, `options` | Classic und Eigen, normale und gespiegelte Variante, Einzelspielermodi und geteilte Ansicht mit verkürztem Start und Zieleinlauf, Optionen. |

Der lokale Netzwerktest mit zwei Instanzen (`network.gd --germany --lap`) meldete bei beiden dieselbe Zielreihenfolge und dieselben Spielerzeiten von 108,04 und 159,08 Sekunden. Die Prüfung umfasst keine Verbindung über zwei getrennte Rechner.

Die Godot-Spielkamera wurde an Auffahrt, Baustelle, Bahn, Abkürzungen und Burg kontrolliert. Für weitere Aufnahmen unterstützt `germany_views.gd` neben `eigen`, `spiegel` und `banden` auch `wagen=0` bis `wagen=10` und `abzweige`. Die Stationsnummern beziehen sich auf das ursprüngliche Streckenprofil vor der Verkleinerung. Einzelbilder der Treffer zeigten den verdeckten Feuerball am Burgtor. Die Wiederholung nach der Änderung der Schubrichtung zeigt den Feuerball neben der Straße.

Zwei getrennte Messfahrten mit sechs Autos bei 1280 × 720 im Eigenmodus auf einer GTX 1050 Ti ergaben auf den ersten 14 Sekunden 114,6 Bilder/s ohne und 127,7 Bilder/s mit Debuganzeige. Diese Einzelmessungen vor der Umstellung der Trefferreaktionen erlauben keine Aussage über einen Geschwindigkeitsvorteil. Die langsamsten Einzelbilder dauerten 67 bzw. 83 ms.

Die 93 Python-Tests bestanden. Der lokale F5-Start verwendet den aktualisierten Import. Auch die Prüfungen `squash.gd` und `traffic.gd` meldeten keine fehlgeschlagenen Testfälle. Beim Beenden von `traffic.gd` und eines separaten Aufnahmeprogramms meldete Godot noch belegte Ressourcen. Der ältere Test `hazards.gd` erwartet bei den sieben importierten Classic-Strecken 73 Bewegungsbahnen. Mit den vorhandenen Daten zählt er in 0.0.288 und 0.0.289 jeweils 57. Alle 148 erwarteten Objekte sind vorhanden.
