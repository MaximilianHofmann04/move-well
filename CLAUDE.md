# Move Well – MVP

Regelbasierter Physiotherapie-Assistent für leichte Nacken-/Schulterbeschwerden.
Uni-Projekt (Software Praktikum). Ersetzt keine ärztliche Behandlung.

## Stack
- Frontend: Flutter (app/) – Web, Android, iOS
- Backend: Go, REST-API (backend/)
- DB: MongoDB (Docker lokal), Vector Search für RAG
- Übungen: data/exercises/ (JSON/YAML, versioniert)
- Wissensbasis für RAG: data/knowledge/ (Markdown)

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
- RAG erklärt und formuliert nur, es entscheidet nichts.
- Keine Übungen oder medizinischen Inhalte erfinden, nur data/exercises/
  und data/knowledge/ nutzen.
- Nur synthetische Testdaten, keine echten Gesundheitsdaten.
- Keine Diagnosen, Medikamente oder Dosierungen in Ausgaben.
- Keine API-Keys im Code oder Repo. Keys nur in .env (steht in .gitignore).

## Befehle
- Backend-Tests: cd backend && go test ./...
- Flutter-Tests: cd app && flutter test
- Flutter-Web: cd app && flutter run -d chrome
- MongoDB mit Vector Search lokal: docker compose up -d
- Backend starten: cd backend && go run ./cmd/server (liest .env, siehe .env.example)