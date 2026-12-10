import 'package:material_ui/material_ui.dart';

import 'screens/awrad.dart';
import 'screens/home.dart';
import 'screens/location_setup.dart';
import 'screens/quran.dart';
import 'screens/reader.dart';
import 'screens/subha.dart';
import 'services/notifications.dart';
import 'services/update.dart';
import 'state/app_state.dart';
import 'ui/nav_bar.dart';
import 'ui/theme.dart';

final navKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final state = AppState();
  runApp(OnsApp(state: state));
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

class OnsApp extends StatelessWidget {
  final AppState state;
  const OnsApp({super.key, required this.state});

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
    return Scaffold(
      body: HeaderBackground(
        child: SizedBox.expand(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const WordLogo(height: 190),
                const SizedBox(height: 8),
                const SubhaMark(width: 230),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int tab = 0;
  void setTab(int i) => setState(() => tab = i);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final app = AppScope.read(context);
      app.refreshContent();
      if (app.prefs.locationSet) {
        app.refreshGpsSilently();
        // أول تشغيل مشغول بطلب الموقع؛ التنبيه بالتحديث من المرة التالية.
        UpdateService.checkOnLaunch(context);
      } else {
        firstRunLocation(context, app);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(onTab: setTab),
      const AwradScreen(),
      SubhaScreen(active: tab == 2),
      const QuranScreen(),
      const LibraryScreen(),
    ];
    return PopScope(
      canPop: tab == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setTab(0);
      },
      child: Scaffold(
        body: IndexedStack(index: tab, children: pages),
        bottomNavigationBar: OnsNavBar(index: tab, onTap: setTab),
      ),
    );
  }
}
