import 'package:material_ui/material_ui.dart';

import 'core/theme/app_theme.dart';
import 'core/theme/widgets.dart';
import 'features/shell/app_shell.dart';
import 'features/splash/splash_screen.dart';

class HavfcApp extends StatefulWidget {
  const HavfcApp({super.key});

  @override
  State<HavfcApp> createState() => _HavfcAppState();
}

class _HavfcAppState extends State<HavfcApp> {
  bool _showSplash = true;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Havfc',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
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
