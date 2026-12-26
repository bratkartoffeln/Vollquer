# 0.0.65 · Wiederholung und Spielende

Ab dem vierten Platz folgt in der Meisterschaft nach dem Streckenergebnis die Auswahl zwischen „Nochmal“ und „Beenden“. Mit **↑** oder **↓** bzw. dem Steuerkreuz wechselst du die Auswahl. **Enter** oder **A** bestätigt sie. Der erste Eintrag ist vorausgewählt.

Die Reifen neben „Nochmal“ zeigen die übrigen Versuche der Serie. Ein Neustart kostet genau einen davon. Startplätze und bisheriger Punktestand bleiben erhalten. Während der Kreisblende sind weitere Eingaben gesperrt. „Beenden“ führt ins Hauptmenü. Wer ohne übrige Versuche die Qualifikation verpasst, sieht „Game Over“ und kommt mit Enter ebenfalls ins Hauptmenü.

## Abgleich mit der lokalen Windows-Fassung

Beim erneuten Einsteigerrennen in Kanada kam der Bus in 164,855 Sekunden auf Platz vier. In der Testkopie ließ sich das vom Spiel zusammengesetzte Dialogbild vor der Verrechnung mit dem Streckenhintergrund aufzeichnen. Der [Importer](../../tools/import_overlay.py) baut es aus den deutschen Texten, den Schriften `small.LFT`, `red_lite.lft` und `red_dark.lft` sowie den Rahmen in `menubkg.dat` zusammen. Die Breite beider Schaltflächen bestimmt das Verbindungsstück zwischen den Zeilen.

- Bei `0x43ad7e` entstehen die Textzeilen und die Schaltflächen. Ab `0x43afa4` folgt pro Versuch ein Reifen aus `N_sysgfx.pic` mit einem Abstand von 25 Pixeln. Die [Anzeige](../../game/tracks/results.gd) benutzt die Farbtabelle der jeweiligen Strecke.
- Die Pfeiltasten wechseln bei `0x42183e` zwischen den beiden Einträgen. Die [Rennlogik](../../game/tracks/competition.gd) folgt der Entscheidung bei `0x421277`. Beim Neustart wartet die Windows-Fassung zunächst auf den Zähler bei `0x420d83`.
- Die Routine bei `0x43ad09` bewegt ohne Reserve die 153 × 50 Pixel große Grafik aus derselben Bilddatei von oben ins Bild. Der Winkel steigt bei `0x435609` in Schritten von 0,1 bis 1,6. Der Test prüft die Position nach acht Schritten und am Ende.
- Die Kreisblende bei `0x438260` schließt zur Bildschirmmitte. Der Radius fiel in einer Kanada-Aufnahme in rund 50 Simulationsschritten von 800 auf null. Die Godot-Fassung passt die Blende an das breite Bild an. Ihre Dauer und die Kameraposition hinter der Ziellinie sind angenähert. Die Minimap bleibt im Dialog sichtbar.

## Prüfungen

Alle 35 200 Palettenwerte des 320 × 110 Pixel großen Dialogausschnitts für „Nochmal“ stimmen mit dem aufgezeichneten Windows-Bild überein. Je Auswahl wurden 10 797 deckende Pixel in Godot mit den importierten Palettenwerten verglichen. Auch die 6 314 deckenden Pixel der Spielende-Grafik stimmten an beiden getesteten Positionen überein. Der Vergleich umfasst die Einblendungen. Der 3D-Hintergrund und die Eingabe mit einem echten Controller bleiben separat zu prüfen.

Der [Meisterschaftstest](../../game/tests/championship.gd) prüft den Verbrauch von Versuchen, die Blende, die Rückkehr zur Strecke und das Spielende. Der [Szenentest](../../game/tests/native.gd) spielt Neustart und Abbruch mit simulierten Controller-Eingaben im konvertierten Spiel durch. Die Wiederholungsansicht wurde auf allen sieben Strecken gerendert. Die positive Abschlusswertung und die Siegerehrung der Serie sind noch nicht originalgetreu umgesetzt.

74 Python-Tests und 20 Godot-Tests im konvertierten Projekt bestanden. Vier Godot-Tests liefen zusätzlich mit Grafik, sechs im bearbeitbaren Projekt. Die ZIP-Datei und die geänderten Projektdateien wurden mit den lokalen Fassungen abgeglichen.

Originaldateien, Aufnahmen und Testprojekte bleiben lokal.
