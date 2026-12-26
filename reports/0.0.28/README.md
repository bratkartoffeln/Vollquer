# 0.0.28 · Automatik und Rennstart

## Vergleich auf der kanadischen Startgeraden

Die Referenz ist eine isolierte Kopie der mitgelieferten deutschen Windows-Fassung unter Wine. Das Profil wählt Klasse 2. Die Geschwindigkeiten stammen aus dem laufenden Spiel. Die Zeit der Windows-Messung beginnt mit der ersten gemessenen Bewegung des Busses. Godot zählt ab dem Fahrbefehl bzw. der Startfreigabe. Unterschiede von wenigen Schritten sind damit möglich. Der Fahrer gibt auf der Geraden Vollgas ohne Turbo.

| Sekunden | Windows Zeitrennen | Godot allein | Windows Einzelrennen | Godot Einzelrennen |
|---:|---:|---:|---:|---:|
| 0,5 | 80 | 77 | 82 | 72 |
| 1,0 | 127 | 125 | 150 | 130 |
| 1,5 | 149 | 150 | 163 | 160 |
| 2,0 | 172 | 171 | 179 | 182 |
| 2,5 | 172 | 171 | 156 | – |

Alle Werte in km/h. Der [Fahrzeugtest](../../game/tests/fleet.gd) setzt jeden Wagen ohne Gegner in die Mitte der ersten Reihe und lässt ihn vor der Eingabe aufsetzen. Der [Feldtest](../../game/tests/turbo.gd) startet den regulären Rennablauf mit verkürztem Countdown und erfasst bei 2,5 Sekunden keinen Wert. Nach zwei Sekunden erreichen die Gegner unter Windows 179 bis 188 km/h und in Godot 176 bis 186 km/h. Die vier hinteren Wagen zünden zu Beginn den Turbo. Die vordere Reihe startet ohne Schub.

Die früheren Zeitangaben aus Einzelbildern ließen den genauen Beginn der Bewegung offen. Klasse 2 war bereits in der bisherigen Tempoabstimmung enthalten. Die neue Messung ersetzt diese Referenz. Die freie Fahrt verwendet die Faktoren der Klasse 2, ihr Startpunkt bleibt im Editor separat verschiebbar.

## Antrieb

- Die [Kennlinien](../../game/tracks/handling.gd) folgen der kubischen Interpolation ab `0x411c70`. Die beiden inneren Tangenten sind Sekanten über die Nachbarpunkte. Die Koeffizienten werden in einfacher Genauigkeit gespeichert. Die Abtastung an ganzzahligen Geschwindigkeiten schneidet Nachkommastellen ab. Alle 4.400 Vorwärtswerte je Messung stimmten im Zeitrennen und im Sechserfeld mit den Tabellen des Prozesses überein. Ein weiterer Vergleich im Sechserfeld einschließlich Rückwärtsgang ergab 6.600 Übereinstimmungen.
- Die Zuordnung in 0.0.27 war zu pauschal. Beim Tabellenaufbau ab `0x41d4a9` prüft das Spiel die Fahrerplätze. Beim Fahren adressiert es die Tabelle nach Modellnummer. Im Sechserfeld erhalten dadurch die Modelle 1 bis 5 die gemeinsame Vorwärtskennlinie. Das betrifft auch den Schulbus des Spielers. Im Zeitrennen fahren alle mit ihren eigenen Kennlinien. Die Turbostärke der Gegner bleibt separat.
- Die Automatik ab `0x444eb0` vergleicht immer das erste Kennlinienpaar ohne Klassenfaktor. Bleibt die Anforderung zum Gangwechsel länger als 30 Schritte bestehen, wird geschaltet. Die Motorabfrage berücksichtigt dagegen den Klassenfaktor. Der Antrieb übernimmt die Korrektur bei geringer Zugkraft ab `0x442868` und die Glättung bei `0x442b0f`. Der Zeittakt beträgt 36 Schritte je Sekunde. Die Fahrphysik von Godot bleibt bei 120 Schritten.
- Die [Aufstellung](../../game/tracks/field.gd) nutzt die Modellreihen ab `0x499798` und wechselt für den Spielerwagen einen Ersatz ein. Die [Motorkorrekturen](../../tools/import_physics.py) ab `0x499838` werden mit der Rangfolge ab `0x499a48` nach Fahrzeug sortiert. Die Startplätze in Kanada ergeben rund 14,85 m Abstand zur Linie, 8,1 m zwischen den Reihen und 5,4 m zwischen den beiden Spuren. Auf anderen Kursen orientiert sich die Aufstellung an der örtlichen Rennlinie.
- Aus dem lokalen Profil übernimmt der [Importer](../../tools/local_game.py) ausschließlich die ausgewählte und die höchste verfügbare Klasse. Ein höherer Stand aus der Godot-Meisterschaft bleibt erhalten. Die Werte für neuen Import und eigenständiges Projekt sind in der [Anleitung](../../game/classic/README.md) beschrieben.

## Prüfungen und Grenzen

53 Python-Tests. Godot 4.8 prüfte Fahrzeuge, Automatik, Turboladung, Klassen, Startplätze, Kontakte, Rennablauf, Kuppen, Abzweigungen, Hindernisse, Sprünge, Brücken und Rücksetzungen. Die elf Wagen durchfuhren die erste Kurve ohne Bandenkontakt. Der gemeinsame Einlenkpunkt im freien Fahrversuch liegt jetzt bei 49 m. Der zeitgesteuerte Versuch lenkt wegen der geänderten Beschleunigung früher ein. Die Gegner beendeten alle 14 Rundentests auf sieben Strecken in beiden Richtungen. Bei parallelen Testprozessen meldete Jolt kurzzeitig volle Arbeitswarteschlangen. Wiederholungen in kleineren Gruppen verliefen ohne diese Meldung.

Die eigenständige Konvertierung mit sieben Strecken und elf Fahrzeugen, die ZIP-Prüfung und das gerenderte Rennen mit Minimap bestanden. Die lokalen Originaldaten, Messprotokolle, Medien und Projekte bleiben außerhalb von Git.

Die Kennlinien bestimmen nur einen Teil der Bewegung. Kraftbegrenzung, Reifenhaftung, Bremsen, Lenkung, seitliche Ausweichbewegungen und Kontakte im Feld sind weiterhin angenähert. Der größte Unterschied in den vier gemeinsamen Messpunkten des Einzelrennens liegt bei 20 km/h nach einer Sekunde. Für Überholvorgänge und die Einfahrt in die erste Kurve sind weitere Vergleichsfahrten nötig.
