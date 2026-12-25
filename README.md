# Vollquer – Nachtschicht in Funkenau

Spielentwurf und Arbeitsordner für Codex, Stand 25.12.2026. **Noch kein fertiges Spiel.** Der [Kranbogen](game/README.md) ist in beiden Richtungen befahrbar. Starte mit `godot --path game -- --kranbogen` oder wähle im Spiel **6** für die Normalrichtung und **7** für die Gegenrichtung. F1–F3 wechseln zwischen Kiesel 73, Kranich S und Wildling. 1–5 öffnen die Prüfstationen, Esc die Steuerung und Fahrhilfen. [Streckenprüfung und Aufnahmen](reports/M03/README.md).

## Einstieg

1. ZIP in ein eigenes, beschreibbares Verzeichnis entpacken. Diesen Ordner in Codex öffnen. Beim Einfügen in ein bestehendes Repository eigene Dateien wie README.md beibehalten, etwa durch einen separaten Unterordner.
2. Das Grundprojekt unter `game/` ist eingerichtet; [Start und Tests](game/README.md) sind dokumentiert. Die Probe im Unterverzeichnis `probe/` hat ein eigenes project.godot und bleibt unverändert.
3. Am Ende des Auftrags den [Stand](STATUS.md) und die Testergebnisse prüfen. Für weitere Arbeit [FOLGEPROMPT.txt](FOLGEPROMPT.txt) nutzen. Alle 18 Einzelaufträge sind in STATUS.md verlinkt.
4. Der Stand der Abnahme steht in [STATUS.md](STATUS.md). Ein Rennen mit drei wählbaren Wagen, sieben Bots und allen Extras ist das Ziel von M06.

## Arbeitsgrundlage

- [Komplettes Spielkonzept mit Technik, Tests und Quellen](docs/Spielkonzept.md)
- [Datenformat, Regelgrenzen und Formeln](docs/Datenvertrag.md)
- [Katalog für Autos, Strecken, Aufträge, Bauteile, Extras und Cups](design/katalog.json)
- [Koordinaten der ersten Strecke](design/kranbogen.json) und [Streckenplan](docs/Kranbogen.svg)
- [Technikprobe mit Voraussetzungen](probe/README.md)

## Lokal prüfen

Python ab 3.10, nur Standardbibliothek. Unter Windows ist auch `py -3` anstelle von `python` möglich. Godot 4.8-stable als `godot` in PATH oder den Pfad zur Konsolenversion verwenden. Lokales UDP auf 127.0.0.1 muss für die Probe erlaubt sein.

```sh
python -m unittest discover -s tests -v
godot --headless --path probe --script prueflauf.gd
```

Der erste Lauf prüft die Entwurfsdaten, der zweite Jolt und ENet unter Laborbedingungen. Weder ein Rennserver im Internet noch ein fertiges Fahrmodell werden gestartet.

## Festlegungen

PC zuerst, Windows und Linux. Eigene Entwürfe für Karosserien, Strecken, Namen, Musik und Bedienoberfläche. Nur nachvollziehbar lizenzierte Abhängigkeiten verwenden. Keine automatische Veröffentlichung. Zielwerte sind zu messen und im Verlauf der Entwicklung nachvollziehbar anzupassen.

## Umsetzung M00

[Spiel starten und Daten importieren](game/README.md) · [Prüfbericht und Renderaufnahme](reports/M00/README.md) · [Abhängigkeiten und Lizenztexte](docs/Abhaengigkeiten.md). Auf diesem Rechner heißen die Python-Befehle `python3`; die elf Tests umfassen die acht mitgelieferten Datenprüfungen und drei zusätzliche Importtests.
