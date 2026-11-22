# Arbeitsstand Move Well

Übergabe zwischen Arbeitssitzungen. **Zuerst lesen, am Ende jeder Sitzung aktualisieren.**
Wahrheit bleiben die Specs in specs/. Diese Datei sagt nur, wo wir stehen und was als Nächstes kommt.

Letzte Aktualisierung: 2026-11-22 · Branch: `umbau/alle-muskelgruppen` (noch nicht nach `main` gemergt)

## App starten

Zwei Terminals, weil das Backend das erste dauerhaft belegt.

```bash
# Terminal 1: Backend
cd move-well
docker compose up -d          # MongoDB für Profile; optional, ohne läuft alles im Arbeitsspeicher
cp .env.example .env          # nur beim ersten Mal; MONGODB_URI leer lassen = in-memory
cd backend && go run ./cmd/server
# fertig bei: "move well backend auf :8080"

# Terminal 2: App
cd move-well/app
flutter run -d chrome         # Web; Android-Emulator nutzt automatisch http://10.0.2.2:8080
```

Andere Backend-Adresse: `flutter run --dart-define=API_BASE_URL=http://...`.
Prüfen, ob das Backend läuft: `curl localhost:8080/api/health`.

## Tests

```bash
cd backend && go test ./...      # Regelwerk, Sitzung, API, Bibliothek
cd app && flutter analyze && flutter test
# MongoDB-Integrationstest (nur mit laufendem Docker):
cd backend && MONGODB_URI='mongodb://localhost:27017/?directConnection=true' go test ./internal/store/
```

Regel aus CLAUDE.md: Erst Spec, dann Tests, dann Code. Weiter erst, wenn alles grün ist.

## Arbeitsplan des Umbaus (9 Wünsche vom 2026-11-22)

| # | Schritt | Status |
| :-- | :-- | :-- |
| 0 | Specs anpassen (00–08) | erledigt |
| 1 | Übungsschema (`muskeln`, `geraete`, `modus`, `video`, `bewegungskriterien`), Kataloge, RAG entfernt | erledigt (Commit c8e67f8) |
| 2 | Modus-Frage F0, Vorsorge-Modus mit V1 (R-16, A-18, A-19) | erledigt, Tests grün |
| 3 | Geräte-Frage F12 und Filter R-07 (c) | erledigt |
| 5 | Übungsauswahl durch Nutzer:in: Zustand `auswahl`, `POST /sessions/{id}/choose`, A-13, A-17 | erledigt |
| 4 | Körpermodell F2 (SVG vorne/hinten, Muskel-IDs mit Seite), `GET /api/catalog`, F13 Freitext mit Vorauswahl F2B | erledigt |
| 6 | Übungsansicht: Zielmuskeln am Körpermodell, Video-Platzhalter | erledigt |
| 7 | Spracheingabe (`speech_to_text`) an jedem Textfeld, Hinweis nach 06-privacy §7 | erledigt |
| 8 | Bibliothek auf ca. 100 Übungen: **wartet auf Übungen vom Team** | blockiert |
| 9 | Bewegungsrückmeldung per Kamera (08-bewegungsfeedback.md), Winkelkriterien später | 9a erledigt (Auswertung, Ablauf, Schnittstelle); **9b offen: Kamera/Haltungserkennung**, braucht Android-SDK bzw. Xcode |

Offen: 9b (Plattform-Plugins) und 8, sobald Übungen da sind.

### Hinweise für die nächsten Schritte

