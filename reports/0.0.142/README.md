# 0.0.142 · Netzwerkrennen und Hindernisse auf Island

## Spielablauf

Unter „Mehrspieler“ → „Netzwerkspiel“ starten zwei Personen ein Einzelrennen gegen vier KI-Wagen. Der Gastgeber wählt die Strecke, beide wählen ihren Wagen. Die [Bedienung](../../game/classic/README.md) beschreibt den Verbindungsaufbau. Jede Seite zeigt die eigene Kamera, Instrumente und die Streckenkarte.

Die lokale deutsche Windows-Datei enthält Texte für das Netzwerkspiel bei Dateioffset `0x7bf80`, für den Warteraum bei `0x7bf30`, für den Verbindungsaufbau bei `0x7bf44` und für den Start bei `0x7bf5c`. Das Menü nutzt die vorhandenen Rahmen und Schriften. Die Verbindung ist eine eigene Godot-Implementierung für vertrauenswürdige lokale Netze. Es gibt keine Kompatibilität zum Windows-Netzwerkprotokoll, keine Anmeldung und keine Verschlüsselung.

Der Gastgeber simuliert sechs Fahrzeuge, wertet Kontakte aus und führt die Zeiten. Der Gast sendet seine Steuereingaben und erhält bis zu 60 Rennstände pro Sekunde. Verschobene Gegenstände werden bis zum Stillstand separat übertragen. Ein Sprung, ein Salto und eine Explosion haben unterschiedliche Zustände. Am aktiven Geysir überschlägt sich der Wagen. Trifft er beim Sprung im Krater eine der aufsteigenden Kugeln, explodiert er und wird auf die Strecke zurückgesetzt. Die lokalen Rekordtabellen bleiben unverändert.

## Prüfung

- Zwei Godot-Prozesse auf demselben Rechner über 127.0.0.1. In einer vollständigen Runde auf Moosejaw Falls fuhren beide Testfahrer per Eingabe. Beide Prozesse meldeten dieselbe Reihenfolge und für die menschlichen Plätze vier und sechs jeweils 46,583 und 66,508 Sekunden.
- Für den Island-Test wurden die Wagen gezielt an einen aktiven Geysir und an eine Vulkankugel gesetzt. Der normale Physikschritt entschied die Kontakte. Beide Prozesse erkannten den Salto ohne Explosion und den Kugeltreffer mit Explosion samt passendem Hinweis. Die Kameraansichten wurden auf virtuellen Bildschirmen geprüft.
- Die kurzen Tests für Island und Kanada lösen den Zieleinlauf gezielt aus. Weitere Prüfungen betreffen Nitro, ein weggeschleudertes Hütchen, ungültige Daten, doppelte Rennstände und einen Abbruch während der Fahrt.
- 89 Python-Tests sowie zwölf Godot-Testreihen bestanden. Die Reihen umfassen Sprünge, Streckenereignisse, Salto und Sturm, Streckenphysik, Optionen, Schaltung, Klassikmenü mit Splitscreen, Minikarten, Rennen, Ergebnisse, Platzierungen und Zielkameras.
- Im bearbeitbaren Projekt liefen die Prüfungen für Netzwerkeingaben, Minikarten und Optionen. Das lokale Archiv enthält 925 geprüfte Dateien. Karten, Streckendaten, Fahrzeugprofile und Tonproben wurden abgeglichen.

## Wiederholen

Im konvertierten Projekt in zwei Terminals zuerst `godot --headless --script tests/network.gd -- --host 35148 --lap` und anschließend `godot --headless --script tests/network.gd -- --guest 35148 --lap` ausführen. Für die Island-Kontakte auf beiden Seiten `--island` verwenden, für den Verbindungsabbruch `--abort`. Ohne Zusatz prüft der Kurzlauf das Hütchen.

Ein Test mit getrennten Rechnern und realer Netzwerklatenz steht aus. Die Effekte und der Ton entstehen lokal und können zeitlich voneinander abweichen. Weitere Netzwerkmodi sind offen.
