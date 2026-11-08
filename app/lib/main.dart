import 'package:flutter/material.dart';

import 'api/api_client.dart';
import 'api/profile_storage.dart';
import 'screens/knowledge_screen.dart';
import 'screens/my_data_screen.dart';
import 'screens/session_screen.dart';
import 'theme.dart';

void main() {
  runApp(MoveWellApp(api: HttpApiClient(), storage: PrefsProfileStorage()));
}

class MoveWellApp extends StatelessWidget {
  final ApiClient api;
  final ProfileStorage storage;
  const MoveWellApp({super.key, required this.api, required this.storage});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Move Well',
        debugShowCheckedModeBanner: false,
        theme: MW.theme(),
        home: HomePage(api: api, storage: storage),
      );
}

class HomePage extends StatefulWidget {
  final ApiClient api;
  final ProfileStorage storage;
  const HomePage({super.key, required this.api, required this.storage});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      SessionScreen(api: widget.api, storage: widget.storage),
      KnowledgeScreen(api: widget.api),
      MyDataScreen(key: ValueKey(_tab), api: widget.api, storage: widget.storage),
    ];
    return Scaffold(
      appBar: const MwHeader(),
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
          destinations: const [
            NavigationDestination(icon: Icon(Icons.self_improvement, color: MW.muted), selectedIcon: Icon(Icons.self_improvement, color: MW.primary), label: 'Sitzung'),
            NavigationDestination(icon: Icon(Icons.menu_book_outlined, color: MW.muted), selectedIcon: Icon(Icons.menu_book, color: MW.primary), label: 'Wissen'),
            NavigationDestination(icon: Icon(Icons.shield_outlined, color: MW.muted), selectedIcon: Icon(Icons.shield, color: MW.primary), label: 'Meine Daten'),
          ],
        ),
        Container(
          width: double.infinity,
          color: MW.surface,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: const SafeArea(top: false, child: Text(footerText, textAlign: TextAlign.center, style: MW.tiny)),
        ),
      ]),
    );
  }
}
