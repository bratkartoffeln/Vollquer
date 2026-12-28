# 0.0.225 · FISH-Schild

Die leicht geneigte Dachtafel verwendet auf beiden Seiten Kachel 12 mit entgegengesetzter Leserichtung. Die bisherige Erkennung erwartete für geneigte Schilder zwei verschiedene Kacheln. Die Karibik-Karte behandelt das FISH-Schild nun als doppelseitige Tafel und vertauscht die Seiten auf der Spiegelstrecke. Die transparente Kontur des Fisches bleibt erhalten.

Godot 4.8 unter Linux. Der Test `layers` bestand in Classic und mit `-- --eigen` auf allen sieben Karten in beiden Richtungen. Er prüft die Leserichtung der vier FISH-Dreiecke und zählt 21 Tafeln auf der Karibik-Karte. Acht OpenGL-Ansichten der Hütte zeigen beide Schildseiten in Classic und Eigen bei Nacht, jeweils normal und gespiegelt. Windows wurde nicht getestet.
