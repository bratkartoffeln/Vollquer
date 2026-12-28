# 0.0.224 · Schilder und Fahnen

Alle vier Dreiecke einer doppelseitigen Tafel teilen sich eine Ebene. Bei perspektivischer Darstellung entscheidet die Kameraposition, bei paralleler Projektion die Blickrichtung. Die beiden Originalmotive bleiben erhalten. Die Regel gilt für Farb- und Schattierungsebene in Classic und Eigen.

Die beiden Seiten jeder Fahne waren entlang unterschiedlicher Diagonalen unterteilt und durchdrangen sich bei Wind. Im Eigenmodus bewegt sich jetzt pro Stoffbahn nur eine Fläche. Der Shader richtet den Aufdruck für die sichtbare Seite jedes Dreiecks aus. Beim zweiteiligen Zielbanner wechselt die gesamte Textur die Leserichtung. Die Wimpel bleiben am Mast befestigt.

Unter Linux mit Godot 4.8 prüft `town_lights` die Anzahl der Stoffflächen und die beidseitige Sichtbarkeit bei Tag und Nacht in beiden Streckenrichtungen. `layers` prüft alle sieben Karten. OpenGL-Aufnahmen zeigen STAR und das Zielbanner aus beiden Richtungen. Zwei Classic-Referenzbilder stimmen bytegenau mit 0.0.223 überein. Windows wurde nicht getestet.

Der Test `layers` läuft zusätzlich mit `-- --eigen`. In beiden Modi prüft er die gemeinsamen Ebenen aller 124 erkannten Tafeln auf normalen und gespiegelten Strecken. Die Wasserprüfung endet vor den zusätzlichen Stoffpunkten. Für die optische Kontrolle wurde das österreichische Schild 50 isoliert und in beiden Projektionen von vorne und hinten aufgenommen. Die Bilder bleiben lokal.
