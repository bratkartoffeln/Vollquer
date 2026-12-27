# 0.0.145 · Wegwahl der Gegner

## Verhalten an einer Gabelung

Wenn ein Gegner auf die andere Fahrbahn gerät, richtet er sich nach der tatsächlich befahrenen Spur. Bisher konnte die Messung der Räder auch die Entscheidung für eine spätere Anfahrt überschreiben. Jetzt merken sich die [Fahrer](../../game/tracks/field.gd) die letzte Wahl unabhängig von der Position. Das wirkt sich aus, wenn der Wagen zwischen zwei Fahrbefehlen einen Entscheidungspunkt überspringt. Nach der Zieleinfahrt gilt dieselbe Regel für die automatische Weiterfahrt.

Die Windows-Fassung bestimmt zuerst die Spur der aktuellen Gabelung (`0x41345c`). Erst danach prüft sie die Entscheidungstabelle (`0x4134f8`). Außerhalb einer Gabelung gilt die neue Wahl sofort für die Vorschau. Auf einer bereits geteilten Strecke orientieren sich die sechs Zielpunkte weiter an der aktuellen Spur (`0x413631`).

## Zufallswerte und Grenzen des Vergleichs

Die Wegwahl nutzt den [Generator der Windows-Fassung](../../game/tracks/classic_random.gd) mit 15 Bit. Der erste passende Tabelleneintrag verbraucht einen Wert, auch bei fest vorgegebenem Weg (`0x413558`). Die Startposition des ersten Fahrers liefert den Startwert. Beide Ansichten im geteilten Bildschirm teilen sich die Folge.

Bei der lokalen Wiederholung der [Kanada-Aufzeichnung](../0.0.126/README.md) wurden die 44 gespeicherten Zufallswerte direkt in die Wegwahl eingesetzt. In allen Fällen stimmten Wahl und Sperre mit der Aufzeichnung überein. Das prüft den Entscheidungsweg für bekannte Eingaben. Im Rennen nutzt Godot für Wetter und Wegwahl getrennte Zufallsfolgen. Auch die Startposition kann leicht abweichen. Eine identische Folge ganzer Rennen ist damit offen.

## Prüfungen

- [Fahrbefehle](../../game/tests/rival_inputs.gd) prüfen den Startwert, feste und übersprungene Entscheidungen, eine erzwungene andere Spur und eine neue Entscheidung direkt am Eingang.
- [Streckentest](../../game/tests/forks.gd) mit fünf Gegnern auf allen sieben Strecken in beiden Varianten. Alle 70 Fahrten ergaben eine gültige Runde.
- Auf Island wurden alle fünf aktiven Geysire und beide aufsteigenden Vulkankugeln für Spieler und Gegner geprüft. Im [Sprungtest](../../game/tests/jumps.gd) blieb der freie Sprung über den Vulkan ohne Treffer. Bei Kugelkontakt folgten Explosion und Rücksetzung. Die Unterscheidung besteht seit [0.0.109](../0.0.109/README.md).
- Im [Netzwerktest](../../game/tests/network.gd) über die lokale Schleife meldeten beide Prozesse sowohl den Salto als auch die Explosion und dieselben Ergebnisse.
- Weitere Prüfungen umfassten 89 Python-Tests, den Gegnertakt, 88 KI-Sprünge, den geteilten Bildschirm, Zielkameras und die Minikarte. Originaldaten und Vergleichsaufzeichnungen bleiben lokal.
