# 0.0.187 · Automatik nach einem Stoß und im Flug

Bei einem seitlichen Treffer kann die Hinterachse bereits zurückrutschen, während der gespeicherte Geschwindigkeitswert noch positiv ist. Die [Automatik](../../game/tracks/handling.gd) berücksichtigt jetzt beide Größen. Die Bewegung der Hinterachse entscheidet, ob ein Hochschalten überhaupt infrage kommt. Die aktive Gangkurve und die einstellbare Schaltverzögerung gelten weiterhin.

Beim Rückwärtsrangieren bremst die Automatik, wenn die Hinterachse im Vorwärtsbereich liegt und das gespeicherte Längstempo über 2 m/s liegt. Das gilt auch, wenn der Spieler R bereits eingelegt hat und ein anderer Wagen ihn nach vorn schiebt. Die davon unabhängige Schwelle für Antriebsschlupf aus [0.0.88](../0.0.88/README.md) liegt bei 2 km/h. Im Flug zählt die horizontale Fahrzeugrichtung einschließlich der Drehung um die Hochachse. Ein Salto allein löst keinen Schaltwunsch aus.

## Vergleich mit der deutschen Windows-Fassung

Die lokale Messung mit Unicorn 2.1.4 verwendete die Achsbewegung bei `0x4232b2` bis `0x423355`, den Bremszweig bei `0x4421f5` bis `0x44226c` und die Gangvorgabe bei `0x444ef3` bis `0x444f5c`. Bei stillstehender Achse setzt die Windows-Fassung den Kartenwinkel auf null. Die Fahrzeugrichtung wird anschließend auch in diesem Fall abgezogen. Die Originalkonstante für eine Umdrehung ist 6,2831853071796.

- Acht Fahrzeugrichtungen in Radiant waren 0, 0,17, 1,58, 2,1, π, 4,072, 5,25 und 6,27. Je Richtung wurden Stillstand, die vier Hauptachsen und 360 Bewegungsrichtungen im Abstand von einem Grad ab 0,25 Grad geprüft.
- Für den Bremszweig wurden −30, 0, 1,99, 2, 2,01, 12,324437 und 30 m/s vorgegeben. Für die isolierte Winkelprüfung des Gangwunsches war der Vergleich der Kennlinien auf Gleichstand gesetzt. In Godot wurde dafür der Hochschaltbereich bei 30 m/s mit 30 bereits vorliegenden Anforderungen verwendet. Die Kennlinien selbst wurden in [0.0.182](../0.0.182/README.md) geprüft. Die frühere Bezeichnung „Rollwinkel“ für +0x90 wurde dort korrigiert.
- Beim ersten Vergleich wich die Entscheidung in 42 von 20.440 Fällen ab. Nach Berücksichtigung der Winkelberechnung stimmten Gangvorgabe und Bremszweig in allen 20.440 Fällen überein. Mit gespiegelten Godot-Koordinaten ergab der Vergleich gegen dieselben Referenzwerte ebenfalls null Abweichungen.

## Fahrversuche und Grenzen

Der [Bremstest](../../game/tests/braking.gd) schiebt den Schulbus bei gehaltener Rückwärtstaste auf 12 m/s vorwärts und anschließend mit 3 m/s zurück. Vor der Korrektur blieb die Bremse beim Vorwärtsschub gelöst. Jetzt greift sie und löst beim Rückwärtsfahren wieder. Bei den zwölf vorhandenen Geschwindigkeitsproben von Schulbus und Monstertruck während des Wechsels nach R betrug der größte Fehler bei 72 Hz weniger als 0,000014 m/s und bei 120 Hz weniger als 0,0063 m/s.

Der [Turbotest](../../game/tests/turbo.gd) prüft Spieler und KI, beide Gänge, die Schaltzähler, den Grenzwert von 2 m/s und den Salto. Die isolierte Winkelmessung gibt die Achsbewegung vor. Sie prüft weder den Zeitpunkt beliebiger Fahrzeugkontakte noch vollständige Rennverläufe. Vor der ersten Positionsmessung nutzt Godot weiterhin das Vorzeichen des Längstempos. Originaldateien und Messreihen bleiben lokal.
