# Ladezeiten und Computergegner · 0.0.290

## Vom Menü bis zum ersten Rennbild

Godot 4.8, OpenGL Compatibility, GeForce GTX 1050 Ti, NVIDIA 580.196.11, 1280 × 720, Eigen, ohne VSync. Gemessen vom Bestätigen der Strecke bis zum ersten `frame_post_draw` mit sechs Fahrzeugen. Programmstart und Menüaufbau liegen davor. Die Einzelstarts folgen sofort nach zwei Menübildern, ohne Zeit zum Vorladen. Die Messwerte stammen aus einzelnen lokalen Durchgängen und schwanken mit der Systemlast.

| Strecke in Testreihenfolge | 0.0.289 mit Grafikcache | 0.0.290 mit Grafikcache | 0.0.290 erster Durchlauf mit leerem Grafikcache |
|---|---:|---:|---:|
| Bratwurst Blitz | 1,87 s | 1,41 s | 7,81 s |
| Kanada | 2,64 s | 1,18 s | 10,17 s |
| USA | 2,20 s | 1,01 s | 11,75 s |
| Karibik | 3,13 s | 1,30 s | 12,43 s |
| Brasilien | 2,62 s | 1,17 s | 13,62 s |
| Österreich | 3,54 s | 1,71 s | 12,83 s |
| Island | 1,74 s | 1,04 s | 13,55 s |
| Japan | 2,22 s | 1,44 s | 12,27 s |
| Bratwurst Blitz erneut | 0,53 s | 0,65 s | 0,68 s |

Beim Kaltstart mit 0.0.289 stand das Startfeld auf Bratwurst Blitz nach 1,57 s bereit. Das erste Bild kam nach **25,95 s**. Die Hauptursache war die Übersetzung des großen gemeinsamen Gelände-Shaders durch den Grafiktreiber. Der neue Shader enthält die gemeinsamen Funktionen für Fahrzeuge, Licht und Wetter sowie die Effekte der gewählten Strecke. Im Spiel bleibt nur das zuletzt gewählte Programm für beide Kameras und Neustarts erhalten. Die allgemeine Fassung bleibt für bearbeitbare Materialien im Editor und den künstlichen Beleuchtungstest verfügbar.

Der Treiber muss jede neue Fassung einmal übersetzen. Der erste Besuch **jeder** Strecke mit leerem Cache kann daher länger dauern als ein Wechsel nach dem ersten Rennen mit der alten gemeinsamen Fassung. Das zeigt sich etwa bei Kanada nach Deutschland mit 3,65 s im alten und 10,17 s im neuen Kaltlauf. Auch ein erneuter Wechsel zurück nach Deutschland ohne Wartezeit im Menü kostete in der Messreihe rund 0,12 s mehr. Die Übersetzung läuft beim ersten Zeichnen. Sie wird während der Zieleinfahrt nicht erzwungen.

Die sieben älteren Strecken benötigten mit vorhandenem Grafikcache zusammen 8,85 statt 18,08 s. Der Import berechnet Fahrbahn, Kontaktflächen, Reifenraster, Banden und Hafen für beide Richtungen vor. Die Geometrie kann von beiden Kameras genutzt werden. Die Materialien, Zeiten und beweglichen Objekte gehören zur jeweiligen Ansicht. Änderungen an Strecke, Mesh oder Kollision lassen das Spiel auf die bisherige Berechnung zurückfallen. Die 14 komprimierten Kurvendateien kosten zusammen rund 60 MiB auf dem Datenträger, die beiden HD-Instrumententafeln weitere 7,2 MiB. Ältere Importe können die Instrumente weiterhin zur Laufzeit erzeugen.

## Vorladen in der Meisterschaft

Die Streckenauswahl wartet 350 ms auf einer Markierung. Bei einer Meisterschaft ist der erste Kurs schon in der Fahrzeugwahl bekannt. Nach der Zielankunft unter den ersten drei lädt das Spiel während der restlichen Zieleinläufe und Ergebnisse den nächsten Kurs. Im Duell warten beide Ansichten auf die beiden Zielankünfte und teilen sich einen Auftrag. Bei einer Wiederholung, nach dem Finale und im Netzwerk entfällt das Vorladen.

