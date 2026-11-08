# 02 – Dialog

> Quelle: `_quelle-skizze.md`, Kap. 3.2, 3.3 und 9. Regeln siehe 01-rules.md.

## 1. Ablauf (Zustände) (Kap. 3.2)

1. **Start:** Hinweis „Ich bin ein KI-Assistent, kein Ersatz für Ärzt:innen oder Therapeut:innen“, Altersbestätigung (≥ 18), Einwilligungsabfrage (optional, Speicherung ja/nein).
2. **Warnzeichen-Check** (Pflicht, vor allem anderen).
3. **Anamnese-Pflichtfragen.**
4. **Regelauswertung** (Ausschlüsse, Auswahl).
5. **Übungsvorschlag** (max. 3 pro Sitzung) mit Schritt-für-Schritt-Ansicht.
6. **Feedback nach jeder Übung** (angenehm / unangenehm / Schmerz).
7. **Sitzungsende:** Zusammenfassung, Hinweis auf ärztliche Abklärung bei Fortbestehen der Beschwerden.

- TODO: Zustandsübergänge vollständig festlegen (welche Regel führt aus welchem Zustand wohin).
- TODO: Zuordnung, welche Pflichtfragen zum Warnzeichen-Check (Schritt 2) und welche zur Anamnese (Schritt 3) gehören.
- TODO: Inhalt der Zusammenfassung am Sitzungsende festlegen.

## 2. Pflichtfragen (Kap. 3.3)

| Nr. | Frage | Antwortformat |
| :---- | :---- | :---- |
| F1 | Alter ≥ 18 Jahre? | Ja/Nein |
| F2 | Wo sind die Beschwerden? | Nacken / Schulter links / Schulter rechts / beides / anderes |
| F3 | Schmerzstärke jetzt (0–10)? | Zahl 0–10 |
| F4 | Seit wann bestehen die Beschwerden? | < 1 Woche / 1–6 Wochen / > 6 Wochen |
| F5 | Wurden deine aktuellen Beschwerden durch einen Unfall, Sturz oder eine Verletzung ausgelöst? (CHANGED: vorher „Gab es einen Unfall, Sturz oder eine Verletzung als Auslöser?“) | Ja/Nein |
| F6 | Gibt es Taubheit, Kribbeln, Lähmungserscheinungen oder Kraftverlust in Arm oder Hand? | Ja/Nein |
| F7 | Schwindel, Seh- oder Sprachstörungen, starker plötzlicher Kopfschmerz? | Ja/Nein |
| F8 | Fieber, Brustschmerz, Atemnot oder ungewollter Gewichtsverlust? | Ja/Nein |
| F9 | Operationen oder Verletzungen an Hals/Schulter in den letzten 6 Monaten, Osteoporose oder Tumorerkrankung? | Ja/Nein |
| F10 | Bekannte Einschränkungen, die Bewegung verbieten (ärztliche Vorgabe)? | Ja/Nein/Freitext |
| F11 | **Entwurf, Bestätigung durch das Team erforderlich (CHANGED: statt Fachperson).** Trifft eines der folgenden auf dich zu? (CHANGED: neue Frage) | Mehrfachauswahl: Bandscheibenvorfall Hals / Schleudertrauma < 3 Monate / Schulterluxation < 3 Monate / Schwindel bei Kopfbewegung |

CHANGED: F11 liefert die Angaben für die Übungsausschlüsse (03-exercise-schema.md, Abschnitt „Verknüpfung von Ausschlüssen und Pflichtfragen“). F11 ist keine Warnzeichen-Frage. Eine Auswahl schließt nur die betroffenen Übungen nach R-07 aus.

