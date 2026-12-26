# 0.0.99 · Gelände und Radkästen

## Bahnübergang in Kanada

Die Ebene unter Kanada wiederholte die Kachel (5, 6) des lokalen Atlas. Darauf stehen zwei Bahnübergangssignale. Die Prüfung in 0.0.85 kontrollierte die Deckkraft. Sie konnte die falsche Motivwahl nicht erkennen. Hinter der roten Halle fehlte zudem eine Wand. In derselben schrägen Ansicht vom Hang aus war zwischen Baum und Dach die Signaltextur zu sehen.

Die [Geländeberechnung](../../game/tracks/layers.gd) verbindet die vorhandenen Fundamente, Traufen und Firste der sechs offenen Gebäudeteile mit 24 Dreiecken. Dafür wird ein Ausschnitt der roten Bretterwand verwendet. Die Bedingung für die Ergänzung ist das vollständige Höhenprofil der Halle. Das ergänzte Gelände unter Kanada verwendet Gras.

## Offene Kanten

Die neue Suche vergleicht auch Kanten ohne gemeinsame Eckpunkte. Sie verbindet nur überlappende Abschnitte fast paralleler Ränder mit gegenüberliegenden Flächen. Der erlaubte Abstand beträgt höchstens 85 cm und höchstens 18 Prozent der Überlappung. Kacheln mit transparenten Ausschnitten bleiben bei dieser Suche außen vor. Einschließlich der Rückwand kommen insgesamt 802 Dreiecke hinzu.

Ein zusätzliches Höhenraster folgt der tiefsten Geometrie in jeder Zelle. Am äußeren Rand steigt es jenseits der Streckengeometrie an. Für die Textur verwendet jede Strecke eine eigene Kachel, etwa Wasser in der Karibik und Schnee in Österreich. Das Raster umfasst höchstens 45 × 45 Punkte und nutzt das vorhandene Material. Die Ergänzungen sind rein grafisch. Fahrflächen, Abgründe und Kollisionen bleiben unverändert.

## Sichtprüfung

Die [Kamerafahrt](../../game/tests/terrain_scan.gd) folgt den Hauptwegen und Abzweigungen. Der Vergleich erfolgte bei 480 × 270 Pixeln, rund alle sechs Meter, mit abgeschalteter Sichtöffnung vor dem Fahrer. Die Kamera blickt entlang der Strecke. Ihr Höhenverlauf folgt den Wegpunkten. Die Prüfung simuliert keine Sprungphysik. Die schräge Ansicht aus der Nutzermeldung wurde separat gerendert.

| Strecke | Bilder je Richtung | Neue Dreiecke an den Kanten | Magentapixel vorher ohne Kulisse | Nachher ohne Höhenraster | Nachher mit Höhenraster |
| --- | ---: | ---: | ---: | ---: | ---: |
| Kanada | 376 | 149 | 7.549 | 1.861 | 0 |
| USA | 323 | 91 | 11.567 | 5.451 | 0 |
| Karibik | 437 | 194 | 581.019 | 574.738 | 0 |
| Brasilien | 495 | 75 | 20.128 | 19.525 | 0 |
| Österreich | 575 | 76 | 16.131 | 13.982 | 0 |
| Island | 419 | 73 | 60.130 | 57.783 | 0 |
| Japan | 564 | 144 | 94.603 | 80.424 | 0 |

Die Tabelle zeigt die normale Richtung. Mit dem Höhenraster waren auch die 3.189 gespiegelten Bilder frei von Magenta. Die Messung ohne Raster erfasst auch den Blick über die äußeren Ränder hinaus, besonders auf dem Meer. Die ursprünglichen Flächen bilden weiterhin kein vollständig geschlossenes Netz. Weitere Blickwinkel, Seitenlagen und Kamerahöhen können abweichen.

Für die Wiederholung im lokalen Godot-Projekt einen vorhandenen Bildordner und den Abstand in Metern übergeben. Mit `--mirror` wird die Strecke gespiegelt. Mit `--raw` wird das zusätzliche Höhenraster ausgeblendet und die geometrische Reparatur bleibt sichtbar.

```sh
godot --resolution 480x270 --fixed-fps 30 --script tests/terrain_scan.gd -- /tmp 6
```

## Karosserien

In der hochgeladenen Cars.msh enthalten die vier Schulbusräder je 12 Punkte und 20 Dreiecke. Auf jeder Seite liegen fünf Punkte am Umfang und einer an der Nabe. Die [Modellprüfung](../../game/tests/fleet.gd) zählt die fünf Außenkanten auch in Godot.

Die oberen Reifenecken liegen beim Schulbus 14 Modelleinheiten über der Nabe. Die vorderen Radkästen reichen 13 Einheiten über den unteren Karosserierand, die hinteren 12. Der Bus erhält vier Einheiten mehr Abstand, entsprechend 18 cm. Die [Höhenkorrektur](../../game/tracks/fleet.gd) ist für alle elf Wagen nach Sichtprüfung angepasst und beträgt je nach Modell 9 bis 22,5 cm. Sie gilt für Spieler, Gegner und Geist. Die ursprüngliche gedrückte Form beim Plattfahren, die Radaufhängungen und die für Kollisionen verwendeten Maße bleiben erhalten.

## Prüfungen

- Godot 4.8 prüfte Gelände, Fahrzeuge, Plattfahren, Nitro, Spielmenüs, Unfälle, Verkehr, Gegner, Fahrbahnebenen, Sprünge, Leitplanken, Klippen, Fahrbahnraster und Fahrzeugauswahl. Gelände, Fahrzeuge, Plattfahren und Nitro wurden auch im editierbaren Projekt geprüft.
- 88 Python-Tests bestanden. Alle 914 ZIP-Einträge stimmen mit dem Versionsordner überein. Sieben Minikarten und Stichproben der Effekte und Geräusche wurden lokal verglichen.
- Die Bilder der Fahrzeuge, der Vergleich am Bahnübergang und die Messprotokolle liegen lokal in `build/Klassik-Godot-099-Pruefung/`. Die hochgeladenen Spieldaten und die Bilder bleiben außerhalb des Repositories.
