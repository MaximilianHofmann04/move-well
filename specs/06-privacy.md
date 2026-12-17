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

## 6. Kamera und Bewegungsrückmeldung (CHANGED (2026-11-22))

CHANGED (2026-11-22): Neuer Abschnitt. Details in 08-bewegungsfeedback.md.

* Die Kamera wird nur nach eigener Zustimmung im Screen und der Freigabe durch das Betriebssystem bzw. den Browser genutzt.
* Bilder werden nur auf dem Gerät ausgewertet. Es werden keine Videos, Einzelbilder oder Haltungsdaten an das Backend, ein Sprachmodell oder Dritte gesendet.
* Die Aufnahme liegt nur im Arbeitsspeicher und wird nach der Auswertung verworfen. Nichts wird gespeichert, auch nicht mit Einwilligung.
* Das Ergebnis der Rückmeldung (z. B. „Kriterium erfüllt“) wird nicht gespeichert.
* CHANGED (2026-11-22): Im Web werden Haltungserkennung (WASM) und Modell von der App selbst ausgeliefert, nicht von einem CDN oder Google-Servern geladen. Beim Nutzen der Kamera entsteht so keine Anfrage an Dritte (08 Abschnitt 3).
* CHANGED (2026-12-13): Groß wird eine Puppe angezeigt, das echte Kamerabild nur klein als Kontrollbild (08 Abschnitt 3a). Es bleibt auf dem Bildschirm des Geräts. Die Puppe und die Helligkeitsmessung laufen nur im Arbeitsspeicher des Geräts; three.js liefert die App selbst aus. Gespeichert wird nur die Wahl männlich/weiblich, lokal auf dem Gerät.

- TODO Datenschutz: Prüfen, ob das Ergebnis der Rückmeldung mit Einwilligung in den Verlauf darf.

## 7. Spracheingabe (CHANGED (2026-11-22))

CHANGED (2026-11-22): Neuer Abschnitt.

* Die Spracheingabe nutzt die Spracherkennung des Betriebssystems bzw. Browsers (Paket speech_to_text).
* Wo möglich, wird die Erkennung auf dem Gerät erzwungen (iOS: on-device). Auf Android und im Browser (Web Speech API in Chrome) kann Audio an Server von Google bzw. Apple gehen. Das sind dann Empfänger von möglichen Gesundheitsdaten.
* Vor der ersten Nutzung zeigt die App einen Hinweis darauf. Ohne Bestätigung bleibt das Mikrofon aus; Tippen ist immer möglich.
* Audio wird von Move Well nicht gespeichert und nicht an das Backend gesendet. Nur der erkannte Text wird wie getippter Text behandelt.

* CHANGED (2026-11-22): Umgesetzt in app/lib/speech und app/lib/widgets/mw_text_field.dart. Die Bestätigung des Hinweises wird nur lokal auf dem Gerät gespeichert (kein Gesundheitsdatum). Auf iOS wird `onDevice` gesetzt; auf Android und im Web entscheidet das System bzw. der Browser.
- TODO Datenschutz: Bewerten, ob Spracherkennung über Server von Google/Apple mit Art. 9 DSGVO vereinbar ist oder nur On-Device-Erkennung erlaubt wird.
- TODO Datenschutz: Datenschutzerklärung um Kamera und Spracheingabe ergänzen.

## 9. Konto (CHANGED (2026-11-23))

CHANGED (2026-11-23): Neuer Abschnitt. Entscheidung von Max am 2026-11-23: Die App ist nur mit Konto nutzbar. Das weicht von Abschnitt 3 ab („Nutzung ohne Speicherung ist möglich“): Ohne Konto ist keine Nutzung mehr möglich. Die Speicherung von **Gesundheitsdaten** bleibt aber freiwillig.

* Das Konto enthält nur Benutzername, bcrypt-Hash des Passworts, eine zufällige Profil-ID, Zeitpunkt der Erstellung und den Zähler für Fehlversuche. Keine E-Mail, kein Klarname.
* Das Konto ist kein Gesundheitsdatum. Gesundheitsdaten (Verlauf, Feedback, Übungssperren) werden weiterhin nur gespeichert, wenn „Verlauf speichern“ eingeschaltet ist (Abschnitt 3). Ohne diese Einwilligung verfallen die Sitzungsdaten wie bisher.
* „Alle Daten löschen“ löscht Profil, Verlauf, Feedback und Sperren (Abschnitt 4); das Konto bleibt. „Konto löschen“ löscht zusätzlich das Konto und alle Tokens.
* Die App speichert nur das Anmelde-Token lokal auf dem Gerät. Abmelden löscht es dort und im Backend.
* Das Testkonto enthält nur synthetische Daten (CLAUDE.md).
* TODO Datenschutz: Rechtsgrundlage für das Pflichtkonto prüfen (Art. 6 Abs. 1 lit. b DSGVO) und in die Datenschutzerklärung aufnehmen.

## 8. Sprachauswahl (CHANGED (2026-11-23))

CHANGED (2026-11-23): Neuer Abschnitt. Die gewählte Sprache (02-dialog.md, Abschnitt 2b) wird nur lokal auf dem Gerät gespeichert (kein Gesundheitsdatum). Ans Backend geht sie nur als Parameter `lang` einer Anfrage. Sie wird weder in der Sitzung noch im Profil gespeichert.

## 10. KI-Chat (CHANGED (2026-12-13))

CHANGED (2026-12-13): Neuer Abschnitt (02-dialog.md, Abschnitt 2f).

* Nachrichten im KI-Chat gehen über das Backend an Anthropic (Claude). Mit ihnen gehen keine Konto-, Profil- oder Sitzungsdaten. CHANGED (2026-12-13): Mit einem lokalen Modell (Ollama auf demselben Rechner wie das Backend) verlassen die Nachrichten den Rechner nicht.
* Das Backend speichert die Nachrichten nicht; der Verlauf liegt nur im Arbeitsspeicher der App.
* Die App weist im Reiter darauf hin, keine Namen oder echten Gesundheitsdaten einzugeben. Für Entwicklung und Test nur synthetische Daten.
* Der Key liegt nur in .env (nicht im Repo).

- TODO: AVV, Speicherort und Aufbewahrungsdauer bei Anthropic klären (Zero Data Retention möglich?), bevor echte Nutzer:innen den KI-Chat verwenden.

## Offene Punkte

- TODO: Text der Datenschutzerklärung.
- TODO: Speicherdauer gespeicherter Profile und Verläufe ist nicht festgelegt.
- TODO: Inhalt des Profils (welche Felder) ist nicht festgelegt. Festgelegt ist bisher nur, dass gespeicherte Übungssperren dazugehören. (CHANGED)
- TODO: Verschlüsselungsverfahren und Schlüsselverwaltung festlegen.
- TODO: Durchführung und Ergebnis der DSFA.
- TODO: Abschluss AVV mit dem Modellanbieter (Kap. 8).
- TODO: Verfahren zur Pseudonymisierung im Audit-Log festlegen.
- TODO: Hosting-Standort der Datenbank MongoDB in der EU sicherstellen. (CHANGED: Datenbank entschieden)
