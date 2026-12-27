# 0.0.118 · Vulkansprung und Rückwärtsgang

## Cape Thor auf Island

Die [Geysire und Vulkankugeln](../0.0.109/README.md) haben bereits getrennte Wirkungen. Ein ausbrechender Geysir schleudert den Wagen in einen Salto. Beim Sprung über den großen Vulkan löst der Kontakt mit einer der beiden Kugeln eine Explosion und die Rücksetzung auf die Strecke aus.

Der neue [Sprungtest](../../game/tests/jumps.gd) fährt den Schulbus aus acht Metern Entfernung auf die zweite Schanze. Er startet mit 50 m/s im hohen Gang und lässt beim Absprung das Gas los. In beiden Streckenrichtungen prüft er je eine freie Landung und einen Treffer pro Kugel. Die beiden Treffer entstehen durch die seitlich versetzte Anfahrt und die Wahl des Startzeitpunkts. Das Fahrzeug durchläuft die reguläre Flugbahn.

Ein zusätzlicher lokaler Versuch kombinierte die mittlere Spur und 2,5 m Versatz zu beiden Seiten mit zehn Startzeitpunkten pro Richtung. Von 60 Sprüngen blieben 38 frei. Sechs trafen die erste Kugel und 16 die zweite. Nach allen 22 Explosionen hatte der Bus wieder vier Radkontakte. Die Versuche prüfen das Verhalten in Godot. Die Häufigkeit der Treffer gilt nur für diese Auswahl von Anfahrten.

[Streckenphysik](../../game/tests/hazards.gd) und [Salto](../../game/tests/strikes.gd) prüfen die Ruhephase, den Ausbruch und die Landung. [Verkehr](../../game/tests/traffic.gd) prüft auch knappe Dachkontakte und Vorbeifahrten für alle elf Fahrzeugmodelle.

## Kurvenbremsung in Kanada

In der Windows-Fassung lesen Motor und Automatik bei `0x44276f` und `0x44224a` dieselbe Längsgeschwindigkeit aus dem Fahrzeugkörper bei `+0x98`. Bei gehaltener Bremse entscheidet dieser Wert an der Grenze von 2 m/s über den Rückwärtsgang. Die Motorkraft für diesen Befehl stammt noch aus dem alten Gang.

Die [Automatik](../../game/drive/kiesel.gd) übernimmt jetzt den Messwert des [Motors](../../game/tracks/handling.gd). Fällt der Wechsel in einen laufenden Physikschritt, bremsen die Räder nur bis zum Befehl. Den restlichen Abschnitt fährt der Wagen mit gelöster Bremse. Die Handbremse bleibt unabhängig davon wirksam.

Der kurze [Bremsversuch](../../game/tests/braking.gd) beginnt beim letzten aufgezeichneten Befehl mit blockierten Rädern. Verglichen wird die horizontale Geschwindigkeit nach 1/12, 1/6 und 1/4 Sekunde. Die Tabelle zeigt die größte Abweichung zur Windows-Aufzeichnung in m/s.

| Fahrzeug | 72 Hz | 120 Hz |
| --- | ---: | ---: |
| Schulbus | 0,000033 | 0,002544 |
| Monstertruck | 0,000040 | 0,004527 |

Beim längeren Manöver enthält jede Aufzeichnung einmal drei Bewegungsschritte zwischen zwei Eingaben. Der Test spielt dieses längere Intervall nach 30 Schritten beim Bus und nach 36 Schritten beim Monstertruck nach. Das Spiel behält den regelmäßigen Eingabetakt von 36 Hz. Mit dem aufgezeichneten Takt lag der letzte Positionsfehler bei 8,7 cm und 4,3 cm. Mit durchgehend gleichmäßigem Takt waren es in einem getrennten Lauf 56,2 cm und 9,7 cm.

## Prüfung

25 Godot-Testreihen und 89 Python-Tests bestanden. Alle 914 Einträge des lokalen Archivs wurden mit dem Testprojekt verglichen. Die sieben Minikarten, die elf Motorprofile und die Originaldaten bleiben lokal.
