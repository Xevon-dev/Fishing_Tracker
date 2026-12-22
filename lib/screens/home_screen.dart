import 'package:material_ui/material_ui.dart';

import '../services/api_service.dart';
import 'map_screen.dart';

class HomeScreen extends StatefulWidget {
  final String? username;
  final VoidCallback? onSessionFinished;

  const HomeScreen({super.key, this.username, this.onSessionFinished});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _username = 'рибалко';

  @override
  void initState() {
    super.initState();
    if (widget.username != null && widget.username!.isNotEmpty) {
      _username = widget.username!;
    } else {
      _loadUsername();
    }
  }

  Future<void> _loadUsername() async {
    final username = await ApiService().getUsername();
    if (!mounted || username == null || username.isEmpty) return;
    setState(() => _username = username);
  }

  Future<void> _openMap() async {
    final finished = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const MapScreen()),
    );
    if (finished == true && mounted) {
      widget.onSessionFinished?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Привіт, $_username!',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Гарної риболовлі!',
            style: TextStyle(
              color: Colors.blue.shade200,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 82,
            child: ElevatedButton(
              onPressed: _openMap,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              child: const Row(
                children: [
                  Icon(Icons.add, size: 28),
                  SizedBox(width: 16),
                  Text(
                    'Створити сесію',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
