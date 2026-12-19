import 'package:material_ui/material_ui.dart';

import 'core/theme/app_theme.dart';
import 'features/shell/app_shell.dart';

class HavfcApp extends StatelessWidget {
  const HavfcApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Havfc',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: const AppShell(),
    );
  }
}
