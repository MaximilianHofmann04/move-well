// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get languageName => 'English';

  @override
  String get languageTooltip => 'Choose language';

  @override
  String get aiBadge => 'AI assistant';

  @override
  String get footer =>
      'AI assistant · no diagnosis · no substitute for medical or physiotherapy treatment';

  @override
  String get navSession => 'Training';

  @override
  String get navMyData => 'My data';

  @override
  String backendUnreachable(String url) {
    return 'Backend not reachable ($url).';
  }

  @override
  String get welcomeTitle => 'Welcome to Move Well';

  @override
  String get welcomeText =>
      'I am an AI assistant and show you suitable exercises for the whole body: for mild complaints or for preventive training. I do not make diagnoses and do not replace treatment.';

  @override
  String get ageConfirm => 'I am 18 years or older';

  @override
  String get consentTitle => 'Save history (optional)';

  @override
  String get consentText =>
      'Only with your explicit consent. You can view, export and delete it at any time. Without saving, everything expires after the session.';

  @override
  String get next => 'Continue';

  @override
  String get skip => 'Skip';

  @override
  String questionProgress(int nr, int total) {
    return 'Question $nr of $total';
  }

  @override
  String get endWarnTitle => 'Please get checked by a doctor';

  @override
  String get endAdultsOnly => 'Adults only';

  @override
  String get endNoExercise => 'No matching exercise';

  @override
  String get endAborted => 'Exercise stopped';

  @override
  String get endStopped => 'Session ended';

  @override
  String get endDone => 'Session completed';

  @override
  String get emergencyTitle => 'Emergency?';

  @override
  String get emergencyText =>
      'If you have chest pain, shortness of breath, speech or vision problems or paralysis, call the emergency number immediately: 144 (Austria) or 112 (EU).';

  @override
  String get emergencyCall => 'Call emergency number 144';

  @override
  String get endSession => 'End session';

  @override
  String get newSession => 'New session';

  @override
  String get chatHint =>
      'Write to me, e.g. “my neck has been tight for 3 days”';

  @override
  String get replySuggestion => 'Suggestion';

  @override
  String get replyNote => 'Note';

  @override
  String get accept => 'Accept';

  @override
  String get draftBadge => 'University prototype, not professionally reviewed';

  @override
  String get yes => 'Yes';

  @override
  String get no => 'No';

  @override
  String get unsureLong => 'I am not sure';

  @override
  String get dontKnow => 'Don\'t know';

  @override
  String get painNone => 'no pain';

  @override
  String get painWorst => 'worst pain';

  @override
  String get numberHint => 'Or describe in your own words';

  @override
  String get textHint =>
      'For example: My neck has felt tight for a few days, especially in the evening.';

  @override
  String get yesNoTextHint => 'Or describe freely';

  @override
  String get chooseAnswer => 'Please choose one of the answers.';

  @override
  String get unsureNote =>
      'If you are not sure, I will be cautious and recommend a medical check-up.';

  @override
  String get bodyLoading => 'Loading body model …';

  @override
  String get bodyLoadError => 'The body model could not be loaded.';

  @override
  String get bodyFront => 'Front';

  @override
  String get bodyBack => 'Back';

  @override
  String get sideRight => 'right';

  @override
  String get sideLeft => 'left';

  @override
  String get remove => 'Remove';

  @override
  String get nothingSelected => 'Nothing selected yet.';

  @override
  String get noEquipment => 'no equipment';

  @override
  String equipment(String list) {
    return 'Equipment: $list';
  }

  @override
  String get chooseExercisesTitle => 'Choose your exercises';

  @override
  String get choiceOne => 'One exercise matches your answers.';

  @override
  String choiceMany(int n, int max) {
    return '$n exercises match your answers. Choose 1 to $max, in the order you want to do them.';
  }

  @override
  String get chooseExercises => 'Choose exercises';

  @override
  String letsGo(int n) {
    return 'Let\'s go ($n)';
  }

  @override
  String exerciseProgress(int current, int total, String id) {
    return 'Exercise $current of $total · $id';
  }

  @override
  String stepProgress(int current, int total) {
    return 'Step $current of $total';
  }

  @override
  String youNeed(String list) {
    return 'You need: $list';
  }

  @override
  String stopAt(String list) {
    return 'Stop immediately if: $list.';
  }

  @override
  String source(String source) {
    return 'Source: $source';
  }

  @override
  String get finishExercise => 'Finish exercise';

  @override
  String get nextStep => 'Next step';

  @override
  String get abortExercise => 'Stop exercise';

  @override
  String get targetsTitle => 'These muscles are worked';

  @override
  String get movementCheck => 'Check with camera';

  @override
  String get feedbackQuestion => 'How did the exercise feel?';

  @override
  String get feedbackPleasant => 'Comfortable';

  @override
  String get feedbackUnpleasant => 'Uncomfortable';

  @override
  String get feedbackPain => 'Pain or new symptoms (tingling, dizziness)';

  @override
  String get feedbackPainNote =>
      'If you choose “pain”, I will end the session, block the exercise and recommend a medical check-up.';

  @override
  String videoUrl(String url) {
    return 'Video: $url';
  }

  @override
  String get videoSoon => 'Video coming soon';

  @override
  String get videoLater => 'The exercise will be demonstrated here later.';

  @override
  String get movementTitle => 'Check your form';

  @override
  String get movementHint =>
      'The camera is only analysed on your device. Nothing is saved or sent. You see yourself as a figure, with a small camera image for checking. Place the device so that your whole body is visible. The exercise\'s stop rules still apply.';

  @override
  String get movementExtra =>
      'If you feel pain or discomfort, stop the exercise and use the feedback buttons.';

  @override
  String get movementStartError =>
      'The camera analysis did not work. Allow camera access in the browser and try again.';

  @override
  String get movementUnavailable =>
      'Camera analysis is not available on this device yet.';

  @override
  String get movementStarting => 'Starting camera …';

  @override
  String get movementGetReady => 'Get into position.';

  @override
  String get movementRecording => 'Recording. Do the exercise.';

  @override
  String get movementDone => 'Done';

  @override
  String get movementNotVisible =>
      'Not visible. Move the device further away and make sure there is good light.';

  @override
  String get movementNoLimits => 'There are no limits for this criterion yet.';

  @override
  String get movementStart => 'Start camera';

  @override
  String get movementBack => 'Back to the exercise';

  @override
  String get movementAutomatic =>
      'Automatic check, not professionally reviewed.';

  @override
  String get speechTitle => 'Voice input';

  @override
  String get speechHint =>
      'Voice input uses the speech recognition of your device or browser. Depending on the device, audio may be sent to servers of Google or Apple. Move Well does not store any audio and does not send any to its own backend. The recognised text appears in the field and is only sent when you submit it. Typing is always possible.';

  @override
  String get speechUnavailable =>
      'Voice input is not available on this device. You can type.';

  @override
  String get speechStop => 'Stop voice input';

  @override
  String get cancel => 'Cancel';

  @override
  String get understood => 'Got it';

  @override
  String get storedData => 'Stored data';

  @override
  String profileId(String id) {
    return 'Pseudonymous profile ID: $id';
  }

  @override
  String storedSessions(int n) {
    return 'Stored sessions: $n';
  }

  @override
  String blockedExercises(String list) {
    return 'Blocked exercises: $list';
  }

  @override
  String get none => 'none';

  @override
  String get close => 'Close';

  @override
  String get exportTitle => 'Export (JSON)';

  @override
  String get copy => 'Copy';

  @override
  String get deleteAllQuestion => 'Delete all data?';

  @override
  String get deleteAllText =>
      'Profile, history, feedback and stored exercise blocks will be deleted completely. This withdraws your consent.';

  @override
  String get deleteFinal => 'Delete permanently';

  @override
  String get deleted => 'All data has been deleted.';

  @override
  String get saveHistory => 'Save history';

  @override
  String get noStoredData =>
      'No stored data. You can turn on saving when you start a session. Without consent, everything expires after the session.';

  @override
  String consentGiven(String date) {
    return 'Consent given on $date. You can withdraw it at any time.';
  }

  @override
  String get viewData => 'View stored data';

  @override
  String get exportData => 'Export data';

  @override
  String get deleteAllTitle => 'Delete all data';

  @override
  String get deleteAllNote =>
      'Profile, history, feedback and exercise blocks are removed completely. Backups are overwritten after 30 days at the latest.';

  @override
  String get speechLocale => 'en_GB';

  @override
  String get movementPending =>
      'Automatic analysis for this exercise will follow later. The recording was not saved.';

  @override
  String get loginTitle => 'Log in';

  @override
  String get registerTitle => 'Sign up';

  @override
  String get loginIntro => 'Log in to use Move Well.';

  @override
  String get registerIntro =>
      'Create an account. You only need a username and a password, no email.';

  @override
  String get username => 'Username';

  @override
  String get password => 'Password';

  @override
  String get passwordRepeat => 'Repeat password';

  @override
  String get registerButton => 'Create account';

  @override
  String get toRegister => 'No account yet? Sign up';

  @override
  String get toLogin => 'Already have an account? Log in';

  @override
  String get registerRules =>
      'Username: 3 to 32 characters (a–z, 0–9, dot, underscore, hyphen). Password: at least 8 characters.';

  @override
  String get loginFailed => 'Username or password is incorrect.';

  @override
  String get usernameTaken => 'This username is already taken.';

  @override
  String get registerInvalid =>
      'Please check username and password (see note).';

  @override
  String get tooManyAttempts =>
      'Too many failed attempts. Please wait a minute.';

  @override
  String get passwordMismatch => 'The passwords do not match.';

  @override
  String get sessionExpired => 'Your login has expired. Please log in again.';

  @override
  String get logout => 'Log out';

  @override
  String get accountTitle => 'Account';

  @override
  String loggedInAs(String name) {
    return 'Logged in as $name';
  }

  @override
  String get deleteAccount => 'Delete account';

  @override
  String get deleteAccountQuestion => 'Delete account?';

  @override
  String get deleteAccountText =>
      'Your account, history, feedback and exercise blocks will be deleted completely. This cannot be undone.';

  @override
  String get navExercises => 'Exercises';

  @override
  String get catalogTitle => 'Exercise catalogue';

  @override
  String get catalogIntro =>
      'Browse all exercises. If you choose one yourself, the rules first check whether it suits you.';

  @override
  String get catalogSearch => 'Search exercises';

  @override
  String get catalogAll => 'All';

  @override
  String get catalogNoEquipment => 'No equipment only';

  @override
  String get catalogEmpty => 'No exercise found.';

  @override
  String get catalogStart => 'Do this exercise';

  @override
  String get catalogFreeHint =>
      'Before you start, I will briefly ask about your age and possible warning signs.';

  @override
  String get catalogNotCandidate => 'Doesn\'t fit your answers right now.';

  @override
  String get catalogBusy => 'Finish your current session first.';

  @override
  String get catalogChooseHint => 'This exercise fits your answers.';

  @override
  String get stepsTitle => 'Steps';

  @override
  String get equipmentTitle => 'Equipment';

  @override
  String get movementPuppetQuestion => 'Which figure should show you?';

  @override
  String get movementPuppetInfo =>
      'The figure moves like you do. A small camera image in the corner shows whether you are fully in view. You can change this at any time.';

  @override
  String get movementPuppetMale => 'Male';

  @override
  String get movementPuppetFemale => 'Female';

  @override
  String get movementMirror => 'Mirror';

  @override
  String get movementTemplate => 'Example';

  @override
  String get movementYou => 'You';

  @override
  String get movementRightArm => 'Right arm';

  @override
  String get movementLeftArm => 'Left arm';

  @override
  String get movementQualityNone =>
      'Stand so that the camera can see all of you.';

  @override
  String get movementQualityPartial =>
      'Not fully in view. Step a little further away from the camera.';

  @override
  String get movementQualityDark => 'Too dark. Turn on more light.';

  @override
  String get chatLetsGo => 'Let’s start your exercise.';

  @override
  String chatYouChose(String names) {
    return 'I’ll take: $names';
  }

  @override
  String get navAiChat => 'AI chat';

  @override
  String get aiChatNotice =>
      'AI answers can contain mistakes. No diagnosis, no treatment. Start exercises in Training or under Exercises. Please do not enter names or real health data.';

  @override
  String get aiChatWelcome =>
      'Hi! Ask me anything about movement, posture and training, for example: “What helps with tight shoulders?”';

  @override
  String get aiChatHint => 'Ask me something …';

  @override
  String get aiChatLabel => 'AI';

  @override
  String get aiChatNew => 'New chat';

  @override
  String get aiChatTyping => 'Typing …';
}
