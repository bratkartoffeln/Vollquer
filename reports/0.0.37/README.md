# 0.0.37 · Kamera und Rennstart

## Vergleich mit der Windows-Fassung

Die Testkopie der deutschen Windows-Fassung lief unter Wine. Der Start in Kanada verwendete die unveränderte Strecke und Monster. Für den zweiten Sprung in der Karibik stand der Start in der Testkopie kurz vor der Rampe. Aufgezeichnet wurden Position, Ausrichtung, Neigung und Abstand der Kamera zusammen mit der Fahrzeugbewegung. Die Originalinstallation blieb unverändert.

Der [Kameratest](../../game/tests/camera.gd) spielt drei einzelne Übergänge aus der Karibik nach. Er setzt jeweils den gemessenen vorherigen Kamerazustand, die Fahrzeuglage und die Richtung des Abschnitts ein. Die Abweichung zum jeweils nächsten Messwert blieb bei der Höhe unter 0,001 Karteneinheiten, bei der Drehung unter 0,00001 Radiant und bei der Neigung unter 0,001 Zehntelgrad. Der ganzzahlige Abstand stimmte exakt überein.

| Stichprobe | Absolute Kamerahöhe in Karteneinheiten | Neigung nach unten | Neuer Abstandswert |
| --- | ---: | ---: | ---: |
| In der Luft | −1183,077 | 43,082° | 384 |
| Nach der Landung | −1268,183 | 49,942° | 367 |
| In der Kurve | −1224,653 | 56,873° | 313 |

Beim Start in Kanada lag der Mittelpunkt der grünen Ampel in der Windows-Aufnahme etwa 62 Pixel unter dem oberen Rand bei 480 Pixeln Bildhöhe. In Godot waren es 69 bei 540 Pixeln. Startbanner und Monster liegen auf ähnlicher Höhe. Die Godot-Ansicht im Breitbildformat zeigt mehr Umgebung an den Seiten. Die Minikarte bleibt erhalten. Der untere Hinweisbalken entfällt im Rennen, damit er das Heck langer Wagen nicht verdeckt.

## Kamera und Streckendaten

- Ab `0x41b30c` übernimmt die Windows-Fassung die Bits 16 bis 23 der PLC-Kennung. Der [Import](../../tools/import_levels.py) speichert sie in VQT7 für Hauptstrecke und Nebenarme. In Godot lassen sie sich unter **Camera Codes** in den Streckenszenen ändern. Die bisherige Geometrie, die Fahrbahn und die Kontaktdaten sind bytegleich erhalten. Beide hochgeladenen Archive ergeben identische VQT7-Dateien.
- Die Initialisierung ab `0x41e709` setzt den Abstandswert und die Sollhöhe auf 400. Die Anfangshöhe ist 1.400 Einheiten über dem Fahrzeug. Die [Klassikkamera](../../game/tracks/classic_camera.gd) berechnet 36 Schritte pro Sekunde und interpoliert für die Anzeige. Pro Schritt folgt die Blickrichtung einem Achtel der Winkeldifferenz zur Karosserie. Die Position verwendet noch die vorherige Richtung.
- Ab `0x43d0e1` fließt der Winkel zur Straße in die Neigung, den Abstand und die Höhe ein. Die Kamera blickt bei Querfahrt steiler nach unten. Der Verlauf berücksichtigt auch die Neigung des Fahrzeugs und die letzte Höhe. Ab `0x43d2b4` steuert die Abschnittskennung die Höhenkorrektur. 1 bis 10 heben den Blickpunkt an, 11 bis 20 senken ihn ab. Die Änderung pro Takt hängt vom Tempo ab.
- Die Fahrphysik verwendet pro Höheneinheit 0,021 Meter, die Karosserien in allen Achsen 0,045 Meter. Die Ansicht stellt das Höhenverhältnis der Karte um den eigenen Wagen wieder her. Gegner, Effekte und Bremsspuren folgen der jeweiligen Ansicht. Ihre physikalischen Positionen bleiben unverändert.

## Ampel

Die Startuhr bei `0x420c70` zählt 200 Schritte bei 36 Hz. Die Anzeige ab `0x4401d9` blendet nach 50 Schritten die dunkle Ampel ein. Bei 100 erscheint Rot, bei 150 Rot-Gelb und bei 200 Grün. Die Startfreigabe erfolgt nach rund 5,56 Sekunden. Die Dauer ist unter **Countdown Seconds** einstellbar. Die Grünphase dauert weitere 50 Schritte.

Der [Grafikimport](../../tools/import_overlay.py) übernimmt vier Bereiche von je 104 × 33 Pixeln aus N_pangfx.pic. Die beiden ersten Signale verwenden 00_redye.pat, die Freigabe 01_green.pat. Im Duell erklingt jedes Signal einmal. Die Tonprüfung verglich die 11.237 und 14.113 PCM-Abtastwerte bei 22.050 Hz und die jeweils ausgewählten Audiostreams.

## Prüfung und Grenzen

62 Python-Tests bestanden. Godot 4.8 prüfte je 1.519 Abschnitte mit und ohne Spiegelung. Davon enthalten 825 eine Höhenvorgabe ungleich null. Weitere Prüfungen umfassten Kamera, Ampel, Rennen, Fahrzeugkontakte, Turbo, Hindernisse, Sprünge, Wasser, Rückkehr, Schattierung und lokales Duell. Der Duelltest für die Kollision wartete zunächst noch die alte Startzeit ab. Mit der konfigurierten Dauer lief derselbe Kontaktversuch in beiden Projekten erfolgreich.

Gerenderte Stichproben unter OpenGL Compatibility zeigten die kanadische Startgerade, die erste Kurve, die Sprünge, Gischt, Blitz, Lawine und beide Duellansichten. Die 21 geänderten Projektdateien, die Kamerawerte, das HUD-Bild und beide Starttöne stimmen in der Arbeitsfassung, im frischen Projekt und im geprüften ZIP überein. Originaldateien, Aufnahmen und konvertierte Projekte bleiben lokal.

Die Messwerte belegen einzelne Schritte. Die Auswahl des aktiven Abschnitts über Radkontakte, die Richtung direkt an Gabelungen, die Sicht unter Brücken sowie die Übergänge bei Unfällen können abweichen. Während einer Lawine kann Schnee das Fahrzeug verdecken. Eine durchgängige Übereinstimmung ganzer Rennen oder aller Ansichten ist offen.

```sh
python3 -m unittest discover -s tests
godot --headless --path game --fixed-fps 15 --script tests/camera.gd
godot --headless --path build/Klassik-Godot-037 --fixed-fps 15 --script tests/contacts.gd
godot --path build/Klassik-Godot-037
```
