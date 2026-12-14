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
4. Aufnahme mit Countdown, Dauer begrenzt (vorläufig 30 Sekunden). CHANGED (2026-12-13, Wunsch von Max): keine Höchstdauer mehr. Kamera und Aufnahme laufen, bis die Person „Fertig“ tippt oder den Screen verlässt. Die Zeitanzeige zählt nur hoch. Ausgewertet werden höchstens die letzten 5 Minuten (ältere Körperpunkte werden laufend verworfen).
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
* Ablauf in der App: Kamera und Modell vorbereiten (Vorschau sichtbar; CHANGED (2026-12-13): die Vorschau ist die Puppe aus Abschnitt 3a, nicht das Kamerabild), Countdown 3 Sekunden, dann Aufnahme bis zur Höchstdauer oder bis „Fertig“ (CHANGED (2026-12-13): nur bis „Fertig“ oder Verlassen, siehe Ablauf Punkt 4). Etwa 10 Bilder pro Sekunde werden ausgewertet. Danach werden Kamera-Stream und Körperpunkte freigegeben bzw. verworfen. Beim Verlassen des Screens wird die Kamera immer beendet.
* Abbildung der MediaPipe-Punkte (Index) auf die Punktnamen aus Abschnitt 4: 0 `nase`, 2 `linkes_auge`, 5 `rechtes_auge`, 7 `linkes_ohr`, 8 `rechtes_ohr`, 11 `linke_schulter`, 12 `rechte_schulter`, 13 `linker_ellbogen`, 14 `rechter_ellbogen`, 15 `linkes_handgelenk`, 16 `rechtes_handgelenk`, 23 `linke_huefte`, 24 `rechte_huefte`, 25 `linkes_knie`, 26 `rechtes_knie`, 27 `linker_knoechel`, 28 `rechter_knoechel`. Alle anderen Punkte werden nicht verwendet. MediaPipe benennt links/rechts aus Sicht der gefilmten Person, es wird nichts getauscht. Die Vorschau ist gespiegelt, die Auswertung nicht.
* Sicherheit eines Punktes ist der MediaPipe-Wert `visibility`.
* MediaPipe liefert Koordinaten relativ zu Bildbreite und -höhe (0 bis 1). Vor der Winkelberechnung werden sie mit Breite bzw. Höhe des Videobilds multipliziert, sonst wären Winkel bei nicht quadratischem Bild verzerrt.
* Kann die Kamera oder das Modell nicht gestartet werden (keine Freigabe, keine Kamera, Dateien fehlen), zeigt die App eine feste Meldung und es gibt kein Ergebnis.
* Android und iOS (ML Kit) bleiben vorerst „noch nicht verfügbar“.

## 3a. Darstellung als Puppe (CHANGED (2026-12-13))

CHANGED (2026-12-13): Neuer Abschnitt. Wunsch von Max: Beim Filmen sieht man sich nicht im Kamerabild, sondern als Puppe. Vorlage für Aussehen und Maße ist die Puppe aus dem Ordner „physio-puppe“ (Blender-Skript `mannequin.py`, Dict `C`).

* **Puppe im Mittelpunkt:** Groß zu sehen ist die Puppe, die sich in Echtzeit wie die Person bewegt („Live-Spiegel“). Gilt in allen Phasen (Vorbereitung, Countdown, Aufnahme).
* **Kontrollbild:** CHANGED (2026-12-13, Wunsch von Max): Klein in der Ecke unten rechts zeigt die App das echte Kamerabild (gespiegelt, etwa ein Viertel der Breite), damit man sieht, ob man ganz im Bild steht. Es wird nur angezeigt, nicht gespeichert oder gesendet. Vorher: Das Kamerabild wurde nie angezeigt.
* **Aussehen:** Puppe aus glatten, leicht konischen Ellipsoiden, Gelenke als Kugeln, kein Gesicht. Körper `#ECEAE6`, Gelenke und Hals `#4E9C94` (CHANGED (2026-12-13, Wunsch von Max): `#5A7397`, Schieferblau statt Türkis, passend zur App-Zweitfarbe), Hintergrund `#E6E8EC`. Männlich ca. 1,80 m (breitere Schultern), weiblich ca. 1,67 m (schmalere Schultern, breiteres Becken, Brust angedeutet, Dutt). Alle Maße 1:1 aus `C`.
* **Feste Proportionen:** Segmentlängen kommen aus `C`. Aus den Körperpunkten werden nur die **Richtungen** der Segmente genommen. So sieht jede Person dieselbe Puppe, unabhängig von ihrer Größe. Die Puppe steht mit dem tiefsten Punkt auf dem Boden.
* **Körperpunkte:** MediaPipe-Weltkoordinaten (`worldLandmarks`, Meter, Ursprung Hüftmitte). Verwendet werden Schultern, Ellbogen, Handgelenke, Zeige- und Kleinfinger, Hüften, Knie, Knöchel, Fußspitzen, Ohren. Ein Segment, dessen Endpunkte unsicher erkannt sind (`visibility` < 0,5), behält seine letzte Richtung bzw. die Ruhehaltung.
* **Glättung:** One-Euro-Filter je Koordinate (vorläufig `minCutoff` 1,2, `beta` 0,8, `dCutoff` 1,0), damit die Puppe nicht zittert und trotzdem wenig verzögert.
* **Bildrate:** Haltungserkennung und Darstellung laufen so oft, wie der Browser zeichnet (Ziel ≥ 25 Bilder pro Sekunde). Die Auswertung nach Abschnitt 4 nutzt weiterhin Bildkoordinaten mit etwa 10 Bildern pro Sekunde aus derselben Erkennung; daran ändert die Puppe nichts.
* **Männlich/weiblich:** Beim ersten Öffnen fragt die App, welche Puppe gezeigt werden soll. Die Wahl wird nur lokal auf dem Gerät gespeichert und kann im Screen jederzeit umgeschaltet werden. Sie hat keinen Einfluss auf Regeln oder Auswertung.
* **Spiegel:** Umschalter „Spiegeln“, voreingestellt an (die eigene rechte Hand erscheint rechts, wie im Spiegel). Gilt für Live-Puppe und Vorlage gleich.
* **Hinweis bei schlechter Erkennung:** feste Texte, keine Bewertung der Ausführung:
  * keine Person erkannt: „Stell dich so hin, dass dich die Kamera ganz sieht.“
  * Schultern, Hüften, Knie oder Knöchel unsicher: „Nicht ganz im Bild. Geh etwas weiter weg von der Kamera.“
  * Bild zu dunkel (mittlere Helligkeit eines stark verkleinerten Bildes unter 40 von 255, etwa einmal pro Sekunde auf dem Gerät gemessen): „Zu dunkel. Mach mehr Licht an.“
