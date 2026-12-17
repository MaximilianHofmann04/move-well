# 00 – Constitution: Move Well – Personalisierter Physiotherapie-Assistent (MVP)

> Quelle: `_quelle-skizze.md`, Kap. 1, 3.1, 6, 7, 8 sowie Notizen am Ende der Skizze.
> Projekt: Projektskizzen Software Praktikum, Gruppe 13 – Hofmann/ (TODO: weitere Gruppenmitglieder ergänzen)

## Aufteilung der Spezifikation

Kapitelverweise („Kap. x“) in allen Dateien beziehen sich auf die Quell-Skizze. Zuordnung:

| Kapitel der Skizze | Datei |
| :---- | :---- |
| 1 Idee, Zielgruppe, MVP-Umfang | 00-constitution.md |
| 2 Übungsbibliothek | 03-exercise-schema.md |
| 3.1 Grundprinzip | 00-constitution.md |
| 3.2, 3.3 Ablauf, Pflichtfragen | 02-dialog.md |
| 3.4 Regeln | 01-rules.md |
| 4.1–4.3 Komponenten, Modellanbieter, Datenfluss | 05-api.md |
| 4.4–4.6 Zugriffsrechte, Einwilligung, Löschung | 06-privacy.md |
| 5 Abnahmetests | 07-acceptance-tests.md |
| 6 Freigabe, Meilensteine, Zuständigkeiten | 00-constitution.md |
| 7 Nicht funktionale Anforderungen, Risiken | 00-constitution.md (Datenschutz zusätzlich in 06-privacy.md) |
| 8 Offene Punkte | 00-constitution.md |
| 9 UI-Skizzen | 02-dialog.md |
| Notizen (Tech-Stack, RAG, Videos) | 00-constitution.md, 04-rag.md, 03-exercise-schema.md |
| CHANGED (2026-11-22): Bewegungsrückmeldung per Kamera (nicht in der Skizze) | 08-bewegungsfeedback.md |

## 1. Idee, Zielgruppe und MVP-Umfang

**Idee:** Ein regelbasierter Dialog-Assistent befragt Nutzer:innen zu leichten Nacken- oder Schulterbeschwerden und schlägt aus einer kuratierten Übungsbibliothek passende Mobilisationsübungen mit schrittweiser Bebilderung vor. Mit Einwilligung merkt er sich Angaben und Feedback. Er ersetzt keine ärztliche oder physiotherapeutische Behandlung.

**Zielgruppe:** Erwachsene (ab 18) mit leichten, alltäglichen Verspannungen oder Bewegungseinschränkungen im Nacken- oder Schulterbereich. Nicht geeignet bei akuten Verletzungen, Notfällen oder schweren Erkrankungen.

**MVP-Umfang:**

* CHANGED (2026-11-22): Körperbereiche: alle Muskelgruppen des Katalogs in 03-exercise-schema.md, Abschnitt 5. Vorher ausschließlich Nacken und Schulter.
* CHANGED (2026-11-22): Zwei Modi: **vorbeugend** (ohne Gesundheitsfragen, nur Bestätigung, R-16) und **bei Beschwerden** (Warnzeichen-Check und Anamnese). Details in 02-dialog.md.
* CHANGED (2026-11-22): Übungsart: Mobilisation, Dehnung und leichte Kräftigung, auch mit einfachen Geräten aus dem Haushalt (z. B. Theraband). Ziel sind rund 100 feste Übungen mit unumstrittenem Anwendungsbereich. Die Übungen liefert das Team (03-exercise-schema.md). Vorher 6 Übungen ohne Geräte. CHANGED (2026-11-23): Entscheidung von Max: Für den Uni-Prototyp ergänzt Claude die Bibliothek auf 22 Übungen, aus NHS-Texten und als gekennzeichnete eigene Zusammenstellung gängiger Übungen (03-exercise-schema.md, Abschnitt 7).
* CHANGED (2026-11-22): Auswahl der betroffenen bzw. zu trainierenden Muskeln über ein Körpermodell (vorne und hinten), dazu ein freies Textfeld für die Beschwerden.
* Symptomdialog mit festen Pflichtfragen und Warnzeichen-Prüfung (nur im Modus „bei Beschwerden“)
* CHANGED (2026-11-22): Das Regelwerk ermittelt die zulässigen Übungen. Die Nutzer:in wählt aus mindestens 2 zulässigen Übungen selbst aus (R-07). Feedback nach jeder Übung.
* CHANGED (2026-11-22): Übungsansicht mit Zielmuskeln am Körpermodell und Video-Platzhalter.
* CHANGED (2026-11-22): Optional: Bewegungsrückmeldung per Kamera, ausgewertet nur auf dem Gerät (08-bewegungsfeedback.md).
* CHANGED (2026-11-22): Spracheingabe (Sprache zu Text) bei jedem Textfeld.
* Speicherung von Verlauf nur mit ausdrücklicher Einwilligung; Einsicht, Export und vollständige Löschung
* Kennzeichnung als KI-System

