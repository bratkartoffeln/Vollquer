# World – Erfurt

Starte Vollquer mit F5 und wähle **Einzelspieler → WORLD ERFURT**. Suche mit **← / →** einen der elf Wagen aus und bestätige mit **Enter**. In der konvertierten Installation übernimmt die Karte die Fahrzeuge, Instrumente und Tastenbelegung aus Classic oder Eigen. In Eigen stehen bei hohen Auflösungen die HD-Instrumente zur Verfügung.

Für den Direktstart der Wagenwahl im lokalen Import von Version 0.0.346 genügt dieser Befehl im Repository-Hauptordner.

```sh
godot4.8 --path build/Klassik-Godot-346 -- --erfurt
```

Der Worldmodus nutzt die Arcade-Fahrphysik in Weltmetern. Kurze Gasimpulse erleichtern das Rangieren. Im separaten Prüfgelände öffnet **0** die Testszene ohne Wagenwahl. Sie nutzt den Coop, wenn lokale Fahrzeugdaten vorliegen. Ohne Import stehen dort der Kiesel 73 und die Basisanzeige des Prüfgeländes zur Verfügung.

**1–4** wählen den Startort. **C** schaltet zwischen der niedrigen Verfolgerkamera und dem Blick von oben um. Mit **WASD** oder den **Pfeiltasten** fährst du. **Shift** zündet den Turbo, die **Leertaste** zieht die Handbremse und **Q** zeigt den Rückblick. **R** setzt den Wagen zum gewählten Start zurück. **M** öffnet die Karte und pausiert die Fahrt. **Esc** führt zum Einzelspielermenü oder beim Start aus dem Grundprojekt zurück ins Prüfgelände.

| Taste | Startort | Test |
| --- | --- | --- |
| 1 | Domplatz | Auf Pflaster wenden und in die Altstadt einfahren |
| 2 | Krämerbrücke | Zwischen den Häusern unter der Ägidienkirche hindurchfahren |
| 3 | Bahnhofstraße | Zwischen Asphalt und Pflaster wechseln |
| 4 | Juri-Gagarin-Ring | Auf der breiten Fahrbahn über eine Abschnittsgrenze beschleunigen |

Am Kartenrand erscheint eine Warnung. Wer die Karte verlässt oder im Wasser bleibt, kommt zum gewählten Startort zurück.

Der Test umfasst 3 × 2,5 km rund um die Erfurter Altstadt. Während der Fahrt baut das Spiel die Umgebung in 250 × 250 m großen Abschnitten aus lokalen Daten auf. Die beiden Kartendateien belegen zusammen rund **929 KiB**. Zum Fahren ist keine Internetverbindung erforderlich.

Fehlende Straßenbreiten, Beläge und Gebäudehöhen werden geschätzt. Fassaden, Dächer und zusätzliche Bäume entstehen im Spiel. Innenhöfe sind vereinfacht. Brücken und Tunnel folgen der geglätteten Geländeoberfläche. Mehrere Fahrbahnebenen und manche Hausdurchfahrten sind noch nicht abgebildet. Die Öffnung unter der Ägidienkirche ist befahrbar.

## Quellen und Lizenzen

- **[erfurt.osm.gz](erfurt.osm.gz)** enthält die vollständige bearbeitete Kartendatenbank als komprimiertes JSON. © [OpenStreetMap-Mitwirkende](https://www.openstreetmap.org/copyright), [ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/). Der Stand vom 31.12.2026 umfasst 6.115 Wege, 8.419 Gebäudeumrisse, 1.653 Flächen und 2.410 Einzelbäume.
- **[erfurt.dem](erfurt.dem)** enthält die separaten Höhendaten aus [Mapterhorn](https://mapterhorn.com/attribution/). [DGM 1 Thüringen](https://tlbg.thueringen.de/geobasisdaten/3d-informationen/digitale-gelaendemodelle#c75998) © GDI-Th, [dl-de/by-2-0](https://www.govdata.de/dl-de/by-2-0), bearbeitet. Vier [Terrarium-Kacheln](https://mapterhorn.com/data-access/) der Zoomstufe 14 mit x = 8693–8694 und y = 5486–5487 sind zu einer Datei zusammengefasst.

## Kartendaten neu erzeugen

Der Import läuft mit Python 3.10 oder neuer aus dem Repository-Hauptordner.

```sh
python3 tools/erfurt.py build/erfurt-cache
```

[Das Importskript](../../tools/erfurt.py) lädt nur fehlende Quelldateien über die [Overpass API](https://overpass-api.de/) und Mapterhorn in den Cache (rund 14 MiB). Es schreibt beide Kartendateien nach `game/world/`. Mit demselben Cache lässt sich die Karte offline neu erzeugen. Für einen aktuellen Datenstand einen neuen Cacheordner wählen. Mit `--output build/erfurt-test` lässt sich ein neuer Stand vor dem Austausch separat prüfen.
