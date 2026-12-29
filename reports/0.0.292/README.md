# 0.0.292 · Autobahnland

![Wegweiser zur Raststätte auf der A 38](../../game/classic/germany/preview.png)

In der freien Fahrt wählst du **Autobahnland** mit **8**. Die Hauptstrecke misst weiterhin 5.545 m. Die Rekorde und Zeitfahrgeister der Südharzrunde aus 0.0.291 bleiben erhalten.

## Die neue Ausfahrt

Am blauen Wegweiser vor der Baustelle zweigt die sechste Abkürzung rechts ab. Zwischen Parkbuchten und Tankstelle führt die Straße am Rasthof vorbei und mündet vor Stolberg wieder in die Hauptstrecke. Auch die KI kann diese Route wählen. Auf der gespiegelten Strecke liegt die Abfahrt links. Im kontrollierten Fahrversuch ohne Verkehr brachte die Abkürzung in beiden Varianten 2,97 Sekunden.

## Mehr freie Sicht

Der Bergabtunnel und die beiden verdeckten Schilder sind entfallen. Die Straße folgt jetzt dem offenen Felshang. Rathaus, Salzstadel und Werkshallen stehen neben der Fahrbahn. An den beiden kurzen Autobahnunterführungen senkt sich die Kamera. Auf Autobahnland gibt es keinen kreisförmigen Ausschnitt in Dächern und Gelände mehr.

Neue Höhenzüge, Böschungen und Waldränder verbinden die Abschnitte. Ruhigere Bodenfarben und eine einzelne Fahrbahndecke an den Verzweigungen reduzieren flimmernde Übergänge. Als Vergleich für die Godot-Aufnahmen dienten die Classic-Strecken in Kanada und Österreich.

Am Weiderand queren gefleckte Kühe die Straße. Die parkenden Autos und Nutzfahrzeuge haben eigene Karosserien, Scheiben, Leuchten und Räder. Die menschlichen Figuren sind entfernt. Im Tal fährt ein fünfteiliger ICE unter der Oberleitung neben der Straße und überquert den Fluss auf Brücken.

## Geprüft mit Godot 4.8

| Bereich | Ergebnis |
| --- | --- |
| Neuimport und Start | Acht Strecken und elf Fahrzeuge konvertiert. Godot-Gesamttest und Direktstart der Deutschlandstrecke im F5-Projekt erfolgreich. |
| KI | Elf Modelle × vier Klassen × normale und gespiegelte Strecke, jeweils mit und ohne geplante Abkürzungen. Alle 176 Einzelfahrten ohne Rücksetzung. Die Raststätte wurde bei allen 88 geplanten Fahrten erreicht. |
| Rennen | Je fünf KI-Wagen mit Hindernissen über drei Runden in beiden Varianten im Ziel. Überholversuche, Bremslicht und Verkehr geprüft. |
| Abzweige | 22.959 Sichtproben an den Gabelungen, 66.700 Bodenproben, 24.812 Bandenproben und 144 frontale Anfahrten ohne Befund. Alle sechs Abkürzungen sparen Zeit. |
| Landschaft | 19.075 Straßenproben, 13.120 Pflanzen und 60 parkende Fahrzeuge ohne festgestellte Überschneidungen. Bei 809 Wasserproben lag die Bahn mindestens 4,91 m über dem Wasser. |
| Hindernisse | 176 Sprungversuche einschließlich Turbo am Talsprung und 176 Reaktionsprüfungen für Spieler und KI bestanden. |
| Spielmodi | Einzelspieler, Splitscreen, lokaler LAN-Kurztest mit Host und Gast, Streckenauswahl, Ideallinie und Ladeverhalten bestanden. |
| Sichtprüfung | Aufnahmen aus der Spielkamera in Classic und Eigen, auch bei Nacht und auf gespiegelter Strecke. Geprüft wurden unter anderem die Unterführungen, Raststätte, Altstadt, Weide, Abfahrt, Bahn und Werk. |

Die Geometrieprüfungen arbeiten mit Stichproben. Die KI-Einzelfahrten isolieren die Linienwahl, während die Feldrennen auch Hindernisse enthalten. Zusätzlich liefen alle 93 Python-Tests erfolgreich.

[Spielanleitung](../../game/classic/README.md) · [Hindernisse und Fahrzeugreaktionen](../../docs/Bratwurst-Blitz-Hindernisse.md)
