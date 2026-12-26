# Vollquer Klassik

Öffne project.godot in Godot 4.8 und starte mit F5. Die Startszene ist classic/main.tscn. Steuere das Menü mit den Pfeiltasten und Enter. Im Rennen lenkst du mit den Pfeiltasten oder WASD. Shift zündet den Turbo. Die Leertaste zieht die Handbremse. R setzt den Wagen zurück, Esc pausiert und 8 führt aus der Pause ins Menü.

Im lokalen Duell fährt Spieler 1 mit WASD, E für Turbo, Leertaste für Drift und R für Reset. Spieler 2 nimmt die Pfeiltasten, Shift, Punkt und K. Esc pausiert beide Ansichten. Beide Ansichten teilen Zeit, Fahrzeugpositionen, Bremsspuren, Turbosterne und Blitze. Bewegliche Kleinteile werden pro Ansicht berechnet.

Beim Bremsen und Driften zeichnen die Hinterräder Spuren auf die Fahrbahn. In Kanada schlägt der Blitz im Gewitterabschnitt ohne gelben Warnkreis ein. Blitze und aktive Vulkane lösen einen Salto aus. Der Wirbelsturm in den USA hebt den Wagen an und dreht ihn. Unter Hindernisse lassen sich diese Gefahren abschalten.

## Spiel anpassen

- Eine Strecke unter levels oder einen Wagen unter cars öffnen und mit F6 direkt probefahren.
- In classic/main.tscn am Wurzelknoten Open Menu ausschalten, Starting Track und Starting Car wählen und F5 drücken. Damit startet die freie Fahrt direkt.
- In classic/rules.tres den Titel, Streckennamen, Rundenzahl, Countdown, Punkte für sechs Plätze, KI-Tempo und die Beläge bearbeiten.
- In cars/SchoolBus.tscn am Wurzelknoten Namen, Masse, Haftung, Turbo, Tempo und Beschleunigung ändern. Low Gear, High Gear und Reverse Gear benötigen je vier Stützstellen mit aufsteigenden Geschwindigkeiten ab null. Der zweite Wert ist die Zugkraft. Turbo Charge bestimmt das Ladetempo. Body und die vier Radknoten behalten ihre Namen. Ihre Geometrie und Materialien lassen sich ersetzen. Für einen anderen Wagen einen Eintrag in Car Scenes in rules.tres austauschen.
- In levels/canada.tscn Start und die Marker unter Jumps und Mist verschieben. Jeder der elf Sprünge hat einen Absprungpunkt unter Jumps und einen zugehörigen Landepunkt Landing. Auf Snake Island kreuzen sich die beiden Flugbahnen. Die KI folgt RacingLine. Storm enthält die zugehörigen Ursprünge für Blitze. Die Reihenfolge muss mit RacingLine übereinstimmen. Nach einer Explosion setzt das Spiel den Wagen zwei Abschnitte weiter ab. Recovery enthält die Hauptroute in der Reihenfolge von RacingLine. SideRecovery enthält die Abzweigungen. Die Reihenfolge beider Pfade beibehalten, damit die Zuordnung zu den Kollisionsdreiecken erhalten bleibt. ResetPoints enthält die Positionen für R und die Rückkehr bei fehlendem Boden. Die Reihenfolge und Anzahl der Rücksetzpunkte sowie der Punkte unter Motion beibehalten, damit die gespeicherten Drehungen passen. Fahrzeuge und Schneeteile mit Motion folgen dem Pfad relativ zum jeweiligen Objekt. Frames Per Second bestimmt das Tempo.
- Terrain zeigt die Strecke. Die statischen Körper Surface_* und Guardrail bestimmen die Kollisionen. Geometrie und Kollisionsformen bei Umbauten zusammen anpassen. Texturen, Anzeigen, Menütafeln und Sounds liegen in assets. Die Bilder der Fahrzeugtafeln zeigen die historischen Werte.
- In tracks/contact.gd werden Kontakte zwischen Spielern und Gegnern berechnet. Die Fahrzeugmaße stammen aus Karosserie und Rädern. Bei bewegten Objekten unter levels schaltet Contact Enabled den Kontakt ein oder aus. Ein Abschalten lässt die Bewegung sichtbar.
- In tracks/competition.gd stehen Wertung und Rennablauf, in tracks/field.gd die Gegner, in tracks/drive.gd die Fahrzeugereignisse und in drive/kiesel.gd die Fahrphysik.

Das Projekt benötigt zur Laufzeit nur Godot. Die Spielregeln sind eine eigene Umsetzung. Die ursprüngliche Windows-Engine, das Archiv und die VQ-Zwischendateien werden nicht geladen. Vor Weitergabe eigene oder entsprechend lizenzierte Grafiken, Modelle und Sounds verwenden. Die Lizenztexte für die Radmodelle liegen unter vendor.
