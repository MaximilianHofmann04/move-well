# 06 – Datenschutz

> Quelle: `_quelle-skizze.md`, Kap. 4.4–4.6 sowie Datenschutz-Anforderung aus Kap. 7.

## 1. Anforderung (Kap. 7)

**Datenschutz:** DSGVO-konform (Gesundheitsdaten nach Art. 9), Verschlüsselung bei Übertragung und Speicherung, EU-Hosting, Datensparsamkeit, DSFA-Prüfung.

## 2. Zugriffsrechte (Kap. 4.4)

| Rolle | Zugriff |
| :---- | :---- |
| Nutzer:in | nur eigene Daten: lesen, exportieren, löschen |
| Fachperson (Physio) | CHANGED: Rolle entfällt (00-constitution.md, Abschnitt 5) |
| Entwickler:innen | kein Zugriff auf Produktivdaten von Nutzer:innen; Entwicklung mit synthetischen Daten |
| Betrieb/Administrator | technischer Zugriff nur für Wartung, protokolliert, keine Einsicht in Inhalte |

## 3. Einwilligung (DSGVO Art. 6 und Art. 9) (Kap. 4.5)

* Gesundheitsdaten werden nur nach **ausdrücklicher, getrennter und informierter Einwilligung** gespeichert; Nutzung ohne Speicherung ist möglich (Sitzungsdaten verfallen nach Sitzungsende).
* Einwilligung ist jederzeit widerrufbar; Widerruf stoppt weitere Speicherung und bietet Löschung an.
* Datenschutzerklärung nennt Zweck, Speicherdauer, Empfänger (inkl. Modellanbieter) und Rechte.
* Datenschutz-Folgenabschätzung (DSFA) wird vor Erprobung mit Betroffenen geprüft.

## 4. Vollständige Löschung (Kap. 4.6)

Bei Löschanfrage oder Widerruf werden gelöscht: Profil, Verlauf, Feedback, gespeicherte Übungssperren (CHANGED: ergänzt), Einwilligungsstatus (Nachweis nur als anonymer Zeitstempel ohne Inhalte), Exportdateien und Sitzungs-Caches. Datensicherungen (Backups) werden spätestens nach 30 Tagen überschrieben; Logs enthalten nur pseudonymisierte Ereignisse ohne Gesundheitsinhalte. Beim Modellanbieter werden keine Daten dauerhaft gehalten (vertraglich zugesichert). Die Löschung wird durch einen **automatisierten Test** nachgewiesen (nach Löschung dürfen keine personenbezogenen Datensätze mehr auffindbar sein). Siehe T-20 in 07-acceptance-tests.md.

## 5. Übungssperren (CHANGED)

CHANGED: Neuer Abschnitt. Regel und Einschränkung stehen in 01-rules.md, Abschnitt „Übungssperren“.

* Ohne Einwilligung wird eine Sperre nach R-11/R-12 nicht persistiert. Sie gilt nur für die laufende Sitzung.
* Mit Einwilligung wird die Sperre im Profil gespeichert. Sie ist damit ein Gesundheitsdatum nach Art. 9 DSGVO.
* Bei Löschung oder Widerruf wird die Sperre entfernt. Das prüft T-24.
* Ohne Einwilligung kann eine gesperrte Übung in einer neuen Sitzung wieder vorgeschlagen werden.

- TODO Team/Datenschutz: Diese Einschränkung bewerten.
- TODO Datenschutz: Kap. 4.5 sagt, Widerruf „stoppt weitere Speicherung und bietet Löschung an“. Kap. 4.6 und die Entscheidung zu den Sperren sagen, Widerruf löscht. Klären, ob Widerruf automatisch löscht oder nur Löschung anbietet. Das gilt schon für die Quell-Skizze, nicht nur für die Sperren.

## Offene Punkte

- TODO: Text der Datenschutzerklärung.
- TODO: Speicherdauer gespeicherter Profile und Verläufe ist nicht festgelegt.
- TODO: Inhalt des Profils (welche Felder) ist nicht festgelegt. Festgelegt ist bisher nur, dass gespeicherte Übungssperren dazugehören. (CHANGED)
- TODO: Verschlüsselungsverfahren und Schlüsselverwaltung festlegen.
- TODO: Durchführung und Ergebnis der DSFA.
- TODO: Abschluss AVV mit dem Modellanbieter (Kap. 8).
- TODO: Verfahren zur Pseudonymisierung im Audit-Log festlegen.
- TODO: Hosting-Standort der Datenbank MongoDB in der EU sicherstellen. (CHANGED: Datenbank entschieden)
