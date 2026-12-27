# 0.0.108 · Freie Fahrt im Einzelspielermenü

„Freie Fahrt“ steht als fünfte Zeile direkt unter „Verfolgermodus“. Der Zusatzknopf und seine Klickfläche sind aus dem Hauptmenü entfernt. Im Einzelspielermenü führt ↑ von der Meisterschaft direkt zum letzten Eintrag. F und die Gamepad-Taste Y öffnen dort die freie Fahrzeugauswahl.

Die freie Fahrt nutzt dieselbe drehbare Vorschau und Streckenliste wie das Einzelrennen. Alle elf Wagen und sieben Strecken sind ohne Freischaltung verfügbar. Esc führt aus der Fahrt zur gewählten Strecke, dann zum Wagen und schließlich zurück zur Zeile „Freie Fahrt“. Die übrigen Modi behalten ihre Freischaltungen. Das lokale Duell bleibt bei vier Rennmodi.

## Darstellung und Prüfung

Der [Importer](../../tools/import_overlay.py) verwendet die vorhandenen deutschen Beschriftungen, beide Helligkeitsstufen der roten Menüschrift, Rahmen und Palette der hochgeladenen Fassung. Die fünf Auswahlzustände folgen im lokalen Menübild auf die elf bisherigen Ansichten. Die ersten elf waren im Pixelvergleich unverändert. Auch die oberen 125 Bildzeilen der vier erweiterten Ansichten sind mit ihren Vorlagen identisch. Der neue Anschluss an die fünfte Taste beginnt darunter.

- [Menütest](../../game/tests/native.gd) mit Maus, Tastatur, Gamepad, Menüfilm und Duell
- [Fahrzeugauswahl](../../game/tests/showroom.gd) mit elf Wagen, sieben Strecken, Start in Japan ohne Gegner, Rückweg und erneuter Prüfung der Sperren
- Spieloptionen, Rekordtafeln und Zielkamera in Godot 4.8
- 89 Python-Tests und lokaler Vergleich aller 914 Archiveinträge einschließlich der Minikarten

Das lokale Testprojekt `build/Klassik-Godot-108` und das bearbeitbare Projekt enthalten das erweiterte Menübild. Bei einer älteren Konvertierung müssen die Menübilder ebenfalls neu erzeugt werden. Originaldaten und Screenshots bleiben lokal.