Der Hintergrund lädt höchstens einen Kurs und jeweils eine Ressource oder eine Gruppe externer Verweise. Bratwurst Blitz verteilt 594 Meshdateien auf 51 Gruppen. Über 18 ms Bildzeit verzögert das Spiel weitere Aufträge um mindestens 200 ms. Bereits laufende Aufträge dürfen fertig werden. Meldet das Betriebssystem weniger als 512 MiB freien Arbeitsspeicher, verwirft die Warteschlange die Vorarbeit. Die Grenze bezieht sich auf den Arbeitsspeicher, eine Abfrage des freien Grafikspeichers steht hier nicht zur Verfügung.

Vergleich mit identischem Profil, warmem Grafikcache und allen sieben Wechseln der Profiklasse. Das Spiel markiert das eigene Fahrzeug als Ersten und lässt die Gegner weiterfahren. Die beiden Zeitspalten messen ab Bestätigung der Gesamtwertung. Die Bildzeiten stammen aus der Wartezeit davor. Der Speicherzuwachs ist die Differenz zwischen Anfang und Ende der Wartezeit nach Godots Zählern und enthält die laufende Szene. Er ist kein Spitzenwert des gesamten Prozesses.

| Nächster Kurs | Ohne Vorladen | Mit Vorladen | P95 beim Vorladen | Maximum | Statischer Speicher zusätzlich | Grafikspeicher zusätzlich |
|---|---:|---:|---:|---:|---:|---:|
| Brasilien | 1.275 ms | 1.129 ms | 6,86 ms | 10,41 ms | 12,5 MiB | 23,3 MiB |
| Island | 1.007 ms | 937 ms | 6,68 ms | 9,54 ms | 6,9 MiB | 14,7 MiB |
| USA | 1.010 ms | 870 ms | 7,02 ms | 9,49 ms | 10,7 MiB | 12,4 MiB |
| Kanada | 1.172 ms | 1.055 ms | 11,09 ms | 16,16 ms | 11,3 MiB | 12,5 MiB |
| Karibik | 1.322 ms | 1.167 ms | 6,24 ms | 10,02 ms | 11,5 MiB | 14,5 MiB |
| Japan | 1.459 ms | 1.342 ms | 6,65 ms | 8,76 ms | 8,3 MiB | 11,3 MiB |
| Bratwurst Blitz | 669 ms | 275 ms | 6,59 ms | 7,57 ms | 7,3 MiB | 94,3 MiB |

Die sieben Übergänge dauerten zusammen 6,78 statt 7,91 s. Nach dem Wechsel meldete Godot 265,7 bis 272,2 MiB statischen Speicher. Die Prüfung kontrolliert zusätzlich, dass die Warteschlange geleert und die vorgeladene Szenenvorlage freigegeben wird.

In drei weiteren Durchläufen dauerte der Wechsel nach Deutschland 273 bis 277 ms. Das längste Bild dort lag zwischen 8,43 und 11,13 ms. Vor der Aufteilung der Geometrie trat ein Bild mit 58,89 ms auf. Beim Wechsel von Brasilien nach Island gab es in einem der drei Durchläufe einen Ausreißer auf 62,78 ms. Im direkten Vergleich lag das Maximum dort bei 13,21 ms ohne und 9,54 ms mit Vorladen. Die Ursache des einzelnen Ausreißers ließ sich nicht sicher zuordnen. Eine feste Untergrenze der Bildrate ist daraus nicht ableitbar.

Im achtsekündigen Fahrtest auf Bratwurst Blitz lagen die Mittelwerte bei 144 bis 149 FPS am Tag und 165 FPS bei Nacht. P99 betrug jeweils höchstens 15,01 ms. Am Tag gab es im ersten Lauf zwei Bilder über 33,3 ms, im zweiten und bei Nacht keines. Während der Fahrt läuft kein Vorladeauftrag für einen weiteren Kurs.

## Fahrverhalten und Beleuchtung

