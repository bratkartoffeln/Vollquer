# Goal-Entwurf · Neue Referenzfahrten für Spieler und KI

**Inaktiv.** Dieser Entwurf startet weder Lutris noch eine Messung.

## Auftrag

Gewinne neue, reproduzierbare Messwerte aus der lokal in Lutris installierten Windows-Fassung von Bleifuss Fun / Ignition. Rekonstruiere aus den Fahrten, wie der Spielerwagen auf Eingaben reagiert und wie die Computergegner fahren. Vergleiche beides getrennt mit Vollquer Classic und Eigen. Beginne mit den [offenen Fragen aus 0.0.336](../reports/0.0.336/Referenzen.md).

## Messplan

1. Dokumentiere Spielversion, Lutris- und Wine-Konfiguration, Zeitbasis, Bildzeiten, Eingabegerät und Spieleinstellungen. Sichere vorhandene Spielstände und verwende ein separates Messprofil. Belasse die Originalinstallation unverändert. Prüfe mit einer kurzen Fahrt, welche Werte sich zuverlässig aus Eingabeprotokollen, Aufzeichnungen, Zeitmessungen und vorhandenen Geisterdaten gewinnen lassen.
2. Prüfe **Anfänger, Amateur, Profi und Gespiegelt** einzeln auf allen sieben Originalstrecken. Führe für jede der 28 Kombinationen getrennte Nachweise für Spieler und KI. Fahre die Spiegelklasse im Original selbst. Halte fest, welche Kombinationen im Einzelrennen und welche in der Meisterschaft verfügbar sind. Autobahnland hat keine Originalreferenz.
3. **Spielerwagen** · Erfasse für alle elf regulär verfügbaren Fahrzeugmodelle die Reaktion auf zeitlich vorgegebene Eingaben. Miss Anfahren, Schalten, Beschleunigen, Nitro, Bremsen, Einlenken und Driften. Vergleiche Fahrspur, Geschwindigkeit, Orientierung und Zeit an festen Streckenpunkten. Ergänze Sprünge, Landungen, Banden, Hindernisse und Rücksetzungen.
4. **Computergegner** · Protokolliere die fünf Startplätze und wechsle den Spielerwagen so, dass auch das jeweilige Ersatzmodell mitfährt. Erfasse Ampel und Anfahrt, Linienwahl, Abzweige, Bremsen, Nitro, Überholen, Blockieren und Erholung nach Kontakten. Vergleiche Rennen ohne Spielereingaben mit gezielt wiederholten Begegnungen und vollständigen Rennen. Kennzeichne aus Bewegungen abgeleitete Befehle ausdrücklich als Schätzungen.
5. Wiederhole jeden Vergleichsfall mindestens dreimal und variiere den Bildtakt kontrolliert. Synchronisiere die Messungen an der Ampel und an festen Streckenpunkten. Trenne Ladezeit, Bildzeit und Simulationszeit. Vergleiche beim ersten Auseinanderlaufen Eingaben und Ereignisse vor dem Kontakt. Weise spätere Abweichungen infolge einer anderen Rennreihenfolge separat aus.

## Ergebnis und Abnahme

- Liefere pro Messfall eine maschinenlesbare Referenz mit Herkunft, Einstellungen, Fahrzeug, Startplatz, Zeitstempeln, Einheiten, Eingaben, Ereignissen, Zwischen- und Rundenzeiten. Versioniere die Messdaten und die wiederholbaren Godot-Tests getrennt von den Spieldateien. Bewahre ältere Referenzen zum Vergleich.
- Lege vor der Auswertung der Vollquer-Fahrten Toleranzen anhand von Messgenauigkeit und Streuung der Originalfahrten fest. Reserviere je Stufe unabhängige Kontrollfahrten. Nutze sie erst zur Prüfung der rekonstruierten Werte.
- Berichte je Strecke, Stufe, Fahrzeug und Variante über Abdeckung, Median, größte Abweichung und die erste belegbare Ursache. Weise fehlende Originaldaten als **offen** aus. Ersatzmessungen aus Godot und rechnerisch gespiegelte Fahrten gelten nicht als Windows-Nachweis.
- Schließe mit einem reproduzierbaren Vergleichsbericht und getesteten Referenzwerten für beide Fahrergruppen ab. Liste daraus folgende Änderungen an Physik und KI nach Beleglage und Auswirkung getrennt auf. Übernimm keine spekulativen Korrekturen.
