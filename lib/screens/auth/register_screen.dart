import 'package:material_ui/material_ui.dart';

import '../../main.dart';
import '../../services/api_service.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _apiService = ApiService();
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    final username = _usernameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final confirmPassword = _confirmPasswordController.text;

    if (username.length < 3) {
      setState(() => _errorMessage = 'Логін має містити мінімум 3 символи');
      return;
    }
    if (!RegExp(r'^[\w\s\u0027\u2019-]+$').hasMatch(username)) {
      setState(() => _errorMessage = 'Логін містить недозволені символи');
      return;
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      setState(() => _errorMessage = 'Введіть коректний email');
      return;
    }
    if (password.length < 6) {
      setState(() => _errorMessage = 'Пароль має містити мінімум 6 символів');
      return;
    }
    if (!RegExp(r'[A-ZА-ЯІЇЄ]').hasMatch(password) ||
        !RegExp(r'[a-zа-яіїє]').hasMatch(password) ||
        !RegExp(r'\d').hasMatch(password)) {
      setState(() => _errorMessage = 'Пароль має містити велику, малу літеру та цифру');
      return;
    }
    if (password.toLowerCase().contains(username.toLowerCase())) {
      setState(() => _errorMessage = 'Пароль не повинен містити логін');
      return;
    }
    if (confirmPassword != password) {
      setState(() => _errorMessage = 'Паролі не збігаються');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await _apiService.register(
        username: username,
        email: email,
        password: password,
      );
      if (!mounted) return;
      await _apiService.login(
        username: username,
        password: password,
      );
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => MainScreen(username: username)),
        (route) => false,
      );
    } catch (error) {
      if (mounted) {
        setState(() => _errorMessage = error.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Реєстрація')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Text('Створіть акаунт FishTracker', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
          const SizedBox(height: 24),
          TextField(
            controller: _usernameController,
            decoration: const InputDecoration(labelText: 'Ім’я користувача', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Email', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _passwordController,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Пароль', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _confirmPasswordController,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'Підтвердження пароля',
              border: OutlineInputBorder(),
            ),
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 12),
            Text(_errorMessage!, style: const TextStyle(color: Colors.red)),
          ],
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: _isLoading ? null : _register,
            child: Text(_isLoading ? 'Реєстрація...' : 'Зареєструватися'),
          ),
        ],
      ),
    );
  }
}