Die [Fahrzeiten aller elf Fahrzeuge](Fahrzeiten.md) dokumentieren vier Klassen und beide Fahrtrichtungen. Alle 88 Hauptläufe wurden schneller. Die durchschnittliche Rundenzeit sank von 124,18 auf 114,74 s, die Zeit mit Bremsbefehl von 18,44 auf 13,81 s. Alle 176 Einzelwagenläufe einschließlich der Versuche mit Abkürzungswunsch endeten ohne Rücksetzung. Die KI zielt mindestens zwei Tore voraus und korrigiert bei hohem Tempo weniger stark. In der Nähe der Kurvengeschwindigkeit nimmt sie zunächst Gas zurück. Diese Änderungen gelten nur in Deutschland.

Bisher berücksichtigte die Überholentscheidung den Geschwindigkeitsunterschied und seitliche Lücken nur unzureichend. Ein schnellerer Fahrer prüft jetzt auch die herannahenden Fahrzeuge auf seiner Zielspur und schert früher aus. In 45 kontrollierten Situationen gelang das Überholen ohne Berührung. In fünf Vergleichsrennen bei gleichen neuen Lenk- und Geschwindigkeitsprofilen stiegen die Überholungen von 17 auf 25, die kontaktfreien von 3 auf 8. Das Amateurrennen enthielt kein gewertetes Überholmanöver. In der Spiegelklasse gab es eine Rücksetzung. Die Feldtests liefen ohne bewegliche Hindernisse und ohne Eingriffe des Spielers.

Das Bremslicht wartete bisher auf blockierende Räder. Normale Kurvenbremsungen reichen nur bis zum Pedalwert 50. Jetzt reagieren die Rückleuchten bereits auf Teilbremsungen und erlöschen beim Lösen. In einem 20-Sekunden-Test zeigten alle fünf Gegner Bremslicht, zusammen 32 Einschaltvorgänge. Auf LAN-Gästen bleibt die Auswertung der Geschwindigkeitsänderung nötig, da das Protokoll keine Pedalwerte überträgt.

Die [Bierlache im Festzelt](../../docs/Bratwurst-Blitz-Hindernisse.md) ist goldgelb mit hellem Schaumrand und Tropfen. Sie senkt das Tempo einmal pro Durchfahrt um 22 Prozent. Auf dem nassen Belag bleibt die halbe Haftung. Die Drehung entfällt.

## Prüfungen

Der Neuimport, 93 Python-Tests und die Godot-Prüfungen für den nativen Start, Spielmodi, Kurven und Kollisionen, Beleuchtung, HD-Paket, KI, Ideallinie und Hindernisse bestanden. Die F5-Fassung erreichte mit vorhandenem Grafikcache das erste Deutschlandbild nach 1,43 s und beim Wechsel aus Kanada nach 0,65 s. Die Sichtprüfung umfasste auch das Zelt bei Tag und gespiegelt bei Nacht.

Beim Beenden des separaten Meisterschaftstests meldete Godot in 0.0.289 und 0.0.290 jeweils 43 verbliebene Objekte. Auch der künstliche Lichttest mit Grafikausgabe und drei ältere KI-Tests meldeten beim Beenden Ressourcen. Die eigentlichen Prüfungen bestanden. Weder die vollständigen Ladefolgen im Rennmenü noch die neuen Meisterschaftswechsel erzeugten diese Meldungen.

## Messungen wiederholen

Im konvertierten Klassik-Projekt mit Grafikausgabe ausführen. Für einen Kaltlauf separate, leere Testverzeichnisse für Spielprofil und Treibercache wählen. Die Messung ändert keine normalen Spielstände.

```sh
godot4.8 --disable-vsync --audio-driver Dummy --resolution 1280x720 --script tests/course_loading.gd -- 7 0 1 2 3 4 5 6 7
godot4.8 --disable-vsync --audio-driver Dummy --resolution 1280x720 --script tests/course_loading.gd -- --cup-all --baseline
godot4.8 --disable-vsync --audio-driver Dummy --resolution 1280x720 --script tests/course_loading.gd -- --cup-all
godot4.8 --disable-vsync --audio-driver Dummy --resolution 1280x720 --script tests/frame_times.gd -- 7 tag 8 eigen
godot4.8 --disable-vsync --audio-driver Dummy --resolution 1280x720 --script tests/frame_times.gd -- 7 nacht 8 eigen
godot4.8 --headless --fixed-fps 120 --script tests/germany_rivals.gd -- --classes --compare
```
