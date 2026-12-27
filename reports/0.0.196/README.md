# Eigen und Classic getrennt erweitern

Für **Eigen** und weitere lokale Varianten stehen [Einstellungen für Niederschlag, Tagesstimmung und Farbfilter](../../game/classic/README.md#wetter-und-darstellung-in-eigen) bereit. Bestehende JSON-Dateien funktionieren unverändert. Ohne eigene Einstellungen verwendet Eigen die bisherige Darstellung.

## Grenzen zwischen den Varianten

- [Variants](../../game/classic/variants.gd) gibt für Classic die bisherigen Regeln zurück. Nur eigene Varianten erzeugen eine Kopie mit separaten Listen für Streckennamen und Fahrzeugszenen. Die ursprünglichen Szenen bleiben unverändert.
- [ExtraContent](../../game/classic/extra_content.gd) liest nur die Kataloge der aktiven eigenen Variante. Strecken und Fahrzeuge dürfen dieselbe Kennung haben. Weder die Anzahl der Classic-Plätze noch ihre Nummern ändern sich.
- Die lokale JSON-Datei legt die Darstellung fest. Die Minimap und Instrumente liegen über dem Filter. Nebeneffekte auf Streckenphysik, Hindernisregeln oder die gespeicherten Classic-Einstellungen sind nicht vorgesehen.
- Die Kataloge erfassen bislang Kennung und Anzeigename. Für spielbare Inhalte fehlen noch Datenimport, Auswahl, Streckengeometrie und Fahrzeugparameter. Künftige Erweiterungen sollen eigene Kennungen verwenden und die Originalplätze frei von Änderungen halten.

## Prüfungen

Der Grafiktest mit Godot 4.8 und OpenGL hat in einem getrennten Profil auf Snake Island nacheinander Classic, Eigen und erneut Classic gestartet. Nur in Eigen waren Schnee und Nachtfilter zu sehen. Instrumente und Minimap behielten ihre Farben. Bei der Rückkehr zu Classic waren die Schneemenge und die Deckkraft des Filters wieder null.

[options.gd](../../game/tests/options.gd) prüft beide Kataloge mit gleicher Kennung, separate Listen, Regen, Schnee, klaren Himmel, ungültige Werte und die Rückkehr zu Classic. Die Tests für den Spielstart, Niederschlag, Streckenereignisse, Hindernisse, Minimap, Salto und Rennen bestanden ebenfalls. Die lokalen Originaldaten und die Testbilder bleiben außerhalb von Git.
