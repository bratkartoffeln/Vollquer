# 0.0.71 · Deutsche Optionen

## Bedienung

Im Hauptmenü öffnet „Optionen“ die sieben Einträge der deutschen Ausgabe. Mit ↑ und ↓ wechselst du die Zeile, mit ← und → den Wert. Enter öffnet ein Untermenü oder bestätigt eine Eingabe. Esc geht zurück.

- Unter „Spiel-Optionen“ stellst du die freigeschaltete Stufe, den Geist und die Hindernisse ein. Die zusätzliche Zeile für die Rundenzahl reagiert auf Bild ↑ und Bild ↓ sowie die Maus.
- Die Grafikoptionen schalten Mipmapping, Perspektivkorrektur der Streckentexturen, Reifenspuren und Fahrzeugrauch. Die 3D-Auflösung lässt sich reduzieren. Minimap und HUD bleiben lesbar.
- Die Soundoptionen regeln die Effektlautstärke in elf Stufen und speichern die CD-Auswahl. Die Godot-Fassung spielt keine CD-Musik ab.
- Die Spieleroptionen bieten eigene Kürzel, Schaltung, Eingabegerät, Dauergas und acht Tasten pro Spieler. Das Kürzel erscheint auf der Zieltafel und bei neuen Rekorden. Die Tastaturbelegung warnt vor Doppelbelegungen.
- Beide Rückfragen starten mit „Nein“. Die Standardeinstellungen erhalten Freischaltungen und Rekorde. Der separate Geisterwagen-Reset löscht nach Bestätigung die lokalen Zeitfahrgeister und ihre Trainingsbestzeiten.

## Abgleich mit der lokalen Windows-Fassung

Die Testläufe verwendeten eine getrennte Spielkopie. Nach Änderungen im Original und regulärem Beenden wurden Profil und Menüs beim nächsten Start verglichen. Stufe, Geist, Hindernisse, Spuren, Rauch, Effektlautstärke und zuletzt gewählte Menüzeilen blieben gespeichert. Der Reset setzte die aktuelle Stufe auf Anfänger. Die höchste freigeschaltete Klasse blieb unverändert. Die Konvertierung liest ausgewählte Felder aus dem lokalen Profil. Godot speichert Änderungen ausschließlich in seinem eigenen Spielstand.

Die Beschriftungen stammen aus der deutschen Programmdatei. Die Schriften kommen aus den vier roten und blauen LFT-Dateien. Die Rahmen in `menubkg.dat` folgen der Routine bei `0x4011c0`. Bei einem Übergang zwischen verschiedenfarbigen Zeilen verwendet `0x401730` für die ersten zehn Bildzeilen die obere und für die folgenden neun die untere Farbtabelle.

Bei 18 Vergleichen waren alle 1.152.000 Indizes der Optionsgrafiken identisch. Geprüft wurden sieben Hauptzeilen, Spiel, Grafik, Ton, beide Spieler und beide Tastenbelegungen, die Warnung vor Doppelbelegung, der Joystick-Hinweis und beide Rückfragen. Der Vergleich gilt für die indizierten Ebenen vor dem Mischen mit dem Film. Die zusätzlichen Hinweise der Godot-Fassung sind davon ausgenommen.

## Grenzen und Prüfungen

Die drei historischen Auflösungen und vier Bildgrößen dienen als Vorgaben für die 3D-Skalierung im vorhandenen Breitbildfenster. Das Seitenverhältnis bleibt erhalten. Manuelle Gangwahl, Dauergas und die Zuordnung moderner Eingabegeräte sind in Godot umgesetzt. Ihr Verhalten ist noch nicht durch vollständige Originalfahrten belegt. Die Kalibrierung übernimmt die Mittelstellung über die Godot-Eingabe. Ein physisches Lenkrad mit Pedalen stand für den Abgleich nicht zur Verfügung.

83 Python-Tests und 23 Godot-Testskripte bestanden. Acht Skripte wurden zusätzlich mit gerenderter Ausgabe ausgeführt. Zehn Prüfungen liefen außerdem im bearbeitbaren Projekt. Geprüft wurden unter anderem Speichern und erneutes Laden, die Zuordnung beider Umschalttasten, manuelle Gangwahl einschließlich Rückwärtsgang, Spur- und Rauchschalter, Zieltafel und getrennte Rücksetzfunktionen.

Alle geänderten Spieldateien und die Optionsressource stimmen zwischen Testprojekt, bearbeitbarem Projekt und ZIP überein. Drei ältere PNG-Importdateien haben projektspezifische Godot-Kennungen. Die zugehörigen Bilder und Importeinstellungen stimmen überein. Originaldaten und Vergleichsbilder bleiben lokal.
