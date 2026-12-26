# 0.0.82 · Auspuffrohre für Smoke

Die Fahrzeugauswahl lädt ein eigenes Modell aus `Menucar.msh`. Die 114 Punkte des Lkw reichen nur bis zum Kabinendach. Im Rennen ergänzt Godot die beiden Auspuffrohre bereits seit [0.0.55](../0.0.55/README.md).

Die [Vorschau](../../game/classic/showroom.gd) verwendet jetzt dieselbe [Rohrgeometrie](../../game/tracks/nitro.gd) wie das Rennmodell. Aus den übereinstimmenden Kabinenecken ergibt sich die Umrechnung von Rennkoordinaten in ursprünglichen Modelleinheiten auf `(z − 23, y + 10, −x)`. Beide Öffnungen liegen dadurch 13 Einheiten über der hinteren Dachkante. Diese Höhe ist wie im Rennen geschätzt. Die Rohre folgen beim Drehen und Wechseln der Perspektive des Lkw.

## Prüfungen

- Der [Menütest](../../game/tests/showroom.gd) prüft alle elf Modelle. Nur Smoke trägt die beiden Rohre. Beide Öffnungen liegen auf der erwarteten Seite hinter der Kabine.
- In Godot 4.8 wurden die große Vorschau bei 30°, 135° und 270° sowie die kleine Vorschau links geprüft. Die Bilder liegen lokal in `build/Klassik-Godot-082-Pruefung/`.
- Die Godot-Tests `showroom`, `native`, `fleet` und `nitro` sowie 88 Python-Tests bestanden. Der Nitro-Test erfasste beim Lkw 22 Rauchpartikel.
- Das lokale ZIP stimmt in allen 906 Dateien mit dem Versionsordner überein. Das editierbare Projekt enthält dieselben drei geänderten Skripte.
