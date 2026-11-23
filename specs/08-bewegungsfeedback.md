# 08 – Bewegungsrückmeldung per Kamera

> CHANGED (2026-11-22): Neue Datei. Nicht in der Quell-Skizze. Entscheidung des Teams am 2026-11-22.
> Grundprinzip siehe 00-constitution.md, Abschnitt 2. Datenschutz siehe 06-privacy.md, Abschnitt 6.

## 1. Zweck

Nutzer:innen können sich bei einer Übung filmen und erhalten eine Rückmeldung, ob die Bewegung den festgelegten Kriterien der Übung entspricht und welches Kriterium nicht erfüllt war.

Die Rückmeldung ist **keine Sicherheitsentscheidung**. Sie sagt nichts darüber, ob eine Übung sicher, schmerzfrei oder geeignet ist. Maßgeblich für Abbruch und Sperren bleiben die Feedback-Buttons und R-11 bis R-13.

## 2. Ablauf

1. In der Übungsansicht: Knopf „Ausführung prüfen“. CHANGED (2026-11-23): Wunsch von Max. Der Knopf erscheint bei jeder Übung, auch ohne `bewegungskriterien`. Vorher: nur mit Kriterien, sonst Hinweis „Für diese Übung gibt es noch keine automatische Rückmeldung.“
2. Hinweis vor dem Start: Kamera wird nur auf dem Gerät ausgewertet, nichts wird gespeichert oder gesendet; Abbruchregeln der Übung gelten weiter.
3. Freigabe der Kamera durch Betriebssystem bzw. Browser.
4. Aufnahme mit Countdown, Dauer begrenzt (vorläufig 30 Sekunden).
5. Haltungserkennung auf dem Gerät liefert Körperpunkte pro Bild.
6. Feste Prüfung der `bewegungskriterien` im App-Code.
7. Anzeige: je Kriterium erfüllt / nicht erfüllt / nicht erkennbar, mit festem Text aus dem Kriterium. CHANGED (2026-11-23): Hat die Übung keine Kriterien, läuft der Ablauf (Hinweis, Kamera, Countdown, Aufnahme) trotzdem, und das Ergebnis ist der feste Text „Die automatische Auswertung für diese Übung folgt später.“ Die Analyse wird später ergänzt.
8. Aufnahme und Körperpunkte werden verworfen.

## 3. Technik

* Haltungserkennung auf dem Gerät: Android und iOS über Google ML Kit Pose Detection, Web über MediaPipe Pose Landmarker (JavaScript). Kein Server, kein Sprachmodell.
* Die Prüfung ist deterministisch: gleiche Körperpunkte ergeben immer dasselbe Ergebnis. Sie läuft in der App, weil keine Haltungsdaten das Gerät verlassen sollen. Die Kriterien kommen aus data/exercises/ über GET /api/exercises.
* Ist die Person nicht gut erkennbar (zu wenige Körperpunkte mit ausreichender Sicherheit), lautet das Ergebnis „nicht erkennbar“ mit Tipps zur Kameraposition. Es wird nie geraten.

CHANGED (2026-11-22): Umsetzung im Web (Schritt 9b, Teil Web):

* Paket `@mediapipe/tasks-vision` in Version 1.1.1 (Apache-2.0), Modell `pose_landmarker_lite` (float16, Version 1), Laufmodus `VIDEO`, eine Person (`numPoses: 1`).
* WASM, JavaScript-Bündel und Modell liefert die App selbst aus (app/web/mediapipe/vendor/). Sie werden **nicht** zur Laufzeit von einem CDN oder von Google-Servern geladen, damit beim Nutzen der Kamera keine Anfrage an Dritte geht. Die Dateien stehen wegen ihrer Größe (ca. 30 MB) nicht im Repo; `tools/fetch_mediapipe.sh` lädt sie mit fester Version und prüft die SHA-256-Prüfsummen.
* Ablauf in der App: Kamera und Modell vorbereiten (Vorschau sichtbar), Countdown 3 Sekunden, dann Aufnahme bis zur Höchstdauer oder bis „Fertig“. Etwa 10 Bilder pro Sekunde werden ausgewertet. Danach werden Kamera-Stream und Körperpunkte freigegeben bzw. verworfen. Beim Verlassen des Screens wird die Kamera immer beendet.
* Abbildung der MediaPipe-Punkte (Index) auf die Punktnamen aus Abschnitt 4: 0 `nase`, 2 `linkes_auge`, 5 `rechtes_auge`, 7 `linkes_ohr`, 8 `rechtes_ohr`, 11 `linke_schulter`, 12 `rechte_schulter`, 13 `linker_ellbogen`, 14 `rechter_ellbogen`, 15 `linkes_handgelenk`, 16 `rechtes_handgelenk`, 23 `linke_huefte`, 24 `rechte_huefte`, 25 `linkes_knie`, 26 `rechtes_knie`, 27 `linker_knoechel`, 28 `rechter_knoechel`. Alle anderen Punkte werden nicht verwendet. MediaPipe benennt links/rechts aus Sicht der gefilmten Person, es wird nichts getauscht. Die Vorschau ist gespiegelt, die Auswertung nicht.
* Sicherheit eines Punktes ist der MediaPipe-Wert `visibility`.
* MediaPipe liefert Koordinaten relativ zu Bildbreite und -höhe (0 bis 1). Vor der Winkelberechnung werden sie mit Breite bzw. Höhe des Videobilds multipliziert, sonst wären Winkel bei nicht quadratischem Bild verzerrt.
* Kann die Kamera oder das Modell nicht gestartet werden (keine Freigabe, keine Kamera, Dateien fehlen), zeigt die App eine feste Meldung und es gibt kein Ergebnis.
* Android und iOS (ML Kit) bleiben vorerst „noch nicht verfügbar“.

