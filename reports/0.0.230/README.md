# 0.0.230 · Lichtkegel beim Salto

Im Eigenmodus folgen die Scheinwerfer beim Salto der interpolierten Drehung der Karosserie. Die beiden Fahrzeugachsen bestimmen die Richtung selbst dann, wenn die Front senkrecht nach oben oder unten zeigt. Auch das Hecklicht dreht mit. Die Beleuchtung von Gelände, Fahrzeugen und Rauch verwendet dieselbe Orientierung. Ein schwacher räumlicher Lichtkegel bleibt während des Saltos in der Luft sichtbar.

Nach der Landung greift wieder die bisherige Fahrbahnanpassung. Gewöhnliche Sprünge, Tagesfahrten, Classic und die Fahrphysik bleiben unverändert.

## Prüfungen mit Godot 4.8 unter Linux

- `night_traffic` kontrolliert auf allen sieben Strecken acht Drehwinkel, den Lichtursprung an den Linsen, die Heckrichtung und die Rückkehr zur Bodenbeleuchtung. Der frühere Test verlangte einen stets horizontalen Lichtkegel.
- `strikes`, `night` und `rear_lights` prüfen unter anderem Salti von Spieler und Gegnern, Spiegelstrecken, Tageszeit und Lampen.
- `vehicle_lighting` prüft die Fahrzeugbeleuchtung mit OpenGL. Lokale Aufnahmen in Kanada zeigen die Lichtkegel bei acht fest eingestellten Drehwinkeln.

Alle fünf Tests bestanden. Windows wurde nicht getestet. Originaldaten und Aufnahmen bleiben lokal.
