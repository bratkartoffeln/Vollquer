# Git-Workflow für Vollquer

Diese Regel gilt für jede zusammenhängende Änderung im gesamten Repository.

1. Prüfe vor dem ersten Bearbeiten den aktuellen Branch und den Arbeitsstand. Wenn du auf `main` stehst, aktualisiere die Remote-Referenzen und lege von der aktuellen `origin/main` aus einen neuen Branch an. Wechsle vor der ersten Änderung auf diesen Branch. Bist du bereits auf einem Arbeitsbranch, arbeite dort weiter.
2. Der Branchname ist exakt die Versionsnummer, zum Beispiel `0.0.1`. Verwende die vorgegebene Projektversion. Fehlt eine Vorgabe, erhöhe die letzte Stelle der höchsten bisherigen Version und beginne bei `0.0.1`. Berücksichtige lokale und entfernte Branches, Tags sowie bereits gemergte Versions-PRs.
3. Prüfe die Änderung mit den passenden Tests und kontrolliere den Diff. Committe nur die zum Auftrag gehörenden Änderungen mit einer aussagekräftigen Commit-Nachricht. Bewahre sonstige lokale Änderungen.
4. Pushe den Branch mit Upstream nach `origin` und erstelle einen Pull Request gegen `main`. Nenne Version und Zweck im Titel und dokumentiere die ausgeführten Prüfungen im PR.
5. Merge den PR mit Vorrang für den Versionsbranch (Overwrite). Bei Konflikten hole den aktuellen Stand von `origin/main` in den Versionsbranch und übernimm für die kollidierenden Änderungen die Fassung des Versionsbranches. Erhalte unabhängige Änderungen aus `main`. Prüfe das Ergebnis, committe die Konfliktlösung und pushe sie vor dem PR-Merge. Verwende keinen Force-Push auf `main`.
6. Prüfe, dass der PR gemergt ist. Wechsle lokal zurück auf `main`, aktualisiere ihn per Fast-Forward auf `origin/main` und prüfe abschließend Branch und Arbeitsstand.
