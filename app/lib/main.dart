import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'api/api_client.dart';
import 'api/token_storage.dart';
import 'auth/auth_controller.dart';
import 'l10n/l10n.dart';
import 'screens/ai_chat_screen.dart';
import 'screens/catalog_screen.dart';
import 'screens/login_screen.dart';
import 'screens/my_data_screen.dart';
import 'screens/session_screen.dart';
import 'theme.dart';
import 'widgets/language_menu.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final language = await LanguageController.load(PrefsLanguageStorage());
  final api = HttpApiClient();
  final auth = AuthController(api, PrefsTokenStorage());
  await auth.restore(); // gespeichertes Token prüfen (02-dialog.md, Abschnitt 2c)
  runApp(MoveWellApp(api: api, auth: auth, language: language));
}

class MoveWellApp extends StatefulWidget {
  final ApiClient api;

  /// Anmeldung (02-dialog.md, Abschnitt 2c). Ohne Konto zeigt die App nur den Anmelde-Screen.
  final AuthController auth;

  /// Sprachauswahl (02-dialog.md, Abschnitt 2b). Ohne Angabe Deutsch, nur im Arbeitsspeicher (Tests).
  final LanguageController? language;
  const MoveWellApp({super.key, required this.api, required this.auth, this.language});

  @override
  State<MoveWellApp> createState() => _MoveWellAppState();
}

class _MoveWellAppState extends State<MoveWellApp> {
  late final LanguageController _language = widget.language ?? LanguageController(MemoryLanguageStorage());

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<Locale>(
        valueListenable: _language,
        builder: (context, locale, _) => MaterialApp(
          title: 'Move Well',
          debugShowCheckedModeBanner: false,
          theme: MW.theme(),
          locale: locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: ListenableBuilder(
            listenable: widget.auth,
            builder: (context, _) {
              final account = widget.auth.account;
              if (account == null) {
                return Scaffold(
                  appBar: MwHeader(trailing: LanguageMenu(controller: _language)),
                  body: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 560),
                      child: LoginScreen(auth: widget.auth),
                    ),
                  ),
                );
              }
              // Neues Konto: neuer Zustand, keine Daten des vorherigen Kontos.
              return HomePage(key: ValueKey(account.username), api: widget.api, auth: widget.auth, language: _language);
            },
          ),
        ),
      );
}

class HomePage extends StatefulWidget {
  final ApiClient api;
  final AuthController auth;
  final LanguageController language;
  const HomePage({super.key, required this.api, required this.auth, required this.language});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _tab = 0;
  final _session = GlobalKey<SessionScreenState>();
  final _catalog = GlobalKey<CatalogScreenState>();

  /// Aus dem Katalog in den Tab „Sitzung“ wechseln und dort die Übung starten bzw. wählen.
  void _fromCatalog(Future<void> Function(SessionScreenState s) action) {
    setState(() => _tab = 0);
    final s = _session.currentState;
    if (s != null) action(s);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final pages = [
      SessionScreen(key: _session, api: widget.api),
      AiChatScreen(
        api: widget.api,
        onOpenExercise: (id) {
          setState(() => _tab = 2);
          _catalog.currentState?.openById(id);
        },
      ),
      CatalogScreen(
        key: _catalog,
        api: widget.api,
        session: () => _session.currentState?.view,
        onStartFree: (id) => _fromCatalog((s) => s.startFree(id)),
        onChoose: (id) => _fromCatalog((s) => s.chooseOne(id)),
      ),
      MyDataScreen(key: ValueKey(_tab), api: widget.api, auth: widget.auth),
    ];
    return Scaffold(
      appBar: MwHeader(
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          LanguageMenu(controller: widget.language),
          const SizedBox(width: 8),
          AccountMenu(auth: widget.auth),
        ]),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: IndexedStack(index: _tab, children: pages),
        ),
      ),
      bottomNavigationBar: Column(mainAxisSize: MainAxisSize.min, children: [
        const Divider(height: 1, color: MW.border),
        NavigationBar(
          backgroundColor: MW.surface,
          indicatorColor: MW.primarySoft,
          surfaceTintColor: Colors.transparent,
          height: 64,
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          destinations: [
            NavigationDestination(
                icon: const Icon(Icons.self_improvement, color: MW.muted),
                selectedIcon: const Icon(Icons.self_improvement, color: MW.primary),
                label: l.navSession),
            NavigationDestination(
                key: const Key('nav_ai'),
                icon: const Icon(Icons.auto_awesome_outlined, color: MW.muted),
                selectedIcon: const Icon(Icons.auto_awesome, color: MW.primary),
                label: l.navAiChat),
            NavigationDestination(
                key: const Key('nav_exercises'),
                icon: const Icon(Icons.fitness_center, color: MW.muted),
                selectedIcon: const Icon(Icons.fitness_center, color: MW.primary),
                label: l.navExercises),
            NavigationDestination(
                icon: const Icon(Icons.shield_outlined, color: MW.muted), selectedIcon: const Icon(Icons.shield, color: MW.primary), label: l.navMyData),
          ],
        ),
        Container(
          width: double.infinity,
          color: MW.surface,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: SafeArea(
              top: false, child: Text(l.footer, textAlign: TextAlign.center, style: MW.tiny.copyWith(fontSize: 10, color: MW.muted.withValues(alpha: 0.8)))),
        ),
      ]),
    );
  }
}
