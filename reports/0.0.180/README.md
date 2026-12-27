# 0.0.180 · Zielkameras und Ergebnistabelle

Die deutsche Readme im lokalen Spielordner nennt im Abschnitt „Tasten“ zwei nach Drucklegung ergänzte Funktionen. Sobald die Ergebnisse erscheinen, wechselt **Tab** die Kamera. **^** links neben der 1 schaltet die Tabelle um. Bei ausgeblendeter Tabelle bleiben Minimap und laufende Rennwertung erhalten.

## Abgleich mit der lokalen Windows-Fassung

| Stelle in Blei_win.exe | Verhalten |
|---|---|
| `0x4214b0` bis `0x4214f2` | Tastencode 15 erhöht den Kameraindex einmal pro Druck. Nach 3 folgt 0. |
| `0x4214fc` bis `0x421524` | Tastencode 41 kehrt das Sichtbarkeitsbit der Tabelle um. Die Zeichenroutinen bei `0x43abeb` und `0x43c112` lesen es. |
| `0x4371cb` bis `0x4371ec` | Die Indizes 0 bis 2 adressieren pro Strecke drei Sätze aus je fünf Kamerawerten ab `0x4984d0`. |
| `0x4372de` bis `0x437315` | Index 3 wählt einen Fahrer. Ohne verfügbaren Fahrer springt die Ansicht auf 0. |
| `0x4213de` und `0x421480` | Bei einem Seitenwechsel der Wertung erhöht das Spiel auch den Kameraindex. |

Der [Importer](../../tools/import_overlay.py) enthält bereits alle 21 Kameras. Die [Kamera](../../game/tracks/classic_camera.gd) benutzt jetzt auch dann die erste Originalposition, wenn die Ziellinie außerhalb des Bilds liegt. Der bisherige Ersatzblick bleibt für Projekte ohne passende Kameradaten verfügbar.

Die [Rennlogik](../../game/tracks/competition.gd) verfolgt den nächsten Fahrer auch im Hintergrund. Nach der Rückkehr zur Verfolgung folgen ihm wieder Ton und goldener Ring auf der Minimap. Ein Seitenwechsel zeigt die Tabelle wieder an. Die Auswahl für einen weiteren Versuch und die Siegerehrung bleiben bedienbar. Im Splitscreen gelten die Tasten nach dem Zusammenführen der beiden Ansichten. Im Godot-Netzwerk sind Kamerawahl und Tabellenanzeige lokale Einstellungen.

## Prüfungen

- [Kameratest](../../game/tests/camera.gd) mit drei Positionen und Blickwinkeln auf sieben Strecken in beiden Richtungen. Die Prüfung vergleicht die horizontale Kameraposition nach Abzug des Sichtabstands und die Orientierung mit den importierten Werten.
- [Zieleinlauf](../../game/tests/spectator.gd) mit Tastenwiederholung, ausgeblendeter Tabelle, Minimap, automatischer Verfolgung, drei festen Ansichten, später Zieleinfahrt, Punktevergabe und Neustart. Im Grafiktest in Kanada waren Ziellinie, Wasserfall und Bahnübergang bei sichtbarer Minimap zu sehen.
- [Klassiktest](../../game/tests/native.gd) mit gemeinsamer Duellansicht. [Netzwerktest](../../game/tests/network.gd) mit zwei lokalen Prozessen über 127.0.0.1, vorgezogenem Ziel und identischer Wertung auf beiden Seiten.
- Ergebnisanzeige, Verfolgermodus, Salto, Meisterschaft und Platzierungen sowie 91 Python-Tests bestanden. Alle 941 Einträge im lokalen Paket stimmen mit den Projektdateien überein. Alle sieben Minikarten entsprechen den lokalen Originalpixeln.

Die Prüfung der Eingaben verwendet Godot-Tastaturereignisse. Ein manueller Test mit verschiedenen physischen Tastaturlayouts steht aus. Die Aufnahmen, die Originaldateien und das editierbare Spielpaket liegen außerhalb der Versionsverwaltung.
