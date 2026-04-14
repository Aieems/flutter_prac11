import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/auth_service.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _auth = AuthService();

  final _loginEmail = TextEditingController();
  final _loginPass = TextEditingController();

  final _regEmail = TextEditingController();
  final _regPass = TextEditingController();
  final _regName = TextEditingController();

  bool _busy = false;

  @override
  void dispose() {
    _loginEmail.dispose();
    _loginPass.dispose();
    _regEmail.dispose();
    _regPass.dispose();
    _regName.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() f) async {
    setState(() => _busy = true);
    try {
      await f();
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message ?? e.code)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Messenger'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Вход'),
              Tab(text: 'Регистрация'),
            ],
          ),
        ),
        body: AbsorbPointer(
          absorbing: _busy,
          child: TabBarView(
            children: [
              _LoginTab(
                email: _loginEmail,
                pass: _loginPass,
                busy: _busy,
                onLogin: () => _run(() async {
                  await _auth.login(
                    email: _loginEmail.text,
                    password: _loginPass.text,
                  );
                }),
              ),
              _RegisterTab(
                email: _regEmail,
                pass: _regPass,
                name: _regName,
                busy: _busy,
                onRegister: () => _run(() async {
                  await _auth.register(
                    email: _regEmail.text,
                    password: _regPass.text,
                    displayName: _regName.text,
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LoginTab extends StatelessWidget {
  final TextEditingController email;
  final TextEditingController pass;
  final bool busy;
  final VoidCallback onLogin;

  const _LoginTab({
    required this.email,
    required this.pass,
    required this.busy,
    required this.onLogin,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          controller: email,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(labelText: 'Email'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: pass,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'Пароль'),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: onLogin,
          child: busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Войти'),
        ),
      ],
    );
  }
}

class _RegisterTab extends StatelessWidget {
  final TextEditingController email;
  final TextEditingController pass;
  final TextEditingController name;
  final bool busy;
  final VoidCallback onRegister;

  const _RegisterTab({
    required this.email,
    required this.pass,
    required this.name,
    required this.busy,
    required this.onRegister,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          controller: name,
          decoration: const InputDecoration(labelText: 'Имя (необязательно)'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: email,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(labelText: 'Email'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: pass,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'Пароль'),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: onRegister,
          child: busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Создать аккаунт'),
        ),
      ],
    );
  }
}