- TODO Team: F11 inhaltlich bestätigen, einschließlich Fragetext und Auswahloptionen.
- TODO: Für F11 fehlt eine Option für „nichts davon“ und gegebenenfalls „unsicher“. Klären, wie R-09 bei F11 angewandt wird.
- TODO Team: Die Option „Schwindel bei Kopfbewegung“ überschneidet sich mit F7 („Schwindel“), das nach R-02 ein Warnzeichen ist. Klären, wie beide Fragen voneinander abgegrenzt werden.
- TODO: Festlegen, ob F11 im Warnzeichen-Check oder in der Anamnese gestellt wird (vermutlich Anamnese, Schritt 3).

- TODO: Reaktion auf F2 = „anderes“ ist nicht definiert.
- TODO: Auswertung von F10 als Freitext ist nicht definiert.
- TODO: Screen 02 (Kap. 9) nennt eine Option „unsicher“. Klären, bei welchen Fragen sie angeboten wird; im Antwortformat oben ist sie nicht enthalten.
- CHANGED: Erledigt durch F11. Die Ausschlüsse Bandscheibenvorfall, Schwindel bei Kopfbewegung, Schleudertrauma und Schulterluxation werden jetzt über F11 abgefragt (Entwurf).
- TODO Team: F5 erfasst Unfälle ohne Zeitgrenze. Eine mögliche Zeitgrenze prüft das Team (siehe R-02 in 01-rules.md).

## 2a. MVP-Annahmen zum Dialog (CHANGED)

CHANGED: Neuer Abschnitt. Vorläufig, nicht fachlich freigegeben. Die TODOs oben bleiben offen.

* Reihenfolge: F1, dann Warnzeichen-Check F5, F6, F7, F8, dann Anamnese F2, F3, F4, F9, F10, F11.
* R-01 und R-02 beenden den Dialog sofort, ohne die restlichen Fragen zu stellen.
* F5 bis F9 bieten zusätzlich „unsicher“ an (siehe A-04 in 01-rules.md).
* F11 bietet zusätzlich „nichts davon“ und „unsicher“ an. „Unsicher“ schließt alle über F11 verknüpften Übungen aus (sichere Annahme nach R-09).
* Freitext ist jederzeit über ein Eingabefeld möglich. Das Regelwerk prüft ihn zuerst auf R-10 und R-14. Erst danach beantwortet die Wissensbasis (04-rag.md) die Frage.

## 3. UI-Skizzen (Kap. 9)

Die Skizzen der wichtigsten MVP-Screens liegen in Figma: [Move Well – UI-Skizzen MVP](https://www.figma.com/design/87cdWJJiNd7EuI3hueIM68). Jeder Screen trägt eine Annotation mit der zugehörigen Regel aus Kapitel 3.

| Screen | Zweck | Bezug zur Spezifikation |
| :---- | :---- | :---- |
| 01 Start & Einwilligung | KI-Kennzeichnung, Altersbestätigung, optionale Speicherung | R-01, Kap. 4.5 |
| 02 Sicherheitsfrage | Warnzeichen-Pflichtfragen (z. B. F6), Option „unsicher“ | R-02, R-09 |
| 03 Schmerzstärke & Dauer | Skala 0–10, Dauer der Beschwerden | R-03, R-05 |
| 04 Warnzeichen-Hinweis | Keine Übungen, ärztliche Abklärung, Notruf 144/112 | R-02 |
| 05 Übungsansicht | Schrittbild, Dosierung, Abbruchregel, Quelle und Freigabestatus | R-07, Kap. 2 |
| 06 Feedback nach Übung | Angenehm / unangenehm / Schmerz | R-11 bis R-13 |
| 07 Meine Daten | Einwilligung, Einsicht, Export, vollständige Löschung | Kap. 4.5, 4.6 |

- TODO: Screens für Sitzungsende/Zusammenfassung, R-14-Standardantwort und R-15-Fallback sind nicht skizziert.
- TODO: Screen für F11 ist nicht skizziert. (CHANGED)
- CHANGED: Die Screens werden im Flutter-Frontend umgesetzt, für Web, Android und iOS.
