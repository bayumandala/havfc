import 'package:flutter_test/flutter_test.dart';
import 'package:havfc/core/theme/app_theme.dart';
import 'package:havfc/features/shell/football_nav_bar.dart';
import 'package:material_ui/material_ui.dart';

class _Harness extends StatefulWidget {
  const _Harness();

  @override
  State<_Harness> createState() => _HarnessState();
}

class _HarnessState extends State<_Harness> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(
        body: Center(child: Text('page $_index')),
        bottomNavigationBar: SafeArea(
          minimum: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: FootballNavBar(
            index: _index,
            onSelected: (i) => setState(() => _index = i),
          ),
        ),
      ),
    );
  }
}

void main() {
  testWidgets('FootballNavBar switches tab and animates', (tester) async {
    await tester.pumpWidget(const _Harness());
    expect(find.text('page 0'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('nav-Matches')));
    await tester.pump();
    expect(find.text('page 1'), findsOneWidget);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('nav-Profile')));
    await tester.pumpAndSettle();
    expect(find.text('page 3'), findsOneWidget);
  });
}
