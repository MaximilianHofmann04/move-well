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

## 1. Idee, Zielgruppe und MVP-Umfang

**Idee:** Ein regelbasierter Dialog-Assistent befragt Nutzer:innen zu leichten Nacken- oder Schulterbeschwerden und schlägt aus einer kuratierten Übungsbibliothek passende Mobilisationsübungen mit schrittweiser Bebilderung vor. Mit Einwilligung merkt er sich Angaben und Feedback. Er ersetzt keine ärztliche oder physiotherapeutische Behandlung.

**Zielgruppe:** Erwachsene (ab 18) mit leichten, alltäglichen Verspannungen oder Bewegungseinschränkungen im Nacken- oder Schulterbereich. Nicht geeignet bei akuten Verletzungen, Notfällen oder schweren Erkrankungen.

**MVP-Umfang:**

* Körperbereiche: ausschließlich Nacken und Schulter
* Übungsart: sanfte Mobilisation und leichte Dehnung, ohne Geräte, 6 Übungen
* Symptomdialog mit festen Pflichtfragen und Warnzeichen-Prüfung
* Übungsvorschlag nach festen Auswahlregeln, Feedback nach jeder Übung
* Speicherung von Verlauf nur mit ausdrücklicher Einwilligung; Einsicht, Export und vollständige Löschung
* Kennzeichnung als KI-System

**Nicht im MVP:**

* Creme- und Medikamenteninformationen (Backlog, erst nach Pharmazie-Review und Regulatorik-Klärung)
* weitere Körperregionen (Rücken, Knie), Fortschrittsanalysen über Wochen, Bildgenerierung durch KI
* Diagnosen, Notfallversorgung, Medikamentenverschreibung, Ersatz persönlicher Therapie

## 2. Grundprinzip: Regelwerk entscheidet, KI formuliert (Kap. 3.1)

Alle sicherheitsrelevanten Entscheidungen (Warnzeichen, Ausschlüsse, Übungsauswahl, Abbruch) trifft ein **deterministisches Regelwerk** im Code. Das Sprachmodell darf:

* Freitext der Nutzer:innen in vorgegebene strukturierte Felder übersetzen (Extraktion)
* vorgegebene Antworttexte freundlich umformulieren und Rückfragen verständlich stellen

Das Sprachmodell darf **nicht**: Diagnosen stellen, Übungen außerhalb der Bibliothek erfinden oder ändern, Warnzeichen-Reaktionen abschwächen, Medikamente oder Dosierungen nennen. Jede Modellausgabe wird gegen ein festes Schema geprüft; entspricht sie nicht den Regeln, wird sie verworfen und durch den statischen Standardtext ersetzt.

- TODO: Konkretes Ausgabeschema für Modellausgaben festlegen (siehe 05-api.md).
- TODO: Verbotsliste (Diagnosen, Medikamentennamen, Dosierungen) inhaltlich festlegen.
- TODO: Statische Standardtexte formulieren.

## 3. Nicht funktionale Anforderungen (Kap. 7)

* **Datenschutz:** DSGVO-konform (Gesundheitsdaten nach Art. 9), Verschlüsselung bei Übertragung und Speicherung, EU-Hosting, Datensparsamkeit, DSFA-Prüfung (Details: 06-privacy.md)
* **Sicherheit:** keine Diagnosen; im Zweifel immer Empfehlung zur ärztlichen Abklärung
* **Regulatorik:** Abgrenzung zum Medizinprodukt (MDR) früh prüfen; Zweckbestimmung bewusst auf allgemeine Bewegungsanregung beschränken
* **Qualität:** kuratierte Übungsbibliothek und geprüfte Wissensbasis statt freier Generierung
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
* Knowledge Base / RAG: siehe 04-rag.md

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
