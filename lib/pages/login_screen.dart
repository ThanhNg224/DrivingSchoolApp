import 'dart:async';

import 'package:flutter/material.dart';

import '../features/auth/domain/demo_auth_repository.dart';
import '../features/auth/presentation/login_controller.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.auth, required this.lessonBuilder});

  final DemoAuthRepository auth;
  final WidgetBuilder lessonBuilder;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _password = TextEditingController();
  late final LoginController _login = LoginController(widget.auth);
  String? _error;
  bool _visible = false;

  @override
  void dispose() {
    _login.dispose();
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_login.isSubmitting || !_form.currentState!.validate()) return;
    setState(() => _error = null);
    final result = await _login.submit(_username.text, _password.text);
    if (!mounted) return;
    if (result == LoginResult.accepted) {
      Navigator.pushReplacement<void, void>(
        context,
        MaterialPageRoute(builder: widget.lessonBuilder),
      );
    } else if (result != LoginResult.ignored) {
      setState(() => _error = result == LoginResult.rejected
          ? 'That demo username or password did not match.'
          : 'Could not open the demo. Try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Driving School Demo')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Icon(
                  Icons.directions_car_outlined,
                  color: theme.colorScheme.primary,
                  size: 60,
                ),
                const SizedBox(height: 16),
                Text('Practice before the road', style: theme.textTheme.headlineSmall),
                const SizedBox(height: 8),
                const Text('Local demo only. Try username 0 and password 0. No account is created.'),
                const SizedBox(height: 24),
                Form(
                  key: _form,
                  child: ListenableBuilder(
                    listenable: _login,
                    builder: (context, _) => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextFormField(
                          key: const ValueKey('demo-username'),
                          controller: _username,
                          enabled: !_login.isSubmitting,
                          decoration: const InputDecoration(labelText: 'Username'),
                          textInputAction: TextInputAction.next,
                          autocorrect: false,
                          validator: (value) => value == null || value.isEmpty
                              ? 'Please enter username'
                              : null,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          key: const ValueKey('demo-password'),
                          controller: _password,
                          enabled: !_login.isSubmitting,
                          obscureText: !_visible,
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => unawaited(_submit()),
                          decoration: InputDecoration(
                            labelText: 'Password',
                            suffixIcon: IconButton(
                              onPressed: () => setState(() => _visible = !_visible),
                              tooltip: _visible ? 'Hide password' : 'Show password',
                              icon: Icon(_visible ? Icons.visibility_off : Icons.visibility),
                            ),
                          ),
                          validator: (value) => value == null || value.isEmpty
                              ? 'Please enter password'
                              : null,
                        ),
                        if (_error != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Semantics(
                              liveRegion: true,
                              child: Text(
                                _error!,
                                style: TextStyle(color: theme.colorScheme.error),
                              ),
                            ),
                          ),
                        const SizedBox(height: 24),
                        FilledButton(
                          onPressed: _login.isSubmitting ? null : () => unawaited(_submit()),
                          child: _login.isSubmitting
                              ? const SizedBox.square(
                                  dimension: 24,
                                  child: CircularProgressIndicator(
                                    semanticsLabel: 'Opening the demo',
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text('Enter demo'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
