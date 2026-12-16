import 'package:material_ui/material_ui.dart';

class NewSessionScreen extends StatelessWidget {
  const NewSessionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Нова сесія'),
      ),
      body: const Center(
        child: Text('Екран створення сесії'),
      ),
    );
  }
}
