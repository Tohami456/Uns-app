import 'package:material_ui/material_ui.dart';

import 'screens/awrad.dart';
import 'screens/calendar.dart';
import 'screens/diwan.dart';
import 'screens/home.dart';
import 'screens/more.dart';
import 'screens/reader.dart';
import 'screens/times.dart';
import 'services/notifications.dart';
import 'state/app_state.dart';
import 'ui/theme.dart';

final navKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final state = AppState();
  runApp(UnsApp(state: state));
  await state.init();
  Notifications.instance.onOpenSlot = (slot) {
    final secs = state.book.bySlot(slot);
    if (secs.isNotEmpty) {
      navKey.currentState?.push(
        MaterialPageRoute(builder: (_) => ReaderScreen(section: secs.first)),
      );
    }
  };
}

class UnsApp extends StatelessWidget {
  final AppState state;
  const UnsApp({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
      child: ListenableBuilder(
        listenable: state,
        builder: (context, _) => MaterialApp(
          navigatorKey: navKey,
          title: 'أُنْس',
          debugShowCheckedModeBanner: false,
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          themeMode: switch (state.prefs.theme) {
            'light' => ThemeMode.light,
            'dark' => ThemeMode.dark,
            _ => ThemeMode.system,
          },
          theme: buildTheme(Brightness.light),
          darkTheme: buildTheme(Brightness.dark),
          home: state.ready ? const Shell() : const Splash(),
        ),
      ),
    );
  }
}

class Splash extends StatelessWidget {
  const Splash({super.key});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Scaffold(
      backgroundColor: c.green,
      body: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: KhatamPainter(c.gold.withValues(alpha: .15)),
            ),
          ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(40),
                  child: Image.asset(
                    'assets/images/icon.png',
                    width: 168,
                    height: 168,
                  ),
                ),
                const SizedBox(height: 18),
                const AppName(size: 72),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  static void goTab(BuildContext context, int i) =>
      context.findAncestorStateOfType<_ShellState>()?.setTab(i);
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int tab = 0;
  void setTab(int i) => setState(() => tab = i);

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(onTab: setTab),
      const AwradScreen(),
      const DiwansScreen(),
      const TimesScreen(),
      const CalendarScreen(),
      const MoreScreen(),
    ];
    return Scaffold(
      body: IndexedStack(index: tab, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: setTab,
        height: 68,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'الرئيسية',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book),
            label: 'الأوراد',
          ),
          NavigationDestination(
            icon: Icon(Icons.auto_stories_outlined),
            selectedIcon: Icon(Icons.auto_stories),
            label: 'الدواوين',
          ),
          NavigationDestination(
            icon: Icon(Icons.schedule_outlined),
            selectedIcon: Icon(Icons.schedule),
            label: 'المواقيت',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month),
            label: 'التقويم',
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view),
            label: 'المزيد',
          ),
        ],
      ),
    );
  }
}
