# 0.0.79 · Reifen, Warnlichter und Verkehr in Kanada

## Zusammenstöße

Der kanadische Traktor hat 118 Dreiecke. Seine zwei großen, waagerechten Dreiecke mit Kennung 80 lagen als braune Platte zwischen den Rädern. Sie fehlen im sichtbaren Modell und dienen als Kontaktfläche. Die vier dekorativen Flächen an den Reifen bleiben erhalten. Bei der Lok beginnt der flache Schatten erst 42 Karteneinheiten hinter der Spitze. Die Vorderseite des Modells wird jetzt auch gegen die Ausdehnung des Autos geprüft. Die [Kontaktprüfung](../../game/tracks/moving.gd) gilt für Spieler und Gegner. Beide Ergänzungen folgen dem Fahrversuch und dem gewünschten Verhalten. Die genaue Auslösung der Windows-Fassung an diesen Stellen ist nicht durch Messfahrten bestätigt.

Der bisherige Höhenausgleich war beim Laden eines gepackten Modells in OpenGL trotz gesetztem Schalter zum Teil doppelt wirksam. Die [Projektion](../../game/tracks/tiles.gdshaderinc) erkennt die bereits korrigierten Modelle jetzt direkt an der Länge ihrer lokalen Hochachse. Der Bildvergleich am Traktor ergab dasselbe Bild wie eine manuell erzwungene einfache Höhenkorrektur.

## Gelände und Warnlichter

An der kanadischen Gabelung unter dem Holzzaun enden zwei Felsdreiecke an fast derselben Stelle. Ihre Spitzen unterscheiden sich in der Höhe um eine Karteneinheit. Beide enden jetzt direkt an der Unterkante der Begrenzung. An den Feldern bei Abschnitt 150 liegen mehrere kurze Kanten gegenüber einer längeren Seite. Die [Darstellung](../../game/tracks/layers.gd) schließt auch schmale Ringe aus vier oder fünf freien Kanten. Für diese Ringe liegt die Grenze bei 60 cm und vier Prozent der Länge. Die neuen Flächen ändern keine Kollisionen, Sprungstellen oder Streckenbegrenzungen.

| Kurs | Fülldreiecke vorher | Jetzt je Richtung |
| --- | ---: | ---: |
| Kanada | 46 | 79 |
| USA | 39 | 53 |
| Karibik | 47 | 60 |
| Brasilien | 67 | 77 |
| Österreich | 42 | 70 |
| Island | 31 | 57 |
| Japan | 66 | 72 |

Die beiden gemeldeten Stellen wurden auch gespiegelt gerendert. Die Anzahl zusätzlicher Dreiecke ist kein Nachweis für lückenloses Gelände auf der gesamten Karte.

Die Windows-Routine bei `0x41bd0e` setzt für Typ 154 eine Periode von 30 Schritten und verschiebt den Startwert jeweils um vier bis einschließlich 28. Ab `0x42a68b` werden während der ersten sechs Schritte drei Bilder aus der Tabelle bei `0x497e90` gewählt. Auf ein Anfangsbild folgen vier helle Schritte und ein Schlussbild. Der [Import](../../tools/local_game.py) liest die drei Lichtmasken aus LIGHT.TEX. Der [Zeichenpfad](../../game/tracks/trails.gd) verwendet den 36-Hz-Takt und die SHD-Mischung der jeweiligen Strecke. Die Leuchten folgen den versetzten Hütchen. Das betrifft 22 in Kanada, 24 in der Karibik und 53 in Japan. Die Markierungen ohne Lampe bleiben unverändert.

## Ton

Die Windows-Fassung richtet bei `0x41fd15` zwei Rollkanäle ein. Die vier Dateien für Schotter, Schlamm, Sand und Schnee sind bytegleich. Bei den Rutschgeräuschen haben Sand und Schnee identische PCM-Daten. Die [Tonliste](tondateien.csv) trennt 115 bisher zugeordnete Dateien, acht neu eingesetzte, sechs Dubletten und einen offenen Introton. Die ergänzten Auslöser und die Mischung sind eigene Entscheidungen.

- [Sechs neue Rollgeräusche](../../tools/road_audio.py) werden einmalig beim Import erzeugt. Tempo und Lautstärke folgen der Fahrt. Für Schlamm wird zusätzlich das ursprünglich stummgeschaltete Rutschgeräusch verwendet. Der Sandton ist für die Kennung 3 vorbereitet, die auf keiner der sieben importierten Strecken vorkommt.
- Das Fahrbahnraster enthält Kennung 2 in Brasilien, 4 in Österreich und Island, 9 in Österreich sowie Wasser mit 6 in Kanada, Brasilien und der Karibik. Die Zuordnung von 5 zu Gras basiert auf den grünen Randtexturen. Kennung 7 nutzt die Asphaltmischung. Die Haftung bleibt unverändert.
- Gegner erhalten getrennte Rutschkanäle. Der Einsatz folgt der Hinterachse, die Tonhöhe dem Geschwindigkeitsanteil bei `0x42cf41` und `0x42ca8a`. Die Lautstärke folgt laufend dem Abstand zum beobachteten Fahrzeug. Die fünf anderen Wagen spielen mit reduziertem Pegel. Die Zielkamera wechselt auch den Rollton und den Bezugspunkt für die Motoren.
- Streifkontakte, Wirbelsturm und Lawine verwenden Aufnahmen aus dem Archiv. In Österreich liegen zusätzliche Quellen an den Schneekanonen, Liften und am ersten Windmarker. In den USA und Japan kommt dieselbe Stadtaufnahme zum Einsatz. Die exakten historischen Auslöser dieser Geräusche sind offen.

## Prüfungen

88 Python-Tests. Godot-Prüfungen für den Projektstart, Verkehr, Fahrzeugkontakte, Streckenobjekte, Schattierung, Reifen, Motoren, Nitro, Tonquellen, Haftung, Wetter, Rennen, Klippen, Sprünge und Ebenen. Die [Verkehrsprüfung](../../game/tests/traffic.gd) umfasst die sechs bisherigen Messstellen am Zug je Richtung sowie direkte Spieler- und Gegnertreffer an Lok und Traktor. Acht Aufnahmen aus dem Godot-Mischer prüfen, ob alle sechs neuen Rollgeräusche und beide bisherigen Testkanäle Signale liefern. Ein Hörvergleich im gesamten Rennen steht aus. Die Aufnahmen, Originaldaten und die spielbare Fassung bleiben lokal.
