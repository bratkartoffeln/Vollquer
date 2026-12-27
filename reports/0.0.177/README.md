# 0.0.177 · Originalvorspann

Beim ersten Start über `classic/main.tscn` spielt die lokale Klassikfassung den Vorspann ab. Eine Taste, ein Mausklick oder ein Controllerknopf überspringt ihn und lässt die Auswahl im Hauptmenü unverändert. **I** spielt den Film im Hauptmenü erneut. Im Editor schaltet **Play Intro** am Wurzelknoten den automatischen Start ab. Die Taste ist eine Erweiterung für Godot.

## Import und Vergleich

Der [Importer](../../tools/menu_film.py) liest die sechs CDP-Dateien aus `Baltazar/data` in der Reihenfolge der Windows-Tabelle bei `0x47dc48`. Die Bilder sind 320 × 200 Pixel groß. Die meisten Bilder speichern nur Änderungen am vorherigen Bild. Der Decoder verarbeitet einzelne Farben, maskierte Farbwerte, Wiederholungen und unveränderte Pixel. Die lokale Godot-Ressource enthält die fertigen Bilder mit der Palette des jeweiligen Abschnitts. Beim Spielen muss Godot nur das aktuelle Bild entpacken.

| Datei | Einzelbilder | Verschiedene Bilder im Abschnitt |
|---|---:|---:|
| Ign1 | 150 | 80 |
| Ign2 | 129 | 92 |
| Fun3_0 | 80 | 26 |
| Fun3_1 bis Fun3_3 | jeweils 1 | jeweils 1 |

Für die Gegenprobe liefen die Initialisierung bei `0x412430` und der Bildaufruf bei `0x4124c0` aus der lokalen deutschen Windows-Datei isoliert im x86-Emulator Unicorn 2.1.4. Der Import ergibt für alle 362 Bilder dieselben 64.000 Farbwerte pro Bild wie der Originaldecoder. Anschließend wurden die unter Godot geladenen Bilder in RGB8 mit den über die jeweilige CDP-Palette aufgelösten Referenzbildern verglichen. Auch dabei stimmten alle Bilder überein. Das gilt vor Skalierung und Überblendung.

## Wiedergabe

Die Windows-Menüuhr bei `0x403d20` rechnet Millisekunden in 36 Schritte pro Sekunde um. Der Bildabschnitt von 28,8 bis 894,96 Schritten und der Bildabstand von rund 2,393 Schritten ergeben etwa 15,05 Bilder pro Sekunde. Godot wählt das Bild aus der verstrichenen Zeit. Bei langsamer Anzeige können Bilder entfallen. Die Überblendungen sind angenähert.

Die lokale Datei `3_intro.wav` läuft über den Effektkanal. Währenddessen pausiert die CD-Wiedergabe. Der Grafiktest mit Godot 4.8 und stummem Audiotreiber erreichte nach 26,46 Sekunden das Hauptmenü und setzte Titel 2 fort. Der Test prüft die Umschaltung und die Wiedergabepositionen. Ein Hörvergleich und eine bildgenaue Prüfung der Überblendungen unter Windows stehen aus.

## Prüfungen

- 91 Python-Tests einschließlich synthetischer CDP-Bilder, Farbmaskierung, Lauflängen und unvollständiger Daten.
- Godot-Tests für den Start, Menüoptionen, Fahrzeug- und Streckenwahl, Rekordtafeln und die sieben Minikarten in beiden Richtungen. Der Starttest prüft auch den Abbruch mit Tastatur, Maus und Controller.
- Zwei lokale Godot-Instanzen über 127.0.0.1 erreichten dieselbe Zielreihenfolge und kehrten ins Menü zurück.

Der Paketbau endete nach der Konvertierung mit Signal 15. Auf dem erhaltenen Stand bestand der separat gestartete vollständige Test `native.gd`. Die sieben Karten und alle 506.880 PCM-Werte der Introdatei stimmen mit den lokalen Quellen überein. Das anschließend erstellte Archiv enthält 941 geprüfte Einträge.

Die Windows-Datei, Film- und Tondaten, Referenzbilder, der Emulator und die Spielpakete bleiben außerhalb von Git.
