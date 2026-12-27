# 0.0.153 · Gewitter, Schatten und Kamerastoß

## Moosejaw Falls

In der lokalen Windows-Fassung fuhr der Schulbus mit Tastatureingaben durch die Regenpassage. Die Aufzeichnung erfasste Blitze unter anderem in den Abschnitten 60, 62 und 64, nach dem Wasserfall in 92 bis 94 und nach dem Sprung über die querende Straße in 106. Die Kamera in Abschnitt 106 zeigte die Aufhellung und den Einschlag auf der Straße. Die Prüfung bei `0x434520` und `0x43458f` legt den Bereich 46 bis 119 einschließlich fest. Die Zufallsauswahl bei `0x43507c` kann bis zu drei Abschnitte vorausgreifen. Die [Wetterlogik](../../game/tracks/weather.gd) behält diese Grenzen bei.

Die Windows-Aufnahmen zeigen kurz dunkle Flecken. Bei `0x4303c3` entstehen vier dunkle Wolken mit je 50 Schritten Lebensdauer. Eine getrennte Textur für einen Brandfleck ließ sich dort nicht belegen. Der [Geländeshader](../../game/tracks/terrain.gdshader) projiziert daher eine zusätzliche Abdunklung mit den acht vorhandenen Rauchbildern auf die Fahrbahn. Sie verschwindet nach 50/36 Sekunden. Die Stärke und Größe sind angenähert. Der für die Kollision verwendete Blitzpunkt bleibt auf der Höhe aus der PLC-Datei.

## Fahrzeuge und Kamera

Die Startaufnahme zeigt rechteckige Schatten unterschiedlicher Größe. Die Godot-Fassung verwendet die Abmessungen von Karosserie und Rädern einschließlich des versetzten Modellursprungs. Bis zu sechs sichtbare Wagen werfen einen Schatten, auch beim Wechsel der Zielkamera. Die Schattierung folgt den Bodendreiecken und vergleicht die Höhe mit dem Fahrbahnraster. Die Deckkraft ist eine Annäherung.

Die Windows-Routine bei `0x42f42d` schreibt für das betroffene Fahrzeug einen Höhenversatz ins Kamerafeld `+0x38`. Die Ansichten bei `0x436db6` und `0x436dfc` addieren ihn zur Kamerahöhe. In den ersten 20 Schritten wird jeweils eine Zufallszahl aus dem Bereich von null bis unter eins mit 25 und der Zahl der verbleibenden Schritte multipliziert. Die [Rückkehr](../../game/tracks/return_path.gd) verwendet dafür eine eigene, vom Unfallort abhängige Zufallsfolge. Nach 20/36 Sekunden endet die Erschütterung. Mit `--ohne-kamerawackeln` lässt sie sich abschalten. Der schon vorhandene Schalter `--ohne-blitzlicht` wirkt unabhängig davon.

## Gegner

Der [Import](../../tools/local_game.py) erhält zusätzlich die TRI-Kennungen 79 und 90 in Brasilien sowie 97 in Japan. Die Windows-Routinen bei `0x415215` und `0x413ad9` verwenden den ersten Kennwert für die Kurvenplanung. Die gemessenen Sonderwerte ergeben dort annähernd null. Die Radhaftung bleibt davon unabhängig. Die Hinterachsbewegung nach einem Stoß und der Bewegungsanteil bis zur nächsten Kontaktprüfung gehen in die Antriebsrechnung ein.

Im Vergleich mit den aufgezeichneten Starts auf allen sieben Strecken sank der mittlere Positionsabstand der 35 Gegner nach 2 Sekunden von 0,137 auf 0,080 m und nach 2,89 Sekunden von 1,685 auf 0,890 m. In Japan und Österreich lagen die Abweichungen nach zwei Sekunden etwas höher als zuvor. Die Startmessung erlaubt keine Aussage über ganze Rennen.

## Prüfung

- Die [Kameratests](../../game/tests/camera.gd) prüfen die sechs Startplätze, ausgeblendete Wagen, Vorwärts- und Rückansicht, Wasser und das Ende der Erschütterung. Die [Wettertests](../../game/tests/precipitation.gd) prüfen beide Streckenvarianten, die Grenzen der Blitzfreigabe und das Entfernen der Spuren.
- Der Bildvergleich bei 1280 × 720 ergab im Startbild 3.944 durch Fahrzeugschatten veränderte Pixel. Mit und ohne projizierte Spur unterschieden sich beim 15. Schritt 1.347 Bildpunkte, beim 50. keiner mehr.
- Zwei lokale Netzwerkprozesse meldeten denselben Zieleinlauf nach dem Blitzversuch. Die Tests zu Kontakt, Antrieb, Gegnersteuerung, Rückkehr und Zielkamera sowie 89 Python-Tests bestanden. Das lokale Archiv enthält 927 geprüfte Einträge. Die sieben Minikarten stimmen mit den importierten Bilddaten überein.
- Das gelegentliche Ruckeln während der Fahrt ist ungeklärt. Während der ersten Testfahrt liefen zeitweise weitere Prüfprozesse. Der Kamerastoß ist auf die eigene Explosion beschränkt.

Originaldaten, Bildschirmaufnahmen und spielbare Projekte bleiben lokal.
