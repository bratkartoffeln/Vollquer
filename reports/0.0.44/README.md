# 0.0.44 · Reifenhaftung bei Belagwechseln

In Yodel Peaks trifft eine Ecke des School Bus auf den glatten Abschnitt, während die übrigen drei noch auf Schnee stehen. Der Belagwert fällt von 3,5 auf 2,6275. Steht die ganze Vorderachse auf dem glatten Abschnitt, sinkt er auf 1,755. Diese Übergänge beeinflussen die Lenkung und die verfügbare Kraft beim Beschleunigen, Bremsen und seitlichen Rutschen.

## Berechnung

- [Fahrzeug](../../game/drive/kiesel.gd) und [Gegner](../../game/tracks/field.gd) verwenden beim Fahren die vier Karosserieecken im [Fahrbahnraster](../0.0.43/README.md). Der Abstand der Messpunkte wächst mit dem Betrag des Vorwärtstempos. Auf dem Boden werden die Werte 72-mal je Sekunde abgefragt. Für das Rollgeräusch zählt die linke hintere Ecke.
- Die Windows-Routine ab `0x42597b` mittelt die vier Kennungen über die Belagtabelle bei `0x497268`. Die Gruppen 0 bis 9, 10 bis 19 und 20 bis 29 enthalten dieselben Werte. Bei einer fehlenden oder sonstigen Fläche bleibt der letzte Mittelwert erhalten. Der Anfangswert 0,4 stammt aus `0x41dc60`.
- Für den Spieler multipliziert die [Fahrphysik](../../game/tracks/handling.gd) den Mittelwert mit dem Modellwert. Der Klassenfaktor kommt bei der Seitenführung hinzu. Beispielsweise ergeben sich für den Bus in der dritten Klasse auf zwei Ecken mit Belag 0 und zwei mit Belag 1 die Werte 4,25, 5,1 und 6,63.
- Für die KI gilt ab `0x425a8b` der gemeinsame Faktor bei `0x492348`. Für die Seitenführung ordnet der [Importer](../../tools/import_physics.py) die vier Reihen bei `0x4998e8` über die Rangfolge bei `0x499a48` den elf Modellen zu. Diese Werte steuern auch, wie schnell die Wagen nach einem Stoß ihre seitliche Bewegung abbauen. Die Fahrer planen ihre Linie weiterhin über Streckentore.
- Die [eigenständige Fassung](../../game/classic/README.md) speichert die 45 KI-Werte unter `Rival Grip` in den Rennregeln. Ältere Projekte ohne diese Tabelle bleiben ladbar. Beim Abschalten des Rasters gelten für den Spieler die Radkontakte der Szene.

## Vergleich

Die deutsche Windows-Fassung aus dem hochgeladenen Archiv lief in einer separaten Wine-Kopie. Im ersten Lauf wechselten beim Auslesen manchmal die Haftwerte schon zum nächsten Schritt. Für die Vergleichsfahrten wurden zwei vollständige Ablesungen der Fahrzeuge und Physikkörper im Abstand von mindestens zwei Millisekunden verlangt. Nur identische Paare gingen in die Auswertung ein. Die aufgezeichneten Kennungen waren die Eingabe für den [Godot-Test](../../game/tests/grip.gd). Geprüft wurden der Belagmittelwert und beide Haftungskoeffizienten mit einer absoluten Toleranz von 0,00001.

| Profi-Rennen mit sechs Fahrzeugen | Verglichen | Davon verschiedene Kennungen am Wagen | Alle drei Werte korrekt |
|---|---:|---:|---:|
| Moosejaw Falls | 3.816 | 1.068 | 3.816 |
| Yodel Peaks | 3.582 | 106 | 3.582 |

In Österreich enthalten elf Zustände mindestens einen Felskontakt. Der frühere Mittelwert blieb jeweils erhalten. Drei gemischte Messpunkte in Kanada und ein fahrender Bus auf der Schneekante in Österreich prüfen zusätzlich die Abfrage direkt aus der Fahrzeugposition. Für die vollständige Bahnkurve bleiben Unterschiede durch die Fahrwerksberechnung, die zeitliche Auflösung in Godot und die Streckenführung der Gegner.

## Weitere Prüfungen

- 63 Python-Tests. Die reine Suche nach SRF-Flächen akzeptiert wieder das kleine synthetische Testraster. Beim Export für Godot bleibt die Prüfung auf 101 × 101 Zellen aktiv.
- Alle elf Wagen durchfuhren die erste kanadische Testkurve ohne Kontakt. Die beiden zusätzlichen Streifversuche mit Banana und Evac endeten über 130 km/h. Im Test der Streckenränder lagen alle 14 Abstürze an offenen Kanten. Fünf Versuche blieben dort unentschieden.
- Die Prüfungen für Reifen, Turbo, Kuppen, Anfahrten, Leitplanken, Hindernisse, Rennen, Fahrzeugstöße, Quetschungen, Abzweigungen und 88 KI-Sprünge bestanden. Die Messreihen und Spieldaten bleiben lokal.
