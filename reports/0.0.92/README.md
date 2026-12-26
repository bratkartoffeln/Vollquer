# 0.0.92 · Geisterwagen über die gesamte Renndistanz

Im Einzelzeitrennen fährt der Geist alle Runden der besten Gesamtfahrt mit dem damals verwendeten Wagen. Seine Platzierung erscheint im HUD. Die Minimap bleibt sichtbar. Im Splitscreen treten weiterhin nur die beiden menschlichen Fahrer an.

## Vergleich unter Wine

Das hochgeladene Archiv enthält im Verzeichnis `Ghosts` nur die Anleitung zum Austausch. Für den Vergleich lief die Windows-Fassung in einer separaten Kopie. Weder das installierte Spiel noch sein Spielerprofil wurden überschrieben.

- Im Windows-Zeitrennen auf Moosejaw Falls wurde der Anfang der Fahrt aus dem Aufzeichnungspuffer gelesen. Eine mit diesen Messwerten erstellte Testdatei diente dem Bildvergleich beider Fassungen.
- Im [Godot-Test](../../game/tests/time_trial.gd) fuhr der Schulbus mit automatisierten Gas- und Lenkeingaben drei Runden in Kanada ohne Hindernisse. Im letzten Austauschversuch ergaben sich 142,50 Sekunden und 10.260 Messpunkte.
- Die Windows-Fassung erkannte Modell 5, Strecke 0 und 14.250 Hundertstel. An den Schritten 37, 83, 108, 144, 181 und 216 stimmten die drei Koordinaten und die drei Winkel des dargestellten Wagens mit der aus Godot stammenden GST-Datei überein. Das prüft die ersten drei Sekunden. Eine vollständige Wiedergabe bis ins Ziel unter Wine steht aus.
- Die Geister wurden in Godot mit allen elf Fahrzeugmodellen auf insgesamt sieben Strecken gerendert. Die Vergleichsbilder bleiben lokal in `build/Klassik-Godot-092-Pruefung/`.

## Format und Wiedergabe

Die [Aufzeichnung](../../game/tracks/time_trial.gd) verwendet die im Windows-Programm bei `0x42023e`, `0x422220` und `0x445ca0` gelesene Struktur. Eine Datei ist 302.412 Bytes lang. Der Kopf enthält je ein 16-Bit-Wort für Fahrzeug, Strecke und Gesamtzeit in Hundertsteln sowie vier Bytes für das Fahrerkürzel. Es folgen 21.600 Einträge zu 14 Bytes und zwei ungenutzte Bytes. Pro Sekunde kommen 72 Einträge hinzu. Der letzte Zustand füllt den Rest der Datei. Ab fünf Minuten wird die Fahrt verworfen.

Jeder Eintrag enthält X und Z relativ zur Kartenmitte, die Höhe, drei Winkel in Einheiten von 1/1024 Radiant und den Streckenfortschritt. Die Platzierung vergleicht wie bei `0x4410fe` diesen Fortschritt direkt mit der gewerteten Spielerposition einschließlich der Zeit im Abschnitt. Der Geist kann deshalb sichtbar vorausfahren und trotzdem Platz zwei belegen. Die Körperfarbe pulsiert um Tabellenzeile 49. Die Räder sind um neun Spielschritte versetzt. Der [Shader](../../game/tracks/ghost.gdshader) berücksichtigt überlappende Flächen mit den Farbtabellen der Strecke. Bei eigenen Modellen mit mehr als 256 Dreiecken bleibt es bei einer Farbumrechnung pro Pixel.

## Lokale Dateien

Für die regulären drei Runden gibt es pro Strecke eine Datei in `user://Ghosts/`. Andere Rundenzahlen verwenden Unterordner. Die Spiegelklasse spiegelt die gespeicherte Fahrt in Godot. Die [Bedienung](../../game/classic/README.md) beschreibt den Austausch und das Zurücksetzen. Alte Einzelrunden aus `serie.cfg` bleiben bis zum bestätigten Geisterwagen-Reset erhalten. Sie enthalten keine vollständige Vergleichsfahrt.

32 Godot-Testskripte und 88 Python-Tests bestanden. Fünf der Godot-Prüfungen liefen zusätzlich im editierbaren Projekt. Die 912 Archivdateien stimmen mit dem Versionsordner überein. Die lokalen GST-Dateien und Bildschirmaufnahmen bleiben außerhalb des Repositorys.
