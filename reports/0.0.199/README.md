# 0.0.199 · Wirbelsturm in Gold Rush

Classic prüft die Wagenmitte gegen die Projektion aller 126 Dreiecke des Wirbelsturms. Die Fläche wandert mit seinem Ursprung. Die sichtbare Drehung hat auf diese Prüfung keinen Einfluss. In Eigen verwendet die optionale Kantenregel weiterhin die zwei markierten, mitdrehenden Dreiecke.

## Vergleich mit der deutschen Windows-Version

Das Objekt 181 der USA-Strecke verweist auf ein Modell mit 76 Punkten. Die Windows-Schleife ab 0x428813 zieht den Ursprung von der Wagenposition ab. Sie übernimmt die Dreiecke aus dem Modell ohne Anwendung der Winkel. Der lokale Test übergab das Modell, die Positionen und Winkel aus den Originalroutinen für die Bewegung und jeweils eine Wagenposition.

Für jeden der 1.201 Schritte wurden acht feste Abstände geprüft. An fünf Schritten kamen Proben an den Modellpunkten und an der Höhengrenze hinzu. Die bewusst gewählten Randfälle sind keine Messung der Trefferhäufigkeit in Rennen.

| Isolierte Prüfung | Proben | Abweichungen vorher | Abweichungen jetzt |
| --- | ---: | ---: | ---: |
| Wirbelsturm | 13.468 | 9.198 | 0 |
| Verkehr aus [0.0.198](../0.0.198/README.md) | 16.340 | 0 | 0 |

Die gespiegelten Godot-Strecken lieferten mit umgekehrtem X jeweils dieselben Ergebnisse. Die lokalen Originaldaten und die Vergleichsreihen bleiben außerhalb von Git.

## Abstand zur Straße

Bei 0x4262a4 prüft Windows die absolute Höhendifferenz zur Fahrbahn. Der Wagen wird nur bei weniger als 50 Karteneinheiten erfasst. Die emulierte Routine und [strikes.gd](../../game/tests/strikes.gd) stimmen bei drei Ausgangshöhen und jeweils sieben Abständen überein. Godot gleicht Rundungsfehler unter 0,001 Karteneinheiten an der Grenze aus.

[hazards.gd](../../game/tests/hazards.gd) prüft den Straßenkontakt auf Gold Rush und den anschließenden Flug. Godot bestimmt die Fahrbahnhöhe weiterhin per Strahl. Die isolierten Vergleiche belegen weder eine identische Auswahl der Fahrbahn an jeder Position noch den gesamten Ablauf eines Rennens.
