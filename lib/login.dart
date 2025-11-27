import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:provider/provider.dart';
import 'studentclient.dart';
import 'main.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _studentIdController = TextEditingController();
  DateTime? _birthdate;
  bool _loading = false;
  String? _error;

  final _storage = const FlutterSecureStorage();

  @override
  void initState() {
    super.initState();
    _tryAutoLogin();
  }

  Future<void> _tryAutoLogin() async {
    final savedId = await _storage.read(key: 'studentId');
    final savedBirthdate = await _storage.read(key: 'birthdate'); // ISO string

    if (savedId != null && savedBirthdate != null) {
      try {
        final client = StudentClient(savedId, savedBirthdate);
        await client.login();

        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => Provider<StudentClient>.value(
              value: client,
              child: const HomeScreen(),
            ),
          ),
        );
      } catch (e) {
        // ignore, user will login manually
      }
    }
  }

  Future<void> _pickBirthdate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(now.year - 15), // default to ~15 years ago
      firstDate: DateTime(2000),
      lastDate: now,
    );

    if (picked != null) {
      setState(() => _birthdate = picked);
    }
  }

  Future<void> _login() async {
    if (_studentIdController.text.isEmpty || _birthdate == null) {
      setState(() => _error = "Please enter ID and birthdate");
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    final studentId = _studentIdController.text.trim();
    final birthdateIso =
        "${_birthdate!.day.toString().padLeft(2, '0')}/"
        "${_birthdate!.month.toString().padLeft(2, '0')}/"
        "${_birthdate!.year}";

    try {
      final client = StudentClient(studentId, birthdateIso);
      await client.login();

      // Cache securely
      await _storage.write(key: 'studentId', value: studentId);
      await _storage.write(key: 'birthdate', value: birthdateIso);

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => Provider<StudentClient>.value(
            value: client,
            child: const HomeScreen(),
          ),
        ),
      );
    } catch (e) {
      setState(() {
        _error = "Login failed: $e";
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Login")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _studentIdController,
              decoration: const InputDecoration(labelText: "Student ID"),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _pickBirthdate,
              child: Text(
                _birthdate == null
                    ? "Pick Birthdate"
                    : "Birthdate: ${_birthdate!.day.toString().padLeft(2, '0')}/"
                          "${_birthdate!.month.toString().padLeft(2, '0')}/"
                          "${_birthdate!.year}",
              ),
            ),
            const SizedBox(height: 16),
            if (_error != null)
              Text(_error!, style: const TextStyle(color: Colors.red)),
            const SizedBox(height: 16),
            _loading
                ? const CircularProgressIndicator()
                : ElevatedButton(onPressed: _login, child: const Text("Login")),
          ],
        ),
      ),
    );
  }
}
