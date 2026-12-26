# 0.0.77 · Wetter, lose Gegenstände und Geländenähte

Die Tabelle fasst die sieben Kurse in der Reihenfolge des Spiels zusammen. Die Wasserflächen zählen Fahrbahndreiecke mit den Kennungen 6, 16 oder 26. Die letzte Spalte zählt die zusätzlichen sichtbaren Dreiecke pro Karte. Die Spiegelrichtung verwendet jeweils dieselbe Anzahl.

| Kurs | Niederschlag und örtliche Effekte | Wasserflächen | Lose Gegenstände | Geschlossene Nähte |
| --- | --- | ---: | ---: | ---: |
| Kanada | Regen und Gewitter in den Abschnitten 46–119, vier Rauch- und drei Nebelquellen | 32 | 22 | 46 |
| USA | Zwei Rauchquellen, Wirbelsturm, Umgebungsgeräusch in den Abschnitten 1–29 | 0 | 17 | 39 |
| Karibik | Wasseranimation und Gischt, kein belegter Niederschlag | 8 | 24 | 47 |
| Brasilien | Drei Rauchquellen und 22 Nebel- oder Dampfquellen | 6 | 0 | 67 |
| Österreich | Schnee in den Abschnitten 29–99, drei Schneekanonen und 14 bewegliche Lawinenquellen | 0 | 23 | 42 |
| Island | Zehn Rauchquellen, vier Dampfquellen und fünf Lavastellen | 0 | 9 | 31 |
| Japan | Eine örtliche Quelle für `08_fog.wav`. Kein nachgewiesener flächiger Nebel | 0 | 53 | 66 |

## Wetter und Geräusche

Die Schneeflocken waren in der isolierten Windows-Fassung von Yodel Peaks zu sehen. Die Abschnittsgrenzen stammen aus `0x4344ff`, `0x4345e1` und `0x4346cd`. Das Spiel prüft in Kanada die positive Abschnittsnummer, in Österreich und den USA den Betrag. Ein Abschnittswechsel erfolgt, wenn beide hinteren Messpunkte übereinstimmen. [Niederschlag](../../game/tracks/precipitation.gd) folgt auch der Zielkamera. Die neue Darstellung nutzt bis zu 50 Positionen, versetzt die Regentropfen pro Schritt um fünf Einheiten seitlich und 25 nach unten. Schnee fällt um fünf Einheiten und pendelt seitlich. Die Zufallsfolge, die Größe der Flocken, die Strichdarstellung, der zeitliche Verlauf und die Pegel sind angenähert. Die 17 Platzierungen vom Typ 354 in Japan bleiben ungeklärt.

Beim Durchfahren von Wasser prüft die Windows-Fassung ab `0x43336f` die Geschwindigkeit und die vier Kontakte. Über 5 km/h entstehen pro nasser Ecke zwei Tropfen. Die [Reifeneffekte](../../game/tracks/trails.gd) verwenden dafür 36 Schritte je Sekunde, den horizontalen Faktor 983/1024 und den vertikalen Abzug 153/1024. Die Flugbahn startet am Rad. Form und Farbe der Tropfen sind angenähert. Der Wasserunfall behält seine eigene Animation.

In der [aktualisierten Tonliste](tondateien.csv) sind 115 von 130 Dateien einem Abspielweg zugeordnet. Zwölf sind offen, zwei haben Pegel null und eine zweite Sirenendatei ist identisch. Hinzu kommen `00_rain.wav`, `02_syrsa.wav` und der Treffer an losen Gegenständen aus `01_ME_JO.XI`. Die zweite Verwendung dieses Instruments bei `0x4322ae` bleibt offen. Der Test prüft Auswahl, Wiedergabe und Pause. Ein Hörvergleich aller Töne steht aus.

## Hütchen und andere lose Gegenstände