* **Vorlage-Puppe:** Hat die Übung eine Vorlage (Feld `puppe_vorlage`, 03-exercise-schema.md), zeigt die App links die Vorlage-Puppe, die die Übung in Schleife vormacht, und rechts die Live-Puppe. Ohne Vorlage nur die Live-Puppe. Vorlagen sind feste, im App-Code beschriebene Bewegungen, keine Aufnahmen von Personen.
  * `armkreisen`: nach `mannequin.py` idealisierte Kreisbewegung des gestreckten Arms nach vorne, oben, hinten (2 Sekunden pro Kreis), die andere Hand liegt auf der Brust. 3 Kreise rechts, Übergang, 3 Kreise links, dann von vorn. Die App zeigt dazu „Rechter Arm“ bzw. „Linker Arm“.
* **Keine Bewertung:** Die Puppe zeigt nur, was erkannt wird. Es gibt keinen Vergleich zwischen Vorlage und Live-Puppe und keine automatische Korrektur (Medizinprodukte-Thematik, siehe Offene Punkte).
* **Technik im Web:** three.js (MIT-Lizenz), feste Version 0.187.0, wird wie MediaPipe von der App selbst ausgeliefert (app/web/mediapipe/vendor/three/, geladen von `tools/fetch_mediapipe.sh` mit Prüfsummen), nie von einem CDN. Android/iOS: wie Abschnitt 3 noch nicht verfügbar.
* **Grenzen:** Mit einer Kamera ist die Tiefe unsicher. Bewegungen nach vorne oder hinten können vertauscht erscheinen (z. B. ein Arm hinter dem Körper wird vorne gezeigt). In der Seitenansicht kann MediaPipe linken und rechten Arm vertauschen. Die Puppe ist deshalb nur eine Orientierung.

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
- TODO: Mindest-Erkennungssicherheit festlegen. (CHANGED (2026-12-13): Dauer entschieden, keine Höchstdauer.)
- TODO: Prüfen, ob MediaPipe im Browser auf allen Zielplattformen läuft.
- TODO (CHANGED (2026-11-22)): Kamera und Haltungserkennung für Android/iOS (ML Kit) einbauen. Im Web ist MediaPipe eingebaut (Abschnitt 3). Auf Android/iOS meldet die App vorerst „auf diesem Gerät noch nicht verfügbar“, weil Android-SDK und Xcode in der Entwicklungsumgebung fehlen.
- TODO Team (CHANGED (2026-12-13)): Vorlagen für weitere Übungen (Abschnitt 3a). Bisher nur `armkreisen`.
- TODO Team (CHANGED (2026-12-13)): Klären, ob ein Vergleich Vorlage/Live-Puppe mit Rückmeldung erlaubt ist (Medizinprodukte-Thematik). Bis dahin keiner.
- TODO (CHANGED (2026-12-13)): Werte der Glättung und Schwelle für „zu dunkel“ auf echten Geräten prüfen.
- TODO: Lizenzen von ML Kit und MediaPipe für das Projekt prüfen. (CHANGED (2026-11-22): MediaPipe tasks-vision und das Modell stehen laut npm-Paket bzw. Model Card unter Apache-2.0; ob das für das Projekt passt, entscheidet das Team.)
