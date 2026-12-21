import 'package:material_ui/material_ui.dart';

import 'data/active_fishing_store.dart';
import 'screens/active_fishing_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/home_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/sessions_screen.dart';

void main() {
  runApp(const FishTrackerApp());
}

class FishTrackerApp extends StatelessWidget {
  const FishTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(),
      home: const LoginScreen(),
    );
  }
}

class MainScreen extends StatefulWidget {
  final String? username;

  const MainScreen({super.key, this.username});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int selectedIndex = 0;
  final ActiveFishingStore _activeFishingStore = ActiveFishingStore.instance;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _activeFishingStore,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            actions: [
              IconButton(
                onPressed: () => setState(() => selectedIndex = 3),
                icon: const Icon(Icons.person_outline),
              ),
            ],
          ),
          body: _buildPage(),
          bottomNavigationBar: NavigationBar(
            selectedIndex: selectedIndex,
            onDestinationSelected: (index) {
              setState(() => selectedIndex = index);
            },
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home),
                label: 'Головна',
              ),
              NavigationDestination(
                icon: Icon(Icons.phishing_outlined),
                selectedIcon: Icon(Icons.phishing),
                label: 'Риболовля',
              ),
              NavigationDestination(
                icon: Icon(Icons.list_alt_outlined),
                selectedIcon: Icon(Icons.list_alt),
                label: 'Сесії',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline),
                selectedIcon: Icon(Icons.person),
                label: 'Профіль',
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPage() {
    switch (selectedIndex) {
      case 0:
        return HomeScreen(username: widget.username);
      case 1:
        final session = _activeFishingStore.session;
        if (session == null) {
          return const Center(child: Text('Активної риболовлі немає'));
        }
        return ActiveFishingScreen(
          session: session,
          tackleSets: _activeFishingStore.tackleSets,
          waterPolygons: _activeFishingStore.waterPolygons,
          showScaffold: false,
        );
      case 2:
        return const SessionsScreen();
      case 3:
        return ProfileScreen(username: widget.username);
      default:
        return HomeScreen(username: widget.username);
    }
  }
}
