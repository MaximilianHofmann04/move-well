# Arbeitsstand Move Well

Übergabe zwischen Arbeitssitzungen. **Zuerst lesen, am Ende jeder Sitzung aktualisieren.**
Wahrheit bleiben die Specs in specs/. Diese Datei sagt nur, wo wir stehen und was als Nächstes kommt.

Letzte Aktualisierung: 2026-12-17 · Branch: `umbau/alle-muskelgruppen` (alles committet und gepusht, PR #1 nach `main` offen)

## App starten

Zwei Terminals, weil das Backend das erste dauerhaft belegt.

```bash
# Terminal 1: Backend
cd move-well
ollama serve &                # für KI-Chat und F13-Extraktion mit lokalem Modell (oder: brew services start ollama)
docker compose up -d          # MongoDB für Profile; optional, ohne läuft alles im Arbeitsspeicher
cp .env.example .env          # nur beim ersten Mal; MONGODB_URI leer lassen = in-memory
cd backend && go run ./cmd/server
# fertig bei: "move well backend auf :8080"

# Terminal 2: App
cd move-well
tools/fetch_mediapipe.sh      # beim ersten Mal und nach 2026-12-13 erneut: Haltungserkennung + three.js fürs Web (nicht im Repo)
cd app
flutter run -d chrome         # Web; Android-Emulator nutzt automatisch http://10.0.2.2:8080
```

Vor dem Start prüfen, dass keine alten Prozesse laufen: `lsof -iTCP:8080 -iTCP:5050 -sTCP:LISTEN`. Am 2026-12-14 liefen noch Backend und `flutter run -d web-server --web-port 5050` vom 2026-11-09; ein alter Tab auf localhost:5050 zeigte vermutlich deshalb eine leere Übungsliste.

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
| 8 | Bibliothek auf ca. 100 Übungen. CHANGED (2026-11-23): auf 22 erweitert (9 aus NHS-Texten, 7 eigene Zusammenstellung, Ausnahme in CLAUDE.md), mit S-04 jetzt 23; der Rest wartet auf das Team | teilweise |
| 9 | Bewegungsrückmeldung per Kamera (08-bewegungsfeedback.md), Winkelkriterien später | 9a erledigt (Auswertung, Ablauf, Schnittstelle); 9b Web erledigt (MediaPipe); **9b Android/iOS offen** (ML Kit), braucht Android-SDK bzw. Xcode |

| 10 | CHANGED (2026-11-23): Chat beantwortet die aktuelle Frage (A-20, T-41 bis T-46) | erledigt, Tests grün |
| 11 | CHANGED (2026-11-23): Sprachauswahl Deutsch/Englisch rechts oben, in Englisch alles englisch inkl. Übungen und Freitext (02-dialog.md 2b, A-21, T-47 bis T-55) | erledigt, Tests grün |
| 12 | CHANGED (2026-11-23): Konten: Anmeldung Pflicht, Benutzername + Passwort, Testkonto aus .env (05-api.md 3b, 06-privacy.md 9, 02-dialog.md 2c, T-56 bis T-62) | erledigt, Tests grün |
| 14 | CHANGED (2026-12-13): Kamera zeigt eine Puppe statt des Kamerabilds (08-bewegungsfeedback.md 3a, T-69 bis T-74), Vorlage-Puppe für Armkreisen (neue Übung S-04) | erledigt, Tests grün; T-74 headless geprüft, mit echter Kamera in Chrome ausprobiert (2026-12-14, funktioniert) |
| 15 | CHANGED (2026-12-13): Kleines Kontrollbild der Kamera neben der Puppe (08 3a); „Ganzkörper“ in F2 entfernt (A-15 entfällt) | erledigt, Tests grün |
| 16 | CHANGED (2026-12-13): Reiter „Chat“ ersetzt „Sitzung“: die Sitzung als geführtes Gespräch (02-dialog.md 2e, T-75 bis T-78), kein frei plaudernder Bot; Optik: Türkis als Zweitfarbe, Karten mit Schatten, Übungsansicht mit Icons, Katalogkarten mit Chips, Kamera-Screen mit Countdown-Kreis und Aufnahmezeit | erledigt, Tests grün |
| 17 | CHANGED (2026-12-13): Eigener Reiter „KI-Chat“ mit Claude (Ausnahme von Max, CLAUDE.md und 00-constitution.md; 02-dialog.md 2f, 05-api.md `POST /api/chat`, 06-privacy.md 10, T-79 bis T-86). Schutzregeln im Go-Code (backend/internal/aichat): R-10/R-14 vorher, Verbotsliste/Dosierung danach, Übungen nur als `[[ID]]` aus der Bibliothek. Adapter backend/internal/llm/anthropic.go (offizielles Go-SDK, `claude-opus-5-5`, Server-Fallback bei Ablehnung) | erledigt, Tests grün; **braucht `ANTHROPIC_API_KEY` in .env**, sonst fester Text `ki_aus`; mit echtem Modell noch nicht ausprobiert |
| 18 | CHANGED (2026-12-13): Reiter „Chat“ heißt jetzt „Training“ und hat kein Eingabefeld mehr (02-dialog.md 2e); frei schreiben nur im KI-Chat. T-77 entfällt, A-20 nur noch im Backend. `ReplyBubble` entfernt | erledigt, Tests grün (App 71) |
| 19 | CHANGED (2026-12-13): KI-Chat kostenlos mit lokalem Modell: Ollama (brew) + `qwen2.5:3b`, über den OpenAI-kompatiblen Adapter (`LLM_BASE_URL=http://localhost:11434/v1`, `LLM_MODEL=qwen2.5:3b` in .env; 05-api.md, T-87). Claude bleibt möglich, wenn ein ANTHROPIC_API_KEY gesetzt ist | erledigt, Tests grün, echt ausprobiert (Antwort mit Übung S-04, R-10/R-14 greifen). **Vor dem Backend `ollama serve` starten** (oder `brew services start ollama`). Hinweis: LLM_BASE_URL schaltet auch die Extraktion bei F13 ein |
| 20 | CHANGED (2026-12-13): Kamera schaltet nicht mehr automatisch ab: keine Höchstdauer der Aufnahme, nur „Fertig“ oder Verlassen (08 Ablauf Punkt 4); ausgewertet werden höchstens die letzten 5 Minuten | erledigt, Tests grün, mit echter Kamera ausprobiert (2026-12-14) |
| 21 | CHANGED (2026-12-13): Zweitfarbe Schieferblau statt Türkis (theme.dart `MW.accent` #3B5578 / `accentSoft` #E7ECF3; Puppengelenke #5A7397, 08 Abschnitt 3a) | erledigt, Tests grün |
| 13 | CHANGED (2026-11-23): Übungskatalog (Tab „Übungen“) und freie Wahl einer Übung, geprüft nach R-17 (02-dialog.md 2d, T-63 bis T-68) | erledigt, Tests grün |

Offen: 9b für Android/iOS und 8, sobald Übungen da sind.

### Nächste Schritte (Stand 2026-12-14)

0. Prof will die App selbst ansehen: README hat jetzt eine Anleitung zum Selbststarten (Registrierung in der App, Testkonto optional). Repo wird dafür öffentlich (Historie am 2026-12-17 auf Secrets geprüft, sauber). Vorher PR #1 mergen, sonst sieht er auf `main` den alten Stand.
1. Pull Request #1 (`umbau/alle-muskelgruppen` → `main`) ist offen: https://github.com/MaximilianHofmann04/move-well/pull/1. Review und Merge durch Max.
2. Liste der offenen Team-Entscheidungen zum Weiterleiten erstellen (`grep -rn "TODO Team" specs/`, Stand 54 Stellen in 7 Specs), wichtigste zuerst: Übungen (Schritt 8), Bewegungskriterien mit Grenzwerten, R-10-Begriffe für Rücken/Hüfte/Bein, englische Texte.
3. KI-Chat und Training in der App durchspielen; nicht erkannte Formulierungen sammeln und in `antwort_begriffe` ergänzen (de und en).
4. Weitere Puppen-Vorlagen und echte Videos (Armkreisen-Videos aus ~/Downloads/physio-puppe einbinden, Player fehlt noch).
5. Sobald Android Studio installiert ist: 9b mit ML Kit.

### Hinweise für die nächsten Schritte

* **Puppe (2026-12-13):** Vorlage war der Ordner ~/Downloads/physio-puppe (Blender-Skript `mannequin.py`, Beispiel-Landmarks, Armkreisen-Videos). Umsetzung: app/web/mediapipe/mannequin.js (Puppe nach Dict `C`, Bühne, Live-Skelett mit festen Längen, One-Euro-Filter, Vorlage `armkreisen`), app/web/mediapipe/pose.js (Erkennungsschleife pro Bild, Aufnahme weiter 10 Bilder/s mit Bildkoordinaten, `configure`, `status`). Dart: `PuppetConfig`, `PoseStatus`, `PuppetPrefs` (lib/movement/movement.dart), Umschalter und Hinweise in screens/movement_check_screen.dart. Schema-Feld `puppe_vorlage` (Go: `PuppeVorlagen` in internal/exercise/catalog.go). Neue Vorlage = Bewegung in `TEMPLATES` in mannequin.js + ID in `PuppeVorlagen` + Spec 03/08. Die Skelett-Rechnung lässt sich ohne Browser prüfen: macOS-`jsc -m` mit einem Skript, das mannequin.js importiert (geprüft mit den Beispiel-Landmarks: Längen fest, Boden, Spiegeln).
* **Puppe mit echter Kamera:** in Chrome ausprobiert (2026-12-14), funktioniert. **Offen zur Puppe:** TODO Team: weitere Vorlagen, ob ein Vergleich Vorlage/Live erlaubt ist. Die Armkreisen-Videos aus dem Ordner sind noch nicht als `video` eingebunden.

* **Sprache (erledigt):** App-Texte in app/lib/l10n/app_de.arb und app_en.arb (`flutter gen-l10n` erzeugt app_localizations*.dart, läuft auch bei `flutter run`). Zugriff über `context.l10n`; ohne Localizations im Baum gilt Deutsch. Sprachwahl: `LanguageController` (lokal gespeichert), Menü widgets/language_menu.dart mit gezeichneten Flaggen. Spracheingabe nutzt `speechLocale` (de_DE/en_GB). Backend: `?lang=de|en` an jeder Anfrage (internal/lang, Kontext). In der Sitzung stehen nur Textschlüssel (`Notice.Key`, `Decision.Keys`); Texte setzt `view` in der Sprache der Anfrage ein. Englische Texte: `texte_en` in data/rules/config.json, Fragen in internal/session/questions_en.go, Katalog in internal/exercise/catalog_en.go, Übungen im Feld `en` jeder Übung (`Exercise.In`, Listenlängen werden beim Laden geprüft). Freitext: `*_en`-Begriffslisten in config.json gelten **immer zusätzlich** zu den deutschen (A-21); englische Zahlen/Zeitangaben in internal/session/interpret.go. Neue Texte, Begriffe und Übungen immer in beiden Sprachen anlegen (T-50, T-55 prüfen das).
* **Übungsansicht und Annotationen (2026-11-23):** keine Schrittbilder mehr, Körpermodell klein rechts neben dem Video (`BodyMap(compact: true)`), Inhalte „TODO Team“ werden ausgeblendet (`isTodo` in widgets/exercise_card.dart). Die App zeigt keine Regel-Annotationen mehr (02-dialog.md, Abschnitt 3).
* **Konten (erledigt):** backend/internal/auth (bcrypt, Token als SHA-256-Hash, 7 Tage, Sperre nach 5 Fehlversuchen), MongoDB-Collections `accounts` und `auth_tokens`. Der API-Server prüft Token und Besitz (`authed`, `ownSession`, `ownProfile`). Die Profil-ID kommt aus dem Konto. App: auth/auth_controller.dart, screens/login_screen.dart (auch `AccountMenu`), Token in api/token_storage.dart. Testkonto: `TEST_ACCOUNT_USER`/`TEST_ACCOUNT_PASSWORD` in .env (lokal: testuser). Für dauerhafte Konten Docker/MongoDB starten (`docker compose up -d`).
* **Offen zu Konten:** TODO Team: Passwort vergessen/ändern. TODO Datenschutz: Rechtsgrundlage Pflichtkonto (06-privacy.md, Abschnitt 9).
* **Katalog und freie Wahl (erledigt):** app/lib/screens/catalog_screen.dart (Katalog, Detail, `catalogAction`), Start über `SessionScreenState.startFree` (GlobalKey in main.dart). Backend: `Manager.StartFree`, `Engine.CheckFree` (R-17), `POST /api/sessions` mit `exercise_id`.
* **Offen zur Sprache (TODO Team, 02-dialog.md 2b, 01-rules.md A-21):** alle englischen Texte, Begriffslisten und Übungstexte fachlich prüfen (Entwürfe vom 2026-11-23). Hinweis: Wie bei „taub“/„Staub“ arbeitet R-10 mit Wortteilen, „numb“ trifft auch „number“ (lieber zu oft als zu selten).

* **Auswahl (erledigt):** `Evaluate` liefert alle zulässigen Übungen als `Decision.Exercises`. Die Sitzung geht in den Zustand `auswahl`, `Manager.Choose` prüft mit `Engine.CheckChoice`. In den Tests wählt `run(...)` automatisch die ersten bis zu 3 Kandidaten; `answerT01(...)` hört vor der Auswahl auf. App: widgets/exercise_choice.dart. Geräte werden dort noch als IDs angezeigt; Labels kommen mit `GET /api/catalog` in Schritt 4.
* **Körpermodell (erledigt):** SVGs in app/assets/body/ werden von tools/bodygen.py erzeugt (Formen dort ändern, dann `python3 tools/bodygen.py app/assets/body`). Jede Muskelfläche hat ihre Auswahl-ID. Ein Go-Test (internal/exercise) prüft, dass SVG und Katalog zusammenpassen. App: widgets/body_map.dart (Parser, Painter, Treffer per `Path.contains`). F2-Werte: `<muskel>_<seite>`, `<muskel>`, `bereich:<id>`, `ganzkoerper` (05-api.md); aufgelöst mit `exercise.ResolveSelection`.
* **F13 (erledigt):** optionaler Freitext nach F2 (nur Beschwerden-Modus). R-10 beendet sofort, R-14 gibt Hinweis. Mit Sprachmodell (LLM_* in .env) übersetzt internal/extract den Text in Auswahl-IDs; neue gültige IDs schieben `F2B` (Bestätigung am Körpermodell mit `vorauswahl`) ein. Ohne Sprachmodell kein F2B.
* **Übungsansicht (erledigt):** widgets/exercise_card.dart zeigt im ersten Schritt `VideoPlaceholder` (widgets/video_placeholder.dart, liest `video.status`/`url`), die Zielmuskeln per `BodyMap` ohne `onToggle` (`targetSelection` markiert beide Seiten) und benötigte Geräte. Der Katalog wird beim Sitzungsstart einmal geladen (`ApiClient.catalog`). Echte Videos: `video.status = "vorhanden"` und `url` in der Übungs-JSON setzen; ein Player fehlt noch (TODO).
* **Spracheingabe (erledigt):** Alle Textfelder nutzen `MwTextField` (widgets/mw_text_field.dart) mit Mikrofon. `Speech.input`/`Speech.consent` (lib/speech) sind für Tests austauschbar (test/speech_test.dart). Der Hinweis nach 06-privacy §7 kommt vor der ersten Nutzung. Berechtigungen in ios/Runner/Info.plist und AndroidManifest.xml. Neue Textfelder bitte immer mit `MwTextField` bauen.
* **Bewegungsrückmeldung 9a (erledigt):** app/lib/movement/movement.dart wertet `bewegungskriterien` deterministisch aus (Winkel am mittleren Punkt, `maximum`/`durchgehend`, Sicherheit ≥ 0,5). screens/movement_check_screen.dart zeigt Hinweis, Aufnahme und Ergebnis. Die Übungskarte zeigt den Knopf nur, wenn Kriterien da sind. `Movement.source` ist austauschbar und meldet vorerst überall „noch nicht verfügbar“ (`UnavailablePoseSource`).
* **9b Web (erledigt, 2026-11-22):** app/web/mediapipe/pose.js (Kamera, MediaPipe Pose Landmarker 1.1.1, ca. 10 Bilder/s) stellt `window.mwPose` bereit; app/lib/movement/web_pose_source.dart ruft es per `dart:js_interop` auf (nur Web, bedingter Import; sonst pose_source_stub.dart). Abbildung der 33 MediaPipe-Punkte und Skalierung auf Pixel in movement/mediapipe.dart (test/mediapipe_test.dart). `PoseSource` hat jetzt `prepare`, `preview`, `record`, `finish`, `dispose`. Der Screen zeigt Vorschau, 3-s-Countdown, „Fertig“ und gibt die Kamera immer frei. WASM/Modell liefert die App selbst aus (app/web/mediapipe/vendor/, per `tools/fetch_mediapipe.sh`, gitignored). Fehlen die Dateien, kommt die feste Fehlermeldung. Geprüft: Unit-/Widget-Tests und headless Chrome mit simulierter Kamera (lädt nur vom eigenen Server, Kamera wird freigegeben). **Noch nicht geprüft: Erkennung einer echten Person.** Das bitte von Hand in Chrome testen; dafür braucht eine Übung ein Kriterium mit Grenzwerten (TODO Team, nichts erfinden).
* **Chat als Antwort (erledigt, 2026-11-23):** Freitext im Chat wird nach R-10/R-14 deterministisch als Vorschlag für die aktuelle Frage gelesen (backend/internal/session/interpret.go, Begriffslisten `antwort_begriffe` in data/rules/config.json, Syntax dort im `hinweis`). Die Antwort von `POST /message` hat `reply.vorschlag` (`frage`, `antwort`, `label`, `art`). App: `ReplyBubble` zeigt „Übernehmen“ nur beim letzten Vorschlag und nur, solange seine Frage offen ist; das schickt `antwort` an `/answer`. Körperbegriffe vor F2 werden gemerkt (`Session.hint`) und bei F2 als `vorauswahl` gezeigt. Bei F2/F2B ergänzt der Chat die Vorauswahl (`art: markiert`). Sprachmodell (falls an) nur als Ersatz für Körperbegriffe, nie für andere Fragen.
* **9b Android/iOS (offen):** `PoseSource` mit `camera` + `google_mlkit_pose_detection` implementieren (Punkte wie in mediapipe.dart auf 08 §4 abbilden; ML Kit hat dieselben Indizes 0–32). In dieser Entwicklungsumgebung fehlen Android-SDK und Xcode. Kamera-Berechtigungen (NSCameraUsageDescription, CAMERA) dann ergänzen.
* Die App rendert `mode` und `confirm` wie `choice`, `equipment` (F12) wie `multi`. V1 zeigt `items` als Warnzeichenliste.
* F12 ist in allen drei Reihenfolgen die letzte Frage. „Nichts davon“ hat den Wert `nichts` (wie bei F11).

## Offene Entscheidungen fürs Team (nicht selbst beantworten)

* KI-Chat: Systemprompt und Texte `ki_aus`/`ki_verworfen` prüfen; Begrenzung der Anfragen pro Konto (Kosten); AVV/Aufbewahrung bei Anthropic vor echten Nutzer:innen (02-dialog.md 2f, 06-privacy.md 10)

Volle Liste: `grep -rn "TODO Team" specs/`. Die wichtigsten für den Umbau:

* ca. 100 Übungen liefern, mit Quelle und Lizenz, und das Kriterium „unumstritten“ festlegen (03 §7)
* Warnzeichen und Ausschlüsse für Rücken, Hüfte, Bein usw. (00 §9, 01)
* Im Vorsorge-Modus werden F11-Ausschlüsse nicht geprüft. Soll das so bleiben? (01)
* Text von R-16 (Entwurf in data/rules/config.json)
* R-11/A-08 und R-13 im Vorsorge-Modus bestätigen (02, 01)
* Winkelkriterien der Bewegungsrückmeldung pro Übung (08)
* Datenschutz: Spracherkennung über Google/Apple-Server zulässig? (06 §7)
* Lizenz von MediaPipe (Apache-2.0) fürs Projekt in Ordnung? ML Kit noch offen (08)
* Begriffslisten `antwort_begriffe` (A-20) und die Texte `freitext_unklar`, `vorschlag*` bestätigen (01, 02)

## Bekannte Zwischenzustände

* Die 6 alten Übungen (N-01 bis N-03, S-01 bis S-03) gelten vorläufig für beide Modi. S-03 ist ein Platzhalter.
* Der Abdeckungsbericht (`go test ./internal/exercise -v -run Abdeckung`) zeigt 18 von 21 Muskelgruppen mit weniger als 2 Übungen. Das ist bis zu Schritt 8 so erwartet.
* `docker-compose.yml` nutzt noch das Image mongodb-atlas-local. Vector Search wird nicht mehr gebraucht; ein normales `mongo`-Image würde reichen.
* Begriffslisten für A-20 sind ein Entwurf (TODO Team in 01-rules.md). „Knie“ usw. sind bewusst keiner Muskelgruppe zugeordnet.
* MediaPipe braucht WebGL. Ohne WebGL (z. B. Chrome mit `--disable-gpu`) scheitert die Erkennung, und die App zeigt die feste Fehlermeldung.
* `docker-compose.yml`: Umstellung auf `mongo:8.0` nur nach Absprache, wegen bestehender Volumes im Team.
