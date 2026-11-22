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
- Nutzer:innen wählen Übungen nur aus der vom Regelwerk zulässigen Liste.
- Keine Übungen oder medizinischen Inhalte erfinden, nur data/exercises/
  nutzen. Übungen liefert das Team.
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