# 0.0.120 · Bremsen nach der Ziellinie

## Windows-Vergleich

Die Windows-Fassung prüft in der Motorsteuerung bei `0x4427b3` und in der Bremse bei `0x442e23` dieselbe Frist. Für jeden Wagen hinter dem Fahrer kommen 0,4 Sekunden zur Zielzeit hinzu. Erst wenn die laufende Rennuhr diesen Zeitpunkt überschreitet, nimmt das Spiel das Gas weg und setzt die Bremse auf 100. Die automatische Ehrenrunde ist davon ausgenommen.

| Platz bei sechs Wagen | Frist nach Zieleinfahrt |
| --- | ---: |
| 1 | 2,0 s |
| 2 | 1,6 s |
| 3 | 1,2 s |
| 4 | 0,8 s |
| 5 | 0,4 s |
| 6 | 0,0 s |

Der bisherige Wert von 16/36 Sekunden ging auf die [Messfahrt mit dem Schulbus](../0.0.62/README.md) zurück. Der Bus war Fünfter. In der Aufzeichnung ist sein Tempo noch 0,446 Sekunden nach dem Ziel fast unverändert und nach 0,474 Sekunden deutlich niedriger. Die Frist beschreibt den Steuerbefehl. Bis der Wagen sichtbar langsamer wird, können weitere Bewegungsschritte vergehen.

## Umsetzung und Grenzen

[Spieler](../../game/tracks/drive.gd) und [Gegner](../../game/tracks/field.gd) verwenden den festgeschriebenen Zielplatz. Die zweite Ansicht im geteilten Bildschirm nimmt ihren Platz aus dem gemeinsamen Feld. Der Bremsbefehl greift im ersten Godot-Physikschritt nach der Frist. Vorher behalten die Wagen die bisherige Geradeausfahrt mit Gas bei. Die genauen Pedalstellungen während dieser Phase und die Bremswege aller sechs Plätze sind noch nicht mit identischen Windows-Fahrten verglichen.

## Prüfungen

Der [Zielkameratest](../../game/tests/spectator.gd) prüft alle sechs Fristen, die Spielerfahrt auf Platz eins und fünf und die zweite Ansicht. Zwei gleichzeitig gewertete Gegner bremsen 0,6 Sekunden nach der Ziellinie unterschiedlich. Der vierte fährt noch unter Gas, der fünfte bremst bereits. Die Zeiten und die Punkte bleiben erhalten.

Die Tests auf [Island](../0.0.118/README.md) bestätigen die getrennten Wirkungen. Ein ausbrechender Geysir löst einen Salto aus. Beim Sprung über den Vulkan führt der Kontakt mit einer der beiden Kugeln zur Explosion mit Rücksetzung. Die freie Flugbahn bleibt in beiden Streckenrichtungen passierbar. Dafür war keine weitere Änderung erforderlich.

13 Godot-Testreihen und 89 Python-Tests bestanden. Zielkamera und Minimap wurden zusätzlich im bearbeitbaren Projekt geprüft. Alle 914 Einträge des lokalen Archivs stimmen mit der Testfassung überein. Originaldaten und Aufzeichnungen bleiben lokal.