* **Auswahl (erledigt):** `Evaluate` liefert alle zulässigen Übungen als `Decision.Exercises`. Die Sitzung geht in den Zustand `auswahl`, `Manager.Choose` prüft mit `Engine.CheckChoice`. In den Tests wählt `run(...)` automatisch die ersten bis zu 3 Kandidaten; `answerT01(...)` hört vor der Auswahl auf. App: widgets/exercise_choice.dart. Geräte werden dort noch als IDs angezeigt; Labels kommen mit `GET /api/catalog` in Schritt 4.
* **Körpermodell (erledigt):** SVGs in app/assets/body/ werden von tools/bodygen.py erzeugt (Formen dort ändern, dann `python3 tools/bodygen.py app/assets/body`). Jede Muskelfläche hat ihre Auswahl-ID. Ein Go-Test (internal/exercise) prüft, dass SVG und Katalog zusammenpassen. App: widgets/body_map.dart (Parser, Painter, Treffer per `Path.contains`). F2-Werte: `<muskel>_<seite>`, `<muskel>`, `bereich:<id>`, `ganzkoerper` (05-api.md); aufgelöst mit `exercise.ResolveSelection`.
* **F13 (erledigt):** optionaler Freitext nach F2 (nur Beschwerden-Modus). R-10 beendet sofort, R-14 gibt Hinweis. Mit Sprachmodell (LLM_* in .env) übersetzt internal/extract den Text in Auswahl-IDs; neue gültige IDs schieben `F2B` (Bestätigung am Körpermodell mit `vorauswahl`) ein. Ohne Sprachmodell kein F2B.
* **Übungsansicht (erledigt):** widgets/exercise_card.dart zeigt im ersten Schritt `VideoPlaceholder` (widgets/video_placeholder.dart, liest `video.status`/`url`), die Zielmuskeln per `BodyMap` ohne `onToggle` (`targetSelection` markiert beide Seiten) und benötigte Geräte. Der Katalog wird beim Sitzungsstart einmal geladen (`ApiClient.catalog`). Echte Videos: `video.status = "vorhanden"` und `url` in der Übungs-JSON setzen; ein Player fehlt noch (TODO).
* **Spracheingabe (erledigt):** Alle Textfelder nutzen `MwTextField` (widgets/mw_text_field.dart) mit Mikrofon. `Speech.input`/`Speech.consent` (lib/speech) sind für Tests austauschbar (test/speech_test.dart). Der Hinweis nach 06-privacy §7 kommt vor der ersten Nutzung. Berechtigungen in ios/Runner/Info.plist und AndroidManifest.xml. Neue Textfelder bitte immer mit `MwTextField` bauen.
* **Bewegungsrückmeldung 9a (erledigt):** app/lib/movement/movement.dart wertet `bewegungskriterien` deterministisch aus (Winkel am mittleren Punkt, `maximum`/`durchgehend`, Sicherheit ≥ 0,5). screens/movement_check_screen.dart zeigt Hinweis, Aufnahme und Ergebnis. Die Übungskarte zeigt den Knopf nur, wenn Kriterien da sind. `Movement.source` ist austauschbar und meldet vorerst überall „noch nicht verfügbar“ (`UnavailablePoseSource`).
* **9b (offen):** `PoseSource` mit Kamera und Haltungserkennung implementieren: Android/iOS z. B. `camera` + `google_mlkit_pose_detection` (Landmarks auf die Punktnamen aus 08 §4 abbilden), Web über MediaPipe Pose Landmarker (JS-Interop). In dieser Entwicklungsumgebung fehlen Android-SDK und Xcode, deshalb nicht gebaut. Kamera-Berechtigungen (NSCameraUsageDescription, CAMERA) dann ergänzen.
* Die App rendert `mode` und `confirm` wie `choice`, `equipment` (F12) wie `multi`. V1 zeigt `items` als Warnzeichenliste.
* F12 ist in allen drei Reihenfolgen die letzte Frage. „Nichts davon“ hat den Wert `nichts` (wie bei F11).

## Offene Entscheidungen fürs Team (nicht selbst beantworten)

Volle Liste: `grep -rn "TODO Team" specs/`. Die wichtigsten für den Umbau:

* ca. 100 Übungen liefern, mit Quelle und Lizenz, und das Kriterium „unumstritten“ festlegen (03 §7)
* Warnzeichen und Ausschlüsse für Rücken, Hüfte, Bein usw. (00 §9, 01)
* Im Vorsorge-Modus werden F11-Ausschlüsse nicht geprüft. Soll das so bleiben? (01)
* Text von R-16 (Entwurf in data/rules/config.json)
* R-11/A-08 und R-13 im Vorsorge-Modus bestätigen (02, 01)
* Winkelkriterien der Bewegungsrückmeldung pro Übung (08)
* Datenschutz: Spracherkennung über Google/Apple-Server zulässig? (06 §7)

## Bekannte Zwischenzustände

* Die 6 alten Übungen (N-01 bis N-03, S-01 bis S-03) gelten vorläufig für beide Modi. S-03 ist ein Platzhalter.
* Der Abdeckungsbericht (`go test ./internal/exercise -v -run Abdeckung`) zeigt 18 von 21 Muskelgruppen mit weniger als 2 Übungen. Das ist bis zu Schritt 8 so erwartet.
* `docker-compose.yml` nutzt noch das Image mongodb-atlas-local. Vector Search wird nicht mehr gebraucht; ein normales `mongo`-Image würde reichen.
* Das Paket backend/internal/llm wird zurzeit nirgends genutzt. Es ist für F13 (Schritt 4) vorgesehen.
