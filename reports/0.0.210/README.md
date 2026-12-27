# 0.0.210 · Aufsprung am Streckenrand und Nachtverkehr

## Classic und Eigen

Beim Aufrichten nach dem Plattmodus steigt ein Wagen auf ebener Straße bis zu 1,83 m über seine Ausgangslage. Die Leitplankenprüfung berücksichtigt Höhenunterschiede bis 1,40 m. Der Aufsprung konnte dadurch den Kontakt zur Begrenzung überspringen.

Die Prüfung zieht jetzt den Aufsprung von beiden Messpunkten ab und berücksichtigt die Höhe der Fahrbahn. Wenn die normale Prüfung während des Aufsprungs keinen Treffer ermittelt, prüft das Spiel zusätzlich den tatsächlichen Fahrzeugumriss auf derselben Ebene. Das gilt für Spieler und KI. Die Sprungkurve, die Wartezeit unter anderen Autos und die normalen Rampensprünge bleiben erhalten.

## Eigen bei Nacht

Die Lampen bewegen sich mit der Karosserie. Bei großen Höhen und beim Salto orientiert sich der Lichtschein auf der Fahrbahn an der Querachse des Wagens. Im Plattmodus folgt der Abstand der Leuchten der verbreiterten Karosserie.

In Kanada folgen die gelborangen Lichtflecken dem Blinkrhythmus und der Position der 22 Hütchen. Die vier roten Warnzeichen am Bahnübergang wechseln mit der vorhandenen Texturanimation die Seite. Lok und Traktor beleuchten den Weg nach vorne. Das rote Licht am letzten Waggon und am Traktor fällt auf Schienen und Straße. Die Positionen der Lampen sind an die lokalen Modelle angepasst. Die Beleuchtung nutzt den Streckenshader und berechnet keine zusätzlichen Schlagschatten.

## Prüfungen unter Linux mit Godot 4.8

- Fahrversuch in Kanada mit dem Coop quer zur Leitplanke. Bei 16 und 20 m/s verlor das Auto in 0.0.209 in beiden Varianten den Bodenkontakt und fiel hinter der Leitplanke weiter. Mit der Korrektur registrierte das Spiel in allen vier Fällen den Kontakt. Nach 160 Physikschritten hatten alle vier Räder wieder Bodenkontakt.
- Sechs aufgezeichnete Leitplankenkontakte zusätzlich am Scheitel des Aufsprungs geprüft. Der bestehende Plattmodus-Test maß 87,02 Höheneinheiten auf Gold Rush.
- Godot-Tests `rails`, `squash`, `jumps`, `rival_jumps`, `night_traffic`, `night`, `rear_lights`, `traffic`, `hazards`, `minimap`, `competition`, `nitro` und `native`. Der Nachtverkehrstest umfasst die normale und die gespiegelte Karte, einen vollständigen Blinkzyklus und den Wechsel zum Tag.
- OpenGL-Bildprüfung von Zug, Traktor, Warnzeichen, Hütchen und fünf Fahrzeuglagen. Die Classic-Startbilder in Kanada mit und ohne Polizeilicht waren bytegleich mit 0.0.209. Kein Windows-Test.
- Originaldaten, erzeugte Spielprojekte und Vergleichsbilder bleiben lokal.