Die Windows-Fassung setzt bei `0x41bc52` für die Typen 150 und 154 die Masse 0,3 und das Trägheitsmoment 100. In den USA stehen elf Objekte vom Typ 152 mit 25 und 8.000 sowie sechs vom Typ 153 mit 2 und 1.500. Die Stoßrechnung für den Wagen verwendet 10 und 4.000. Die [Übertragung](../../game/tracks/moving.gd) wertet die Schnittpunkte der Karosserie mit dem Quadrat um die Platzierung aus. Sie gilt für Spieler und Gegner. Bei starkem Kontakt spielt der Trefferklang mit 22.000 Hz.

Ab `0x42a01e` folgen Luftwiderstand 0,99, Schwerkraft 0,4 und Drehdämpfung 0,98. Die Gegenstände prallen an der Fläche aus dem Höhenraster ab. Horizontal bleiben 90 Prozent und vertikal 60 Prozent der reflektierten Bewegung erhalten. Bei geringer Geschwindigkeit bleibt das Objekt liegen. Es gibt keine Rückkehr nach einer festen Wartezeit. Die Kombination mit der Fahrzeugbewegung in Godot, die Drehachse und die Behandlung außerhalb der Kartengrenzen sind Näherungen. Eine deckungsgleiche Flugbahn wurde im Original noch nicht gemessen.

## Gelände und Modelle

Die [Darstellung](../../game/tracks/layers.gd) sucht auf allen sieben Karten drei freie Kanten, die einen schmalen Spalt einschließen. Sie übernimmt die Texturkoordinaten der längsten Seite. Die Ergänzung ist höchstens 90 cm breit und höchstens zwölf Prozent der Kantenlänge. 338 Füllflächen schließen solche Nähte. Breite Öffnungen, Wasseranimationen, Schilder und maskierte Flächen bleiben ausgenommen. Das Verfahren erkennt keine beliebig geformten Löcher und erzeugt keine zusätzlichen Kollisionswände.

An einer gespiegelten Karibik-Klippe konnte ein Hütchentreffer den Wagen so versetzen, dass eine vordere Ecke eine untere Straße und die andere Fels erkannte. Wenn beide hinteren Messpunkte noch auf dem oberen Weg liegen, zählt der Fels dort nicht als Leitplanke. Der Kontakt beim Absturz bleibt aktiv. Die Reihenfolge der beiden vorderen Messpunkte entscheidet damit nicht mehr über die Ausfahrt.

Alle beweglichen Modelle erhalten die Höhenkorrektur vor der Drehung. Unbewegtes Gelände behält die bisherige Projektion. Die Prüfung kontrolliert die Maßstäbe und die 25 runden Fels- und Schneemodelle. Sie ist keine Sichtabnahme aller Einzelobjekte.

## Prüfungen

- [Wetter](../../game/tests/precipitation.gd) prüft 14 Streckenvarianten und die Abschnittsgrenzen. Bei sechs Fahrten durch Wasser entstanden nach 36 Physikschritten je Richtung 80 Tropfen in Kanada, 48 in der Karibik und 72 in Brasilien. Bildvergleiche mit und ohne Niederschlag prüfen Regen und Schnee.
- [Hindernisse](../../game/tests/hazards.gd) prüft die vier Typen, den Abflug und die ausbleibende Rückkehr. In Japan legte das Hütchen bei einem Anlauf mit 22 m/s in rund einer halben Sekunde mehr als zehn Meter zurück.
- [Klippen](../../game/tests/cliffs.gd) prüft zehn Abstürze mit Rückkehr und vier Landungen auf unteren Fahrbahnen. [Ebenen](../../game/tests/decks.gd), [Sprünge](../../game/tests/jumps.gd) und [Schattierung](../../game/tests/layers.gd) prüfen zusätzlich Felskontakt, die Karibikschanze und die Zahl der Nähte.
- Die Originaldateien, Testbilder und die spielbare Fassung bleiben lokal.
