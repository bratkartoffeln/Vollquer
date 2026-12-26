# 0.0.69 · Rekorde

Im Hauptmenü öffnet „Rekorde“ die Zeiten von Moosejaw Falls. Mit ↑ und ↓ wechselst du zwischen „Strecke“ und „Zeit“. Mit ← und → blätterst du durch die sieben Kurse oder schaltest zwischen „Gesamt“ und „Runde“ um. Enter wechselt die Zeile. Esc kehrt zum Eintrag „Rekorde“ zurück. Beim Beenden des Spiels erscheint die deutsche Rückfrage mit „Nein“ als Vorauswahl.

## Übernahme der Zeiten

Der [Konverter](../../tools/godot_classic.py) übernimmt aus dem lokalen Profil `fun_win.btz` die beiden Spielerkürzel und 14 Listen mit je fünf Einträgen. Im Profil der Version 31 beginnen die Rekorde bei `0x1bf`. Pro Strecke folgen zweimal fünf Kürzel zu je vier Bytes und fünf Zeiten zu je acht Bytes. Die erste Liste enthält Gesamtzeiten, die zweite Rundenzeiten in Sekunden. Fehlt das Profil, beginnt die Tabelle leer.

Die [Rekordverwaltung](../../game/classic/records.gd) behält die Startwerte in der lokalen Ressource `assets/menu/records.res`. Nur geänderte Listen landen im Godot-Spielstand `user://serie.cfg`. Die Zeiten bleiben bis zur Ausgabe doppelt genau. Die Anzeige schneidet Hundertstel wie die Windows-Routine bei `0x40c360` ab. Auch mehrfach vorkommende Kürzel und Leerzeichen innerhalb eines Kürzels bleiben erhalten.

## Rennwertung

Die Windows-Fassung setzt bei `0x4249ed` nach der dritten Runde die Zielmarkierung für reguläre Rennen. Der Verfolgermodus zweigt vorher ab. Der Vergleich der Gesamtzeit bei `0x43a5ad` und die drei Vergleiche ab `0x43a725`, `0x43a89d` und `0x43aa15` prüfen jeweils den fünften Platz. Schnellere Zeiten rücken auf, bestehende gleich schnelle Fahrer behalten ihren Vorrang. Beim lokalen Duell verwenden beide Fahrer dieselben Listen.

Die [Godot-Rennlogik](../../game/tracks/competition.gd) meldet Rundenrekorde sofort und speichert die Gesamtliste und alle drei Runden erst im Ziel. Abgebrochene Rennen erzeugen keine Einträge. Für die zusätzlichen Rundenzahlen der Godot-Fassung bleiben die Tabellen unverändert. Bestzeiten mit Zeitfahrgeist bleiben separat verfügbar. Die Rekordmeldungen verwenden die deutschen Zeichenketten, die kleine Originalschrift und den Blinktakt der Routinen ab `0x441200`. Schriftposition und Darstellung im Rennen sind angenähert. Im Splitscreen bleibt die vereinfachte Rennanzeige erhalten.

## Vergleich und Tests

- Alle sieben Strecken wurden in der isolierten Windows-Spielkopie in beiden Zeitansichten durchgeschaltet. In den 14 von Godot ausgegebenen Menüebenen stimmten alle 470.715 belegten Bildpunkte mit der Umrechnung der aufgezeichneten Farbnummern überein. Das prüft Rahmen, Texte, Kürzel und Zeiten bei 320 × 200 Pixeln. Die Mischung der Schatten mit dem bewegten Hintergrund und die Skalierung auf Fenstergröße sind davon ausgenommen.
- Der [Rekordtest](../../game/tests/records.gd) prüft Navigation, Gleichstand, die Grenze am fünften Platz, drei Runden entlang der Messpunkte, Blinken, Speichern, erneutes Laden und ausgeschlossene Rennen. Ein zusätzlicher Test mit zwei gleichzeitigen Zieldurchfahrten im Duell behielt beide Gesamtzeiten und die schnellsten fünf Runden.
- Ein separater Test mit automatischen Gas- und Lenkeingaben fuhr den Bus in Kanada mit Hindernissen über drei Runden. Für diesen Lauf war die Starttabelle im Testspeicher geleert, damit alle vier Zeiten unabhängig von den importierten Bestmarken gespeichert werden konnten.
  Die Gesamtdauer der Abschlussfahrt betrug 181,967 Sekunden. Nach dem erneuten Laden waren die drei Runden mit 60,058, 60,092 und 61,817 Sekunden in aufsteigender Reihenfolge gespeichert.
- 80 Python-Tests und 21 Godot-Tests bestanden. Acht Prüfungen liefen außerdem im bearbeitbaren Projekt und sechs mit Grafikausgabe. Die Archivprüfung verglich die geänderten Projektdateien, Grafiken, Rekorddaten, Instrumente, Fahrzeugprofile und Streckendaten.
- Die lokalen Originaldaten, Rekordlisten und Testaufnahmen bleiben außerhalb von Git.
