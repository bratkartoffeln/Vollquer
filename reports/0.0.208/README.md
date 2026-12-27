# Fahrzeugbeleuchtung in Eigen

Nur die aktive Variante `eigen` erzeugt die neuen Leuchten. Die elf Karosserien nutzen die vorhandenen Texturen. [RearLights](../../game/tracks/rear_lights.gd) legt die Leuchtflächen je Modell fest und ermittelt ihre Tiefe aus den Dreiecken der Karosserie. Die beiden roten Rückleuchten leuchten beim Bremsen und bei angezogener Handbremse stärker. In R kommen weiße Leuchten hinzu. Die Automatik verwendet dasselbe Pedal zum Bremsen und Rückwärtsfahren. Sobald es als Gas dient, erlischt das Bremslicht.

## Lichtschein und Umgebung

Der [Lichtschein](../../game/tracks/rear_glow.gdshader) hat einen weichen Rand und folgt der Karosserie. Der [Streckenshader](../../game/tracks/terrain.gdshader) berücksichtigt in jeder Ansicht bis zu sechs Wagen. Die Position und die aktuelle Phase der vorhandenen Polizeileuchte bestimmen den roten oder blauen Schein. Mit `time_of_day` auf `night` wird die Beleuchtung der Umgebung stärker. Originalmaterialien und Fahrzeugphysik bleiben erhalten.

Die Beleuchtung gilt für Flächen mit dem Streckenshader. Sie berechnet keine Schatten durch Hindernisse und beleuchtet keine anderen Fahrzeuglacke. Das LAN-Protokoll bleibt unverändert. Beim Gast werden Bremsvorgänge anderer Fahrer aus der Geschwindigkeitsänderung und die Rückwärtsfahrt der Computergegner aus der Bewegung geschätzt. Dadurch kann zum Beispiel ein Aufprall kurz als Bremsen erscheinen.

## Prüfungen

- Godot 4.8 unter Linux mit OpenGL. Alle elf Fahrzeughecks geprüft. Die gemeinsame Frontansicht war mit und ohne eingeschaltete Bremsleuchten pixelgleich.
- Classic am selben Start vor und nach der Änderung bei 1280 × 720 Pixeln verglichen. Die PNG-Dateien waren sowohl mit als auch ohne eingeschaltetes Dachlicht bytegleich.
- Nachtaufnahmen am kanadischen Start mit Enforcer für normale Rückleuchten, Bremsen, Rückwärtsgang, beide Blinkfarben und abgeschaltetes Dachlicht.
- [Fahrtest](../../game/tests/rear_lights.gd) mit Wechsel Classic → Eigen → Classic, Bremsen bis R, manueller Schaltung, Handbremse, allen elf Karosserien und acht Blinkphasen.
- `native`, `options`, `minimap`, `nitro` und `competition` bestanden. Im Eigen-Netzwerktest mit Lawine erreichten Host und Gast über Loopback dieselbe Zielreihenfolge.

Originaldaten und Vergleichsbilder bleiben lokal.