**Nicht im MVP:**

* Creme- und Medikamenteninformationen (Backlog, erst nach Pharmazie-Review und Regulatorik-Klärung)
* Fortschrittsanalysen über Wochen, Bildgenerierung durch KI (CHANGED (2026-11-22): weitere Körperregionen sind jetzt im Umfang)
* Diagnosen, Notfallversorgung, Medikamentenverschreibung, Ersatz persönlicher Therapie
* CHANGED (2026-11-22): Wissensbasis/RAG. Entfällt nach Entscheidung des Teams (04-rag.md).
* CHANGED (2026-11-22): Hochladen oder Speichern von Kameravideos.

## 2. Grundprinzip: Regelwerk entscheidet, KI formuliert (Kap. 3.1)

Alle sicherheitsrelevanten Entscheidungen (Warnzeichen, Ausschlüsse, Übungsauswahl, Abbruch) trifft ein **deterministisches Regelwerk** im Code. Das Sprachmodell darf:

* Freitext der Nutzer:innen in vorgegebene strukturierte Felder übersetzen (Extraktion)
* vorgegebene Antworttexte freundlich umformulieren und Rückfragen verständlich stellen

Das Sprachmodell darf **nicht**: Diagnosen stellen, Übungen außerhalb der Bibliothek erfinden oder ändern, Warnzeichen-Reaktionen abschwächen, Medikamente oder Dosierungen nennen. Jede Modellausgabe wird gegen ein festes Schema geprüft; entspricht sie nicht den Regeln, wird sie verworfen und durch den statischen Standardtext ersetzt.

CHANGED (2026-11-22): Ergänzungen zum Grundprinzip:

* **Auswahl durch Nutzer:innen:** Das Regelwerk legt fest, welche Übungen zulässig sind. Nur aus dieser Liste wählt die Nutzer:in aus. Die Auswahl der Nutzer:in kann keine Regel umgehen.
* **Freitext zu Beschwerden:** Das Sprachmodell darf Freitext in Muskelgruppen-IDs aus dem festen Katalog übersetzen. Das Ergebnis ist nur eine Vorauswahl am Körpermodell. Die Nutzer:in bestätigt sie. Der Freitext wird vorher vom Regelwerk nach R-10 und R-14 geprüft.
* **Bewegungsrückmeldung:** Kameravideos werden nur auf dem Gerät ausgewertet, nach festen Kriterien im Code. Kein Sprachmodell bewertet Bewegungen (08-bewegungsfeedback.md).

CHANGED (2026-12-13): Ausnahme (Entscheidung von Max, 2026-12-13): Im Reiter „KI-Chat“ (02-dialog.md, Abschnitt 2f) antwortet ein Sprachmodell (Claude, Anthropic) frei auf Fragen zu Bewegung und Training. Die Sicherheitsentscheidungen bleiben beim Regelwerk:

* Jede Nachricht wird **vorher** nach R-10 und R-14 geprüft. Greift eine Regel, antwortet das Regelwerk mit dem festen Text; das Modell wird nicht gefragt.
* Jede Modellausgabe wird **danach** gegen die Verbotsliste und Dosierungsangaben geprüft und sonst durch einen festen Text ersetzt.
* Das Modell nennt Übungen nur als ID aus der Bibliothek; unbekannte IDs werden entfernt. Es wählt, startet oder ändert keine Übung. Ob eine Übung zulässig ist, prüft weiter nur das Regelwerk (R-07, R-17).
* Das Modell stellt keine Diagnosen und nennt keine Medikamente oder Dosierungen.

- TODO: Konkretes Ausgabeschema für Modellausgaben festlegen (siehe 05-api.md).
- TODO: Verbotsliste (Diagnosen, Medikamentennamen, Dosierungen) inhaltlich festlegen.
- TODO: Statische Standardtexte formulieren.

## 3. Nicht funktionale Anforderungen (Kap. 7)

