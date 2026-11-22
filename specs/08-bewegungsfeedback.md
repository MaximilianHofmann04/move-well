# 08 – Bewegungsrückmeldung per Kamera

> CHANGED (2026-11-22): Neue Datei. Nicht in der Quell-Skizze. Entscheidung des Teams am 2026-11-22.
> Grundprinzip siehe 00-constitution.md, Abschnitt 2. Datenschutz siehe 06-privacy.md, Abschnitt 6.

## 1. Zweck

Nutzer:innen können sich bei einer Übung filmen und erhalten eine Rückmeldung, ob die Bewegung den festgelegten Kriterien der Übung entspricht und welches Kriterium nicht erfüllt war.

Die Rückmeldung ist **keine Sicherheitsentscheidung**. Sie sagt nichts darüber, ob eine Übung sicher, schmerzfrei oder geeignet ist. Maßgeblich für Abbruch und Sperren bleiben die Feedback-Buttons und R-11 bis R-13.

## 2. Ablauf

1. In der Übungsansicht: Knopf „Ausführung prüfen“. Er erscheint nur, wenn die Übung `bewegungskriterien` hat. Sonst steht dort „Für diese Übung gibt es noch keine automatische Rückmeldung.“
2. Hinweis vor dem Start: Kamera wird nur auf dem Gerät ausgewertet, nichts wird gespeichert oder gesendet; Abbruchregeln der Übung gelten weiter.
3. Freigabe der Kamera durch Betriebssystem bzw. Browser.
4. Aufnahme mit Countdown, Dauer begrenzt (vorläufig 30 Sekunden).
5. Haltungserkennung auf dem Gerät liefert Körperpunkte pro Bild.
6. Feste Prüfung der `bewegungskriterien` im App-Code.
7. Anzeige: je Kriterium erfüllt / nicht erfüllt / nicht erkennbar, mit festem Text aus dem Kriterium.
8. Aufnahme und Körperpunkte werden verworfen.

## 3. Technik

* Haltungserkennung auf dem Gerät: Android und iOS über Google ML Kit Pose Detection, Web über MediaPipe Pose Landmarker (JavaScript). Kein Server, kein Sprachmodell.
* Die Prüfung ist deterministisch: gleiche Körperpunkte ergeben immer dasselbe Ergebnis. Sie läuft in der App, weil keine Haltungsdaten das Gerät verlassen sollen. Die Kriterien kommen aus data/exercises/ über GET /api/exercises.
* Ist die Person nicht gut erkennbar (zu wenige Körperpunkte mit ausreichender Sicherheit), lautet das Ergebnis „nicht erkennbar“ mit Tipps zur Kameraposition. Es wird nie geraten.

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

## 5. Abgrenzung

* Die Rückmeldetexte stammen nur aus den Kriterien, nicht aus einem Sprachmodell.
* Die Rückmeldung darf nie zum Weitermachen trotz Beschwerden auffordern. Feste Zusatzzeile bei jedem Ergebnis: „Bei Schmerzen oder Unwohlsein brich die Übung ab und nutze die Feedback-Buttons.“
* Kennzeichnung: „Automatische Prüfung, nicht fachlich geprüft.“

## Offene Punkte

- TODO Team: `bewegungskriterien` pro Übung festlegen. Vorher ist die Rückmeldung bei keiner Übung aktiv.
- TODO Team: Weitere Kriterientypen (z. B. Abstand, Symmetrie, Wiederholungen zählen).
- TODO: Dauer der Aufnahme und Mindest-Erkennungssicherheit festlegen.
- TODO: Prüfen, ob MediaPipe im Browser auf allen Zielplattformen läuft.
- TODO: Lizenzen von ML Kit und MediaPipe für das Projekt prüfen.
