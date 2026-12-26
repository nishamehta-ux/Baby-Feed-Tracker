import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/entry_store.dart';
import 'screens/main_shell.dart';
import 'screens/onboarding_screen.dart';
import 'theme.dart';
import 'widgets/common.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // A separate store for a preview build (e.g. --dart-define=PREFS_PREFIX=newuser.)
  // so it never sees another build's saved data.
  const prefix = String.fromEnvironment('PREFS_PREFIX');
  if (prefix.isNotEmpty) SharedPreferences.setPrefix(prefix);
  final store = EntryStore();
  await store.load();
  runApp(BabyFeedTrackerApp(store: store));
}

class BabyFeedTrackerApp extends StatefulWidget {
  const BabyFeedTrackerApp({super.key, required this.store});

  final EntryStore store;

  @override
  State<BabyFeedTrackerApp> createState() => _BabyFeedTrackerAppState();
}

class _BabyFeedTrackerAppState extends State<BabyFeedTrackerApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// The phone switched between light and dark.
  @override
  void didChangePlatformBrightness() => setState(() {});

  bool get _isDark => switch (widget.store.appearance) {
        Appearance.light => false,
        Appearance.dark => true,
        Appearance.system =>
          WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark,
      };

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final dark = _isDark;
        AppColors.dark = dark;
        return MaterialApp(
          // Widgets read the palette as they build, so a switch between light
          // and dark rebuilds the whole app.
          key: ValueKey(dark),
          title: 'Oh baby baby!',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(),
          // One gradient behind every page; the pages themselves are see-through.
          builder: (context, child) => PageBackground(child: child ?? const SizedBox()),
          // First time: the welcome, then Today.
          home: widget.store.onboarded
              ? MainShell(store: widget.store)
              : OnboardingScreen(store: widget.store),
        );
      },
    );
  }
}
