// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get languageName => 'Deutsch';

  @override
  String get languageTooltip => 'Sprache wählen';

  @override
  String get aiBadge => 'KI-Assistent';

  @override
  String get footer =>
      'KI-Assistent · keine Diagnose · kein Ersatz für ärztliche oder physiotherapeutische Behandlung';

  @override
  String get navSession => 'Training';

  @override
  String get navMyData => 'Meine Daten';

  @override
  String backendUnreachable(String url) {
    return 'Backend nicht erreichbar ($url).';
  }

  @override
  String get welcomeTitle => 'Willkommen bei Move Well';

  @override
  String get welcomeText =>
      'Ich bin ein KI-Assistent und zeige dir passende Übungen für den ganzen Körper: bei leichten Beschwerden oder zum vorbeugenden Training. Ich stelle keine Diagnosen und ersetze keine Behandlung.';

  @override
  String get ageConfirm => 'Ich bin 18 Jahre oder älter';

  @override
  String get consentTitle => 'Verlauf speichern (optional)';

  @override
  String get consentText =>
      'Nur mit deiner ausdrücklichen Einwilligung. Einsicht, Export und Löschung jederzeit möglich. Ohne Speicherung verfällt alles nach der Sitzung.';

  @override
  String get next => 'Weiter';

  @override
  String get skip => 'Überspringen';

  @override
  String questionProgress(int nr, int total) {
    return 'Frage $nr von $total';
  }

  @override
  String get endWarnTitle => 'Bitte lass dich ärztlich abklären';

  @override
  String get endAdultsOnly => 'Nur für Erwachsene';

  @override
  String get endNoExercise => 'Keine passende Übung';

  @override
  String get endAborted => 'Übung abgebrochen';

  @override
  String get endStopped => 'Sitzung beendet';

  @override
  String get endDone => 'Sitzung abgeschlossen';

  @override
  String get emergencyTitle => 'Notfall?';

  @override
  String get emergencyText =>
      'Bei Brustschmerz, Atemnot, Sprach- oder Sehstörung oder Lähmung sofort den Notruf wählen: 144 (Österreich) oder 112 (EU).';

  @override
  String get emergencyCall => 'Notruf 144 anrufen';

  @override
  String get endSession => 'Sitzung beenden';

  @override
  String get newSession => 'Neue Sitzung';

  @override
  String get chatHint => 'Schreib mir, z. B. „mein Nacken zieht seit 3 Tagen“';

  @override
  String get replySuggestion => 'Vorschlag';

  @override
  String get replyNote => 'Hinweis';

  @override
  String get accept => 'Übernehmen';

  @override
  String get draftBadge => 'Uni-Prototyp, nicht fachlich geprüft';

  @override
  String get yes => 'Ja';

  @override
  String get no => 'Nein';

  @override
  String get unsureLong => 'Ich bin unsicher';

  @override
  String get dontKnow => 'Weiß nicht';

  @override
  String get painNone => 'kein Schmerz';

  @override
  String get painWorst => 'stärkster Schmerz';

  @override
  String get numberHint => 'Oder in eigenen Worten beschreiben';

  @override
  String get textHint =>
      'Zum Beispiel: Seit ein paar Tagen zieht es im Nacken, vor allem abends.';

  @override
  String get yesNoTextHint => 'Oder frei beschreiben';

  @override
  String get chooseAnswer => 'Bitte wähle eine der Antworten.';

  @override
  String get unsureNote =>
      'Wenn du unsicher bist, gehe ich vorsichtig vor und empfehle eine ärztliche Abklärung.';

  @override
  String get bodyLoading => 'Körpermodell wird geladen …';

  @override
  String get bodyLoadError => 'Körpermodell konnte nicht geladen werden.';

  @override
  String get bodyFront => 'Vorne';

  @override
  String get bodyBack => 'Hinten';

  @override
  String get sideRight => 'rechts';

  @override
  String get sideLeft => 'links';

  @override
  String get remove => 'Entfernen';

  @override
  String get nothingSelected => 'Noch nichts ausgewählt.';

  @override
  String get noEquipment => 'ohne Geräte';

  @override
  String equipment(String list) {
    return 'Geräte: $list';
  }

  @override
  String get chooseExercisesTitle => 'Wähle deine Übungen';

  @override
  String get choiceOne => 'Zu deinen Angaben passt eine Übung.';

  @override
  String choiceMany(int n, int max) {
    return '$n Übungen passen zu deinen Angaben. Wähle 1 bis $max aus, in der Reihenfolge, in der du sie machen möchtest.';
  }

  @override
  String get chooseExercises => 'Übungen wählen';

  @override
  String letsGo(int n) {
    return 'Los geht\'s ($n)';
  }

  @override
  String exerciseProgress(int current, int total, String id) {
    return 'Übung $current von $total · $id';
  }

  @override
  String stepProgress(int current, int total) {
    return 'Schritt $current von $total';
  }

  @override
  String youNeed(String list) {
    return 'Du brauchst: $list';
  }

  @override
  String stopAt(String list) {
    return 'Sofort abbrechen bei: $list.';
  }

  @override
  String source(String source) {
    return 'Quelle: $source';
  }

  @override
  String get finishExercise => 'Übung abschließen';

  @override
  String get nextStep => 'Nächster Schritt';

  @override
  String get abortExercise => 'Übung abbrechen';

  @override
  String get targetsTitle => 'Diese Muskeln werden angesprochen';

  @override
  String get movementCheck => 'Ausführung mit Kamera prüfen';

  @override
  String get feedbackQuestion => 'Wie hat sich die Übung angefühlt?';

  @override
  String get feedbackPleasant => 'Angenehm';

  @override
  String get feedbackUnpleasant => 'Unangenehm';

  @override
  String get feedbackPain => 'Schmerz oder neue Symptome (Kribbeln, Schwindel)';

  @override
  String get feedbackPainNote =>
      'Bei „Schmerz“ breche ich die Sitzung ab, sperre die Übung und empfehle eine ärztliche Abklärung.';

  @override
  String videoUrl(String url) {
    return 'Video: $url';
  }

  @override
  String get videoSoon => 'Video folgt';

  @override
  String get videoLater => 'Hier wird die Übung später vorgezeigt.';

  @override
  String get movementTitle => 'Ausführung prüfen';

  @override
  String get movementHint =>
      'Die Kamera wird nur auf deinem Gerät ausgewertet. Es wird nichts gespeichert oder gesendet. Du siehst dich als Puppe, das Kamerabild nur klein zur Kontrolle. Stelle das Gerät so auf, dass du ganz zu sehen bist. Die Abbruchregeln der Übung gelten weiter.';

  @override
  String get movementExtra =>
      'Bei Schmerzen oder Unwohlsein brich die Übung ab und nutze die Feedback-Buttons.';

  @override
  String get movementStartError =>
      'Die Kamera-Auswertung hat nicht funktioniert. Erlaube den Zugriff auf die Kamera im Browser und versuche es noch einmal.';

  @override
  String get movementUnavailable =>
      'Die Kamera-Auswertung ist auf diesem Gerät noch nicht verfügbar.';

  @override
  String get movementStarting => 'Kamera wird gestartet …';

  @override
  String get movementGetReady => 'Geh in Position.';

  @override
  String get movementRecording => 'Aufnahme läuft. Führe die Übung aus.';

  @override
  String get movementDone => 'Fertig';

  @override
  String get movementNotVisible =>
      'Nicht erkennbar. Stelle das Gerät weiter weg und achte auf gutes Licht.';

  @override
  String get movementNoLimits =>
      'Für dieses Kriterium gibt es noch keine Grenzwerte.';

  @override
  String get movementStart => 'Kamera starten';

  @override
  String get movementBack => 'Zurück zur Übung';

  @override
  String get movementAutomatic =>
      'Automatische Prüfung, nicht fachlich geprüft.';

  @override
  String get speechTitle => 'Spracheingabe';

  @override
  String get speechHint =>
      'Die Spracheingabe nutzt die Spracherkennung deines Geräts oder Browsers. Je nach Gerät kann dabei Audio an Server von Google oder Apple gehen. Move Well speichert kein Audio und sendet keines an das eigene Backend. Der erkannte Text erscheint im Feld und wird erst gesendet, wenn du ihn abschickst. Tippen ist immer möglich.';

  @override
  String get speechUnavailable =>
      'Spracheingabe ist auf diesem Gerät nicht verfügbar. Du kannst tippen.';

  @override
  String get speechStop => 'Spracheingabe beenden';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get understood => 'Verstanden';

  @override
  String get storedData => 'Gespeicherte Daten';

  @override
  String profileId(String id) {
    return 'Pseudonyme Profil-ID: $id';
  }

  @override
  String storedSessions(int n) {
    return 'Gespeicherte Sitzungen: $n';
  }

  @override
  String blockedExercises(String list) {
    return 'Gesperrte Übungen: $list';
  }

  @override
  String get none => 'keine';

  @override
  String get close => 'Schließen';

  @override
  String get exportTitle => 'Export (JSON)';

  @override
  String get copy => 'Kopieren';

  @override
  String get deleteAllQuestion => 'Alle Daten löschen?';

  @override
  String get deleteAllText =>
      'Profil, Verlauf, Feedback und gespeicherte Übungssperren werden vollständig gelöscht. Die Einwilligung gilt damit als widerrufen.';

  @override
  String get deleteFinal => 'Endgültig löschen';

  @override
  String get deleted => 'Alle Daten wurden gelöscht.';

  @override
  String get saveHistory => 'Verlauf speichern';

  @override
  String get noStoredData =>
      'Keine gespeicherten Daten. Speichern kannst du beim Start einer Sitzung einschalten. Ohne Einwilligung verfällt alles nach der Sitzung.';

  @override
  String consentGiven(String date) {
    return 'Einwilligung erteilt am $date. Widerruf jederzeit möglich.';
  }

  @override
  String get viewData => 'Gespeicherte Daten ansehen';

  @override
  String get exportData => 'Daten exportieren';

  @override
  String get deleteAllTitle => 'Alle Daten löschen';

  @override
  String get deleteAllNote =>
      'Profil, Verlauf, Feedback und Übungssperren werden vollständig entfernt. Backups werden nach spätestens 30 Tagen überschrieben.';

  @override
  String get speechLocale => 'de_DE';

  @override
  String get movementPending =>
      'Die automatische Auswertung für diese Übung folgt später. Die Aufnahme wurde nicht gespeichert.';

  @override
  String get loginTitle => 'Anmelden';

  @override
  String get registerTitle => 'Registrieren';

  @override
  String get loginIntro => 'Melde dich an, um Move Well zu nutzen.';

  @override
  String get registerIntro =>
      'Erstelle ein Konto. Du brauchst nur einen Benutzernamen und ein Passwort, keine E-Mail.';

  @override
  String get username => 'Benutzername';

  @override
  String get password => 'Passwort';

  @override
  String get passwordRepeat => 'Passwort wiederholen';

  @override
  String get registerButton => 'Konto erstellen';

  @override
  String get toRegister => 'Noch kein Konto? Registrieren';

  @override
  String get toLogin => 'Schon ein Konto? Anmelden';

  @override
  String get registerRules =>
      'Benutzername: 3 bis 32 Zeichen (a–z, 0–9, Punkt, Unterstrich, Bindestrich). Passwort: mindestens 8 Zeichen.';

  @override
  String get loginFailed => 'Benutzername oder Passwort ist falsch.';

  @override
  String get usernameTaken => 'Dieser Benutzername ist schon vergeben.';

  @override
  String get registerInvalid =>
      'Bitte prüfe Benutzername und Passwort (siehe Hinweis).';

  @override
  String get tooManyAttempts =>
      'Zu viele Fehlversuche. Bitte warte eine Minute.';

  @override
  String get passwordMismatch => 'Die Passwörter stimmen nicht überein.';

  @override
  String get sessionExpired =>
      'Deine Anmeldung ist abgelaufen. Bitte melde dich erneut an.';

  @override
  String get logout => 'Abmelden';

  @override
  String get accountTitle => 'Konto';

  @override
  String loggedInAs(String name) {
    return 'Angemeldet als $name';
  }

  @override
  String get deleteAccount => 'Konto löschen';

  @override
  String get deleteAccountQuestion => 'Konto löschen?';

  @override
  String get deleteAccountText =>
      'Dein Konto, dein Verlauf, Feedback und Übungssperren werden vollständig gelöscht. Das lässt sich nicht rückgängig machen.';

  @override
  String get navExercises => 'Übungen';

  @override
  String get catalogTitle => 'Übungskatalog';

  @override
  String get catalogIntro =>
      'Schau dir alle Übungen an. Wählst du selbst eine aus, prüft das Regelwerk vorher, ob sie für dich passt.';

  @override
  String get catalogSearch => 'Übung suchen';

  @override
  String get catalogAll => 'Alle';

  @override
  String get catalogNoEquipment => 'Nur ohne Geräte';

  @override
  String get catalogEmpty => 'Keine Übung gefunden.';

  @override
  String get catalogStart => 'Diese Übung machen';

  @override
  String get catalogFreeHint =>
      'Vor dem Start frage ich kurz dein Alter und mögliche Warnzeichen ab.';

  @override
  String get catalogNotCandidate => 'Passt gerade nicht zu deinen Angaben.';

  @override
  String get catalogBusy => 'Beende zuerst deine aktuelle Sitzung.';

  @override
  String get catalogChooseHint => 'Diese Übung passt zu deinen Angaben.';

  @override
  String get stepsTitle => 'Ablauf';

  @override
  String get equipmentTitle => 'Geräte';

  @override
  String get movementPuppetQuestion => 'Welche Puppe soll dich zeigen?';

  @override
  String get movementPuppetInfo =>
      'Die Puppe bewegt sich wie du. Klein in der Ecke siehst du das Kamerabild, damit du weißt, ob du ganz im Bild bist. Du kannst die Wahl jederzeit ändern.';

  @override
  String get movementPuppetMale => 'Männlich';

  @override
  String get movementPuppetFemale => 'Weiblich';

  @override
  String get movementMirror => 'Spiegeln';

  @override
  String get movementTemplate => 'Vorlage';

  @override
  String get movementYou => 'Du';

  @override
  String get movementRightArm => 'Rechter Arm';

  @override
  String get movementLeftArm => 'Linker Arm';

  @override
  String get movementQualityNone =>
      'Stell dich so hin, dass dich die Kamera ganz sieht.';

  @override
  String get movementQualityPartial =>
      'Nicht ganz im Bild. Geh etwas weiter weg von der Kamera.';

  @override
  String get movementQualityDark => 'Zu dunkel. Mach mehr Licht an.';

  @override
  String get chatLetsGo => 'Los geht’s mit deiner Übung.';

  @override
  String chatYouChose(String names) {
    return 'Ich nehme: $names';
  }

  @override
  String get navAiChat => 'KI-Chat';

  @override
  String get aiChatNotice =>
      'KI-Antworten können Fehler enthalten. Keine Diagnose, keine Behandlung. Übungen startest du im Training oder unter Übungen. Bitte keine Namen oder echten Gesundheitsdaten eingeben.';

  @override
  String get aiChatWelcome =>
      'Hallo! Frag mich alles rund um Bewegung, Haltung und Training, zum Beispiel: „Was hilft bei verspannten Schultern?“';

  @override
  String get aiChatHint => 'Frag mich etwas …';

  @override
  String get aiChatLabel => 'KI';

  @override
  String get aiChatNew => 'Neuer Chat';

  @override
  String get aiChatTyping => 'Schreibt …';
}
