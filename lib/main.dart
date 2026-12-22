import 'package:material_ui/material_ui.dart';

import 'data/active_fishing_store.dart';
import 'data/tackle_store.dart';
import 'screens/active_fishing_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/home_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/sessions_screen.dart';
import 'services/api_service.dart';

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
  bool _loading = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });

    try {
      await TackleStore.instance.load();
      await _activeFishingStore.load();
    } catch (exception) {
      _loadError = exception.toString();
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _logout() async {
    await ApiService().logout();
    TackleStore.instance.clear();
    _activeFishingStore.clear();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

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
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_loadError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Не вдалося завантажити дані з сервера',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(_loadError!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _loadData,
                child: const Text('Повторити'),
              ),
              TextButton(
                onPressed: _logout,
                child: const Text('Вийти'),
              ),
            ],
          ),
        ),
      );
    }

    switch (selectedIndex) {
      case 0:
        return HomeScreen(
          username: widget.username,
          onSessionFinished: () => setState(() => selectedIndex = 2),
        );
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
          onFinished: () => setState(() => selectedIndex = 2),
        );
      case 2:
        return const SessionsScreen();
      case 3:
        return ProfileScreen(
          username: widget.username,
          onLogout: _logout,
        );
      default:
        return HomeScreen(username: widget.username);
    }
  }
}
