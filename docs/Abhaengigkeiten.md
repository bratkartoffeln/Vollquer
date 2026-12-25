# Abhängigkeiten · M00

Stand 25.12.2026. Spielcode, Testfläche, Raster und farbige Maßkörper sind eigene Platzhalter. Keine Fahrzeugbibliothek, kein fremdes Fahrzeug-/Streckenmodell und keine Medien wurden eingebunden. `design/` bleibt die unveränderte Entwurfsquelle.

| Komponente | Festgeschriebener Stand / Herkunft | Lizenz / Verwendung |
| --- | --- | --- |
| Godot | `4.8.stable.official.6b1d9928d`, [offizielles Archiv](https://godotengine.org/download/archive/4.8-stable/), [Quellstand](https://github.com/godotengine/godot/tree/6b1d9928d) | MIT, [Lizenztext](licenses/Godot-LICENSE.txt). Externe Laufzeit, nicht ins Repository kopiert. |
| Jolt und ENet sowie weitere Engine-Komponenten | Integriert in genau diesen Godot-Build; keine separat nachgeladenen Pakete | Hersteller, Komponenten und vollständige Lizenztexte in [Godot-COPYRIGHT.txt](licenses/Godot-COPYRIGHT.txt) vom Tag `4.8-stable`. |
| Python | Python 3, Standardbibliothek; Skripte benötigen mindestens 3.10 | Nur Import und Tests, keine zusätzlichen Python-Pakete. |

Für die Linux-Prüfung wurde das offizielle Archiv `Godot_v4.8-stable_linux.x86_64.zip` nach `/tmp/vollquer-tools/` geladen. Quelle: <https://github.com/godotengine/godot/releases/download/4.8-stable/Godot_v4.8-stable_linux.x86_64.zip>.

SHA-256 des verwendeten Archivs:

```text
df6cc1aa1dab73ae61bfe9607a4cbcd8e9d8312f1c2792bc7234c2c3bb3b8893
```

SHA-256 des ausgepackten Linux-Programms:

```text
282e94c68452b889e85f8ce42bc08ddc3bab8fce0633c567ddd4856c02e1942a
```

Godot-Binärdatei und Paket-Prüfexport liegen nur unter `/tmp`, nicht im Repository. Für eine spätere Weitergabe die Engine-Hinweise und passenden Exportvorlagen dieser Version mitführen. Ein eigenständig startbares Client-Build gehört noch nicht zu M00. In M01 werden Fahrzeugbibliotheken erst nach Vergleich einschließlich genauer Revision und getrennter Medienlizenzen übernommen.

## M01 · Radmodelle

Die Revisionen wurden vor der Übernahme über Git ermittelt und die Lizenzdateien und README-Hinweise beider Quellstände geprüft. Übernommen wurden ausschließlich angepasste Physikskripte und die jeweiligen Lizenztexte. Die beiden LICENSE-Dateien sind im Linux-Paket enthalten. Alle Formen, Parameter, Anzeigen und Materialien stammen aus Vollquer.

- [Easy Vehicle Physics, c392257f54f6ca537dc10bc5badad0c060f18982](https://github.com/DAShoe1/Godot-Easy-Vehicle-Physics/tree/c392257f54f6ca537dc10bc5badad0c060f18982) von David Shoemaker enthält Beiträge von Dechode und Baron Wittman. [MIT-Lizenz](../game/vendor/easy/LICENSE). Aus `addons/gevp/scripts/wheel.gd` stammt [das Radskript](../game/vendor/easy/wheel.gd). Die lokalen Änderungen lösen die Bindung an die globalen Klassen Vehicle und Wheel, verlagern die Radgrafik und verwenden für das Kräftepaar am Rad körperrelative Hebelarme. Die README nennt ein Kenney-Demomodell. Für weitere Demodaten wird keine pauschale Lizenz angenommen.
- [Godot Advanced Vehicle, 84eaaec204a4f40b70d024752edacad055b869f4](https://github.com/Dechode/Godot-Advanced-Vehicle/tree/84eaaec204a4f40b70d024752edacad055b869f4) von Dechode. [MIT-Lizenz](../game/vendor/advanced/LICENSE). Aus `scenes/vehicle/wheel_suspension.gd` und `scenes/vehicle/tire_models/pacejka_tire_model.gd` stammen [Aufhängung](../game/vendor/advanced/wheel.gd) und [Reifenmodell](../game/vendor/advanced/pacejka.gd). Der Adapter setzt Parameter direkt, aktualisiert den Strahl zur Kraftberechnung und verwendet die Belagwerte 1,00 und 0,68. Temperatur, Verschleiß und Lastmodifikator bleiben neutral, wodurch externe Kurvendaten entfallen. Die README trennt die Datenlizenzen vom Code. Das Kenney Car Kit ist laut beigefügter License.txt CC0, das Klangbeispiel laut README ebenfalls CC0. Weitere Texturen und Modelle sind separat zu prüfen, falls sie je verwendet werden.

Beide Implementierungen nutzen eigene Radgrafik und denselben [Antriebs- und Bremscode](../game/drive/kiesel.gd). Die Vergleiche gelten für die eingebetteten Module mit dem V01-Aufbau. Die vollständigen Demo-Controller, Medien und Fahrzeugdaten wurden nicht eingebunden.
