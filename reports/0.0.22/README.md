# 0.0.22 · Rückkehr auf Nebenwegen

Die Klassik-Fassung rekonstruiert die Streckentabelle der bereitgestellten deutschen Windows-Version. Die 15 Abzweigungen auf sieben Strecken enthalten 166 Abschnitte. Wenn das Auto auf einem Nebenweg explodiert, erscheint es auf diesem Weg zwei Abschnitte weiter. Liegt die Einmündung davor, kehrt es dort zur Hauptroute zurück. R verwendet weiterhin den letzten sicheren Rücksetzpunkt.

| Strecke | Abschnitte der Hauptroute | Abzweigungen | Nebenwegabschnitte |
|---|---:|---:|---:|
| Moosejaw Falls | 177 | 2 | 14 |
| Gold Rush | 141 | 2 | 29 |
| Snake Island | 209 | 1 | 24 |
| Lost Ruins | 206 | 2 | 21 |
| Yodel Peaks | 204 | 3 | 49 |
| Cape Thor | 176 | 3 | 18 |
| Tokyo Bullet | 240 | 2 | 11 |
| Gesamt | 1.353 | 15 | 166 |

## Aus den Originaldateien

Der [Importer](../../tools/import_levels.py) folgt den Berechnungen in Blei_win.exe. Die Adressen beziehen sich auf die lokal gelieferte Datei.

- Ab `0x416390` bildet die Laderoutine neue Abschnittsmittelpunkte. Sie bevorzugt Flächen unter 40 mit den Endziffern 0 bis 4 und 6. Fehlen diese, zählen alle Flächen unter 40. An jedem Dreieck gehen alle drei Ecken in die ganzzahlige Mittelung ein. Die Punkte zur Auswahl des nächsten Abschnitts unterscheiden sich damit von den Rücksetzpunkten.
- Ab `0x4166dc` beginnt die Tabelle beim PLC-Typ 0 vor der Startlinie, gefolgt von Typ 1. Der nächste Abschnitt ergibt sich aus der kleinsten Entfernung unter den zulässigen Typen. Der Höhenunterschied zählt in Originaleinheiten doppelt, bevor die Komponenten quadriert werden. Typ 7 sucht ein Gegenstück desselben Typs. Die Reihenfolge stimmt auf allen sieben Karten nach Anpassung des Startindex mit der bisherigen Godot-Hauptroute überein.
- Ab `0x416a03` verfolgt das Original an Typ 3 zuerst den Weg über Typ 4 und danach den Nebenweg über Typ 5 bis zum gemeinsamen Typ 6. Die kürzere Spalte hat bis zur Einmündung Lücken. Die Ausrichtung folgt den neu berechneten Mittelpunkten. Die Rückkehr ab `0x435880` unterscheidet die Spalten über das Vorzeichen des Abschnittsindex. Im Godot-Projekt werden Ziel und Ausrichtung beim Import für jedes Dreieck über eine eigene Abschnittstabelle verfügbar gemacht. Alle 136 Fortsetzungen auf dem Nebenweg und die 30 Übergänge zur Hauptroute sind erfasst.

Die Höhenprobe im [Spiel](../../game/tracks/level.gd) prüft zusätzlich, ob die Kollisionsform des Fahrzeugs eine Bande berührt. An der Einmündung in Tokio konnte der Bus sonst mit dem Heck auf der Trennwand hängen. Bei blockierten Zielen prüft das Spiel in Fahrtrichtung bis zu fünf Meter weiter. Als weitere Möglichkeit dient der Mittelpunkt zwischen den beiden Streckentoren, sofern er noch auf dem vorgesehenen Abschnitt liegt. Das hilft auf der abschüssigen Fahrbahn in Österreich bei PLC 234 bis 236. Ohne sicheren Treffer bleibt der bisherige Rücksetzpunkt erhalten.

Diese Sicherheitsprüfungen sind Ergänzungen für Godot. Die Behandlung am Ende gleich langer Abzweigungen orientiert sich am gemeinsamen Ausgang. Für die Gleichheit aller Einzelfälle mit dem laufenden Original gibt es keinen Nachweis. Die Rennwertung und die KI folgen weiterhin der Hauptroute. Die genaue Ebenenlogik an Brücken und die Wahl der Abzweigungen durch die Gegner bleiben offen.

## Prüfungen

- Der [Rückkehrtest](../../game/tests/recovery.gd) ermittelt in jedem der 1.519 Abschnitte ein Fahrbahndreieck und verwendet dessen Mittelpunkt als Radkontakt. Im Basisprojekt und im nativen Projekt hatten die Fahrzeuge nach jeweils 60 Physikschritten mindestens zwei Radkontakte. Die reguläre Bodenprobe fand bei 1.518 Ausgangsabschnitten eine passende Fläche. Der zusätzliche Test mit der Fahrzeugform deckte auch den verbleibenden Fall in Österreich ab.
- Die Spiegelvarianten wurden auf Lage und Richtung der Ziele geprüft. In Tokio durchliefen alle elf Wagen den Test an der Trennwand in beiden Richtungen. Der Schulbus kann an dieser Stelle etwa drei Meter weiter vorn auf die Straße zurückkehren.
- Die [8.132 Anfahrten](../0.0.21/README.md) mit Coop und Schulbus ergaben dieselben 288 Abstürze an denselben 67 Kanten. Bei allen 288 stand der Wagen anschließend wieder auf der Straße. In 0.0.21 stimmten 211 Landepunkte bis auf fünf Zentimeter mit dem Ziel überein, das der Auswerter für den Abschnitt der Kante berechnet hatte. Mit der erweiterten Tabelle sind es 288. Die Berechnung verwendet in beiden Fällen die Logik des jeweiligen Importers. Dies ist ein Konsistenztest innerhalb des Projekts. Die lokale Karte liegt in `build/strecken/absturz22/index.html`.
- Auf Snake Island bei etwa 1.916 m kehren beide Fahrzeuge nach dem Absturz von PLC 103 nun auf PLC 105 zurück. Zwischen 103 und 104 liegt eine Fahrbahnlücke. Weitere Lücken auf Snake Island, Yodel Peaks und Cape Thor müssen auf Sprünge geprüft werden.
- 46 Python-Tests sowie Godot-Tests zu Rennen, Fahrzeugen, Kontakten, Kuppen, Hindernissen, Direkteinstieg und Duell bestanden. Jolt meldete bei parallel ausgeführten Tests zeitweise ausgelastete Auftragswarteschlangen. Alle Abschlussläufe waren erfolgreich. Das ZIP wurde auf Lesefehler geprüft.

```sh
python3 -m unittest discover -s tests
godot --headless --path build/Klassik-Godot --fixed-fps 15 --script tests/recovery.gd -- --full
python3 tools/check_edges.py --godot /pfad/zu/godot --baseline build/strecken/absturz --output build/strecken/absturz22
```

Der letzte Befehl nutzt den aktuellen VQT5-Import im Basisprojekt. Die Vergleichsfahrten wurden im nativen Projekt durchgeführt. Im Godot-Editor lässt sich der neue Pfad `SideRecovery` je Strecke bearbeiten. Ältere Projekte ohne diesen Pfad behalten die bisherige Rückkehr. Konvertierte Dateien bleiben lokal.