* **Datenschutz:** DSGVO-konform (Gesundheitsdaten nach Art. 9), Verschlüsselung bei Übertragung und Speicherung, EU-Hosting, Datensparsamkeit, DSFA-Prüfung (Details: 06-privacy.md)
* **Sicherheit:** keine Diagnosen; im Zweifel immer Empfehlung zur ärztlichen Abklärung
* **Regulatorik:** Abgrenzung zum Medizinprodukt (MDR) früh prüfen; Zweckbestimmung bewusst auf allgemeine Bewegungsanregung beschränken
* **Qualität:** kuratierte Übungsbibliothek statt freier Generierung (CHANGED (2026-11-22): Wissensbasis entfällt)
* **Transparenz:** deutliche Kennzeichnung als KI, nachvollziehbare Quellen je Übung

## 4. Hauptrisiken (Kap. 7)

| Risiko | Gegenmaßnahme |
| :---- | :---- |
| Unsichere Empfehlung | Regelwerk mit Warnzeichen, Abnahmetests, im Zweifel sichere Annahme (R-09), Kennzeichnung „nicht fachlich geprüft“, keine Erprobung mit Betroffenen (CHANGED: fachliche Freigabe entfällt) |
| Modell umgeht Regeln (Halluzination, Prompt-Manipulation) | Entscheidungen im Code statt im Modell, Schema-Validierung, Verbotsliste, Test T-18 |
| Datenschutzverletzung | Verschlüsselung, Einwilligungsmanagement, Datenminimierung, Rollenkonzept, Löschtest |
| Einstufung als Medizinprodukt | frühe rechtliche Prüfung, eingeschränkte Zweckbestimmung |
| Falsche oder unpassende Bilder | eigene bzw. lizenzierte Bilder, fachliche Prüfung, kein KI-generiertes Bildmaterial im MVP |
| Zu großes Vertrauen in die KI | klare Hinweise, Empfehlung zur Abklärung, Kennzeichnung als KI |
| Warnzeichen im Vorsorge-Modus übersehen (CHANGED (2026-11-22)) | Pflicht-Bestätigung mit Warnzeichenliste (R-16), Freitext-Prüfung R-10, Abbruch nach R-11 bis R-13 gilt weiter |
| Bewegungsrückmeldung wird als fachliche Freigabe verstanden (CHANGED (2026-11-22)) | Hinweis „automatische Prüfung, kein Ersatz für Anleitung“, keine Aussage zu Schmerz oder Sicherheit, Feedback-Buttons bleiben maßgeblich |
| Kamera- oder Sprachdaten gelangen an Dritte (CHANGED (2026-11-22)) | Kamera nur auf dem Gerät; Spracherkennung wo möglich auf dem Gerät, sonst Hinweis (06-privacy.md) |

## 5. Fachliche Freigabe (Kap. 6.1)

CHANGED: Entscheidung des Teams am 2026-11-08: Move Well ist ein Uni-Projekt und kein Produkt. **Es gibt keine fachliche Prüfung durch eine Fachperson.** Die ursprünglichen Punkte aus Kap. 6.1 entfallen. Stattdessen gilt:

1. Das Projektteam stellt Übungen, Wissensbasis, Regeln und Testfälle zusammen. Inhalte stammen nur aus Quellen mit geklärter Lizenz (03-exercise-schema.md, 04-rag.md).
2. Alle Inhalte gelten als **nicht fachlich geprüft**. Die App zeigt das bei jeder Übung sichtbar an.
3. **Keine Erprobung mit Betroffenen.** Die Pilotphase mit fünf Nutzer:innen entfällt. Getestet wird nur im Team mit synthetischen Szenarien.
4. Offene Punkte, die bisher die Fachperson klären sollte, sind jetzt als „TODO Team“ markiert. Bis zur Entscheidung gelten die vorläufigen, konservativen Annahmen in 01-rules.md.

## 6. Meilensteine (Kap. 6.2, Semesterplan, Wochen als Richtwert)

