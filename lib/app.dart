import 'package:material_ui/material_ui.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'providers.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/widgets.dart';
import 'features/shell/app_shell.dart';
import 'features/splash/splash_screen.dart';

class HavfcApp extends ConsumerStatefulWidget {
  const HavfcApp({super.key});

  @override
  ConsumerState<HavfcApp> createState() => _HavfcAppState();
}

class _HavfcAppState extends ConsumerState<HavfcApp> {
  bool _showSplash = true;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Havfc',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.charcoal(),
      themeMode: ref.watch(journalProvider.select((s) => s.dark))
          ? ThemeMode.dark
          : ThemeMode.light,
      navigatorObservers: [heroRouteObserver],
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 400),
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.98, end: 1.0).animate(animation),
            child: child,
          ),
        ),
        child: _showSplash
            ? SplashScreen(
                key: const ValueKey('splash'),
                onContinue: () => setState(() => _showSplash = false),
              )
            : const AppShell(key: ValueKey('shell')),
      ),
    );
  }
}
