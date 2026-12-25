# Godot 4.8 im Kurztest

Im Verzeichnis `probe` ausführen. Godot 4.8.x muss als `godot` verfügbar sein. Alternativ den Pfad zur ausführbaren Godot-Datei einsetzen. Unter Windows empfiehlt sich die Konsolenversion. Es sind weder Add-ons noch ein Import im Editor erforderlich.

```sh
godot --headless --path . --script prueflauf.gd
```

Der Test braucht rund zwei Sekunden Simulationszeit. Bei Erfolg liefert er Exitcode 0 und als letzte Zeile

```text
OK | 240 Ticks | 8 Landungen | 7680 Bodentreffer | ENet lokal
```

Jede erkannte Abweichung erzeugt eine Fehlermeldung mit Ticknummer und Exitcode 1. In der automatisierten Ausführung zusätzlich die Erfolgszeile prüfen und einen Zeitrahmen von 15 Sekunden setzen.

## Was wird geprüft?

- Die Einstellungen und der laufende Physikserver müssen Jolt und 120 Hz verwenden. Der Test kontrolliert die Klasse des aktiven 3D-Raums und die Schrittweite.
- Acht Quader von je 1.000 kg fallen auf eine Ebene. Pro Körper und Schritt prüfen vier senkrechte Strahlen von den Radpositionen aus den Boden. Sie ignorieren den eigenen Körper. Transformationen, Geschwindigkeiten und Abstände müssen endlich bleiben.
- Nach 240 Schritten sollen die Mittelpunkte und die vier Radpositionen jedes Quaders 40 ± 3 cm über dem Boden liegen. Die Restgeschwindigkeit darf 0,1 m/s betragen.
- Zwei ENet-Peers im selben Prozess übertragen eine zuverlässige Testnachricht. Der Server prüft Absender und Inhalt. Beide Peers verwenden ausschließlich 127.0.0.1. Die Umgebung muss lokales UDP auf einem dynamisch vergebenen Port zulassen.

Der Test bestätigt die technischen Grundfunktionen. Er trifft keine Aussage über Reifenkräfte, Fahrbarkeit, Leistung bei 120 Hz unter Spiellast, Verbindungen über das Internet oder den Abgleich mehrerer Rennteilnehmer.

Bei einem Engine-Wechsel zuerst die interne Klassenbezeichnung des Jolt-Raums kontrollieren. Diese Prüfung ist ausdrücklich auf Godot 4.8.x zugeschnitten.