| Meilenstein | Ergebnis | Woche |
| :---- | :---- | :---- |
| M1 | Quellen und Bildrechte festgelegt, MVP-Scope bestätigt (CHANGED: keine Fachperson) | TODO |
| M2 | Architektur und Datenflüsse final, Modellanbieter ausgewählt, AVV/Datenschutzkonzept | TODO |
| M3 | Übungsbibliothek (6 Übungen) erfasst, Regeln R-01 bis R-15 spezifiziert, Testfälle erstellt | TODO |
| M4 | Interne Durchsicht von Übungen, Regeln und Testfällen im Team (CHANGED: keine fachliche Freigabe) | TODO |
| M5 | Kernimplementierung: Regelwerk, Dialog, Übungsansicht, LLM-Adapter | TODO |
| M6 | Automatisierte Abnahmetests bestanden, Einwilligung und Löschung umgesetzt | TODO |
| M7 | Erprobung nur intern mit synthetischen Szenarien (CHANGED: keine Freiwilligen) | TODO |
| M8 | Auswertung, Dokumentation, Abschlusspräsentation | TODO |

## 7. Zuständigkeiten (Kap. 6.3)

| Aufgabe | Verantwortlich |
| :---- | :---- |
| Projektleitung, Zeitplan | TODO |
| Regelwerk und Dialog (Backend) | TODO |
| Frontend, Übungsansicht | TODO |
| Datenschutz, Einwilligung, Löschung | TODO |
| Tests und Abnahme | TODO |
| Inhalte und Quellen | Projektteam – TODO (CHANGED: statt Fachperson) |

## 8. Technologie (Notizen am Ende der Skizze)

* Frontend: Flutter
* Backend: Go
* Database: MongoDB (CHANGED: Entscheidung getroffen, vorher „MongoDB oder Supabase“)
* Zielplattformen: Flutter-Frontend für Web, Android und iOS (CHANGED: vorher „App Store und Android, Webapp“; das „Web-Frontend (responsive)“ aus Kap. 4.1 ist damit die Web-Variante des Flutter-Frontends)
* Knowledge Base / RAG: CHANGED (2026-11-22): entfällt, siehe 04-rag.md
* CHANGED (2026-11-22): Körpermodell als eigenes SVG (eigene Zeichnung, keine Fremdgrafik), Spracheingabe über das Paket speech_to_text, Haltungserkennung auf dem Gerät (08-bewegungsfeedback.md)

## 9. Offene Punkte (Kap. 8)

* CHANGED: Entfällt. Es gibt keine fachliche Ansprechperson (Abschnitt 5).
* TODO: Konkrete Quellen und Bildmaterial je Übung (Rechte klären)
* TODO: Auswahl des Modellanbieters und Abschluss AVV
* TODO Team: Abstimmung der Schwellenwerte und Warnzeichenliste (CHANGED: statt Fachperson)
* TODO: Rechtliche Einschätzung zur MDR-Abgrenzung (z. B. über Hochschule oder Rechtsberatung)
* Zukünftige Erweiterung (Backlog): Creme-/Medikamenteninfos nur nach Pharmazie-Review, weitere Körperbereiche.

CHANGED: Neu entstandene Punkte für das Team bzw. den Datenschutz:

* TODO Team: Neue Pflichtfrage F11 (Entwurf) bestätigen (02-dialog.md).
* TODO Team: Mögliche Zeitgrenze für F5 bei R-02 prüfen; bis dahin gilt R-02 ohne Zeitgrenze (01-rules.md).
* TODO Team: Inhalte des Platzhalters S-03 sowie Werte für prioritaet und auch_bei_laenger_anhaltend (03-exercise-schema.md). CHANGED: N-03 und S-02 sind aus NHS-Inhalten befüllt.
* TODO Team/Datenschutz: Ohne Einwilligung kann eine gesperrte Übung in einer neuen Sitzung wieder vorgeschlagen werden (01-rules.md, Abschnitt „Übungssperren“).

CHANGED (2026-11-22): Neue offene Punkte aus der Erweiterung auf alle Muskelgruppen:

* TODO Team: Rund 100 Übungen mit Quelle und Lizenz liefern (03-exercise-schema.md).
* TODO Team: Warnzeichen und Ausschlüsse für die neuen Körperregionen (z. B. Rücken, Hüfte, Knie) festlegen. Bis dahin gelten nur die allgemein formulierten Fragen F5 bis F11 (02-dialog.md).
* CHANGED (2026-11-22): Erledigt. Text und Warnzeichenliste von V1 sind vom Team bestätigt (R-16).
* TODO Team: Kriterien der Bewegungsrückmeldung pro Übung festlegen (08-bewegungsfeedback.md).
* TODO: Rechtliche Einschätzung zur MDR-Abgrenzung neu bewerten, weil Bewegungsrückmeldung und größerer Umfang dazukommen.
