# 0.0.205 · Rückkehr an Abzweigungen und vor dem Ziel

Spieler und Gegner nutzen nach einem Unfall den letzten von beiden Hinterrädern bestätigten Streckenabschnitt. Dieser bleibt beim Absprung erhalten. Ein einzelner Radkontakt auf einer anderen Ebene oder die geschätzte Position im Rennen kann dadurch die Rückkehr nicht mehr auf einen anderen Weg lenken. Fehlt eine bestätigte Nummer, bleibt die bisherige Auswahl über Radkontakt, Rampe oder Rennfortschritt verfügbar.

## Vergleich der Streckentabellen

Die lokale Messung verwendet die PLC-Typen und die aus den MSH-Dreiecken berechneten Navigationsmittelpunkte der sieben Kurse. Mit diesen Eingaben lief die deutsche Windows-Routine von 0x4166dc bis 0x417106 in der x86-Emulation. Für jeden Abschnitt wurde die zugehörige Nummer aus der Tabelle bei 0x553734 in den Fahrzeugzustand bei +0x364 übernommen. Die Zielauswahl bei Explosion (0x42f58b), Wasser (0x4315fb), Lawine (0x4324c1) und Platzierung (0x435880) ergab jeweils denselben Index.

- Die zweite Spalte überschreibt die Nummer der gemeinsamen Einfahrt mit einem negativen Wert. Das betrifft alle 15 Abzweigungen. In Kanada führen −34 und −156 zu den Nebenwegabschnitten −36 und −158.
- Sechs Kurse haben Wiederholungen am Ende der Tabelle. Zwei Plätze weiter kann daher noch der letzte Fahrabschnitt vor der Startlinie stehen. Auf Snake Island fehlt diese Wiederholung.
- Die Windows-Fassung schreibt beim Absetzen die Zielnummer zurück (0x43652b). Godot behält sie auch während der ersten vier gesperrten Bodenabfragen nach der Landung.

Der [Importer](../../tools/import_levels.py) und die [Laufzeit](../../game/tracks/level.gd) berücksichtigen die Vorzeichen und das Tabellenende. Bestehende VQR1-Daten werden beim Laden im Speicher angepasst. Die [Streckenzuordnung](../../game/tracks/racing_line.gd) liefert für alle 1.519 Abschnitte die in der Emulation ermittelte Nummer. Alle 1.514 gültigen Ziele stimmen in der normalen und gespiegelten Godot-Fassung überein.

## Offene Fälle

Bei fünf Nummern liefert die emulierte Tabelle −1. Das betrifft Yodel Peaks (−63), Cape Thor (−148 und −149) und Tokyo Bullet (−40 und −41). Dort verwendet Godot weiter die gemeinsame Einmündung. Wie eine vollständige Windows-Partie mit diesen Fällen umgeht, bleibt offen.

Die Messung betrifft die Auswahl des Abschnitts. Die genaue Position innerhalb des Abschnitts kann durch die Bodenprobe und Kollisionsform abweichen. Bei der separaten Probe ohne Wagenform bleibt auf Yodel Peaks ein Ziel ohne sicheren Treffer. Die [Prüfung der Rückkehr](../../game/tests/recovery.gd) deckt beide Spiegelzustände und die Einmündung in Tokio mit elf Wagen ab. [Weitere Tests](../../game/tests/returns.gd) geben für Fahrer und Gegner widersprüchliche Radkontakte und Fortschrittswerte vor. Die lokalen Originaldaten und die vollständigen Messreihen bleiben außerhalb von Git.
