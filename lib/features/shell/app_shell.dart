import 'package:material_ui/material_ui.dart';

import '../home/home_screen.dart';
import '../matches/matches_screen.dart';
import '../profile/profile_screen.dart';
import '../venues/venues_screen.dart';
import 'football_nav_bar.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: const [
          HomeScreen(),
          MatchesScreen(),
          VenuesScreen(),
          ProfileScreen(),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: FootballNavBar(
              index: _index,
              onSelected: (i) => setState(() => _index = i),
            ),
          ),
        ),
      ),
    );
  }
}
