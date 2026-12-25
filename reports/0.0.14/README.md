# 0.0.14 · Klassik und Rennserie

## Die Originalfassung als Ausgangspunkt

Der [lokale Import](../../game/README.md#klassik-und-rennserie) schreibt drei getrennte Ordner. `Original` enthält den unveränderten Inhalt des Archivs. Der Starter `build/ignition/Bleifuss-Fun` verwendet standardmäßig `Klassik` und mit `--mod` die Arbeitskopie `Spiel`. Beide starten die mitgebrachte Windows-Engine mit einem eigenen Wine-Präfix im Projekt. Die bestehende Lutris-Installation wird dabei nicht beschrieben. Spielstände in der jeweiligen Kopie können sich beim Spielen ändern.

Alle 323 Dateien der Klassik-Kopie wurden vor dem ersten Start byteweise mit dem gelieferten Archiv verglichen. Auch die Arbeitskopie stimmte nach dem ersten Import überein. Nach den Vergleichsfahrten unterschied sich dort ausschließlich das Profil fun_win.btz. Die vollständige Originalspiellogik steckt weiterhin in Blei_win.exe. Das Archiv enthält keinen ursprünglichen Quellcode. Mehrspieler über Wine und externe CD-Tonspuren wurden nicht geprüft.

## Änderungen am Fahrverhalten

Die Reihenfolge der elf Einträge in Fahrwerte.json folgt den Modellnummern in CARS. Die Felder heißen grip, mass, turbo und curves. Die beiden Kennlinien haben je vier Paare aus Geschwindigkeit und Kraft. Die Einheiten und ihre Wirkung in Godot sind [Annahmen aus Messungen](../0.0.13/README.md). Die CSV-Dateien enthalten je Objekt und Bild die drei Orts- und drei Drehwerte aus POS. Anzahl und Reihenfolge müssen erhalten bleiben. Beim Übernehmen werden die numerischen Felder ausgehend von der Originalablage ersetzt und der Godot-Import erneuert.

Beim Vergleich in Moosejaw Falls fiel die Tachoanzeige des Schulbusses beim Kontakt in der ersten Kurve von etwa 172 auf 71. Frontal am Fels konnte der Wagen fast zum Stillstand kommen. Beide Versuche blieben ohne Explosion. Der pauschale Auslöser bei 17 m/s Normalgeschwindigkeit entfällt daher in Vollquer. Der Rutsch- und Drehassistent bleibt aktiv.

## Bearbeitbare Godot-Fassung

Die Regeln orientieren sich am [Handbuch, Abschnitte Race Options und Configuration Options](https://cdn.akamai.steamstatic.com/steam/apps/577990/manuals/ignition_manual_en.pdf?t=1668618699#page=8) und an den lokalen Testfahrten. Die vier Einzelspielermodi haben einen eigenen Ablauf in `game/tracks/competition.gd`. Die Meisterschaft vergibt in dieser Fassung 10, 6, 4, 3, 2 und 1 Punkt. Der Gleichstand an der Spitze reicht zur Freischaltung. Die Wagen und Strecken sind von Anfang an verfügbar. Punkte, KI-Lenkung, Abkürzungen, Kontakte und die Zeitsteuerung von Effekten sind Annäherungen. Splitscreen, Netzwerk und das komplette Originalmenü sind in Godot nicht nachgebaut.

- VQT3 enthält die aus den Toren ermittelte Hauptroute und Effektpositionen. Die Reihenfolge berücksichtigt nachträglich eingesetzte Abschnitte. KI-Fahrer folgen der Route mit seitlichem Versatz. Ihre Einstellungen kommen aus TEST.AIS. Die Rundentests versetzen den Spieler entlang der Linie und prüfen die Wertung. Sie belegen keine fehlerfreie manuelle Befahrbarkeit jeder Abzweigung.
- In Österreich folgen 19 Schneeteile den Bewegungsbahnen der Lawine. Ein getroffener Wagen fährt bis zum Verlust der Fahrbahn mit, explodiert und kehrt zurück. Die Saltoanimation nach einem Blitz dauert 0,84 Sekunden. Das Zeitmaß wurde für Vollquer gewählt.
- Die Zuordnung von Einzelmarken zu Gischt und Dampf ist aus ihrer Lage abgeleitet. Es gibt drei Quellen in Kanada, 22 in Brasilien und 14 in Island. Einzelne Markierungsdreiecke bleiben unsichtbar. Flächen mit dem Wert 78 und den Flags 19 erhalten eine animierte Wasserfärbung. Diese Interpretation ist nicht für jede Stelle bestätigt.
- Der lokale Import liest H_pan1, H_pan2, H_signs, drei LFT-Schriften, BOOM, EXSMOKE und SMOKE. Die ursprünglichen Indizes bekommen abgestufte Deckkraft für Feuer, Rauch und Nebel. Die Minimap bleibt im Bild. Die Effekte für Turbo und Explosion verwenden die beiden WAV-Dateien aus GENERAL. Die Schubstärke verwendet die importierte Fahrertabelle, Dauer und Aufladung folgen Vollquer.

## Prüfungen

30 Python-Tests. Godot 4.8-stable mit Jolt und 120 Hz. Geprüft wurden competition, hazards, tracks, fleet, handling, mishaps und demo. Die zusätzliche Sichtprüfung der Renn- und Hindernistests erfolgte mit OpenGL. Der Lawinentest maß 11,69 m bis zur Explosion. Der Blitztest prüft die Überkopfposition und anschließenden Radkontakt. Alle sieben gespiegelten Starts hatten Bodenkontakt. Die Tests für Geisterwagen, Cup und Verfolgung schreiben ein getrenntes Testprofil. Das private Paket bleibt zusammen mit den Spieldaten außerhalb von Git.