## 4. Format von `bewegungskriterien` (Entwurf)

Vorläufig ein Kriterientyp, die Werte legt das Team pro Übung fest:

```json
{
  "id": "kopfneigung",
  "typ": "winkel",
  "punkte": ["linkes_ohr", "nase", "rechtes_ohr"],
  "min_grad": null,
  "max_grad": null,
  "phase": "maximum",
  "text_erfuellt": "TODO Team",
  "text_nicht_erfuellt": "TODO Team"
}
```

* `phase`: `maximum` (größter Wert während der Aufnahme) oder `durchgehend` (in jedem erkannten Bild).
* Kriterien ohne Grenzwerte (`min_grad` und `max_grad` null) werden nicht geprüft.

CHANGED (2026-11-22): Präzisierung für die Umsetzung (vorläufig, Entwurf):

* `typ: "winkel"`: Winkel in Grad am **mittleren** der drei `punkte` (0 bis 180), berechnet in der Bildebene.
* Erlaubte Punktnamen (entsprechen den Körperpunkten von ML Kit und MediaPipe): `nase`, `linkes_auge`, `rechtes_auge`, `linkes_ohr`, `rechtes_ohr`, `linke_schulter`, `rechte_schulter`, `linker_ellbogen`, `rechter_ellbogen`, `linkes_handgelenk`, `rechtes_handgelenk`, `linke_huefte`, `rechte_huefte`, `linkes_knie`, `rechtes_knie`, `linker_knoechel`, `rechter_knoechel`. „Links“ und „rechts“ sind aus Sicht der gefilmten Person.
* Ein Bild zählt für ein Kriterium nur, wenn alle drei Punkte mit einer Sicherheit von mindestens 0,5 erkannt sind (vorläufig, siehe TODO Mindest-Erkennungssicherheit).
* Ergebnis je Kriterium: `erfuellt`, `nicht_erfuellt`, `nicht_erkennbar` (kein zählendes Bild) oder `nicht_geprueft` (keine Grenzwerte).
* `maximum`: erfüllt, wenn der größte Winkel aller zählenden Bilder innerhalb der Grenzen liegt. `durchgehend`: erfüllt, wenn jeder zählende Winkel innerhalb der Grenzen liegt.
* Die Auswertung läuft in der App (app/lib/movement). Das Backend prüft beim Laden nur, dass Typ, Punkte und Phase gültig sind.

## 5. Abgrenzung

* Die Rückmeldetexte stammen nur aus den Kriterien, nicht aus einem Sprachmodell.
* Die Rückmeldung darf nie zum Weitermachen trotz Beschwerden auffordern. Feste Zusatzzeile bei jedem Ergebnis: „Bei Schmerzen oder Unwohlsein brich die Übung ab und nutze die Feedback-Buttons.“
* Kennzeichnung: „Automatische Prüfung, nicht fachlich geprüft.“

## Offene Punkte

- TODO Team: `bewegungskriterien` pro Übung festlegen. Vorher ist die Rückmeldung bei keiner Übung aktiv.
- TODO Team: Weitere Kriterientypen (z. B. Abstand, Symmetrie, Wiederholungen zählen).
- TODO: Dauer der Aufnahme und Mindest-Erkennungssicherheit festlegen.
- TODO: Prüfen, ob MediaPipe im Browser auf allen Zielplattformen läuft.
- TODO (CHANGED (2026-11-22)): Kamera und Haltungserkennung für Android/iOS (ML Kit) einbauen. Im Web ist MediaPipe eingebaut (Abschnitt 3). Auf Android/iOS meldet die App vorerst „auf diesem Gerät noch nicht verfügbar“, weil Android-SDK und Xcode in der Entwicklungsumgebung fehlen.
- TODO: Lizenzen von ML Kit und MediaPipe für das Projekt prüfen. (CHANGED (2026-11-22): MediaPipe tasks-vision und das Modell stehen laut npm-Paket bzw. Model Card unter Apache-2.0; ob das für das Projekt passt, entscheidet das Team.)
