# 0.0.12 · Fahrzeuge und Fahrversuch

## Lokale Daten

Die Freifahrt lädt optional elf Fahrzeuge aus `cars.vqc`. Der [Konverter](../../tools/import_cars.py) benötigt aus dem bereitgestellten Archiv nur `CARS/Cars.msh`, `CARS/Cars.plc`, `CARS/Cars.tex` und `sys.col`. Er nutzt den [Leser für die Streckengeometrie](../0.0.11/README.md). Je Fahrzeug gehören eine Karosserie und vier Radgruppen zusammen. Bei Smoke drehen sich zwei Hinterräder je Seite um eigene Achsen. Die Radaufhängung simuliert einen Kontakt pro Gruppe. Die Modelle und das Texturbild verbleiben auf dem lokalen Rechner.

## Vergleich am 26.12.2026

Die Windows-Fassung der lokalen Lutris-Installation lief über Wine auf einem separaten X-Bildschirm. Beim Zeitfahren in Kanada wurde der Schulbus vom Stand ohne Turbo beschleunigt. Die Werte stammen aus der Tachoanzeige und sind gerundet. Der Test in Vollquer verwendet dieselbe Fahrtrichtung und dieselbe Gasdauer. Die Startplätze und die Zeitpunkte der Bildausgabe können geringfügig abweichen.

| Sekunden ab Gas | Originalanzeige | Vollquer in km/h |
| ---: | ---: | ---: |
| 0,5 | 26 | 27 |
| 1,0 | 112 | 109 |
| 1,5 | 125 | 127 |
| 2,0 | 166 | 163 |
| 2,5 | 171 | 170 |

Die fünf Messpunkte dienten zum Abstimmen der Antriebskraft. Sie sind kein unabhängiger Nachweis für identische Fahrphysik. Radstand, Spurweite, Länge und Reifenradius werden aus den Modellen abgeleitet. Masse, Trägheit, Bremskraft, Lenkung und Turbo sind angenähert. Für neun Fahrzeuge wurden die Balken im Auswahlmenü verglichen. Die Werte für Vegas und Ignition sind Schätzungen, da beide Fahrzeuge gesperrt waren. Die Namen wurden mit dem [Spielhandbuch](https://www.bestoldgames.net/download/games/ignition/ignition-manual.pdf#page=6) und der [Fahrzeugübersicht](https://igcd.net/game.php?id=10000515&resultsStyle=terre&type=vehicules) abgeglichen.

Die sieben Profile in `TEST.AIS` enthalten unter anderem Vorausschau und Aggressivität. Sie wurden nicht als Spielerphysik interpretiert. `ENGINE.INF` liegt in den Tonordnern. Die Motorgeräusche erzeugt Vollquer weiterhin selbst.

## Bewegungen in den Streckendaten

Die POS-Dateien enthalten je einen Verweis pro PLC-Eintrag. Der Wert −1 markiert Einträge ohne eigene Bahn. Andernfalls führt der relative Versatz in 32-Bit-Wörtern zu einer Anzahl, einem weiteren Wort und sechs Ganzzahlen je Schritt für Position und mutmaßliche Rotation. Alle sieben Dateien ließen sich bis zum letzten Wort in solche Blöcke aufteilen.

| Kurs | Bewegungsbahnen |
| --- | ---: |
| Kanada | 9 |
| USA | 11 |
| Karibik | 8 |
| Brasilien | 4 |
| Österreich | 21 |
| Island | 2 |
| Japan | 18 |

In Kanada liegen die Bewegungsbahnen von drei Zugteilen mit jeweils 551 Schritten parallel auf demselben Gleis. Die Bahnen umfassen auch Begleitobjekte. Aus der Anzahl lässt sich daher keine Anzahl von Fallen ableiten. Auslöser, Abspieltempo und Folgen einer Berührung sind noch offen. Die Freifahrt stellt die Strecke weiterhin statisch dar.

## Prüfungen

```sh
python3 -m unittest discover -s tests -v
python3 tools/import_design.py --check
godot --headless --path game --fixed-fps 15 --script tests/fleet.gd
godot --headless --path game --fixed-fps 15 --script tests/tracks.gd -- --fleet
```

Die Godot-Prüfungen setzen beide lokalen Importe voraus. 22 Python-Tests und der Datenabgleich bestanden. Alle elf Wagen wurden auf der kanadischen Startgeraden beschleunigt. Der Schulbus wurde zusätzlich beim Lenken und Bremsen, bei Starts und Rücksetzungen auf allen sieben Strecken und bei fünf Sprüngen geprüft. Der Fahrzeugtest bestand auch im entpackten Linux-Paket mit und ohne Grafik. Grundprüfung, Fahrverhalten, Kontakte und ein Arcade-Rennen über drei Runden liefen fehlerfrei. Vollständige Runden mit allen Fahrzeugen stehen aus.
