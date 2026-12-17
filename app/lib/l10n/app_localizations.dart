import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
  ];

  /// No description provided for @languageName.
  ///
  /// In de, this message translates to:
  /// **'Deutsch'**
  String get languageName;

  /// No description provided for @languageTooltip.
  ///
  /// In de, this message translates to:
  /// **'Sprache wählen'**
  String get languageTooltip;

  /// No description provided for @aiBadge.
  ///
  /// In de, this message translates to:
  /// **'KI-Assistent'**
  String get aiBadge;

  /// No description provided for @footer.
  ///
  /// In de, this message translates to:
  /// **'KI-Assistent · keine Diagnose · kein Ersatz für ärztliche oder physiotherapeutische Behandlung'**
  String get footer;

  /// No description provided for @navSession.
  ///
  /// In de, this message translates to:
  /// **'Training'**
  String get navSession;

  /// No description provided for @navMyData.
  ///
  /// In de, this message translates to:
  /// **'Meine Daten'**
  String get navMyData;

  /// No description provided for @backendUnreachable.
  ///
  /// In de, this message translates to:
  /// **'Backend nicht erreichbar ({url}).'**
  String backendUnreachable(String url);

  /// No description provided for @welcomeTitle.
  ///
  /// In de, this message translates to:
  /// **'Willkommen bei Move Well'**
  String get welcomeTitle;

  /// No description provided for @welcomeText.
  ///
  /// In de, this message translates to:
  /// **'Ich bin ein KI-Assistent und zeige dir passende Übungen für den ganzen Körper: bei leichten Beschwerden oder zum vorbeugenden Training. Ich stelle keine Diagnosen und ersetze keine Behandlung.'**
  String get welcomeText;

  /// No description provided for @ageConfirm.
  ///
  /// In de, this message translates to:
  /// **'Ich bin 18 Jahre oder älter'**
  String get ageConfirm;

  /// No description provided for @consentTitle.
  ///
  /// In de, this message translates to:
  /// **'Verlauf speichern (optional)'**
  String get consentTitle;

  /// No description provided for @consentText.
  ///
  /// In de, this message translates to:
  /// **'Nur mit deiner ausdrücklichen Einwilligung. Einsicht, Export und Löschung jederzeit möglich. Ohne Speicherung verfällt alles nach der Sitzung.'**
  String get consentText;

  /// No description provided for @next.
  ///
  /// In de, this message translates to:
  /// **'Weiter'**
  String get next;

  /// No description provided for @skip.
  ///
  /// In de, this message translates to:
  /// **'Überspringen'**
  String get skip;

  /// No description provided for @questionProgress.
  ///
  /// In de, this message translates to:
  /// **'Frage {nr} von {total}'**
  String questionProgress(int nr, int total);

  /// No description provided for @endWarnTitle.
  ///
  /// In de, this message translates to:
  /// **'Bitte lass dich ärztlich abklären'**
  String get endWarnTitle;

  /// No description provided for @endAdultsOnly.
  ///
  /// In de, this message translates to:
  /// **'Nur für Erwachsene'**
  String get endAdultsOnly;

  /// No description provided for @endNoExercise.
  ///
  /// In de, this message translates to:
  /// **'Keine passende Übung'**
  String get endNoExercise;

  /// No description provided for @endAborted.
  ///
  /// In de, this message translates to:
  /// **'Übung abgebrochen'**
  String get endAborted;

  /// No description provided for @endStopped.
  ///
  /// In de, this message translates to:
  /// **'Sitzung beendet'**
  String get endStopped;

  /// No description provided for @endDone.
  ///
  /// In de, this message translates to:
  /// **'Sitzung abgeschlossen'**
  String get endDone;

  /// No description provided for @emergencyTitle.
  ///
  /// In de, this message translates to:
  /// **'Notfall?'**
  String get emergencyTitle;

  /// No description provided for @emergencyText.
  ///
  /// In de, this message translates to:
  /// **'Bei Brustschmerz, Atemnot, Sprach- oder Sehstörung oder Lähmung sofort den Notruf wählen: 144 (Österreich) oder 112 (EU).'**
  String get emergencyText;

  /// No description provided for @emergencyCall.
  ///
  /// In de, this message translates to:
  /// **'Notruf 144 anrufen'**
  String get emergencyCall;

  /// No description provided for @endSession.
  ///
  /// In de, this message translates to:
  /// **'Sitzung beenden'**
  String get endSession;

  /// No description provided for @newSession.
  ///
  /// In de, this message translates to:
  /// **'Neue Sitzung'**
  String get newSession;

  /// No description provided for @chatHint.
  ///
  /// In de, this message translates to:
  /// **'Schreib mir, z. B. „mein Nacken zieht seit 3 Tagen“'**
  String get chatHint;

  /// No description provided for @replySuggestion.
  ///
  /// In de, this message translates to:
  /// **'Vorschlag'**
  String get replySuggestion;

  /// No description provided for @replyNote.
  ///
  /// In de, this message translates to:
  /// **'Hinweis'**
  String get replyNote;

  /// No description provided for @accept.
  ///
  /// In de, this message translates to:
  /// **'Übernehmen'**
  String get accept;

  /// No description provided for @draftBadge.
  ///
  /// In de, this message translates to:
  /// **'Uni-Prototyp, nicht fachlich geprüft'**
  String get draftBadge;

  /// No description provided for @yes.
  ///
  /// In de, this message translates to:
  /// **'Ja'**
  String get yes;

  /// No description provided for @no.
  ///
  /// In de, this message translates to:
  /// **'Nein'**
  String get no;

  /// No description provided for @unsureLong.
  ///
  /// In de, this message translates to:
  /// **'Ich bin unsicher'**
  String get unsureLong;

  /// No description provided for @dontKnow.
  ///
  /// In de, this message translates to:
  /// **'Weiß nicht'**
  String get dontKnow;

  /// No description provided for @painNone.
  ///
  /// In de, this message translates to:
  /// **'kein Schmerz'**
  String get painNone;

  /// No description provided for @painWorst.
  ///
  /// In de, this message translates to:
  /// **'stärkster Schmerz'**
  String get painWorst;

  /// No description provided for @numberHint.
  ///
  /// In de, this message translates to:
  /// **'Oder in eigenen Worten beschreiben'**
  String get numberHint;

  /// No description provided for @textHint.
  ///
  /// In de, this message translates to:
  /// **'Zum Beispiel: Seit ein paar Tagen zieht es im Nacken, vor allem abends.'**
  String get textHint;

  /// No description provided for @yesNoTextHint.
  ///
  /// In de, this message translates to:
  /// **'Oder frei beschreiben'**
  String get yesNoTextHint;

  /// No description provided for @chooseAnswer.
  ///
  /// In de, this message translates to:
  /// **'Bitte wähle eine der Antworten.'**
  String get chooseAnswer;

  /// No description provided for @unsureNote.
  ///
  /// In de, this message translates to:
  /// **'Wenn du unsicher bist, gehe ich vorsichtig vor und empfehle eine ärztliche Abklärung.'**
  String get unsureNote;

  /// No description provided for @bodyLoading.
  ///
  /// In de, this message translates to:
  /// **'Körpermodell wird geladen …'**
  String get bodyLoading;

  /// No description provided for @bodyLoadError.
  ///
  /// In de, this message translates to:
  /// **'Körpermodell konnte nicht geladen werden.'**
  String get bodyLoadError;

  /// No description provided for @bodyFront.
  ///
  /// In de, this message translates to:
  /// **'Vorne'**
  String get bodyFront;

  /// No description provided for @bodyBack.
  ///
  /// In de, this message translates to:
  /// **'Hinten'**
  String get bodyBack;

  /// No description provided for @sideRight.
  ///
  /// In de, this message translates to:
  /// **'rechts'**
  String get sideRight;

  /// No description provided for @sideLeft.
  ///
  /// In de, this message translates to:
  /// **'links'**
  String get sideLeft;

  /// No description provided for @remove.
  ///
  /// In de, this message translates to:
  /// **'Entfernen'**
  String get remove;

  /// No description provided for @nothingSelected.
  ///
  /// In de, this message translates to:
  /// **'Noch nichts ausgewählt.'**
  String get nothingSelected;

  /// No description provided for @noEquipment.
  ///
  /// In de, this message translates to:
  /// **'ohne Geräte'**
  String get noEquipment;

  /// No description provided for @equipment.
  ///
  /// In de, this message translates to:
  /// **'Geräte: {list}'**
  String equipment(String list);

  /// No description provided for @chooseExercisesTitle.
  ///
  /// In de, this message translates to:
  /// **'Wähle deine Übungen'**
  String get chooseExercisesTitle;

  /// No description provided for @choiceOne.
  ///
  /// In de, this message translates to:
  /// **'Zu deinen Angaben passt eine Übung.'**
  String get choiceOne;

  /// No description provided for @choiceMany.
  ///
  /// In de, this message translates to:
  /// **'{n} Übungen passen zu deinen Angaben. Wähle 1 bis {max} aus, in der Reihenfolge, in der du sie machen möchtest.'**
  String choiceMany(int n, int max);

  /// No description provided for @chooseExercises.
  ///
  /// In de, this message translates to:
  /// **'Übungen wählen'**
  String get chooseExercises;

  /// No description provided for @letsGo.
  ///
  /// In de, this message translates to:
  /// **'Los geht\'s ({n})'**
  String letsGo(int n);

  /// No description provided for @exerciseProgress.
  ///
  /// In de, this message translates to:
  /// **'Übung {current} von {total} · {id}'**
  String exerciseProgress(int current, int total, String id);

  /// No description provided for @stepProgress.
  ///
  /// In de, this message translates to:
  /// **'Schritt {current} von {total}'**
  String stepProgress(int current, int total);

  /// No description provided for @youNeed.
  ///
  /// In de, this message translates to:
  /// **'Du brauchst: {list}'**
  String youNeed(String list);

  /// No description provided for @stopAt.
  ///
  /// In de, this message translates to:
  /// **'Sofort abbrechen bei: {list}.'**
  String stopAt(String list);

  /// No description provided for @source.
  ///
  /// In de, this message translates to:
  /// **'Quelle: {source}'**
  String source(String source);

  /// No description provided for @finishExercise.
  ///
  /// In de, this message translates to:
  /// **'Übung abschließen'**
  String get finishExercise;

  /// No description provided for @nextStep.
  ///
  /// In de, this message translates to:
  /// **'Nächster Schritt'**
  String get nextStep;

  /// No description provided for @abortExercise.
  ///
  /// In de, this message translates to:
  /// **'Übung abbrechen'**
  String get abortExercise;

  /// No description provided for @targetsTitle.
  ///
  /// In de, this message translates to:
  /// **'Diese Muskeln werden angesprochen'**
  String get targetsTitle;

  /// No description provided for @movementCheck.
  ///
  /// In de, this message translates to:
  /// **'Ausführung mit Kamera prüfen'**
  String get movementCheck;

  /// No description provided for @feedbackQuestion.
  ///
  /// In de, this message translates to:
  /// **'Wie hat sich die Übung angefühlt?'**
  String get feedbackQuestion;

  /// No description provided for @feedbackPleasant.
  ///
  /// In de, this message translates to:
  /// **'Angenehm'**
  String get feedbackPleasant;

  /// No description provided for @feedbackUnpleasant.
  ///
  /// In de, this message translates to:
  /// **'Unangenehm'**
  String get feedbackUnpleasant;

  /// No description provided for @feedbackPain.
  ///
  /// In de, this message translates to:
  /// **'Schmerz oder neue Symptome (Kribbeln, Schwindel)'**
  String get feedbackPain;

  /// No description provided for @feedbackPainNote.
  ///
  /// In de, this message translates to:
  /// **'Bei „Schmerz“ breche ich die Sitzung ab, sperre die Übung und empfehle eine ärztliche Abklärung.'**
  String get feedbackPainNote;

  /// No description provided for @videoUrl.
  ///
  /// In de, this message translates to:
  /// **'Video: {url}'**
  String videoUrl(String url);

  /// No description provided for @videoSoon.
  ///
  /// In de, this message translates to:
  /// **'Video folgt'**
  String get videoSoon;

  /// No description provided for @videoLater.
  ///
  /// In de, this message translates to:
  /// **'Hier wird die Übung später vorgezeigt.'**
  String get videoLater;

  /// No description provided for @movementTitle.
  ///
  /// In de, this message translates to:
  /// **'Ausführung prüfen'**
  String get movementTitle;

  /// No description provided for @movementHint.
  ///
  /// In de, this message translates to:
  /// **'Die Kamera wird nur auf deinem Gerät ausgewertet. Es wird nichts gespeichert oder gesendet. Du siehst dich als Puppe, das Kamerabild nur klein zur Kontrolle. Stelle das Gerät so auf, dass du ganz zu sehen bist. Die Abbruchregeln der Übung gelten weiter.'**
  String get movementHint;

  /// No description provided for @movementExtra.
  ///
  /// In de, this message translates to:
  /// **'Bei Schmerzen oder Unwohlsein brich die Übung ab und nutze die Feedback-Buttons.'**
  String get movementExtra;

  /// No description provided for @movementStartError.
  ///
  /// In de, this message translates to:
  /// **'Die Kamera-Auswertung hat nicht funktioniert. Erlaube den Zugriff auf die Kamera im Browser und versuche es noch einmal.'**
  String get movementStartError;

  /// No description provided for @movementUnavailable.
  ///
  /// In de, this message translates to:
  /// **'Die Kamera-Auswertung ist auf diesem Gerät noch nicht verfügbar.'**
  String get movementUnavailable;

  /// No description provided for @movementStarting.
  ///
  /// In de, this message translates to:
  /// **'Kamera wird gestartet …'**
  String get movementStarting;

  /// No description provided for @movementGetReady.
  ///
  /// In de, this message translates to:
  /// **'Geh in Position.'**
  String get movementGetReady;

  /// No description provided for @movementRecording.
  ///
  /// In de, this message translates to:
  /// **'Aufnahme läuft. Führe die Übung aus.'**
  String get movementRecording;

  /// No description provided for @movementDone.
  ///
  /// In de, this message translates to:
  /// **'Fertig'**
  String get movementDone;

  /// No description provided for @movementNotVisible.
  ///
  /// In de, this message translates to:
  /// **'Nicht erkennbar. Stelle das Gerät weiter weg und achte auf gutes Licht.'**
  String get movementNotVisible;

  /// No description provided for @movementNoLimits.
  ///
  /// In de, this message translates to:
  /// **'Für dieses Kriterium gibt es noch keine Grenzwerte.'**
  String get movementNoLimits;

  /// No description provided for @movementStart.
  ///
  /// In de, this message translates to:
  /// **'Kamera starten'**
  String get movementStart;

  /// No description provided for @movementBack.
  ///
  /// In de, this message translates to:
  /// **'Zurück zur Übung'**
  String get movementBack;

  /// No description provided for @movementAutomatic.
  ///
  /// In de, this message translates to:
  /// **'Automatische Prüfung, nicht fachlich geprüft.'**
  String get movementAutomatic;

  /// No description provided for @speechTitle.
  ///
  /// In de, this message translates to:
  /// **'Spracheingabe'**
  String get speechTitle;

  /// No description provided for @speechHint.
  ///
  /// In de, this message translates to:
  /// **'Die Spracheingabe nutzt die Spracherkennung deines Geräts oder Browsers. Je nach Gerät kann dabei Audio an Server von Google oder Apple gehen. Move Well speichert kein Audio und sendet keines an das eigene Backend. Der erkannte Text erscheint im Feld und wird erst gesendet, wenn du ihn abschickst. Tippen ist immer möglich.'**
  String get speechHint;

  /// No description provided for @speechUnavailable.
  ///
  /// In de, this message translates to:
  /// **'Spracheingabe ist auf diesem Gerät nicht verfügbar. Du kannst tippen.'**
  String get speechUnavailable;

  /// No description provided for @speechStop.
  ///
  /// In de, this message translates to:
  /// **'Spracheingabe beenden'**
  String get speechStop;

  /// No description provided for @cancel.
  ///
  /// In de, this message translates to:
  /// **'Abbrechen'**
  String get cancel;

  /// No description provided for @understood.
  ///
  /// In de, this message translates to:
  /// **'Verstanden'**
  String get understood;

  /// No description provided for @storedData.
  ///
  /// In de, this message translates to:
  /// **'Gespeicherte Daten'**
  String get storedData;

  /// No description provided for @profileId.
  ///
  /// In de, this message translates to:
  /// **'Pseudonyme Profil-ID: {id}'**
  String profileId(String id);

  /// No description provided for @storedSessions.
  ///
  /// In de, this message translates to:
  /// **'Gespeicherte Sitzungen: {n}'**
  String storedSessions(int n);

  /// No description provided for @blockedExercises.
  ///
  /// In de, this message translates to:
  /// **'Gesperrte Übungen: {list}'**
  String blockedExercises(String list);

  /// No description provided for @none.
  ///
  /// In de, this message translates to:
  /// **'keine'**
  String get none;

  /// No description provided for @close.
  ///
  /// In de, this message translates to:
  /// **'Schließen'**
  String get close;

  /// No description provided for @exportTitle.
  ///
  /// In de, this message translates to:
  /// **'Export (JSON)'**
  String get exportTitle;

  /// No description provided for @copy.
  ///
  /// In de, this message translates to:
  /// **'Kopieren'**
  String get copy;

  /// No description provided for @deleteAllQuestion.
  ///
  /// In de, this message translates to:
  /// **'Alle Daten löschen?'**
  String get deleteAllQuestion;

  /// No description provided for @deleteAllText.
  ///
  /// In de, this message translates to:
  /// **'Profil, Verlauf, Feedback und gespeicherte Übungssperren werden vollständig gelöscht. Die Einwilligung gilt damit als widerrufen.'**
  String get deleteAllText;

  /// No description provided for @deleteFinal.
  ///
  /// In de, this message translates to:
  /// **'Endgültig löschen'**
  String get deleteFinal;

  /// No description provided for @deleted.
  ///
  /// In de, this message translates to:
  /// **'Alle Daten wurden gelöscht.'**
  String get deleted;

  /// No description provided for @saveHistory.
  ///
  /// In de, this message translates to:
  /// **'Verlauf speichern'**
  String get saveHistory;

  /// No description provided for @noStoredData.
  ///
  /// In de, this message translates to:
  /// **'Keine gespeicherten Daten. Speichern kannst du beim Start einer Sitzung einschalten. Ohne Einwilligung verfällt alles nach der Sitzung.'**
  String get noStoredData;

  /// No description provided for @consentGiven.
  ///
  /// In de, this message translates to:
  /// **'Einwilligung erteilt am {date}. Widerruf jederzeit möglich.'**
  String consentGiven(String date);

  /// No description provided for @viewData.
  ///
  /// In de, this message translates to:
  /// **'Gespeicherte Daten ansehen'**
  String get viewData;

  /// No description provided for @exportData.
  ///
  /// In de, this message translates to:
  /// **'Daten exportieren'**
  String get exportData;

  /// No description provided for @deleteAllTitle.
  ///
  /// In de, this message translates to:
  /// **'Alle Daten löschen'**
  String get deleteAllTitle;

  /// No description provided for @deleteAllNote.
  ///
  /// In de, this message translates to:
  /// **'Profil, Verlauf, Feedback und Übungssperren werden vollständig entfernt. Backups werden nach spätestens 30 Tagen überschrieben.'**
  String get deleteAllNote;

  /// Sprache der Spracherkennung (speech_to_text localeId)
  ///
  /// In de, this message translates to:
  /// **'de_DE'**
  String get speechLocale;

  /// No description provided for @movementPending.
  ///
  /// In de, this message translates to:
  /// **'Die automatische Auswertung für diese Übung folgt später. Die Aufnahme wurde nicht gespeichert.'**
  String get movementPending;

  /// No description provided for @loginTitle.
  ///
  /// In de, this message translates to:
  /// **'Anmelden'**
  String get loginTitle;

  /// No description provided for @registerTitle.
  ///
  /// In de, this message translates to:
  /// **'Registrieren'**
  String get registerTitle;

  /// No description provided for @loginIntro.
  ///
  /// In de, this message translates to:
  /// **'Melde dich an, um Move Well zu nutzen.'**
  String get loginIntro;

  /// No description provided for @registerIntro.
  ///
  /// In de, this message translates to:
  /// **'Erstelle ein Konto. Du brauchst nur einen Benutzernamen und ein Passwort, keine E-Mail.'**
  String get registerIntro;

  /// No description provided for @username.
  ///
  /// In de, this message translates to:
  /// **'Benutzername'**
  String get username;

  /// No description provided for @password.
  ///
  /// In de, this message translates to:
  /// **'Passwort'**
  String get password;

  /// No description provided for @passwordRepeat.
  ///
  /// In de, this message translates to:
  /// **'Passwort wiederholen'**
  String get passwordRepeat;

  /// No description provided for @registerButton.
  ///
  /// In de, this message translates to:
  /// **'Konto erstellen'**
  String get registerButton;

  /// No description provided for @toRegister.
  ///
  /// In de, this message translates to:
  /// **'Noch kein Konto? Registrieren'**
  String get toRegister;

  /// No description provided for @toLogin.
  ///
  /// In de, this message translates to:
  /// **'Schon ein Konto? Anmelden'**
  String get toLogin;

  /// No description provided for @registerRules.
  ///
  /// In de, this message translates to:
  /// **'Benutzername: 3 bis 32 Zeichen (a–z, 0–9, Punkt, Unterstrich, Bindestrich). Passwort: mindestens 8 Zeichen.'**
  String get registerRules;

  /// No description provided for @loginFailed.
  ///
  /// In de, this message translates to:
  /// **'Benutzername oder Passwort ist falsch.'**
  String get loginFailed;

  /// No description provided for @usernameTaken.
  ///
  /// In de, this message translates to:
  /// **'Dieser Benutzername ist schon vergeben.'**
  String get usernameTaken;

  /// No description provided for @registerInvalid.
  ///
  /// In de, this message translates to:
  /// **'Bitte prüfe Benutzername und Passwort (siehe Hinweis).'**
  String get registerInvalid;

  /// No description provided for @tooManyAttempts.
  ///
  /// In de, this message translates to:
  /// **'Zu viele Fehlversuche. Bitte warte eine Minute.'**
  String get tooManyAttempts;

  /// No description provided for @passwordMismatch.
  ///
  /// In de, this message translates to:
  /// **'Die Passwörter stimmen nicht überein.'**
  String get passwordMismatch;

  /// No description provided for @sessionExpired.
  ///
  /// In de, this message translates to:
  /// **'Deine Anmeldung ist abgelaufen. Bitte melde dich erneut an.'**
  String get sessionExpired;

  /// No description provided for @logout.
  ///
  /// In de, this message translates to:
  /// **'Abmelden'**
  String get logout;

  /// No description provided for @accountTitle.
  ///
  /// In de, this message translates to:
  /// **'Konto'**
  String get accountTitle;

  /// No description provided for @loggedInAs.
  ///
  /// In de, this message translates to:
  /// **'Angemeldet als {name}'**
  String loggedInAs(String name);

  /// No description provided for @deleteAccount.
  ///
  /// In de, this message translates to:
  /// **'Konto löschen'**
  String get deleteAccount;

  /// No description provided for @deleteAccountQuestion.
  ///
  /// In de, this message translates to:
  /// **'Konto löschen?'**
  String get deleteAccountQuestion;

  /// No description provided for @deleteAccountText.
  ///
  /// In de, this message translates to:
  /// **'Dein Konto, dein Verlauf, Feedback und Übungssperren werden vollständig gelöscht. Das lässt sich nicht rückgängig machen.'**
  String get deleteAccountText;

  /// No description provided for @navExercises.
  ///
  /// In de, this message translates to:
  /// **'Übungen'**
  String get navExercises;

  /// No description provided for @catalogTitle.
  ///
  /// In de, this message translates to:
  /// **'Übungskatalog'**
  String get catalogTitle;

  /// No description provided for @catalogIntro.
  ///
  /// In de, this message translates to:
  /// **'Schau dir alle Übungen an. Wählst du selbst eine aus, prüft das Regelwerk vorher, ob sie für dich passt.'**
  String get catalogIntro;

  /// No description provided for @catalogSearch.
  ///
  /// In de, this message translates to:
  /// **'Übung suchen'**
  String get catalogSearch;

  /// No description provided for @catalogAll.
  ///
  /// In de, this message translates to:
  /// **'Alle'**
  String get catalogAll;

  /// No description provided for @catalogNoEquipment.
  ///
  /// In de, this message translates to:
  /// **'Nur ohne Geräte'**
  String get catalogNoEquipment;

  /// No description provided for @catalogEmpty.
  ///
  /// In de, this message translates to:
  /// **'Keine Übung gefunden.'**
  String get catalogEmpty;

  /// No description provided for @catalogStart.
  ///
  /// In de, this message translates to:
  /// **'Diese Übung machen'**
  String get catalogStart;

  /// No description provided for @catalogFreeHint.
  ///
  /// In de, this message translates to:
  /// **'Vor dem Start frage ich kurz dein Alter und mögliche Warnzeichen ab.'**
  String get catalogFreeHint;

  /// No description provided for @catalogNotCandidate.
  ///
  /// In de, this message translates to:
  /// **'Passt gerade nicht zu deinen Angaben.'**
  String get catalogNotCandidate;

  /// No description provided for @catalogBusy.
  ///
  /// In de, this message translates to:
  /// **'Beende zuerst deine aktuelle Sitzung.'**
  String get catalogBusy;

  /// No description provided for @catalogChooseHint.
  ///
  /// In de, this message translates to:
  /// **'Diese Übung passt zu deinen Angaben.'**
  String get catalogChooseHint;

  /// No description provided for @stepsTitle.
  ///
  /// In de, this message translates to:
  /// **'Ablauf'**
  String get stepsTitle;

  /// No description provided for @equipmentTitle.
  ///
  /// In de, this message translates to:
  /// **'Geräte'**
  String get equipmentTitle;

  /// No description provided for @movementPuppetQuestion.
  ///
  /// In de, this message translates to:
  /// **'Welche Puppe soll dich zeigen?'**
  String get movementPuppetQuestion;

  /// No description provided for @movementPuppetInfo.
  ///
  /// In de, this message translates to:
  /// **'Die Puppe bewegt sich wie du. Klein in der Ecke siehst du das Kamerabild, damit du weißt, ob du ganz im Bild bist. Du kannst die Wahl jederzeit ändern.'**
  String get movementPuppetInfo;

  /// No description provided for @movementPuppetMale.
  ///
  /// In de, this message translates to:
  /// **'Männlich'**
  String get movementPuppetMale;

  /// No description provided for @movementPuppetFemale.
  ///
  /// In de, this message translates to:
  /// **'Weiblich'**
  String get movementPuppetFemale;

  /// No description provided for @movementMirror.
  ///
  /// In de, this message translates to:
  /// **'Spiegeln'**
  String get movementMirror;

  /// No description provided for @movementTemplate.
  ///
  /// In de, this message translates to:
  /// **'Vorlage'**
  String get movementTemplate;

  /// No description provided for @movementYou.
  ///
  /// In de, this message translates to:
  /// **'Du'**
  String get movementYou;

  /// No description provided for @movementRightArm.
  ///
  /// In de, this message translates to:
  /// **'Rechter Arm'**
  String get movementRightArm;

  /// No description provided for @movementLeftArm.
  ///
  /// In de, this message translates to:
  /// **'Linker Arm'**
  String get movementLeftArm;

  /// No description provided for @movementQualityNone.
  ///
  /// In de, this message translates to:
  /// **'Stell dich so hin, dass dich die Kamera ganz sieht.'**
  String get movementQualityNone;

  /// No description provided for @movementQualityPartial.
  ///
  /// In de, this message translates to:
  /// **'Nicht ganz im Bild. Geh etwas weiter weg von der Kamera.'**
  String get movementQualityPartial;

  /// No description provided for @movementQualityDark.
  ///
  /// In de, this message translates to:
  /// **'Zu dunkel. Mach mehr Licht an.'**
  String get movementQualityDark;

  /// No description provided for @chatLetsGo.
  ///
  /// In de, this message translates to:
  /// **'Los geht’s mit deiner Übung.'**
  String get chatLetsGo;

  /// No description provided for @chatYouChose.
  ///
  /// In de, this message translates to:
  /// **'Ich nehme: {names}'**
  String chatYouChose(String names);

  /// No description provided for @navAiChat.
  ///
  /// In de, this message translates to:
  /// **'KI-Chat'**
  String get navAiChat;

  /// No description provided for @aiChatNotice.
  ///
  /// In de, this message translates to:
  /// **'KI-Antworten können Fehler enthalten. Keine Diagnose, keine Behandlung. Übungen startest du im Training oder unter Übungen. Bitte keine Namen oder echten Gesundheitsdaten eingeben.'**
  String get aiChatNotice;

  /// No description provided for @aiChatWelcome.
  ///
  /// In de, this message translates to:
  /// **'Hallo! Frag mich alles rund um Bewegung, Haltung und Training, zum Beispiel: „Was hilft bei verspannten Schultern?“'**
  String get aiChatWelcome;

  /// No description provided for @aiChatHint.
  ///
  /// In de, this message translates to:
  /// **'Frag mich etwas …'**
  String get aiChatHint;

  /// No description provided for @aiChatLabel.
  ///
  /// In de, this message translates to:
  /// **'KI'**
  String get aiChatLabel;

  /// No description provided for @aiChatNew.
  ///
  /// In de, this message translates to:
  /// **'Neuer Chat'**
  String get aiChatNew;

  /// No description provided for @aiChatTyping.
  ///
  /// In de, this message translates to:
  /// **'Schreibt …'**
  String get aiChatTyping;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['de', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
