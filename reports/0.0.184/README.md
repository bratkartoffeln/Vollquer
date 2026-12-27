# 0.0.184 · Eigene Streckennamen und Rennvorgaben

Die [Projektregeln](../../game/classic/README.md) steuern den Fenstertitel und die Rundenvorgabe auch nach dem Zurücksetzen. Eine gespeicherte Spielerwahl hat beim Start Vorrang. Die Rundenzahl bleibt eine Erweiterung von Vollquer. Standard sind drei Runden.

Die Streckenauswahl zeigt bei unveränderten Namen weiter das importierte Bild. Eigene Beschriftungen entstehen aus den lokalen LFT-Schriften und den Rahmen aus menubkg.dat. Der Import übernimmt dafür auch red_grey.lft für gesperrte Strecken. Ältere Projekte mit vier Schriften verwenden bei eigenen Namen für gesperrte Zeilen das dunkle Rot. Die deutschen Menütexte der EXE belegen die Zeichenplätze b, c und h für Ä, Ö und Ü. Lange Namen werden je nach Platz neben der Minikarte gekürzt. Im LAN stammen die Beschriftungen aus der jeweiligen lokalen Spielkopie.

## Prüfungen

- Bei fünf, sechs und sieben freigeschalteten Kursen stimmen alle 18 neu zusammengesetzten Seiten mit dem aus den Originaldateien erzeugten Atlas überein. Verglichen wurden 1.152.000 Palettenindizes. Der [Optionentest](../../game/tests/options.gd) prüft zusätzlich die RGBA-Bilder und die Rahmen maximal breiter Namen gegen alle sieben Karten.
- Der Test mit sechs Runden startet per Mausklick eine umbenannte Strecke, speichert zwei Runden und stellt danach die sechs Runden wieder her. Die grafische Kontrolle mit Godot 4.8 zeigte den freien Kartenrand.
- Im lokalen LAN-Test zeigten zwei Instanzen eigene Namen und sechs Runden. Der erste Testaufbau simulierte nur eine Runde und erreichte folgerichtig kein Ziel. Für die Zielprüfung wurden fünf abgeschlossene Runden vorgegeben und die letzte gewertet. Host und Gast zeigten dieselbe Platzierung.
- Vollständige lokale Konvertierung mit sieben Strecken und elf Fahrzeugen. Die Godot-Tests native, options und minimap sowie 91 Python-Tests bestanden. Das lokale Paket umfasst 941 geprüfte Einträge und bleibt außerhalb von Git.
