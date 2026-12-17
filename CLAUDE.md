# Move Well – MVP

Regelbasierter Physiotherapie-Assistent für leichte Beschwerden und vorbeugendes
Training aller Muskelgruppen. Uni-Projekt (Software Praktikum). Ersetzt keine
ärztliche Behandlung.

## Stack
- Frontend: Flutter (app/) – Web, Android, iOS
- Backend: Go, REST-API (backend/)
- DB: MongoDB (Docker lokal) für Profile
- Übungen: data/exercises/ (JSON, versioniert), Kataloge in specs/03-exercise-schema.md
- Keine Wissensbasis/RAG mehr (specs/04-rag.md, entfallen am 2026-11-22)

## Arbeitsstand
- Zu Beginn jeder Sitzung STATUS.md lesen (Stand, nächste Schritte, Start der App).
- Am Ende jeder Sitzung STATUS.md aktualisieren.

## Arbeitsweise (Spec-driven)
- Specs in specs/ sind die Wahrheit. Erst Spec, dann Tests, dann Code.
- Vor jeder Regeländerung die zugehörige Spec aktualisieren.
- Kleine Slices, Tests müssen grün sein, bevor weitergemacht wird.
- Vor größeren Änderungen erst einen Plan zeigen und auf Freigabe warten.
- Offene TODOs in den Specs nicht selbst beantworten, sondern auflisten.

## Harte Regeln
- Sicherheitsentscheidungen (Warnzeichen, Ausschlüsse, Übungsauswahl, Abbruch)
  trifft NUR das deterministische Regelwerk im Go-Code, nie das LLM.
- Das LLM extrahiert Freitext und formuliert Texte um, mehr nicht.
  Ausnahme (Entscheidung von Max, 2026-12-13): Reiter „KI-Chat“ mit freien
  Antworten eines Sprachmodells (Claude oder kostenlos lokal über Ollama), nur mit den Schutzregeln aus specs/02-dialog.md,
  Abschnitt 2f (R-10/R-14 vorher im Go-Code, Verbotsliste danach, Übungen nur
  als ID aus der Bibliothek, keine Auswahl und kein Start von Übungen).
- Nutzer:innen wählen Übungen nur aus der vom Regelwerk zulässigen Liste.
  Auch bei freier Wahl im Übungskatalog prüft das Regelwerk (R-17).
- Keine Übungen oder medizinischen Inhalte erfinden, nur data/exercises/
  nutzen. Übungen liefert das Team.
  Ausnahme (Entscheidung von Max, 2026-11-23): Für den Uni-Prototyp darf
  Claude gängige Übungen als eigene Zusammenstellung ergänzen. Sie werden in
  `quelle` als „Eigene Zusammenstellung“ gekennzeichnet (03-exercise-schema.md,
  Abschnitt 7). Übungen aus Quellen (z. B. NHS) haben Vorrang.
- Kamerabilder und Haltungsdaten verlassen das Gerät nie; Bewegungsrückmeldung
  nur nach festen Kriterien, nie durch ein LLM.
- Nur synthetische Testdaten, keine echten Gesundheitsdaten.
- Keine Diagnosen, Medikamente oder Dosierungen in Ausgaben.
- Keine API-Keys im Code oder Repo. Keys nur in .env (steht in .gitignore).

## Befehle
- Backend-Tests: cd backend && go test ./...
- Flutter-Tests: cd app && flutter test
- Flutter-Web: cd app && flutter run -d chrome
- MongoDB lokal: docker compose up -d
- Backend starten: cd backend && go run ./cmd/server (liest .env, siehe .env.example)